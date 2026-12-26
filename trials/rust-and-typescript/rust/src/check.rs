//! Runs the slice for 60 seconds of game time and compares every person's place at each second with Godot's.
use walk::Slice;

fn main() {
    let data = std::env::args().nth(1).expect("the folder of slice.bin");
    let bytes = std::fs::read(format!("{data}/slice.bin")).unwrap();
    let mut bad = 0;
    for count in [200usize, 400, 800] {
        let file = std::fs::read(format!("{data}/truth-{count}.bin")).unwrap();
        let truth: Vec<f32> = file.chunks_exact(4).map(|b| f32::from_le_bytes(b.try_into().unwrap())).collect();
        let mut slice = Slice::new(&bytes, count, true);
        let (mut most, mut off) = (0f32, 0);
        let from = std::time::Instant::now();
        for second in 0..60 {
            for _ in 0..30 {
                slice.step();
            }
            for (i, w) in slice.walkers.iter().enumerate() {
                let t = &truth[(second * count + i) * 2..];
                let d = (w.at.0 - t[0]).abs().max((w.at.1 - t[1]).abs());
                most = most.max(d);
                if d != 0.0 {
                    off += 1;
                    if off == 1 {
                        println!("second {}, person {i}: {:?} against {}, {}", second + 1, w.at, t[0], t[1]);
                    }
                }
            }
        }
        println!("Rust {count} people: farthest off {most} px, {off} of {} places differ ({:.4} ms a step)", count * 60, from.elapsed().as_secs_f64() * 1000.0 / 1800.0);
        bad += off;
    }
    std::process::exit((bad > 0) as i32);
}
