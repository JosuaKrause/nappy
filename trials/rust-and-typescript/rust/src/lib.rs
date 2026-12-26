//! The slice of the crowd's step in Rust, with no crate but the language's own library.
pub mod ground;
pub mod keepers;
pub mod walker;
pub mod wasm;

use ground::World;
use keepers::{Figure, V};
use walker::Walker;

pub struct Slice {
    pub world: World,
    pub walkers: Vec<Walker>,
    pub figures: Vec<Figure>,
    pub her: V,
    pub old_her: V,
    pub ticks: u32,
    way: Vec<V>,
    pace: f64,
    round: f64,
    shown: (f32, f32),
}

impl Slice {
    /// The file `data/slice.bin` as it is, with the first `count` people of it.
    pub fn new(bytes: &[u8], count: usize, uses_plans: bool) -> Slice {
        let n = u32::from_le_bytes(bytes[4..8].try_into().unwrap()) as usize;
        let d: Vec<f64> = bytes[8..8 + n * 8].chunks_exact(8).map(|b| f64::from_le_bytes(b.try_into().unwrap())).collect();
        let (way_at, figures_at, people_at) = (d[5] as usize, d[6] as usize, d[7] as usize);
        let way: Vec<V> = (0..d[way_at] as usize).map(|i| V(d[way_at + 2 + i * 2] as f32, d[way_at + 3 + i * 2] as f32)).collect();
        let mut slice = Slice {
            world: World::new(&d, &bytes[8 + n * 8..], uses_plans),
            walkers: vec![],
            figures: (0..d[figures_at] as usize).map(|i| Figure::new(&d[figures_at + 1 + i * 7..])).collect(),
            her: V(0.0, 0.0),
            old_her: V(0.0, 0.0),
            ticks: 0,
            pace: d[way_at + 1],
            round: 0.0,
            way,
            shown: (640.0, 360.0),
        };
        slice.round = (0..slice.way.len()).map(|i| slice.leg(i)).sum();
        slice.move_the_others();
        slice.world.centre_on(slice.her.0, slice.her.1);
        slice.old_her = slice.her;
        slice.walkers = (0..count).map(|i| Walker::new(&d[people_at + i * 18..], i as u32 + 1)).collect();
        slice
    }
    fn leg(&self, i: usize) -> f64 { self.way[i].sub(self.way[(i + 1) % self.way.len()]).length() }
    pub fn turn_the_view(&mut self, upright: bool) { self.shown = if upright { (360.0, 640.0) } else { (640.0, 360.0) }; }
    fn move_the_others(&mut self) {
        let mut gone = (self.ticks as f64 * self.pace) % self.round;
        for i in 0..self.way.len() {
            let leg = self.leg(i);
            if gone <= leg {
                let (a, b) = (self.way[i], self.way[(i + 1) % self.way.len()]);
                let part = |a: f32, b: f32| (a as f64 + (b as f64 - a as f64) * (gone / leg)) as f32;
                self.her = V(part(a.0, b.0), part(a.1, b.1));
                break;
            }
            gone -= leg;
        }
        let (w, h) = self.shown;
        self.world.drawn = [self.her.0 - w * 0.5 - 64.0, self.her.1 - h * 0.5 - 64.0, w + 128.0, h + 128.0];
        for figure in &mut self.figures {
            figure.place_at(self.ticks as f64);
        }
    }
    pub fn step(&mut self) {
        self.ticks += 1;
        self.old_her = self.her;
        self.move_the_others();
        self.world.keepers.gather(&self.figures);
        self.world.centre_on(self.her.0, self.her.1);
        for walker in &mut self.walkers {
            if !walker.goes_on_quietly(&mut self.world) {
                walker.step(&mut self.world);
            }
        }
    }
}
