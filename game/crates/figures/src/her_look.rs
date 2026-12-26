//! Her own figure: the parent, the stroller before them or the baby on their arm, their shadows and the two marks that
//! stand over them.
//!
//! Replaces `src/player/parent_figure.gd`, `src/player/pushing_figure.gd`, `src/player/carrying_figure.gd` and what
//! `src/player/stroller.gd` draws of them.
//!
//! **Each way she can face is a picture of its own and none is mirrored**: the mother's hair is parted on one side, the
//! father's is swept to one side, and the baby lies in the left arm. Pushing she is drawn in sixteen ways, carrying in
//! eight.
//!
//! **A picture is the ground covered, never the time**: one who is slowed steps slower, and one who is stopped stands.
//!
//! **A planted parent is drawn where the picture that shows belongs**, so that a foot going sideways stays where it was
//! put down until it lifts. Everybody is planted walking, and whoever carries the baby running too, since each cycle is
//! the ground their own legs cover in it. More than one picture goes by in a step, so for a planted gait the picture is
//! picked for the moment that is drawn.
//!
//! The stroller is one solid thing that turns with the parent, both hands where its bar is in every picture. The hands
//! and the bar meet only where the two show the same way and the stroller stands at that way's own place, so every
//! answer here is asked by the way she is drawn in and never by the angle she is turning through.

use crate::picture::{Finder, Picture};
use base::{
    Color, DrawnStep, GroundShape, Rect, Stride, Vec2, angles, floats, her_numbers, rolling_wheels,
    sixteen_direction, tuning, whole,
};
use paint::{DrawList, Drawn, Layer, Look, Pictures, SHADOW_WAYS, Shadow, Shine};
use ports::{Alert, BabyCue, HerFigure, HerPicture, HerSeen};

/// The share of her walking speed up to which a parent is drawn standing.
const STANDS_UP_TO: f64 = 0.05;
/// The pictures of the walk, evenly spaced over its two steps.
const WALK_PICTURES: i64 = 32;
/// The pictures of the run pushing, which is not planted, and carrying, which is: planted, the parent goes on by one
/// picture's ground at a time while the camera goes on evenly, so fewer would make them hop beside it.
const PUSHING_RUN_PICTURES: i64 = 8;
const CARRYING_RUN_PICTURES: i64 = 32;
/// How far below the ground point each figure's pictures end, in px. The ground is in the middle of every picture across.
const PUSHING_BELOW_THE_GROUND: f64 = 6.0;
const CARRYING_BELOW_THE_GROUND: f64 = 7.0;
const STROLLER_BELOW_THE_GROUND: f64 = 7.0;

/// Where the ground under the middle of the stroller is from the parent's, in px, for each of the sixteen ways, as
/// rendered: 27 px ahead as the camera of the pictures sees it, and 2 px up the screen, so that the near wheels and the
/// shoes end on one height from the side.
const STROLLER_PLACES: [Vec2; 16] = [
    Vec2::new(27.0, -2.0),
    Vec2::new(25.0, 3.0),
    Vec2::new(19.0, 6.0),
    Vec2::new(10.0, 9.0),
    Vec2::new(0.0, 10.0),
    Vec2::new(-10.0, 9.0),
    Vec2::new(-19.0, 6.0),
    Vec2::new(-25.0, 3.0),
    Vec2::new(-27.0, -2.0),
    Vec2::new(-25.0, -6.0),
    Vec2::new(-19.0, -10.0),
    Vec2::new(-10.0, -12.0),
    Vec2::new(0.0, -13.0),
    Vec2::new(10.0, -12.0),
    Vec2::new(19.0, -10.0),
    Vec2::new(25.0, -6.0),
];

/// The ways the stroller is seen in from the front or from behind, where nothing of a wheel's inside shows and one picture
/// is all there is.
const SEEN_FROM_AN_END: [usize; 2] = [4, 12];

/// The radii of the circles her shadow and the stroller's are cast from.
const HER_SHADOW_RADIUS: f64 = 9.0;
const STROLLER_SHADOW_RADIUS: f64 = 12.0;

/// How dark she is drawn deep inside a house she comes out of.
const INDOORS: Color = Color::new(0.3, 0.3, 0.38);

/// How far above her the warning mark floats, and how fast it flashes; the one that means now flashes faster.
const ALERT_HEIGHT: f64 = 54.0;
const ALERT_FLASHES_PER_SECOND: f64 = 4.0;
const CLOSE_FLASHES_PER_SECOND: f64 = 7.0;
/// How far above the stroller the baby's cue floats, and how far to one side of her it stands with a mark up, when the
/// stroller is on her own axis: two cues in one column would be read as one.
const BABY_CUE_LIFT: f64 = 36.0;
const BABY_CUE_ASIDE: f64 = 34.0;
/// The two urgent cues flash; the two calm ones breathe, so that a mark up for the whole walk home is still read.
const BABY_CUE_FLASHES_PER_SECOND: f64 = 2.0;
const BABY_CUE_BREATH: f64 = 2.0;
/// The top of the stroller's hood over its ground point.
const STROLLER_ART_HEIGHT: f64 = 30.0;

/// The pictures over her head. The number beside a cue of the baby is how far above the picture's lower edge its own
/// registration line sits.
const ALERT_PICTURE: &str = "props/alert";
const ALERT_CLOSE_PICTURE: &str = "props/alert_close";
const FUSS_PICTURE: &str = "props/baby_fuss";
const CRY_PICTURE: &str = "props/baby_cry";
const ZZZ_PADDING: f64 = 2.0;
const FUSS_PADDING: f64 = 3.0;
const CRY_PADDING: f64 = 7.0;

/// One way of one parent: how they stand, and the pictures of their walk and their run.
#[derive(Clone, Debug)]
struct Way {
    stand: Option<Picture>,
    walk: Vec<Option<Picture>>,
    run: Vec<Option<Picture>>,
}

/// One parent in one way of going about.
#[derive(Clone, Debug)]
struct Parent {
    ways: Vec<Way>,
    walk: Stride,
    run: Stride,
    /// Whether they are planted at a run as they are at a walk.
    plants_the_run: bool,
    below_the_ground: f64,
}

impl Parent {
    fn new(figure: HerFigure, finder: &mut Finder<'_>) -> Self {
        let folder = match (figure.is_carrying, figure.is_the_father) {
            (false, false) => "mother",
            (false, true) => "father",
            (true, false) => "mother-carrying",
            (true, true) => "father-carrying",
        };
        let (names, run_pictures, below_the_ground) = if figure.is_carrying {
            (
                &SHADOW_WAYS[..],
                CARRYING_RUN_PICTURES,
                CARRYING_BELOW_THE_GROUND,
            )
        } else {
            (
                sixteen_direction::WAYS,
                PUSHING_RUN_PICTURES,
                PUSHING_BELOW_THE_GROUND,
            )
        };
        let gait = |finder: &mut Finder<'_>, kind: &str, way: &str, pictures: i64| {
            (0..pictures)
                .map(|frame| finder.find(&format!("illustrated/{folder}/{kind}_{way}_{frame}")))
                .collect()
        };
        let ways = names
            .iter()
            .map(|way| Way {
                stand: finder.find(&format!("illustrated/{folder}/stand_{way}")),
                walk: gait(finder, "walk", way, WALK_PICTURES),
                run: gait(finder, "run", way, run_pictures),
            })
            .collect();
        Self {
            ways,
            walk: Stride::new(WALK_PICTURES, figure.cycle(false)),
            run: Stride::new(run_pictures, figure.cycle(true)),
            plants_the_run: figure.is_carrying,
            below_the_ground,
        }
    }

    /// Whether she is planted: moving at a walk, or at a run that is planted.
    fn is_planted(&self, her: &HerSeen) -> bool {
        her.gait > STANDS_UP_TO && (self.plants_the_run || !her.is_running)
    }

    /// How far into her steps she is in what is drawn: planted, as of the moment drawn, and otherwise as of the step.
    fn shown(&self, her: &HerSeen, between: f64) -> f64 {
        if self.is_planted(her) {
            DrawnStep::between_ticks(her.stride, her.covered_last_step, between)
        } else {
            her.stride
        }
    }

    /// How far from her own place she is drawn: planted, to the ground the picture shown belongs on, along the way she
    /// goes and never further than half a picture's ground; otherwise, or held where she stands, nothing.
    fn off_their_ground(&self, her: &HerSeen, shown: f64) -> Vec2 {
        if !self.is_planted(her) {
            return Vec2::ZERO;
        }
        let stride = if her.is_running { self.run } else { self.walk };
        her.goes_in_a_cycle * stride.to_its_picture(shown)
    }

    fn picture(&self, her: &HerSeen, shown: f64) -> Option<Picture> {
        let way = self.ways.get(usize::from(her.way))?;
        if her.gait <= STANDS_UP_TO {
            return way.stand;
        }
        let (stride, pictures) = if her.is_running {
            (self.run, &way.run)
        } else {
            (self.walk, &way.walk)
        };
        *pictures.get(usize::try_from(stride.picture_at(shown)).ok()?)?
    }
}

/// Her and the stroller as they are drawn in one picture: what is drawn and what a door asks about are the same answer.
struct Posed {
    /// Her own place in this picture, between the two of the step.
    at: Vec2,
    /// How far she and the stroller are drawn off it.
    off: Vec2,
    parent: Option<Picture>,
    parent_foot: Vec2,
    stroller: Option<(Option<Picture>, Vec2)>,
}

/// The look of her, of all four figures she can be drawn as.
#[derive(Clone, Debug)]
pub struct HerLook {
    /// By whether the baby is carried, then by whether it is the father.
    parents: [[Parent; 2]; 2],
    /// The stroller by way, with its wheels at their start and rolled on by one and by two.
    stroller: Vec<[Option<Picture>; 3]>,
    alert: Option<Picture>,
    alert_close: Option<Picture>,
    zzz: Option<Picture>,
    fuss: Option<Picture>,
    cry: Option<Picture>,
    /// Her shadow and the stroller's in each way, round her own place.
    her_shadow: Rect,
    stroller_shadows: [Rect; 16],
    missing: Vec<String>,
}

impl HerLook {
    pub fn new(pictures: &dyn Pictures) -> Self {
        let mut finder = Finder::new(pictures);
        let mut parent = |is_carrying, is_the_father| {
            let figure = HerFigure {
                is_the_father,
                is_carrying,
            };
            Parent::new(figure, &mut finder)
        };
        let parents = [
            [parent(false, false), parent(false, true)],
            [parent(true, false), parent(true, true)],
        ];
        let stroller = (0..sixteen_direction::WAYS.len() as i64)
            .map(|way| {
                let name = rows::picture_names::stroller_region(way);
                let is_seen_from_an_end = SEEN_FROM_AN_END.contains(&(way as usize));
                [0.0, 1.0, 2.0].map(|steps| {
                    if is_seen_from_an_end && steps > 0.0 {
                        return None;
                    }
                    finder.find(&rolling_wheels::rolled(&name, steps * rolling_wheels::STEP))
                })
            })
            .collect();
        let oval = |shape: GroundShape, at| {
            let ovals = shape.shadow_ovals(at);
            *ovals
                .first()
                .expect("a round shadow this large is one oval")
        };
        let her_shadow = oval(GroundShape::point(HER_SHADOW_RADIUS), Vec2::ZERO);
        let stroller_shadow = GroundShape::point(STROLLER_SHADOW_RADIUS);
        Self {
            parents,
            stroller,
            alert: finder.find(ALERT_PICTURE),
            alert_close: finder.find(ALERT_CLOSE_PICTURE),
            zzz: finder.find(her_numbers::BABY_ZZZ),
            fuss: finder.find(FUSS_PICTURE),
            cry: finder.find(CRY_PICTURE),
            her_shadow,
            stroller_shadows: STROLLER_PLACES.map(|place| oval(stroller_shadow, place)),
            missing: finder.missing(),
        }
    }

    /// The names the table of pictures had none for: nothing is drawn where one of them would be.
    pub fn missing(&self) -> &[String] {
        &self.missing
    }

    fn parent(&self, her: &HerSeen) -> &Parent {
        &self.parents[usize::from(her.is_carrying)][usize::from(her.is_the_father)]
    }

    fn posed(&self, her: &HerSeen, between: f64) -> Posed {
        let parent = self.parent(her);
        let shown = parent.shown(her, between);
        let at = her.place_before.lerp(her.place, between);
        let off = parent.off_their_ground(her, shown);
        let below = Vec2::new(0.0, parent.below_the_ground);
        let stroller = (!her.is_carrying).then(|| {
            let way = usize::from(her.way) % STROLLER_PLACES.len();
            let steps = rolling_wheels::STEP;
            let rolled = if SEEN_FROM_AN_END.contains(&way) {
                0
            } else {
                whole::posmod(floats::floori(her.rolled / steps), rolling_wheels::PICTURES)
            };
            let picture = self
                .stroller
                .get(way)
                .and_then(|pictures| pictures[rolled as usize]);
            let below = Vec2::new(0.0, STROLLER_BELOW_THE_GROUND);
            (picture, at + (off + STROLLER_PLACES[way] + below))
        });
        Posed {
            at,
            off,
            parent: parent.picture(her, shown),
            parent_foot: at + (off + below),
            stroller,
        }
    }

    /// Her shadow under her and the stroller's under the stroller where it is drawn, and how many of the two there are:
    /// hers alone while the baby is on her arm.
    fn shadows(&self, her: &HerSeen, posed: &Posed) -> ([Shadow; 2], usize) {
        let moved = posed.at + posed.off;
        let stroller = self.stroller_shadows[usize::from(her.way) % STROLLER_PLACES.len()];
        let both = [self.her_shadow, stroller]
            .map(|oval| Shadow::Oval(Rect::at(oval.position + moved, oval.size)));
        (both, if her.is_carrying { 1 } else { 2 })
    }

    /// The parent and the stroller, the farther one first: going up the screen the stroller stands higher on it than from
    /// the side; every other way it is drawn over the parent, and its pictures leave a gap where each hand is before it.
    fn draw_figures(
        &self,
        her: &HerSeen,
        posed: &Posed,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        // Through a doorway she is over the house whose wall she comes out of, seen in the opening alone, and lit as she
        // comes to it.
        let doorway = her.doorway.filter(|doorway| doorway.has_area());
        let (layer, tint, shine) = match doorway {
            Some(doorway) => {
                let deep =
                    floats::inverse_lerp(doorway.position.y(), doorway.end().y(), her.place.y());
                let tint = INDOORS.lerp(Color::WHITE, floats::clampf(deep, 0.0, 1.0));
                (Layer::Warning, tint, Shine::Doorway(doorway))
            }
            None => (Layer::Entities, Color::WHITE, Shine::Plain),
        };
        let mut stand = |picture: Option<Picture>, foot: Vec2| {
            let Some(picture) = picture else {
                return;
            };
            let drawn = Drawn::standing(picture.id, foot, None, false, pictures);
            list.add(Drawn {
                layer,
                // Both sort at her own place, not at the lower edge of their pictures.
                feet: posed.at.y(),
                tint,
                shine,
                ..drawn
            });
        };
        let parent = (posed.parent, posed.parent_foot);
        match posed.stroller {
            None => stand(parent.0, parent.1),
            Some(stroller) => {
                let way = usize::from(her.way) % STROLLER_PLACES.len();
                let is_farther = STROLLER_PLACES[way].y() < STROLLER_PLACES[0].y();
                let two = if is_farther {
                    [stroller, parent]
                } else {
                    [parent, stroller]
                };
                for (picture, foot) in two {
                    stand(picture, foot);
                }
            }
        }
    }

    /// The baby's cue over the stroller and the exclamation mark over her, over everything she is drawn with.
    fn draw_marks(&self, her: &HerSeen, at: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        if her.doorway.is_some_and(|doorway| doorway.has_area()) {
            return;
        }
        // In the dark of a tunnel what hangs over her goes with her.
        let left = (1.0 - floats::clampf(her.in_the_dark, 0.0, 1.0)) as f32;
        let tint = Color {
            r: left,
            g: left,
            b: left,
            a: left,
        };
        let mut hang = |picture: Option<Picture>, from_her: Vec2| {
            let Some(picture) = picture else {
                return;
            };
            let drawn = Drawn::standing(picture.id, at + from_her, None, false, pictures);
            list.add(Drawn {
                layer: Layer::Warning,
                feet: at.y(),
                tint,
                ..drawn
            });
        };
        if let Some((picture, from_her)) = self.baby_cue(her) {
            hang(picture, from_her);
        }
        if her.alert != Alert::None {
            let is_close = her.alert == Alert::Now;
            let rate = if is_close {
                CLOSE_FLASHES_PER_SECOND
            } else {
                ALERT_FLASHES_PER_SECOND
            };
            if floats::fmod(her.alert_phase * rate, 1.0) <= 0.55 {
                let picture = if is_close {
                    self.alert_close
                } else {
                    self.alert
                };
                hang(picture, Vec2::new(0.0, -ALERT_HEIGHT));
            }
        }
    }

    /// The baby's cue and where it hangs from her place, `None` while there is none or it is between two flashes.
    fn baby_cue(&self, her: &HerSeen) -> Option<(Option<Picture>, Vec2)> {
        let (picture, padding, flashes) = match her.cue {
            BabyCue::None => return None,
            BabyCue::Unsettled => (self.fuss, FUSS_PADDING, false),
            BabyCue::NearlyCrying => (self.cry, CRY_PADDING, true),
            BabyCue::Asleep => (self.zzz, ZZZ_PADDING, false),
            BabyCue::Stirring => (self.zzz, ZZZ_PADDING, true),
        };
        if flashes && floats::fmod(her.alert_phase * BABY_CUE_FLASHES_PER_SECOND, 1.0) > 0.6 {
            return None;
        }
        let breath = if flashes {
            0.0
        } else {
            angles::sin(her.alert_phase * std::f64::consts::TAU) * BABY_CUE_BREATH
        };
        let from_stroller = Vec2::new(cue_aside(her), -cue_lift(her) + breath);
        let from_her = stroller_offset(her) + from_stroller + Vec2::new(0.0, padding);
        Some((picture, from_her))
    }
}

/// Where the stroller stands before her as she is drawn; nowhere else than at her own place while the baby is on the arm.
fn stroller_offset(her: &HerSeen) -> Vec2 {
    if her.is_carrying {
        Vec2::ZERO
    } else {
        STROLLER_PLACES[usize::from(her.way) % STROLLER_PLACES.len()]
    }
}

/// Whether the stroller is drawn in her own column. Asked as a distance and not by which way she mostly faces, which puts a
/// diagonal on one side or the other of the line although the stroller was never behind her there.
fn shares_her_column(her: &HerSeen) -> bool {
    her.is_carrying || stroller_offset(her).x().abs() < tuning::PLAYER_BODY_RADIUS
}

/// How far to one side the baby's cue is stepped: only while a mark is up and the stroller is in her column. Pushing, the
/// step ends `BABY_CUE_ASIDE` from her with the stroller straight before or beyond her and evenly less for each way turned
/// from there, so that a turn never swings it out and back.
fn cue_aside(her: &HerSeen) -> f64 {
    if !shares_her_column(her) || her.alert == Alert::None {
        return 0.0;
    }
    // Carrying, the bundle has no side to follow.
    if her.is_carrying {
        return BABY_CUE_ASIDE;
    }
    let side = if her.facing.x() >= 0.0 { 1.0 } else { -1.0 };
    let offset = stroller_offset(her).x();
    let diagonal = sixteen_direction::nearest(Vec2::new(1.0, 1.0));
    let on_a_diagonal = STROLLER_PLACES[diagonal as usize].x().abs();
    let beside = floats::lerpf(BABY_CUE_ASIDE, on_a_diagonal, offset.abs() / on_a_diagonal);
    side * beside - offset
}

/// How far above the stroller's ground point the cue floats. Walking toward the viewer the stroller is below her on the
/// screen, so there the cue is measured from her head; carrying, it is just over her head on every way.
fn cue_lift(her: &HerSeen) -> f64 {
    let over_her = her_numbers::FIGURE_HEIGHT + (BABY_CUE_LIFT - STROLLER_ART_HEIGHT);
    if her.is_carrying {
        return over_her;
    }
    if shares_her_column(her) && her.facing.y() > 0.0 {
        return over_her + stroller_offset(her).y();
    }
    BABY_CUE_LIFT
}

impl Look<HerSeen> for HerLook {
    fn draw(&self, her: &HerSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        if !her.is_shown {
            return;
        }
        let posed = self.posed(her, between);
        let (shadows, count) = self.shadows(her, &posed);
        paint::cast(&shadows[..count], posed.at, pictures, list);
        self.draw_figures(her, &posed, pictures, list);
        self.draw_marks(her, posed.at, pictures, list);
    }
}

impl HerPicture for HerLook {
    fn covers(&self, her: &HerSeen, between: f64, area: Rect) -> bool {
        let posed = self.posed(her, between);
        let covers = |picture: Option<Picture>, foot| {
            picture.is_some_and(|picture| picture.inked(foot).intersects(area))
        };
        covers(posed.parent, posed.parent_foot)
            || posed
                .stroller
                .is_some_and(|(picture, foot)| covers(picture, foot))
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
