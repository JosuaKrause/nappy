//! **The boxes of the pictures a day's placement asks about**, read off the sizes the pictures have: a standing vehicle's
//! by what its picture holds where it stands, a crash by the run its cars are drawn over, a person who is the event's own
//! by the size he is taken to be, a roadblock's guards at their posts, and somebody at a filled sidewalk by what his own
//! pictures show. Nothing is drawn and no sheet is loaded.
//!
//! Replaces `src/events/simulation/placement_pictures.gd` and `EventVehicleLook.parked_picture_box()`.

use base::{Rect, Vec2, VehicleFootprint, eight_direction};
use facts::{BodyStance, DrawnBox, EventPlan, WorldMap};
use ports::DrawnBoxes;
use rows::body_spec::Lie;
use rows::event_def::Look;
use rows::vehicle_kit::VehicleKit;
use rows::{PictureSizes, PlacePerson, event_boxes, event_pictures};
use std::rc::Rc;

/// The share of the box of somebody who is only part of a place (a stall's seller, a restaurant's guest or waiter, a
/// worker at a dig) that may lie under a vehicle: the place is what costs or warns, and it is judged by its own ground.
/// Whoever costs or warns himself may not be covered at all.
const PART_OF_A_PLACE: f64 = 0.5;

/// How far past the box round a plan's place and body a picture of somebody there can reach, in px, on every side: a
/// margin over the farthest of them, a guard at his post.
const PEOPLE_PAST_THE_GROUND: f64 = 64.0;

/// The looks whose picture is somebody who stands or sits in one place, or has them in it: he is the event, or stands at
/// the thing he sells from.
const WITH_SOMEBODY: &[Look] = &[
    Look::Busker,
    Look::LeafBlower,
    Look::PosterCrew,
    Look::PosterCrewSquare,
    Look::FoodCart,
    Look::Robber,
    Look::ChargingDog,
    Look::Protest,
    Look::Firefight,
];

/// The looks with a guard posted beside their band.
const WITH_GUARDS: &[Look] = &[Look::Roadblock, Look::ClosingRoadblock];

/// The boxes, from the sizes of the pictures.
#[derive(Clone, Debug)]
pub struct PlacementPictures {
    sizes: Rc<PictureSizes>,
}

impl PlacementPictures {
    pub fn new(sizes: Rc<PictureSizes>) -> Self {
        Self { sizes }
    }

    /// The box, about the middle of `stance`'s ground, of what the picture of a standing vehicle of `kit` holds where it
    /// stands, parked `facing`.
    fn parked_picture_box(&self, stance: &BodyStance, kit: &VehicleKit, facing: Vec2) -> Rect {
        let body = stance.row().body();
        let way = kit.standing_way(body, eight_direction::nearest(facing));
        let toward = if body.lies() == Lie::Across {
            Vec2::DOWN
        } else {
            facing
        };
        let line = VehicleFootprint::of(kit.name()).southern_reach(toward);
        let view = match way {
            "south" => "front",
            "north" => "back",
            _ => "side",
        };
        let margin = kit.canvas_margins().get(&view).copied().unwrap_or(0.0);
        let foot = Vec2::new(
            kit.middle_of_a_backed_in_one(stance.backs_in_over(), way),
            line + margin,
        );
        let picture = kit.body(way);
        let size = event_pictures::native_size(&self.sizes, &picture);
        let corner = foot - Vec2::new(size.x() * 0.5, size.y());
        let shown = self.on_the_sheet(&picture);
        Rect::at(corner + shown.position, shown.size)
    }

    /// The part of `picture`'s canvas its sheet holds.
    fn on_the_sheet(&self, picture: &str) -> Rect {
        self.sizes.picture(picture).map_or(Rect::default(), |size| {
            Rect::at(size.drawn.position.to_vec2(), size.drawn.size.to_vec2())
        })
    }

    /// The box of everything `person`'s pictures show, at a place whose ground's middle is `at`.
    fn box_of_person(&self, person: &PlacePerson, at: Vec2) -> Rect {
        let mut covers = Rect::default();
        for picture in person.pictures() {
            covers = merged(covers, self.on_the_sheet(&picture));
        }
        Rect::at(at - person.middle() + covers.position, covers.size)
    }
}

/// `covers` grown to hold `next`, or `next` where there is nothing yet.
fn merged(covers: Rect, next: Rect) -> Rect {
    if covers.size == Vec2::ZERO {
        next
    } else {
        covers.merge(next)
    }
}

impl DrawnBoxes for PlacementPictures {
    fn vehicle_of(&self, world: &dyn WorldMap, plan: &EventPlan) -> Option<DrawnBox> {
        let row = plan.row();
        let is_a_crash = row.look().picture() == Look::CarAccident;
        if !plan.stands_still() || (row.body().vehicles().is_empty() && !is_a_crash) {
            return None;
        }
        let stance = BodyStance::of_plan(world, plan);
        if is_a_crash {
            // The run the crash shuts, sorted at its lower end: wider than its two cars, which are one picture. Nobody
            // else stands in that street.
            let run = event_boxes::drawn_box_of(&self.sizes, row, stance.lies_vertically());
            let covered = Rect::at(stance.center() + run.position, run.size);
            return Some(DrawnBox::new(covered, covered.end().y(), 0.0));
        }
        let mut covers = Rect::default();
        for vehicle in row.body().vehicles() {
            if let Some(kit) = VehicleKit::of(vehicle) {
                covers = merged(covers, self.parked_picture_box(&stance, kit, plan.faces()));
            }
        }
        let covered = Rect::at(stance.center() + covers.position, covers.size);
        Some(DrawnBox::new(covered, stance.center().y(), 0.0))
    }

    /// The plan's ground and the margin round it, read off the row with no picture and no stance.
    fn people_reach(&self, _world: &dyn WorldMap, plan: &EventPlan) -> Rect {
        let row = plan.row();
        let look = row.look().picture();
        let has_nobody = row.body().fills_as().is_empty()
            && !WITH_SOMEBODY.contains(&look)
            && !WITH_GUARDS.contains(&look);
        if !plan.stands_still() || has_nobody {
            return Rect::default();
        }
        plan.bounds().grow(PEOPLE_PAST_THE_GROUND)
    }

    fn people_of(&self, world: &dyn WorldMap, plan: &EventPlan) -> Vec<DrawnBox> {
        let row = plan.row();
        if !plan.stands_still() {
            return Vec::new();
        }
        let look = row.look().picture();
        if !row.body().fills_as().is_empty() {
            let stance = BodyStance::of_plan(world, plan);
            let Some(filling) = stance.filling_picture() else {
                return Vec::new();
            };
            let middle = stance.center();
            return filling
                .people()
                .iter()
                .map(|person| {
                    let covered = self.box_of_person(person, middle);
                    DrawnBox::new(covered, middle.y(), PART_OF_A_PLACE)
                })
                .collect();
        }
        if WITH_GUARDS.contains(&look) {
            // A guard stands at each post and sorts at his own feet.
            let stance = BodyStance::of_plan(world, plan);
            let size = event_pictures::MODELLED_FIGURE_STANDS_AS;
            return row
                .look()
                .guard_sides()
                .iter()
                .map(|&side| {
                    let post = event_boxes::guard_post_offset(stance.lies_vertically(), side);
                    let feet = stance.center() + post;
                    let corner = feet - Vec2::new(size.x() * 0.5, size.y());
                    DrawnBox::new(Rect::at(corner, size), feet.y(), 0.0)
                })
                .collect();
        }
        if WITH_SOMEBODY.contains(&look) {
            let stance = BodyStance::of_plan(world, plan);
            let own = event_boxes::drawn_box_of(&self.sizes, row, stance.lies_vertically());
            let covered = Rect::at(stance.center() + own.position, own.size);
            return vec![DrawnBox::new(covered, stance.center().y(), 0.0)];
        }
        Vec::new()
    }
}

#[cfg(test)]
mod tests;
