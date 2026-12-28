//! One figure or thing turned the way it faces, a pack on foot, a chase, and what a mast and a crater show. Replaces
//! `src/events/simulation/views/figure_look.gd`.

use crate::common::{Stage, picture_of, view_of};
use base::{Color, Rect, Vec2, angles, eight_direction, floats, palette, sort};
use paint::{DrawList, Look, PartOf, Pictures};
use ports::{EventSeen, FigurePose, ModelledFigure};
use rows::{event_def, event_pictures as pictures_of};

/// Where each child of the pack walks: x behind the leader, y across.
const PACK_SLOTS: [(f64, f64); 5] = [
    (0.0, 0.0),
    (-13.0, 10.0),
    (-21.0, -9.0),
    (-31.0, 4.0),
    (-40.0, -12.0),
];
/// How far either side of a place on the way its heading is read from, for the pack and for the man who gives chase.
const BEND: f64 = 24.0;
const PACK_WEAVE: f64 = 3.0;
const PACK_WEAVE_EVERY: f64 = 40.0;
const PACK_STEP: f64 = 16.0;
const PACK_STEP_APART: f64 = 0.37;
const PACK_SHADOW: f64 = 4.0;

/// One layer of a partly animated figure, as the tables cut its picture.
#[derive(Clone, Debug, PartialEq)]
pub struct PartLayer {
    pub picture: String,
    /// The second frame of a part that moves.
    pub picture_b: Option<String>,
    /// From the figure's feet, unmirrored.
    pub rect: Rect,
}

/// See the module. It holds the layers of the partly animated pictures, cut once.
#[derive(Clone, Debug, Default)]
pub struct FigureLook {
    parts: Vec<(&'static str, Vec<PartLayer>)>,
}

impl FigureLook {
    /// `layers_of` answers the layers of a picture, none for one that is not cut: asked once here for each picture that
    /// has a moving part.
    pub fn new(layers_of: &dyn Fn(&str) -> Vec<PartLayer>) -> Self {
        let moving = [
            (pictures_of::BUSKER_BY_VIEW, pictures_of::BUSKER_BY_VIEW_B),
            (
                pictures_of::POSTER_CREW_BY_VIEW,
                pictures_of::POSTER_CREW_BY_VIEW_B,
            ),
        ];
        let mut parts = Vec::new();
        for (first, second) in moving {
            for &(view, name) in first {
                if picture_of(second, view) != Some(name) {
                    let layers = layers_of(name);
                    // One with no layers stands whole, as one with no moving part does.
                    if !layers.is_empty() {
                        parts.push((name, layers));
                    }
                }
            }
        }
        Self { parts }
    }

    /// A busker or a poster crew: its body's shadow, then its layers where its picture of this view is cut in them, and
    /// otherwise the whole picture of the frame.
    fn moving(
        &self,
        stage: &mut Stage<'_>,
        first: &[(&str, &'static str)],
        second: &[(&str, &'static str)],
        period: f64,
    ) {
        let (view, mirrored) = stage.view();
        let is_second = stage.is_idle_stepping(period);
        let name = picture_of(first, view);
        let cut = self.parts.iter().find(|(of, _)| Some(*of) == name);
        stage.body_shadow(Vec2::ZERO);
        match cut {
            Some((_, layers)) => {
                for layer in layers {
                    let picture = layer.picture_b.as_ref().filter(|_| is_second);
                    let picture = picture.unwrap_or(&layer.picture);
                    let mut on = layer.rect;
                    if mirrored {
                        on.position = Vec2::new(-on.end().x(), on.position.y());
                    }
                    stage.part(picture, on, mirrored);
                }
            }
            None => {
                let table = if is_second { second } else { first };
                if let Some(name) = picture_of(table, view) {
                    stage.stand_lifted(name, Vec2::ZERO, mirrored);
                }
            }
        }
    }
}

impl Look<EventSeen> for FigureLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        use event_def::Look as Picture;
        match stage.look() {
            Picture::Cat => cat(stage),
            Picture::Mouse => eight(
                stage,
                pictures_of::MOUSE_BY_VIEW,
                pictures_of::MOUSE_BY_VIEW_B,
            ),
            Picture::Yeller => shouter(stage),
            Picture::Neighbor => {
                eight(
                    stage,
                    pictures_of::NEIGHBOR_BY_VIEW,
                    pictures_of::NEIGHBOR_BY_VIEW_B,
                );
            }
            Picture::Busker => self.moving(
                stage,
                pictures_of::BUSKER_BY_VIEW,
                pictures_of::BUSKER_BY_VIEW_B,
                pictures_of::BUSKER_STRUM_PERIOD,
            ),
            Picture::Schoolchildren => schoolchildren(stage),
            Picture::StreetChase => street_chase(stage),
            Picture::Cyclist => {
                if stage.seen.is_the_pelican {
                    eight(
                        stage,
                        pictures_of::PELICAN_BY_VIEW,
                        pictures_of::PELICAN_BY_VIEW_B,
                    );
                } else {
                    eight(
                        stage,
                        pictures_of::CYCLIST_BY_VIEW,
                        pictures_of::CYCLIST_BY_VIEW_B,
                    );
                }
            }
            Picture::ChattingMother => chatting_mother(stage),
            Picture::PosterCrew => self.moving(
                stage,
                pictures_of::POSTER_CREW_BY_VIEW,
                pictures_of::POSTER_CREW_BY_VIEW_B,
                pictures_of::POSTER_CREW_PASTE_PERIOD,
            ),
            Picture::PosterCrewSquare => eight(stage, pictures_of::POSTER_CREW_SQUARE_BY_VIEW, &[]),
            Picture::FoodCart => {
                let name = if stage.runs_vertically() {
                    pictures_of::FOOD_CART
                } else {
                    pictures_of::FOOD_CART_END
                };
                simple(stage, name);
            }
            Picture::ImpactCrater => {
                stage.paint_at_anchor(pictures_of::IMPACT_CRATER, pictures_of::CRATER_ANCHOR);
            }
            Picture::LaneCrater => {
                stage.paint_at_anchor(pictures_of::LANE_CRATER, pictures_of::LANE_CRATER_ANCHOR);
            }
            Picture::LoudspeakerMast => mast(stage),
            Picture::None
            | Picture::Steam
            | Picture::Rat
            | Picture::DogWalker
            | Picture::LooseDog
            | Picture::ChargingDog
            | Picture::LeafBlower
            | Picture::DeliveryVan
            | Picture::FireEngine
            | Picture::IceCreamVan
            | Picture::Lorry
            | Picture::PoliceCar
            | Picture::UnmarkedVan
            | Picture::RiotVan
            | Picture::ArmyTruck
            | Picture::MovingVan
            | Picture::BurntOutCar
            | Picture::RepairVan
            | Picture::Robber
            | Picture::RobberGivingChase
            | Picture::MaskedPursuer
            | Picture::DoorGuard
            | Picture::VanGuardGivingChase
            | Picture::GuardsmanGivingChase
            | Picture::PolicemanGivingChase
            | Picture::Birds
            | Picture::Squirrels
            | Picture::Barricade
            | Picture::FallenTree
            | Picture::CarAccident
            | Picture::Cafe
            | Picture::Skip
            | Picture::Scaffolding
            | Picture::Roadworks
            | Picture::Stall
            | Picture::BurstMain
            | Picture::WorksFence
            | Picture::CollapsedFrontage
            | Picture::Protest
            | Picture::Firefight
            | Picture::Roadblock
            | Picture::ClosingRoadblock
            | Picture::BurningBuilding
            | Picture::CheckpointHut
            | Picture::CheckpointGate
            | Picture::BurntShell
            | Picture::Explosion => {}
        }
        stage.caret();
    }
}

fn eight(stage: &mut Stage<'_>, first: &[(&str, &'static str)], second: &[(&str, &'static str)]) {
    stage.eight_view(first, second, true, Vec2::ZERO, false);
}

/// A thing with one picture: it faces west mirrored.
fn simple(stage: &mut Stage<'_>, name: &str) {
    stage.body_shadow(Vec2::ZERO);
    let west = stage.seen.facing.x() < 0.0;
    stage.stand_lifted(name, Vec2::ZERO, west);
}

fn cat(stage: &mut Stage<'_>) {
    let table = if stage.seen.is_telegraphing {
        pictures_of::CAT_CROUCHED_BY_VIEW
    } else if stage.is_stepping() {
        pictures_of::CAT_RUNNING_BY_VIEW_B
    } else {
        pictures_of::CAT_RUNNING_BY_VIEW
    };
    eight(stage, table, &[]);
}

fn chatting_mother(stage: &mut Stage<'_>) {
    let chats = stage.seen.guard.is_some_and(|guard| guard.is_chatting);
    let table = if chats {
        pictures_of::CHATTING_MOTHER_TALKING_BY_VIEW
    } else if stage.is_stepping() {
        pictures_of::CHATTING_MOTHER_WALKING_BY_VIEW_B
    } else {
        pictures_of::CHATTING_MOTHER_WALKING_BY_VIEW
    };
    eight(stage, table, &[]);
}

fn shouter(stage: &mut Stage<'_>) {
    let (seen, figure) = (stage.seen, ModelledFigure::Shouter);
    let covered = stage.ground_drawn(figure, FigurePose::Walking);
    let (pose, ground) = if seen.carried.is_ranting {
        // As far on from the step's ground as the walk is drawn.
        let on = covered - seen.travelled;
        (FigurePose::Ranting, seen.carried.rant_ground + on)
    } else {
        (FigurePose::Walking, covered)
    };
    stage.cast_modelled(figure, pose, seen.way, ground, Vec2::ZERO);
    stage.modelled(figure, pose, seen.way, ground, Vec2::ZERO, None);
}

fn mast(stage: &mut Stage<'_>) {
    simple(stage, pictures_of::MAST);
    let (seen, row) = (stage.seen, &stage.seen.row);
    if seen.is_silenced {
        return;
    }
    let every = row.pulses_every();
    let warns = every > 0.0 && floats::fmod(seen.age, every) < row.telegraphs_for();
    let lamp: Color = if warns {
        palette::SIGNAL_AMBER
    } else {
        palette::SIGNAL_GREEN
    };
    let at = pictures_of::MAST_LAMP_AT;
    stage.stand(pictures_of::MAST_LAMP, at, None, false, lamp);
    if !warns {
        stage.stand_lifted(pictures_of::SOUND_PULSE, pictures_of::MAST_PULSE_AT, false);
    }
}

/// The place `back` px behind along the way it came; straight back before it has a way behind it.
pub(super) fn ground_back(seen: &EventSeen, back: f64) -> Vec2 {
    if seen.trail.is_empty() {
        -seen.facing * back
    } else {
        ports::place_back(&seen.trail, back) - seen.place
    }
}

/// The ground those behind have covered.
fn covered_behind(seen: &EventSeen) -> f64 {
    if seen.trail.is_empty() {
        seen.travelled
    } else {
        seen.trail_covered
    }
}

/// From a place a bend farther back to one a bend nearer: the way there.
fn way_back(seen: &EventSeen, back: f64) -> Vec2 {
    ground_back(seen, floats::maxf(back - BEND, 0.0)) - ground_back(seen, back + BEND)
}

fn schoolchildren(stage: &mut Stage<'_>) {
    let seen = stage.seen;
    let (view, mirrored) = stage.view();
    let covered = covered_behind(seen);
    let mut places = [Vec2::ZERO; 5];
    let mut ways = [Vec2::ZERO; 5];
    for (i, (slot_x, slot_y)) in PACK_SLOTS.into_iter().enumerate() {
        let back = -slot_x;
        let mut across = slot_y;
        if i > 0 {
            let turn = std::f64::consts::TAU * covered / PACK_WEAVE_EVERY + i as f64 * 1.7;
            across += PACK_WEAVE * angles::sin(turn);
        }
        let near = floats::maxf(back - BEND, 0.0);
        ways[i] = way_back(seen, back);
        let to_the_side = ways[i].orthogonal() / (back + BEND - near) * across;
        places[i] = ground_back(seen, back) + to_the_side;
    }
    // Farthest first; of two level the one behind in the pack.
    let mut order = [0_usize, 1, 2, 3, 4];
    sort::sort_custom(&mut order, |a, b| {
        let (ya, yb) = (places[*a].y(), places[*b].y());
        ya < yb || (ya == yb && a > b)
    });
    for i in order {
        stage.oval(places[i], PACK_SHADOW);
    }
    for i in order {
        let (mut child_view, mut child_mirrored) = (view, mirrored);
        if i > 0 && ways[i].length() >= 1.0 {
            (child_view, child_mirrored) = view_of(eight_direction::nearest(ways[i]) as u8);
        }
        let step = (covered / PACK_STEP + i as f64 * PACK_STEP_APART).floor() as i64;
        let table = match (i % 2 == 0, step.rem_euclid(2) == 1) {
            (true, false) => pictures_of::SCHOOLCHILD_A_BY_VIEW,
            (true, true) => pictures_of::SCHOOLCHILD_A_BY_VIEW_B,
            (false, false) => pictures_of::SCHOOLCHILD_B_BY_VIEW,
            (false, true) => pictures_of::SCHOOLCHILD_B_BY_VIEW_B,
        };
        if let Some(name) = picture_of(table, child_view) {
            stage.stand_lifted(name, places[i], child_mirrored);
        }
    }
}

fn street_chase(stage: &mut Stage<'_>) {
    let seen = stage.seen;
    let covered = covered_behind(seen);
    let (robber, policeman) = (ModelledFigure::Robber, ModelledFigure::Policeman);
    let (fleeing, running) = (FigurePose::Fleeing, FigurePose::Running);
    let back = seen.row.look().trails_behind();
    let at = ground_back(seen, back);
    let way = way_back(seen, back);
    let turned = if way.length() >= 1.0 {
        eight_direction::nearest(way) as u8
    } else {
        seen.way
    };
    let ground = covered - back;
    stage.cast_modelled(robber, fleeing, seen.way, covered, Vec2::ZERO);
    stage.cast_modelled(policeman, running, turned, ground, at);
    let robber_first = at.y() > 0.0;
    if robber_first {
        stage.modelled(robber, fleeing, seen.way, covered, Vec2::ZERO, None);
    }
    let from = stage.list.drawn().len();
    stage.modelled(policeman, running, turned, ground, at, None);
    // What it costs her is the robber's.
    stage.list.all_are(from, PartOf::ItsCompany);
    if !robber_first {
        stage.modelled(robber, fleeing, seen.way, covered, Vec2::ZERO, None);
    }
}

#[cfg(test)]
mod tests;
