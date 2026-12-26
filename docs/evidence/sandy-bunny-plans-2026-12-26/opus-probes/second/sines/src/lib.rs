fn next(s: &mut u64) -> f64 { *s ^= *s << 13; *s ^= *s >> 7; *s ^= *s << 17; (*s >> 11) as f64 / (1u64 << 53) as f64 }
pub fn one(kind: u32, a: f64, b: f64) -> u64 { let f = |x: f32| x.to_bits() as u64; match kind {
 0 => a.sin().to_bits(), 1 => a.cos().to_bits(), 2 => a.atan2(b).to_bits(), 3 => (a / 40.0).exp().to_bits(), 4 => a.abs().powf(b / 20.0).to_bits(),
 5 => f((a as f32).sin()), 6 => f((a as f32).cos()), 7 => f((a as f32).atan2(b as f32)), 8 => f(a.sin() as f32), _ => f(a.cos() as f32) } }
#[no_mangle] pub extern "C" fn fill(kind: u32, at: *mut u64, n: usize) { let mut s = 88172645463325252u64 + kind as u64; let v = unsafe { std::slice::from_raw_parts_mut(at, n) }; for x in v { let a = next(&mut s) * 40.0 - 20.0; let b = next(&mut s) * 40.0 - 20.0; *x = one(kind, a, b) } }
#[no_mangle] pub extern "C" fn room(n: usize) -> *mut u64 { let mut v = vec![0u64; n]; let p = v.as_mut_ptr(); std::mem::forget(v); p }
