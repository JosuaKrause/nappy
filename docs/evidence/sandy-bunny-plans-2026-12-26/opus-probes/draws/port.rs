// The same draws in plain Rust, no crate. Prints the same lines as godot_says.gd.
struct Rng { state: u64, inc: u64 }
impl Rng {
    fn new(seed: i64) -> Self { let mut r = Rng { state: 0, inc: (1442695040888963407u64 << 1) | 1 }; r.next(); r.state = r.state.wrapping_add(seed as u64); r.next(); r }
    fn next(&mut self) -> u32 {
        let old = self.state; self.state = old.wrapping_mul(6364136223846793005).wrapping_add(self.inc | 1);
        ((((old >> 18) ^ old) >> 27) as u32).rotate_right((old >> 59) as u32)
    }
    fn below(&mut self, bound: u32) -> u32 { let t = bound.wrapping_neg() % bound; loop { let r = self.next(); if r >= t { return r % bound; } } }
    fn range(&mut self, a: i32, b: i32) -> i32 { if a == b { return a; } let (lo, hi) = (a.min(b), a.max(b)); let d = hi.wrapping_sub(lo) as u32; if d == u32::MAX { return self.next() as i32; } (self.below(d + 1) as i32).wrapping_add(lo) }
    fn f(&mut self) -> f32 { let e = self.next(); if e == 0 { return 0.0; } let m = (self.next() | 0x8000_0001) as f32; m * 2f32.powi(-32 - e.leading_zeros() as i32) }
    fn f_range(&mut self, a: f32, b: f32) -> f32 { self.f() * (b - a) + a }
}
fn fmix(mut h: u32) -> u32 { h ^= h >> 16; h = h.wrapping_mul(0x85ebca6b); h ^= h >> 13; h = h.wrapping_mul(0xc2b2ae35); h ^ (h >> 16) }
fn m1(i: u32, seed: u32) -> u32 { let i = i.wrapping_mul(0xcc9e2d51).rotate_left(15).wrapping_mul(0x1b873593); (seed ^ i).rotate_left(13).wrapping_mul(5).wrapping_add(0xe6546b64) }
fn text(s: &str) -> u32 { let mut h = 5381u32; for c in s.chars() { h = h.wrapping_mul(33).wrapping_add(c as u32); } h }
fn int(v: i64) -> u32 { let mut v = v as u64; v = (!v).wrapping_add(v << 18); v ^= v >> 31; v = v.wrapping_mul(21); v ^= v >> 11; v = v.wrapping_add(v << 6); v ^= v >> 22; v as u32 }
fn m64(v: u64, seed: u32) -> u32 { let h = m1(v as u32, seed); m1((v >> 32) as u32, h) }
fn dbl(d: f64) -> u32 { m64((if d == 0.0 { 0.0 } else { d }).to_bits(), 0x7F07C65) }
fn fl(f: f32, seed: u32) -> u32 { m1((if f == 0.0 { 0.0 } else { f }).to_bits(), seed) }
fn vec2i(x: i32, y: i32) -> u32 { fmix(m1(y as u32, m1(x as u32, 0x7F07C65))) }
fn vec2(x: f32, y: f32) -> u32 { fmix(fl(y, fl(x, 0x7F07C65))) }
fn arr(of: &[u32]) -> u32 { let mut h = m1(28, 0x7F07C65); for e in of { h = m1(*e, h); } fmix(h) }
fn main() {
    for s in ["", "routes:4243:7", "street_tree_runs:1", "naïve ☂"] { println!("s {}", text(s)); }
    for i in [0i64, 1, -5, 4243, 1 << 40] { println!("i {}", int(i)); }
    println!("a {}", arr(&[int(7), text("stone")])); println!("v {}", vec2i(3, -9)); println!("p {}", vec2(1.5, -2.25)); println!("f {}", dbl(0.1));
    println!("av {}", arr(&[int(7), vec2(64.0, 128.0)]));
    for s in [0i64, 1, 4243, text("routes:4243:7") as i64, -77] { let mut r = Rng::new(s);
        for i in 0..1000 { let x = r.next(); let a = r.range(3, 17); let b = r.f() as f64; let c = r.f_range(-2.0, 9.5) as f64;
            if i % 333 == 0 { println!("r {} {} {:016x} {:016x}", x, a, b.to_bits(), c.to_bits()); } } }
}
