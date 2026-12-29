include!("src/lib.rs");
fn main() { use std::io::Write; let mut o = std::io::stdout().lock(); for k in 0..10 { let mut v = vec![0u64; 1_000_000]; fill(k, v.as_mut_ptr(), v.len()); for x in v { o.write_all(&x.to_le_bytes()).unwrap() } } }
