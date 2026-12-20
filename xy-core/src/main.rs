//! xy-core command line.
//!   xy-core version
//!   xy-core office <file>        -> stdout "XYCORE1\n<why>\n<info>\n", exit 0  (why == "" -> package is whole)
//!                                   exit 3 + reason on stderr = "decline": the caller must use its own (C#) check
//!   xy-core office-batch <list>  -> one line per path: "path<TAB>V<TAB>why<TAB>info" / "path<TAB>D<TAB>reason" (differential tests)
use std::io::Write;
use xy_core::{check_file, Outcome, VERSION};

fn main() {
    let a: Vec<String> = std::env::args().skip(1).collect();
    let code = match a.first().map(String::as_str) {
        Some("version") => {
            println!("{VERSION}");
            0
        }
        Some("office") if a.len() == 2 => match check_file(std::path::Path::new(&a[1])) {
            Outcome::Verdict { why, info } => {
                let mut o = std::io::stdout().lock();
                let _ = write!(o, "XYCORE1\n{why}\n{info}\n");
                let _ = o.flush();
                0
            }
            Outcome::Decline(r) => {
                eprintln!("decline: {r}");
                3
            }
        },
        Some("office-batch") if a.len() == 2 => {
            let list = std::fs::read_to_string(&a[1]).unwrap_or_default();
            let mut o = std::io::stdout().lock();
            for p in list.lines().filter(|l| !l.is_empty()) {
                match check_file(std::path::Path::new(p)) {
                    Outcome::Verdict { why, info } => { let _ = writeln!(o, "{p}\tV\t{why}\t{info}"); }
                    Outcome::Decline(r) => { let _ = writeln!(o, "{p}\tD\t{r}"); }
                }
            }
            0
        }
        _ => {
            eprintln!("usage: xy-core version | office <file> | office-batch <listfile>");
            2
        }
    };
    std::process::exit(code);
}
