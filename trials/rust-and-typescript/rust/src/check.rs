//! Runs the slice for 60 seconds of game time and compares every person's place and plan at each second with Godot's.
use walk::Slice;

fn main() {
    let data = std::env::args().nth(1).expect("the folder of slice.bin");
    let read = |name: &str| std::fs::read(format!("{data}/{name}")).unwrap();
    let mut bad = 0;
    for (start, proof, count) in [("slice.bin", "truth-200.bin", 200), ("slice.bin", "truth-400.bin", 400), ("slice.bin", "truth-800.bin", 800), ("busy.bin", "truth-busy.bin", 800usize)] {
        let truth: Vec<f32> = read(proof).chunks_exact(4).map(|b| f32::from_le_bytes(b.try_into().unwrap())).collect();
        let mut slice = Slice::new(&read(start), count, true);
        let (mut most, mut off, mut plans) = (0f32, 0, 0);
        for second in 0..60 {
            for _ in 0..30 {
                slice.step();
            }
            for (i, w) in slice.walkers.iter().enumerate() {
                let t = &truth[(second * count + i) * 3..];
                let d = (w.at.0 - t[0]).abs().max((w.at.1 - t[1]).abs());
                most = most.max(d);
                plans += (w.how_his_plan_stands() != t[2]) as i32;
                off += (d != 0.0) as i32;
                if d != 0.0 && off == 1 {
                    println!("second {}, person {i}: {:?} against {}, {}", second + 1, w.at, t[0], t[1]);
                }
            }
        }
        println!("Rust {proof}: farthest off {most} px, {off} of {} places and {plans} plans differ", count * 60);
        bad += off + plans;
    }
    std::process::exit((bad > 0) as i32);
}
