using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace CU46
{
    // Built-in EasyEDA (嘉立创EDA 专业版) bridge. Speaks EXACTLY the protocol of the official easyeda-api-skill bridge-server.mjs
    // (ports 49620-49629, GET /health {service:"easyeda-bridge"}, WS /eda for the "Run API Gateway" extension, POST /execute),
    // so the extension, Claude Code, OpenCode ... can use it too. Difference: no Node.js / npm needed, and the per-request timeout is a parameter
    // (the official server is fixed at 30 s).
    public sealed class Bridge : IDisposable
    {
        public const string Service = "easyeda-bridge";
        public const int PortFirst = 49620, PortLast = 49629;
        public int Port { get; private set; }
        public string LastError = "";
        HttpListener _l;
        readonly CancellationTokenSource _cts = new CancellationTokenSource();
        readonly ConcurrentDictionary<string, WebSocket> _eda = new ConcurrentDictionary<string, WebSocket>();
        readonly ConcurrentDictionary<WebSocket, SemaphoreSlim> _sendLock = new ConcurrentDictionary<WebSocket, SemaphoreSlim>();
        readonly ConcurrentDictionary<string, Pend> _pending = new ConcurrentDictionary<string, Pend>();
        string _active = "";
        long _served;

        sealed class Pend { public TaskCompletionSource<string> Tcs = new TaskCompletionSource<string>(TaskCreationOptions.RunContinuationsAsynchronously); public string Win = ""; }

        public int WindowCount { get { return _eda.Count; } }
        public string Active { get { return _active; } }
        public long Served { get { return Interlocked.Read(ref _served); } }

        // returns the port, or 0 (LastError says why)
        public int Start()
        {
            for (int p = PortFirst; p <= PortLast; p++)
            {
                HttpListener l = new HttpListener();
                try { l.Prefixes.Add("http://127.0.0.1:" + p + "/"); l.Start(); }
                catch (Exception e) { LastError = p + ": " + e.Message; try { l.Close(); } catch { } continue; }
                _l = l; Port = p;
                Task.Run(() => Loop());
                return p;
            }
            return 0;
        }

        async Task Loop()
        {
            while (!_cts.IsCancellationRequested && _l != null && _l.IsListening)
            {
                HttpListenerContext ctx;
                try { ctx = await _l.GetContextAsync(); } catch { break; }
                _ = Task.Run(() => Handle(ctx));
            }
        }

        static void Cors(HttpListenerResponse r)
        {
            r.Headers["Access-Control-Allow-Origin"] = "*";
            r.Headers["Access-Control-Allow-Methods"] = "POST, GET, OPTIONS";
            r.Headers["Access-Control-Allow-Headers"] = "Content-Type";
        }

        static void Reply(HttpListenerContext c, int status, string json)
        {
            try
            {
                Cors(c.Response); c.Response.StatusCode = status; c.Response.ContentType = "application/json; charset=utf-8";
                byte[] b = Encoding.UTF8.GetBytes(json); c.Response.ContentLength64 = b.Length;
                c.Response.OutputStream.Write(b, 0, b.Length); c.Response.OutputStream.Close();
            }
            catch { try { c.Response.Abort(); } catch { } }
        }

        static string Q(string s) { return JsonSerializer.Serialize(s ?? ""); }
        static long Now() { return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(); }

        async Task Handle(HttpListenerContext c)
        {
            try
            {
                string path = c.Request.Url.AbsolutePath, m = c.Request.HttpMethod;
                if (c.Request.IsWebSocketRequest) { await Socket(c, path == "/eda"); return; }
                if (m == "OPTIONS") { Cors(c.Response); c.Response.StatusCode = 204; c.Response.Close(); return; }
                if (m == "GET" && path == "/health")
                {
                    Reply(c, 200, "{\"service\":\"" + Service + "\",\"status\":\"ok\",\"impl\":\"cu46-builtin\",\"edaConnected\":" + (_eda.Count > 0 ? "true" : "false") +
                        ",\"edaWindowCount\":" + _eda.Count + ",\"activeWindowId\":" + (_active == "" ? "null" : Q(_active)) + ",\"pendingRequests\":" + _pending.Count + ",\"timestamp\":" + Now() + "}");
                    return;
                }
                if (m == "GET" && path == "/eda-windows")
                {
                    var ws = _eda.Select(kv => "{\"windowId\":" + Q(kv.Key) + ",\"connected\":" + (kv.Value.State == WebSocketState.Open ? "true" : "false") + ",\"active\":" + (kv.Key == _active ? "true" : "false") + "}");
                    Reply(c, 200, "{\"windows\":[" + string.Join(",", ws) + "],\"activeWindowId\":" + (_active == "" ? "null" : Q(_active)) + ",\"count\":" + _eda.Count + "}");
                    return;
                }
                if (m == "POST" && path == "/eda-windows/select")
                {
                    string body = await Body(c);
                    try
                    {
                        using (var d = JsonDocument.Parse(body))
                        {
                            string id = d.RootElement.GetProperty("windowId").GetString();
                            if (!_eda.ContainsKey(id)) { Reply(c, 404, "{\"error\":" + Q("EDA window \"" + id + "\" not found") + "}"); return; }
                            _active = id; Reply(c, 200, "{\"success\":true,\"activeWindowId\":" + Q(id) + "}");
                        }
                    }
                    catch { Reply(c, 400, "{\"error\":\"Invalid request body\"}"); }
                    return;
                }
                if (m == "POST" && path == "/execute")
                {
                    string body = await Body(c); string code = null, win = null; int timeout = 120000;
                    try
                    {
                        using (var d = JsonDocument.Parse(body))
                        {
                            JsonElement e;
                            if (d.RootElement.TryGetProperty("code", out e) && e.ValueKind == JsonValueKind.String) code = e.GetString();
                            if (d.RootElement.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String) win = e.GetString();
                            if (d.RootElement.TryGetProperty("timeoutMs", out e) && e.ValueKind == JsonValueKind.Number) timeout = Math.Max(1000, Math.Min(1800000, e.GetInt32()));
                        }
                    }
                    catch { Reply(c, 400, "{\"error\":\"Invalid request body\"}"); return; }
                    if (string.IsNullOrEmpty(code)) { Reply(c, 400, "{\"error\":\"Missing \\\"code\\\" field (string)\"}"); return; }
                    try
                    {
                        string raw = await Execute(code, win, timeout);
                        Interlocked.Increment(ref _served);
                        Reply(c, 200, "{\"success\":true,\"result\":" + (raw ?? "null") + ",\"windowId\":" + Q(win ?? _active) + "}");
                    }
                    catch (Exception ex)
                    {
                        Reply(c, ex.Message.Contains("not connected") || ex.Message.Contains("No EDA window") ? 503 : 500, "{\"success\":false,\"error\":" + Q(ex.Message) + "}");
                    }
                    return;
                }
                Reply(c, 404, "{\"error\":\"Not found\"}");
            }
            catch { try { c.Response.Abort(); } catch { } }
        }

        static async Task<string> Body(HttpListenerContext c)
        {
            using (var r = new StreamReader(c.Request.InputStream, Encoding.UTF8)) return await r.ReadToEndAsync();
        }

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
                if (r.EndOfMessage) return Encoding.UTF8.GetString(ms.ToArray());
            }
        }

        async Task Socket(HttpListenerContext c, bool isEda)
        {
            WebSocket ws;
            try { ws = (await c.AcceptWebSocketAsync(null)).WebSocket; } catch { try { c.Response.StatusCode = 500; c.Response.Close(); } catch { } return; }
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
                        string type = root.TryGetProperty("type", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "";
                        string id = root.TryGetProperty("id", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : "";
                        if (type == "ping") { await Send(ws, "{\"type\":\"pong\",\"id\":" + Q(id) + ",\"timestamp\":" + Now() + "}"); continue; }
                        if (!isEda)
                        {
                            if (type == "execute")
                            {
                                string code = root.TryGetProperty("code", out e) ? e.GetString() : "";
                                string w = root.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String ? e.GetString() : null;
                                WebSocket me = ws; string myId = id;
                                _ = Task.Run(async () =>
                                {
                                    try { string raw = await Execute(code, w, 120000); await Send(me, "{\"type\":\"result\",\"id\":" + Q(myId) + ",\"result\":" + (raw ?? "null") + ",\"timestamp\":" + Now() + "}"); }
                                    catch (Exception ex) { try { await Send(me, "{\"type\":\"error\",\"id\":" + Q(myId) + ",\"error\":" + Q(ex.Message) + ",\"timestamp\":" + Now() + "}"); } catch { } }
                                });
                            }
                            continue;
                        }
                        if (type == "register" && root.TryGetProperty("windowId", out e) && e.ValueKind == JsonValueKind.String)
                        {
                            string w = e.GetString(); WebSocket prev;
                            if (_eda.TryGetValue(w, out prev) && prev != ws) { try { await prev.CloseAsync(WebSocketCloseStatus.NormalClosure, "superseded by new connection", CancellationToken.None); } catch { } }
                            win = w; _eda[w] = ws; if (_eda.Count == 1 || _active == "" || !_eda.ContainsKey(_active)) _active = w;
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
                        foreach (var kv in _pending.ToArray()) if (kv.Value.Win == win) { Pend p; if (_pending.TryRemove(kv.Key, out p)) p.Tcs.TrySetException(new Exception("EDA window \"" + win + "\" disconnected")); }
                    }
                }
                SemaphoreSlim sm; _sendLock.TryRemove(ws, out sm);
                try { ws.Dispose(); } catch { }
            }
        }

        // run code in the (active) EDA window; the result is the raw JSON text of what the code returned
        public async Task<string> Execute(string code, string windowId, int timeoutMs)
        {
            string w = string.IsNullOrEmpty(windowId) ? _active : windowId;
            if (string.IsNullOrEmpty(w)) throw new Exception("No EDA window connected. Please connect an EDA window first.");
            WebSocket ws;
            if (!_eda.TryGetValue(w, out ws) || ws.State != WebSocketState.Open) throw new Exception("EDA window \"" + w + "\" is no longer connected. Please select another window.");
            string id = Guid.NewGuid().ToString();
            var p = new Pend { Win = w }; _pending[id] = p;
            try
            {
                await Send(ws, "{\"type\":\"execute\",\"id\":" + Q(id) + ",\"code\":" + Q(code) + ",\"windowId\":" + Q(w) + ",\"timestamp\":" + Now() + "}");
                Task done = await Task.WhenAny(p.Tcs.Task, Task.Delay(timeoutMs));
                if (done != p.Tcs.Task) throw new Exception("Request " + id + " timed out after " + timeoutMs + "ms");
                return await p.Tcs.Task;
            }
            finally { Pend x; _pending.TryRemove(id, out x); }
        }

        public void Dispose()
        {
            try { _cts.Cancel(); } catch { }
            try { if (_l != null) { _l.Stop(); _l.Close(); } } catch { }
            foreach (var kv in _eda.ToArray()) { try { kv.Value.Abort(); } catch { } }
        }
    }

    // test double for the "Run API Gateway" extension (used by /test46 only)
    public sealed class MockEda : IDisposable
    {
        ClientWebSocket _ws; readonly CancellationTokenSource _cts = new CancellationTokenSource(); readonly SemaphoreSlim _lock = new SemaphoreSlim(1, 1);
        public void Start(int port)
        {
            _ws = new ClientWebSocket();
            _ws.ConnectAsync(new Uri("ws://127.0.0.1:" + port + "/eda"), _cts.Token).GetAwaiter().GetResult();
            Task.Run(() => Pump());
        }
        async Task Out(string s) { await _lock.WaitAsync(); try { await _ws.SendAsync(new ArraySegment<byte>(Encoding.UTF8.GetBytes(s)), WebSocketMessageType.Text, true, CancellationToken.None); } finally { _lock.Release(); } }
        async Task Pump()
        {
            var buf = new byte[65536];
            try
            {
                await Out("{\"type\":\"register\",\"windowId\":\"mock-window-1\"}");
                while (_ws.State == WebSocketState.Open)
                {
                    var ms = new MemoryStream(); WebSocketReceiveResult r;
                    do { r = await _ws.ReceiveAsync(new ArraySegment<byte>(buf), _cts.Token); if (r.MessageType == WebSocketMessageType.Close) return; ms.Write(buf, 0, r.Count); } while (!r.EndOfMessage);
                    string msg = Encoding.UTF8.GetString(ms.ToArray());
                    using (var d = JsonDocument.Parse(msg))
                    {
                        string type = d.RootElement.GetProperty("type").GetString();
                        if (type != "execute") continue;
                        string id = d.RootElement.GetProperty("id").GetString(), code = d.RootElement.GetProperty("code").GetString();
                        _ = Task.Run(async () =>
                        {
                            if (code.Contains("SLOW")) await Task.Delay(300);
                            if (code.Contains("THROW now")) await Out("{\"type\":\"error\",\"id\":" + JsonSerializer.Serialize(id) + ",\"error\":\"mock failure\"}");
                            else await Out("{\"type\":\"result\",\"id\":" + JsonSerializer.Serialize(id) + ",\"result\":{\"helpers\":" + (code.Contains("const H=") ? "true" : "false") + ",\"len\":" + code.Length + "}}");
                        });
                    }
                }
            }
            catch { }
        }
        public void Dispose() { try { _cts.Cancel(); } catch { } try { _ws.Abort(); _ws.Dispose(); } catch { } }
    }
}
