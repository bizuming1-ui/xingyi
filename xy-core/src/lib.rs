//! xy-core: byte-exact Rust port of `Xy65.Office.Check` from Start-Xingyi.ps1 (CU 67.0).
//!
//! Contract (the only thing the launcher relies on):
//!   * `check_office` returns `Outcome::Verdict { why, info }` with EXACTLY the strings the C# code returns
//!     (`why == ""` means the package is whole), or `Outcome::Decline(reason)`.
//!   * `Decline` means "I am not sure to be identical to the C# reader" -> the launcher then runs the C# check.
//!     So every doubtful or exotic input (zip64, encryption, Deflate64, odd names, bad streams, IO errors,
//!     UTF-16 XML, ...) is declined instead of being judged. A wrong verdict is the only unacceptable result.
use std::io::{Read, Seek, SeekFrom};

pub const VERSION: &str = "xy-core 1.0.0 office-protocol 1";

pub const OFFICE_EXT: [&str; 10] = [
    ".docx", ".docm", ".dotx", ".pptx", ".pptm", ".potx", ".ppsx", ".xlsx", ".xlsm", ".xltx",
];

#[derive(Debug, PartialEq, Eq, Clone)]
pub enum Outcome {
    Verdict { why: String, info: String },
    Decline(String),
}

enum Stop {
    Final(String),
    Decline(String),
}
type R<T> = Result<T, Stop>;

fn decline<T>(m: &str) -> R<T> {
    Err(Stop::Decline(m.to_string()))
}
fn fin<T>(m: String) -> R<T> {
    Err(Stop::Final(m))
}
fn io<T>(r: std::io::Result<T>) -> R<T> {
    r.map_err(|e| Stop::Decline(format!("io: {e}")))
}

const MSG_NOT_PK: &str = "内容不是 Office 压缩包(可能是纯文字,或者还没写完)";
const MSG_OLE: &str = "这是旧格式或带密码加密的文件,下一台电脑无法直接读取";
const MSG_BAD_ZIP: &str = "压缩包不完整或已损坏(文件可能还没写完)";
const MAX_CT: u64 = 8 << 20;
const MAX_MAIN: u64 = 256 << 20;
const CRC_PASS_LIMIT: u64 = 64 << 20;

pub fn is_office_name(name: &str) -> bool {
    match ext_of(name) {
        Some(e) => OFFICE_EXT.contains(&e.as_str()),
        None => false,
    }
}

/// Same rule as .NET `Path.GetExtension` (last '.' after the last separator; "" when it ends with '.'), lower-cased.
pub fn ext_of(path: &str) -> Option<String> {
    let base = path.rsplit(|c| c == '/' || c == '\\' || c == ':').next().unwrap_or(path);
    let i = base.rfind('.')?;
    if i + 1 >= base.len() {
        return None;
    }
    Some(base[i..].to_lowercase())
}

// ---------------------------------------------------------------------------------------------- XML "is it closed?"
// .NET string.Trim(): char.IsWhiteSpace (U+001C..U+001F are NOT white space there - verified on .NET 8).
fn ws(c: u16) -> bool {
    matches!(c, 0x09..=0x0D | 0x20 | 0x85 | 0xA0 | 0x1680 | 0x2000..=0x200A | 0x2028 | 0x2029 | 0x202F | 0x205F | 0x3000)
}
fn trim(s: &[u16]) -> &[u16] {
    let mut a = 0;
    let mut b = s.len();
    while a < b && ws(s[a]) {
        a += 1;
    }
    while b > a && ws(s[b - 1]) {
        b -= 1;
    }
    &s[a..b]
}
fn trim_start_bom(s: &[u16]) -> &[u16] {
    let mut a = 0;
    while a < s.len() && s[a] == 0xFEFF {
        a += 1;
    }
    &s[a..]
}
fn ascii16(s: &str) -> Vec<u16> {
    s.encode_utf16().collect()
}
fn rfind16(h: &[u16], n: &[u16]) -> Option<usize> {
    if h.len() < n.len() {
        return None;
    }
    (0..=h.len() - n.len()).rev().find(|&i| &h[i..i + n.len()] == n)
}

/// `Whole(xml, local)` of the C# code.
pub fn whole(xml: &str, local: &str) -> bool {
    let u: Vec<u16> = xml.encode_utf16().collect();
    let t = trim(trim_start_bom(trim(&u)));
    if t.len() < 8 || t[0] != b'<' as u16 || t[t.len() - 1] != b'>' as u16 {
        return false;
    }
    let i = match rfind16(t, &ascii16("</")) {
        Some(i) => i,
        None => return false,
    };
    // Substring(i + 2, t.Length - i - 3)
    if i + 2 > t.len() - 1 {
        return false;
    }
    let tag = trim(&t[i + 2..t.len() - 1]);
    if tag.contains(&(b'<' as u16)) {
        return false;
    }
    let loc = match tag.iter().position(|&c| c == b':' as u16) {
        Some(c) => &tag[c + 1..],
        None => tag,
    };
    loc == ascii16(local).as_slice()
}

fn count(s: &str, needle: &str) -> usize {
    let (h, n) = (s.as_bytes(), needle.as_bytes());
    let (mut c, mut i) = (0usize, 0usize);
    while i + n.len() <= h.len() {
        if &h[i..i + n.len()] == n {
            c += 1;
            i += n.len();
        } else {
            i += 1;
        }
    }
    c
}

// ---------------------------------------------------------------------------------------------- zip reader
struct Entry {
    name: String,
    method: u16,
    crc: u32,
    csize: u64,
    usize_: u64,
    local: u64,
}

fn u16le(b: &[u8], o: usize) -> u16 {
    u16::from_le_bytes([b[o], b[o + 1]])
}
fn u32le(b: &[u8], o: usize) -> u32 {
    u32::from_le_bytes([b[o], b[o + 1], b[o + 2], b[o + 3]])
}

fn read_at<S: Read + Seek>(s: &mut S, off: u64, n: usize) -> R<Vec<u8>> {
    io(s.seek(SeekFrom::Start(off)))?;
    let mut v = vec![0u8; n];
    io(s.read_exact(&mut v))?;
    Ok(v)
}

fn central_directory<S: Read + Seek>(s: &mut S, len: u64) -> R<Vec<Entry>> {
    // End Of Central Directory: look in a superset of the window the .NET reader uses; none there = .NET cannot find it either.
    let tail_len = len.min(70_000) as usize;
    let tail_off = len - tail_len as u64;
    let tail = read_at(s, tail_off, tail_len)?;
    let sig = [0x50u8, 0x4b, 0x05, 0x06];
    let pos = match (0..tail.len().saturating_sub(3)).rev().find(|&i| tail[i..i + 4] == sig) {
        Some(p) => p,
        None => return fin(MSG_BAD_ZIP.to_string()),
    };
    if tail.len() - pos < 22 {
        return decline("short EOCD");
    }
    let e = &tail[pos..];
    let (disk, cd_disk, n_disk, n_tot) = (u16le(e, 4), u16le(e, 6), u16le(e, 8), u16le(e, 10));
    let (cd_size, cd_off, clen) = (u32le(e, 12) as u64, u32le(e, 16) as u64, u16le(e, 20) as usize);
    if disk != 0 || cd_disk != 0 || n_disk != n_tot || n_tot == 0xFFFF || cd_size == 0xFFFF_FFFF || cd_off == 0xFFFF_FFFF {
        return decline("multi-disk or zip64");
    }
    if e.len() - 22 != clen {
        return decline("EOCD comment length mismatch");
    }
    let eocd_pos = tail_off + pos as u64;
    if cd_off + cd_size != eocd_pos {
        return decline("central directory is not directly before EOCD");
    }
    let cd = read_at(s, cd_off, cd_size as usize)?;
    let mut out = Vec::with_capacity(n_tot as usize);
    let mut p = 0usize;
    for _ in 0..n_tot {
        if p + 46 > cd.len() || cd[p..p + 4] != [0x50, 0x4b, 0x01, 0x02] {
            return decline("bad central header");
        }
        let flags = u16le(&cd, p + 8);
        let method = u16le(&cd, p + 10);
        let crc = u32le(&cd, p + 16);
        let cs = u32le(&cd, p + 20) as u64;
        let us = u32le(&cd, p + 24) as u64;
        let (nl, xl, cl) = (u16le(&cd, p + 28) as usize, u16le(&cd, p + 30) as usize, u16le(&cd, p + 32) as usize);
        let dsk = u16le(&cd, p + 34);
        let lo = u32le(&cd, p + 42) as u64;
        if p + 46 + nl + xl + cl > cd.len() {
            return decline("central header overruns");
        }
        if flags & 0x2041 != 0 || (method != 0 && method != 8) {
            return decline("encrypted / exotic method");
        }
        if cs == 0xFFFF_FFFF || us == 0xFFFF_FFFF || lo == 0xFFFF_FFFF || dsk != 0 {
            return decline("zip64 entry");
        }
        let nb = &cd[p + 46..p + 46 + nl];
        if nb.iter().any(|&b| !(0x20..=0x7E).contains(&b) || b == b'\\') {
            return decline("unusual entry name");
        }
        out.push(Entry { name: String::from_utf8_lossy(nb).into_owned(), method, crc, csize: cs, usize_: us, local: lo });
        p += 46 + nl + xl + cl;
    }
    if p != cd.len() {
        return decline("central directory has trailing bytes");
    }
    Ok(out)
}

enum Sink {
    Continue,
    Stop,
}

/// Inflate one entry, handing the plain bytes to `sink`. Anything that is not a clean, complete stream is declined.
fn stream_entry<S: Read + Seek>(s: &mut S, len: u64, e: &Entry, sink: &mut dyn FnMut(&[u8]) -> Sink) -> R<()> {
    let lh = read_at(s, e.local, 30)?;
    if lh[0..4] != [0x50, 0x4b, 0x03, 0x04] {
        return decline("bad local header");
    }
    let start = e.local + 30 + u16le(&lh, 26) as u64 + u16le(&lh, 28) as u64;
    if start + e.csize > len {
        return decline("entry data outside file");
    }
    io(s.seek(SeekFrom::Start(start)))?;
    let mut left = e.csize;
    let mut inbuf = vec![0u8; 64 * 1024];
    if e.method == 0 {
        while left > 0 {
            let n = left.min(inbuf.len() as u64) as usize;
            io(s.read_exact(&mut inbuf[..n]))?;
            left -= n as u64;
            if let Sink::Stop = sink(&inbuf[..n]) {
                return Ok(());
            }
        }
        return Ok(());
    }
    use miniz_oxide::inflate::stream::InflateState;
    use miniz_oxide::{DataFormat, MZFlush, MZStatus};
    let mut st = InflateState::new_boxed(DataFormat::Raw);
    let mut out = vec![0u8; 128 * 1024];
    let (mut have, mut off) = (0usize, 0usize);
    loop {
        if off == have && left > 0 {
            let n = left.min(inbuf.len() as u64) as usize;
            io(s.read_exact(&mut inbuf[..n]))?;
            left -= n as u64;
            have = n;
            off = 0;
        }
        let r = miniz_oxide::inflate::stream::inflate(&mut st, &inbuf[off..have], &mut out, MZFlush::None);
        off += r.bytes_consumed;
        if r.bytes_written > 0 {
            if let Sink::Stop = sink(&out[..r.bytes_written]) {
                return Ok(());
            }
        }
        match r.status {
            Ok(MZStatus::StreamEnd) => return Ok(()),
            Ok(_) => {
                if r.bytes_consumed == 0 && r.bytes_written == 0 && off == have && left == 0 {
                    return decline("deflate stream ends early");
                }
            }
            Err(miniz_oxide::MZError::Buf) => {
                if off == have && left == 0 {
                    return decline("deflate stream ends early");
                }
            }
            Err(_) => return decline("deflate error"),
        }
    }
}

fn read_text<S: Read + Seek>(s: &mut S, len: u64, e: &Entry, max: u64) -> R<Option<String>> {
    if e.usize_ > max {
        return Ok(None);
    }
    let mut buf: Vec<u8> = Vec::with_capacity(e.usize_.min(1 << 20) as usize);
    let mut over = false;
    stream_entry(s, len, e, &mut |c| {
        buf.extend_from_slice(c);
        if buf.len() as u64 > max {
            over = true;
            Sink::Stop
        } else {
            Sink::Continue
        }
    })?;
    if over || buf.len() as u64 != e.usize_ {
        return decline("text part length differs from its header");
    }
    let b: &[u8] = if buf.starts_with(&[0xEF, 0xBB, 0xBF]) { &buf[3..] } else { &buf };
    match std::str::from_utf8(b) {
        Ok(t) => Ok(Some(t.to_string())),
        Err(_) => decline("not strict UTF-8 text"),
    }
}

/// Port of `Xy65.Office.Check`. `ext` is the lower-case extension with the dot (".pptx").
pub fn check_office<S: Read + Seek>(ext: &str, s: &mut S) -> Outcome {
    match check_inner(ext, s) {
        Ok(info) => Outcome::Verdict { why: String::new(), info },
        Err(Stop::Final(why)) => Outcome::Verdict { why, info: String::new() },
        Err(Stop::Decline(r)) => Outcome::Decline(r),
    }
}

fn check_inner<S: Read + Seek>(ext: &str, s: &mut S) -> R<String> {
    if !OFFICE_EXT.contains(&ext) {
        return decline("not an Office extension");
    }
    let kind = if ext.starts_with(".d") { "docx" } else if ext.starts_with(".p") { "pptx" } else { "xlsx" };
    let (main, root) = match kind {
        "docx" => ("word/document.xml", "document"),
        "pptx" => ("ppt/presentation.xml", "presentation"),
        _ => ("xl/workbook.xml", "workbook"),
    };
    let len = io(s.seek(SeekFrom::End(0)))?;
    if len == 0 {
        return fin("文件是空的".into());
    }
    if len < 4 {
        return fin("文件太小,可能还没有写完".into());
    }
    let sig = read_at(s, 0, 4)?;
    if sig == [0xD0, 0xCF, 0x11, 0xE0] {
        return fin(MSG_OLE.into());
    }
    if sig[0] != b'P' || sig[1] != b'K' {
        return fin(MSG_NOT_PK.into());
    }
    let entries = central_directory(s, len)?;
    let (mut ct, mut mp, mut slides) = (None, None, 0usize);
    for (i, e) in entries.iter().enumerate() {
        if e.name == "[Content_Types].xml" {
            ct = Some(i);
        } else if e.name == main {
            mp = Some(i);
        } else if kind == "pptx" && e.name.starts_with("ppt/slides/slide") && e.name.ends_with(".xml") {
            slides += 1;
        }
    }
    let ct = match ct {
        Some(i) => &entries[i],
        None => return fin("缺少 [Content_Types].xml,不是完整的 Office 文件".into()),
    };
    let mp = match mp {
        Some(i) => &entries[i],
        None => return fin(format!("缺少主文档部分 {main}")),
    };
    if len <= CRC_PASS_LIMIT {
        let mut all: u64 = 0;
        for e in entries.iter().filter(|e| !e.name.ends_with('/')) {
            let mut tot: u64 = 0;
            let mut h = crc32fast::Hasher::new();
            let mut huge = false;
            stream_entry(s, len, e, &mut |c| {
                tot += c.len() as u64;
                if tot > (1 << 30) {
                    huge = true;
                    return Sink::Stop;
                }
                h.update(c);
                Sink::Continue
            })?;
            if huge {
                return fin("解压后异常巨大,已拒绝".into());
            }
            // Only a CLEAN entry is judged here. A damaged deflate stream is read differently by zlib (.NET) and miniz, and .NET also
            // cuts the read at the declared size, so those cases are declined and the C# reader gives the verdict (differential-tested).
            if tot != e.usize_ {
                return decline("entry length differs from its header");
            }
            if h.finalize() != e.crc {
                if e.method == 0 {
                    return fin(format!("压缩包里的 {} 内容已损坏(CRC 校验不符)", e.name));
                }
                return decline("crc differs on a compressed entry");
            }
            all += tot;
            if all > (3u64 << 30) {
                return fin("解压后异常巨大,已拒绝".into());
            }
        }
    }
    if let Some(t) = read_text(s, len, ct, MAX_CT)? {
        if !whole(&t, "Types") {
            return fin("[Content_Types].xml 没有写完整".into());
        }
    }
    let mt = read_text(s, len, mp, MAX_MAIN)?;
    if let Some(t) = &mt {
        if !whole(t, root) {
            return fin(format!("{main} 没有写完整(XML 没有正确结束)"));
        }
    }
    Ok(match kind {
        "pptx" => format!("pptx · {slides} 张幻灯片"),
        "docx" => {
            let p = mt.as_ref().map_or(0, |t| count(t, "<w:p>") + count(t, "<w:p "));
            if p > 0 { format!("docx · {p} 个段落") } else { "docx · 结构完整".to_string() }
        }
        _ => {
            let n = mt.as_ref().map_or(0, |t| count(t, "<sheet ") + count(t, ":sheet "));
            if n > 0 { format!("xlsx · {n} 个工作表") } else { "xlsx · 结构完整".to_string() }
        }
    })
}

/// Convenience for files on disk.
pub fn check_file(path: &std::path::Path) -> Outcome {
    let name = path.to_string_lossy();
    let ext = match ext_of(&name) {
        Some(e) => e,
        None => return Outcome::Decline("no extension".into()),
    };
    match std::fs::File::open(path) {
        Ok(f) => check_office(&ext, &mut std::io::BufReader::with_capacity(1 << 16, f)),
        Err(e) => Outcome::Decline(format!("open: {e}")),
    }
}

// ---------------------------------------------------------------------------------------------- WebAssembly (browser simulator)
#[cfg(target_arch = "wasm32")]
pub mod wasm {
    use super::*;
    use std::io::Cursor;
    static mut OUT: Vec<u8> = Vec::new();

    #[no_mangle]
    pub extern "C" fn xy_alloc(n: usize) -> *mut u8 {
        let mut v = Vec::<u8>::with_capacity(n);
        let p = v.as_mut_ptr();
        std::mem::forget(v);
        p
    }
    #[no_mangle]
    pub unsafe extern "C" fn xy_free(p: *mut u8, n: usize) {
        drop(Vec::from_raw_parts(p, 0, n));
    }
    /// Returns a pointer to "<status>\n<why>\n<info>" (status: V = verdict, D = decline); length via `xy_out_len`.
    #[no_mangle]
    pub unsafe extern "C" fn xy_check(data: *const u8, n: usize, ext: *const u8, en: usize) -> *const u8 {
        let d = std::slice::from_raw_parts(data, n);
        let e = std::str::from_utf8(std::slice::from_raw_parts(ext, en)).unwrap_or("").to_lowercase();
        let o = match check_office(&e, &mut Cursor::new(d)) {
            Outcome::Verdict { why, info } => format!("V\n{why}\n{info}"),
            Outcome::Decline(r) => format!("D\n{r}\n"),
        };
        let out = &mut *std::ptr::addr_of_mut!(OUT);
        *out = o.into_bytes();
        out.as_ptr()
    }
    #[no_mangle]
    pub unsafe extern "C" fn xy_out_len() -> usize {
        (*std::ptr::addr_of!(OUT)).len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Cursor;

    #[test]
    fn whole_matches_csharp_rules() {
        assert!(whole("<?xml version=\"1.0\"?>\n<w:document a=\"1\"><w:body/></w:document>", "document"));
        assert!(whole("\u{feff}<document></document>\r\n", "document"));
        assert!(whole("\u{3000}<a:b:document></a:b:document>", "b:document"), "local name = text after the FIRST colon");
        assert!(whole("<p:presentation></ p:presentation >", "presentation"));
        assert!(!whole("<w:document><w:body>", "document"));
        assert!(!whole("<a/>", "a"));
        assert!(!whole("<w:document></w:other>", "document"));
        assert!(!whole("<x></x\u{1c}>", "x"), "U+001C is not white space in .NET");
        assert!(!whole("<w:document>< /w:document", "document"));
    }
    #[test]
    fn extension_rule() {
        assert_eq!(ext_of("C:\\a b\\Report.PPTX").as_deref(), Some(".pptx"));
        assert_eq!(ext_of("a.b/c"), None);
        assert_eq!(ext_of("x."), None);
        assert!(is_office_name("汇报 v2.docx"));
        assert!(!is_office_name("notes.txt"));
    }
    #[test]
    fn counting_is_non_overlapping() {
        assert_eq!(count("<w:p><w:p ><w:p>", "<w:p>"), 2);
        assert_eq!(count("aaaa", "aa"), 2);
    }
    #[test]
    fn small_inputs() {
        let v = |b: &[u8]| check_office(".docx", &mut Cursor::new(b.to_vec()));
        assert_eq!(v(b""), Outcome::Verdict { why: "文件是空的".into(), info: "".into() });
        assert_eq!(v(b"PK\x03"), Outcome::Verdict { why: "文件太小,可能还没有写完".into(), info: "".into() });
        assert_eq!(v(b"hello world"), Outcome::Verdict { why: MSG_NOT_PK.into(), info: "".into() });
        assert_eq!(v(&[0xD0, 0xCF, 0x11, 0xE0, 0, 0]), Outcome::Verdict { why: MSG_OLE.into(), info: "".into() });
        assert_eq!(v(b"PK\x03\x04 just a header, no end of central directory"), Outcome::Verdict { why: MSG_BAD_ZIP.into(), info: "".into() });
        assert!(matches!(check_office(".txt", &mut Cursor::new(vec![0u8; 8])), Outcome::Decline(_)));
    }
    /// hand-built stored zip: [Content_Types].xml + word/document.xml (no external zip writer needed)
    fn stored_zip(parts: &[(&str, &[u8])], bad_crc: bool) -> Vec<u8> {
        let (mut out, mut cd) = (Vec::new(), Vec::new());
        for (n, d) in parts {
            let mut crc = crc32fast::hash(d);
            if bad_crc { crc ^= 1; }
            let off = out.len() as u32;
            out.extend_from_slice(&[0x50, 0x4b, 3, 4, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
            for v in [crc, d.len() as u32, d.len() as u32] { out.extend_from_slice(&v.to_le_bytes()); }
            out.extend_from_slice(&(n.len() as u16).to_le_bytes()); out.extend_from_slice(&[0, 0]);
            out.extend_from_slice(n.as_bytes()); out.extend_from_slice(d);
            cd.extend_from_slice(&[0x50, 0x4b, 1, 2, 20, 0, 20, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
            for v in [crc, d.len() as u32, d.len() as u32] { cd.extend_from_slice(&v.to_le_bytes()); }
            cd.extend_from_slice(&(n.len() as u16).to_le_bytes());
            cd.extend_from_slice(&[0u8; 12]); cd.extend_from_slice(&off.to_le_bytes()); cd.extend_from_slice(n.as_bytes());
        }
        let cdo = out.len() as u32; out.extend_from_slice(&cd);
        out.extend_from_slice(&[0x50, 0x4b, 5, 6, 0, 0, 0, 0]);
        out.extend_from_slice(&(parts.len() as u16).to_le_bytes()); out.extend_from_slice(&(parts.len() as u16).to_le_bytes());
        out.extend_from_slice(&(cd.len() as u32).to_le_bytes()); out.extend_from_slice(&cdo.to_le_bytes()); out.extend_from_slice(&[0, 0]);
        out
    }
    #[test]
    fn stored_packages() {
        let ct: &[u8] = b"<?xml version=\"1.0\"?><Types xmlns=\"x\"></Types>";
        let doc: &[u8] = b"<w:document xmlns:w=\"x\"><w:body><w:p><w:r/></w:p><w:p w:a=\"1\"/></w:body></w:document>";
        let ok = stored_zip(&[("[Content_Types].xml", ct), ("word/document.xml", doc)], false);
        assert_eq!(check_office(".docx", &mut Cursor::new(ok.clone())), Outcome::Verdict { why: "".into(), info: "docx · 2 个段落".into() });
        let cut = stored_zip(&[("[Content_Types].xml", ct), ("word/document.xml", &doc[..doc.len() - 9])], false);
        assert_eq!(check_office(".docx", &mut Cursor::new(cut)), Outcome::Verdict { why: "word/document.xml 没有写完整(XML 没有正确结束)".into(), info: "".into() });
        let bad = stored_zip(&[("[Content_Types].xml", ct), ("word/document.xml", doc)], true);
        assert_eq!(check_office(".docx", &mut Cursor::new(bad)), Outcome::Verdict { why: "压缩包里的 [Content_Types].xml 内容已损坏(CRC 校验不符)".into(), info: "".into() });
        let nomain = stored_zip(&[("[Content_Types].xml", ct)], false);
        assert_eq!(check_office(".pptx", &mut Cursor::new(nomain)), Outcome::Verdict { why: "缺少主文档部分 ppt/presentation.xml".into(), info: "".into() });
        // every proper prefix of a valid package must be refused or declined, never accepted
        for n in 0..ok.len() {
            if let Outcome::Verdict { why, .. } = check_office(".docx", &mut Cursor::new(ok[..n].to_vec())) { assert!(!why.is_empty(), "prefix {n} accepted"); }
        }
    }
}
