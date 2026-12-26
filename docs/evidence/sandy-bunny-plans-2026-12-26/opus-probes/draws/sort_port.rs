// Godot's SortArray (introsort, threshold 16) in Rust; prints the same lines as sort_says.gd, and how Rust's own sort differs.
type L<'a, T> = &'a dyn Fn(&T, &T) -> bool;
fn med<T: Copy>(v: &[T], a: usize, b: usize, c: usize, l: L<T>) -> usize { let (x, y, z) = (&v[a], &v[b], &v[c]); if l(x, y) { if l(y, z) { b } else if l(x, z) { c } else { a } } else if l(x, z) { a } else if l(y, z) { c } else { b } }
fn part<T: Copy>(v: &mut [T], mut f: usize, mut e: usize, p: T, l: L<T>) -> usize { loop { while l(&v[f], &p) { f += 1 } e -= 1; while l(&p, &v[e]) { e -= 1 } if f >= e { return f } v.swap(f, e); f += 1 } }
fn intro<T: Copy>(v: &mut [T], f: usize, mut e: usize, mut d: u32, l: L<T>) { while e - f > 16 { assert!(d > 0, "the heap sort of the rare deep case is not in this probe"); d -= 1; let p = v[med(v, f, f + (e - f) / 2, e - 1, l)]; let c = part(v, f, e, p, l); intro(v, c, e, d, l); e = c } }
fn unguarded<T: Copy>(v: &mut [T], mut at: usize, x: T, l: L<T>) { while l(&x, &v[at - 1]) { v[at] = v[at - 1]; at -= 1 } v[at] = x }
fn linear<T: Copy>(v: &mut [T], i: usize, l: L<T>) { let x = v[i]; if l(&x, &v[0]) { v.copy_within(0..i, 1); v[0] = x } else { unguarded(v, i, x, l) } }
fn sort<T: Copy>(v: &mut [T], l: L<T>) { let n = v.len(); if n < 2 { return } intro(v, 0, n, n.ilog2() * 2, l); for i in 1..n.min(16) { linear(v, i, l) } for i in 16..n.max(16) { let x = v[i]; unguarded(v, i, x, l) } }
fn main() {
    for n in [5usize, 16, 17, 40, 200, 1500] {
        let a: Vec<(usize, usize)> = (0..n).map(|i| ((i * 7919) % 11, i)).collect(); let mut b = a.clone(); let mut c = a;
        sort(&mut b, &|p, q| p.0 < q.0); c.sort_by_key(|p| p.0);
        println!("t {} {}", n, b.iter().map(|p| p.1.to_string()).collect::<Vec<_>>().join(","));
        eprintln!("{n}: Rust's own sort puts {} of them elsewhere", b.iter().zip(&c).filter(|(p, q)| p != q).count());
    }
    println!("d [3, 2, 9, 1]");
}
