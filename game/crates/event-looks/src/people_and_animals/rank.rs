//! People standing in a row: the protest with its placards, and the two who shoot at each other. Replaces
//! `src/events/simulation/views/rank_look.gd`. A long row stands in slices, each at its own feet.

use crate::common::{Stage, picture_of};
use base::{Color, Vec2, angles};
use paint::{DrawList, Look, Pictures, Shape, slice_feet};
use ports::EventSeen;
use rows::{event_def::Look as Picture, event_pictures};

const MUZZLE_FLASH: Color = Color::hex(0xe8b64a);
/// The corners a muzzle's flash, a disc, is drawn with.
const FLASH_CORNERS: u32 = 24;

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct RankLook;

impl Look<EventSeen> for RankLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        // The caret is the event's own and its slices are put in after it, so a slice level with it is drawn over it.
        stage.caret();
        let half = seen.row.body().drawn_width() * 0.5;
        match stage.look() {
            Picture::Protest => protest(&mut stage, half),
            _ => firefight(&mut stage, half),
        }
    }
}

fn protest(stage: &mut Stage<'_>, half: f64) {
    let seen = stage.seen;
    let objective = seen.placards_point_at.unwrap_or(Vec2::INF);
    let mut name = event_pictures::protester_texture(seen.place, objective);
    let mut mirrored = false;
    if name == event_pictures::PROTESTER {
        let (view, mirror) = stage.view();
        let table = if stage.is_stepping() {
            event_pictures::PROTESTER_BY_VIEW_B
        } else {
            event_pictures::PROTESTER_BY_VIEW
        };
        if let Some(of_view) = picture_of(table, view) {
            of_view.clone_into(&mut name);
        }
        mirrored = mirror;
    }
    let Some(picture) = stage.pictures.find(&name) else {
        return;
    };
    let wide = stage.pictures.region(picture).size.x();
    // Those of the back row stand in the gaps of the front one.
    let across = ((half * 2.0 / (wide * 0.8)).round() as i64).max(2);
    let step = half * 2.0 / across as f64;
    let back = slice_feet(
        Vec2::new(-half + step * 0.5, -14.0),
        Vec2::new(half - step * 0.5, -14.0),
        (across - 1) as u32,
    );
    let front = slice_feet(Vec2::new(-half, 0.0), Vec2::new(half, 0.0), across as u32);
    for (slice, foot) in back.into_iter().chain(front).enumerate() {
        if slice == 0 {
            stage.slice_shadow(foot);
        }
        stage.stand_in_slice(&name, foot, None, mirrored);
    }
}

fn firefight(stage: &mut Stage<'_>, half: f64) {
    let seen = stage.seen;
    let feet = slice_feet(Vec2::new(-half, 0.0), Vec2::new(half, 0.0), 2);
    for ((slice, side), sorts_at) in [-1.0, 1.0].into_iter().enumerate().zip(feet) {
        if slice == 0 {
            stage.slice_shadow(sorts_at);
        }
        let foot = Vec2::new(side * half * 0.62, 0.0);
        stage.stand_in_slice(event_pictures::GUNMAN, foot, None, slice == 1);
        let flare = seen.intensity * (0.6 + 0.4 * angles::sin(seen.age * 17.0 + side * 2.1));
        if flare <= 0.25 {
            continue;
        }
        let muzzle = seen.body_place + foot + Vec2::new(side * 15.0, -12.0);
        for (radius, color) in [
            (3.0 + 4.0 * flare, MUZZLE_FLASH),
            (1.5 + 2.0 * flare, Color::WHITE),
        ] {
            stage.add(Shape::Outline(disc(muzzle, radius)), color);
        }
    }
}

fn disc(middle: Vec2, radius: f64) -> Vec<Vec2> {
    (0..FLASH_CORNERS)
        .map(|corner| {
            let turn = std::f64::consts::TAU * f64::from(corner) / f64::from(FLASH_CORNERS);
            middle + Vec2::new(angles::cos(turn), angles::sin(turn)) * radius
        })
        .collect()
}

#[cfg(test)]
mod tests;
