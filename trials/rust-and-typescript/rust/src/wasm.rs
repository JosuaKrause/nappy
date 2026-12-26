//! What the page calls: the file goes in, steps are made, and the numbers of every drawn person come out, in the
//! order of their feet. The page's script lays them before WebGL and does nothing else.
use crate::keepers::V;
use crate::Slice;
use std::cell::RefCell;

const COATS: [u32; 8] = [0x6b7a8c, 0x7d6a5b, 0x59636e, 0x8a7d6b, 0x6e5f6b, 0x4f5b52, 0x94806a, 0x5c6a76];
/// The five drawn views by sector: side, front diagonal, front, back diagonal, back.
const VIEW: [u32; 8] = [0, 1, 2, 1, 0, 3, 4, 3];
const CYCLE: f64 = 34.907;

struct Shown {
    at: V,
    facing: usize,
    walk: u32,
    coat: usize,
    gone: f64,
}

#[derive(Default)]
struct Page {
    file: Vec<u8>,
    slice: Option<Slice>,
    shown: Vec<Shown>,
    numbers: Vec<f32>,
    /// How many are drawn, the sheets they want, and the camera's place.
    says: [f32; 4],
}

thread_local!(static PAGE: RefCell<Page> = RefCell::new(Page::default()));
fn page<T>(with: impl FnOnce(&mut Page) -> T) -> T { PAGE.with(|p| with(&mut p.borrow_mut())) }

/// Room for the data file, to be written by the page.
#[no_mangle]
pub extern "C" fn room(size: usize) -> *mut u8 {
    page(|p| {
        p.file = vec![0; size];
        p.file.as_mut_ptr()
    })
}
#[no_mangle]
pub extern "C" fn people(count: usize, upright: bool) {
    page(|p| {
        let mut slice = Slice::new(&p.file, count, true);
        slice.turn_the_view(upright);
        p.slice = Some(slice);
    })
}
#[no_mangle]
pub extern "C" fn step(times: u32) {
    page(|p| {
        let slice = p.slice.as_mut().unwrap();
        for _ in 0..times {
            slice.step();
        }
    })
}
#[no_mangle]
pub extern "C" fn numbers() -> *const f32 { page(|p| p.numbers.as_ptr()) }
#[no_mangle]
pub extern "C" fn fill(into: f64, sheets: u32) -> *const f32 {
    page(|p| {
        let slice = p.slice.as_ref().unwrap();
        let between = |a: V, b: V| {
            let part = |a: f32, b: f32| (a as f64 + (b as f64 - a as f64) * into) as f32;
            V(part(a.0, b.0), part(a.1, b.1))
        };
        p.shown.clear();
        p.shown.extend(slice.walkers.iter().filter(|w| !w.unseen).map(|w| Shown {
            at: between(w.old, w.at), facing: w.facing as usize, walk: w.walk as u32, coat: w.coat as usize, gone: w.ground_gone(into),
        }));
        let tick = slice.ticks as f64 - 1.0 + into;
        p.shown.extend(slice.figures.iter().map(|g| Shown {
            at: g.at,
            facing: (if g.vertical { 2 } else { 0 }) + if g.direction(tick) > 0.0 { 0 } else { 4 },
            walk: 0, coat: 6, gone: g.covered(tick),
        }));
        p.shown.sort_by(|a, b| a.at.1.total_cmp(&b.at.1));
        p.numbers.clear();
        let mut wanted = 0u32;
        for s in &p.shown {
            let sheet = VIEW[s.facing] * 2 + s.walk;
            wanted |= 1 << sheet;
            if sheets & (1 << sheet) == 0 {
                continue;
            }
            let share = s.gone / CYCLE;
            let picture = ((share - share.floor()) * 32.0 + 0.5).floor() as u32 % 32;
            let off = ((share * 32.0 + 0.5).floor() / 32.0 - share) * CYCLE;
            let flip = (3..=5).contains(&s.facing);
            let way = crate::walker::WAYS[s.facing];
            let coat = COATS[s.coat];
            let tint = |shift: u32| ((coat >> shift) & 255) as f32 / 255.0;
            p.numbers.extend_from_slice(&[
                (s.at.0 as f64 + way.0 as f64 * off) as f32, (s.at.1 as f64 + way.1 as f64 * off + 7.0) as f32,
                (if flip { (picture + 16) % 32 } else { picture }) as f32, sheet as f32, flip as u32 as f32,
                tint(16), tint(8), tint(0),
            ]);
        }
        let her = between(slice.old_her, slice.her);
        p.says = [(p.numbers.len() / 8) as f32, wanted as f32, her.0, her.1];
        p.says.as_ptr()
    })
}
