using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json.Nodes;
using System.Threading;

namespace CU45
{
    // ------------------------------------------------------------------ wire: AES-256-CBC + HMAC-SHA256 (encrypt-then-MAC), keys from the pair code
    public static class Wire
    {
        public static string Norm(string s) { return (s ?? "").Replace("-", "").Replace(" ", "").Trim().ToUpperInvariant(); }
        public static byte[] Keys(string secret)
        {
            return Rfc2898DeriveBytes.Pbkdf2(Encoding.UTF8.GetBytes(Norm(secret)), Encoding.UTF8.GetBytes("cu45-cluster-v1"), 60000, HashAlgorithmName.SHA256, 64);
        }
        static byte[] Sub(byte[] a, int off, int len) { var r = new byte[len]; Buffer.BlockCopy(a, off, r, 0, len); return r; }
        static byte[] Mac(byte[] keys, string aad, byte[] body)
        {
            var a = Encoding.UTF8.GetBytes(aad);
            var all = new byte[a.Length + body.Length];
            Buffer.BlockCopy(a, 0, all, 0, a.Length); Buffer.BlockCopy(body, 0, all, a.Length, body.Length);
            return HMACSHA256.HashData(Sub(keys, 32, 32), all);
        }
        public static byte[] Seal(byte[] keys, byte[] plain, string aad)
        {
            using (var aes = Aes.Create())
            {
                aes.Key = Sub(keys, 0, 32); aes.GenerateIV();
                var ct = aes.EncryptCbc(plain, aes.IV, PaddingMode.PKCS7);
                var body = new byte[16 + ct.Length];
                Buffer.BlockCopy(aes.IV, 0, body, 0, 16); Buffer.BlockCopy(ct, 0, body, 16, ct.Length);
                var mac = Mac(keys, aad, body);
                var r = new byte[body.Length + 32];
                Buffer.BlockCopy(body, 0, r, 0, body.Length); Buffer.BlockCopy(mac, 0, r, body.Length, 32);
                return r;
            }
        }
        public static byte[] Open(byte[] keys, byte[] sealedData, string aad)
        {
            try
            {
                if (sealedData == null || sealedData.Length < 16 + 16 + 32) return null;
                int bl = sealedData.Length - 32;
                var body = Sub(sealedData, 0, bl); var mac = Sub(sealedData, bl, 32);
                if (!CryptographicOperations.FixedTimeEquals(mac, Mac(keys, aad, body))) return null;
                using (var aes = Aes.Create())
                {
                    aes.Key = Sub(keys, 0, 32);
                    return aes.DecryptCbc(Sub(body, 16, body.Length - 16), Sub(body, 0, 16), PaddingMode.PKCS7);
                }
            }
            catch { return null; }
        }
        public static string Fp(byte[] keys, string what)
        {
            return Convert.ToHexString(Mac(keys, "fp", Encoding.UTF8.GetBytes(what))).Substring(0, 16);
        }
        public static void WriteFrame(Stream s, byte[] d)
        {
            var all = new byte[4 + d.Length];
            all[0] = (byte)(d.Length >> 24); all[1] = (byte)(d.Length >> 16); all[2] = (byte)(d.Length >> 8); all[3] = (byte)d.Length;
            Buffer.BlockCopy(d, 0, all, 4, d.Length);
            s.Write(all, 0, all.Length); s.Flush();
        }
        static bool ReadN(Stream s, byte[] b, int n)
        {
            int o = 0;
            while (o < n) { int r = s.Read(b, o, n - o); if (r <= 0) return false; o += r; }
            return true;
        }
        public static byte[] ReadFrame(Stream s, int max)
        {
            var h = new byte[4];
            if (!ReadN(s, h, 4)) return null;
            int n = (h[0] << 24) | (h[1] << 16) | (h[2] << 8) | h[3];
            if (n < 0 || n > max) return null;
            var b = new byte[n];
            return ReadN(s, b, n) ? b : null;
        }
        public static long NowMs() { return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(); }
        public static string Rid() { return Convert.ToHexString(RandomNumberGenerator.GetBytes(12)); }
        public static string Str(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v == null ? "" : v.ToString(); } catch { return ""; } }
        public static long Lng(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v == null ? 0 : (long)v.GetValue<double>(); } catch { return 0; } }
        public static bool Bool(JsonNode n, string k) { try { var v = n == null ? null : n[k]; return v != null && v.GetValue<bool>(); } catch { return false; } }
        public static string Cut(string s, int n) { s = s ?? ""; return s.Length <= n ? s : s.Substring(0, n) + "..."; }
    }

    // ------------------------------------------------------------------ discovery: UDP probe / verified reply (no continuous broadcasting)
    public static class Disco
    {
        public const int UdpPort = 17345;
        static List<IPAddress> Broadcasts()
        {
            var l = new List<IPAddress> { IPAddress.Broadcast, IPAddress.Loopback };
            try
            {
                foreach (var ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up) continue;
                    foreach (var ua in ni.GetIPProperties().UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily != AddressFamily.InterNetwork || ua.IPv4Mask == null) continue;
                        var a = ua.Address.GetAddressBytes(); var m = ua.IPv4Mask.GetAddressBytes();
                        var b = new byte[4]; for (int i = 0; i < 4; i++) b[i] = (byte)(a[i] | (255 ^ m[i]));
                        var ip = new IPAddress(b); if (!l.Contains(ip)) l.Add(ip);
                    }
                }
            }
            catch { }
            return l;
        }
        static readonly string[] VirtualWords = { "vmware", "virtualbox", "vbox", "hyper-v", "vethernet", "wsl", "docker", "tap-", "tun", "vpn", "bluetooth", "loopback", "pseudo", "npcap", "tailscale", "zerotier", "host-only", "virtual" };
        // every usable IPv4 of this PC as "ip|interface|lan" or "ip|interface|virtual"; the real LAN (default gateway, not a VM adapter) first
        public static List<string> LocalIfs()
        {
            var rows = new List<KeyValuePair<int, string>>();
            try
            {
                foreach (var ni in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != OperationalStatus.Up || ni.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
                    var props = ni.GetIPProperties();
                    bool gw = props.GatewayAddresses.Any(g => g.Address != null && g.Address.AddressFamily == AddressFamily.InterNetwork && !g.Address.Equals(IPAddress.Any));
                    string desc = (ni.Name + " " + ni.Description).ToLowerInvariant();
                    bool virt = VirtualWords.Any(w => desc.Contains(w));
                    foreach (var ua in props.UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily != AddressFamily.InterNetwork) continue;
                        string ip = ua.Address.ToString(); if (ip.StartsWith("169.254.")) continue;
                        int rank = (virt ? 2 : 0) + (gw ? 0 : 1);
                        rows.Add(new KeyValuePair<int, string>(rank, ip + "|" + ni.Name + "|" + (virt || !gw ? "virtual" : "lan")));
                    }
                }
            }
            catch { }
            return rows.OrderBy(r => r.Key).Select(r => r.Value).ToList();
        }
        public static List<string> LocalIps() { return LocalIfs().Select(x => x.Split('|')[0]).ToList(); }
        // returns "ip:port|name" for every master whose beacon verifies against this pair code
        public static List<string> Find(byte[] keys, int ms, int udpPort)
        {
            var found = new List<string>();
            try
            {
                using (var u = new UdpClient(new IPEndPoint(IPAddress.Any, 0)))
                {
                    u.EnableBroadcast = true;
                    var probe = Encoding.UTF8.GetBytes("{\"cu45probe\":1}");
                    var bl = Broadcasts(); long nextSend = 0;
                    long end = Environment.TickCount64 + ms;
                    while (Environment.TickCount64 < end)
                    {
                        if (Environment.TickCount64 >= nextSend) { foreach (var b in bl) { try { u.Send(probe, probe.Length, new IPEndPoint(b, udpPort)); } catch { } } nextSend = Environment.TickCount64 + 450; }
                        int left = (int)Math.Max(1, end - Environment.TickCount64);
                        if (!u.Client.Poll(Math.Min(left, 150) * 1000, SelectMode.SelectRead)) continue;
                        var ep = new IPEndPoint(IPAddress.Any, 0);
                        byte[] d; try { d = u.Receive(ref ep); } catch { continue; }
                        try
                        {
                            var j = JsonNode.Parse(d);
                            string name = Wire.Str(j, "name"); long port = Wire.Lng(j, "port");
                            if (port <= 0 || name == "") continue;
                            if (Wire.Str(j, "fp") != Wire.Fp(keys, "beacon|" + name + "|" + port)) continue;
                            string e = ep.Address + ":" + port + "|" + name;
                            if (!found.Contains(e)) found.Add(e);
                        }
                        catch { }
                    }
                }
            }
            catch { }
            return found;
        }
    }

    public sealed class Responder
    {
        UdpClient u; Thread th; volatile bool stop; readonly byte[] keys; readonly string name; readonly int port; readonly int udpPort;
        public string Error = ""; public volatile int Probes; public volatile string LastProbe = "";
        public Responder(byte[] keys, string name, int port, int udpPort) { this.keys = keys; this.name = name.Replace("\\", "").Replace("\"", ""); this.port = port; this.udpPort = udpPort; }
        public bool Start()
        {
            try
            {
                u = new UdpClient(); u.ExclusiveAddressUse = false;
                u.Client.SetSocketOption(SocketOptionLevel.Socket, SocketOptionName.ReuseAddress, true);
                u.Client.Bind(new IPEndPoint(IPAddress.Any, udpPort));
            }
            catch (Exception e) { Error = e.Message; return false; }
            th = new Thread(Loop) { IsBackground = true, Name = "cu45-beacon" }; th.Start();
            return true;
        }
        void Loop()
        {
            var reply = Encoding.UTF8.GetBytes("{\"cu45\":1,\"name\":\"" + name + "\",\"port\":" + port + ",\"fp\":\"" + Wire.Fp(keys, "beacon|" + name + "|" + port) + "\"}");
            while (!stop)
            {
                try
                {
                    if (!u.Client.Poll(500000, SelectMode.SelectRead)) continue;
                    var ep = new IPEndPoint(IPAddress.Any, 0);
                    var d = u.Receive(ref ep);
                    if (d.Length < 200 && Encoding.UTF8.GetString(d).Contains("cu45probe")) { Probes++; LastProbe = ep.Address.ToString(); u.Send(reply, reply.Length, ep); }
                }
                catch { if (stop) break; Thread.Sleep(100); }
            }
        }
        public void Stop() { stop = true; try { u.Close(); } catch { } }
    }

    // ------------------------------------------------------------------ 45.3: the share-screen window of THIS PC (any browser window whose title carries the page name)
    // 44.0 only finds a window titled "[Deck] ", and the page only writes that when it is linked to a CU on the same PC. A slave shares its screen
    // from a page that is NOT linked to its CU, so its window was never found and never minimised. Match() accepts the page's own name too.
    public static class Shr
    {
        delegate bool EnumProc(IntPtr h, IntPtr l);
        [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
        [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h, int cmd);
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        public static readonly string[] Browsers = { "msedge", "chrome", "firefox", "brave", "opera", "vivaldi", "arc", "chromium", "iexplore", "waterfox", "librewolf", "yandex", "360se", "360chrome", "qqbrowser", "sogouexplorer", "ucbrowser" };
        // pure: does this window belong to the share-screen page? A marker in the title AND (the page's own "[Deck] " tag OR the window is a browser) - so an editor that merely has the repo open is never touched
        public static bool Match(string title, string proc, string[] markers)
        {
            if (string.IsNullOrEmpty(title) || markers == null) return false;
            bool hit = false;
            foreach (var m in markers) if (!string.IsNullOrWhiteSpace(m) && title.IndexOf(m, StringComparison.OrdinalIgnoreCase) >= 0) { hit = true; break; }
            if (!hit) return false;
            if (title.IndexOf("[Deck]", StringComparison.OrdinalIgnoreCase) >= 0) return true;
            return Array.IndexOf(Browsers, (proc ?? "").ToLowerInvariant()) >= 0;
        }
        // "handle|process|title" per window (visible or minimised)
        public static string[] Find(string[] markers)
        {
            var r = new List<string>();
            try
            {
                EnumWindows((h, l) =>
                {
                    try
                    {
                        if (!IsWindowVisible(h) && !IsIconic(h)) return true;
                        int n = GetWindowTextLength(h); if (n <= 0) return true;
                        var sb = new StringBuilder(n + 2); GetWindowText(h, sb, sb.Capacity); string t = sb.ToString();
                        bool any = false; foreach (var m in markers) if (!string.IsNullOrWhiteSpace(m) && t.IndexOf(m, StringComparison.OrdinalIgnoreCase) >= 0) { any = true; break; }
                        if (!any) return true;
                        string pn = ""; try { uint pid; GetWindowThreadProcessId(h, out pid); pn = Process.GetProcessById((int)pid).ProcessName; } catch { }
                        if (Match(t, pn, markers)) r.Add(h.ToInt64() + "|" + pn + "|" + t);
                    }
                    catch { }
                    return true;
                }, IntPtr.Zero);
            }
            catch { }
            return r.ToArray();
        }
        public static bool Iconic(long h) { try { return IsIconic(new IntPtr(h)); } catch { return false; } }
        public static bool Min(long h) { try { return ShowWindowAsync(new IntPtr(h), 6); } catch { return false; } }
        public static bool Restore(long h) { try { return ShowWindowAsync(new IntPtr(h), 9); } catch { return false; } }
    }

    // ------------------------------------------------------------------ scheduler state
    public sealed class Node
    {
        public string Id = "", Name = "", Os = "", Addr = ""; public int Cores = 1; public double MemGb; public bool HasKey = true, Win, Local;
        public HashSet<string> Tags = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        public bool Leased, RemoteBusy, Alive = true, Started; public string LeaseJob = "", Ver = ""; public long LastSeen, LeasedAt, LastProgress; public double AvgMs; public int Done, Failed, Load;
        public readonly ConcurrentQueue<string> Outbox = new ConcurrentQueue<string>();
        public readonly ConcurrentQueue<string> Cancels = new ConcurrentQueue<string>();
        public readonly SemaphoreSlim Signal = new SemaphoreSlim(0, 100000);
    }
    public sealed class Job
    {
        public string Id = "", Group = "", Title = "", Task = "", NodeWant = "", State = "waiting", Assigned = "", Result = "", Error = "";
        public List<string> Needs = new List<string>(), Tags = new List<string>(); public HashSet<string> Bad = new HashSet<string>();
        public int Weight = 1, Attempts; public long T0, T1, Created, ReadyAt; public string LastWhy = ""; public bool Noted, Waited;
    }

    public sealed class Hub
    {
        readonly object gate = new object();
        readonly Dictionary<string, Node> nodes = new Dictionary<string, Node>();
        readonly Dictionary<string, Job> jobs = new Dictionary<string, Job>();
        readonly List<Job> order = new List<Job>();
        readonly byte[] keys; TcpListener lsn; Thread acceptor, ticker; volatile bool stop;
        readonly ConcurrentDictionary<string, long> seen = new ConcurrentDictionary<string, long>();
        public readonly ConcurrentQueue<string> Events = new ConcurrentQueue<string>();
        readonly ConcurrentDictionary<string, long> warned = new ConcurrentDictionary<string, long>();
        public volatile int Refused; public volatile string LastRefused = "";
        public string MasterName = "", ShareKey = null; public int Port, DeadMs = 30000, Conns; public double LocalBias = 1.0;
        public Responder Beacon; public int UdpPort = Disco.UdpPort;
        // 45.3: a leased step must prove it started (a slave that is stuck at a prompt must not hold the whole job for ever), and must show sign of life
        public int StartMs = 60000, StallMs = 600000, GraceMs = 90000;
        public const string LocalId = "local";

        public Hub(string secret, string masterName)
        {
            keys = Wire.Keys(secret); MasterName = masterName;
            var n = new Node { Id = LocalId, Name = masterName, Local = true, Alive = true, HasKey = true };
            nodes[LocalId] = n;
        }
        public byte[] KeyBytes { get { return keys; } }
        // 45.2: a PC that reaches the master but is turned away is now VISIBLE (it used to be dropped silently): proves the network path works, shows what is wrong
        void Warn(string peer, string why)
        {
            Refused++; LastRefused = peer + ": " + why;
            long now = Wire.NowMs(); long last;
            if (warned.TryGetValue(peer + why, out last) && now - last < 30000) return;
            warned[peer + why] = now;
            Ev("Yellow", "a PC at " + peer + " reached this master but was refused: " + why);
        }
        void Ev(string color, string text) { Events.Enqueue(color + "|" + text); if (Events.Count > 500) { string x; Events.TryDequeue(out x); } }

        public void SetLocal(string name, string os, int cores, double mem, bool win, string[] tags)
        {
            lock (gate)
            {
                var n = nodes[LocalId]; n.Name = name; n.Os = os; n.Cores = Math.Max(1, cores); n.MemGb = mem; n.Win = win; n.LastSeen = Environment.TickCount64;
                n.Tags.Clear(); foreach (var t in tags) if (!string.IsNullOrWhiteSpace(t)) n.Tags.Add(t.Trim());
            }
        }
        public int Start(int port)
        {
            lsn = new TcpListener(IPAddress.Any, port); lsn.Start(64);
            Port = ((IPEndPoint)lsn.LocalEndpoint).Port;
            acceptor = new Thread(AcceptLoop) { IsBackground = true, Name = "cu45-accept" }; acceptor.Start();
            ticker = new Thread(TickLoop) { IsBackground = true, Name = "cu45-tick" }; ticker.Start();
            return Port;
        }
        public void Stop()
        {
            stop = true;
            try { if (Beacon != null) Beacon.Stop(); } catch { }
            try { lsn.Stop(); } catch { }
            lock (gate) foreach (var n in nodes.Values) try { n.Signal.Release(); } catch { }
        }
        void AcceptLoop()
        {
            while (!stop)
            {
                try
                {
                    var c = lsn.AcceptTcpClient();
                    if (Conns > 64) { c.Close(); continue; }
                    new Thread(() => Handle(c)) { IsBackground = true, Name = "cu45-conn" }.Start();
                }
                catch { if (stop) break; Thread.Sleep(50); }
            }
        }
        void TickLoop()
        {
            int n = 0;
            while (!stop)
            {
                Thread.Sleep(500);
                try
                {
                    Schedule();
                    if ((++n) % 120 == 0) { long old = Wire.NowMs() - 600000; foreach (var k in seen.Where(p => p.Value < old).Select(p => p.Key).ToList()) { long x; seen.TryRemove(k, out x); } }
                }
                catch { }
            }
        }

        // ---------------------------------------------------------------- network
        void Handle(TcpClient c)
        {
            Interlocked.Increment(ref Conns);
            try
            {
                c.NoDelay = true; var ns = c.GetStream(); ns.ReadTimeout = 15000; ns.WriteTimeout = 20000;
                string peer = ((IPEndPoint)c.Client.RemoteEndPoint).Address.ToString();
                while (!stop)
                {
                    var f = Wire.ReadFrame(ns, 4 << 20); if (f == null) break;
                    var p = Wire.Open(keys, f, "c2m"); if (p == null) { Warn(peer, "its pair code is different (or the data was altered) - on that PC: /cluster join <the code shown here>"); break; }
                    var req = JsonNode.Parse(p) as JsonObject; if (req == null) break;
                    long ts = Wire.Lng(req, "ts"); if (Math.Abs(Wire.NowMs() - ts) > 300000) { Warn(peer, "its clock differs from this PC by " + Math.Round(Math.Abs(Wire.NowMs() - ts) / 60000.0) + " minutes (max 5) - set the date/time automatically on both PCs"); break; }
                    string rid = Wire.Str(req, "rid"); if (rid == "" || !seen.TryAdd(rid, Wire.NowMs())) break;
                    JsonObject resp;
                    try { resp = Dispatch(req, peer); }
                    catch (Exception ex) { resp = new JsonObject(); resp["ok"] = false; resp["error"] = ex.Message; }
                    resp["rid"] = rid;
                    Wire.WriteFrame(ns, Wire.Seal(keys, Encoding.UTF8.GetBytes(resp.ToJsonString()), "m2c"));
                    ns.ReadTimeout = 90000;
                }
            }
            catch { }
            finally { Interlocked.Decrement(ref Conns); try { c.Close(); } catch { } }
        }

        JsonObject Dispatch(JsonObject req, string peer)
        {
            string op = Wire.Str(req, "op");
            var r = new JsonObject(); r["ok"] = true;
            if (op == "hello")
            {
                var inf = req["node"]; string id = Wire.Str(inf, "id"); if (id == "" || id == LocalId) throw new Exception("bad node id");
                lock (gate)
                {
                    Node n; bool isNew = !nodes.TryGetValue(id, out n); if (isNew) { n = new Node { Id = id }; nodes[id] = n; }
                    { string bn = Wire.Str(inf, "name"); if (bn == "") bn = "PC"; string nm = bn; int k = 2; var self = n; while (nodes.Values.Any(x => x != self && string.Equals(x.Name, nm, StringComparison.OrdinalIgnoreCase))) nm = bn + "-" + (k++); n.Name = nm; }
                    n.Os = Wire.Str(inf, "os"); n.Cores = (int)Math.Max(1, Wire.Lng(inf, "cores")); n.Addr = peer;
                    try { n.MemGb = inf["mem"].GetValue<double>(); } catch { }
                    n.Win = Wire.Bool(inf, "win"); n.Ver = Wire.Str(inf, "ver"); n.HasKey = Wire.Bool(inf, "hasKey"); n.Alive = true; n.LastSeen = Environment.TickCount64; n.RemoteBusy = false;
                    n.Tags.Clear(); try { foreach (var t in (JsonArray)inf["tags"]) n.Tags.Add(t.ToString()); } catch { }
                    if (n.Leased) { var j = jobs.ContainsKey(n.LeaseJob) ? jobs[n.LeaseJob] : null; n.Leased = false; if (j != null && j.State == "leased") Requeue(j, n, "node reconnected"); }
                    Ev("Cyan", (isNew ? "node joined: " : "node back: ") + n.Name + " (" + peer + ", " + n.Cores + " cores, " + Math.Round(n.MemGb) + " GB" + (n.HasKey ? "" : ", no API key yet") + ")");
                }
                r["master"] = MasterName; r["hb"] = 8000; r["ver"] = "45.3";
                Schedule();
                return r;
            }
            string nid = Wire.Str(req, "id"); Node node;
            lock (gate) { if (!nodes.TryGetValue(nid, out node) || node.Local) throw new Exception("unknown node, say hello first"); node.LastSeen = Environment.TickCount64; node.Alive = true; }
            if (op == "poll")
            {
                string cur = Wire.Str(req, "cur"); long wait = Math.Min(Math.Max(Wire.Lng(req, "wait"), 0), 15000);
                lock (gate)
                {
                    node.RemoteBusy = Wire.Bool(req, "busy"); node.Load = (int)Wire.Lng(req, "load"); bool hk = Wire.Bool(req, "hasKey");
                    if (hk != node.HasKey) node.HasKey = hk;
                    if (node.Leased && Wire.Bool(req, "started") && !node.Started) { node.Started = true; node.LastProgress = Environment.TickCount64; }
                    if (node.Leased && cur != node.LeaseJob && node.Outbox.IsEmpty && Environment.TickCount64 - node.LeasedAt > 8000 && jobs.ContainsKey(node.LeaseJob))
                    { var j = jobs[node.LeaseJob]; node.Leased = false; if (j.State == "leased") Requeue(j, node, "the node never started it"); }
                    try { var ls = req["lines"] as JsonArray; if (ls != null && ls.Count > 0) { node.LastProgress = Environment.TickCount64; foreach (var l in ls.Take(60)) Ev("DarkGray", "[" + node.Name + "] " + Wire.Cut(l.ToString(), 400)); } } catch { }
                }
                var jl = new JsonArray(); var cl = new JsonArray();
                string m; while (node.Outbox.TryDequeue(out m)) jl.Add(JsonNode.Parse(m));
                string cx; while (node.Cancels.TryDequeue(out cx)) cl.Add(cx);
                if (jl.Count == 0 && cl.Count == 0 && wait > 0)
                {
                    node.Signal.Wait((int)wait);
                    while (node.Outbox.TryDequeue(out m)) jl.Add(JsonNode.Parse(m));
                    while (node.Cancels.TryDequeue(out cx)) cl.Add(cx);
                }
                r["jobs"] = jl; r["cancel"] = cl;
                if (ShareKey != null && !node.HasKey) r["key"] = ShareKey;
                return r;
            }
            if (op == "report") { Report(nid, Wire.Str(req, "job"), Wire.Str(req, "state"), Wire.Str(req, "result"), Wire.Lng(req, "ms")); return r; }
            if (op == "bye") { lock (gate) { node.Alive = false; if (node.Leased && jobs.ContainsKey(node.LeaseJob)) { var j = jobs[node.LeaseJob]; node.Leased = false; if (j.State == "leased") Requeue(j, node, "node left"); } Ev("Yellow", "node left: " + node.Name); } return r; }
            throw new Exception("unknown op " + op);
        }

        // ---------------------------------------------------------------- jobs
        public void AddJob(string group, string id, string title, string task, string[] needs, string nodeWant, string[] tags, int weight)
        {
            lock (gate)
            {
                var j = new Job { Id = id, Group = group, Title = title, Task = task, NodeWant = nodeWant ?? "", Weight = Math.Min(Math.Max(weight, 1), 5), Created = Environment.TickCount64 };
                if (needs != null) j.Needs.AddRange(needs);
                if (tags != null) j.Tags.AddRange(tags.Where(t => !string.IsNullOrWhiteSpace(t)));
                jobs[id] = j; order.Add(j);
            }
        }
        // 45.3: the NAME decides who may run a step (the user named that PC); the TAGS only say who is best. Tags come from detection that can be wrong
        // (a browser installed in an odd place, a store app) and used to turn a runnable step into an instant, permanent failure.
        bool NameOk(Node n, Job j)
        {
            if (j.NodeWant != "" && n.Id != j.NodeWant)
            {
                // 45.1: an exact name beats a substring ("PC-1" must never pick "PC-10"); two computers can never share a name (made unique when they join)
                bool exact = nodes.Values.Any(x => string.Equals(x.Name, j.NodeWant, StringComparison.OrdinalIgnoreCase));
                if (exact ? !string.Equals(n.Name, j.NodeWant, StringComparison.OrdinalIgnoreCase) : n.Name.IndexOf(j.NodeWant, StringComparison.OrdinalIgnoreCase) < 0) return false;
            }
            return true;
        }
        bool TagsOk(Node n, Job j) { foreach (var t in j.Tags) if (!n.Tags.Contains(t)) return false; return true; }
        bool Match(Node n, Job j) { return NameOk(n, j) && TagsOk(n, j); }
        // why can nobody take this step? one honest sentence per PC that was a candidate by name
        string WhyNone(Job j)
        {
            var parts = new List<string>();
            foreach (var n in nodes.Values)
            {
                if (!NameOk(n, j)) continue;
                if (j.Bad.Contains(n.Id)) parts.Add(n.Name + ": already tried" + (j.LastWhy != "" ? " (" + j.LastWhy + ")" : ""));
                else if (!n.Alive) parts.Add(n.Name + ": offline (no heartbeat)");
                else if (!n.HasKey) parts.Add(n.Name + ": connected but has no DeepSeek API key (type any task once in THAT PC's window, or here: /cluster key share on)");
            }
            if (parts.Count == 0) parts.Add("no connected PC is called '" + j.NodeWant + "' (known: " + string.Join(", ", nodes.Values.Select(x => x.Name)) + ")");
            return string.Join("; ", parts);
        }
        double Speed(Node n)
        {
            var have = nodes.Values.Where(x => x.AvgMs > 0).ToList();
            if (n.AvgMs <= 0 || have.Count < 2) return 1.0;
            double mean = have.Average(x => x.AvgMs);
            return Math.Min(4.0, Math.Max(0.25, mean / n.AvgMs));
        }
        double Score(Node n) { return Speed(n) * (1.0 + n.Cores / 16.0) * (1.0 - Math.Min(n.Load, 90) / 200.0) * (n.Local ? LocalBias : 1.0); }
        string JobMsg(Job j)
        {
            var sb = new StringBuilder(j.Task);
            if (j.Needs.Count > 0)
            {
                sb.Append("\n\n[Results of the earlier steps this step depends on]");
                foreach (var d in j.Needs) { Job dj; if (jobs.TryGetValue(d, out dj)) sb.Append("\n- " + dj.Title + ": " + Wire.Cut(dj.Result, 1500)); }
            }
            var o = new JsonObject(); o["id"] = j.Id; o["title"] = j.Title; o["task"] = sb.ToString();
            return o.ToJsonString();
        }
        void Requeue(Job j, Node n, string why)
        {
            j.Bad.Add(n.Id); j.LastWhy = Wire.Cut(n.Name + ": " + why, 160);
            if (j.Attempts >= 2) { j.State = "failed"; j.Error = why + " (gave up after " + j.Attempts + " attempts)"; j.T1 = Environment.TickCount64; Ev("Red", "step failed: " + j.Title + " - " + j.Error); }
            else { j.State = "ready"; j.Assigned = ""; Ev("Yellow", "step re-queued: " + j.Title + " (" + why + ", was on " + n.Name + ")"); }
        }
        public void Schedule()
        {
            lock (gate)
            {
                long now = Environment.TickCount64;
                foreach (var n in nodes.Values)
                    if (!n.Local && n.Alive && now - n.LastSeen > DeadMs)
                    {
                        n.Alive = false; Ev("Yellow", "node lost (no heartbeat): " + n.Name);
                        if (n.Leased && jobs.ContainsKey(n.LeaseJob)) { var j = jobs[n.LeaseJob]; n.Leased = false; if (j.State == "leased") Requeue(j, n, "node lost"); }
                    }
                bool ch = true;
                while (ch)
                {
                    ch = false;
                    foreach (var j in order)
                    {
                        if (j.State != "waiting") continue;
                        bool ok = true, bad = false;
                        foreach (var d in j.Needs) { Job dj; if (!jobs.TryGetValue(d, out dj) || dj.State == "failed" || dj.State == "cancelled") bad = true; else if (dj.State != "done") ok = false; }
                        if (bad) { j.State = "cancelled"; j.Error = "a step it depends on did not finish"; j.T1 = now; ch = true; }
                        else if (ok) { j.State = "ready"; ch = true; }
                    }
                }
                // 45.3: supervise what is leased - a step that never starts, or goes silent, is taken back instead of holding the job for ever
                foreach (var ln in nodes.Values)
                {
                    if (ln.Local || !ln.Alive || !ln.Leased || !jobs.ContainsKey(ln.LeaseJob)) continue;
                    var lj = jobs[ln.LeaseJob]; if (lj.State != "leased") continue;
                    if (!ln.Started && ln.Ver != "" && now - ln.LeasedAt > StartMs)
                    {
                        ln.Leased = false; ln.Cancels.Enqueue(lj.Id); try { ln.Signal.Release(); } catch { }
                        Requeue(lj, ln, "it did not start the step within " + (StartMs / 1000) + " s (its window is waiting at a prompt, or its web-deck bridge is off)");
                    }
                    else if (ln.Started && now - ln.LastProgress > StallMs)
                    {
                        ln.Leased = false; ln.Cancels.Enqueue(lj.Id); try { ln.Signal.Release(); } catch { }
                        lj.State = "failed"; lj.Error = ln.Name + " showed no sign of life for " + (StallMs / 60000) + " min - the step was stopped"; lj.T1 = now; ln.Failed++; Ev("Red", "step failed: " + lj.Title + " - " + lj.Error);
                    }
                }
                foreach (var j in order.Where(x => x.State == "ready").OrderByDescending(x => x.Weight).ThenBy(x => x.Created).ToList())
                {
                    if (j.ReadyAt == 0) j.ReadyAt = now;
                    var pool = nodes.Values.Where(n => n.Alive && n.HasKey && !j.Bad.Contains(n.Id) && NameOk(n, j)).ToList();
                    var strict = pool.Where(n => TagsOk(n, j)).ToList();
                    if (pool.Count == 0)
                    {
                        // a PC that is only briefly away (reconnecting) or still waiting for its key gets a grace period instead of an instant failure
                        bool maybe = nodes.Values.Any(n => !n.Local && NameOk(n, j) && !j.Bad.Contains(n.Id));
                        if (maybe && now - j.ReadyAt < GraceMs)
                        {
                            if (!j.Waited) { j.Waited = true; Ev("Yellow", "step waiting: " + j.Title + " - " + WhyNone(j) + "  (waits up to " + (GraceMs / 1000) + " s)"); }
                            continue;
                        }
                        bool allTried = j.LastWhy != "" && !nodes.Values.Any(n => NameOk(n, j) && !j.Bad.Contains(n.Id));
                        j.State = "failed"; j.T1 = now;
                        j.Error = allTried ? "the step could not be completed - " + j.LastWhy + (j.Attempts > 1 ? " (tried " + j.Attempts + " times)" : "")
                                           : "no available computer can run it (wanted: " + (j.NodeWant == "" ? "any" : j.NodeWant) + ") - " + WhyNone(j);
                        Ev("Red", "step failed: " + j.Title + " - " + j.Error); continue;
                    }
                    // tags are a PREFERENCE: never turn a runnable step into a failure; the PC itself will say honestly if it really cannot do it
                    var cand = strict.Count > 0 ? strict : pool;
                    if (strict.Count == 0 && j.Tags.Count > 0 && !j.Noted) { j.Noted = true; Ev("Yellow", "no PC reports " + string.Join("+", j.Tags) + " - trying " + string.Join(", ", pool.Select(x => x.Name)) + " anyway (detection can be wrong; that PC says so if it cannot)"); }
                    Node best = null; double bs = -1;
                    foreach (var n in cand)
                    {
                        if (n.Leased || n.RemoteBusy) continue;
                        double s = Score(n); if (s > bs) { bs = s; best = n; }
                    }
                    if (best == null) continue;
                    j.State = "leased"; j.Assigned = best.Id; j.T0 = now; j.Attempts++;
                    best.Leased = true; best.LeaseJob = j.Id; best.LeasedAt = now; best.Started = false; best.LastProgress = now;
                    best.Outbox.Enqueue(JobMsg(j)); try { best.Signal.Release(); } catch { }
                    Ev("Cyan", "  -> " + j.Title + "  =>  " + best.Name);
                }
            }
        }
        public string TakeLocal()
        {
            string m; return nodes[LocalId].Outbox.TryDequeue(out m) ? m : null;
        }
        public void Report(string nodeId, string jobId, string state, string result, long ms)
        {
            lock (gate)
            {
                Node n; if (!nodes.TryGetValue(nodeId, out n)) return;
                Job j; if (!jobs.TryGetValue(jobId, out j)) return;
                if (n.LeaseJob == jobId) { n.Leased = false; n.LeaseJob = ""; }
                if (j.Assigned == nodeId && j.State == "leased")
                {
                    j.T1 = Environment.TickCount64; j.Result = result ?? "";
                    if (state == "done") { j.State = "done"; n.Done++; double per = Math.Max(1, ms) / (double)j.Weight; n.AvgMs = n.AvgMs <= 0 ? per : n.AvgMs * 0.7 + per * 0.3; }
                    else if (state == "stopped") { j.State = "cancelled"; j.Error = "stopped"; }
                    else { j.State = "failed"; j.Error = result ?? "error"; n.Failed++; }
                }
            }
            Schedule();
        }
        public void CancelGroup(string group)
        {
            lock (gate)
            {
                foreach (var j in order)
                {
                    if (j.Group != group) continue;
                    if (j.State == "waiting" || j.State == "ready") { j.State = "cancelled"; j.Error = "stopped"; j.T1 = Environment.TickCount64; }
                    else if (j.State == "leased")
                    {
                        Node n; if (nodes.TryGetValue(j.Assigned, out n) && !n.Local) { n.Cancels.Enqueue(j.Id); try { n.Signal.Release(); } catch { } }
                        j.State = "cancelled"; j.Error = "stopped"; j.T1 = Environment.TickCount64;
                    }
                }
            }
        }
        public bool GroupDone(string group)
        {
            lock (gate) { foreach (var j in order) if (j.Group == group && j.State != "done" && j.State != "failed" && j.State != "cancelled") return false; return true; }
        }
        public int AliveRemote(bool idleOnly)
        {
            lock (gate) return nodes.Values.Count(n => !n.Local && n.Alive && n.HasKey && (!idleOnly || (!n.Leased && !n.RemoteBusy)));
        }
        public string Jobs(string group)
        {
            var a = new JsonArray();
            lock (gate)
                foreach (var j in order)
                {
                    if (j.Group != group) continue;
                    var o = new JsonObject(); o["id"] = j.Id; o["title"] = j.Title; o["state"] = j.State; o["result"] = j.Result; o["error"] = j.Error;
                    Node n; o["node"] = (j.Assigned != "" && nodes.TryGetValue(j.Assigned, out n)) ? n.Name : ""; o["ms"] = j.T1 > 0 && j.T0 > 0 ? j.T1 - j.T0 : 0; o["attempts"] = j.Attempts;
                    a.Add(o);
                }
            return a.ToJsonString();
        }
        public string Nodes()
        {
            var a = new JsonArray(); long now = Environment.TickCount64;
            lock (gate)
                foreach (var n in nodes.Values)
                {
                    var o = new JsonObject(); o["id"] = n.Id; o["name"] = n.Name; o["os"] = n.Os; o["addr"] = n.Addr; o["cores"] = n.Cores; o["mem"] = Math.Round(n.MemGb, 1);
                    o["local"] = n.Local; o["alive"] = n.Alive; o["hasKey"] = n.HasKey; o["busy"] = n.Leased || n.RemoteBusy; o["done"] = n.Done; o["failed"] = n.Failed;
                    o["seen"] = n.Local ? 0 : (now - n.LastSeen) / 1000; o["speed"] = Math.Round(Speed(n), 2); o["tags"] = string.Join(",", n.Tags.OrderBy(t => t));
                    a.Add(o);
                }
            return a.ToJsonString();
        }
        public string NodeLine(int max)
        {
            lock (gate)
            {
                var sb = new StringBuilder();
                foreach (var n in nodes.Values.Where(x => x.Alive && x.HasKey).Take(max))
                    sb.Append("- " + n.Name + (n.Local ? " (the master, this PC)" : "") + ": " + n.Os + ", " + n.Cores + " cores, " + Math.Round(n.MemGb) + " GB, " + (n.Leased || n.RemoteBusy ? "BUSY" : "idle") + ", tags: " + string.Join(",", n.Tags.OrderBy(t => t)) + "\n");
                return sb.ToString();
            }
        }
    }

    // ------------------------------------------------------------------ slave side: one thread keeps the line to the master (PowerShell never blocks on the network)
    public sealed class Agent
    {
        readonly byte[] keys; readonly string nodeId; readonly JsonObject info; Thread th; volatile bool stop; TcpClient tc; NetworkStream ns;
        public volatile bool Connected, CancelFlag, LocalBusy, HasKey, Started; public long PendingAt; public int NoSinkMs = 20000; public volatile string MasterName = "", MasterAddr = "", Fault = "", CurId = "", CurTask = "", GotKey = null;
        public BlockingCollection<string> Sink; public volatile int Load; public int UdpPort = Disco.UdpPort;
        public readonly ConcurrentQueue<string> Lines = new ConcurrentQueue<string>(), Pending = new ConcurrentQueue<string>(), Events = new ConcurrentQueue<string>();
        readonly ConcurrentQueue<JsonObject> reports = new ConcurrentQueue<JsonObject>();
        readonly List<string> targets = new List<string>(); public bool AutoDiscover = true;
        readonly Dictionary<string, string> diag = new Dictionary<string, string>(); public volatile int Rounds; public volatile string Discovered = "";
        // "172.20.10.9", "172.20.10.9:17346", "a.b.c.d, e.f.g.h", "PC-NAME" -> normalised "host:port" list
        public static List<string> ParseTargets(string text, int defPort)
        {
            var l = new List<string>();
            foreach (var raw in (text ?? "").Split(new[] { ',', ';', ' ', '\t', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries))
            {
                string t = raw.Trim().Trim('<', '>', '[', ']', '"', '\''); int sl = t.IndexOf("://"); if (sl >= 0) t = t.Substring(sl + 3); t = t.TrimEnd('/');
                if (t == "") continue;
                int k = t.LastIndexOf(':'); int pr;
                if (k > 0 && int.TryParse(t.Substring(k + 1), out pr) && pr > 0 && pr < 65536) { } else t = t + ":" + defPort;
                if (!l.Contains(t)) l.Add(t);
            }
            return l;
        }
        public string Diag()
        {
            lock (diag) { return string.Join("\n", diag.Select(p => p.Key + "  ->  " + p.Value)); }
        }
        public static string Why(Exception e, string host)
        {
            var se = (e is AggregateException && e.InnerException != null ? e.InnerException : e) as SocketException;
            if (se != null)
            {
                if (se.SocketErrorCode == SocketError.ConnectionRefused) return "refused: the PC answers but no master listens on that port (is /cluster init running there? same port?)";
                if (se.SocketErrorCode == SocketError.HostNotFound || se.SocketErrorCode == SocketError.TryAgain) return "unknown host name " + host + " (use the IP address)";
                if (se.SocketErrorCode == SocketError.NetworkUnreachable || se.SocketErrorCode == SocketError.HostUnreachable) return "unreachable: not on the same network (Wi-Fi / hotspot / VPN?)";
                if (se.SocketErrorCode == SocketError.TimedOut) return "timed out: nothing answered - almost always the master's Windows Firewall (run /cluster fix there) or a different network";
            }
            return e.Message;
        }

        public Agent(string secret, string nodeId, string infoJson, string[] targets)
        {
            keys = Wire.Keys(secret); this.nodeId = nodeId; info = (JsonObject)JsonNode.Parse(infoJson); info["id"] = nodeId;
            if (targets != null) this.targets.AddRange(targets.Where(t => !string.IsNullOrWhiteSpace(t)));
            HasKey = Wire.Bool(info, "hasKey");
        }
        void Ev(string color, string t) { Events.Enqueue(color + "|" + t); if (Events.Count > 200) { string x; Events.TryDequeue(out x); } }
        public void Start() { th = new Thread(Loop) { IsBackground = true, Name = "cu45-agent" }; th.Start(); }
        public void Stop()
        {
            stop = true;
            try { if (Connected) { var o = new JsonObject(); o["op"] = "bye"; o["id"] = nodeId; Call(o, 2000); } } catch { }
            try { tc.Close(); } catch { }
        }
        // 45.3: the PowerShell side calls this the moment it really begins the step (the master supervises it)
        public void MarkStarted() { if (CurId != "") Started = true; }
        void DropPending(string id)
        {
            var keep = new List<string>(); string x;
            while (Pending.TryDequeue(out x)) { try { if (Wire.Str(JsonNode.Parse(x), "id") != id) keep.Add(x); } catch { } }
            foreach (var k in keep) Pending.Enqueue(k);
        }
        public void Finish(string state, string result, long ms)
        {
            var o = new JsonObject(); o["op"] = "report"; o["id"] = nodeId; o["job"] = CurId; o["state"] = state; o["result"] = Wire.Cut(result, 6000); o["ms"] = ms;
            reports.Enqueue(o);
        }
        JsonObject Call(JsonObject o, int timeoutMs)
        {
            string rid = Wire.Rid(); o["rid"] = rid; o["ts"] = Wire.NowMs();
            ns.ReadTimeout = timeoutMs;
            Wire.WriteFrame(ns, Wire.Seal(keys, Encoding.UTF8.GetBytes(o.ToJsonString()), "c2m"));
            var f = Wire.ReadFrame(ns, 4 << 20);
            if (f == null) throw new Exception("the master closed the connection (it was stopped - or the pair code is wrong - or the PC clocks differ by more than 5 minutes)");
            var p = Wire.Open(keys, f, "m2c"); if (p == null) throw new Exception("the master's answer failed verification");
            var r = JsonNode.Parse(p) as JsonObject;
            if (r == null || Wire.Str(r, "rid") != rid) throw new Exception("mismatched answer");
            if (!Wire.Bool(r, "ok")) throw new Exception(Wire.Str(r, "error"));
            return r;
        }
        bool TryConnect(string target)
        {
            try
            {
                string hp = target.Split('|')[0]; int k = hp.LastIndexOf(':'); string host = hp.Substring(0, k); int port = int.Parse(hp.Substring(k + 1));
                var c = new TcpClient(); c.NoDelay = true;
                var t = c.ConnectAsync(host, port);
                bool fin; try { fin = t.Wait(3000); } catch (Exception ce) { try { c.Close(); } catch { } string w = Why(ce, host); lock (diag) diag[hp] = w; Fault = hp + " " + w; return false; }
                if (!fin || !c.Connected) { try { c.Close(); } catch { } string w = Why(new SocketException((int)SocketError.TimedOut), host); lock (diag) diag[hp] = w; Fault = hp + " " + w; return false; }
                tc = c; ns = c.GetStream(); ns.WriteTimeout = 10000;
                var hello = new JsonObject(); hello["op"] = "hello"; var ni = (JsonObject)JsonNode.Parse(info.ToJsonString()); ni["hasKey"] = HasKey; hello["node"] = ni;
                var r = Call(hello, 8000);
                MasterName = Wire.Str(r, "master"); MasterAddr = hp; Connected = true; Fault = ""; lock (diag) { diag.Clear(); diag[hp] = "connected"; }
                Ev("Green", "connected to master " + MasterName + " (" + hp + ")");
                return true;
            }
            catch (Exception e) { Fault = e.Message; try { string hp2 = target.Split('|')[0]; lock (diag) diag[hp2] = "reached, but refused the handshake: " + e.Message; } catch { } try { tc.Close(); } catch { } return false; }
        }
        public void AddTarget(string t) { lock (targets) { if (!targets.Contains(t)) targets.Insert(0, t); } }
        void Loop()
        {
            int back = 1000; bool first = true;
            while (!stop)
            {
                try
                {
                    bool ok = false; string[] ts; lock (targets) ts = targets.ToArray();
                    foreach (var t in ts) if (TryConnect(t)) { ok = true; break; }
                    if (!ok && AutoDiscover)
                    {
                        var fl = Disco.Find(keys, first ? 2200 : 1400, UdpPort);
                        Discovered = fl.Count == 0 ? "" : string.Join(", ", fl);
                        foreach (var f in fl) { AddTarget(f); if (TryConnect(f)) { ok = true; break; } }
                        if (fl.Count == 0) lock (diag) diag["(UDP discovery)"] = "no master answered the broadcast - give the address:  /cluster join <code> <master IP>   (routers / hotspots / firewalls often block broadcasts)";
                    }
                    first = false; Rounds++;
                    if (!ok) { for (int i = 0; i < back / 100 && !stop; i++) Thread.Sleep(100); back = Math.Min(back * 2, 10000); continue; }
                    back = 1000;
                    while (!stop)
                    {
                        JsonObject rp;
                        while (reports.TryDequeue(out rp)) { try { Call(rp, 10000); } catch { reports.Enqueue(rp); throw; } if (Wire.Str(rp, "job") == CurId) { CurId = ""; CurTask = ""; CancelFlag = false; Started = false; } }
                        // 45.3: a step that cannot be delivered (no web-deck bridge on this PC) is reported at once instead of leaving the master waiting
                        if (CurId != "" && !Started && Sink == null && !Pending.IsEmpty && Environment.TickCount64 - PendingAt > NoSinkMs)
                        { string dx; while (Pending.TryDequeue(out dx)) { } Finish("error", "this PC cannot receive steps: its web-deck bridge is not running (is CU44=off set? start CU again without it)", 0); }
                        string pj; while (Sink != null && Pending.TryPeek(out pj)) { if (!Sink.TryAdd(pj)) break; Pending.TryDequeue(out pj); }
                        var po = new JsonObject(); po["op"] = "poll"; po["id"] = nodeId; po["cur"] = CurId; po["busy"] = LocalBusy || CurId != ""; po["load"] = Load; po["hasKey"] = HasKey; po["started"] = Started && CurId != "";
                        po["wait"] = (CurId != "" || !Pending.IsEmpty || !reports.IsEmpty) ? 600 : 6000;
                        var la = new JsonArray(); string ln; int cnt = 0; while (cnt++ < 60 && Lines.TryDequeue(out ln)) la.Add(ln); po["lines"] = la;
                        var r = Call(po, 25000);
                        var jobsA = r["jobs"] as JsonArray;
                        if (jobsA != null) foreach (var jn in jobsA)
                        {
                            string id = Wire.Str(jn, "id"), task = Wire.Str(jn, "task");
                            var item = new JsonObject(); item["text"] = task; item["from"] = "cluster"; item["name"] = Wire.Str(jn, "title"); item["id"] = id;
                            CancelFlag = false; Started = false; PendingAt = Environment.TickCount64; CurId = id; CurTask = task; Pending.Enqueue(item.ToJsonString());
                            Ev("Cyan", "job received: " + Wire.Str(jn, "title"));
                        }
                        var ca = r["cancel"] as JsonArray;
                        if (ca != null) foreach (var cj in ca) if (cj.ToString() == CurId && CurId != "")
                        {
                            Ev("Yellow", "the master cancelled the current job");
                            if (!Started) { DropPending(CurId); CurId = ""; CurTask = ""; CancelFlag = false; }   // never started: it must not start later, after the master gave it to someone else
                            else CancelFlag = true;
                        }
                        string k2 = Wire.Str(r, "key"); if (k2 != "" && !HasKey) GotKey = k2;
                    }
                }
                catch (Exception e)
                {
                    if (stop) break;
                    Connected = false; Fault = e.Message; Ev("Yellow", "line to the master lost: " + e.Message + " - reconnecting");
                    try { tc.Close(); } catch { }
                    Thread.Sleep(1000);
                }
            }
            Connected = false;
        }
    }
}
