//! What the cordon draws: the tape on its closed stretches, the poles as they fall and stand, the officers with their
//! bundle and arm, the tape while it is loose, and those who walk out. A grown-up who walks out is one of the crowd's
//! figures and a child one of the park's, so both looks are handed in.
//!
//! Replaces the drawing of `src/resistance/cordon_officer.gd`, `carried_poles.gd`, `cordon_pole.gd`,
//! `cordon_ribbon.gd`, `cordon_tape.gd`, `park_leaver.gd` and `hand_places.gd`.

use crate::strung::HOLDING;
use base::{DrawnStep, Json, Rect, Vec2, angles, floats};
use paint::{DrawList, Drawn, Layer, Look, PictureId, Pictures, Shadow, Shape};
use ports::{
    CordonFall, CordonHandSeen, CordonLeaverSeen, CordonOfficerSeen, CordonPoleSeen,
    CordonRibbonEnd, CordonRibbonSeen, CordonSeen, CrowdId, CrowdSeen, FigurePose, HandPlaces,
    ModelledFigure, ParkPersonSeen, WalkerId,
};
use std::collections::BTreeMap;
use std::f64::consts::PI;

const WAYS: [&str; 8] = [
    "east",
    "south-east",
    "south",
    "south-west",
    "west",
    "north-west",
    "north",
    "north-east",
];
const SIDES: [&str; 2] = ["left", "right"];
/// The arm's pictures, from empty at his side to the next pole there.
const STATES: [&str; 7] = [
    "empty000", "empty033", "empty067", "empty100", "held067", "held033", "held000",
];
/// From which state on there is a pole in the hand, and how far out to his side the hand is in each.
const FIRST_WITH_A_POLE: u8 = 4;
const HOW_FAR_OUT: [f64; 7] = [1.0, 0.67, 0.33, 0.0, 0.33, 0.67, 1.0];
/// The pictures of a walk, and the number of the one he stands in.
const STANDING: u32 = 32;
/// The way of eight that is up the screen, where an arm that is between its ends is hidden behind him.
const UP: u8 = 6;

const POLE: &str = "closures/cordon_post";
const TAPE_ACROSS: &str = "closures/cordon_tape_across";
const TAPE_ALONG: &str = "closures/cordon_tape_along";

/// The pole's housing above its foot, where the tape is fastened, and where on the pole the hand grips it.
const HOUSING: f64 = 15.3;
const GRIP: f64 = 9.4;
/// How high a falling pole is lifted over its fall, how high it bounces where it lands, and for how long.
const LIFTED: f64 = 7.0;
const BOUNCE: f64 = 0.8;
const BOUNCES_FOR: f64 = 0.1;

/// How high the tape stands above the edge it runs along, for one that goes up the screen.
const TAPE_LIFT: f64 = 13.6;
/// How deep the loose tape sags, the length of a piece of it, the length after which its picture's bands repeat, and how
/// steeply an end of it comes down to the ground.
const SAG: f64 = 1.5;
const PIECE: f64 = 4.0;
const REPEATS: f64 = 32.0;
const STEEP: f64 = 2.2;
/// Where on its picture the tape lies: the top of the band of a picture, its height, and the middle of the band.
const ACROSS_IS: (f64, f64) = (0.0, 9.0);
const ACROSS_MIDDLE: f64 = 6.7;
const ALONG_IS: (f64, f64) = (0.0, 6.0);
const ALONG_MIDDLE: f64 = 3.0;
const A_HAIR: f64 = 0.05;
/// How far her shape reaches, which the sunk tape lies under.
const UNDER_THE_WHEELS: f64 = crate::plan::HER_REACH;

/// Where the officers' hands are, as the table made with the sheets says it.
#[derive(Clone, Debug, Default)]
pub struct CordonHands {
    arms: BTreeMap<String, (Vec2, Vec<Vec2>)>,
}

impl CordonHands {
    /// Read from the table's text, `None` where it is none.
    pub fn read(json: &Json) -> Option<Self> {
        let point = |value: &Json| {
            let pair = value.as_list()?;
            Some(Vec2::new(pair.first()?.as_f64()?, pair.get(1)?.as_f64()?))
        };
        let mut arms = BTreeMap::new();
        for (arm, entry) in json.get("arms")?.as_record()?.iter() {
            let at = point(entry.get("at")?)?;
            let hands = entry.get("hands")?.as_list()?;
            let hands = hands.iter().map(point).collect::<Option<Vec<_>>>()?;
            arms.insert(arm.clone(), (at, hands));
        }
        Some(Self { arms })
    }
}

impl HandPlaces for CordonHands {
    fn corner(&self, arm: &str) -> Vec2 {
        self.arms.get(arm).map_or(Vec2::ZERO, |entry| entry.0)
    }

    fn hand(&self, arm: &str, frame: u32) -> Vec2 {
        let entry = self.arms.get(arm);
        entry
            .and_then(|entry| entry.1.get(frame as usize))
            .copied()
            .unwrap_or(Vec2::ZERO)
    }
}

/// The look of the cordon. The tape's, the poles' and the pictures of an officer with the poles are found once. An
/// officer's shadow and one with free hands are looked up by name in each picture, a handful of them at the most.
pub struct CordonLook {
    hands: Box<dyn HandPlaces>,
    grown_ups: Box<dyn Look<CrowdSeen>>,
    children: Box<dyn Look<ParkPersonSeen>>,
    post: Option<PictureId>,
    tape_across: Option<PictureId>,
    tape_along: Option<PictureId>,
    /// An officer under the poles by his side, way and frame.
    him: Vec<Option<PictureId>>,
    /// His arm by its side, way, state and frame.
    arm: Vec<Option<PictureId>>,
    /// The names of the arm's pictures by side, way and state, which the hands are asked by.
    arm_names: Vec<String>,
    missing: Vec<String>,
}

/// The place of a side and way in a list.
fn side_and_way(is_right: bool, way: u8) -> usize {
    usize::from(is_right) * WAYS.len() + usize::from(way)
}

fn arm_at(carries: ports::CordonCarries, way: u8) -> usize {
    side_and_way(carries.is_right, way) * STATES.len() + usize::from(carries.arm)
}

fn frame_name(frame: u32) -> String {
    if frame == STANDING {
        "stand".to_string()
    } else {
        frame.to_string()
    }
}

/// An officer between the last two steps.
#[derive(Clone, Copy)]
struct Drawing {
    at: Vec2,
    way: u8,
    pose: FigurePose,
    shown: f64,
}

impl Drawing {
    fn of(officer: &CordonOfficerSeen, between: f64) -> Self {
        let walks = officer.stands.is_none();
        Self {
            at: officer.place_before.lerp(officer.place, between),
            way: officer.way,
            pose: if walks {
                FigurePose::Walking
            } else {
                FigurePose::Standing
            },
            shown: if walks {
                DrawnStep::between_ticks(officer.travelled, officer.covered_last_step, between)
            } else {
                officer.travelled
            },
        }
    }

    fn off(self) -> Vec2 {
        ModelledFigure::Policeman.off_his_ground(self.pose, self.way, self.shown)
    }

    /// The number of the walking picture that shows, or the standing one's.
    fn number(self) -> u32 {
        if self.pose == FigurePose::Walking {
            ModelledFigure::Policeman.frame(FigurePose::Walking, self.shown)
        } else {
            STANDING
        }
    }
}

impl CordonLook {
    pub fn new(
        hands: Box<dyn HandPlaces>,
        grown_ups: Box<dyn Look<CrowdSeen>>,
        children: Box<dyn Look<ParkPersonSeen>>,
        pictures: &dyn Pictures,
    ) -> Self {
        let mut missing = Vec::new();
        let mut find = |name: &str| {
            let found = pictures.find(name);
            if found.is_none() {
                missing.push(name.to_string());
            }
            found
        };
        let (mut him, mut arm, mut arm_names) = (Vec::new(), Vec::new(), Vec::new());
        for side in SIDES {
            for (number, way) in WAYS.into_iter().enumerate() {
                // **One with the poles turns by quarters** and is drawn in no slanting way, so none has a picture of one.
                let is_drawn = number % 2 == 0;
                let mut find = |name: &str| is_drawn.then(|| find(name)).flatten();
                for frame in 0..=STANDING {
                    let name = format!(
                        "illustrated/policeman-carrying/{side}_{way}_{}",
                        frame_name(frame)
                    );
                    him.push(find(&name));
                }
                for state in STATES {
                    let key = format!("{side}_{way}_{state}");
                    for frame in 0..=STANDING {
                        let name =
                            format!("illustrated/policeman-carrying/{key}_{}", frame_name(frame));
                        arm.push(find(&name));
                    }
                    arm_names.push(key);
                }
            }
        }
        let post = find(POLE);
        let tape_across = find(TAPE_ACROSS);
        let tape_along = find(TAPE_ALONG);
        Self {
            hands,
            grown_ups,
            children,
            post,
            tape_across,
            tape_along,
            him,
            arm,
            arm_names,
            missing,
        }
    }

    /// The names the table of pictures had none for: nothing is drawn where one of them would be.
    pub fn missing(&self) -> &[String] {
        &self.missing
    }

    /// Where the hand of one who carries is: the old order of the sum, each in 32 bits.
    fn held_at(&self, carries: ports::CordonCarries, drawing: Drawing) -> Vec2 {
        let name = &self.arm_names[arm_at(carries, drawing.way)];
        drawing.at + drawing.off() + self.hands.hand(name, drawing.number())
    }

    /// Where the hand of an officer was as he let a pole go.
    fn let_go_from(&self, from: CordonHandSeen) -> Vec2 {
        let drawing = Drawing {
            at: from.place,
            way: from.way,
            pose: match from.walked {
                Some(_) => FigurePose::Walking,
                None => FigurePose::Standing,
            },
            shown: from.walked.unwrap_or(0.0),
        };
        self.held_at(from.carries, drawing)
    }

    /// How far off its place a pole is drawn.
    fn pole_foot(&self, place: Vec2, falls: Option<CordonFall>) -> Vec2 {
        let Some(fall) = falls else {
            return Vec2::ZERO;
        };
        if fall.since >= fall.lasts {
            let bounce = angles::sin(PI * (fall.since - fall.lasts) / BOUNCES_FOR);
            return Vec2::new(0.0, -BOUNCE * bounce);
        }
        let share = fall.since / fall.lasts;
        let from = self.let_go_from(fall.from) + Vec2::new(0.0, GRIP + LIFTED) - place;
        from * (1.0 - share) - Vec2::new(0.0, LIFTED * (1.0 - share * share))
    }

    /// Where the tape is fastened on a pole.
    fn fastening(&self, pole: CordonPoleSeen) -> Vec2 {
        pole.place + self.pole_foot(pole.place, pole.falls) - Vec2::new(0.0, HOUSING)
    }

    fn draw_tapes(&self, seen: &CordonSeen, pictures: &dyn Pictures, list: &mut DrawList) {
        for &(a, b) in &seen.tapes {
            let across = a.y() == b.y();
            let length = a.distance_to(b);
            let feet = crate::line::feet_of(a, b);
            let picture = if across {
                self.tape_across
            } else {
                self.tape_along
            };
            let Some(picture) = picture else {
                continue;
            };
            let native = pictures.region(picture).size;
            let on = if across {
                Rect::new(
                    feet.x() - length * 0.5,
                    feet.y() - native.y(),
                    length,
                    native.y(),
                )
            } else {
                Rect::new(
                    feet.x() - native.x() * 0.5,
                    feet.y() - length - TAPE_LIFT,
                    native.x(),
                    length,
                )
            };
            if list.shows(on) {
                let what = Shape::picture(picture, on);
                list.add(Drawn::new(Layer::Entities, feet.y(), what));
            }
        }
    }

    fn draw_poles(&self, seen: &CordonSeen, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(post) = self.post else {
            return;
        };
        for pole in &seen.poles {
            let at = pole.place + self.pole_foot(pole.place, pole.falls);
            let mut drawn = Drawn::standing(post, at, None, false, pictures);
            drawn.feet = pole.place.y();
            if let Shape::Picture { on, .. } = &drawn.what
                && list.shows(*on)
            {
                list.add(drawn);
            }
        }
    }

    fn draw_officer(
        &self,
        officer: &CordonOfficerSeen,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let drawing = Drawing::of(officer, between);
        let reach = Rect::new(drawing.at.x() - 64.0, drawing.at.y() - 80.0, 128.0, 112.0);
        if !list.shows(reach) {
            return;
        }
        let figure = ModelledFigure::Policeman;
        let (shadow, off_place) = figure.shadow(drawing.pose, drawing.way, drawing.shown);
        if let Some(shadow) = pictures.find(&shadow) {
            let corner = drawing.at + off_place;
            paint::cast(
                &[Shadow::Rendered(shadow, corner)],
                drawing.at,
                pictures,
                list,
            );
        }
        let Some(carries) = officer.carries else {
            let name = figure.picture(drawing.pose, drawing.way, drawing.shown, officer.stands);
            if let Some(picture) = pictures.find(&name) {
                let foot = drawing.at + drawing.off() + figure.foot();
                let mirrored = figure.is_mirrored(drawing.pose, drawing.way);
                let mut drawn = Drawn::standing(picture, foot, None, mirrored, pictures);
                drawn.feet = drawing.at.y();
                list.add(drawn);
            }
            return;
        };
        let number = drawing.number();
        let side = side_and_way(carries.is_right, drawing.way);
        let body = self.him[side * (STANDING as usize + 1) + number as usize];
        if let Some(body) = body {
            let foot = drawing.at + drawing.off() + figure.foot();
            let mut drawn = Drawn::standing(body, foot, None, false, pictures);
            drawn.feet = drawing.at.y();
            list.add(drawn);
        }
        let at = arm_at(carries, drawing.way);
        if let Some(arm) = self.arm[at * (STANDING as usize + 1) + number as usize] {
            let corner = drawing.at + drawing.off() + self.hands.corner(&self.arm_names[at]);
            let what = Shape::picture(arm, Rect::at(corner, pictures.region(arm).size));
            list.add(Drawn::new(Layer::Entities, drawing.at.y(), what));
        }
    }

    fn draw_ribbon(
        &self,
        seen: &CordonSeen,
        ribbon: CordonRibbonSeen,
        between: f64,
        list: &mut DrawList,
    ) {
        let start = seen.poles[ribbon.from];
        let fastened = self.fastening(start);
        let ground = start.place.y();
        let mut ends_on = ground;
        let target = match ribbon.to {
            CordonRibbonEnd::Pole(number) => {
                let other = seen.poles[number];
                ends_on = floats::maxf(ground, other.place.y());
                self.fastening(other)
            }
            CordonRibbonEnd::Hand(number) => {
                let officer = seen.officers[number];
                let drawing = Drawing::of(&officer, between);
                let Some(carries) = officer.carries else {
                    return;
                };
                if !ribbon.is_across {
                    ends_on = floats::maxf(ground, drawing.at.y());
                }
                if drawing.way == UP && carries.arm != 0 && carries.arm != HOLDING as u8 {
                    ends_on = drawing.at.y() - 2.0 * A_HAIR;
                }
                let hand = self.held_at(carries, drawing);
                let up = if carries.arm >= FIRST_WITH_A_POLE {
                    (HOUSING - GRIP) * HOW_FAR_OUT[usize::from(carries.arm)]
                } else {
                    0.0
                };
                hand - Vec2::new(0.0, up)
            }
        };
        let end = fastened.lerp(target, ribbon.out);
        if ribbon.sunk >= 0.5 {
            ends_on = floats::minf(ground, end.y() + HOUSING) - UNDER_THE_WHEELS;
        }
        let position = Vec2::new(fastened.x(), ends_on - A_HAIR);
        self.lay_pieces(ribbon, fastened - position, end - position, position, list);
    }

    /// The loose tape from `from` to `end`, both from `position`, in pieces that hang and sink.
    fn lay_pieces(
        &self,
        ribbon: CordonRibbonSeen,
        from: Vec2,
        end: Vec2,
        position: Vec2,
        list: &mut DrawList,
    ) {
        let way = end - from;
        let across = way.x().abs() >= way.y().abs();
        let along = if across { way.x() } else { way.y() };
        let length = along.abs();
        if length < 0.5 {
            return;
        }
        let forward = floats::signf(along);
        let picture = if across {
            self.tape_across
        } else {
            self.tape_along
        };
        let Some(picture) = picture else {
            return;
        };
        let (band, height) = if across { ACROSS_IS } else { ALONG_IS };
        let middle = if across { ACROSS_MIDDLE } else { ALONG_MIDDLE };
        let mut walked = 0.0;
        while walked < length {
            let next = floats::minf(walked + PIECE, length);
            let a = from + way * (walked / length) + Vec2::new(0.0, hangs(ribbon, walked, length));
            let b = from + way * (next / length) + Vec2::new(0.0, hangs(ribbon, next, length));
            let starts = floats::fposmod(if forward > 0.0 { walked } else { -next }, REPEATS);
            let is_turned = if across { forward < 0.0 } else { a.y() > b.y() };
            let (low, high) = if is_turned { (b, a) } else { (a, b) };
            let step = high - low;
            walked = next;
            let what = if across {
                Shape::Slanted {
                    picture,
                    part: Rect::new(starts, band, step.x(), height),
                    at: position + low - Vec2::new(0.0, middle),
                    right: step,
                    down: Vec2::new(0.0, height),
                }
            } else if step.y() > 0.01 {
                Shape::Slanted {
                    picture,
                    part: Rect::new(band, starts, height, step.y()),
                    at: position + low - Vec2::new(middle, 0.0),
                    right: Vec2::new(height, 0.0),
                    down: step,
                }
            } else {
                continue;
            };
            list.add(Drawn::new(Layer::Entities, position.y(), what));
        }
    }

    fn draw_leaver(
        &self,
        number: u32,
        leaver: &CordonLeaverSeen,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let who = &leaver.who;
        if who.is_a_child {
            self.children.draw(who, between, pictures, list);
            return;
        }
        let way = base::eight_direction::nearest(who.facing);
        let seen = CrowdSeen {
            id: CrowdId::Walker(WalkerId(number)),
            place: who.place,
            place_before: who.place_before,
            heading: who.facing,
            velocity: Vec2::ZERO,
            way: u8::try_from(way).expect("one of eight"),
            is_shown: true,
            dress: leaver.dress,
            coat: who.coat,
            travelled: who.clock,
            covered_last_step: who.place_before.distance_to(who.place),
            is_standing: who.doing != "walks",
            stands: ports::StandsNow::default(),
            burst: ports::BurstLeft::default(),
            caret: None,
        };
        self.grown_ups.draw(&seen, between, pictures, list);
    }
}

/// How far a piece of the loose tape hangs below the straight line, `along` px of its `length` from its pole.
fn hangs(ribbon: CordonRibbonSeen, along: f64, length: f64) -> f64 {
    let share = along / length;
    let pulled = 4.0 * share * (1.0 - share) * SAG * (1.0 - ribbon.sunk);
    // An end still on its way across lies on the ground.
    let from_an_end = if ribbon.lies && ribbon.out < 1.0 {
        along
    } else {
        floats::minf(along, length - along)
    };
    let down = floats::minf(HOUSING, STEEP * from_an_end);
    pulled + down * ribbon.sunk
}

impl Look<CordonSeen> for CordonLook {
    fn draw(&self, seen: &CordonSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        // What stands level lies in the order of these lines, and nearly all of a barrier stands level: the officers came
        // first and brought their loose tape, then each pole was dropped, and the taut tape is strung over both its poles.
        for officer in &seen.officers {
            self.draw_officer(officer, between, pictures, list);
        }
        for &ribbon in &seen.ribbons {
            self.draw_ribbon(seen, ribbon, between, list);
        }
        self.draw_poles(seen, pictures, list);
        self.draw_tapes(seen, pictures, list);
        for (number, leaver) in (0..).zip(&seen.leavers) {
            self.draw_leaver(number, leaver, between, pictures, list);
        }
    }
}

#[cfg(test)]
mod tests;
