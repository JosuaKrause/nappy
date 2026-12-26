//! Ground a body shuts and a picture's box beside a vehicle's, beside the old game's own answers, to the bit: the
//! questions of `game/recordings/facts/places.gd` in the same order.

#[allow(
    dead_code,
    reason = "the reader is written for `base`, which asks more kinds of answers"
)]
#[path = "../../../base/tests/old_game/asking.rs"]
mod asking;

use asking::{Answers, Asking, Inputs};
use base::{Disc, Rect, TileGrid, Vec2};
use facts::{DrawnBox, ShutGround};

#[test]
fn the_ground_a_body_shuts() {
    let mut asking = Asking::of("places");
    asking.ask("shut ground", shut_ground);
    asking.ask("tiles of shut ground", |i, o| {
        let ground = ground(i);
        let tiles = ground.tiles_within(&TileGrid::even(), i.between(0.0, 40.0));
        o.whole(tiles.len() as i64);
        for tile in tiles {
            o.cell(tile);
        }
    });
    asking.ask("pictures' boxes", |i, o| {
        let person = rect(i);
        let at = i.between(3000.0, 3300.0);
        let share = i.share();
        let vehicle = rect(i);
        let low = i.between(3000.0, 3400.0);
        let vehicle = DrawnBox::new(vehicle, low, 0.0);
        o.yes(DrawnBox::new(person, at, share).is_hidden_by(&vehicle));
    });
    asking.finish();
}

fn ground(i: &mut Inputs) -> ShutGround {
    let discs: Vec<Disc> = (0..i.whole(0, 3))
        .map(|_| {
            let x = i.between(4000.0, 4300.0);
            let y = i.between(3000.0, 3300.0);
            Disc::new(Vec2::new(x, y), i.between(0.0, 90.0))
        })
        .collect();
    let rects: Vec<Rect> = (0..i.whole(0, 2)).map(|_| rect(i)).collect();
    ShutGround::new(&discs, &rects)
}

fn rect(i: &mut Inputs) -> Rect {
    let x = i.between(4000.0, 4300.0);
    let y = i.between(3000.0, 3300.0);
    let wide = i.between(0.0, 160.0);
    let deep = i.between(0.0, 90.0);
    Rect::new(x, y, wide, deep)
}

fn point(i: &mut Inputs) -> Vec2 {
    let x = i.between(3950.0, 4400.0);
    let y = i.between(2950.0, 3400.0);
    Vec2::new(x, y)
}

fn shut_ground(i: &mut Inputs, o: &mut Answers) {
    let ground = ground(i);
    let other = self::ground(i);
    let strip = rect(i);
    let reach = i.between(0.0, 60.0);
    o.yes(ground.is_empty());
    o.yes(ground.overlaps(&other));
    o.number(ground.widest_way_through(strip, Vec2::RIGHT));
    o.number(ground.widest_way_through(strip, Vec2::DOWN));
    o.rect(ground.bounds(0.0));
    o.rect(ground.bounds(reach));
    for _ in 0..4 {
        let point = point(i);
        o.yes(ground.is_within(point, reach));
        o.yes(ground.is_within(point, 0.0));
    }
    let by = point(i) - Vec2::new(4000.0, 3000.0);
    let moved = ground.moved(by);
    o.rect(moved.bounds(0.0));
    for disc in moved.as_discs() {
        o.number(disc.middle.x());
        o.number(disc.middle.y());
        o.number(disc.radius());
    }
}
