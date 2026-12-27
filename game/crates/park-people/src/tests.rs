//! The park's people as a whole, on a city laid by hand with a small park and a large one, and the table of the sizes of
//! the game's own pictures, which the suites of this crate's modules share.

use super::*;
use base::{CellRect, CitySizes, Color, Json, RunTrace, StreetLattice};
use facts::{
    AuthoredScene, BlockLayout, BlockPlan, CityDraft, CityState, DawnWishes, Stretch, Today,
};
use paint::{FakePictures, Layer, PictureNow, Shape};
use std::path::PathBuf;

/// The one-block park, the large one of two blocks and the street between, and a forest.
pub(crate) const SMALL: Cell = Cell::new(0, 0);
pub(crate) const LARGE: Cell = Cell::new(0, 1);
const FOREST: Cell = Cell::new(2, 0);

/// A file of the repository, by its path from the root.
pub(crate) fn repository(path: &str) -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../../..")
        .join(path)
}

pub(crate) fn json(path: &str) -> Json {
    let text = std::fs::read_to_string(repository(path)).expect(path);
    Json::parse(&text).expect(path)
}

/// Every picture of the park's people and what they sit and swing on, in its baked size: `[wide, high, x, y, part wide,
/// part high]` of the table of the sizes.
pub(crate) fn baked() -> Vec<(String, [f64; 6])> {
    let sizes = json("game/crates/rows/data/picture_sizes.json");
    let pictures = sizes.get("pictures").and_then(Json::as_record);
    let found: Vec<(String, [f64; 6])> = pictures
        .expect("the pictures")
        .iter()
        .filter(|(name, _)| {
            [
                "illustrated/park-people/",
                "illustrated/park-benches/",
                "illustrated/park-swings/",
                "illustrated/long-shadows/park_",
                "illustrated/long-shadows/bench_",
                "illustrated/long-shadows/swings_",
            ]
            .iter()
            .any(|start| name.starts_with(start))
        })
        .map(|(name, entry)| {
            let numbers = entry.as_list().expect("six numbers");
            let numbers: Vec<f64> = numbers.iter().filter_map(Json::as_f64).collect();
            (name.clone(), numbers.try_into().expect("six numbers"))
        })
        .collect();
    assert!(found.len() > 500, "{}", found.len());
    found
}

/// The table of those pictures.
pub(crate) fn pictures() -> FakePictures {
    let sized = baked().into_iter();
    FakePictures(
        sized
            .map(|(name, of)| (name, Vec2::new(of[0], of[1])))
            .collect(),
    )
}

/// The ground of the park anchored at `block`.
fn ground_of(lattice: &StreetLattice, block: Cell) -> CellRect {
    let first = lattice.block_rect(block);
    if block == LARGE {
        first.merge(lattice.block_rect(block + Cell::new(1, 0)))
    } else {
        first
    }
}

/// A city of nothing but the two parks, each with a playground, and a forest, drawn from `seed`.
pub(crate) fn city(seed: i64) -> CityMap {
    city_of(seed, None)
}

/// The same with an authored scene laid over it.
fn city_of(seed: i64, scene: Option<AuthoredScene>) -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    draft.generated_from(seed);
    for (block, purpose) in [
        (SMALL, BlockPurpose::Park),
        (LARGE, BlockPurpose::Park),
        (FOREST, BlockPurpose::Forest),
    ] {
        let open = ground_of(&lattice, block);
        let sand = CellRect::new(open.position.x + 1, open.position.y + 1, 8, 6);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(open);
        layout.carve_playground(sand);
        draft.fill_rect(open, base::TileType::Park);
        draft.fill_rect(sand, base::TileType::Playground);
        draft.plan_block(block, BlockPlan::of(purpose));
        draft.carve_block(block, layout);
    }
    if let Some(scene) = scene {
        draft.lay_a_scene(scene);
    }
    draft.finish()
}

/// `map` on a day whose ground is `today`, its people stood.
fn dressed(map: &CityMap, today: &Today, spoiled: &[CellRect], kept: &[Rect]) -> ParkPeople {
    let table = pictures();
    let mut people = ParkPeople::new(&table);
    let now = CityNow { map, today };
    people.dress(now, &CityState::new(), spoiled, kept, &table);
    people
}

fn stood(seed: i64) -> (CityMap, ParkPeople) {
    let map = city(seed);
    let people = dressed(&map, &Today::new(&map), &[], &[]);
    (map, people)
}

/// Everybody by what nothing of the clock moves.
fn who(people: &ParkPeople) -> Vec<Placed> {
    people.figures.iter().map(|figure| figure.placed).collect()
}

fn in_park(map: &CityMap, people: &ParkPeople, block: Cell) -> Vec<Placed> {
    let open = map.layout_of(block).expect("a park").open_ground();
    let found = people.people_on(open);
    found
        .iter()
        .map(|&(person, _)| people.figures[person as usize].placed)
        .collect()
}

/// The first of the people of this pose.
fn first(people: &ParkPeople, pose: Pose) -> u32 {
    let found = people
        .figures
        .iter()
        .position(|figure| figure.placed.pose == pose);
    u32::try_from(found.expect("somebody of every pose")).expect("few people")
}

#[test]
fn every_park_of_the_day_has_its_people_and_no_other_ground_has_any() {
    let (map, people) = stood(4242);
    for block in [SMALL, LARGE] {
        let there = in_park(&map, &people, block);
        assert!(there.iter().any(|one| GROWN_UPS.contains(&one.who)));
        assert!(there.iter().any(|one| CHILDREN.contains(&one.who)));
    }
    assert!(in_park(&map, &people, FOREST).is_empty());
    assert_eq!(
        in_park(&map, &people, SMALL).len() + in_park(&map, &people, LARGE).len(),
        people.figures.len()
    );
    assert!(people.missing_pictures().is_empty());
}

#[test]
fn the_same_day_stands_the_same_people_and_another_city_others() {
    let map = city(4242);
    let today = Today::new(&map);
    let table = pictures();
    let mut people = dressed(&map, &today, &[], &[]);
    let first_time = who(&people);
    people.step(40.0, None);
    people.take(0);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    people.dress(now, &CityState::new(), &[], &[], &table);
    assert_eq!(who(&people), first_time);
    assert!(people.figures.iter().all(|figure| !figure.has_left));
    assert_eq!(people.now, 0.0);
    let (_, other) = stood(4243);
    assert_ne!(who(&other), first_time);
    people.take_down();
    assert!(people.figures.is_empty());
    assert!(people.seats_taken().is_empty());
}

#[test]
fn a_park_the_dawn_spoils_or_the_run_fences_stands_nobody_and_the_other_stands_who_it_would() {
    let map = city(4242);
    let (_, everywhere) = stood(4242);
    let small = map.layout_of(SMALL).expect("a park").open_ground();
    // One tile of it is enough.
    let corner = CellRect::new(small.end().x - 1, small.end().y - 1, 4, 4);
    let spoiled = dressed(&map, &Today::new(&map), &[corner], &[]);
    assert!(in_park(&map, &spoiled, SMALL).is_empty());
    assert_eq!(
        in_park(&map, &spoiled, LARGE),
        in_park(&map, &everywhere, LARGE)
    );
    // Ground that only borders it spoils nothing.
    let beside = CellRect::new(small.end().x, small.position.y, 2, small.size.y);
    let bordered = dressed(&map, &Today::new(&map), &[beside], &[]);
    assert_eq!(who(&bordered), who(&everywhere));

    let mut today = Today::new(&map);
    let wishes = DawnWishes {
        spent_calm: Vec::new(),
        fenced: Some((LARGE, 2)),
        act: 2,
        day: 5,
    };
    today.repaint(&map, &CityState::new(), &wishes, &mut RunTrace::new());
    let fenced = dressed(&map, &today, &[], &[]);
    assert!(in_park(&map, &fenced, LARGE).is_empty());
    assert_eq!(
        in_park(&map, &fenced, SMALL),
        in_park(&map, &everywhere, SMALL)
    );
}

#[test]
fn nobody_stands_on_ground_the_dawn_kept_clear() {
    let (map, everywhere) = stood(4242);
    let kept = Rect::at(everywhere.figures[0].placed.at, Vec2::new(2.0, 2.0));
    // The second of two pieces, the first of which is nowhere near.
    let nowhere = Rect::new(-9_000.0, -9_000.0, 2.0, 2.0);
    let people = dressed(&map, &Today::new(&map), &[], &[nowhere, kept]);
    assert!(
        people
            .figures
            .iter()
            .all(|figure| figure.placed.at != everywhere.figures[0].placed.at)
    );
    assert!(people.figures.len() + 1 >= everywhere.figures.len());
}

#[test]
fn nobody_sits_on_a_seat_the_scene_left_out_and_nobody_pushes_an_empty_swing() {
    let (map, stood) = stood(4242);
    let all = who(&stood);
    let seats = stood.seats_taken();
    let table = pictures();
    let count = |seats: &[Vec2], pose: Pose| {
        let mut people = ParkPeople::new(&table);
        people.stand(&map, &all, seats, &table);
        let of = people.figures.iter();
        of.filter(|figure| figure.placed.pose == pose).count()
    };
    let of = |pose: Pose| all.iter().filter(|placed| placed.pose == pose).count();
    assert_eq!(count(&seats, Pose::Sitting), of(Pose::Sitting));
    assert_eq!(count(&seats, Pose::ChildPushing), of(Pose::ChildPushing));
    assert_eq!(count(&[], Pose::Sitting), 0);
    assert_eq!(count(&[], Pose::ChildSwinging), 0);
    assert_eq!(count(&[], Pose::ChildPushing), 0);
    // Who stands and who kneels needs no seat.
    assert_eq!(count(&[], Pose::Standing), of(Pose::Standing));
    assert_eq!(count(&[], Pose::Child), of(Pose::Child));
}

#[test]
fn a_seat_is_every_bench_and_the_western_seat_of_the_swings() {
    let (map, people) = stood(4242);
    let furniture = map.park_furniture(SMALL).expect("a park");
    let seats = seats_of(&map, SMALL);
    for bench in furniture.benches() {
        assert!(seats.contains(&bench.at()));
    }
    let playground = furniture.playground().expect("a playground");
    let swing = playground.at_the_swings()[0].at();
    assert!(seats.contains(&swing));
    assert_eq!(seats.len(), furniture.benches().len() + 1);

    // Those who came to one are told, and keep it once they have got up.
    let taken = people.seats_taken();
    let sitting =
        |figure: &&Figure| matches!(figure.placed.pose, Pose::Sitting | Pose::ChildSwinging);
    let old: Vec<Vec2> = people
        .figures
        .iter()
        .filter(sitting)
        .map(|figure| figure.placed.at)
        .collect();
    assert!(!old.is_empty());
    assert_eq!(taken, old);
    let mut people = people;
    for number in 0..people.figures.len() as u32 {
        people.take(number);
    }
    assert_eq!(people.seats_taken(), old);
}

#[test]
fn those_on_some_tiles_are_told_in_their_order_and_nobody_who_has_left() {
    let (map, mut people) = stood(4242);
    let open = map.layout_of(SMALL).expect("a park").open_ground();
    let there = people.people_on(open);
    assert!(there.windows(2).all(|two| two[0].0 < two[1].0));
    let (person, at) = there[0];
    let tile = map.grid().tile_at(at);
    let one = CellRect::new(tile.x, tile.y, 1, 1);
    assert!(people.people_on(one).contains(&(person, at)));
    for beside in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
        let beside = CellRect::new(tile.x + beside.0, tile.y + beside.1, 1, 1);
        assert!(!people.people_on(beside).contains(&(person, at)));
    }
    assert!(people.take(person).is_some());
    assert!(!people.people_on(open).contains(&(person, at)));
    assert_eq!(people.people_on(open).len(), there.len() - 1);
}

#[test]
fn everybody_who_is_still_there_is_told_by_place_for_whoever_counts_them() {
    let (_, mut people) = stood(4242);
    let all: Vec<Vec2> = who(&people).iter().map(|placed| placed.at).collect();
    assert_eq!(people.places().collect::<Vec<_>>(), all);
    people.take(1);
    let left: Vec<Vec2> = all
        .iter()
        .enumerate()
        .filter(|(number, _)| *number != 1)
        .map(|(_, at)| *at)
        .collect();
    assert_eq!(people.places().collect::<Vec<_>>(), left);
}

#[test]
fn who_gets_up_is_handed_over_once_with_what_their_picture_is_made_from() {
    let (_, mut people) = stood(4242);
    // Out of her view for a while, so their clocks are behind when they are asked.
    people.step(30.0, Some(Rect::new(-90_000.0, -90_000.0, 10.0, 10.0)));
    for number in 0..people.figures.len() as u32 {
        let placed = people.figures[number as usize].placed;
        let mut clock = people.figures[number as usize].clock.clone();
        clock.run_to(people.now);
        let seen = people.take(number).expect("still there");
        // However they sat or knelt, the walk begins turned south, and with no step behind it.
        assert_eq!(
            seen,
            ParkPersonSeen {
                place_before: placed.at,
                place: placed.at,
                facing: Vec2::DOWN,
                figure: placed.who,
                is_a_child: CHILDREN.contains(&placed.who),
                coat: placed.coat,
                doing: clock.pose(),
                clock: 0.0,
            }
        );
        assert!(people.take(number).is_none());
        assert!(people.figures[number as usize].has_left);
    }
    assert!(people.take(10_000).is_none());
    assert_eq!(people.gets_up_in(10_000, 2.5), 2.5);
}

#[test]
fn who_has_got_up_is_done_with_and_only_the_empty_seat_goes_on() {
    let (_, mut people) = stood(4242);
    let swinger = first(&people, Pose::ChildSwinging);
    let sitter = first(&people, Pose::Sitting);
    people.take(swinger);
    people.take(sitter);
    assert_eq!(
        people.figures[sitter as usize].clock.next_change(),
        f64::INFINITY
    );
    assert!(people.figures[swinger as usize].clock.next_change() < f64::INFINITY);
    people.step(20.0, None);
    assert_eq!(
        people.figures[swinger as usize].clock.next_change(),
        f64::INFINITY
    );
}

#[test]
fn who_swings_is_waited_for_from_now_and_everybody_else_gets_up_when_asked() {
    let (_, mut people) = stood(4242);
    let swinger = first(&people, Pose::ChildSwinging);
    let stander = first(&people, Pose::Standing);
    for _ in 0..50 {
        people.step(0.17, None);
        // The moment as a time of the park's people and back, so to the last digits.
        assert!((people.gets_up_in(stander, 1.25) - 1.25).abs() < 1e-9);
        let wait = people.gets_up_in(swinger, 1.25);
        // Less than half a swing past the moment asked for, and there the seat hangs straight down.
        assert!((1.25 - 1e-9..1.25 + 1.4).contains(&wait), "{wait}");
        let mut clock = people.figures[swinger as usize].clock.clone();
        clock.run_to(people.now + wait + 0.001);
        assert!(swing::hangs_straight(clock.pose()), "{}", clock.pose());
    }
}

#[test]
fn a_scenes_window_stands_only_who_is_in_it_and_a_stretch_nobody() {
    let (map, everywhere) = stood(4242);
    let small = map.layout_of(SMALL).expect("a park").open_ground();
    let scene = |has_exterior: bool, stretch: Option<Stretch>| {
        let map = city_of(
            4242,
            Some(AuthoredScene {
                window: small,
                has_exterior,
                stretch,
                ..AuthoredScene::default()
            }),
        );
        let people = dressed(&map, &Today::new(&map), &[], &[]);
        who(&people)
    };
    assert_eq!(scene(true, None), in_park(&map, &everywhere, SMALL));
    // A scene with no city round it shows all it has.
    assert_eq!(scene(false, None), who(&everywhere));
    assert!(scene(true, Some(Stretch::default())).is_empty());
}

/// The view whose edge is `gap` px past what the person at `place` covers on one side; over it by `-gap`.
pub(crate) fn beside(place: Vec2, side: usize, gap: f64) -> Rect {
    let all = Rect::at(place + Vec2::new(-36.0, -42.0), Vec2::new(62.0, 74.0));
    let (from, to) = (all.position, all.end());
    let far = 500.0;
    match side {
        0 => Rect::new(from.x() - far - gap, from.y(), far, 74.0),
        1 => Rect::new(to.x() + gap, from.y(), far, 74.0),
        2 => Rect::new(from.x(), from.y() - far - gap, 62.0, far),
        _ => Rect::new(from.x(), to.y() + gap, 62.0, far),
    }
}

#[test]
fn only_who_is_in_view_is_run_on_and_comes_back_as_they_would_have_been() {
    let (_, mut people) = stood(4242);
    let (_, mut watched) = stood(4242);
    let place = people.figures[0].placed.at;
    let before: Vec<f64> = people
        .figures
        .iter()
        .map(|figure| figure.clock.next_change())
        .collect();
    for side in 0..4 {
        people.step(30.0, Some(beside(place, side, 1.0)));
        assert_eq!(
            people.figures[0].clock.next_change(),
            before[0],
            "side {side}"
        );
    }
    assert_eq!(people.now, 120.0);
    for side in 0..4 {
        let mut seen = people.clone();
        seen.step(1.0, Some(beside(place, side, -1.0)));
        assert!(seen.figures[0].clock.next_change() > 121.0, "side {side}");
    }
    // Back in view: as if every step had asked.
    for _ in 0..121 {
        watched.step(1.0, None);
    }
    people.step(1.0, None);
    for (late, early) in people.figures.iter().zip(&watched.figures) {
        assert_eq!(late.clock.pose(), early.clock.pose());
        assert_eq!(late.clock.look(), early.clock.look());
        assert_eq!(late.clock.next_change(), early.clock.next_change());
    }
}

/// What is written for `people` in `view`.
fn drawn(people: &ParkPeople, table: &FakePictures, view: Rect) -> Vec<paint::Drawn> {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        ..PictureNow::default()
    });
    Look::<()>::draw(people, &(), 1.0, table, &mut list);
    list.drawn().to_vec()
}

#[test]
fn who_is_in_the_picture_is_drawn_and_nobody_else() {
    let (_, mut people) = stood(4242);
    let table = pictures();
    let person = first(&people, Pose::Standing) as usize;
    let place = people.figures[person].placed.at;
    people.figures = vec![people.figures[person].clone()];
    for side in 0..4 {
        assert!(
            drawn(&people, &table, beside(place, side, 1.0)).is_empty(),
            "{side}"
        );
        assert!(
            !drawn(&people, &table, beside(place, side, -1.0)).is_empty(),
            "{side}"
        );
    }
    // Shadow, coat in their own color, hands and legs, head: all sorted at their feet.
    let lines = drawn(&people, &table, beside(place, 0, -1.0));
    let layers: Vec<Layer> = lines.iter().map(|line| line.layer).collect();
    assert_eq!(
        layers,
        [
            Layer::Shadows,
            Layer::Entities,
            Layer::Entities,
            Layer::Entities
        ]
    );
    assert!(lines.iter().all(|line| line.feet == place.y()));
    let coat = people.figures[0].placed.coat;
    let tints: Vec<Color> = lines.iter().map(|line| line.tint).collect();
    assert_eq!(tints[1..], [coat, Color::WHITE, Color::WHITE]);
    // Who stood leaves nothing.
    people.take(0);
    assert!(drawn(&people, &table, beside(place, 0, -1.0)).is_empty());
}

#[test]
fn the_picture_is_of_the_clock_as_it_stands() {
    let (_, mut people) = stood(4242);
    let table = pictures();
    let person = first(&people, Pose::Standing) as usize;
    let place = people.figures[person].placed.at;
    people.figures = vec![people.figures[person].clone()];
    let name = |line: &paint::Drawn| match &line.what {
        Shape::Picture { picture, .. } => paint::Pictures::name(&table, *picture).to_string(),
        _ => panic!("a picture"),
    };
    let mut seen = std::collections::BTreeSet::new();
    for _ in 0..600 {
        people.step(0.05, None);
        let clock = &people.figures[0].clock;
        let lines = drawn(&people, &table, beside(place, 0, -1.0));
        let coat = name(&lines[1]);
        assert!(coat.contains(&format!("_{}_", clock.pose())), "{coat}");
        assert_eq!(coat.ends_with("_in_coat"), clock.breathes_in(), "{coat}");
        let head = name(&lines[3]);
        assert!(head.ends_with(clock.look()), "{head}");
        seen.insert((clock.pose(), clock.look(), clock.breathes_in()));
    }
    assert!(seen.len() > 10, "{seen:?}");
}

#[test]
fn a_child_who_walks_out_is_drawn_and_a_grown_up_is_the_crowds() {
    let table = pictures();
    let people = ParkPeople::new(&table);
    assert!(people.missing_pictures().is_empty());
    let mut seen = ParkPersonSeen {
        place_before: Vec2::new(300.0, 200.0),
        place: Vec2::new(300.0, 200.0),
        facing: Vec2::DOWN,
        figure: "fair",
        is_a_child: true,
        coat: Color::WHITE,
        doing: "walks",
        clock: 2.0,
    };
    let lines = |seen: &ParkPersonSeen, view: Rect| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        Look::<ParkPersonSeen>::draw(&people, seen, 1.0, &table, &mut list);
        list.drawn()
            .iter()
            .map(|line| match &line.what {
                Shape::Picture { picture, .. } => {
                    paint::Pictures::name(&table, *picture).to_string()
                }
                _ => panic!("a picture"),
            })
            .collect::<Vec<_>>()
    };
    let all = Rect::new(0.0, 0.0, 1000.0, 1000.0);
    assert_eq!(
        lines(&seen, all),
        [
            "illustrated/long-shadows/park_child_south_steps_1",
            "illustrated/park-people/child_south_steps_1_coat",
            "illustrated/park-people/child_south_steps_1_trim_fair",
            "illustrated/park-people/head_south_fair_open",
        ]
    );
    seen.clock = 14.0;
    assert!(lines(&seen, all)[1].ends_with("child_south_steps_2_coat"));
    // Stopped, both feet together, however far they have come.
    seen.doing = "stands";
    assert!(lines(&seen, all)[1].ends_with("child_south_stands_coat"));
    for side in 0..4 {
        assert!(
            lines(&seen, beside(seen.place, side, 1.0)).is_empty(),
            "{side}"
        );
        assert!(
            !lines(&seen, beside(seen.place, side, -1.0)).is_empty(),
            "{side}"
        );
    }
    seen.is_a_child = false;
    assert!(lines(&seen, all).is_empty());
}

#[test]
fn a_child_who_walks_out_is_drawn_between_the_two_places_of_the_step() {
    let table = pictures();
    let people = ParkPeople::new(&table);
    // A step far longer than any, so that where the picture lies tells which of its ends is looked at.
    let seen = ParkPersonSeen {
        place_before: Vec2::new(100.0, 200.0),
        place: Vec2::new(500.0, 280.0),
        facing: Vec2::DOWN,
        figure: "fair",
        is_a_child: true,
        coat: Color::WHITE,
        doing: "walks",
        clock: 2.0,
    };
    let lines = |seen: &ParkPersonSeen, between: f64, view: Rect| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        Look::<ParkPersonSeen>::draw(&people, seen, between, &table, &mut list);
        list.drawn().to_vec()
    };
    let all = Rect::new(0.0, 0.0, 1000.0, 1000.0);
    let at_rest_at = |place: Vec2| {
        let mut there = seen.clone();
        (there.place_before, there.place) = (place, place);
        lines(&there, 1.0, all)
    };
    for (between, place) in [
        (0.0, seen.place_before),
        (0.25, Vec2::new(200.0, 220.0)),
        (0.5, Vec2::new(300.0, 240.0)),
        (1.0, seen.place),
    ] {
        assert_eq!(
            lines(&seen, between, all),
            at_rest_at(place),
            "at {between}"
        );
        // What is out of the view is judged where the child is drawn and not where its step ends.
        let near = Rect::at(place, Vec2::new(1.0, 1.0));
        assert!(!lines(&seen, between, near).is_empty(), "at {between}");
    }
    assert!(lines(&seen, 0.0, Rect::at(seen.place, Vec2::new(1.0, 1.0))).is_empty());
}

#[test]
fn a_child_in_the_sand_is_drawn_at_every_moment_in_the_strokes_of_its_own_way_of_playing() {
    let table = pictures();
    let mut plays = std::collections::BTreeSet::new();
    for seed in 1..=8 {
        let (_, mut people) = stood(seed);
        people
            .figures
            .retain(|figure| figure.placed.pose == Pose::Child);
        for _ in 0..60 {
            people.step(0.13, None);
            for figure in &people.figures {
                let (play, pose) = (figure.placed.play, figure.clock.pose());
                plays.insert(play);
                assert!(pose.starts_with(play), "{play}: {pose}");
                let mut one = people.clone();
                one.figures = vec![figure.clone()];
                let lines = drawn(&one, &table, beside(figure.placed.at, 0, -1.0));
                // Shadow, coat, hands and legs, head: nothing of them is left out.
                assert_eq!(lines.len(), 4, "{pose}");
                let Shape::Picture { picture, .. } = &lines[1].what else {
                    panic!("a picture");
                };
                let coat = paint::Pictures::name(&table, *picture);
                assert!(coat.ends_with(&format!("_{pose}_coat")), "{coat}");
            }
        }
    }
    assert_eq!(plays.len(), 2);
}

#[test]
fn who_is_taken_off_the_swing_at_either_end_of_its_way_leaves_the_seat_where_it_hung() {
    let table = pictures();
    for (end, from) in [("swings_0", 0_i64), ("swings_16", 16)] {
        let (_, mut people) = stood(4242);
        let swinger = first(&people, Pose::ChildSwinging) as usize;
        people.figures = vec![people.figures[swinger].clone()];
        let place = people.figures[0].placed.at;
        while people.figures[0].clock.pose() != end {
            people.step(0.02, None);
        }
        // Where the seat hangs in the picture, 8 is where it rests.
        let seat = |people: &ParkPeople| {
            drawn(people, &table, beside(place, 0, -1.0))
                .iter()
                .find_map(|line| match &line.what {
                    Shape::Picture { picture, .. } => paint::Pictures::name(&table, *picture)
                        .strip_prefix("illustrated/park-swings/seat_")
                        .and_then(|number| number.parse::<i64>().ok()),
                    _ => None,
                })
                .expect("the seat is in the picture")
        };
        assert_eq!(seat(&people), from);
        people.take(0);
        assert_eq!(seat(&people), from, "no jump as they get off");
        let mut over_the_other_side = false;
        for _ in 0..500 {
            people.step(0.02, None);
            over_the_other_side |= (seat(&people) - 8) * (from - 8) < 0;
        }
        assert!(over_the_other_side, "it swings on by itself");
        assert_eq!(seat(&people), 8, "and comes to rest");
    }
}

#[test]
fn a_picture_the_table_has_not_is_told_once_and_stops_nothing() {
    let map = city(4242);
    let none = FakePictures::default();
    let mut people = ParkPeople::new(&none);
    let asked = people.missing_pictures().len();
    assert!(asked > 0);
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    people.dress(now, &CityState::new(), &[], &[], &none);
    let missing = people.missing_pictures();
    assert!(missing.len() > asked);
    let mut once = missing.to_vec();
    once.sort();
    once.dedup();
    assert_eq!(once.len(), missing.len());
    assert!(drawn(&people, &none, PictureNow::default().view).is_empty());
}
