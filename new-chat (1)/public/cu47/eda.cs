using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace CU47
{
    // Built-in EasyEDA (嘉立创EDA 专业版) bridge, version 47: the SAME protocol as the official easyeda-api-skill bridge-server.mjs
    // (ports 49620-49629, GET /health {service:"easyeda-bridge"}, WS /eda for the "Run API Gateway" extension, POST /execute) - but built on plain TCP sockets,
    // NOT on HttpListener / HTTP.sys. That removes the Windows-only failure modes of 46.0 (URL reservations, "Access denied", HTTP.sys port sharing, Host-header checks)
    // and lets us count and explain every knock of the extension (so "Bridge not found" is always diagnosable).
    //   * binds 127.0.0.1 (what the extension dials) and [::1] (what "localhost" may resolve to), exclusive, first free port of the range
    //   * a supervisor re-checks the listener end to end (own /health) and re-binds it if it ever stops answering
    //   * a request in flight when the EDA socket drops is NOT thrown away: the extension re-sends the result after it reconnects (grace period)
    //   * Execute() can wait for the extension to (re)connect instead of failing at once
    //   * web pages cannot drive EDA through it: HTTP POSTs that carry a browser Origin header are refused
    public sealed class Bridge : IDisposable
    {
        public const string Service = "easyeda-bridge";
        public const string Impl = "cu47-tcp";
        public const int PortFirst = 49620, PortLast = 49629;
        const string WsGuid = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

        public int Port { get; private set; }
        public string LastError = "";
        public string Where = "";
        public bool AllowOrigins = false;
        public int GraceMs = 30000;

        readonly object _lock = new object();
        List<TcpListener> _ls = new List<TcpListener>();
        readonly CancellationTokenSource _cts = new CancellationTokenSource();
        readonly ConcurrentDictionary<string, WebSocket> _eda = new ConcurrentDictionary<string, WebSocket>();
        readonly ConcurrentDictionary<WebSocket, SemaphoreSlim> _sendLock = new ConcurrentDictionary<WebSocket, SemaphoreSlim>();
        readonly ConcurrentDictionary<string, Pend> _pending = new ConcurrentDictionary<string, Pend>();
        readonly Queue<string> _events = new Queue<string>();
        Timer _timer; int _bad; volatile bool _disposed;
        string _active = "";
        long _served, _knocks, _registers, _lastKnock, _lastRegister, _heals;
        public string EdaAgent = "", EdaOrigin = "";

        sealed class Pend { public TaskCompletionSource<string> Tcs = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously); public string Win = ""; }

        public int WindowCount { get { return _eda.Count; } }
        public string Active { get { return _active; } }
        public long Served { get { return Interlocked.Read(ref _served); } }
        public long Knocks { get { return Interlocked.Read(ref _knocks); } }
        public long Registers { get { return Interlocked.Read(ref _registers); } }
        public long Heals { get { return Interlocked.Read(ref _heals); } }
        public long MsSinceKnock { get { long k = Interlocked.Read(ref _lastKnock); return k == 0 ? -1 : Now() - k; } }
        public long MsSinceRegister { get { long k = Interlocked.Read(ref _lastRegister); return k == 0 ? -1 : Now() - k; } }

        static long Now() { return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(); }
        static string Q(string s) { return JsonSerializer.Serialize(s ?? ""); }

        void Log(string s)
        {
            lock (_events) { _events.Enqueue(DateTime.Now.ToString("HH:mm:ss") + " " + s); while (_events.Count > 40) _events.Dequeue(); }
        }
        public string[] Events() { lock (_events) return _events.ToArray(); }

        // ------------------------------------------------------------------ listening
        // returns the port, or 0 (LastError says why)
        public int Start()
        {
            for (int p = PortFirst; p <= PortLast; p++) { if (Bind(p)) return p; }
            return 0;
        }

        bool Bind(int p)
        {
            TcpListener v4 = null;
            try { v4 = new TcpListener(IPAddress.Loopback, p); try { v4.ExclusiveAddressUse = true; } catch { } v4.Start(256); }
            catch (Exception e) { LastError = p + ": " + e.Message; try { if (v4 != null) v4.Stop(); } catch { } return false; }
            var list = new List<TcpListener> { v4 }; string where = "127.0.0.1";
            try
            {
                if (Socket.OSSupportsIPv6)
                {
                    var v6 = new TcpListener(IPAddress.IPv6Loopback, p); try { v6.ExclusiveAddressUse = true; } catch { }
                    v6.Start(256); list.Add(v6); where += " + [::1]";
                }
            }
            catch { }
            lock (_lock) { _ls = list; Port = p; Where = where; }
            foreach (var l in list) { var ll = l; Task.Run(() => AcceptLoop(ll)); }
            Log("listening on " + where + ":" + p);
            return true;
        }

        void Unbind()
        {
            List<TcpListener> old; lock (_lock) { old = _ls; _ls = new List<TcpListener>(); }
            foreach (var l in old) { try { l.Stop(); } catch { } }
        }

        // end-to-end check of our own listener (what the extension and the probe do)
        public bool SelfCheck(int ms)
        {
            if (Port < 1) return false;
            string r = ProbeOne(Port, ms);
            return r.Contains("|bridge|");
        }

        public void Supervise(int periodMs = 4000)
        {
            if (_timer != null) return;
            _timer = new Timer(_ => { try { Heal(); } catch { } }, null, periodMs, periodMs);
        }

        // test hook: kill the listener the way a fault would
        public void BreakListener() { Unbind(); }

        void Heal()
        {
            if (_disposed || Port < 1) return;
            if (SelfCheck(1500)) { _bad = 0; return; }
            if (++_bad < 2) return;
            _bad = 0; Interlocked.Increment(ref _heals);
            Log("self-check failed twice: re-binding the listener");
            int keep = Port; Unbind();
            if (Bind(keep)) return;
            for (int p = PortFirst; p <= PortLast; p++) { if (p != keep && Bind(p)) return; }
            Log("re-bind failed: " + LastError);
        }

        async Task AcceptLoop(TcpListener l)
        {
            while (!_cts.IsCancellationRequested && !_disposed)
            {
                TcpClient c;
                try { c = await l.AcceptTcpClientAsync(); }
                catch (ObjectDisposedException) { return; }
                catch (SocketException)
                {
                    bool bound = false; try { bound = l.Server != null && l.Server.IsBound; } catch { }
                    if (!bound || _cts.IsCancellationRequested) return;
                    await Task.Delay(100); continue;
                }
                catch (Exception) { return; }
                _ = Task.Run(() => Serve(c));
            }
        }

        // ------------------------------------------------------------------ minimal HTTP
        sealed class Req
        {
            public string Method = "", Path = "", Query = "";
            public Dictionary<string, string> H = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            public byte[] Body = new byte[0];
            public string Get(string k) { string v; return H.TryGetValue(k, out v) ? v : ""; }
        }

        static int IndexOf(byte[] b, int start, int len, byte[] pat)
        {
            for (int i = start; i + pat.Length <= len; i++) { int j = 0; while (j < pat.Length && b[i + j] == pat[j]) j++; if (j == pat.Length) return i; }
            return -1;
        }

        static async Task<Req> ReadRequest(NetworkStream ns)
        {
            var buf = new byte[65536]; int len = 0; int end = -1; var crlf = new byte[] { 13, 10, 13, 10 };
            using (var cts = new CancellationTokenSource(15000))
            {
                while (end < 0)
                {
                    if (len >= buf.Length) return null;
                    int n = await ns.ReadAsync(buf, len, buf.Length - len, cts.Token);
                    if (n <= 0) return null;
                    len += n; end = IndexOf(buf, 0, len, crlf);
                }
            }
            string head = Encoding.UTF8.GetString(buf, 0, end);
            string[] lines = head.Split(new[] { "\r\n" }, StringSplitOptions.None);
            string[] rl = lines[0].Split(' ');
            if (rl.Length < 2) return null;
            var r = new Req { Method = rl[0].ToUpperInvariant() };
            string target = rl[1]; int q = target.IndexOf('?');
            if (q >= 0) { r.Query = target.Substring(q + 1); target = target.Substring(0, q); }
            int sch = target.IndexOf("://", StringComparison.Ordinal);
            if (sch > 0) { int sl = target.IndexOf('/', sch + 3); target = sl > 0 ? target.Substring(sl) : "/"; }
            r.Path = target;
            for (int i = 1; i < lines.Length; i++)
            {
                int c = lines[i].IndexOf(':'); if (c <= 0) continue;
                r.H[lines[i].Substring(0, c).Trim()] = lines[i].Substring(c + 1).Trim();
            }
            int have = len - (end + 4); var raw = new MemoryStream(); if (have > 0) raw.Write(buf, end + 4, have);
            string te = r.Get("Transfer-Encoding"), cl = r.Get("Content-Length");
            if (r.Get("Expect").IndexOf("100-continue", StringComparison.OrdinalIgnoreCase) >= 0)
            { var b = Encoding.ASCII.GetBytes("HTTP/1.1 100 Continue\r\n\r\n"); await ns.WriteAsync(b, 0, b.Length); }
            if (te.IndexOf("chunked", StringComparison.OrdinalIgnoreCase) >= 0)
            {
                using (var cts = new CancellationTokenSource(60000))
                {
                    while (true)
                    {
                        byte[] cur = raw.ToArray(); int pos = 0; var body = new MemoryStream(); bool done = false;
                        while (true)
                        {
                            int le = IndexOf(cur, pos, cur.Length, new byte[] { 13, 10 }); if (le < 0) break;
                            string sz = Encoding.ASCII.GetString(cur, pos, le - pos).Split(';')[0].Trim(); int size;
                            try { size = Convert.ToInt32(sz, 16); } catch { return null; }
                            if (size == 0) { done = true; break; }
                            int ds = le + 2; if (cur.Length < ds + size + 2) break;
                            body.Write(cur, ds, size); pos = ds + size + 2;
                        }
                        if (done) { r.Body = body.ToArray(); return r; }
                        int n = await ns.ReadAsync(buf, 0, buf.Length, cts.Token); if (n <= 0) return null; raw.Write(buf, 0, n);
                        if (raw.Length > 64 * 1024 * 1024) return null;
                    }
                }
            }
            int want = 0; int.TryParse(cl, out want);
            if (want > 64 * 1024 * 1024) return null;
            if (want > 0)
            {
                using (var cts = new CancellationTokenSource(60000))
                {
                    while (raw.Length < want)
                    {
                        int n = await ns.ReadAsync(buf, 0, buf.Length, cts.Token); if (n <= 0) return null; raw.Write(buf, 0, n);
                    }
                }
            }
            r.Body = raw.ToArray();
            if (want > 0 && r.Body.Length > want) r.Body = r.Body.Take(want).ToArray();
            return r;
        }

        static string StatusText(int s)
        {
            switch (s) { case 200: return "OK"; case 204: return "No Content"; case 400: return "Bad Request"; case 403: return "Forbidden"; case 404: return "Not Found"; case 503: return "Service Unavailable"; default: return s >= 500 ? "Internal Server Error" : "OK"; }
        }

        static async Task Reply(NetworkStream ns, int status, string json)
        {
            try
            {
                byte[] b = status == 204 ? new byte[0] : Encoding.UTF8.GetBytes(json ?? "");
                string h = "HTTP/1.1 " + status + " " + StatusText(status) + "\r\nContent-Type: application/json; charset=utf-8\r\nContent-Length: " + b.Length +
                    "\r\nAccess-Control-Allow-Origin: *\r\nAccess-Control-Allow-Methods: POST, GET, OPTIONS\r\nAccess-Control-Allow-Headers: Content-Type\r\nConnection: close\r\n\r\n";
                byte[] hb = Encoding.ASCII.GetBytes(h);
                await ns.WriteAsync(hb, 0, hb.Length); if (b.Length > 0) await ns.WriteAsync(b, 0, b.Length); await ns.FlushAsync();
            }
            catch { }
        }

        string HealthJson()
        {
            return "{\"service\":\"" + Service + "\",\"status\":\"ok\",\"impl\":\"" + Impl + "\",\"edaConnected\":" + (_eda.Count > 0 ? "true" : "false") +
                ",\"edaWindowCount\":" + _eda.Count + ",\"activeWindowId\":" + (_active == "" ? "null" : Q(_active)) + ",\"pendingRequests\":" + _pending.Count +
                ",\"knocks\":" + Knocks + ",\"registers\":" + Registers + ",\"msSinceKnock\":" + MsSinceKnock + ",\"heals\":" + Heals + ",\"listen\":" + Q(Where) + ",\"timestamp\":" + Now() + "}";
        }

        async Task Serve(TcpClient c)
        {
            using (c)
            {
                try
                {
                    c.NoDelay = true;
                    NetworkStream ns = c.GetStream();
                    Req r = await ReadRequest(ns);
                    if (r == null) return;
                    string up = r.Get("Upgrade"), key = r.Get("Sec-WebSocket-Key");
                    if (up.IndexOf("websocket", StringComparison.OrdinalIgnoreCase) >= 0 && key != "") { await WsSession(ns, r, key); return; }
                    string m = r.Method, path = r.Path.Length > 1 ? r.Path.TrimEnd('/') : r.Path;
                    if (m == "OPTIONS") { await Reply(ns, 204, ""); return; }
                    if (m == "GET" && path == "/health") { await Reply(ns, 200, HealthJson()); return; }
                    if (m == "GET" && path == "/eda-windows")
                    {
                        var ws = _eda.Select(kv => "{\"windowId\":" + Q(kv.Key) + ",\"connected\":" + (kv.Value.State == WebSocketState.Open ? "true" : "false") + ",\"active\":" + (kv.Key == _active ? "true" : "false") + "}");
                        await Reply(ns, 200, "{\"windows\":[" + string.Join(",", ws) + "],\"activeWindowId\":" + (_active == "" ? "null" : Q(_active)) + ",\"count\":" + _eda.Count + "}");
                        return;
                    }
                    if (m == "POST" && (path == "/eda-windows/select" || path == "/execute") && r.Get("Origin") != "" && !AllowOrigins)
                    { await Reply(ns, 403, "{\"error\":\"requests from a web page (Origin header) are refused\"}"); return; }
                    if (m == "POST" && path == "/eda-windows/select")
                    {
                        try
                        {
                            using (var d = JsonDocument.Parse(Encoding.UTF8.GetString(r.Body)))
                            {
                                string id = d.RootElement.GetProperty("windowId").GetString();
                                if (!_eda.ContainsKey(id)) { await Reply(ns, 404, "{\"error\":" + Q("EDA window \"" + id + "\" not found") + "}"); return; }
                                _active = id; await Reply(ns, 200, "{\"success\":true,\"activeWindowId\":" + Q(id) + "}");
                            }
                        }
                        catch { await Reply(ns, 400, "{\"error\":\"Invalid request body\"}"); }
                        return;
                    }
                    if (m == "POST" && path == "/execute")
                    {
                        string code = null, win = null; int timeout = 120000, waitWin = 0;
                        try
                        {
                            using (var d = JsonDocument.Parse(Encoding.UTF8.GetString(r.Body)))
                            {
                                JsonElement e;
                                if (d.RootElement.TryGetProperty("code", out e) && e.ValueKind == JsonValueKind.String) code = e.GetString();
                                if (d.RootElement.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String) win = e.GetString();
                                if (d.RootElement.TryGetProperty("timeoutMs", out e) && e.ValueKind == JsonValueKind.Number) timeout = Math.Max(1000, Math.Min(1800000, e.GetInt32()));
                                if (d.RootElement.TryGetProperty("waitForWindowMs", out e) && e.ValueKind == JsonValueKind.Number) waitWin = Math.Max(0, Math.Min(120000, e.GetInt32()));
                            }
                        }
                        catch { await Reply(ns, 400, "{\"error\":\"Invalid request body\"}"); return; }
                        if (string.IsNullOrEmpty(code)) { await Reply(ns, 400, "{\"error\":\"Missing \\\"code\\\" field (string)\"}"); return; }
                        try
                        {
                            string raw = await Execute(code, win, timeout, waitWin);
                            Interlocked.Increment(ref _served);
                            await Reply(ns, 200, "{\"success\":true,\"result\":" + (raw ?? "null") + ",\"windowId\":" + Q(win ?? _active) + "}");
                        }
                        catch (Exception ex)
                        {
                            bool gone = ex.Message.Contains("not connected") || ex.Message.Contains("No EDA window") || ex.Message.Contains("no longer connected");
                            await Reply(ns, gone ? 503 : 500, "{\"success\":false,\"error\":" + Q(ex.Message) + "}");
                        }
                        return;
                    }
                    await Reply(ns, 404, "{\"error\":\"Not found\"}");
                }
                catch { }
            }
        }

        // ------------------------------------------------------------------ WebSocket
        async Task Send(WebSocket ws, string text)
        {
            SemaphoreSlim sem = _sendLock.GetOrAdd(ws, _ => new SemaphoreSlim(1, 1));
            await sem.WaitAsync();
            try { await ws.SendAsync(new ArraySegment<byte>(Encoding.UTF8.GetBytes(text)), WebSocketMessageType.Text, true, CancellationToken.None); }
            finally { sem.Release(); }
        }

        static async Task<string> Read(WebSocket ws, CancellationToken ct)
        {
            var buf = new byte[65536]; var ms = new MemoryStream();
            while (true)
            {
                var r = await ws.ReceiveAsync(new ArraySegment<byte>(buf), ct);
                if (r.MessageType == WebSocketMessageType.Close) return null;
                ms.Write(buf, 0, r.Count);
                if (ms.Length > 128 * 1024 * 1024) return null;
                if (r.EndOfMessage) return Encoding.UTF8.GetString(ms.ToArray());
            }
        }

        async Task WsSession(NetworkStream ns, Req req, string key)
        {
            bool isEda = req.Path.TrimEnd('/') == "/eda";
            if (!isEda && req.Get("Origin") != "" && !AllowOrigins) { await Reply(ns, 403, "{\"error\":\"agent sockets from a web page are refused\"}"); return; }
            if (isEda)
            {
                Interlocked.Increment(ref _knocks); Interlocked.Exchange(ref _lastKnock, Now());
                Log("EDA extension knocked (" + (req.Get("Origin") != "" ? req.Get("Origin") : "no Origin") + ")");
            }
            string accept = Convert.ToBase64String(SHA1.HashData(Encoding.ASCII.GetBytes(key + WsGuid)));
            string sub = req.Get("Sec-WebSocket-Protocol"); if (sub != "") sub = sub.Split(',')[0].Trim();
            string resp = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: " + accept + "\r\n" + (sub != "" ? "Sec-WebSocket-Protocol: " + sub + "\r\n" : "") + "\r\n";
            byte[] rb = Encoding.ASCII.GetBytes(resp);
            await ns.WriteAsync(rb, 0, rb.Length); await ns.FlushAsync();
            WebSocket ws = WebSocket.CreateFromStream(ns, true, sub == "" ? null : sub, TimeSpan.Zero);
            string win = null;
            try
            {
                await Send(ws, "{\"type\":\"handshake\",\"service\":\"" + Service + "\",\"clientType\":\"" + (isEda ? "eda" : "agent") + "\",\"timestamp\":" + Now() + "}");
                while (ws.State == WebSocketState.Open && !_cts.IsCancellationRequested)
                {
                    string msg = await Read(ws, _cts.Token);
                    if (msg == null) break;
                    JsonDocument d; try { d = JsonDocument.Parse(msg); } catch { continue; }
                    using (d)
                    {
                        JsonElement root = d.RootElement, e;
                        if (root.ValueKind != JsonValueKind.Object) continue;
                        string type = root.TryGetProperty("type", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "";
                        string id = root.TryGetProperty("id", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "";
                        if (type == "ping") { await Send(ws, "{\"type\":\"pong\",\"id\":" + Q(id) + ",\"timestamp\":" + Now() + "}"); continue; }
                        if (!isEda)
                        {
                            if (type == "execute")
                            {
                                string code = root.TryGetProperty("code", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "";
                                string w = root.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : null;
                                WebSocket me = ws; string myId = id;
                                _ = Task.Run(async () =>
                                {
                                    try { string raw = await Execute(code, w, 120000, 0); await Send(me, "{\"type\":\"result\",\"id\":" + Q(myId) + ",\"result\":" + (raw ?? "null") + ",\"timestamp\":" + Now() + "}"); }
                                    catch (Exception ex) { try { await Send(me, "{\"type\":\"error\",\"id\":" + Q(myId) + ",\"error\":" + Q(ex.Message) + ",\"timestamp\":" + Now() + "}"); } catch { } }
                                });
                            }
                            continue;
                        }
                        if (type == "register" && root.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String)
                        {
                            string w = e.GetString(); WebSocket prev;
                            if (_eda.TryGetValue(w, out prev) && prev != ws) { try { await prev.CloseAsync(WebSocketCloseStatus.NormalClosure, "superseded by new connection", CancellationToken.None); } catch { } }
                            win = w; _eda[w] = ws;
                            if (_eda.Count == 1 || _active == "" || !_eda.ContainsKey(_active)) _active = w;
                            Interlocked.Increment(ref _registers); Interlocked.Exchange(ref _lastRegister, Now());
                            EdaAgent = req.Get("User-Agent"); EdaOrigin = req.Get("Origin");
                            Log("EDA window registered: " + w + " (total " + _eda.Count + ")");
                            continue;
                        }
                        if (type == "result" || type == "error")
                        {
                            Pend p;
                            if (id != "" && _pending.TryRemove(id, out p))
                            {
                                if (type == "result") p.Tcs.TrySetResult(root.TryGetProperty("result", out e) ? e.GetRawText() : "null");
                                else p.Tcs.TrySetException(new Exception(root.TryGetProperty("error", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "Unknown EDA error"));
                            }
                        }
                    }
                }
            }
            catch { }
            finally
            {
                if (win != null)
                {
                    WebSocket cur;
                    if (_eda.TryGetValue(win, out cur) && cur == ws)
                    {
                        WebSocket dead; _eda.TryRemove(win, out dead);
                        if (_active == win) _active = _eda.Keys.FirstOrDefault() ?? "";
                        Log("EDA window disconnected: " + win);
                        // do not drop the requests in flight: the extension keeps the result in its outbox and sends it again after it reconnects (same id)
                        foreach (var kv in _pending.ToArray())
                        {
                            if (kv.Value.Win != win) continue;
                            string pid = kv.Key; string wn = win;
                            _ = Task.Run(async () =>
                            {
                                await Task.Delay(GraceMs);
                                Pend x;
                                if (_pending.TryRemove(pid, out x)) x.Tcs.TrySetException(new Exception("EDA window \"" + wn + "\" disconnected while the code was running and no result came back within " + (GraceMs / 1000) + " s - the code may have partly run: read the state back before repeating it"));
                            });
                        }
                    }
                }
                SemaphoreSlim sm; _sendLock.TryRemove(ws, out sm);
                try { ws.Dispose(); } catch { }
            }
        }

        // ------------------------------------------------------------------ run code in an EDA window
        string Resolve(string windowId, out WebSocket ws)
        {
            ws = null;
            if (!string.IsNullOrEmpty(windowId))
            {
                WebSocket x; if (_eda.TryGetValue(windowId, out x) && x.State == WebSocketState.Open) { ws = x; return windowId; }
                return windowId;
            }
            WebSocket a; if (_active != "" && _eda.TryGetValue(_active, out a) && a.State == WebSocketState.Open) { ws = a; return _active; }
            foreach (var kv in _eda.ToArray()) if (kv.Value.State == WebSocketState.Open) { _active = kv.Key; ws = kv.Value; return kv.Key; }
            return "";
        }

        // the result is the raw JSON text of what the code returned. waitWindowMs: give the extension that long to (re)connect before failing.
        public async Task<string> Execute(string code, string windowId, int timeoutMs, int waitWindowMs)
        {
            WebSocket ws; string w; DateTime until = DateTime.UtcNow.AddMilliseconds(Math.Max(0, waitWindowMs));
            while (true)
            {
                w = Resolve(windowId, out ws);
                if (ws != null) break;
                if (DateTime.UtcNow >= until)
                {
                    if (string.IsNullOrEmpty(w)) throw new Exception("No EDA window connected. Please connect an EDA window first.");
                    throw new Exception("EDA window \"" + w + "\" is no longer connected. Please select another window.");
                }
                await Task.Delay(250);
            }
            string id = Guid.NewGuid().ToString();
            var p = new Pend { Win = w }; _pending[id] = p;
            try
            {
                try { await Send(ws, "{\"type\":\"execute\",\"id\":" + Q(id) + ",\"code\":" + Q(code) + ",\"windowId\":" + Q(w) + ",\"timestamp\":" + Now() + "}"); }
                catch (Exception se) { throw new Exception("EDA window \"" + w + "\" is no longer connected (send failed: " + se.Message + ")"); }
                using (var cts = new CancellationTokenSource())
                {
                    Task done = await Task.WhenAny(p.Tcs.Task, Task.Delay(timeoutMs, cts.Token));
                    if (done != p.Tcs.Task) throw new Exception("Request " + id + " timed out after " + timeoutMs + "ms");
                    cts.Cancel();
                }
                return await p.Tcs.Task;
            }
            finally { Pend x; _pending.TryRemove(id, out x); }
        }

        public string Windows()
        {
            return string.Join(",", _eda.Select(kv => kv.Key + (kv.Key == _active ? "*" : "") + (kv.Value.State == WebSocketState.Open ? "" : "(closed)")));
        }
        public bool Select(string id) { if (_eda.ContainsKey(id)) { _active = id; return true; } return false; }

        public void Dispose()
        {
            _disposed = true;
            try { if (_timer != null) _timer.Dispose(); } catch { }
            try { _cts.Cancel(); } catch { }
            Unbind();
            foreach (var kv in _eda.ToArray()) { try { kv.Value.Abort(); } catch { } }
        }

        // ------------------------------------------------------------------ client side: probe the whole port range (raw sockets: no proxy, no HTTP stack, all ports at once)
        // one string per port:  "<port>|free|"  "<port>|bridge|<health json>"  "<port>|other|"  (something else answers)  "<port>|timeout|"
        public static string ProbeOne(int p, int ms)
        {
            try
            {
                using (var c = new TcpClient(AddressFamily.InterNetwork))
                {
                    var t = c.ConnectAsync(IPAddress.Loopback, p);
                    bool ok; try { ok = t.Wait(ms); } catch { return p + "|free|"; }
                    if (!ok) return p + "|timeout|";
                    if (!c.Connected) return p + "|free|";
                    c.ReceiveTimeout = ms; c.SendTimeout = ms;
                    var ns = c.GetStream();
                    byte[] rq = Encoding.ASCII.GetBytes("GET /health HTTP/1.1\r\nHost: 127.0.0.1:" + p + "\r\nConnection: close\r\nAccept: application/json\r\n\r\n");
                    ns.Write(rq, 0, rq.Length);
                    var ms2 = new MemoryStream(); var buf = new byte[4096]; var sw = System.Diagnostics.Stopwatch.StartNew();
                    while (sw.ElapsedMilliseconds < ms && ms2.Length < 16384)
                    {
                        int n; try { n = ns.Read(buf, 0, buf.Length); } catch { break; }
                        if (n <= 0) break; ms2.Write(buf, 0, n);
                        string so = Encoding.UTF8.GetString(ms2.ToArray()); if (so.Contains("}") && so.Contains("service")) break;
                    }
                    string s = Encoding.UTF8.GetString(ms2.ToArray());
                    int i = s.IndexOf('{'), j = s.LastIndexOf('}');
                    if (i >= 0 && j > i)
                    {
                        string js = s.Substring(i, j - i + 1);
                        try { using (var d = JsonDocument.Parse(js)) { JsonElement e; if (d.RootElement.TryGetProperty("service", out e) && e.GetString() == Service) return p + "|bridge|" + js; } } catch { }
                    }
                    return p + "|other|";
                }
            }
            catch { return p + "|free|"; }
        }

        public static string[] ProbeAll(int ms)
        {
            var tasks = new Task<string>[PortLast - PortFirst + 1];
            for (int i = 0; i < tasks.Length; i++) { int p = PortFirst + i; tasks[i] = Task.Run(() => ProbeOne(p, ms)); }
            try { Task.WaitAll(tasks, ms * 2 + 1000); } catch { }
            return tasks.Select((t, i) => t.Status == TaskStatus.RanToCompletion ? t.Result : (PortFirst + i) + "|timeout|").ToArray();
        }
    }

    // test double for the "Run API Gateway" extension (used by /test47 only). Behaves like the real one: stable windowId, keeps the result of a request
    // that was running when the socket dropped and sends it again after it reconnected.
    public sealed class MockEda : IDisposable
    {
        ClientWebSocket _ws; readonly CancellationTokenSource _cts = new CancellationTokenSource(); readonly SemaphoreSlim _lock = new SemaphoreSlim(1, 1);
        int _port; string _win = "mock-window-1"; readonly List<string> _outbox = new List<string>();
        public int Handshakes;
        public void Start(int port) { Start(port, "mock-window-1"); }
        public void Start(int port, string windowId)
        {
            _port = port; _win = windowId;
            Connect();
        }
        public void StartAfter(int port, string windowId, int delayMs) { Task.Run(async () => { await Task.Delay(delayMs); try { Start(port, windowId); } catch { } }); }
        void Connect()
        {
            _ws = new ClientWebSocket();
            _ws.Options.SetRequestHeader("Origin", "https://pro.lceda.cn");
            _ws.ConnectAsync(new Uri("ws://127.0.0.1:" + _port + "/eda"), _cts.Token).GetAwaiter().GetResult();
            var w = _ws;
            Task.Run(() => Pump(w));
        }
        async Task Out(WebSocket w, string s) { await _lock.WaitAsync(); try { await w.SendAsync(new ArraySegment<byte>(Encoding.UTF8.GetBytes(s)), WebSocketMessageType.Text, true, CancellationToken.None); } finally { _lock.Release(); } }
        async Task Pump(WebSocket w)
        {
            var buf = new byte[65536];
            try
            {
                while (w.State == WebSocketState.Open)
                {
                    var ms = new MemoryStream(); WebSocketReceiveResult r;
                    do { r = await w.ReceiveAsync(new ArraySegment<byte>(buf), _cts.Token); if (r.MessageType == WebSocketMessageType.Close) return; ms.Write(buf, 0, r.Count); } while (!r.EndOfMessage);
                    string msg = Encoding.UTF8.GetString(ms.ToArray());
                    using (var d = JsonDocument.Parse(msg))
                    {
                        string type = d.RootElement.GetProperty("type").GetString();
                        if (type == "handshake")
                        {
                            if (d.RootElement.GetProperty("service").GetString() != "easyeda-bridge") return;
                            Interlocked.Increment(ref Handshakes);
                            await Out(w, "{\"type\":\"register\",\"windowId\":" + JsonSerializer.Serialize(_win) + ",\"timestamp\":1}");
                            string[] ob; lock (_outbox) { ob = _outbox.ToArray(); _outbox.Clear(); }
                            foreach (var o in ob) await Out(w, o);
                            continue;
                        }
                        if (type == "ping") { JsonElement pid; string ps = d.RootElement.TryGetProperty("id", out pid) ? pid.GetString() : ""; await Out(w, "{\"type\":\"pong\",\"id\":" + JsonSerializer.Serialize(ps) + "}"); continue; }
                        if (type != "execute") continue;
                        string id = d.RootElement.GetProperty("id").GetString(), code = d.RootElement.GetProperty("code").GetString();
                        _ = Task.Run(async () =>
                        {
                            if (code.Contains("SLOW")) await Task.Delay(300);
                            string res;
                            if (code.Contains("THROW now")) res = "{\"type\":\"error\",\"id\":" + JsonSerializer.Serialize(id) + ",\"error\":\"mock failure\"}";
                            else res = "{\"type\":\"result\",\"id\":" + JsonSerializer.Serialize(id) + ",\"result\":{\"helpers\":" + (code.Contains("const H=") ? "true" : "false") + ",\"len\":" + code.Length + "}}";
                            if (code.Contains("DROPLINK"))
                            {
                                lock (_outbox) _outbox.Add(res);
                                await Task.Delay(100); try { w.Abort(); } catch { }
                                await Task.Delay(700);
                                try { Connect(); } catch { }
                                return;
                            }
                            try { await Out(w, res); } catch { lock (_outbox) _outbox.Add(res); }
                        });
                    }
                }
            }
            catch { }
        }
        public void Drop() { try { _ws.Abort(); } catch { } }
        public void Reconnect() { Connect(); }
        public void Dispose() { try { _cts.Cancel(); } catch { } try { _ws.Abort(); _ws.Dispose(); } catch { } }
    }
}
