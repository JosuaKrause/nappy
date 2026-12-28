//! The map as the player meets it: where she is, what is marked, what a tap does, and that the grid is made once.

use super::testing::{Rig, drawn_city, rows};
use super::*;
use base::{BlockPurpose, StreetId};
use facts::PlanId;
use facts::{BlockPlan, CityState, ClosureKind, EventPlan, RoadClosure};

fn pictured(map: &mut DayMap, rig: &Rig) -> DrawList {
    let mut list = DrawList::default();
    rig.lent(|now| map.draw(now, &mut list));
    list
}

fn frame(map: &DayMap) -> Frame {
    map.still.as_ref().expect("drawn").frame()
}

/// Her mark's three corners.
fn mark(list: &DrawList) -> Vec<Vec2> {
    let drawn = list.drawn();
    match &drawn[drawn.len() - 2].what {
        Shape::Outline(points) => points.clone(),
        other => panic!("her mark: {other:?}"),
    }
}

fn filled_in(list: &DrawList, color: Color) -> Vec<Rect> {
    let same = |one: Color| (one.r, one.g, one.b) == (color.r, color.g, color.b);
    let of = list.drawn().iter().filter(|drawn| same(drawn.tint));
    of.filter_map(|drawn| match drawn.what {
        Shape::Filled(on) => Some(on),
        _ => None,
    })
    .collect()
}

/// The height of the screen's design over the narrow side of a phone held upright, both in px: what a length of the
/// design is left with there.
const ON_A_PHONE: f64 = 390.0 / DESIGN_SIZE.y();

/// The player asked for this key by name (inbox #3023).
#[test]
fn the_key_is_m() {
    assert_eq!(MAP_KEY, Key::Sign('M'));
}

#[test]
fn her_mark_is_where_she_is_and_points_the_way_she_faces() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    for facing in [Vec2::RIGHT, Vec2::LEFT, Vec2::DOWN, -Vec2::DOWN] {
        rig.her.facing = facing;
        let corners = mark(&pictured(&mut map, &rig));
        let middle = (corners[0] + corners[1] + corners[2]) / 3.0;
        let ground = frame(&map).rect(CellRect::new(8, 3, 1, 1));
        assert!(middle.distance_to(ground.center()) < 0.01, "{middle:?}");
        // The first corner is the point.
        let ahead = corners[0] - middle;
        assert!(ahead.normalized().distance_to(facing) < 0.01, "{facing:?}");
        assert!((ahead.length() - HER_LENGTH * 2.0 / 3.0).abs() < 0.01);
    }
    // White inside a black line.
    let list = pictured(&mut map, &rig);
    let tints: Vec<Color> = list
        .drawn()
        .iter()
        .rev()
        .take(2)
        .map(|one| one.tint)
        .collect();
    assert_eq!(tints, [Color::BLACK, HER]);
}

#[test]
fn her_way_her_mark_and_the_backdrop_are_to_be_seen() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    for (tile, run) in [(9, 0.0), (10, 0.4)] {
        rig.her.place = rig.middle(tile, 4);
        rig.her.run_excess = run;
        map.walked(&rig.her);
    }
    let list = pictured(&mut map, &rig);
    for x in [9, 10] {
        let tile = frame(&map).rect(CellRect::new(x, 4, 1, 1));
        let on_the_way = |one: &&Drawn| one.what == Shape::Filled(tile);
        let topmost = list.drawn().iter().rfind(on_the_way).expect("her way");
        assert!(topmost.tint.a >= 0.5, "the way on column {x}");
    }
    assert!(list.drawn()[0].tint.a >= 0.5, "the backdrop");
    let corners = mark(&list);
    let across = corners[1].distance_to(corners[2]) * ON_A_PHONE;
    let back = (corners[1] + corners[2]) * 0.5;
    let long = corners[0].distance_to(back) * ON_A_PHONE;
    assert!(across >= 6.0 && long >= 6.0, "her mark: {across} by {long}");
    let [white, line] = &list.drawn()[list.drawn().len() - 2..] else {
        unreachable!("two shapes");
    };
    assert!(white.tint.a >= 0.5, "her mark");
    let Shape::Line(_, wide) = line.what else {
        panic!("the line round her: {line:?}");
    };
    assert!(wide * ON_A_PHONE >= 1.0, "the line round her is {wide} px");
}

#[test]
fn a_step_within_a_tile_moves_her_mark_by_the_same_part_of_it() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    let ground = CellRect::new(8, 3, 1, 1);
    let tile = rig.map.lattice().grid().rect_of(ground);
    rig.her.place = tile.position + Vec2::new(tile.size.x() * 0.25, tile.size.y() * 0.75);
    let corners = mark(&pictured(&mut map, &rig));
    let middle = (corners[0] + corners[1] + corners[2]) / 3.0;
    let on = frame(&map).rect(ground);
    let want = on.position + Vec2::new(on.size.x() * 0.25, on.size.y() * 0.75);
    assert!(middle.distance_to(want) < 0.01, "{middle:?} {want:?}");
}

#[test]
fn she_is_seen_the_way_she_walked_and_hotter_where_she_ran() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    for (tile, run) in [(8, 0.0), (9, 0.0), (10, 0.4)] {
        rig.her.place = rig.middle(tile, 4);
        rig.her.run_excess = run;
        map.walked(&rig.her);
    }
    let list = pictured(&mut map, &rig);
    let tile = |x| frame(&map).rect(CellRect::new(x, 4, 1, 1));
    assert_eq!(filled_in(&list, still::TRAIL)[..2], [tile(8), tile(9)]);
    assert_eq!(filled_in(&list, still::TRAIL_RUNNING)[..1], [tile(10)]);
}

#[test]
fn her_way_is_kept_a_tile_apart() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    let start = rig.her.place;
    let tile = tuning::TILE_SIZE as f64;
    for (x, kept) in [
        (0.0, 1),
        (tile - 1.0, 1),
        (tile, 2),
        (tile + 1.0, 2),
        (2.0 * tile, 3),
    ] {
        rig.her.place = start + Vec2::new(x, 0.0);
        map.walked(&rig.her);
        assert_eq!(map.way.len(), kept, "at {x}");
    }
}

#[test]
fn a_new_day_starts_with_nothing_walked_and_the_map_made_again() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    map.walked(&rig.her);
    pictured(&mut map, &rig);
    assert_eq!(rig.asked.get(), 1);
    map.day_begins();
    assert!(map.way.is_empty());
    rig.her.place = rig.middle(9, 4);
    let list = pictured(&mut map, &rig);
    assert_eq!(rig.asked.get(), 2);
    // One swatch in the words has the walk's color, and no more.
    assert_eq!(filled_in(&list, still::TRAIL).len(), 1);
}

#[test]
fn the_grid_is_made_once_while_nothing_of_it_changes() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    let first = pictured(&mut map, &rig);
    rig.her.place = rig.middle(9, 4);
    let second = pictured(&mut map, &rig);
    assert_eq!(rig.asked.get(), 1);
    let kept = first.drawn().len() - 2;
    assert_eq!(first.drawn()[..kept], second.drawn()[..kept]);
}

/// The pictures of `rig` before and after `change`, and whether the kept map was made anew.
fn made_anew(rig: &mut Rig, change: impl FnOnce(&mut Rig)) -> bool {
    let mut map = DayMap::default();
    pictured(&mut map, rig);
    pictured(&mut map, rig);
    let before = rig.asked.get();
    change(rig);
    pictured(&mut map, rig);
    rig.asked.get() > before
}

#[test]
fn the_grid_is_made_anew_when_the_ground_or_what_was_placed_changes() {
    let mut rig = Rig::new();
    assert!(!made_anew(&mut rig, |_| {}));
    // The day's records, which every closing of streets writes.
    assert!(made_anew(&mut rig, |rig| {
        rig.today.clear_day_soft_seals();
    }));
    // A thing laid, and laid again elsewhere as she walks.
    let def = rows().all()[0].clone();
    let at = rig.middle(8, 4);
    assert!(made_anew(&mut rig, |rig| {
        rig.plans.add(EventPlan::new(&def, at, &[]));
    }));
    let elsewhere = EventPlan::new(&def, rig.middle(9, 5), &[]);
    let first = PlanId(0);
    assert!(made_anew(&mut rig, |rig| {
        rig.plans.stand_where(first, &elsewhere);
    }));
    // The same thing placed for something else.
    assert!(made_anew(&mut rig, |rig| {
        rig.plans.plan_mut(first).give_role(base::BlockerRole::Wall);
    }));
    // A block turns calm.
    let mut draft = drawn_city();
    draft.plan_block(base::Cell::new(3, 2), BlockPlan::of(BlockPurpose::Park));
    let mut park = Rig::on(draft.finish());
    assert!(made_anew(&mut park, |rig| {
        rig.today.recompute_calm(&rig.map, &CityState::default());
    }));
}

#[test]
fn a_closed_street_is_marked_and_an_open_one_is_not() {
    let mut rig = Rig::new();
    // A street whose mouths lie on the drawn city.
    let key = StreetId {
        junction: base::Cell::new(0, 0),
        runs_up: true,
    };
    let mut map = DayMap::default();
    let open = filled_in(&pictured(&mut map, &rig), still::CLOSURE);
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    let mouths = closure.mouth_rects();
    rig.closures = vec![closure];
    map.day_begins();
    let shut = filled_in(&pictured(&mut map, &rig), still::CLOSURE);
    // The swatch in the words is there either way.
    assert_eq!(open.len(), 1);
    // The drawn city holds one of the street's two mouths.
    let cut: Vec<Rect> = mouths
        .iter()
        .filter(|mouth| mouth.position.y < 10)
        .map(|mouth| frame(&map).rect(*mouth))
        .collect();
    assert_eq!((mouths.len(), cut.len()), (2, 1));
    assert_eq!(shut.len(), cut.len() + 1);
    assert_eq!(shut[..cut.len()], cut);
}

#[test]
fn the_order_is_backdrop_ground_marks_way_fixed_points_words_and_her_on_top() {
    let mut rig = Rig::new();
    let mut map = DayMap::default();
    map.walked(&rig.her);
    rig.cells = vec![base::Cell::new(0, 0)];
    let list = pictured(&mut map, &rig);
    let drawn = list.drawn();
    assert!(drawn.iter().all(|one| one.layer == Layer::Screen));
    assert_eq!(drawn[0].tint, still::BACKDROP);
    assert_eq!(drawn[0].what, Shape::Filled(frame(&map).panel()));
    let at = |color: Color| {
        let found = drawn.iter().position(|one| {
            matches!(one.what, Shape::Filled(_))
                && (one.tint.r, one.tint.g, one.tint.b) == (color.r, color.g, color.b)
        });
        found.expect("drawn")
    };
    let route = at(still::CORRIDOR);
    let way = at(still::TRAIL);
    let home = at(still::HOME);
    assert!(at(base::palette::SIDEWALK) < route && route < way && way < home);
    let words = drawn
        .iter()
        .position(|one| matches!(one.what, Shape::Text { .. }))
        .expect("words");
    assert!(home < words && words < drawn.len() - 2);
}

/// What a line of the words shows before its text.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Swatch {
    /// One square of a color of the map.
    Square(Color),
    /// Her mark's shape.
    Point(Color),
    /// Two bars over each other, as what costs her is drawn.
    Cross,
}

/// Each line of the words as the player reads it: what stands before it, what it says, where and how large.
fn read_the_words(list: &DrawList) -> Vec<(Swatch, &str, Vec2, f64)> {
    let drawn = list.drawn();
    let first = drawn
        .iter()
        .position(|one| matches!(one.what, Shape::Text { .. }))
        .expect("words");
    let mut before: Vec<&Drawn> = Vec::new();
    let mut read = Vec::new();
    // The first line's swatch is the one shape before the first text, and her mark is the last two.
    for one in &drawn[first - 1..drawn.len() - 2] {
        let Shape::Text {
            words, at, size, ..
        } = &one.what
        else {
            before.push(one);
            continue;
        };
        let swatch = match before.as_slice() {
            [
                square @ Drawn {
                    what: Shape::Filled(on),
                    ..
                },
            ] => {
                assert!(on.size.x() * ON_A_PHONE >= 6.0, "the square of {words}");
                Swatch::Square(square.tint)
            }
            [point] => Swatch::Point(point.tint),
            [_, _] => Swatch::Cross,
            other => panic!("before {words}: {other:?}"),
        };
        read.push((swatch, words.as_str(), *at, *size));
        before.clear();
    }
    read
}

#[test]
fn each_line_says_what_its_color_or_shape_means_in_letters_a_phone_reads() {
    use Swatch::{Cross, Point, Square};
    let rig = Rig::new();
    let mut map = DayMap::default();
    let list = pictured(&mut map, &rig);
    let lines = read_the_words(&list);
    // What ends the day is a filled block in the words' own color.
    let ink = list
        .drawn()
        .iter()
        .find(|one| matches!(one.what, Shape::Text { .. }))
        .expect("words")
        .tint;
    assert!(ink.a >= 0.5, "the words");
    let said: Vec<(Swatch, &str)> = lines
        .iter()
        .map(|&(swatch, words, ..)| (swatch, words))
        .collect();
    assert_eq!(
        said,
        [
            (Point(HER), "you, facing"),
            (Square(still::TRAIL), "walked"),
            (Square(still::TRAIL_RUNNING), "ran"),
            (Square(still::HOME), "home"),
            (Square(still::CALM), "calm place"),
            (Square(still::CORRIDOR), "today's routes"),
            (Square(still::SPINE), "main road"),
            (Square(still::CLOSURE), "closed street"),
            (Square(still::DEAD_END), "built over"),
            (Square(still::WALL), "wall"),
            (Square(still::FRICTION), "friction"),
            (Square(still::SET_PIECE), "set piece"),
            (Square(still::NO_ROLE), "other event"),
            (Cross, "costs you"),
            (Square(ink), "ends the day"),
        ]
    );
    let beside = frame(&map).map().end().x();
    let mut above = f64::NEG_INFINITY;
    for &(_, words, at, size) in &lines {
        assert!(at.x() > beside && at.y() < DESIGN_SIZE.y(), "{words}");
        assert!(size * ON_A_PHONE >= 10.0, "{words} is {size} px");
        assert!(at.y() - above >= size, "{words} lies on the line above");
        above = at.y();
    }
}

#[test]
fn the_map_is_as_large_as_the_screen_holds_beside_its_words_and_in_the_middle() {
    for size in [base::Cell::new(194, 204), base::Cell::new(400, 100)] {
        let frame = Frame::of(size);
        let panel = frame.panel();
        assert!(panel.position.x() >= -0.01 && panel.position.y() >= -0.01);
        assert!(panel.end().x() <= DESIGN_SIZE.x() + 0.01);
        assert!(panel.end().y() <= DESIGN_SIZE.y() + 0.01);
        let full_across = panel.size.x() > DESIGN_SIZE.x() - 0.01;
        let full_down = panel.size.y() > DESIGN_SIZE.y() - 0.01;
        assert!(full_across || full_down, "{size:?} {panel:?}");
        let off = panel.center() - DESIGN_SIZE * 0.5;
        assert!(off.length() < 0.01, "{off:?}");
    }
}

#[test]
fn a_tap_on_the_map_is_told_apart_from_one_beside_it_upright_too() {
    let rig = Rig::new();
    let mut map = DayMap::default();
    let fit = ScreenFit::of(DESIGN_SIZE, true);
    assert!(!map.is_on_the_map(DESIGN_SIZE * 0.5, fit));
    pictured(&mut map, &rig);
    let panel = frame(&map).panel();
    assert!(map.is_on_the_map(panel.center(), fit));
    assert!(!map.is_on_the_map(Vec2::new(panel.position.x() - 1.0, 360.0), fit));
    // Held upright, the design box's left edge is the presented box's top.
    let upright = ScreenFit::of(Vec2::new(720.0, 1280.0), true);
    assert!(upright.is_turned);
    let near_the_top = Vec2::new(360.0, panel.position.x() + 5.0);
    assert!(map.is_on_the_map(near_the_top, upright));
    assert!(!map.is_on_the_map(Vec2::new(360.0, panel.position.x() - 5.0), upright));
}
