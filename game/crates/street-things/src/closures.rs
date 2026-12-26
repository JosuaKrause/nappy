//! What shuts a day's streets and parks, as it is seen: the barriers at a street's mouths, what lies in the road, the
//! crane with what hangs from it, the roads dug up, and a shut park's fence with its posts and sign. Replaces what
//! `City._close_streets()` stands, `StreetFillingSprite`, `CraneLoadSprite`, `ClosureMarker` and `ParkFenceMarker`.

use crate::StreetThings;
use crate::solids::Body;
use crate::thing::{Asked, Look, Thing};
use base::floats::{ceili, fposmod, maxf, roundi};
use base::{GroundShape, Rect, Vec2, palette, tuning};
use facts::{CityMap, Closed, ClosureKind, ParkFence, RoadClosure, RoadDugUp};
use paint::{Drawn, Layer, Pictures, Shadow, Shape, Shine};
use ports::{Fronts, SolidOf, SolidShape};
use rows::picture_names::{FENCE_ACROSS, MOUNTED_SIGN};
use rows::{crane_load, street_filling, street_loop};

pub(crate) const RAIL_ALONG: &str = "closures/park_rail_along";
pub(crate) const JOINT: &str = "closures/park_post";
const RAIL_HEIGHT: f64 = 5.6;
const UPPER_RISE: f64 = 21.0;
const LOWER_RISE: f64 = 12.6;
/// The pitch of the panels of a fence that runs away from the camera.
const PITCH_ALONG: f64 = 44.0;

/// What each kind leaves in the road, lying across the screen and lying down it. A cordon is an order and not an object,
/// roadworks and a crane are pictures of their own.
const CAUSES: [(ClosureKind, &str, &str); 3] = [
    (
        ClosureKind::FallenTree,
        "closures/fallen_tree",
        "closures/fallen_tree_vertical",
    ),
    (
        ClosureKind::Crash,
        "closures/crashed_car",
        "closures/crashed_car_vertical",
    ),
    (
        ClosureKind::Rubble,
        "closures/rubble",
        "closures/rubble_vertical",
    ),
];

/// The roads dug up in the streets `closures` closes for roadworks: each where it keeps clear of the doors of the houses
/// above it, whose fronts the pictures of a street running across meet. The root hands them to `Today::close_streets` and
/// to [`StreetThings::close_streets`]. Replaces `City._roads_dug_up()`.
pub fn roads_dug_up(
    map: &CityMap,
    closures: &[RoadClosure],
    fronts: &dyn Fronts,
) -> Vec<RoadDugUp> {
    closures
        .iter()
        .filter(|closure| closure.kind() == ClosureKind::Roadworks)
        .filter_map(|closure| {
            let middle = closure.cause_center(map);
            let wall = middle.y() - closure.barrier_width(map) * 0.5;
            let doors = if closure.barrier_runs_across() {
                Vec::new()
            } else {
                fronts.ways_in_along(wall, middle.x())
            };
            RoadDugUp::in_the_street(closure, map, &doors)
        })
        .collect()
}

impl StreetThings {
    /// Stands what is seen of the closed streets and of the roads dug up in them, with their bodies, and takes down the
    /// signal heads the region wall replaces today (`lights_down`, `RegionPlan::lights_taken_down`). Replaces
    /// `City._stand_what_shuts_the_streets()` and `_show_the_signal_heads()`.
    pub fn close_streets(
        &mut self,
        map: &CityMap,
        closures: &[RoadClosure],
        dug_up: &[RoadDugUp],
        lights_down: &[Vec2],
        pictures: &dyn Pictures,
    ) {
        self.closures.clear();
        self.shut_off.clear();
        self.solids.truncate(self.day_solids);
        for thing in &mut self.fixed {
            if let Look::Head { place, .. } = thing.look {
                thing.is_hidden = lights_down.contains(&place);
            }
        }
        let mut missing = std::mem::take(&mut self.missing);
        let mut asked = Asked {
            pictures,
            missing: &mut missing,
        };
        for closure in closures {
            self.stand_a_closure(map, closure, &mut asked);
        }
        for road in dug_up {
            let filling = road.filling();
            self.fill_the_street(&filling, road.middle(), &mut asked);
            self.shut_off.push(filling.ground_at(road.middle()));
            let ground = filling.ground();
            self.solids.push(Body::new(
                road.middle() + ground.center(),
                SolidShape::Rectangle(ground.size * 0.5),
                SolidOf::StreetThing,
            ));
        }
        self.missing = missing;
    }

    fn stand_a_closure(&mut self, map: &CityMap, closure: &RoadClosure, asked: &mut Asked<'_>) {
        // The posts stand before the rails mounted on them.
        for feet in closure.posts(map) {
            if let Some(post) = asked.standing(feet.y(), JOINT, feet, None, false) {
                self.closures.push(Thing::still(
                    feet.y(),
                    vec![post],
                    Vec::new(),
                    asked.pictures,
                ));
            }
        }
        for (place, at) in closure.mouth_centers(map).into_iter().enumerate() {
            match closure.closed() {
                Closed::Park(fence) => self.stand_the_fence(map, closure, fence, at, asked),
                Closed::Street(_) => {
                    let barrier =
                        street_filling::barrier(closure.barrier_runs_across(), place == 0);
                    self.fill_the_street(&barrier, at, asked);
                }
            }
            let size = barrier_size(map, closure);
            self.solids.push(Body::new(
                at,
                SolidShape::Rectangle(size * 0.5),
                SolidOf::StreetThing,
            ));
            self.shut_off.push(Rect::at(at - size * 0.5, size));
        }
        if closure.kind() == ClosureKind::Crane {
            self.stand_the_crane(closure.cause_center(map), asked);
        } else {
            self.stand_the_cause(map, closure, asked);
        }
    }

    /// Lays `shown` across a street with its middle at `middle`: each piece at its own foot, the first with the shadow of
    /// them all. Replaces `City._fill_the_street()` and `StreetFillingSprite`.
    fn fill_the_street(
        &mut self,
        shown: &street_filling::Picture,
        middle: Vec2,
        asked: &mut Asked<'_>,
    ) {
        let Some(picture) = asked.find(&shown.picture()) else {
            return;
        };
        for (number, piece) in shown.pieces().iter().enumerate() {
            let at = middle + Vec2::new(0.0, piece.foot());
            // Where the top left corner of the canvas lies from this piece's foot.
            let from_foot = |point: Vec2| -point - Vec2::new(0.0, piece.foot());
            let drawn = piece
                .parts()
                .iter()
                .map(|&part| {
                    let local = from_foot(shown.middle()) + part.position;
                    let what = if part.has_area() {
                        Shape::Part {
                            picture,
                            part,
                            on: Rect::at(at + local, part.size),
                        }
                    } else {
                        let size = asked.pictures.region(picture).size;
                        Shape::picture(picture, Rect::at(at + local, size))
                    };
                    Drawn::new(Layer::Entities, at.y(), what)
                })
                .collect();
            let shadow: Vec<Shadow> = if number == 0 {
                let corner = at + from_foot(shown.middle_of_the_shadow());
                asked.shadow(&shown.shadow(), corner).into_iter().collect()
            } else {
                Vec::new()
            };
            self.closures
                .push(Thing::still(at.y(), drawn, shadow, asked.pictures));
        }
    }

    /// Stands the crane in the middle of its street: what hangs from it (the tank right behind the crane, its shade on
    /// the street) and the crane's own pieces. It needs no body, since no way opens on its street between the barriers.
    fn stand_the_crane(&mut self, middle: Vec2, asked: &mut Asked<'_>) {
        let crane = street_filling::crane();
        let begins_at = fposmod(middle.x() + middle.y(), crane_load::lasts());
        let foot = crane
            .pieces()
            .last()
            .map_or(0.0, street_filling::Piece::foot);
        let down = Vec2::new(0.0, foot);
        let tank = crane_load::tank();
        let tank_at = middle + down;
        let corner = tank_at + (-tank.middle() - down);
        self.stand_a_load(tank, Layer::Entities, tank_at.y(), corner, begins_at, asked);
        let shade = crane_load::shadow();
        let corner = middle + -shade.middle();
        self.stand_a_load(shade, Layer::Shadows, middle.y(), corner, begins_at, asked);
        self.fill_the_street(&crane, middle, asked);
        self.shut_off.push(crane.ground_at(middle));
    }

    /// One loop of what hangs from the crane, turned by the scenery's clock: the tank in its own colors, its shade
    /// tinted as every shadow is.
    fn stand_a_load(
        &mut self,
        turns: crane_load::Loop,
        layer: Layer,
        feet: f64,
        corner: Vec2,
        begins_at: f64,
        asked: &mut Asked<'_>,
    ) {
        // Pictures whose colors are numbers are looked up in the row of the page's colors.
        let colors = asked
            .pictures
            .find(&format!("{}_colors", turns.page()))
            .map(|row| asked.pictures.region(row).rect.position.y() as u16);
        let tint = if layer == Layer::Shadows {
            palette::SHADOW
        } else {
            base::Color::WHITE
        };
        // As many pictures as a round of the loop holds.
        let count = roundi(crane_load::lasts() / street_loop::SECONDS_A_PICTURE);
        let frames: Vec<Drawn> = (0..count)
            .filter_map(|number| {
                let picture = asked.find(&turns.picture(number))?;
                let size = asked.pictures.region(picture).size;
                let drawn =
                    Drawn::new(layer, feet, Shape::picture(picture, Rect::at(corner, size)))
                        .tinted(tint);
                Some(match colors {
                    Some(row) if asked.pictures.region(picture).is_by_number => {
                        drawn.shining(Shine::ByNumber(row))
                    }
                    Some(_) | None => drawn,
                })
            })
            .collect();
        if frames.len() as i64 != count {
            return;
        }
        self.closures.push(Thing::new(
            feet,
            Look::Load {
                turns,
                frames,
                begins_at,
            },
            Vec::new(),
            asked.pictures,
        ));
    }

    /// What closed the street, centered on its middle with its own contact shadow under it: across the screen a point's
    /// oval, down the screen a band along the road.
    fn stand_the_cause(&mut self, map: &CityMap, closure: &RoadClosure, asked: &mut Asked<'_>) {
        let Some(&(_, across_name, down_name)) =
            CAUSES.iter().find(|(kind, ..)| *kind == closure.kind())
        else {
            return;
        };
        let across = closure.barrier_runs_across();
        let at = closure.cause_center(map);
        let name = if across { across_name } else { down_name };
        let width = asked.size(name).x();
        let radius = width * 0.32;
        // The length of road a cause lying down the screen lies along is the width of its picture across it.
        let lie = asked.size(across_name).x();
        let off = if across {
            Vec2::ZERO
        } else {
            Vec2::new(0.0, lie * 0.5)
        };
        let mut drawn = Vec::new();
        let mut shadows = Vec::new();
        if across {
            shadows = GroundShape::point(radius)
                .shadow_ovals(at)
                .into_iter()
                .map(Shadow::Oval)
                .collect();
        } else {
            let shape = GroundShape::segment(maxf(0.0, lie * 0.32 - radius), radius);
            if shape.casts_a_shadow() {
                let outline = shape
                    .shadow_outline(Vec2::ZERO, Vec2::DOWN)
                    .into_iter()
                    .map(|corner| at + corner)
                    .collect();
                drawn.push(
                    Drawn::new(Layer::Entities, at.y(), Shape::Outline(outline))
                        .tinted(palette::SHADOW),
                );
            }
        }
        if let Some(picture) = asked.standing(at.y(), name, at + off, None, false) {
            drawn.push(picture);
            self.closures
                .push(Thing::still(at.y(), drawn, shadows, asked.pictures));
        }
    }

    /// The panels of one run of a shut park's fence, post to post, with the sign on the middle one. Each panel is a slice
    /// at its own feet, so a run going away from the camera sorts against her panel by panel.
    fn stand_the_fence(
        &mut self,
        map: &CityMap,
        closure: &RoadClosure,
        fence: &ParkFence,
        at: Vec2,
        asked: &mut Asked<'_>,
    ) {
        let across = closure.barrier_runs_across();
        // An open end's post is inset on its own ground. Rails end on that post, while the body covers the whole way in.
        let start_inset = if fence.start_turns_a_corner() {
            0.0
        } else {
            ParkFence::POST_HALF
        };
        let end_inset = if fence.end_turns_a_corner() {
            0.0
        } else {
            ParkFence::POST_HALF
        };
        let width = closure.barrier_width(map) - start_inset - end_inset;
        let along = if across { Vec2::RIGHT } else { Vec2::DOWN };
        let middle = at + along * (start_inset - end_inset) * 0.5;
        let ends = fence.rail_ends(map);
        let across_size = asked.size(FENCE_ACROSS);
        let pitch = if across { across_size.x() } else { PITCH_ALONG };
        let panels = roundi(width / pitch).max(1);
        let span = width / panels as f64;
        let mut sign_panel = panels / 2;
        if !across {
            // The nearest panel whose raised rail can cross the sign, drawn after that rail; later panels start at or
            // below the sign's feet.
            let from_start = at.y() - (middle.y() - width * 0.5);
            sign_panel = (ceili((from_start + UPPER_RISE) / span) - 1).min(panels - 1);
        }
        let feet = paint::slice_feet(ends[0], ends[1], panels as u32);
        let rail_offset = f64::from(-fence.outward().x) * 4.0;
        for (number, &stand) in feet.iter().enumerate() {
            let is_sign = number as i64 == sign_panel;
            let mut drawn = Vec::new();
            if across {
                let size = Vec2::new(span, across_size.y());
                drawn.extend(asked.standing(stand.y(), FENCE_ACROSS, stand, Some(size), false));
            } else {
                if (number as i64) < panels - 1 {
                    drawn.extend(asked.standing(stand.y(), JOINT, stand, None, false));
                }
                rail(&mut drawn, stand, span, rail_offset, asked);
            }
            if is_sign {
                drawn.extend(asked.standing(
                    stand.y(),
                    MOUNTED_SIGN,
                    stand + (at - stand),
                    None,
                    false,
                ));
            }
            self.closures
                .push(Thing::still(stand.y(), drawn, Vec::new(), asked.pictures));
        }
    }
}

/// The two rails of a panel that runs away from the camera: only the top of a rail stretches along the ground, its near
/// face keeps its height.
fn rail(drawn: &mut Vec<Drawn>, stand: Vec2, span: f64, offset: f64, asked: &mut Asked<'_>) {
    let Some(picture) = asked.find(RAIL_ALONG) else {
        return;
    };
    let top_height = asked.pictures.region(picture).size.y() - RAIL_HEIGHT;
    for (rise, face) in [(LOWER_RISE, 5.2), (UPPER_RISE, RAIL_HEIGHT)] {
        let pieces = [
            (
                Rect::new(0.0, 0.0, 6.0, top_height),
                Rect::new(offset - 3.0, -span - rise, 6.0, span),
            ),
            (
                Rect::new(0.0, top_height, 6.0, RAIL_HEIGHT),
                Rect::new(offset - 3.0, -rise, 6.0, face),
            ),
        ];
        for (part, on) in pieces {
            let what = Shape::Part {
                picture,
                part,
                on: Rect::at(stand + on.position, on.size),
            };
            drawn.push(Drawn::new(Layer::Entities, stand.y(), what));
        }
    }
}

/// The box of a line of barrier: as long as the closure is wide and `CLOSURE_BARRIER_DEPTH` deep, across the street or
/// along the park's edge.
fn barrier_size(map: &CityMap, closure: &RoadClosure) -> Vec2 {
    let width = closure.barrier_width(map);
    if closure.barrier_runs_across() {
        Vec2::new(width, tuning::CLOSURE_BARRIER_DEPTH)
    } else {
        Vec2::new(tuning::CLOSURE_BARRIER_DEPTH, width)
    }
}

#[cfg(test)]
mod tests;
