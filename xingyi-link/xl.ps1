# =====================================================================================================================================
# 星驿 Link · xl  (PowerShell 7 + 内嵌 C#)   —— 屏幕共享(多从机)  +  Kaggle 克隆语音在任意一台电脑播放
#
#   从机:  xl share                    → 得到一个密码  XL-XXXXX-XXXXX-…
#   主机:  xl view XL-XXXXX-…  [更多密码]  → 浏览器里看到所有从机的屏幕(实时,多台同时)
#   任意电脑:  xl voice [配对码]          → Kaggle 的克隆语音在这台电脑播放(把声音从别的电脑「搬」过来)
#             xl say 你好                 → 让克隆语音说一句
#   其他:  xl status | xl stop | xl fix | xl test | xl install | xl help
#
# 与 Computer Use(computer use / cu45)完全独立: 不改它的任何文件、不占它的端口(本工具自己用: 17390-17399 共享 · 17400-17409 查看器 · 17410-17419 说话接口)。
# 用法(一行,不需要先下载):   & ([scriptblock]::Create((irm 'https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/xingyi-link/xl.ps1'))) share
# =====================================================================================================================================
$ErrorActionPreference = 'Stop'
$XL_VER = '1.0'
$XL_URLS = @('https://raw.githubusercontent.com/bizuming1-ui/xingyi/main/xingyi-link/xl.ps1', 'https://cdn.jsdelivr.net/gh/bizuming1-ui/xingyi@main/xingyi-link/xl.ps1')
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host '需要 PowerShell 7(pwsh)。安装:  winget install --id Microsoft.PowerShell -e   然后在 pwsh 里再运行一次。' -ForegroundColor Yellow
    return
}

$script:XLC = @'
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
'@

$script:XLH = @'
<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>星驿 Link · 从机屏幕</title>
<style>
:root{color-scheme:dark;--bg:#070d17;--card:#0d1829;--line:#1d3250;--tx:#dbe6f5;--mut:#8196b3;--ok:#34d399;--warn:#fbbf24;--bad:#f87171;--acc:#60a5fa}
*{box-sizing:border-box}
html,body{margin:0;height:100%;background:var(--bg);color:var(--tx);font:13px/1.4 system-ui,"Segoe UI","Microsoft YaHei",sans-serif;overflow:hidden}
#top{height:42px;display:flex;align-items:center;gap:10px;padding:0 12px;border-bottom:1px solid var(--line);background:#0a1424}
#top b{font-size:14px}
#sum{color:var(--mut);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.sp{flex:1}
button,select,input{font:inherit;color:var(--tx);background:#10203a;border:1px solid var(--line);border-radius:6px;padding:4px 9px}
button{cursor:pointer}button:hover{border-color:var(--acc)}
input{width:300px}
#main{position:absolute;top:42px;left:0;right:0;bottom:0;padding:8px}
#grid{width:100%;height:100%;display:grid;gap:8px;grid-template-columns:repeat(var(--c,1),minmax(0,1fr));grid-template-rows:repeat(var(--r,1),minmax(0,1fr))}
body.focus #grid{grid-template-columns:minmax(0,1fr) 220px;grid-template-rows:none;grid-auto-rows:min-content;overflow:hidden}
body.focus .tile.me{grid-column:1;grid-row:1/span 40}
body.focus .tile:not(.me){grid-column:2;height:150px}
body.focus .tile:not(.me) .st,body.focus .tile:not(.me) select{display:none}
.tile{display:flex;flex-direction:column;min-width:0;min-height:0;background:var(--card);border:1px solid var(--line);border-radius:8px;overflow:hidden}
.tile.me{border-color:var(--acc)}
.hd{display:flex;align-items:center;gap:8px;padding:4px 8px;border-bottom:1px solid var(--line);white-space:nowrap}
.dot{width:9px;height:9px;border-radius:50%;background:var(--bad);flex:none}
.tile.live .dot{background:var(--ok);box-shadow:0 0 6px var(--ok)}
.tile.locked .dot{background:var(--warn)}
.nm{font-weight:600;overflow:hidden;text-overflow:ellipsis}
.st{color:var(--mut);font-size:12px;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;font-variant-numeric:tabular-nums}
.hd select{padding:1px 4px;font-size:12px}
.x{padding:0 6px;border:0;background:none;color:var(--mut)}.x:hover{color:var(--bad)}
.vw{flex:1;min-height:0;display:flex;align-items:center;justify-content:center;background:#000;position:relative;cursor:zoom-in}
.tile.me .vw{cursor:zoom-out}
.vw img{max-width:100%;max-height:100%;object-fit:contain;display:block}
.ov{position:absolute;left:0;right:0;bottom:0;top:0;display:none;align-items:center;justify-content:center;text-align:center;padding:14px;background:rgba(0,0,0,.55);color:#e2e8f0}
.tile:not(.live) .ov{display:flex}
#empty{position:absolute;inset:42px 0 0 0;display:none;align-items:center;justify-content:center;text-align:center;color:var(--mut);padding:24px}
#empty div{max-width:640px;line-height:2}
code{background:#0d1829;border:1px solid var(--line);border-radius:5px;padding:2px 7px;color:#9fc3f0;user-select:all}
#msg{color:var(--warn);font-size:12px}
</style>
</head>
<body>
<div id="top">
  <b>星驿 Link</b><span id="sum">连接中…</span><span class="sp"></span><span id="msg"></span>
  <input id="pw" placeholder="粘贴从机的密码  XL-XXXXX-…  回车添加" spellcheck="false">
  <button id="lay" title="网格 / 聚焦 (Esc)">▦</button>
  <button id="fs" title="全屏 (F)">⛶</button>
</div>
<div id="main"><div id="grid"></div></div>
<div id="empty"><div>
  <p style="font-size:17px;color:#dbe6f5;margin:0">还没有从机屏幕</p>
  <p style="margin:0">① 在从机的 PowerShell 7 运行 <code>xl share</code>,会得到一个以 <code>XL-</code> 开头的密码<br>
  ② 把密码粘贴到上面的输入框(或在主机 pwsh 运行 <code>xl view 密码</code>)<br>
  支持同时添加多台从机 · 点击画面放大 · 数字键 1-9 切换 · Esc 返回网格 · F 全屏</p>
</div></div>
<script>
(function(){
var grid=document.getElementById('grid'),sum=document.getElementById('sum'),empty=document.getElementById('empty'),msg=document.getElementById('msg'),pw=document.getElementById('pw');
var els={},order=[],focus=null,fails=0,hdr={'X-XL':'1'};
function post(u,b){return fetch(u,{method:'POST',headers:hdr,body:b||''}).then(function(r){return r.json()})}
function mk(t){
  var e=document.createElement('div');e.className='tile';
  e.innerHTML='<div class="hd"><span class="dot"></span><span class="nm"></span><span class="st"></span>'+
   '<select title="画质"><option value="auto">自动</option><option value="low">省流</option><option value="mid">标准</option><option value="high">高清</option></select>'+
   '<button class="x" title="移除">✕</button></div><div class="vw"><img alt=""><div class="ov"></div></div>';
  e.q={nm:e.querySelector('.nm'),st:e.querySelector('.st'),sel:e.querySelector('select'),im:e.querySelector('img'),ov:e.querySelector('.ov')};
  e.id_=t.id;e.retry=0;
  e.q.sel.onchange=function(){post('/api/preset?id='+t.id+'&p='+e.q.sel.value)};
  e.querySelector('.x').onclick=function(ev){ev.stopPropagation();if(confirm('不再查看 '+e.q.nm.textContent+' ?'))post('/api/remove?id='+t.id).then(poll)};
  e.querySelector('.vw').onclick=function(){focus=(focus===t.id)?null:t.id;layout()};
  e.querySelector('.vw').ondblclick=function(){if(document.fullscreenElement)document.exitFullscreen();else e.querySelector('.vw').requestFullscreen()};
  e.q.im.onerror=function(){e.retry++;setTimeout(function(){if(els[t.id])e.q.im.src='/s/'+t.id+'.mjpg?r='+e.retry},Math.min(5000,500*e.retry))};
  e.q.im.src='/s/'+t.id+'.mjpg';
  els[t.id]=e;order.push(t.id);grid.appendChild(e);return e;
}
function best(n,W,H){var bc=1,ba=0;for(var c=1;c<=n;c++){var r=Math.ceil(n/c),w=Math.min(W/c,(H/r)*16/9),a=w*w*9/16*n;if(a>ba){ba=a;bc=c}}return bc}
function layout(){
  if(focus&&!els[focus])focus=null;
  document.body.classList.toggle('focus',!!focus&&order.length>1);
  for(var k in els)els[k].classList.toggle('me',k===focus);
  var n=order.length,m=document.getElementById('main'),c=best(Math.max(n,1),m.clientWidth,m.clientHeight);
  grid.style.setProperty('--c',c);grid.style.setProperty('--r',Math.max(1,Math.ceil(n/c)));
  empty.style.display=n?'none':'flex';
}
function apply(j){
  var seen={},ls=j.links||[],live=0;
  ls.forEach(function(t){
    seen[t.id]=1;var e=els[t.id]||mk(t);
    var ok=t.state==='live'||t.state==='locked';if(t.state==='live'&&t.age>6000)ok=false;
    e.classList.toggle('live',t.state==='live'&&t.age<=6000);e.classList.toggle('locked',t.state==='locked');
    if(t.state==='live'&&t.age<=6000)live++;
    e.q.nm.textContent=t.name;
    e.q.st.textContent=(t.sw?t.sw+'×'+t.sh+' · ':'')+t.fps+' fps · '+(t.kbps>=1000?(t.kbps/1000).toFixed(1)+' Mbps':t.kbps+' kbps')+(t.ip?' · '+t.ip:'');
    if(document.activeElement!==e.q.sel)e.q.sel.value=t.preset;
    e.q.ov.textContent=t.state==='locked'?'从机屏幕已锁定 / 在安全桌面(UAC)':(t.err?t.err:(t.state==='connecting'?'正在连接…':'重新连接中…'));
  });
  for(var k in els)if(!seen[k]){grid.removeChild(els[k]);delete els[k];order=order.filter(function(x){return x!==k})}
  document.title='星驿 Link · '+live+'/'+ls.length+' 台在线';
  sum.textContent='主机 '+(j.host||'')+' · 从机 '+ls.length+' 台 · 在线 '+live;
  layout();
}
function poll(){
  return fetch('/api/list',{cache:'no-store'}).then(function(r){return r.json()}).then(function(j){fails=0;msg.textContent='';apply(j)})
   .catch(function(){fails++;if(fails>2)msg.textContent='与主机上的 xl 断开(pwsh 窗口被关了?)'});
}
function add(){
  var v=pw.value.trim();if(!v)return;
  post('/api/add',v).then(function(j){if(j.ok){pw.value='';msg.textContent='';poll()}else msg.textContent=j.error||'密码无效'}).catch(function(){msg.textContent='添加失败'});
}
pw.onkeydown=function(e){if(e.key==='Enter')add()};
pw.onpaste=function(){setTimeout(add,30)};
document.getElementById('lay').onclick=function(){focus=focus?null:(order[0]||null);layout()};
document.getElementById('fs').onclick=function(){if(document.fullscreenElement)document.exitFullscreen();else document.documentElement.requestFullscreen()};
document.addEventListener('keydown',function(e){
  if(e.target===pw)return;
  if(e.key==='Escape'){focus=null;layout()}
  else if(e.key==='f'||e.key==='F'){document.getElementById('fs').click()}
  else if(/^[1-9]$/.test(e.key)){var id=order[+e.key-1];if(id){focus=id;layout()}}
  else if(e.key==='ArrowRight'||e.key==='ArrowLeft'){if(focus){var i=order.indexOf(focus);i=(i+(e.key==='ArrowRight'?1:order.length-1))%order.length;focus=order[i];layout()}}
});
window.addEventListener('resize',layout);
poll();setInterval(poll,1000);
})();
</script>
</body>
</html>
'@

# ------------------------------------------------------------------------------------------------------ small helpers
$XL_HOME = Join-Path $(if ([Environment]::GetFolderPath('LocalApplicationData')) { [Environment]::GetFolderPath('LocalApplicationData') } else { [IO.Path]::GetTempPath() }) 'xingyi-link'
if ($env:XL_HOME) { $XL_HOME = $env:XL_HOME }
[void][IO.Directory]::CreateDirectory($XL_HOME)
if (-not $global:XLS) { $global:XLS = @{} }
$XLS = $global:XLS

function XL-Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }
function XL-Json([string]$name) { $p = Join-Path $XL_HOME $name; if (Test-Path -LiteralPath $p) { try { return (Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { } }; return $null }
function XL-Save([string]$name, $obj) { try { [IO.File]::WriteAllText((Join-Path $XL_HOME $name), ($obj | ConvertTo-Json -Compress -Depth 5), [Text.UTF8Encoding]::new($false)) } catch { } }
function XL-Args($a) {
    $o = @{ Pos = @() }; $bool = 'new', 'noopen', 'nofw', 'release', 'wait', 'hold', 'quiet', 'forget'
    for ($i = 0; $i -lt $a.Count; $i++) {
        $t = [string]$a[$i]
        if ($t -match '^-{1,2}([A-Za-z][\w]*)$') {
            $k = $matches[1].ToLowerInvariant()
            if ($bool -contains $k) { $o[$k] = $true } elseif ($i + 1 -lt $a.Count) { $o[$k] = [string]$a[$i + 1]; $i++ } else { $o[$k] = $true }
        } else { $o.Pos += $t }
    }
    return $o
}
# the exact one-line command for another PC (downloads this script from GitHub, falls back to a mirror, then runs it with the given arguments)
function XL-OneLiner([string]$cmd) {
    $urls = ($XL_URLS | ForEach-Object { "'" + $_ + "'" }) -join ','
    $body = '; $w=New-Object Net.WebClient; $w.Encoding=[Text.Encoding]::UTF8; $s=$null; foreach($x in $u){ try{ $s=$w.DownloadString($x); break }catch{} }; & ([scriptblock]::Create($s.TrimStart([char]0xFEFF))) '
    return ('$u=' + $urls + $body + $cmd)
}
function XL-IsAdmin { try { return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } catch { return $false } }

# ------------------------------------------------------------------------------------------------------ compile the C# core once (cached)
function XL-Load {
    if ('XL.Pass' -as [type]) { return }
    foreach ($n in 'System.Drawing', 'System.Drawing.Common') { try { Add-Type -AssemblyName $n -ErrorAction Stop; break } catch { } }
    try { [void][System.Net.Http.HttpClient]; [void][System.Text.Json.JsonDocument]; [void][System.Net.Sockets.TcpListener]; [void][System.Security.Cryptography.CryptographicOperations]; [void][System.Security.Cryptography.AesGcm]; [void][System.Net.NetworkInformation.NetworkInterface]; [void][Microsoft.Win32.Registry]; [void][System.Linq.Enumerable]; [void][System.Text.RegularExpressions.Regex]; [void][System.Drawing.Bitmap] } catch { }
    $src = $script:XLC
    $raw = [Text.Encoding]::UTF8.GetBytes($src + '|' + $PSVersionTable.PSVersion + '|' + [Runtime.InteropServices.RuntimeInformation]::FrameworkDescription)
    $key = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($raw)).Substring(0, 16).ToLowerInvariant()
    $dir = Join-Path $XL_HOME 'cache'; $dll = Join-Path $dir ('xl-' + $key + '.dll')
    if (Test-Path -LiteralPath $dll) { try { [void][Reflection.Assembly]::LoadFrom($dll) } catch { }; if ('XL.Pass' -as [type]) { return } }
    $diag = ''
    try {
        [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.dll')); [void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.CodeAnalysis.CSharp.dll'))
        $refs = [System.Collections.Generic.List[Microsoft.CodeAnalysis.MetadataReference]]::new()
        foreach ($a in [AppDomain]::CurrentDomain.GetAssemblies()) { if (-not $a.IsDynamic -and $a.Location) { $refs.Add([Microsoft.CodeAnalysis.MetadataReference]::CreateFromFile($a.Location)) } }
        $tree = [Microsoft.CodeAnalysis.CSharp.CSharpSyntaxTree]::ParseText($src)
        $opt = [Microsoft.CodeAnalysis.CSharp.CSharpCompilationOptions]::new([Microsoft.CodeAnalysis.OutputKind]::DynamicallyLinkedLibrary).WithOptimizationLevel([Microsoft.CodeAnalysis.OptimizationLevel]::Release)
        $comp = [Microsoft.CodeAnalysis.CSharp.CSharpCompilation]::Create('XL_' + $key, [Microsoft.CodeAnalysis.SyntaxTree[]]@($tree), $refs, $opt)
        $ms = [IO.MemoryStream]::new(); $res = $comp.Emit($ms)
        if ($res.Success) {
            $bytes = $ms.ToArray()
            try { [void][IO.Directory]::CreateDirectory($dir); $tmp = $dll + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'; [IO.File]::WriteAllBytes($tmp, $bytes); Move-Item -LiteralPath $tmp -Destination $dll -Force } catch { }
            [void][Reflection.Assembly]::Load($bytes)
            if ('XL.Pass' -as [type]) { return }
        } else { $diag = (($res.Diagnostics | Where-Object { $_.Severity -eq 'Error' } | Select-Object -First 8 | ForEach-Object { $_.ToString() }) -join "`n") }
    } catch { $diag = 'roslyn: ' + $_.Exception.Message }
    try {
        $locs = [AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { -not $_.IsDynamic -and $_.Location } | ForEach-Object { $_.Location }
        Add-Type -TypeDefinition $src -Language CSharp -ReferencedAssemblies $locs -ErrorAction Stop
    } catch { throw ("编译内核失败:`n" + $diag + "`n" + $_.Exception.Message) }
    if (-not ('XL.Pass' -as [type])) { throw ("编译内核失败:`n" + $diag) }
}

# ------------------------------------------------------------------------------------------------------ firewall (slave side, once)
function XL-FwHas { try { return [bool](Get-NetFirewallRule -DisplayName 'XingYi Link' -ErrorAction Stop) } catch { return $false } }
function XL-FwAdd {
    $cmd = "New-NetFirewallRule -DisplayName 'XingYi Link' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 17390-17399 -Profile Any | Out-Null"
    try {
        if (XL-IsAdmin) { Invoke-Expression $cmd } else { Start-Process -FilePath (Join-Path $PSHOME 'pwsh.exe') -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList @('-NoProfile', '-Command', $cmd) }
    } catch { return $false }
    return (XL-FwHas)
}

# ------------------------------------------------------------------------------------------------------ xl share  (slave)
function XL-Share($o) {
    if (-not $IsWindows -and -not $env:XL_TESTJPG) { throw 'xl share 只支持 Windows(抓取本机屏幕)。' }
    XL-Load
    $S = $global:XLS
    if ($S.Sharer -and -not $S.Sharer.Stopped -and -not $o.new) { $sh = $S.Sharer }
    else {
        if ($S.Sharer) { try { $S.Sharer.Stop() } catch { } }
        $cfg = XL-Json 'share.json'
        if ($cfg -and $cfg.key -and -not $o.new) { $key = [Convert]::FromHexString([string]$cfg.key) } else { $key = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); XL-Save 'share.json' @{ key = [Convert]::ToHexString($key).ToLowerInvariant() } }
        $sh = [XL.Sharer]::new($key)
        if ($o.name) { $sh.Name = [string]$o.name }
        if ($env:XL_TESTJPG) { $sh.TestJpg = [IO.File]::ReadAllBytes($env:XL_TESTJPG) }
        $first = 17390; if ($o.port) { $first = [int]$o.port }
        [void]$sh.Start($first, [Math]::Max(17399, $first))
        $S.Sharer = $sh
    }
    $ips = @([XL.Net]::Addrs())
    if ($o.ip) { $ips = @([string]$o.ip) + @($ips | Where-Object { $_ -ne [string]$o.ip }) }
    if ($ips.Count -eq 0) { XL-Say '⚠ 没有找到可用的 IPv4 地址(网线/WiFi 没连?)。连上网络后再运行 xl share。' Yellow; return }
    $pass = [XL.Pass]::FromKey($sh.Key, $sh.Port, [string[]]@($ips)).Encode()
    if ($IsWindows -and -not $o.nofw -and -not (XL-FwHas)) {
        XL-Say '第一次使用: 需要在 Windows 防火墙放行 TCP 17390-17399(只此一次;会弹出一个管理员确认框,请点「是」)。' Yellow
        if (XL-FwAdd) { XL-Say '  ✓ 防火墙已放行' Green } else { XL-Say '  ⚠ 没有放行。主机连不上时,在「管理员」pwsh 里运行  xl fix' Yellow }
    }
    $w = 0; $h = 0; if ($IsWindows) { [XL.Cap]::Size([ref]$w, [ref]$h) }
    XL-Say ''
    XL-Say '══════════ 星驿 Link · 从机共享中 ══════════' Cyan
    XL-Say ('  本机   {0}   屏幕 {1}×{2}   本机地址 {3}' -f $sh.Name, $w, $h, ($ips -join ' / ')) White
    XL-Say '  密码(整行复制,粘贴到主机):' White
    XL-Say ('  ' + $pass) Green
    XL-Say ''
    XL-Say '  在主机的 pwsh 里运行(把上面的密码接在 view 后面):' DarkGray
    XL-Say ('  ' + (XL-OneLiner ('view ' + $pass))) DarkGray
    XL-Say '  本窗口保持打开即可(最小化没关系);关掉窗口或输入 xl stop 即停止共享。电脑不会因此进入睡眠。' DarkGray
    try { Set-Clipboard -Value $pass; XL-Say '  (密码已复制到本机剪贴板)' DarkGray } catch { }
    XL-Hold $o
}

# ------------------------------------------------------------------------------------------------------ xl view  (host)
function XL-RemoteViewer {
    $hc = [Net.Http.HttpClient]::new(); $hc.Timeout = [TimeSpan]::FromMilliseconds(700)
    try {
        foreach ($p in 17400..17409) {
            try { $r = $hc.GetStringAsync("http://127.0.0.1:$p/api/ping").GetAwaiter().GetResult(); if ($r -match '"xl":"viewer"') { return $p } } catch { }
        }
    } finally { $hc.Dispose() }
    return 0
}
function XL-OpenBrowser([string]$url) {
    try {
        $edge = @("$env:ProgramFiles (x86)\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe") | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
        if ($edge) { Start-Process -FilePath $edge -ArgumentList @("--app=$url", '--window-size=1440,860') | Out-Null; return }
        Start-Process $url | Out-Null
    } catch { XL-Say ('  请手动打开浏览器访问 ' + $url) Yellow }
}
function XL-View($o) {
    XL-Load
    $S = $global:XLS
    $pws = @(); foreach ($t in $o.Pos) { if ($t -match '^(?i)XL-') { $pws += $t } elseif ($t -match '^[A-Za-z2-7-]{20,}$') { $pws += $t } }
    # a password may have been split by the console into several tokens (spaces): join everything that follows "view" if the single tokens are too short
    if ($pws.Count -eq 0 -and $o.Pos.Count -gt 0) { $j = ($o.Pos -join ''); if ($j.Length -ge 20) { $pws = @($j) } }
    if ($o.forget) { Remove-Item -LiteralPath (Join-Path $XL_HOME 'view.json') -ErrorAction SilentlyContinue }
    if ($pws.Count -eq 0) { $saved = XL-Json 'view.json'; if ($saved -and $saved.passwords) { $pws = @($saved.passwords) } }
    $remote = 0; $fresh = $false
    if ([XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped) { $port = [XL.Hub]::Port }
    else {
        $remote = XL-RemoteViewer
        if ($remote) { $port = $remote }
        else { [XL.Hub]::Page = [Text.Encoding]::UTF8.GetBytes($script:XLH); $port = [XL.Hub]::Start(17400, 17409); $fresh = $true }
    }
    $url = "http://127.0.0.1:$port/"
    $ids = @()
    foreach ($p in $pws) {
        if ($remote) {
            try { $r = Invoke-RestMethod -Method Post -Uri ($url + 'api/add') -Headers @{ 'X-XL' = '1' } -Body $p -TimeoutSec 5; $ids += @($r.ids) } catch { XL-Say ('  ✗ 密码无效: ' + $p) Red }
        } else {
            $err = ''; $id = [XL.Hub]::Add($p, [ref]$err)
            if ($id) { $ids += $id } else { XL-Say ('  ✗ ' + $err) Red }
        }
    }
    if (-not $remote) { XL-Save 'view.json' @{ passwords = @([XL.Hub]::Passwords()) } }
    elseif ($ids.Count) { try { $l = Invoke-RestMethod -Uri ($url + 'api/list') -TimeoutSec 5; } catch { } }
    XL-Say ''
    XL-Say ('══════════ 星驿 Link · 主机查看器  ' + $url + ' ══════════') Cyan
    if ($ids.Count -gt 0 -and -not $remote) {
        $deadline = [DateTime]::UtcNow.AddSeconds(8); $pending = @($ids)
        while ($pending.Count -gt 0 -and [DateTime]::UtcNow -lt $deadline) {
            Start-Sleep -Milliseconds 250
            foreach ($id in @($pending)) { $l = [XL.Hub]::Get($id); if ($l -and ($l.State -eq 'live' -or $l.State -eq 'locked')) { XL-Say ('  ✓ {0}  已连接  {1}×{2}  {3}' -f $l.Name, $l.SW, $l.SH, $l.Ip) Green; $pending = @($pending | Where-Object { $_ -ne $id }) } }
        }
        foreach ($id in $pending) { $l = [XL.Hub]::Get($id); if ($l) { XL-Say ('  … {0} 还没连上: {1}' -f $id, $l.Err) Yellow } }
    } elseif ($ids.Count -gt 0) { XL-Say ('  已把 ' + $ids.Count + ' 台添加到正在运行的查看器') Green }
    elseif ($pws.Count -eq 0) { XL-Say '  还没有从机。在从机运行 xl share 得到密码,然后:  xl view 密码   (也可以直接粘贴到网页顶部的输入框)' Yellow }
    if (($fresh -or $pws.Count -eq 0) -and -not $o.noopen) { XL-OpenBrowser $url }
    XL-Say '  再加一台从机: 再运行一次 xl view <新密码>,或粘贴到网页顶部输入框。窗口保持打开;xl stop 结束。' DarkGray
    XL-Hold $o
}

# ------------------------------------------------------------------------------------------------------ xl voice / say  (any PC)
function XL-CuPair {
    foreach ($f in @((Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu45\cu.ps1'))) {
        try { if (Test-Path -LiteralPath $f) { $t = [IO.File]::ReadAllText($f); $m = [regex]::Match($t, "Pair = '(QP-[A-Z0-9-]{16,})'"); if ($m.Success) { return $m.Groups[1].Value } } } catch { }
    }
    return ''
}
function XL-PairCode($o) {
    foreach ($c in @($o.pair, $env:XL_PAIR, $env:QTTS_PAIR_CODE)) { if ($c) { return [string]$c } }
    foreach ($t in $o.Pos) { if ($t -match '^(?i)QP-') { return $t } }
    $v = XL-Json 'voice.json'
    if ($v -and $v.pair) {
        $s = [string]$v.pair
        if ($s.StartsWith('dpapi:')) { try { return [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($s.Substring(6)), $null, 'CurrentUser')) } catch { } }
        elseif ($s.StartsWith('plain:')) { return $s.Substring(6) }
    }
    return (XL-CuPair)
}
function XL-PairStore([string]$code, [string]$url) {
    $s = 'plain:' + $code
    try { $s = 'dpapi:' + [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($code), $null, 'CurrentUser')) } catch { }
    XL-Save 'voice.json' @{ pair = $s; url = $url }
}
function XL-CuFlag { $d = $env:CU_HOME; if (-not $d) { $d = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'cu44' }; return (Join-Path $d 'voice-here.flag') }
function XL-Voice($o) {
    XL-Load
    $S = $global:XLS
    $code = XL-PairCode $o
    if (-not $code) { throw '需要配对码(QP-XXXXX-XXXXX-XXXXX-XXXXX,Kaggle 单元里 PAIR_CODE 那一个)。用法:  xl voice QP-XXXXX-…   (只需要输入一次,以后自己记住)' }
    try { [void][XL.Own]::Norm($code) } catch { throw $_.Exception.Message }
    $server = if ($o.server) { [string]$o.server } elseif ($env:QTTS_BEACON_SERVER) { $env:QTTS_BEACON_SERVER } else { 'https://ntfy.sh' }
    if ($o.release) {
        $v = XL-Json 'voice.json'; $url = if ($o.url) { [string]$o.url } elseif ($v -and $v.url) { [string]$v.url } else { '' }
        if (-not $url) { $pf = ''; $er = ''; $url = [XL.Beacon]::Find($code, $server, [ref]$pf, [ref]$er) }
        if ($url) { $st = 0; $r = [XL.Gate]::Owner($url, $code, 'release', 10, [ref]$st); XL-Say ('  Kaggle: ' + $r) DarkGray }
        Remove-Item -LiteralPath (XL-CuFlag) -ErrorAction SilentlyContinue
        try { [XL.Sink]::Clear() } catch { }
        XL-Say '✓ 这台电脑已放弃克隆语音(别的电脑现在可以 xl voice 接手)。' Green; return
    }
    $url = ''
    if ($o.url) { $url = ([string]$o.url).TrimEnd('/') }
    else {
        XL-Say '① 正在从中继查找 Kaggle 单元的当前地址…' Cyan
        for ($i = 1; $i -le 3 -and -not $url; $i++) {
            $pf = ''; $er = ''; $u = [XL.Beacon]::Find($code, $server, [ref]$pf, [ref]$er)
            if ($u) { $url = $u } else { if ($i -eq 3) { XL-Say ('  ✗ ' + $er) Red } else { Start-Sleep -Seconds 2 } }
        }
        if (-not $url) { $v = XL-Json 'voice.json'; if ($v -and $v.url) { $url = [string]$v.url; XL-Say ('  改用上次保存的地址 ' + $url) Yellow } }
    }
    if (-not $url) { throw '找不到 Kaggle 克隆语音的地址。先在 Kaggle 运行 V33 单元并等到「克隆语音已就绪」;或者 xl voice -Url https://….trycloudflare.com' }
    XL-Say ('   地址 ' + $url) DarkGray
    XL-Say '② 检查 Kaggle 服务…' Cyan
    $st = 0
    try { $hj = [XL.Gate]::Get($url, '/api/health', '', 15, [ref]$st) | ConvertFrom-Json } catch { throw ('连不上 Kaggle 服务: ' + $_.Exception.Message + '(隧道失效? Kaggle 会话结束了? 重新运行 Kaggle 单元)') }
    $act = [string]$hj.active_profile
    $ws = @($hj.workers); $hot = @($ws | Where-Object { $_.ready -and $_.healthy }).Count
    XL-Say ('   GPU 就绪 {0}/{1} · 激活的音色 {2}' -f $hot, $ws.Count, $(if ($act) { $act } else { '(无)' })) $(if ($act -and $hot -gt 0) { 'Green' } else { 'Yellow' })
    if (-not $act) { XL-Say '   ⚠ 还没有激活的克隆音色: 打开 Kaggle 网址 → Voice Lab 上传参考音频(只需一次)。' Yellow }
    XL-Say '③ 把克隆语音交给这台电脑…' Cyan
    $own = $null; try { $own = [XL.Gate]::Get($url, '/api/owner', $code, 10, [ref]$st) | ConvertFrom-Json } catch { }
    if ($own -and $own.locked -and -not $own.mine) {
        if (-not $own.takeover) {
            if ($own.bound) { throw 'Kaggle 单元还是 V32(没有「搬声音」功能),而且克隆声已绑定在另一台电脑。换成仓库里新的 kaggle(V33)重新运行,或在原来那台电脑上运行  xl voice -Release' }
            XL-Say '   (Kaggle 是 V32: 这台电脑第一次说话时自动绑定)' DarkGray
        } else {
            $tr = [XL.Gate]::Owner($url, $code, 'takeover', 10, [ref]$st)
            if ($st -eq 200) { $j = $tr | ConvertFrom-Json; XL-Say ('   ✓ 已绑定到这台电脑' + $(if ($j.moved) { '(从另一台电脑搬过来的;它不会再出克隆声)' } else { '' })) Green }
            else { throw ('Kaggle 拒绝了(HTTP ' + $st + '): ' + $tr + '   —— 配对码是否和 Kaggle 单元里的 PAIR_CODE 一致?') }
        }
    } elseif ($own -and $own.locked) { XL-Say '   ✓ 已经绑定在这台电脑' Green }
    else { XL-Say '   (Kaggle 没有开启主人锁,任何电脑都能用)' DarkGray }
    # sound device + local say server
    $sink = $S.Sink
    if (-not $sink) {
        try { $sink = [XL.Player]::new() } catch {
            if ($env:XL_NOAUDIO) { $sink = [XL.NullSink]::new() } else { throw ('这台电脑没有可用的声音输出: ' + $_.Exception.Message + '(远程桌面里要开「远程音频播放」)') }
        }
        $S.Sink = $sink
    }
    [XL.Sink]::Out = $sink; [XL.Sink]::Url = $url; [XL.Sink]::Code = $code; [XL.Sink]::Server = $server; [XL.Sink]::Profile = ''
    $sp = [XL.Sink]::Start(17410, 17419)
    XL-PairStore $code $url
    try { $fd = XL-CuFlag; [void][IO.Directory]::CreateDirectory((Split-Path $fd)); [IO.File]::WriteAllText($fd, ([XL.Own]::Fp() + '|' + [DateTime]::UtcNow.ToString('s')), [Text.UTF8Encoding]::new($false)) } catch { }
    XL-Say '④ 试听…' Cyan
    try {
        $ms = [XL.Gate]::Speak($url, $code, '克隆语音已经在这台电脑上就绪。', '', $sink, [Threading.CancellationToken]::None)
        [void]$sink.WaitIdle(30000)
        XL-Say ('   ✓ 听到了吗? 首声 {0} ms' -f $ms) Green
    } catch { XL-Say ('   ✗ 试听失败: ' + $_.Exception.Message) Red; if ($_.Exception.Message -match 'no voice profile') { XL-Say '     (先去 Kaggle 网址的 Voice Lab 激活克隆音色)' Yellow } }
    XL-Say ''
    XL-Say ('克隆语音现在在这台电脑播放。  说话:  xl say 你好      本机接口: POST http://127.0.0.1:{0}/say' -f $sp) Cyan
    XL-Say '这台电脑上的 Computer Use(CU 54.1 及以上)也会用克隆语音播报;放弃: xl voice -Release' DarkGray
    XL-Hold $o
}
function XL-Say-Cmd($o) {
    $text = ($o.Pos -join ' ').Trim()
    if (-not $text) { throw '用法: xl say 要说的话' }
    if ('XL.Sink' -as [type] -and [XL.Sink]::Running) {
        [XL.Sink]::Say($text)
        if ($o.wait) { while ([XL.Sink]::Pending -gt 0) { Start-Sleep -Milliseconds 100 }; [void]$global:XLS.Sink.WaitIdle(120000) }
        XL-Say ('  → 克隆语音: ' + $text) Green; return
    }
    foreach ($p in 17410..17419) {
        try { $r = Invoke-RestMethod -Method Post -Uri "http://127.0.0.1:$p/say" -Headers @{ 'X-XL' = '1' } -Body ([Text.Encoding]::UTF8.GetBytes($text)) -TimeoutSec 2; if ($r.ok) { XL-Say ('  → 克隆语音(另一个窗口里的 xl voice): ' + $text) Green; return } } catch { }
    }
    throw '这台电脑还没有开启克隆语音。先运行:  xl voice'
}

# ------------------------------------------------------------------------------------------------------ status / stop / fix / install / test / help
function XL-Stop {
    $S = $global:XLS
    if ('XL.Hub' -as [type]) { try { [XL.Hub]::Stop() } catch { } }
    if ($S.Sharer) { try { $S.Sharer.Stop() } catch { }; $S.Remove('Sharer') }
    if ('XL.Sink' -as [type]) { try { [XL.Sink]::Clear(); [XL.Sink]::Stop() } catch { } }
    XL-Say '✓ 已停止本窗口里的共享 / 查看 / 语音。' Green
}
function XL-Status {
    $S = $global:XLS
    XL-Say ('星驿 Link ' + $XL_VER + '  ·  PowerShell ' + $PSVersionTable.PSVersion + '  ·  数据目录 ' + $XL_HOME) Cyan
    if ($S.Sharer -and -not $S.Sharer.Stopped) { XL-Say ('  共享: 运行中 端口 {0}  查看者 {1}  已发 {2} 帧  {3}' -f $S.Sharer.Port, $S.Sharer.Viewers, $S.Sharer.Frames, $S.Sharer.LastError) Green } else { XL-Say '  共享: 未运行(xl share)' DarkGray }
    if ('XL.Hub' -as [type] -and [XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped) { XL-Say ('  查看器: http://127.0.0.1:{0}/  从机 {1} 台' -f [XL.Hub]::Port, [XL.Hub]::Count) Green } else { $r = XL-RemoteViewer; if ($r) { XL-Say ('  查看器: 在另一个窗口运行 http://127.0.0.1:{0}/' -f $r) Green } else { XL-Say '  查看器: 未运行(xl view 密码)' DarkGray } }
    if ('XL.Sink' -as [type] -and [XL.Sink]::Running) { XL-Say ('  克隆语音: 运行中 {0}  已说 {1} 句  {2}' -f [XL.Sink]::Url, [XL.Sink]::Spoken, [XL.Sink]::LastError) Green } else { XL-Say '  克隆语音: 未运行(xl voice)' DarkGray }
    if ($IsWindows) { XL-Say ('  防火墙放行: ' + $(if (XL-FwHas) { '是' } else { '否(xl fix)' })) DarkGray }
}
function XL-Fix {
    if (-not $IsWindows) { XL-Say '只有 Windows 需要。' Yellow; return }
    if (XL-FwHas) { XL-Say '✓ 防火墙规则「XingYi Link」已存在(TCP 17390-17399)。' Green; return }
    if (XL-FwAdd) { XL-Say '✓ 已放行 TCP 17390-17399。' Green } else { XL-Say '✗ 没有成功(需要管理员权限): 用「以管理员身份运行」的 pwsh 再运行 xl fix' Red }
}
function XL-Install {
    $path = Join-Path $XL_HOME 'xl.ps1'
    $full = $script:XL_SELF
    if (-not $full) { throw '无法取得脚本自身内容(请用一行命令方式运行 xl install)。' }
    [IO.File]::WriteAllText($path, $full, [Text.UTF8Encoding]::new($true))
    [IO.File]::WriteAllText((Join-Path $XL_HOME 'xl.cmd'), "@echo off`r`npwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File `"%~dp0xl.ps1`" %*`r`n", [Text.Encoding]::ASCII)
    XL-Say ('✓ 已保存到 ' + $XL_HOME + '  (xl.ps1 + xl.cmd)') Green
    XL-Say ('  以后离线也能用:  pwsh -NoProfile -File "' + $path + '" share') DarkGray
    XL-Say ('  想直接敲 xl: 把 ' + $XL_HOME + ' 加入 PATH(或  $env:Path += ";' + $XL_HOME + '")') DarkGray
}
function XL-Test {
    XL-Load
    $fails = 0
    $chk = { param($n, $ok, $d = '') if ($ok) { XL-Say ('  [PASS] ' + $n + '  ' + $d) Green } else { XL-Say ('  [FAIL] ' + $n + '  ' + $d) Red; $script:xlfail++ } }
    $script:xlfail = 0
    XL-Say '--- 星驿 Link 自检 ---' Cyan
    # 1 password
    $k = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); $enc = [XL.Pass]::FromKey($k, 17390, [string[]]@('192.168.1.23', '100.64.0.9')).Encode(); $e = ''; $dec = [XL.Pass]::Decode($enc, [ref]$e)
    & $chk '密码编码/解码' ($dec -and $dec.Port -eq 17390 -and $dec.Ips.Count -eq 2 -and $dec.Ips[0] -eq '192.168.1.23' -and [Convert]::ToHexString($dec.Key) -eq [Convert]::ToHexString($k)) $enc
    $bad = $enc.Substring(0, 8) + $(if ($enc[8] -eq 'A') { 'B' } else { 'A' }) + $enc.Substring(9); $e2 = ''
    & $chk '复制错一个字符会被发现' (-not [XL.Pass]::Decode($bad, [ref]$e2)) $e2
    $low = [XL.Pass]::Decode(($enc.ToLowerInvariant() -replace '-', ' '), [ref]$e2)
    & $chk '大小写 / 空格 / 连字符不影响' ($null -ne $low)
    # 2 owner credentials = the Python / Go / CU 54 reference
    $ok = ([Convert]::ToHexString([XL.Own]::OwnerKey('QP-ABCDE-FGHIJ-KLMNO-PQRST')).ToLowerInvariant() -eq 'fb6692c120a57a26f831f6d693b284542a827b0e15e30306bf2deb407714b9e0')
    & $chk '主人密钥 = Kaggle(Python/Go) 参考值' $ok
    $fp = [XL.Own]::Fp(); & $chk '机器指纹稳定(32 位十六进制)' ($fp -match '^[0-9a-f]{32}$' -and $fp -eq [XL.Own]::Fp()) $fp.Substring(0, 8)
    # 3 beacon unseal (vector from beacon_vectors.txt)
    $sealed = 'QB1.ABEiM0RVZneImaq7zN3u_w.0Qle50DgPvLxKrW3DDsYTRuXt_xIp29h1IUW3lVNkz3Al-Fd7TexAfNU6sseS5-c_RzXVei7o70tZ44OpjDDechz2AbAdll6mWd6QQ.GzD960IosGwJMTu1nfEkaA'
    $pl = [XL.Beacon]::Unseal('QP-ABCDE-FGHIJ-KLMNO-PQRST', $sealed)
    & $chk '地址密封 = Kaggle 参考向量(能解开 Kaggle 发布的地址)' ($pl -and [Text.Encoding]::UTF8.GetString($pl).Contains('a-b-c.trycloudflare.com'))
    & $chk '地址密封: 篡改 / 错码被拒绝' (($null -eq [XL.Beacon]::Unseal('QP-ABCDE-FGHIJ-KLMNO-PQRST', $sealed.Replace('GzD960', 'GzD961'))) -and ($null -eq [XL.Beacon]::Unseal('QP-ZZZZZ-FGHIJ-KLMNO-PQRST', $sealed)))
    & $chk '说话 / 搬声音 两种签名与 Kaggle 参考值一致' (([XL.Own]::Tag('QP-ABCDE-FGHIJ-KLMNO-PQRST', 'speak', '0123456789abcdef0123456789abcdef') -eq 'd5c8348da08740443d1731e502c851d58f6605bee135e61a561b02a147affb39') -and ([XL.Own]::Tag('QP-ABCDE-FGHIJ-KLMNO-PQRST', 'claim', '0123456789abcdef0123456789abcdef') -eq '59756b5302e3b2710b621bd1ab21a88ee63ed528ac207b72dff5e15f09458629'))
    # 4 loopback screen path (encrypted, real sockets)
    $jpg = [byte[]](0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6, 7, 8, 0xFF, 0xD9)
    $key = [Security.Cryptography.RandomNumberGenerator]::GetBytes(12); $sh = [XL.Sharer]::new($key); $sh.TestJpg = $jpg; $port = $sh.Start(18400, 18499)
    $startedHub = $false
    try {
        if (-not ([XL.Hub]::Port -gt 0 -and -not [XL.Hub]::Stopped)) { [XL.Hub]::Page = [Text.Encoding]::UTF8.GetBytes($script:XLH); [void][XL.Hub]::Start(17400, 17409); $startedHub = $true }
        $pw = [XL.Pass]::FromKey($key, $port, [string[]]@('127.0.0.1')).Encode(); $err = ''; $id = [XL.Hub]::Add($pw, [ref]$err)
        $t0 = [DateTime]::UtcNow; $l = [XL.Hub]::Get($id); while ($l.Frames -lt 2 -and ([DateTime]::UtcNow - $t0).TotalSeconds -lt 8) { Start-Sleep -Milliseconds 100 }
        & $chk '主机↔从机: 加密连接 + 画面送达' ($l.Frames -ge 1) ('frames ' + $l.Frames + ' ' + $l.Err)
        $hc = [Net.Http.HttpClient]::new(); $snap = $hc.GetByteArrayAsync("http://127.0.0.1:$([XL.Hub]::Port)/snap/$id.jpg").GetAwaiter().GetResult(); $hc.Dispose()
        & $chk '查看器页面取到的画面与发送的逐字节一致' ([Convert]::ToHexString($snap) -eq [Convert]::ToHexString($jpg))
        $wrong = [XL.Pass]::FromKey([Security.Cryptography.RandomNumberGenerator]::GetBytes(12), $port, [string[]]@('127.0.0.1')).Encode(); $id2 = [XL.Hub]::Add($wrong, [ref]$err); Start-Sleep -Milliseconds 1200
        $l2 = [XL.Hub]::Get($id2); & $chk '错误的密码连不上(从机拒绝)' ($l2.Frames -eq 0 -and $l2.Err) $l2.Err
        [void][XL.Hub]::Remove($id2); [void][XL.Hub]::Remove($id)
    } finally { $sh.Stop(); if ($startedHub) { [XL.Hub]::Stop() } }
    # 5 this PC
    if ($IsWindows) {
        $c = [XL.Cap]::new(); try { [ulong]$sg = 0; $g = $c.Grab(1280, [ref]$sg); $j = if ($g) { $c.Jpeg(60) } else { $null } } finally { $c.Dispose() }
        & $chk '本机屏幕抓取 + JPEG' ($g -and $j.Length -gt 2000) $(if ($j) { '' + $c.W + '×' + $c.H + ' ' + $j.Length + ' bytes' } else { '抓取失败(锁屏/远程桌面最小化?)' })
        try { $pl = [XL.Player]::new(); $pl.Dispose(); $okA = $true } catch { $okA = $false }
        & $chk '声音输出设备可用' $okA
        & $chk '防火墙已放行(从机才需要)' (XL-FwHas) '(没有就运行 xl fix)'
    } else { XL-Say '  (非 Windows: 跳过屏幕抓取 / 声卡 / 防火墙检查)' DarkGray }
    $ips = [XL.Net]::Addrs(); XL-Say ('  本机地址: ' + ($ips -join ' / ')) DarkGray
    if ($script:xlfail -eq 0) { XL-Say '全部通过。' Green } else { XL-Say ('有 ' + $script:xlfail + ' 项未通过。') Red }
}
function XL-Hold($o) {
    if ($env:XL_NOHOLD) { return }
    $cl = [Environment]::GetCommandLineArgs() -join ' '
    $auto = ($cl -match '(?i)\s-(file|command|c|f|encodedcommand)\s') -and ($cl -notmatch '(?i)-noexit')
    if (-not ($o.hold -or $auto)) { return }
    XL-Say '(保持运行中,Ctrl+C 退出)' DarkGray
    try { while ($true) { Start-Sleep -Seconds 5 } } finally { }
}
function XL-Help {
    XL-Say '星驿 Link · xl' Cyan
    XL-Say '  从机    xl share                   共享本机屏幕,得到密码 XL-…' White
    XL-Say '  主机    xl view <密码> [<密码>…]     在浏览器里同时看多台从机(再次运行可继续添加)' White
    XL-Say '  语音    xl voice [配对码]           让 Kaggle 克隆语音在【这台】电脑播放(主机或任意从机)' White
    XL-Say '          xl say 你好                 用克隆语音说话      xl voice -Release  放弃' White
    XL-Say '  其他    xl status | xl stop | xl fix(防火墙) | xl test(自检) | xl install' White
    XL-Say '  选项    share: -New 换新密码  -Name 名字  -Ip 指定地址     view: -NoOpen 不打开浏览器  -Forget 忘记已保存的从机' DarkGray
    XL-Say '          voice: -Url 直接给 Kaggle 地址  -Server 中继地址  -Pair 配对码' DarkGray
}

# ------------------------------------------------------------------------------------------------------ main
$script:XL_SELF = $MyInvocation.MyCommand.ScriptBlock.ToString()
$XL_CMD = if ($args.Count -gt 0) { ([string]$args[0]).ToLowerInvariant() } else { 'help' }
$XL_O = XL-Args @($args | Select-Object -Skip 1)
try {
    switch ($XL_CMD) {
        'share'   { XL-Share $XL_O }
        'view'    { XL-View $XL_O }
        'voice'   { XL-Voice $XL_O }
        'say'     { XL-Say-Cmd $XL_O }
        'stop'    { XL-Stop }
        'status'  { XL-Status }
        'fix'     { XL-Fix }
        'install' { XL-Install }
        'test'    { XL-Test }
        default   { XL-Help }
    }
} catch {
    Write-Host ('✗ ' + $_.Exception.Message) -ForegroundColor Red
    if ($env:XL_DEBUG) { Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray }
}
