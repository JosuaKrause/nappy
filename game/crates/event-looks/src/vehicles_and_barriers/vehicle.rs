//! A vehicle: one that drives or stands as a model's pictures over its wheels, the unmarked van and the army truck in
//! their drawings, and one of several kinds that stands parked, backed into a house or with a row on the road beside
//! it. Replaces `src/events/simulation/views/event_vehicle_look.gd` and `modelled_vehicle.gd`; which of its lamps shine
//! is [`super::lamps`].

use super::lamps;
use crate::common::Stage;
use base::{Color, GroundShape, Rect, Vec2, palette, rolling_wheels};
use facts::BodyStance;
use paint::{DrawList, Drawn, Layer, Look, Pictures, SHADOW_WAYS, Shadow, Shape, Shine};
use ports::EventSeen;
use rows::body_spec::Lie;
use rows::vehicle_kit::Overlay;
use rows::{VehicleKit, event_def::Look as Picture, event_pictures};

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct VehicleLook;

impl Look<EventSeen> for VehicleLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let stage = &mut stage;
        let look = stage.look();
        if !seen.row.body().vehicles().is_empty() {
            parked(stage);
            stage.caret();
        } else if let Some(kit) = VehicleKit::driving_as(look) {
            let lift = driven(stage, kit);
            stage.caret();
            // The lamps are drawn over the thing and over its mark.
            lamps_over(stage, kit, lift);
        } else {
            drawn(stage);
            stage.caret();
        }
    }
}

/// How far below the vehicle's place its ground ends, for one whose picture's canvas ends over the body it covers.
fn ground_line(stage: &Stage<'_>) -> f64 {
    let row = &stage.seen.row;
    let anchored = event_pictures::is_anchored_over_its_body(stage.look());
    if anchored && row.ground_shape().is_some() {
        stage.south_reach()
    } else {
        0.0
    }
}

/// The shadow of one that has no long shadow of its own: an oval under each pair of wheels, or a capsule's outline. A car
/// that drives is measured along its way, and a lifted body keeps it on the road, so `origin` is the lift undone.
fn wheel_shadow(stage: &mut Stage<'_>, origin: Vec2, lift: f64) {
    let (seen, row) = (stage.seen, &stage.seen.row);
    let shape = match row.vehicle_ground() {
        Some(ground) => {
            let half = ground.half_extents(seen.axis);
            let rounding = half.x().min(half.y());
            Some(GroundShape::segment(half.x() - rounding, rounding))
        }
        None => row.ground_shape(),
    };
    let Some(shape) = shape.filter(|shape| shape.casts_a_shadow()) else {
        return;
    };
    if !row.look().casts_a_shadow() {
        return;
    }
    let line = ground_line(stage);
    let at = stage.at + origin;
    let ovals = shape.paired_shadow_ovals(at, seen.facing, line);
    if ovals.is_empty() {
        for outline in shape.paired_shadow_outlines(at, seen.facing, line) {
            let outline = outline.into_iter().map(|p| p + Vec2::new(0.0, lift));
            stage.add(Shape::Outline(outline.collect()), palette::SHADOW);
        }
    } else {
        for oval in ovals {
            let oval = Rect::at(oval.position + Vec2::new(0.0, lift), oval.size);
            paint::cast(&[Shadow::Oval(oval)], stage.at, stage.pictures, stage.list);
        }
    }
}

/// The unmarked van and the army truck, which are drawn and not rendered. Both drive, so their body is their shape and
/// their shadow stays under their place.
fn drawn(stage: &mut Stage<'_>) {
    let back_down = Vec2::new(0.0, -stage.bob());
    let lift = stage.bob();
    match stage.look() {
        Picture::UnmarkedVan => {
            let (view, _) = stage.view();
            wheel_shadow(stage, back_down, lift);
            let from = stage.body_anchor(view);
            stage.eight_view(event_pictures::UNMARKED_VAN_BY_VIEW, &[], false, from, true);
        }
        Picture::ArmyTruck => {
            let has_wheels = event_pictures::WHEELS_BY_LOOK
                .iter()
                .any(|(look, _)| *look == Picture::ArmyTruck);
            let grounded = if has_wheels { back_down } else { Vec2::ZERO };
            wheel_shadow(stage, grounded, lift);
            stage.eight_view(
                event_pictures::ARMY_TRUCK_BY_VIEW,
                &[],
                false,
                Vec2::ZERO,
                true,
            );
        }
        _ => {}
    }
}

/// Where the body of a driven vehicle stands from its place, and the way of its heading's pictures.
fn driven_at(stage: &Stage<'_>, kit: &VehicleKit) -> (Vec2, &'static str) {
    let (view, _) = stage.view();
    let margin = kit.canvas_margins().get(&view).copied().unwrap_or(0.0);
    let way = SHADOW_WAYS[usize::from(stage.seen.way)];
    (Vec2::new(0.0, ground_line(stage) + margin), way)
}

/// One rendered from a model: its long shadow, its body and whoever rides in it, lifted by its bob, and over them its
/// wheels on the ground. Answers with the lift.
fn driven(stage: &mut Stage<'_>, kit: &'static VehicleKit) -> f64 {
    let seen = stage.seen;
    let amplitude = if seen.is_walking { 1.0 } else { 0.0 };
    let lift = rolling_wheels::lift(seen.travelled, amplitude);
    let (at, way) = driven_at(stage, kit);
    if seen.row.look().casts_a_shadow() {
        let corner = Vec2::new(0.0, ground_line(stage)) - kit.ground_point_on_the_shadow();
        stage.cast_picture(&kit.shadow(way), corner);
    }
    let lifted = at + Vec2::new(0.0, lift);
    let body = kit.body(way);
    stage.stand(&body, lifted, None, false, Color::WHITE);
    if let Some(picture) = stage.pictures.find(&body) {
        let size = stage.pictures.region(picture).size;
        for person in kit.people(way) {
            let corner = at - Vec2::new(size.x() * 0.5, size.y());
            paint_overlay(stage, person, corner, lift);
        }
    }
    // The wheels stay on the ground while the body bobs.
    stage.stand(
        &kit.wheels(way, seen.travelled),
        at,
        None,
        false,
        Color::WHITE,
    );
    lift
}

/// The lamps of one on a call, each on the body's foot in its own colors whatever the light.
fn lamps_over(stage: &mut Stage<'_>, kit: &'static VehicleKit, lift: f64) {
    let seen = stage.seen;
    if !seen.is_on_a_call {
        return;
    }
    let Some(shining) = lamps::shining(stage.look(), seen.clock) else {
        return;
    };
    let (at, way) = driven_at(stage, kit);
    for &(lamp, brightness) in shining.lamps() {
        if !kit.shows_lamp(way, lamp) {
            continue;
        }
        let Some(picture) = stage.pictures.find(&kit.lamp(way, lamp)) else {
            continue;
        };
        let foot = stage.at + at + Vec2::new(0.0, lift);
        let drawn = Drawn::standing(picture, foot, None, false, stage.pictures);
        stage.list.add(
            Drawn {
                feet: stage.at.y(),
                ..drawn
            }
            .tinted(Color::WHITE.faded_to(brightness))
            .shining(Shine::InItsOwnColor),
        );
    }
}

/// A person's picture of a vehicle's kit, its corner from the body's.
fn paint_overlay(stage: &mut Stage<'_>, person: &Overlay, corner: Vec2, lift: f64) {
    if let Some(picture) = stage.pictures.find(person.picture()) {
        let size = stage.pictures.region(picture).size;
        let on = Rect::at(corner + person.at() + Vec2::new(0.0, lift), size);
        stage.paint(person.picture(), on);
    }
}

/// Which of the person's pictures shows at the step `step` of their round, heading `way`: none for an empty step. The
/// seller's two end-on views face the houses, so only the one that does is shown, standing still where it has no picture
/// of the step.
fn shown<'a>(people: &'a [Overlay], way: &str, step: &str) -> Option<&'a Overlay> {
    if step.is_empty() {
        return None;
    }
    let by_the_houses = if way == "north" { "_right_" } else { "_left_" };
    let mut still = None;
    for one in people {
        let name = one.picture();
        let end_on = name.contains("_seller_left_") || name.contains("_seller_right_");
        if end_on && !name.contains(by_the_houses) {
            continue;
        }
        if name
            .strip_suffix(step)
            .is_some_and(|rest| rest.ends_with('_'))
        {
            return Some(one);
        }
        if name.ends_with("_still") && end_on {
            still = Some(one);
        }
    }
    still
}

/// One of several kinds of vehicle that stands parked: its long shadow, its picture, the person who works at it, and
/// where it is one of a row, the row on the road beside it, drawn over it where it is farther down the screen.
fn parked(stage: &mut Stage<'_>) {
    let seen = stage.seen;
    let Some(stance) = seen.stance.as_deref() else {
        return;
    };
    let vehicles = seen.row.body().vehicles();
    let Some(kit) = vehicles
        .get(seen.variant as usize % vehicles.len())
        .and_then(|name| VehicleKit::of(name))
    else {
        return;
    };
    let body = seen.row.body();
    let way = kit.standing_way(body, i64::from(seen.way));
    let lift = stage.bob();
    let row = stance.row_on_the_road();
    if row.has_area() && row.center().y() <= 0.0 {
        row_on_the_road(stage, stance, row, way, lift);
    }
    let house = stance.backs_in_over();
    let middle = kit.middle_of_a_backed_in_one(house, way);
    let across = body.lies() == Lie::Across;
    let southern = base::VehicleFootprint::of(kit.name()).southern_reach(if across {
        Vec2::DOWN
    } else {
        seen.facing
    });
    let view = match way {
        "south" => "front",
        "north" => "back",
        _ => "side",
    };
    let margin = kit.canvas_margins().get(&view).copied().unwrap_or(0.0);
    let foot = Vec2::new(middle, southern + margin);
    stage.cast_picture(
        &kit.shadow(way),
        Vec2::new(middle, southern) - kit.ground_point_on_the_shadow(),
    );
    let picture = kit.body(way);
    let Some(id) = stage.pictures.find(&picture) else {
        return;
    };
    let size = stage.pictures.region(id).size;
    let corner = foot - Vec2::new(size.x() * 0.5, size.y());
    if house.has_area() {
        // The house has what is behind the wall's line.
        let cut = if way == "west" {
            corner.x()
        } else {
            house.position.x()
        };
        let ends = if way == "west" {
            house.end().x()
        } else {
            corner.x() + size.x()
        };
        let band = Rect::new(cut, corner.y(), ends - cut, size.y());
        part_in_place(stage, &picture, corner, band, lift);
    } else {
        stage.stand(
            &picture,
            foot + Vec2::new(0.0, lift),
            None,
            false,
            Color::WHITE,
        );
    }
    let step = seen.carried.crew.as_ref().map_or("", |crew| crew.step());
    if let Some(person) = shown(kit.people(way), way, step) {
        paint_overlay(stage, person, corner, lift);
    }
    if row.has_area() && row.center().y() > 0.0 {
        row_on_the_road(stage, stance, row, way, lift);
    }
}

/// The part of a picture that lies in `band`, where the whole would have its upper left corner at `corner`.
fn part_in_place(stage: &mut Stage<'_>, name: &str, corner: Vec2, band: Rect, lift: f64) {
    let Some(picture) = stage.pictures.find(name) else {
        return;
    };
    let part = Rect::at(band.position - corner, band.size);
    let on = Rect::at(stage.at + band.position + Vec2::new(0.0, lift), band.size);
    let what = Shape::Part { picture, part, on };
    stage
        .list
        .add(Drawn::new(Layer::Entities, stage.at.y(), what));
}

fn row_on_the_road(stage: &mut Stage<'_>, stance: &BodyStance, row: Rect, way: &str, lift: f64) {
    let Some(kit) = VehicleKit::of(stance.row().body().row_on_the_road()) else {
        return;
    };
    let along = base::floats::clampf(0.0, row.position.x(), row.end().x());
    let foot = Vec2::new(along, row.end().y());
    stage.cast_picture(&kit.shadow(way), foot - kit.ground_point_on_the_shadow());
    let name = kit.body(way);
    stage.stand(
        &name,
        foot + Vec2::new(0.0, lift),
        None,
        false,
        Color::WHITE,
    );
}

#[cfg(test)]
mod tests;
