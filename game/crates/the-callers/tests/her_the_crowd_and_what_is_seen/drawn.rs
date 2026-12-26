//! A crowded street as a list: `walker_look.gd`, `car_look.gd`, the mark, the halo, and her.
use base::{Color, Rect, Stride, Vec2, rolling_wheels};
use paint::*;
use ports::*;

struct WalkerLook {
    stride: Stride,
}
impl Look<CrowdSeen> for WalkerLook {
    fn draw(&self, seen: &CrowdSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let at = seen.place_before + (seen.place - seen.place_before) * between;
        // He is not drawn inside a hut; the way of eight is kept until he turned well past it; how he stands
        // goes by a clock and since when; his step between two steps goes by what the last one covered.
        {
            if !seen.is_shown {
                return;
            }
            let way = seen.way;
            let StandsNow {
                breathes_out,
                weight,
                looks,
                has_its_eyes_shut,
            } = seen.stands;
            let share =
                base::DrawnStep::between_ticks(seen.travelled, seen.covered_last_step, between);
        }
        let frame = self.stride.picture_after(seen.travelled);
        if let Some(picture) = pictures.find(&format!(
            "illustrated/crowd-walkers/walker_front_body_{frame}"
        )) {
            list.stand(picture, at, pictures);
        }
    }
}
struct CarLook;
impl Look<CrowdSeen> for CarLook {
    fn draw(&self, seen: &CrowdSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        // The bob, the wheels' picture and the way of eight go by its velocity.
        let bob = rolling_wheels::lift(seen.travelled, seen.velocity.length() / 60.0);
        // A taxi is `posmod(hash(roll >> 16), 10) == 0` of a roll of 64 bits.
        let roll: i64 = seen.dress;
        if let Some(mark) = seen.caret
            && !list.overhangs().hides(seen.place)
        {
            caret(
                seen.place,
                15.0,
                Color::WHITE,
                mark.is_hollow,
                seen.place.y(),
                list,
            );
        }
    }
}
/// The root's drawing of the crowd.
fn street(
    crowd: &dyn Crowd,
    walkers: &dyn Look<CrowdSeen>,
    cars: &dyn Look<CrowdSeen>,
    glows: &[(SourceId, HaloNow)],
    between: f64,
    pictures: &dyn Pictures,
    list: &mut DrawList,
) {
    for seen in crowd.seen() {
        let from = list.drawn().len();
        match seen.id {
            CrowdId::Walker(_) => walkers.draw(seen, between, pictures, list),
            CrowdId::Car(_) => cars.draw(seen, between, pictures, list),
        }
        if let Some(line) = glows
            .iter()
            .position(|(of, _)| *of == SourceId::Crowd(seen.id))
        {
            trace_halo(glows[line].1, line as u32, from, list);
        }
    }
    list.sort();
}
/// `excitement_halo.gd`: which sources glow, and how strongly.
fn glows(
    owners: &[&dyn ExcitementSources],
    world: &dyn facts::WorldMap,
    her: &HerNow,
    baby: &BabyNow,
) -> (Vec<(SourceId, f64)>, AllThatLands) {
    let mut picked: Vec<(SourceId, f64)> = owners
        .iter()
        .flat_map(|o| o.sources_at(world, her.place))
        .filter(|p| p.1 > 1.0)
        .collect();
    picked.truncate(8);
    let total: f64 = owners
        .iter()
        .flat_map(|o| o.sources().into_iter().map(|s| o.landed(s).lately))
        .sum();
    let owner = |s: SourceId| {
        owners
            .iter()
            .find(|o| o.sources().contains(&s) && !o.is_outranked(s))
    };
    let nets = picked
        .iter()
        .filter_map(|(s, _)| {
            Some((
                *s,
                net_landed(owner(*s)?.landed(*s).lately, total, baby.decay_lately),
            ))
        })
        .collect();
    (nets, all_that_lands(owners, world, her, baby))
}
/// `Stroller.baby_cue_aside()`.
fn cue_aside(her: &HerSeen) -> f64 {
    if her.facing.x() >= 0.0 { 34.0 } else { -34.0 }
}
const _: Option<Rect> = None;
fn _uses() {
    let _ = Vec2::default();
}
