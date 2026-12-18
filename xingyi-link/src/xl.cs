using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

// XingYi Link (xl) - one self-contained C# unit, compiled once by xl.ps1 and cached.
//   Pass     the "password": 12-byte secret + port + up to 3 IPv4 addresses + CRC, base32, typed/pasted as  XL-XXXXX-XXXXX-...
//   Wire     AES-256-GCM per frame (key from the password) - nothing readable on the network, a wrong password = nothing decrypts
//   Cap      Windows screen grab: DPI aware, StretchBlt straight to the target size, mouse cursor drawn, change detection, JPEG
//   Sharer   slave side: tiny TCP server, one capture loop per viewer, adaptive quality, settle frame (sharp text when the screen stops moving)
//   Link     host side: one persistent connection per slave (tries every IP in parallel), auto reconnect
//   Hub      host side: loopback web server (viewer page + MJPEG per slave, no polling)
//   Own / Beacon / Gate / Player / Sink   Kaggle clone voice: owner credentials, address lookup, streaming speak, WinMM playback, local say-server
namespace XL
{
    public static class U
    {
        public static byte[] Hmac(byte[] key, string s) { return HMACSHA256.HashData(key, Encoding.UTF8.GetBytes(s)); }
        public static byte[] Hmac(byte[] key, byte[] m) { return HMACSHA256.HashData(key, m); }
        public static string Hex(byte[] b) { return Convert.ToHexString(b).ToLowerInvariant(); }
        public static long Now { get { return DateTimeOffset.UtcNow.ToUnixTimeSeconds(); } }
        public static string Js(object o) { return JsonSerializer.Serialize(o); }
        public static bool IsWin { get { return RuntimeInformation.IsOSPlatform(OSPlatform.Windows); } }
        public static string Q(string q, string k)
        {
            if (string.IsNullOrEmpty(q)) return "";
            foreach (var part in q.TrimStart('?').Split('&'))
            {
                int i = part.IndexOf('=');
                if (i > 0 && part.Substring(0, i) == k) return Uri.UnescapeDataString(part.Substring(i + 1).Replace('+', ' '));
            }
            return "";
        }
        public static int Clamp(int v, int lo, int hi) { return v < lo ? lo : v > hi ? hi : v; }
        public static int Int(string s, int d) { int v; return int.TryParse(s, out v) ? v : d; }
        public static void ReadExact(Stream s, byte[] b, int n)
        {
            int got = 0;
            while (got < n) { int r = s.Read(b, got, n - got); if (r <= 0) throw new IOException("connection closed"); got += r; }
        }
        // reads an HTTP head (up to the blank line); returns null when the peer closed / sent too much
        public static string ReadHead(Stream s, out byte[] rest)
        {
            var buf = new byte[16384]; int have = 0; rest = new byte[0];
            while (have < buf.Length)
            {
                int r = s.Read(buf, have, buf.Length - have); if (r <= 0) return null; have += r;
                for (int i = 3; i < have; i++)
                    if (buf[i] == 10 && buf[i - 1] == 13 && buf[i - 2] == 10 && buf[i - 3] == 13)
                    {
                        rest = new byte[have - i - 1]; Buffer.BlockCopy(buf, i + 1, rest, 0, rest.Length);
                        return Encoding.UTF8.GetString(buf, 0, i - 3);
                    }
            }
            return null;
        }
        public static void Send(Stream s, int code, string type, byte[] body, string extra = "")
        {
            string st = code == 200 ? "OK" : code == 204 ? "No Content" : code == 400 ? "Bad Request" : code == 401 ? "Unauthorized" : code == 403 ? "Forbidden" : code == 404 ? "Not Found" : code == 503 ? "Service Unavailable" : "Error";
            var h = Encoding.ASCII.GetBytes("HTTP/1.1 " + code + " " + st + "\r\nContent-Type: " + type + "\r\nContent-Length: " + body.Length + "\r\nCache-Control: no-store\r\nConnection: close\r\n" + extra + "\r\n");
            s.Write(h, 0, h.Length); if (body.Length > 0) s.Write(body, 0, body.Length); s.Flush();
        }
        public static void SendJson(Stream s, int code, object o) { Send(s, code, "application/json; charset=utf-8", Encoding.UTF8.GetBytes(Js(o))); }
    }

    // ------------------------------------------------------------------------------------------------------ password
    public sealed class Pass
    {
        public byte[] Key = new byte[12]; public int Port; public List<string> Ips = new List<string>();
        const string A = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        public static Pass New(int port, string[] ips)
        {
            var p = new Pass { Port = port }; RandomNumberGenerator.Fill(p.Key); p.Ips = ips.Take(3).ToList(); return p;
        }
        static byte Crc(byte[] d, int n)
        {
            byte c = 0;
            for (int i = 0; i < n; i++) { c ^= d[i]; for (int k = 0; k < 8; k++) c = (byte)((c & 0x80) != 0 ? ((c << 1) ^ 0x07) : (c << 1)); }
            return c;
        }
        public static string B32(byte[] d)
        {
            var sb = new StringBuilder(); int bits = 0, acc = 0;
            foreach (var b in d) { acc = (acc << 8) | b; bits += 8; while (bits >= 5) { sb.Append(A[(acc >> (bits - 5)) & 31]); bits -= 5; } acc &= (1 << bits) - 1; }
            if (bits > 0) sb.Append(A[(acc << (5 - bits)) & 31]);
            return sb.ToString();
        }
        public static byte[] UnB32(string s)
        {
            var o = new List<byte>(); int bits = 0, acc = 0;
            foreach (char ch in s) { int v = A.IndexOf(ch); if (v < 0) return null; acc = (acc << 5) | v; bits += 5; if (bits >= 8) { o.Add((byte)((acc >> (bits - 8)) & 255)); bits -= 8; } acc &= (1 << bits) - 1; }
            return o.ToArray();
        }
        public static Pass FromKey(byte[] key12, int port, string[] ips)
        {
            var p = new Pass { Port = port }; Buffer.BlockCopy(key12, 0, p.Key, 0, 12); p.Ips = ips.Take(3).ToList(); return p;
        }
        public string Encode()
        {
            var m = new List<byte>(); m.Add((byte)(0x10 | Ips.Count)); m.Add((byte)(Port >> 8)); m.Add((byte)Port); m.AddRange(Key);
            foreach (var ip in Ips) m.AddRange(IPAddress.Parse(ip).GetAddressBytes());
            m.Add(Crc(m.ToArray(), m.Count));
            string s = B32(m.ToArray()); var parts = new List<string>();
            for (int i = 0; i < s.Length; i += 5) parts.Add(s.Substring(i, Math.Min(5, s.Length - i)));
            return "XL-" + string.Join("-", parts);
        }
        public static Pass Decode(string text, out string err)
        {
            err = ""; string t = (text ?? "").Trim().ToUpperInvariant();
            if (t.StartsWith("XL-") || t.StartsWith("XL ")) t = t.Substring(3);
            var sb = new StringBuilder();
            foreach (char c in t) { if (c == '0') sb.Append('O'); else if (c == '1') sb.Append('I'); else if (c == '8') sb.Append('B'); else if ((c >= 'A' && c <= 'Z') || (c >= '2' && c <= '7')) sb.Append(c); }
            var d = UnB32(sb.ToString());
            if (d == null || d.Length < 17) { err = "密码太短或含有不属于密码的字符(请完整复制 XL- 开头的整行)"; return null; }
            int n = d[0] & 15; int need = 1 + 2 + 12 + 4 * n + 1;
            if ((d[0] >> 4) != 1 || n > 3 || d.Length < need) { err = "密码版本不对或被截断"; return null; }
            if (Crc(d, need - 1) != d[need - 1]) { err = "密码校验失败: 有字符复制错了或少了(请重新完整复制)"; return null; }
            var p = new Pass { Port = (d[1] << 8) | d[2] }; Buffer.BlockCopy(d, 3, p.Key, 0, 12);
            for (int i = 0; i < n; i++) p.Ips.Add(new IPAddress(new[] { d[15 + 4 * i], d[16 + 4 * i], d[17 + 4 * i], d[18 + 4 * i] }).ToString());
            return p;
        }
        public string Id { get { return U.Hex(Key).Substring(0, 8); } }
    }

    public static class Wire
    {
        public static byte[] EncKey(byte[] k12) { return U.Hmac(k12, "xl-enc"); }
        public static byte[] TokKey(byte[] k12) { return U.Hmac(k12, "xl-tok"); }
        public static string Token(byte[] k12, long ts) { return U.Hex(U.Hmac(TokKey(k12), "view|" + ts)); }
        // frame = u32 BE (12 + 16 + n) | nonce 12 | tag 16 | cipher n ; plain = type u8 | payload
        public static void Write(Stream s, byte[] encKey, byte type, byte[] payload)
        {
            var plain = new byte[1 + payload.Length]; plain[0] = type; Buffer.BlockCopy(payload, 0, plain, 1, payload.Length);
            var nonce = new byte[12]; RandomNumberGenerator.Fill(nonce); var tag = new byte[16]; var ct = new byte[plain.Length];
            using (var g = new AesGcm(encKey)) g.Encrypt(nonce, plain, ct, tag);
            int len = 28 + ct.Length; var o = new byte[4 + len];
            o[0] = (byte)(len >> 24); o[1] = (byte)(len >> 16); o[2] = (byte)(len >> 8); o[3] = (byte)len;
            Buffer.BlockCopy(nonce, 0, o, 4, 12); Buffer.BlockCopy(tag, 0, o, 16, 16); Buffer.BlockCopy(ct, 0, o, 32, ct.Length);
            s.Write(o, 0, o.Length);
        }
        public static byte[] Read(Stream s, byte[] encKey, out byte type)
        {
            var h = new byte[4]; U.ReadExact(s, h, 4); int len = (h[0] << 24) | (h[1] << 16) | (h[2] << 8) | h[3];
            if (len < 29 || len > 16 * 1024 * 1024) throw new IOException("bad frame length");
            var b = new byte[len]; U.ReadExact(s, b, len);
            var nonce = new byte[12]; var tag = new byte[16]; var ct = new byte[len - 28];
            Buffer.BlockCopy(b, 0, nonce, 0, 12); Buffer.BlockCopy(b, 12, tag, 0, 16); Buffer.BlockCopy(b, 28, ct, 0, ct.Length);
            var plain = new byte[ct.Length];
            try { using (var g = new AesGcm(encKey)) g.Decrypt(nonce, ct, tag, plain); }
            catch (CryptographicException) { throw new IOException("decrypt failed (wrong password?)"); }
            type = plain[0]; var o = new byte[plain.Length - 1]; Buffer.BlockCopy(plain, 1, o, 0, o.Length); return o;
        }
    }

    // ------------------------------------------------------------------------------------------------------ screen capture (Windows)
    public sealed class Cap : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)] struct BIH { public int Size, W, H; public short Planes, Bits; public int Comp, ImgSize, Xpm, Ypm, Used, Imp; }
        [StructLayout(LayoutKind.Sequential)] struct BMI { public BIH H; public uint C0; }
        [StructLayout(LayoutKind.Sequential)] struct PT { public int X, Y; }
        [StructLayout(LayoutKind.Sequential)] struct CI { public int Size, Flags; public IntPtr Cur; public PT Pos; }
        [StructLayout(LayoutKind.Sequential)] struct II { public bool Icon; public int HX, HY; public IntPtr Mask, Color; }
        [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
        [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
        [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
        [DllImport("user32.dll")] static extern bool GetCursorInfo(ref CI ci);
        [DllImport("user32.dll")] static extern bool GetIconInfo(IntPtr h, out II ii);
        [DllImport("user32.dll")] static extern bool DrawIconEx(IntPtr dc, int x, int y, IntPtr ic, int cx, int cy, int step, IntPtr br, int fl);
        [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr v);
        [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
        [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, ref BMI bi, uint usage, out IntPtr bits, IntPtr sec, uint off);
        [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
        [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
        [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
        [DllImport("gdi32.dll")] static extern int SetStretchBltMode(IntPtr dc, int m);
        [DllImport("gdi32.dll")] static extern bool StretchBlt(IntPtr d, int x, int y, int w, int h, IntPtr s, int sx, int sy, int sw, int sh, uint rop);
        [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
        static bool dpi; static ImageCodecInfo jpgEnc;
        IntPtr mdc, dib, old, bits; int dw, dh; byte[] copy;
        public int ScreenW, ScreenH, W, H;

        public static void Prepare() { if (!dpi) { dpi = true; try { SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { } } }
        public static void Size(out int w, out int h) { Prepare(); w = GetSystemMetrics(0); h = GetSystemMetrics(1); }

        // grabs the primary screen scaled to <= maxW wide. false = nothing to grab (locked screen / secure desktop)
        public bool Grab(int maxW, out ulong sig)
        {
            sig = 0; Prepare();
            int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1); if (sw <= 0 || sh <= 0) return false;
            ScreenW = sw; ScreenH = sh;
            double k = Math.Min(1.0, (double)Math.Max(160, maxW) / sw);
            int w = Math.Max(160, ((int)(sw * k)) & ~1), h = Math.Max(90, ((int)(sh * k)) & ~1);
            if (mdc == IntPtr.Zero || w != dw || h != dh)
            {
                Free(); var bi = new BMI(); bi.H.Size = 40; bi.H.W = w; bi.H.H = -h; bi.H.Planes = 1; bi.H.Bits = 32;
                IntPtr sdc0 = GetDC(IntPtr.Zero);
                try { mdc = CreateCompatibleDC(sdc0); dib = CreateDIBSection(sdc0, ref bi, 0, out bits, IntPtr.Zero, 0); }
                finally { ReleaseDC(IntPtr.Zero, sdc0); }
                if (mdc == IntPtr.Zero || dib == IntPtr.Zero) { Free(); return false; }
                old = SelectObject(mdc, dib); dw = w; dh = h; copy = new byte[w * h * 4];
            }
            W = w; H = h;
            IntPtr sdc = GetDC(IntPtr.Zero); bool ok;
            try
            {
                SetStretchBltMode(mdc, k < 1.0 ? 4 : 3);
                ok = StretchBlt(mdc, 0, 0, w, h, sdc, 0, 0, sw, sh, 0x40CC0020u);
            }
            finally { ReleaseDC(IntPtr.Zero, sdc); }
            if (!ok) return false;
            try
            {
                var ci = new CI(); ci.Size = Marshal.SizeOf(typeof(CI));
                if (GetCursorInfo(ref ci) && (ci.Flags & 1) != 0)
                {
                    II ii; int hx = 0, hy = 0;
                    if (GetIconInfo(ci.Cur, out ii)) { hx = ii.HX; hy = ii.HY; if (ii.Mask != IntPtr.Zero) DeleteObject(ii.Mask); if (ii.Color != IntPtr.Zero) DeleteObject(ii.Color); }
                    int cs = Math.Max(12, (int)(GetSystemMetrics(13) * k));
                    DrawIconEx(mdc, (int)((ci.Pos.X - hx) * k), (int)((ci.Pos.Y - hy) * k), ci.Cur, cs, cs, 0, IntPtr.Zero, 3);
                }
            }
            catch { }
            Marshal.Copy(bits, copy, 0, copy.Length);
            ulong h64 = 1469598103934665603UL; var u = MemoryMarshal.Cast<byte, ulong>(copy);
            for (int i = 0; i < u.Length; i++) { h64 ^= u[i]; h64 *= 1099511628211UL; }
            sig = h64; return true;
        }
        public byte[] Jpeg(int quality)
        {
            if (jpgEnc == null) jpgEnc = ImageCodecInfo.GetImageEncoders().First(e => e.MimeType == "image/jpeg");
            using (var bmp = new Bitmap(dw, dh, dw * 4, PixelFormat.Format32bppRgb, bits))
            using (var ep = new EncoderParameters(1))
            using (var ms = new MemoryStream(64 * 1024))
            {
                ep.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, (long)U.Clamp(quality, 10, 98));
                bmp.Save(ms, jpgEnc, ep); return ms.ToArray();
            }
        }
        void Free()
        {
            if (mdc != IntPtr.Zero) { if (old != IntPtr.Zero) SelectObject(mdc, old); DeleteDC(mdc); }
            if (dib != IntPtr.Zero) DeleteObject(dib);
            mdc = dib = old = bits = IntPtr.Zero; dw = dh = 0;
        }
        public void Dispose() { Free(); }
    }

    // ------------------------------------------------------------------------------------------------------ slave: share the screen
    public sealed class Sharer
    {
        public byte[] Key; public int Port; public string Name = Environment.MachineName; public volatile bool Stopped;
        public volatile string LastError = ""; public int Viewers; public long Frames, Bytes;
        public byte[] TestJpg;                      // test hook: this picture is sent instead of grabbing the screen (whole path testable on any OS)
        public volatile string LastViewer = "";
        TcpListener lsn; Thread acc; byte[] enc;
        const int MaxViewers = 4;

        public Sharer(byte[] key12) { Key = key12; enc = Wire.EncKey(key12); }
        public int Start(int first, int last)
        {
            Exception lastEx = null;
            for (int p = first; p <= last; p++)
            {
                try { lsn = new TcpListener(IPAddress.Any, p); lsn.Start(16); Port = p; break; }
                catch (SocketException e) { lastEx = e; lsn = null; }
            }
            if (lsn == null) throw new IOException("no free port in " + first + "-" + last + ": " + (lastEx == null ? "" : lastEx.Message));
            acc = new Thread(AcceptLoop) { IsBackground = true, Name = "xl-share" }; acc.Start();
            return Port;
        }
        public void Stop() { Stopped = true; try { lsn.Stop(); } catch { } }
        void AcceptLoop()
        {
            if (U.IsWin) { try { Cap.SetThreadExecutionState(0x80000001u | 0x00000002u); } catch { } }   // keep the PC awake while it is shared (this thread lives as long as the sharing)
            while (!Stopped)
            {
                TcpClient c;
                try { c = lsn.AcceptTcpClient(); } catch { if (Stopped) return; Thread.Sleep(100); continue; }
                var cc = c; var t = new Thread(() => { try { Serve(cc); } catch (Exception e) { LastError = e.Message; } finally { try { cc.Close(); } catch { } } }) { IsBackground = true, Name = "xl-viewer" }; t.Start();
            }
        }
        void Serve(TcpClient c)
        {
            c.NoDelay = true; c.SendTimeout = 10000; c.ReceiveTimeout = 6000;
            var ns = c.GetStream(); byte[] rest; string head = U.ReadHead(ns, out rest); if (head == null) return;
            string line = head.Split('\n')[0].Trim(); var sp = line.Split(' '); if (sp.Length < 2) return;
            string path = sp[1], q = ""; int qi = path.IndexOf('?'); if (qi >= 0) { q = path.Substring(qi + 1); path = path.Substring(0, qi); }
            long ts = 0; long.TryParse(U.Q(q, "ts"), out ts); string tk = U.Q(q, "tk");
            long skew = U.Now - ts;
            if (!CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(tk), Encoding.ASCII.GetBytes(Wire.Token(Key, ts))) || Math.Abs(skew) > 1800)
            {
                LastError = Math.Abs(skew) > 1800 ? "a viewer's clock differs by " + skew + " s" : "a viewer used a wrong password";
                U.SendJson(ns, 401, new { error = "wrong password or clocks differ", now = U.Now }); return;
            }
            if (path == "/xl/ping") { U.SendJson(ns, 200, new { xl = 1, name = Name, viewers = Viewers }); return; }
            if (path != "/xl/stream") { U.SendJson(ns, 404, new { error = "not found" }); return; }
            if (Interlocked.Increment(ref Viewers) > MaxViewers) { Interlocked.Decrement(ref Viewers); U.SendJson(ns, 503, new { error = "too many viewers" }); return; }
            try
            {
                LastViewer = ((IPEndPoint)c.Client.RemoteEndPoint).Address.ToString();
                var hd = Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"); ns.Write(hd, 0, hd.Length);
                RunStream(ns, U.Clamp(U.Int(U.Q(q, "w"), 1280), 320, 3840), U.Clamp(U.Int(U.Q(q, "q"), 60), 25, 92), U.Clamp(U.Int(U.Q(q, "f"), 15), 1, 30));
            }
            finally { Interlocked.Decrement(ref Viewers); }
        }
        void RunStream(Stream ns, int reqW, int reqQ, int fps)
        {
            using (var cap = new Cap())
            {
                int sw = 0, sh = 0; if (TestJpg == null && U.IsWin) Cap.Size(out sw, out sh); else { sw = 1280; sh = 720; }
                string os = RuntimeInformation.OSDescription;
                Wire.Write(ns, enc, 1, Encoding.UTF8.GetBytes(U.Js(new { name = Name, user = Environment.UserName, w = sw, h = sh, os = os, v = "xl1" })));
                double scale = 1.0; int curQ = reqQ; int interval = 1000 / fps;
                ulong lastSig = 0; bool have = false, settled = true; int still = 0; var clock = Stopwatch.StartNew(); long lastSend = 0, lastLock = 0;
                while (!Stopped)
                {
                    long t0 = clock.ElapsedMilliseconds; bool sent = false; int w = 0, h = 0; byte[] jpg = null; ulong sig = 0; bool ok = true;
                    if (TestJpg != null) { jpg = TestJpg; w = 1280; h = 720; sig = (ulong)(t0 / 1500); }
                    else { ok = cap.Grab((int)(reqW * scale), out sig); w = cap.W; h = cap.H; }
                    if (!ok)
                    {
                        if (t0 - lastLock > 1000) { Wire.Write(ns, enc, 3, Encoding.UTF8.GetBytes("{\"state\":\"locked\"}")); lastLock = t0; }
                        Thread.Sleep(400); continue;
                    }
                    if (have && sig == lastSig)
                    {
                        still++;
                        if (!settled && still >= 3)
                        {
                            // the screen stopped moving: one sharp frame (full width, higher quality) so text is readable
                            if (TestJpg == null) { ulong s2; if (cap.Grab(reqW, out s2)) { jpg = cap.Jpeg(Math.Min(92, reqQ + 22)); w = cap.W; h = cap.H; } } else jpg = TestJpg;
                            if (jpg != null) { SendFrame(ns, jpg); sent = true; }
                            settled = true;
                        }
                        else if (t0 - lastSend > 1500) { Wire.Write(ns, enc, 3, Encoding.UTF8.GetBytes("{\"state\":\"idle\"}")); lastSend = t0; }
                    }
                    else
                    {
                        if (TestJpg == null) jpg = cap.Jpeg(curQ);
                        SendFrame(ns, jpg); sent = true; lastSig = sig; have = true; settled = false; still = 0;
                    }
                    long el = clock.ElapsedMilliseconds - t0;
                    if (sent)
                    {
                        lastSend = clock.ElapsedMilliseconds;
                        if (el > 350) { scale = Math.Max(0.5, scale * 0.8); curQ = Math.Max(35, curQ - 8); }          // slow link / busy PC: smaller + lighter
                        else if (el < 90 && (scale < 1.0 || curQ < reqQ)) { scale = Math.Min(1.0, scale * 1.06); curQ = Math.Min(reqQ, curQ + 2); }
                    }
                    int rest = interval - (int)(clock.ElapsedMilliseconds - t0); if (rest > 0) Thread.Sleep(rest);
                }
            }
        }
        void SendFrame(Stream ns, byte[] jpg) { Wire.Write(ns, enc, 2, jpg); Frames++; Bytes += jpg.Length; }
    }

    // ------------------------------------------------------------------------------------------------------ host: one connection per slave
    public sealed class Link
    {
        public string Id, Name = "", State = "connecting", Err = "", Preset = "auto", Ip = "", PassText = "", User = "", Os = "";
        public byte[] Key; public int Port; public string[] Ips;
        public byte[] Jpg; public long Seq; public int SW, SH; public double Fps, Kbps; public long LastFrame, Frames, Bytes;
        public bool Removed; public readonly object Lock = new object();
        volatile bool stop; volatile int ver; Thread th;

        public void Start() { th = new Thread(Loop) { IsBackground = true, Name = "xl-link-" + Id }; th.Start(); }
        public void Stop() { stop = true; lock (Lock) { Removed = true; Monitor.PulseAll(Lock); } }
        public void Reconnect() { ver++; }
        void Loop()
        {
            int back = 500;
            while (!stop)
            {
                try { Session(); back = 500; }
                catch (Exception e) { if (!stop) { Err = e.Message; } }
                if (stop) break;
                State = "reconnecting";
                for (int i = 0; i < back / 100 && !stop; i++) Thread.Sleep(100);
                back = Math.Min(5000, back * 2);
            }
        }
        TcpClient Connect()
        {
            var list = Ips.Select(ip => { var t = new TcpClient(AddressFamily.InterNetwork); return new { ip, t, task = t.ConnectAsync(ip, Port) }; }).ToList();
            var pending = list.Select(x => (Task)x.task).ToList(); TcpClient win = null; string wip = ""; var sw = Stopwatch.StartNew();
            while (pending.Count > 0 && win == null && sw.ElapsedMilliseconds < 4000)
            {
                int i = Task.WaitAny(pending.ToArray(), 500); if (i < 0) continue;
                var d = pending[i]; pending.RemoveAt(i); var it = list.First(x => (Task)x.task == d);
                if (d.Status == TaskStatus.RanToCompletion && it.t.Connected) { win = it.t; wip = it.ip; }
                else { var ignore = d.Exception; }
            }
            foreach (var x in list) if (x.t != win) { try { x.t.Dispose(); } catch { } }
            if (win == null) throw new IOException("连不上 " + string.Join(" / ", Ips) + ":" + Port + " (不在同一个局域网? 从机防火墙? 在从机运行 xl fix)");
            Ip = wip; return win;
        }
        void Session()
        {
            int myver = ver; State = "connecting";
            using (var c = Connect())
            {
                c.NoDelay = true; c.ReceiveTimeout = 9000; c.SendTimeout = 6000; var ns = c.GetStream();
                int w, q, f; Hub.Params(Preset, Hub.Count, out w, out q, out f);
                long ts = U.Now; string tk = Wire.Token(Key, ts);
                var rq = Encoding.ASCII.GetBytes("GET /xl/stream?w=" + w + "&q=" + q + "&f=" + f + "&ts=" + ts + "&tk=" + tk + " HTTP/1.1\r\nHost: " + Ip + ":" + Port + "\r\nConnection: close\r\n\r\n");
                ns.Write(rq, 0, rq.Length);
                byte[] rest; string head = U.ReadHead(ns, out rest); if (head == null) throw new IOException("从机没有回应");
                string st = head.Split('\n')[0].Trim();
                if (st.Contains(" 401")) throw new IOException("密码不对,或两台电脑的时钟相差超过 30 分钟");
                if (st.Contains(" 503")) throw new IOException("这台从机已经有 4 个查看者了");
                if (!st.Contains(" 200")) throw new IOException("从机回应: " + st);
                var enc = Wire.EncKey(Key); Stream rs = ns;
                if (rest.Length > 0) rs = new Prepend(rest, ns);
                long winStart = Environment.TickCount64, winBytes = 0; int winFrames = 0;
                while (!stop && myver == ver)
                {
                    byte type; var p = Wire.Read(rs, enc, out type);
                    if (type == 2)
                    {
                        winFrames++; winBytes += p.Length;
                        lock (Lock) { Jpg = p; Seq++; Frames++; Bytes += p.Length; LastFrame = Environment.TickCount64; Monitor.PulseAll(Lock); }
                        State = "live"; Err = "";
                    }
                    else if (type == 1)
                    {
                        try { using (var d = JsonDocument.Parse(p)) { var r = d.RootElement; Name = r.GetProperty("name").GetString(); SW = r.GetProperty("w").GetInt32(); SH = r.GetProperty("h").GetInt32(); User = r.GetProperty("user").GetString(); Os = r.GetProperty("os").GetString(); } } catch { }
                        State = "live";
                    }
                    else if (type == 3)
                    {
                        string s = Encoding.UTF8.GetString(p); State = s.Contains("locked") ? "locked" : "live"; LastFrame = Environment.TickCount64;
                    }
                    long now = Environment.TickCount64;
                    if (now - winStart >= 1000) { Fps = winFrames * 1000.0 / (now - winStart); Kbps = winBytes * 8.0 / (now - winStart); winStart = now; winFrames = 0; winBytes = 0; }
                }
            }
        }
        sealed class Prepend : Stream
        {
            byte[] pre; int pos; Stream s;
            public Prepend(byte[] p, Stream inner) { pre = p; s = inner; }
            public override int Read(byte[] b, int o, int n)
            {
                if (pos < pre.Length) { int k = Math.Min(n, pre.Length - pos); Buffer.BlockCopy(pre, pos, b, o, k); pos += k; return k; }
                return s.Read(b, o, n);
            }
            public override bool CanRead { get { return true; } }
            public override bool CanSeek { get { return false; } }
            public override bool CanWrite { get { return false; } }
            public override long Length { get { throw new NotSupportedException(); } }
            public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
            public override void Flush() { }
            public override long Seek(long o, SeekOrigin r) { throw new NotSupportedException(); }
            public override void SetLength(long v) { throw new NotSupportedException(); }
            public override void Write(byte[] b, int o, int n) { throw new NotSupportedException(); }
        }
    }

    // ------------------------------------------------------------------------------------------------------ host: loopback web server (viewer page + MJPEG)
    public static class Hub
    {
        public static byte[] Page = new byte[0]; public static int Port; public static volatile bool Stopped;
        static readonly Dictionary<string, Link> links = new Dictionary<string, Link>(); static readonly object lk = new object();
        static TcpListener lsn; static readonly Regex HostRe = new Regex(@"^(127\.0\.0\.1|localhost)(:\d+)?$", RegexOptions.IgnoreCase);
        public static int Count { get { lock (lk) return links.Count; } }
        public static void Params(string preset, int n, out int w, out int q, out int f)
        {
            switch (preset)
            {
                case "low": w = 800; q = 45; f = 8; return;
                case "mid": w = 1280; q = 60; f = 15; return;
                case "high": w = 1920; q = 75; f = 20; return;
            }
            if (n <= 1) { w = 1920; q = 70; f = 20; } else if (n <= 4) { w = 1280; q = 62; f = 15; } else if (n <= 9) { w = 960; q = 55; f = 10; } else { w = 640; q = 50; f = 6; }
        }
        public static int Start(int first, int last)
        {
            if (lsn != null) return Port;
            Stopped = false; Exception e0 = null;
            for (int p = first; p <= last; p++) { try { lsn = new TcpListener(IPAddress.Loopback, p); lsn.Start(32); Port = p; break; } catch (SocketException e) { e0 = e; lsn = null; } }
            if (lsn == null) throw new IOException("viewer port busy: " + (e0 == null ? "" : e0.Message));
            new Thread(AcceptLoop) { IsBackground = true, Name = "xl-hub" }.Start(); return Port;
        }
        public static void Stop() { Stopped = true; try { lsn.Stop(); } catch { } lsn = null; lock (lk) { foreach (var l in links.Values) l.Stop(); links.Clear(); } }
        public static string Add(string text, out string err)
        {
            var p = Pass.Decode(text, out err); if (p == null) return null;
            lock (lk)
            {
                if (links.ContainsKey(p.Id)) return p.Id;
                var l = new Link { Id = p.Id, Key = p.Key, Port = p.Port, Ips = p.Ips.ToArray(), PassText = p.Encode() }; links[l.Id] = l; l.Start();
                foreach (var o in links.Values) if (o != l && o.Preset == "auto") o.Reconnect();   // the auto quality depends on how many tiles there are
                return l.Id;
            }
        }
        public static bool Remove(string id)
        {
            lock (lk)
            {
                Link l; if (!links.TryGetValue(id, out l)) return false; l.Stop(); links.Remove(id);
                foreach (var o in links.Values) if (o.Preset == "auto") o.Reconnect(); return true;
            }
        }
        public static string[] Passwords() { lock (lk) return links.Values.Select(l => l.PassText).ToArray(); }
        public static string ListJson()
        {
            lock (lk)
            {
                long now = Environment.TickCount64;
                var arr = links.Values.Select(l => new { id = l.Id, name = string.IsNullOrEmpty(l.Name) ? ("…" + l.Id) : l.Name, state = l.State, err = l.Err, preset = l.Preset, ip = l.Ip, sw = l.SW, sh = l.SH, user = l.User, fps = Math.Round(l.Fps, 1), kbps = (int)l.Kbps, seq = l.Seq, age = l.LastFrame == 0 ? -1 : (int)Math.Min(int.MaxValue, now - l.LastFrame), frames = l.Frames }).ToArray();
                return U.Js(new { viewer = 1, links = arr, host = Environment.MachineName });
            }
        }
        public static Link Get(string id) { lock (lk) { Link l; return links.TryGetValue(id, out l) ? l : null; } }

        static void AcceptLoop()
        {
            while (!Stopped)
            {
                TcpClient c; var l = lsn; if (l == null) return;
                try { c = l.AcceptTcpClient(); } catch { if (Stopped || lsn == null) return; Thread.Sleep(50); continue; }
                var cc = c; new Thread(() => { try { Serve(cc); } catch { } finally { try { cc.Close(); } catch { } } }) { IsBackground = true, Name = "xl-http" }.Start();
            }
        }
        static void Serve(TcpClient c)
        {
            c.NoDelay = true; c.SendTimeout = 15000; c.ReceiveTimeout = 15000; var ns = c.GetStream();
            var ip = ((IPEndPoint)c.Client.RemoteEndPoint).Address; if (ip.IsIPv4MappedToIPv6) ip = ip.MapToIPv4();
            if (!IPAddress.IsLoopback(ip)) return;
            byte[] rest; string head = U.ReadHead(ns, out rest); if (head == null) return;
            var lines = head.Split(new[] { "\r\n" }, StringSplitOptions.None); var rl = lines[0].Split(' '); if (rl.Length < 2) return;
            string method = rl[0].ToUpperInvariant(), target = rl[1], q = ""; var hd = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            for (int i = 1; i < lines.Length; i++) { int k = lines[i].IndexOf(':'); if (k > 0) hd[lines[i].Substring(0, k).Trim()] = lines[i].Substring(k + 1).Trim(); }
            string host; if (!hd.TryGetValue("Host", out host) || !HostRe.IsMatch(host)) { U.SendJson(ns, 403, new { error = "bad host" }); return; }
            int qi = target.IndexOf('?'); if (qi >= 0) { q = target.Substring(qi + 1); target = target.Substring(0, qi); }
            string body = "";
            if (method == "POST")
            {
                if (!hd.ContainsKey("X-XL")) { U.SendJson(ns, 403, new { error = "missing X-XL header" }); return; }
                int n = 0; string cl; if (hd.TryGetValue("Content-Length", out cl)) n = Math.Min(65536, U.Int(cl, 0));
                var b = new byte[n]; int have = Math.Min(n, rest.Length); Buffer.BlockCopy(rest, 0, b, 0, have); if (have < n) { var more = new byte[n - have]; U.ReadExact(ns, more, n - have); Buffer.BlockCopy(more, 0, b, have, n - have); }
                body = Encoding.UTF8.GetString(b);
            }
            if (method == "GET" && (target == "/" || target == "/index.html")) { U.Send(ns, 200, "text/html; charset=utf-8", Page); return; }
            if (target == "/api/ping") { U.SendJson(ns, 200, new { xl = "viewer", links = Count }); return; }
            if (method == "GET" && target == "/api/list") { U.Send(ns, 200, "application/json; charset=utf-8", Encoding.UTF8.GetBytes(ListJson())); return; }
            if (method == "POST" && target == "/api/add")
            {
                var added = new List<string>(); string err = "";
                foreach (var tok in Regex.Split(body, @"[\s,;]+(?=XL-|xl-)|\r?\n"))
                {
                    if (tok.Trim().Length < 8) continue; string e; var id = Add(tok, out e); if (id == null) err = e; else added.Add(id);
                }
                U.SendJson(ns, added.Count > 0 ? 200 : 400, new { ok = added.Count > 0, ids = added, error = err }); return;
            }
            if (method == "POST" && target == "/api/remove") { U.SendJson(ns, 200, new { ok = Remove(U.Q(q, "id")) }); return; }
            if (method == "POST" && target == "/api/preset")
            {
                var l = Get(U.Q(q, "id")); string p = U.Q(q, "p"); if (l != null && (p == "auto" || p == "low" || p == "mid" || p == "high")) { l.Preset = p; l.Reconnect(); }
                U.SendJson(ns, 200, new { ok = l != null }); return;
            }
            if (method == "GET" && target.StartsWith("/snap/")) { var l = Get(Path.GetFileNameWithoutExtension(target)); byte[] j = null; if (l != null) lock (l.Lock) j = l.Jpg; if (j == null) U.SendJson(ns, 404, new { error = "no frame yet" }); else U.Send(ns, 200, "image/jpeg", j); return; }
            if (method == "GET" && target.StartsWith("/s/")) { Mjpeg(ns, Get(Path.GetFileNameWithoutExtension(target))); return; }
            U.SendJson(ns, 404, new { error = "not found" });
        }
        static void Mjpeg(Stream ns, Link l)
        {
            if (l == null) { U.SendJson(ns, 404, new { error = "no such slave" }); return; }
            var h = Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Type: multipart/x-mixed-replace; boundary=xlb\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"); ns.Write(h, 0, h.Length);
            long seen = -1; long lastWrite = 0; var clock = Stopwatch.StartNew();
            while (!Stopped)
            {
                byte[] j; long seq;
                lock (l.Lock) { if (l.Seq == seen && !l.Removed) Monitor.Wait(l.Lock, 1500); if (l.Removed) return; j = l.Jpg; seq = l.Seq; }
                if (j == null) continue;
                if (seq == seen && clock.ElapsedMilliseconds - lastWrite < 5000) continue;     // keep-alive resend notices a closed browser tab
                var ph = Encoding.ASCII.GetBytes("--xlb\r\nContent-Type: image/jpeg\r\nContent-Length: " + j.Length + "\r\n\r\n");
                ns.Write(ph, 0, ph.Length); ns.Write(j, 0, j.Length); ns.Write(new byte[] { 13, 10 }, 0, 2); ns.Flush();
                seen = seq; lastWrite = clock.ElapsedMilliseconds;
            }
        }
    }

    // ------------------------------------------------------------------------------------------------------ Kaggle clone voice
    public static class Own
    {
        public static string Norm(string code)
        {
            var s = Regex.Replace((code ?? "").ToUpperInvariant(), "[^A-Z0-9]", "");
            if (s.Length < 16) throw new ArgumentException("配对码太短(至少 16 个字母/数字)"); return s;
        }
        public static byte[] Master(string code) { return SHA256.HashData(Encoding.UTF8.GetBytes("QTTS-PAIR-v1|" + Norm(code))); }
        public static byte[] OwnerKey(string code) { return U.Hmac(Master(code), "owner"); }
        public static string Tag(string code, string scope, string fp) { return U.Hex(U.Hmac(OwnerKey(code), scope + "|" + fp)); }
        static string fpCache;
        public static string Fp()
        {
            if (fpCache != null) return fpCache; string id = "";
            try { if (U.IsWin) id = Convert.ToString(Microsoft.Win32.Registry.LocalMachine.OpenSubKey(@"SOFTWARE\Microsoft\Cryptography").GetValue("MachineGuid")); } catch { }
            if (string.IsNullOrEmpty(id)) id = Environment.MachineName;
            fpCache = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes("QTTS-OWNER|" + id + "|" + Environment.UserName))).ToLowerInvariant().Substring(0, 32); return fpCache;   // identical to CU 54.0's CU54-Fp
        }
    }

    public static class Beacon
    {
        static byte[] UnB64u(string s) { s = s.Replace('-', '+').Replace('_', '/'); s += new string('=', (4 - s.Length % 4) % 4); return Convert.FromBase64String(s); }
        public static string Topic(string code) { return "qtts-" + U.Hex(U.Hmac(Own.Master(code), "topic")).Substring(0, 40); }
        public static byte[] Unseal(string code, string sealedText)
        {
            try
            {
                var s = (sealedText ?? "").Trim(); if (!s.StartsWith("QB1.")) return null;
                var p = s.Substring(4).Split('.'); if (p.Length != 3) return null;
                var nonce = UnB64u(p[0]); var ct = UnB64u(p[1]); var tag = UnB64u(p[2]); var m = Own.Master(code);
                var kEnc = U.Hmac(m, "enc"); var kMac = U.Hmac(m, "mac");
                var macIn = new byte[2 + nonce.Length + ct.Length]; macIn[0] = (byte)'v'; macIn[1] = (byte)'1'; Buffer.BlockCopy(nonce, 0, macIn, 2, nonce.Length); Buffer.BlockCopy(ct, 0, macIn, 2 + nonce.Length, ct.Length);
                var want = U.Hmac(kMac, macIn).Take(16).ToArray();
                if (nonce.Length != 16 || !CryptographicOperations.FixedTimeEquals(want, tag)) return null;
                var o = new byte[ct.Length]; int off = 0, i = 0;
                while (off < ct.Length)
                {
                    var ctr = new byte[20]; Buffer.BlockCopy(nonce, 0, ctr, 0, 16); ctr[16] = (byte)(i >> 24); ctr[17] = (byte)(i >> 16); ctr[18] = (byte)(i >> 8); ctr[19] = (byte)i;
                    var blk = U.Hmac(kEnc, ctr); for (int k = 0; k < 32 && off < ct.Length; k++, off++) o[off] = (byte)(ct[off] ^ blk[k]); i++;
                }
                return o;
            }
            catch { return null; }
        }
        // the newest valid address the Kaggle cell published (null = none; err explains)
        public static string Find(string code, string server, out string profile, out string err)
        {
            profile = ""; err = "";
            try
            {
                string url = (string.IsNullOrEmpty(server) ? "https://ntfy.sh" : server.TrimEnd('/')) + "/" + Topic(code) + "/json?poll=1&since=12h";
                using (var h = new HttpClient { Timeout = TimeSpan.FromSeconds(12) })
                {
                    h.DefaultRequestHeaders.UserAgent.ParseAdd("qtts-beacon/30");
                    string txt = h.GetStringAsync(url).GetAwaiter().GetResult(); long bt = -1, bs = -1; string bu = null, bp = "";
                    foreach (var ln in txt.Split('\n'))
                    {
                        if (ln.Trim().Length < 5) continue;
                        try
                        {
                            using (var d = JsonDocument.Parse(ln))
                            {
                                var r = d.RootElement; JsonElement ev, msg; if (!r.TryGetProperty("event", out ev) || ev.GetString() != "message" || !r.TryGetProperty("message", out msg)) continue;
                                var pl = Unseal(code, msg.GetString()); if (pl == null) continue;
                                using (var m = JsonDocument.Parse(pl))
                                {
                                    var el = m.RootElement; string u = el.GetProperty("u").GetString(); long t = el.GetProperty("t").GetInt64();
                                    JsonElement sv, pv; long sq = el.TryGetProperty("s", out sv) ? sv.GetInt64() : 0;
                                    if (!Regex.IsMatch(u, @"^https?://[^\s/]+") || t < U.Now - 14 * 3600 || t > U.Now + 600) continue;
                                    if (t > bt || (t == bt && sq > bs)) { bt = t; bs = sq; bu = u.TrimEnd('/'); bp = el.TryGetProperty("p", out pv) ? pv.GetString() : ""; }
                                }
                            }
                        }
                        catch { }
                    }
                    if (bu == null) { err = "中继上没有这个配对码的有效地址(Kaggle 单元还没运行 / 配对码不一致 / 地址超过 14 小时)"; return null; }
                    profile = bp; return bu;
                }
            }
            catch (Exception ex) { err = "查不到中继(" + ex.GetType().Name + ": " + ex.Message + ")。可用 -Url 直接给出 Kaggle 单元打印的网址"; return null; }
        }
    }

    public interface ISink : IDisposable { void Begin(); void Push(byte[] pcm); void End(); bool WaitIdle(int ms); void Flush(); long Played { get; } }

    public sealed class NullSink : ISink
    {
        long n; public long Played { get { return n; } }
        public void Begin() { } public void Push(byte[] p) { n += p.Length; } public void End() { } public bool WaitIdle(int ms) { return true; } public void Flush() { } public void Dispose() { }
    }

    // WinMM gapless player: 24 kHz mono int16, 6 x 60 ms buffers, 400 ms pre-buffer
    public sealed class Player : ISink
    {
        [StructLayout(LayoutKind.Sequential)] struct FMT { public ushort Tag, Ch; public uint Rate, Avg; public ushort Align, Bits, Cb; }
        [StructLayout(LayoutKind.Sequential)] struct HDR { public IntPtr Data; public uint Len, Rec; public IntPtr User; public uint Flags, Loops; public IntPtr Next, Res; }
        [DllImport("winmm.dll")] static extern int waveOutOpen(out IntPtr h, int dev, ref FMT f, IntPtr cb, IntPtr inst, int fl);
        [DllImport("winmm.dll")] static extern int waveOutPrepareHeader(IntPtr h, IntPtr hdr, int sz);
        [DllImport("winmm.dll")] static extern int waveOutUnprepareHeader(IntPtr h, IntPtr hdr, int sz);
        [DllImport("winmm.dll")] static extern int waveOutWrite(IntPtr h, IntPtr hdr, int sz);
        [DllImport("winmm.dll")] static extern int waveOutReset(IntPtr h);
        [DllImport("winmm.dll")] static extern int waveOutClose(IntPtr h);
        const int NB = 6, BB = 24000 * 2 * 60 / 1000, PRE = 24000 * 2 * 400 / 1000;
        IntPtr dev; IntPtr[] hdr = new IntPtr[NB], data = new IntPtr[NB]; bool[] used = new bool[NB];
        readonly Queue<byte[]> q = new Queue<byte[]>(); byte[] cur; int curOff; long queued; bool ended, playing, closed; long played; Thread th; readonly object lk = new object();
        public long Played { get { return played; } }
        public Player()
        {
            var f = new FMT { Tag = 1, Ch = 1, Rate = 24000, Avg = 48000, Align = 2, Bits = 16 };
            int r = waveOutOpen(out dev, -1, ref f, IntPtr.Zero, IntPtr.Zero, 0); if (r != 0) throw new IOException("没有可用的声卡输出设备 (waveOutOpen " + r + ")");
            for (int i = 0; i < NB; i++) { data[i] = Marshal.AllocHGlobal(BB); hdr[i] = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(HDR))); }
            th = new Thread(Loop) { IsBackground = true, Name = "xl-play" }; th.Start();
        }
        public void Begin() { lock (lk) { ended = false; } }
        public void Push(byte[] pcm) { lock (lk) { q.Enqueue(pcm); queued += pcm.Length; Monitor.PulseAll(lk); } }
        public void End() { lock (lk) { ended = true; Monitor.PulseAll(lk); } }
        public void Flush() { lock (lk) { q.Clear(); cur = null; curOff = 0; queued = 0; ended = true; playing = false; try { waveOutReset(dev); } catch { } Monitor.PulseAll(lk); } }
        public bool WaitIdle(int ms)
        {
            var sw = Stopwatch.StartNew();
            while (sw.ElapsedMilliseconds < ms) { lock (lk) { if (queued == 0 && !playing && Busy() == 0) return true; } Thread.Sleep(20); }
            return false;
        }
        int Busy() { int n = 0; for (int i = 0; i < NB; i++) if (used[i]) { var h = (HDR)Marshal.PtrToStructure(hdr[i], typeof(HDR)); if ((h.Flags & 1) == 0) n++; } return n; }
        int Take(byte[] dst, int max)
        {
            int got = 0;
            while (got < max)
            {
                if (cur == null || curOff >= cur.Length) { if (q.Count == 0) break; cur = q.Dequeue(); curOff = 0; }
                int k = Math.Min(max - got, cur.Length - curOff); Buffer.BlockCopy(cur, curOff, dst, got, k); got += k; curOff += k;
            }
            queued -= got; return got;
        }
        void Loop()
        {
            int sz = Marshal.SizeOf(typeof(HDR)); int next = 0; var chunk = new byte[BB];
            while (!closed)
            {
                int n = 0;
                lock (lk)
                {
                    if (!playing)
                    {
                        if (queued >= PRE || (ended && queued > 0)) playing = true; else { Monitor.Wait(lk, 20); continue; }
                    }
                    if (queued == 0)
                    {
                        if (ended && Busy() == 0) playing = false; else Monitor.Wait(lk, 10);
                        continue;
                    }
                    if (used[next])
                    {
                        var h0 = (HDR)Marshal.PtrToStructure(hdr[next], typeof(HDR));
                        if ((h0.Flags & 1) == 0) { Monitor.Wait(lk, 5); continue; }
                        waveOutUnprepareHeader(dev, hdr[next], sz); used[next] = false;
                    }
                    n = Take(chunk, BB);
                }
                if (n <= 0) continue;
                Marshal.Copy(chunk, 0, data[next], n);
                var hh = new HDR { Data = data[next], Len = (uint)n }; Marshal.StructureToPtr(hh, hdr[next], false);
                if (waveOutPrepareHeader(dev, hdr[next], sz) == 0 && waveOutWrite(dev, hdr[next], sz) == 0) { used[next] = true; played += n; }
                next = (next + 1) % NB;
            }
        }
        public void Dispose() { closed = true; try { th.Join(500); } catch { } try { waveOutReset(dev); waveOutClose(dev); } catch { } }
    }

    public static class Gate
    {
        static HttpClient Mk(int sec) { return new HttpClient { Timeout = sec <= 0 ? Timeout.InfiniteTimeSpan : TimeSpan.FromSeconds(sec) }; }
        static void Auth(HttpRequestMessage r, string code, string scope)
        {
            if (string.IsNullOrEmpty(code)) return; string fp = Own.Fp();
            r.Headers.TryAddWithoutValidation("X-CU-Owner", fp); r.Headers.TryAddWithoutValidation("X-CU-Auth", Own.Tag(code, scope, fp));
        }
        public static string Get(string url, string path, string code, int sec, out int status)
        {
            using (var h = Mk(sec)) using (var r = new HttpRequestMessage(HttpMethod.Get, url.TrimEnd('/') + path))
            { Auth(r, code, "speak"); using (var a = h.SendAsync(r).GetAwaiter().GetResult()) { status = (int)a.StatusCode; return a.Content.ReadAsStringAsync().GetAwaiter().GetResult(); } }
        }
        // action: takeover | release   (takeover is signed with scope "claim", release with scope "speak")
        public static string Owner(string url, string code, string action, int sec, out int status)
        {
            using (var h = Mk(sec)) using (var r = new HttpRequestMessage(HttpMethod.Post, url.TrimEnd('/') + "/api/owner"))
            {
                Auth(r, code, action == "takeover" ? "claim" : "speak"); r.Content = new StringContent("{\"action\":\"" + action + "\"}", Encoding.UTF8, "application/json");
                using (var a = h.SendAsync(r).GetAwaiter().GetResult()) { status = (int)a.StatusCode; return a.Content.ReadAsStringAsync().GetAwaiter().GetResult(); }
            }
        }
        // streams the clone voice into the sink; returns ms until the first audio, throws with a readable message
        public static int Speak(string url, string code, string text, string profile, ISink sink, CancellationToken ct)
        {
            using (var h = Mk(0))
            using (var r = new HttpRequestMessage(HttpMethod.Post, url.TrimEnd('/') + "/api/speak"))
            {
                Auth(r, code, "speak"); r.Headers.TryAddWithoutValidation("X-Bridge-Beat", "1");
                r.Content = new StringContent(U.Js(new { text = text, mode = "read", profile = profile ?? "" }), Encoding.UTF8, "application/json");
                var sw = Stopwatch.StartNew(); int first = -1;
                using (var a = h.SendAsync(r, HttpCompletionOption.ResponseHeadersRead, ct).GetAwaiter().GetResult())
                {
                    if (!a.IsSuccessStatusCode)
                    {
                        string b = a.Content.ReadAsStringAsync().GetAwaiter().GetResult(); string m = b; try { using (var d = JsonDocument.Parse(b)) m = d.RootElement.GetProperty("error").GetString(); } catch { }
                        throw new IOException("HTTP " + (int)a.StatusCode + ": " + m);
                    }
                    using (var s = a.Content.ReadAsStreamAsync().GetAwaiter().GetResult())
                    {
                        sink.Begin(); var hd = new byte[9];
                        try
                        {
                            while (true)
                            {
                                ct.ThrowIfCancellationRequested(); U.ReadExact(s, hd, 9);
                                int len = hd[5] | (hd[6] << 8) | (hd[7] << 16) | (hd[8] << 24); if (len < 0 || len > (64 << 20)) throw new IOException("corrupt audio stream");
                                var pl = new byte[len]; if (len > 0) U.ReadExact(s, pl, len);
                                if (hd[0] == 1 && len > 0) { if (first < 0) first = (int)sw.ElapsedMilliseconds; sink.Push(pl); }
                                else if (hd[0] == 6) throw new IOException(Encoding.UTF8.GetString(pl));
                                else if (hd[0] == 5) break;
                            }
                        }
                        finally { sink.End(); }
                    }
                }
                if (first < 0) throw new IOException("Kaggle 没有返回任何音频"); return first;
            }
        }
    }

    // a tiny loopback "say server": other windows / scripts on this PC can make the clone voice speak:  POST http://127.0.0.1:17392/say  (X-XL header)
    public static class Sink
    {
        public static string Url = "", Code = "", Profile = "", Server = ""; public static ISink Out; public static int Port; public static volatile string Last = "", LastError = "";
        public static long Spoken; static TcpListener lsn; static readonly Queue<string> q = new Queue<string>(); static Thread worker; static CancellationTokenSource cts = new CancellationTokenSource();
        public static bool Running { get { return lsn != null; } }
        public static int Start(int first, int last)
        {
            if (lsn != null) return Port;
            for (int p = first; p <= last; p++) { try { lsn = new TcpListener(IPAddress.Loopback, p); lsn.Start(8); Port = p; break; } catch (SocketException) { lsn = null; } }
            if (lsn == null) throw new IOException("say port busy");
            new Thread(Accept) { IsBackground = true, Name = "xl-say" }.Start();
            worker = new Thread(Work) { IsBackground = true, Name = "xl-voice" }; worker.Start(); return Port;
        }
        public static void Stop() { var l = lsn; lsn = null; try { l.Stop(); } catch { } }
        public static void Say(string text) { lock (q) { q.Enqueue(text); Monitor.PulseAll(q); } }
        public static void Clear() { lock (q) q.Clear(); try { cts.Cancel(); } catch { } try { Out.Flush(); } catch { } cts = new CancellationTokenSource(); }
        public static int Pending { get { lock (q) return q.Count; } }
        static void Work()
        {
            while (true)
            {
                string t; lock (q) { while (q.Count == 0) Monitor.Wait(q); t = q.Dequeue(); }
                try
                {
                    Last = t;
                    try { Gate.Speak(Url, Code, t, Profile, Out, cts.Token); }
                    catch (IOException ex) when (!ex.Message.StartsWith("HTTP ") && !string.IsNullOrEmpty(Server))
                    {
                        string pf, er; var nu = Beacon.Find(Code, Server, out pf, out er); if (nu == null || nu == Url) throw;   // the address changed (new Kaggle session): follow it once
                        Url = nu; Gate.Speak(Url, Code, t, Profile, Out, cts.Token);
                    }
                    Out.WaitIdle(60000); Spoken++; LastError = "";
                }
                catch (OperationCanceledException) { }
                catch (Exception e2) { LastError = e2.Message; }
            }
        }
        static void Accept()
        {
            while (lsn != null)
            {
                TcpClient c; try { c = lsn.AcceptTcpClient(); } catch { return; }
                var cc = c; new Thread(() => { try { Serve(cc); } catch { } finally { try { cc.Close(); } catch { } } }) { IsBackground = true }.Start();
            }
        }
        static void Serve(TcpClient c)
        {
            c.ReceiveTimeout = 8000; var ns = c.GetStream(); var ip = ((IPEndPoint)c.Client.RemoteEndPoint).Address; if (ip.IsIPv4MappedToIPv6) ip = ip.MapToIPv4(); if (!IPAddress.IsLoopback(ip)) return;
            byte[] rest; string head = U.ReadHead(ns, out rest); if (head == null) return; var lines = head.Split(new[] { "\r\n" }, StringSplitOptions.None); var rl = lines[0].Split(' '); if (rl.Length < 2) return;
            var hd = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase); for (int i = 1; i < lines.Length; i++) { int k = lines[i].IndexOf(':'); if (k > 0) hd[lines[i].Substring(0, k).Trim()] = lines[i].Substring(k + 1).Trim(); }
            string host; if (!hd.TryGetValue("Host", out host) || !Regex.IsMatch(host, @"^(127\.0\.0\.1|localhost)(:\d+)?$", RegexOptions.IgnoreCase)) { U.SendJson(ns, 403, new { error = "bad host" }); return; }
            if (rl[0] == "GET" && rl[1].StartsWith("/status")) { U.SendJson(ns, 200, new { xl = "voice", url = Url, pending = Pending, spoken = Spoken, last = Last, error = LastError }); return; }
            if (rl[0] != "POST" || !hd.ContainsKey("X-XL")) { U.SendJson(ns, 403, new { error = "POST + X-XL header required" }); return; }
            int n = 0; string cl; if (hd.TryGetValue("Content-Length", out cl)) n = Math.Min(20000, U.Int(cl, 0));
            var b = new byte[n]; int have = Math.Min(n, rest.Length); Buffer.BlockCopy(rest, 0, b, 0, have); if (have < n) { var more = new byte[n - have]; U.ReadExact(ns, more, n - have); Buffer.BlockCopy(more, 0, b, have, n - have); }
            if (rl[1].StartsWith("/stop")) { Clear(); U.SendJson(ns, 200, new { ok = true }); return; }
            if (rl[1].StartsWith("/say")) { string t = Encoding.UTF8.GetString(b).Trim(); if (t.Length == 0) { U.SendJson(ns, 400, new { error = "empty" }); return; } Say(t); U.SendJson(ns, 200, new { ok = true, pending = Pending }); return; }
            U.SendJson(ns, 404, new { error = "not found" });
        }
    }

    public static class Net
    {
        // local IPv4 addresses, best first: private LAN, then CGNAT/VPN (Tailscale 100.64/10), then the rest (virtual-switch noise last)
        public static List<string> Addrs()
        {
            var l = new List<Tuple<int, string>>();
            try
            {
                foreach (var ni in System.Net.NetworkInformation.NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (ni.OperationalStatus != System.Net.NetworkInformation.OperationalStatus.Up || ni.NetworkInterfaceType == System.Net.NetworkInformation.NetworkInterfaceType.Loopback) continue;
                    string desc = (ni.Description + " " + ni.Name).ToLowerInvariant(); bool virt = desc.Contains("vmware") || desc.Contains("virtualbox") || desc.Contains("hyper-v") || desc.Contains("vethernet") || desc.Contains("wsl") || desc.Contains("docker");
                    bool hasGw = ni.GetIPProperties().GatewayAddresses.Any(g => g.Address.AddressFamily == AddressFamily.InterNetwork && !g.Address.Equals(IPAddress.Any));
                    foreach (var ua in ni.GetIPProperties().UnicastAddresses)
                    {
                        if (ua.Address.AddressFamily != AddressFamily.InterNetwork) continue; var b = ua.Address.GetAddressBytes();
                        if (b[0] == 127 || (b[0] == 169 && b[1] == 254)) continue;
                        int score = (b[0] == 192 && b[1] == 168) || b[0] == 10 || (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ? 10 : (b[0] == 100 && b[1] >= 64 && b[1] <= 127) ? 20 : 30;
                        if (!hasGw) score += 5; if (virt) score += 50; l.Add(Tuple.Create(score, ua.Address.ToString()));
                    }
                }
            }
            catch { }
            return l.OrderBy(x => x.Item1).Select(x => x.Item2).Distinct().ToList();
        }
    }
}
