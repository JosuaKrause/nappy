//! What a day puts on the pavements and in the parks: the posts, the monuments, and what stands in a park, on a
//! hand-drawn city. Where a park's things stand, and that her way stays free between them, are `facts::ParkFurniture`'s;
//! here each is drawn and made solid where that answer has it. Walking past them is the root's, where her slide is.

use crate::StreetThings;
use crate::park_trees::planted;
use crate::tests::{
    city, kept_to_each_side, laid_on, left_out_just_beyond, names, pictures, show_only, sized,
    tree_sizes, written,
};
use base::{
    BlockCause, BlockPurpose, Cell, CellRect, Color, GroundShape, Json, Rect, RunTrace, TileType,
    Vec2, tuning,
};
use facts::{
    AuthoredScene, BlockLayout, BlockPlan, CityDraft, CityNow, CityState, ClosureKind, DawnWishes,
    Monument, Mover, ParkStanding, Playground, PrecinctSpan, RoadClosure, Stretch, Today,
    TrafficSignals,
};
use paint::{FakePictures, Layer, PictureNow, Shape, Shine};
use ports::{Solid, SolidOf, SolidShape, SolidThings};
use rows::picture_names::MONUMENT_FOOTING_RADIUS;
use rows::{PictureSizes, fixture, park_bin, park_seat, park_things, tree_pictures};

const BLOCK: Cell = Cell::ONE;
/// The open ground of the block, large enough for a park's every kind of thing, and the playground on it.
const OPEN: CellRect = CellRect::new(20, 20, 27, 26);
const PLAYGROUND: CellRect = CellRect::new(22, 22, 8, 6);
/// The cities whose parks are walked through, so that each kind of thing stands in one of them.
const SEEDS: std::ops::Range<i64> = 0..8;

/// A city with one block of open ground that is `purpose`, after `carve` has had it.
fn a_block(number: i64, purpose: BlockPurpose, carve: impl FnOnce(&mut BlockLayout)) -> CityDraft {
    let mut draft = city(&[]);
    draft.generated_from(number);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(OPEN);
    carve(&mut layout);
    draft.fill_rect(OPEN, TileType::Park);
    draft.carve_block(BLOCK, layout);
    draft.plan_block(BLOCK, BlockPlan::of(purpose));
    draft
}

/// A park with room for the large playground.
fn park(number: i64) -> CityDraft {
    a_block(number, BlockPurpose::Park, |layout| {
        layout.carve_playground(PLAYGROUND);
    })
}

/// The city's things as a day dresses them.
fn dressed(draft: &CityDraft, table: &FakePictures) -> StreetThings {
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), table);
    things.dress(
        draft.so_far(),
        &CityState::new(),
        &PictureSizes::default(),
        table,
    );
    things
}

/// A table that has every picture the city's things ask for.
fn table_for(draft: &CityDraft) -> FakePictures {
    let mut all = names();
    loop {
        let table = pictures(&all);
        let missing = dressed(draft, &table).missing_pictures().to_vec();
        if missing.is_empty() {
            return table;
        }
        all.extend(missing);
    }
}

fn solids(things: &StreetThings) -> Vec<Solid> {
    let mut found = Vec::new();
    things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut found);
    found
}

fn seen(
    things: &StreetThings,
    draft: &CityDraft,
    table: &FakePictures,
    lamps: f64,
) -> Vec<(String, paint::Drawn)> {
    let now = PictureNow {
        lamps,
        ..PictureNow::default()
    };
    written(things, &TrafficSignals::new(draft.laid()), table, now)
}

fn times(entries: &[(String, paint::Drawn)], name: &str) -> usize {
    entries.iter().filter(|(of, _)| of == name).count()
}

fn the_one<'a>(entries: &'a [(String, paint::Drawn)], name: &str) -> &'a paint::Drawn {
    assert_eq!(times(entries, name), 1, "{name}");
    &entries.iter().find(|(of, _)| of == name).expect("it is").1
}

/// Everything a park has that is drawn: its benches, its other things and its trees.
fn standings(draft: &CityDraft) -> Vec<ParkStanding> {
    let furniture = draft.laid().park_furniture(BLOCK).expect("a park");
    let mut all = furniture.benches().to_vec();
    all.extend(furniture.others());
    all.extend(furniture.trees().to_vec());
    all
}

fn of_a_park(draft: &CityDraft, thing: &str) -> ParkStanding {
    standings(draft)
        .into_iter()
        .find(|standing| standing.thing() == thing)
        .unwrap_or_else(|| panic!("the park has a {thing}"))
}

/// The name of the picture and of the shadow of one thing of a park.
fn names_of(standing: &ParkStanding) -> (String, String) {
    match standing.way() {
        Some(way) if standing.thing() == "bench" => {
            (park_seat::bench_picture(way), park_seat::bench_shadow(way))
        }
        _ if standing.thing() == "bin" => (park_bin::PICTURE.into(), park_bin::SHADOW.into()),
        _ => (
            park_things::picture(standing.thing()),
            park_things::shadow(standing.thing()),
        ),
    }
}

#[test]
fn the_posts_of_a_precinct_shut_its_road_to_her_and_leave_the_sidewalks_open() {
    let mut draft = city(&[]);
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 1,
        from_block: 0,
        to_block: 1,
    });
    let table = sized(
        table_for(&draft),
        &[("props/bollard", Vec2::new(12.0, 24.0))],
    );
    let things = dressed(&draft, &table);
    let map = draft.laid();
    let posts = map.post_positions();
    let radius = 12.0 * 0.4;
    let bodies = solids(&things);
    assert!(!posts.is_empty());
    assert_eq!(bodies.len(), posts.len());
    let ovals: Vec<Rect> = seen(&things, &draft, &table, 0.0)
        .iter()
        .filter(|(name, _)| name == "shadows/oval")
        .map(|(_, one)| laid_on(one))
        .collect();
    for (body, &at) in bodies.iter().zip(&posts) {
        assert_eq!((body.at, body.of), (at, SolidOf::StreetThing));
        assert_eq!(body.shape, SolidShape::Disc(radius));
        // What stops her is the ground its shadow is drawn round.
        for oval in GroundShape::point(radius).shadow_ovals(at) {
            assert!(ovals.contains(&oval), "{at:?}");
        }
    }
    let street = map.lattice().streets(false);
    let from = street.px_of(street.start_of(1) + street.road_start());
    let to = from + street.road_px();
    let her = 2.0 * tuning::PLAYER_BODY_RADIUS;
    let mut alongs: Vec<f64> = posts.iter().map(|post| post.x()).collect();
    alongs.sort_by(f64::total_cmp);
    alongs.dedup();
    assert_eq!(alongs.len(), 2, "a row at each end of the stretch");
    for along in alongs {
        let mut row: Vec<f64> = posts
            .iter()
            .filter(|post| post.x() == along)
            .map(|post| post.y())
            .collect();
        row.sort_by(f64::total_cmp);
        for pair in row.windows(2) {
            assert!(pair[1] - pair[0] - 2.0 * radius < her);
        }
        let (first, last) = (row[0], row[row.len() - 1]);
        assert!(first >= from && last <= to, "none stands on a sidewalk");
        assert!(first - radius - from < her && to - last - radius < her);
    }
}

#[test]
fn planted_trees_street_trees_and_garbage_stop_nobody() {
    let plain = city(&[]);
    let street = plain.laid().street_segments()[0].key();
    let tile = Cell::new(2, 2);
    let street_tree = rows::Fixture::new(
        fixture::Kind::StreetTree,
        plain.laid().grid().middle_of(tile),
        tile,
        street,
        Vec2::new(16.0, 16.0),
    );
    let mut draft = city(&[street_tree]);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(OPEN);
    draft.fill_rect(OPEN, TileType::Park);
    draft.carve_block(BLOCK, layout);
    draft.plan_block(BLOCK, BlockPlan::of(BlockPurpose::Forest));
    let table = table_for(&draft);
    let mut things = dressed(&draft, &table);
    let at = Vec2::new(700.0, 700.0);
    things.lay(
        draft.laid(),
        &[("sack_a", at), ("heap_large_across", at)],
        &table,
    );
    let written = seen(&things, &draft, &table, 0.0);
    let trees = written
        .iter()
        .filter(|(name, one)| name.starts_with("props/tree_") && one.layer == Layer::Entities)
        .count();
    assert!(trees > 1, "the forest and the street have trees");
    assert_eq!(times(&written, "illustrated/garbage/sack_a"), 1);
    // What stops her of a heap is the answer of whoever laid it.
    assert!(solids(&things).is_empty());
}

#[test]
fn a_statue_or_a_fountain_stops_her_on_its_footing_alone() {
    let footing = CellRect::new(25, 25, 2, 2);
    for (kind, name) in [
        (Monument::Statue, "props/statue"),
        (Monument::Fountain, "props/fountain"),
    ] {
        let mut draft = a_block(0, BlockPurpose::QuietSquare, |layout| {
            layout.carve_monument(footing, kind);
        });
        draft.index_posts();
        let table = table_for(&draft);
        let things = dressed(&draft, &table);
        let map = draft.laid();
        let middle = map.grid().rect_of(footing).center();
        assert_eq!(times(&seen(&things, &draft, &table, 0.0), name), 1);
        // The square's own trees stand round it and stop nobody.
        let bodies = solids(&things);
        assert_eq!(bodies.len(), 1, "{name}");
        assert_eq!((bodies[0].at, bodies[0].of), (middle, SolidOf::StreetThing));
        // A disc: the same from whichever side she comes.
        assert_eq!(bodies[0].shape, SolidShape::Disc(MONUMENT_FOOTING_RADIUS));
        let mut covered = GroundShape::point(MONUMENT_FOOTING_RADIUS).tiles_under(
            map.grid(),
            middle,
            Vec2::RIGHT,
        );
        covered.sort_by_key(|tile| (tile.y, tile.x));
        let solid_on_the_map: Vec<Cell> = footing.cells().collect();
        assert_eq!(covered, solid_on_the_map);
        assert!(covered.iter().all(|tile| map.post_tiles().has(tile)));
    }
}

/// So a lane between two things is as wide as `facts::ParkFurniture` leaves it, and a tree is solid at its trunk and
/// round there.
#[test]
fn each_solid_thing_of_a_park_is_solid_on_its_foot_and_round_where_it_is_round() {
    let mut met = Vec::new();
    for number in SEEDS {
        let draft = park(number);
        let things = dressed(&draft, &table_for(&draft));
        let furniture = draft.laid().park_furniture(BLOCK).expect("a park");
        let bodies = solids(&things);
        assert!(bodies.iter().all(|body| body.of == SolidOf::Park));
        // One each, and none for what stops nobody, as a lamp and a sandbox's front plank.
        assert_eq!(bodies.len(), furniture.solids().len(), "park {number}");
        for standing in furniture.solids() {
            let (thing, foot) = (standing.thing(), standing.foot());
            met.push(thing.to_string());
            let body = bodies
                .iter()
                .find(|body| body.at.distance_to(foot.center()) < 0.01)
                .unwrap_or_else(|| panic!("park {number}: the {thing} is not solid"));
            let half = foot.size * 0.5;
            let is_round = matches!(thing, "fountain" | "statue" | "round_bed")
                || park_things::TREES.contains(&thing);
            match &body.shape {
                SolidShape::Outline(corners) if is_round => {
                    // As many corners as the old game's round foot, the first straight to the right.
                    assert_eq!(corners.len(), 16, "{thing}");
                    assert!(corners[0].distance_to(Vec2::new(half.x(), 0.0)) < 0.01);
                    for corner in corners {
                        let (across, down) = (corner.x() / half.x(), corner.y() / half.y());
                        let out = across * across + down * down;
                        assert!((out - 1.0).abs() < 1e-3, "{thing}: {corner:?}");
                    }
                }
                SolidShape::Rectangle(of) if !is_round => {
                    assert!(of.distance_to(half) < 0.01, "{thing}: {of:?}");
                }
                other => panic!("{thing}: {other:?}"),
            }
        }
    }
    for thing in [
        "fountain",
        "statue",
        "round_bed",
        "long_bed",
        "bin",
        "bench",
        "swing",
        "slide",
        "seesaw",
        "sandbox",
    ] {
        assert!(met.iter().any(|one| one == thing), "no {thing} was met");
    }
    assert!(
        met.iter()
            .any(|one| park_things::TREES.contains(&one.as_str()))
    );
}

#[test]
fn every_thing_of_a_park_shows_its_picture_and_casts_one_shadow() {
    for number in SEEDS {
        let draft = park(number);
        let table = table_for(&draft);
        let written = seen(&dressed(&draft, &table), &draft, &table, 0.0);
        let all = standings(&draft);
        for standing in &all {
            let (picture, shadow) = names_of(standing);
            let alike = all.iter().filter(|one| names_of(one).0 == picture).count();
            assert_eq!(times(&written, &picture), alike, "park {number}: {picture}");
            assert_eq!(times(&written, &shadow), alike, "park {number}: {shadow}");
        }
    }
}

#[test]
fn a_seat_somebody_has_is_not_drawn_free_and_stops_as_much_as_before() {
    let draft = park(1);
    let table = table_for(&draft);
    let mut things = dressed(&draft, &table);
    let swing = of_a_park(&draft, "swing");
    let bench = of_a_park(&draft, "bench");
    let (whole, its_shadow) = names_of(&swing);
    let (the_bench, _) = names_of(&bench);
    let free = seen(&things, &draft, &table, 0.0);
    let place = laid_on(the_one(&free, &whole));
    let bodies = solids(&things).len();

    things.seat(&[Playground::seat_at(swing.at()), bench.at()]);
    let taken = seen(&things, &draft, &table, 0.0);
    assert_eq!(times(&taken, &whole) + times(&taken, &its_shadow), 0);
    assert_eq!(
        laid_on(the_one(&taken, park_things::SWINGS_TAKEN)),
        place,
        "where the swings stand"
    );
    assert_eq!(times(&taken, park_things::SWINGS_TAKEN_SHADOW), 1);
    assert_eq!(times(&taken, &the_bench), times(&free, &the_bench) - 1);
    assert_eq!(solids(&things).len(), bodies);

    things.seat(&[]);
    let again = seen(&things, &draft, &table, 0.0);
    assert_eq!(laid_on(the_one(&again, &whole)), place);
    assert_eq!(times(&again, park_things::SWINGS_TAKEN), 0);
    assert_eq!(times(&again, &the_bench), times(&free, &the_bench));
}

#[test]
fn whoever_plays_in_the_sandbox_is_between_the_box_and_its_front_plank() {
    let draft = park(1);
    let table = table_for(&draft);
    let written = seen(&dressed(&draft, &table), &draft, &table, 0.0);
    let furniture = draft.laid().park_furniture(BLOCK).expect("a park");
    let children = furniture.playground().expect("it has one").children();
    let the_box = the_one(&written, &park_things::picture("sandbox"));
    let plank = the_one(&written, &park_things::picture("sandbox_front"));
    assert!(!children.is_empty());
    // The box sorts at the far edge of its foot and the plank at the near one, 32.1 px from the middle.
    let at = of_a_park(&draft, "sandbox").at();
    assert!((the_box.feet - (at.y() - 32.1)).abs() < 0.01);
    assert!((plank.feet - (at.y() + 32.1)).abs() < 0.01);
    for child in children {
        assert!(the_box.feet < child.at().y() && child.at().y() < plank.feet);
    }
    assert_eq!(laid_on(the_box).position, laid_on(plank).position);
    assert_eq!(times(&written, &park_things::shadow("sandbox_front")), 0);
}

#[test]
fn a_parks_lamp_shines_as_strong_as_it_is_told_and_stops_nobody() {
    let draft = park(1);
    let glass_size = park_things::drawn("park_lamp").size;
    let [dark, lit, glass] =
        ["park_lamp", "park_lamp_lit", "park_lamp_glass"].map(park_things::picture);
    let table = sized(
        table_for(&draft),
        &[(&dark, glass_size), (&lit, glass_size)],
    );
    let things = dressed(&draft, &table);
    let lamp = of_a_park(&draft, "park_lamp");
    let lamps = standings(&draft)
        .iter()
        .filter(|one| one.thing() == "park_lamp")
        .count();
    assert!(solids(&things).iter().all(|body| body.at != lamp.at()));

    let out = seen(&things, &draft, &table, 0.0);
    assert_eq!(times(&out, &dark), lamps);
    assert_eq!(times(&out, &lit) + times(&out, &glass), 0);
    assert_eq!(times(&out, "props/street_lamp_light"), 0);

    let on = seen(&things, &draft, &table, 0.5);
    assert_eq!(times(&on, &dark), 0);
    assert_eq!(times(&on, &lit), lamps);
    assert_eq!(times(&on, &glass), lamps);
    let of_it = |name: &str| {
        on.iter()
            .filter(|(of, _)| of == name)
            .map(|(_, one)| one.clone())
            .min_by(|a, b| {
                let off = |one: &paint::Drawn| laid_on(one).center().distance_to(lamp.at());
                off(a).total_cmp(&off(b))
            })
            .expect("drawn")
    };
    assert_eq!(laid_on(&of_it(&glass)), laid_on(&of_it(&lit)));
    assert_eq!(of_it(&glass).shine, Shine::InItsOwnColor);
    let pool = of_it("props/street_lamp_light");
    assert!(laid_on(&pool).center().distance_to(lamp.at()) < 1.0);
    assert_eq!(pool.tint, Color::WHITE.faded_to(0.5));
    assert_eq!(pool.shine, Shine::Light);
}

/// A table that has the park's pictures at sizes of their own, so that each part of a thing reaches further than the
/// rest on some side: a taken seat's picture and shadow, the lamp's pool and its glass.
fn with_parts_that_stick_out(draft: &CityDraft) -> FakePictures {
    let bench = of_a_park(draft, "bench");
    let way = bench.way().expect("a bench faces somewhere");
    let lamp_glass = park_things::picture("park_lamp_glass");
    let lit = park_things::picture("park_lamp_lit");
    let dark = park_things::picture("park_lamp");
    let swing = park_things::shadow("swing");
    sized(
        table_for(draft),
        &[
            (park_things::SWINGS_TAKEN, Vec2::new(300.0, 30.0)),
            (park_things::SWINGS_TAKEN_SHADOW, Vec2::new(30.0, 300.0)),
            (&swing, Vec2::new(200.0, 10.0)),
            (&park_seat::bench_picture(way), Vec2::new(90.0, 40.0)),
            (&park_seat::bench_shadow(way), Vec2::new(10.0, 120.0)),
            (&dark, Vec2::new(1.0, 1.0)),
            (&lit, Vec2::new(1.0, 1.0)),
            (&lamp_glass, Vec2::new(1.0, 1.0)),
            ("props/street_lamp_light", Vec2::new(200.0, 100.0)),
        ],
    )
}

#[test]
fn everything_of_a_day_is_written_while_any_side_of_it_is_in_view() {
    let footing = CellRect::new(25, 25, 2, 2);
    let mut square = a_block(0, BlockPurpose::QuietSquare, |layout| {
        layout.carve_monument(footing, Monument::Statue);
    });
    square.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 1,
        from_block: 0,
        to_block: 1,
    });
    square.index_posts();
    let signals = TrafficSignals::new(square.laid());
    let table = table_for(&square);
    let mut things = StreetThings::new(square.laid(), &signals, &tree_sizes(), &table);
    things.dress(square.so_far(), &CityState::new(), &tree_sizes(), &table);
    let now = PictureNow::default();
    assert!(kept_to_each_side(&things, &signals, &table, now) > 10);
    left_out_just_beyond(&things, &signals, &table, now);

    let draft = park(1);
    let table = with_parts_that_stick_out(&draft);
    let signals = TrafficSignals::new(draft.laid());
    let mut things = StreetThings::new(draft.laid(), &signals, &tree_sizes(), &table);
    things.dress(draft.so_far(), &CityState::new(), &tree_sizes(), &table);
    let swing = Playground::seat_at(of_a_park(&draft, "swing").at());
    let bench = of_a_park(&draft, "bench").at();
    // With a small pool the lamp's glass reaches furthest.
    let small = sized(
        table.clone(),
        &[("props/street_lamp_light", Vec2::new(2.0, 2.0))],
    );
    let mut lit_only = StreetThings::new(draft.laid(), &signals, &tree_sizes(), &small);
    lit_only.dress(draft.so_far(), &CityState::new(), &tree_sizes(), &small);
    let now = PictureNow {
        lamps: 1.0,
        ..PictureNow::default()
    };
    assert!(kept_to_each_side(&lit_only, &signals, &small, now) > 10);
    let lamp = of_a_park(&draft, "park_lamp");
    let glass = seen(&lit_only, &draft, &small, 1.0);
    let glass = glass
        .iter()
        .find(|(name, _)| *name == park_things::picture("park_lamp_glass"))
        .expect("lit");
    assert_eq!(
        (glass.1.layer, glass.1.feet),
        (Layer::Entities, lamp.at().y())
    );
    for seats in [vec![], vec![swing, bench]] {
        things.seat(&seats);
        for lamps in [0.0, 1.0] {
            let now = PictureNow {
                lamps,
                ..PictureNow::default()
            };
            assert!(kept_to_each_side(&things, &signals, &table, now) > 10);
        }
    }
}

#[test]
fn what_is_outside_a_view_by_no_more_than_an_edge_is_not_written() {
    let draft = park(1);
    let table = table_for(&draft);
    let signals = TrafficSignals::new(draft.laid());
    let things = dressed(&draft, &table);
    let now = PictureNow {
        lamps: 1.0,
        ..PictureNow::default()
    };
    left_out_just_beyond(&things, &signals, &table, now);
}

/// The place, the picture and the shadow of each thing of a park: its ground point stands on the thing's place.
#[test]
fn each_thing_of_a_park_stands_with_its_ground_point_on_its_place() {
    for number in SEEDS {
        let draft = park(number);
        let table = table_for(&draft);
        let written = seen(&dressed(&draft, &table), &draft, &table, 0.0);
        for standing in standings(&draft) {
            let at = standing.at();
            let (picture, shadow) = names_of(&standing);
            let (ground, shadow_ground) = match (standing.thing(), standing.way()) {
                ("bench", Some(_)) => (park_seat::BENCH_GROUND, park_seat::BENCH_SHADOW_GROUND),
                ("bin", _) => (park_bin::GROUND, park_bin::SHADOW_GROUND),
                _ => (
                    park_things::ground(&picture),
                    park_things::shadow_ground(&shadow),
                ),
            };
            for (name, corner) in [(picture, at - ground), (shadow, at - shadow_ground)] {
                assert!(
                    written
                        .iter()
                        .any(|(of, one)| *of == name
                            && laid_on(one).position.distance_to(corner) < 0.01),
                    "park {number}: {name} at {corner:?}"
                );
            }
        }
        let sandbox = of_a_park(&draft, "sandbox").at();
        let plank = park_things::picture("sandbox_front");
        let plank_at = sandbox - park_things::ground(&plank);
        assert!(
            laid_on(the_one(&written, &plank))
                .position
                .distance_to(plank_at)
                < 0.01
        );
    }
}

#[test]
fn a_statue_and_a_fountain_stand_with_their_bottom_edge_two_px_below_their_footing() {
    let footing = CellRect::new(25, 25, 2, 2);
    for (kind, name) in [
        (Monument::Statue, "props/statue"),
        (Monument::Fountain, "props/fountain"),
    ] {
        let draft = a_block(0, BlockPurpose::QuietSquare, |layout| {
            layout.carve_monument(footing, kind);
        });
        let table = table_for(&draft);
        let things = dressed(&draft, &table);
        let written = seen(&things, &draft, &table, 0.0);
        let middle = draft.laid().grid().rect_of(footing).center();
        let on = laid_on(the_one(&written, name));
        assert!((on.center().x() - middle.x()).abs() < 0.01);
        assert!((on.end().y() - (middle.y() + MONUMENT_FOOTING_RADIUS + 2.0)).abs() < 0.01);
    }
}

#[test]
fn a_window_parts_a_sandbox_between_the_box_and_its_plank() {
    let draft = park(1);
    let table = table_for(&draft);
    let at = of_a_park(&draft, "sandbox").at();
    let grid = draft.laid().grid();
    // Each is asked where it sorts: the box at its far edge, the plank at its near one, 32.1 px from the middle.
    let box_row = grid.tile_at(Vec2::new(at.x(), at.y() - 32.1)).y;
    let plank_row = grid.tile_at(Vec2::new(at.x(), at.y() + 32.1)).y;
    assert!(box_row < plank_row);
    let far = (CellRect::new(0, 0, 100, box_row + 1), (1, 0));
    let near = (CellRect::new(0, plank_row, 100, 100), (0, 1));
    for (window, (boxes, planks)) in [far, near] {
        let mut cut = park(1);
        show_only(&mut cut, window);
        let things = dressed(&cut, &table);
        let written = seen(&things, &cut, &table, 0.0);
        assert_eq!(times(&written, &park_things::picture("sandbox")), boxes);
        assert_eq!(
            times(&written, &park_things::picture("sandbox_front")),
            planks
        );
        // What is not stood stops nobody.
        let middle = of_a_park(&draft, "sandbox").foot().center();
        let solid = solids(&things)
            .iter()
            .filter(|body| body.at.distance_to(middle) < 0.01)
            .count();
        assert_eq!(solid, boxes);
    }
}

/// Everything of a day, outside the window an authored scene shows, is not stood; a scene that shows a whole city's
/// window is asked, and no other.
#[test]
fn what_is_outside_a_scenes_window_is_neither_drawn_nor_solid() {
    let footing = CellRect::new(25, 25, 2, 2);
    let make = || {
        let mut draft = a_block(0, BlockPurpose::QuietSquare, |layout| {
            layout.carve_monument(footing, Monument::Statue);
        });
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 1,
            from_block: 0,
            to_block: 1,
        });
        draft.index_posts();
        draft
    };
    let whole = make();
    let table = table_for(&whole);
    let all = seen(&dressed(&whole, &table), &whole, &table, 0.0);
    let trees = |entries: &[(String, paint::Drawn)]| {
        entries
            .iter()
            .filter(|(name, one)| name.starts_with("props/tree_") && one.layer == Layer::Entities)
            .count()
    };
    assert!(trees(&all) > 0 && times(&all, "props/statue") == 1);
    assert!(times(&all, "props/bollard") > 0);

    let mut shut = make();
    show_only(&mut shut, CellRect::new(0, 0, 1, 1));
    let things = dressed(&shut, &table);
    let none = seen(&things, &shut, &table, 0.0);
    assert_eq!(trees(&none), 0);
    assert_eq!(
        times(&none, "props/statue") + times(&none, "props/bollard"),
        0
    );
    assert!(solids(&things).is_empty());

    // A stretch of its own is no window on a city: its window says nothing.
    let mut own = make();
    own.lay_a_scene(AuthoredScene {
        window: CellRect::new(0, 0, 1, 1),
        has_exterior: false,
        ..AuthoredScene::default()
    });
    assert_eq!(
        trees(&seen(&dressed(&own, &table), &own, &table, 0.0)),
        trees(&all)
    );

    // A park's things outside the window are not stood either, nor does a chaser come round one of them.
    let mut shut = park(1);
    show_only(&mut shut, CellRect::new(0, 0, 1, 1));
    let table = table_for(&park(1));
    let things = dressed(&shut, &table);
    assert!(
        seen(&things, &shut, &table, 0.0)
            .iter()
            .all(|(name, _)| name.starts_with("illustrated/street-fixtures")
                || name.starts_with("illustrated/long-shadows"))
    );
    assert!(solids(&things).is_empty());
    let mut today = Today::new(shut.laid());
    things.record_the_monuments(&mut today);
    assert!(today.blocked().todays_body_tiles().is_empty());
}

fn record(text: &str) -> Json {
    Json::parse(text).expect("JSON")
}

/// A scene's stretch over these tiles, with these things listed on it.
fn a_stretch(tiles: &[(CellRect, TileType)], props: &[String]) -> AuthoredScene {
    let mut stretch = Stretch::default();
    for (rect, kind) in tiles {
        for tile in rect.cells() {
            stretch.tiles.insert(tile, *kind);
        }
    }
    stretch.props = props.iter().map(|text| record(text)).collect();
    AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    }
}

/// A stretch shows what its recipe lists and nothing the day would put there: no trees of the lot, no posts.
#[test]
fn a_stretch_stands_what_it_lists_where_it_is_on_the_stretch() {
    let listed =
        |kind: &str, x: f64, more: &str| format!(r#"{{"kind": "{kind}", "at": [{x}, 100]{more}}}"#);
    let props = [
        listed("tree", 100.0, r#", "variant": 5, "scale": 1.5"#),
        listed("tree", 200.0, ""),
        listed("street_tree", 300.0, r#", "variant": 2, "scale": 3.0"#),
        listed("bollard", 400.0, ""),
        listed("statue", 500.0, ""),
        listed("fountain", 600.0, ""),
        listed("sack", 700.0, ""),
        listed("tree", 5000.0, ""),
        r#"{"kind": "tree"}"#.to_string(),
        r#"{"kind": "tree", "at": [800]}"#.to_string(),
    ];
    let mut draft = a_block(0, BlockPurpose::Forest, |_| {});
    draft.lay_a_scene(a_stretch(
        &[(CellRect::new(0, 0, 30, 8), TileType::Road)],
        &props,
    ));
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 1,
        from_block: 0,
        to_block: 1,
    });
    draft.index_posts();
    let signals = TrafficSignals::new(draft.laid());
    let table = table_for(&draft);
    let mut things = StreetThings::new(draft.laid(), &signals, &tree_sizes(), &table);
    things.dress(draft.so_far(), &CityState::new(), &tree_sizes(), &table);
    let written: Vec<(String, paint::Drawn)> = seen(&things, &draft, &table, 0.0)
        .into_iter()
        .filter(|(_, one)| one.layer == Layer::Entities)
        .filter(|(name, _)| name.starts_with("props/"))
        .collect();
    let stood: Vec<(&str, Rect)> = written
        .iter()
        .map(|(name, one)| (name.as_str(), laid_on(one)))
        .collect();
    let standing =
        |x: f64, wide: f64, high: f64| Rect::new(x - wide * 0.5, 100.0 - high, wide, high);
    assert_eq!(
        stood,
        [
            // Variant 5 is the second picture, at one and a half times its own size.
            ("props/tree_b", standing(100.0, 75.0, 120.0)),
            ("props/tree_a", standing(200.0, 40.0, 60.0)),
            // A street tree is its picture's own size.
            ("props/tree_a", standing(300.0, 40.0, 60.0)),
            ("props/bollard", standing(400.0, 10.0, 20.0)),
            ("props/statue", Rect::new(495.0, 108.0, 10.0, 20.0)),
            ("props/fountain", Rect::new(595.0, 108.0, 10.0, 20.0)),
        ]
    );
    // Each tree casts the ovals of its size, and nothing but a tree faces another way.
    let ovals: Vec<Rect> = seen(&things, &draft, &table, 0.0)
        .iter()
        .filter(|(name, _)| name == "shadows/oval")
        .map(|(_, one)| laid_on(one))
        .collect();
    let at = |x: f64| Vec2::new(x, 100.0);
    for (x, shape) in [
        (100.0, tree_pictures::shape(&tree_sizes(), 5, 1.5)),
        (200.0, tree_pictures::shape(&tree_sizes(), 0, 1.0)),
        (300.0, tree_pictures::street_tree_shape(&tree_sizes(), 2)),
    ] {
        for oval in shape.shadow_ovals(at(x)) {
            assert!(ovals.contains(&oval), "{x}");
        }
    }
    for (name, one) in &written {
        if let Shape::Picture { turn, .. } = one.what {
            assert!(
                name.starts_with("props/tree_") || !turn.is_mirrored,
                "{name}"
            );
        }
    }
    // The post, the statue and the fountain are solid.
    assert_eq!(solids(&things).len(), 3);
}

/// Which way a tree faces comes from its variant: two of every four are mirrored.
#[test]
fn two_of_every_four_variants_of_a_tree_face_the_other_way() {
    let variants = [0, 1, 2, 3, 4, 5, 6, 7, -1, -2, -3, -5];
    let props: Vec<String> = variants
        .iter()
        .enumerate()
        .map(|(place, variant)| {
            let x = 40 * (place + 1);
            format!(r#"{{"kind": "tree", "at": [{x}, 100], "variant": {variant}}}"#)
        })
        .collect();
    let mut draft = city(&[]);
    draft.lay_a_scene(a_stretch(
        &[(CellRect::new(0, 0, 30, 8), TileType::Road)],
        &props,
    ));
    let table = table_for(&draft);
    let things = dressed(&draft, &table);
    let mirrored: Vec<bool> = seen(&things, &draft, &table, 0.0)
        .iter()
        .filter_map(|(name, one)| match one.what {
            Shape::Picture { turn, .. } if name.starts_with("props/tree_") => {
                Some(turn.is_mirrored)
            }
            _ => None,
        })
        .collect();
    let wanted = [
        true, true, false, false, true, true, false, false, true, false, false, true,
    ];
    assert_eq!(mirrored, wanted);
}

#[test]
fn a_stretch_has_its_playground_only_where_its_own_ground_is_one() {
    let draft = park(1);
    let table = table_for(&draft);
    let swing = draft.laid().swing_position(BLOCK);
    let swing_tile = draft.laid().grid().tile_at(swing);
    let pieces = draft
        .laid()
        .park_furniture(BLOCK)
        .expect("a park")
        .pieces()
        .to_vec();
    assert!(!pieces.is_empty());
    for (ground, stood) in [(TileType::Playground, pieces.len()), (TileType::Park, 0)] {
        let mut scene = park(1);
        scene.lay_a_scene(a_stretch(
            &[
                (CellRect::new(0, 0, 100, 100), TileType::Park),
                (CellRect::new(swing_tile.x, swing_tile.y, 1, 1), ground),
            ],
            &[],
        ));
        let things = dressed(&scene, &table);
        let written = seen(&things, &scene, &table, 0.0);
        let of_the_playground: Vec<&ParkStanding> = pieces.iter().collect();
        let drawn = of_the_playground
            .iter()
            .filter(|piece| times(&written, &names_of(piece).0) > 0)
            .count();
        assert_eq!(drawn, stood, "{ground:?}");
        // Nothing else of the park is: no bench and no tree of the day's.
        let (bench, _) = names_of(&of_a_park(&draft, "bench"));
        assert_eq!(times(&written, &bench), 0);
        let bodies = solids(&things).len();
        assert_eq!(bodies == 0, stood == 0);
    }
}

/// The park this run fences keeps only the trees clear of the fence.
#[test]
fn a_fenced_park_loses_the_trees_on_the_line_of_its_fence() {
    let lost: Vec<usize> = SEEDS
        .map(|number| {
            let draft = park(number);
            let map = draft.laid();
            assert_eq!(map.calm_area_rect(BLOCK), OPEN);
            let mut today = Today::new(map);
            let wishes = DawnWishes {
                fenced: Some((BLOCK, 3)),
                act: 3,
                day: 9,
                ..DawnWishes::default()
            };
            today.repaint(map, &CityState::new(), &wishes, &mut RunTrace::new());
            assert_eq!(today.fenced_park_block(), Some(BLOCK));
            let table = table_for(&draft);
            let signals = TrafficSignals::new(map);
            let count = |today: &Today| {
                let mut things = StreetThings::new(map, &signals, &tree_sizes(), &table);
                let now = CityNow { map, today };
                things.dress(now, &CityState::new(), &tree_sizes(), &table);
                let furniture = map.park_furniture(BLOCK).expect("a park");
                let names: Vec<String> = furniture
                    .trees()
                    .iter()
                    .map(|tree| names_of(tree).0)
                    .collect();
                seen(&things, &draft, &table, 0.0)
                    .iter()
                    .filter(|(name, _)| names.contains(name))
                    .count()
            };
            let furniture = map.park_furniture(BLOCK).expect("a park");
            let kept = furniture.trees_within_a_fence(tuning::CLOSURE_BARRIER_DEPTH);
            assert_eq!(count(&today), kept.len(), "park {number}");
            count(&Today::new(map)) - count(&today)
        })
        .collect();
    assert!(
        lost.iter().any(|&lost| lost > 0),
        "no seed has a tree by the fence"
    );
}

#[test]
fn only_a_park_has_its_furniture_and_only_open_ground_is_dressed() {
    let table = table_for(&park(1));
    let things = dressed(
        &a_block(1, BlockPurpose::Forest, |layout| {
            layout.carve_playground(PLAYGROUND);
        }),
        &table,
    );
    assert!(solids(&things).is_empty());
    // A lot with a purpose and no open ground: a monument carved into it stands nowhere.
    let mut built = city(&[]);
    let mut layout = BlockLayout::new();
    layout.carve_monument(CellRect::new(25, 25, 2, 2), Monument::Statue);
    built.carve_block(BLOCK, layout);
    built.plan_block(BLOCK, BlockPlan::of(BlockPurpose::QuietSquare));
    let mut with_the_statue = table.clone();
    with_the_statue
        .0
        .push(("props/statue".to_string(), Vec2::new(10.0, 20.0)));
    let things = dressed(&built, &with_the_statue);
    let written = seen(&things, &built, &with_the_statue, 0.0);
    assert_eq!(times(&written, "props/statue"), 0);
    assert!(solids(&things).is_empty());
}

/// Whoever chases her comes round the fountain, the statue and the slide, once, however often the day's record is asked.
#[test]
fn what_stops_a_chaser_is_on_the_record_once() {
    for number in SEEDS {
        let draft = park(number);
        let map = draft.laid();
        let things = dressed(&draft, &table_for(&draft));
        let furniture = map.park_furniture(BLOCK).expect("a park");
        let mut wanted: Vec<Cell> = furniture
            .solids()
            .iter()
            .filter(|thing| thing.stops_a_chaser())
            .flat_map(|thing| thing.tiles_under(map.grid()))
            .collect();
        wanted.sort_by_key(|tile| (tile.y, tile.x));
        wanted.dedup();
        assert!(!wanted.is_empty(), "park {number}");
        let mut today = Today::new(map);
        things.record_the_monuments(&mut today);
        things.record_the_monuments(&mut today);
        let mut found: Vec<Cell> = today
            .blocked()
            .todays_body_tiles()
            .keys()
            .copied()
            .collect();
        found.sort_by_key(|tile| (tile.y, tile.x));
        assert_eq!(found, wanted);
        // It stays when a figure is put down there.
        for &tile in &wanted {
            assert!(today.blocked().blocks(tile, Mover::BODIES_THAT_STAY));
        }
        for (&tile, &count) in today.blocked().todays_body_tiles().iter() {
            let alone = furniture
                .solids()
                .iter()
                .filter(|thing| thing.stops_a_chaser())
                .filter(|thing| thing.tiles_under(map.grid()).contains(&tile))
                .count();
            assert_eq!(count, alone as i64, "park {number}: {tile:?}");
        }
    }
}

/// One `StreetThings` lives as long as its city: on the next day nothing of the day before is left, neither drawn nor
/// solid nor on a chaser's record, and a tree that had fallen stands again.
#[test]
fn a_second_day_leaves_nothing_of_the_first() {
    let plain = city(&[]);
    let tile = Cell::new(2, 2);
    let tree = rows::Fixture::new(
        fixture::Kind::StreetTree,
        plain.laid().grid().middle_of(tile),
        tile,
        plain.laid().street_segments()[0].key(),
        Vec2::new(16.0, 16.0),
    );
    let mut draft = city(&[tree]);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(OPEN);
    layout.carve_playground(PLAYGROUND);
    draft.generated_from(1);
    draft.fill_rect(OPEN, TileType::Park);
    draft.carve_block(BLOCK, layout);
    draft.plan_block(
        BLOCK,
        BlockPlan::of(BlockPurpose::Park).then(
            BlockPurpose::Requisitioned,
            2,
            BlockCause::Scheduled,
        ),
    );
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let street = map.street_segments()[0];
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, street);
    let mut all = table_for(&draft).0;
    for name in [
        "illustrated/garbage/litter_cup",
        "illustrated/garbage/sack_a",
    ] {
        all.push((name.to_string(), Vec2::new(10.0, 20.0)));
    }
    let filling = rows::street_filling::barrier(closure.barrier_runs_across(), true);
    all.push((filling.picture(), Vec2::new(10.0, 20.0)));
    let other = rows::street_filling::barrier(closure.barrier_runs_across(), false);
    all.push((other.picture(), Vec2::new(10.0, 20.0)));
    let table = FakePictures(all);

    let mut state = CityState::new();
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.dress(draft.so_far(), &state, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    things.lay(
        map,
        &[
            ("illustrated/garbage/litter_cup", Vec2::new(40.0, 40.0)),
            ("sack_a", Vec2::new(70.0, 70.0)),
        ],
        &table,
    );
    let mut today = Today::new(map);
    today.set_closure_tree_pits(&[tile]);
    things.refresh_street_trees(&today);
    let first = seen(&things, &draft, &table, 0.0);
    assert_eq!(times(&first, "props/tree_pit"), 0, "fallen");
    let mut record = Today::new(map);
    things.record_the_monuments(&mut record);
    assert!(!record.blocked().todays_body_tiles().is_empty());

    // Shutting the streets again keeps the day's own bodies and no others.
    let of_the_day = dressed(&draft, &table);
    things.close_streets(map, &[], &[], &[], &table);
    assert_eq!(solids(&things).len(), solids(&of_the_day).len());
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    assert!(!things.ground_shut_off().is_empty());

    // The next morning the park is requisitioned.
    state.begin_day(map.plans_by_block(), 2, &mut RunTrace::new());
    things.dress(draft.so_far(), &state, &PictureSizes::default(), &table);
    things.refresh_street_trees(&Today::new(map));
    let mut new = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    new.dress(draft.so_far(), &state, &PictureSizes::default(), &table);
    let second = seen(&things, &draft, &table, 0.0);
    assert_eq!(second, seen(&new, &draft, &table, 0.0));
    assert_eq!(times(&second, "props/tree_pit"), 1);
    assert!(solids(&things).is_empty() && solids(&new).is_empty());
    assert!(things.ground_shut_off().is_empty());
    let mut record = Today::new(map);
    things.record_the_monuments(&mut record);
    assert!(record.blocked().todays_body_tiles().is_empty());
}

/// Every tree a lot is planted with stands, where it was planted and at its size.
#[test]
fn a_day_stands_every_tree_the_lot_is_planted_with() {
    let draft = a_block(2, BlockPurpose::Forest, |_| {});
    let table = table_for(&draft);
    let signals = TrafficSignals::new(draft.laid());
    let mut things = StreetThings::new(draft.laid(), &signals, &tree_sizes(), &table);
    things.dress(draft.so_far(), &CityState::new(), &tree_sizes(), &table);
    let stood: Vec<Rect> = seen(&things, &draft, &table, 0.0)
        .iter()
        .filter(|(name, one)| name.starts_with("props/tree_") && one.layer == Layer::Entities)
        .map(|(_, one)| laid_on(one))
        .collect();
    let trees = planted(draft.so_far(), BLOCK, BlockPurpose::Forest, &tree_sizes());
    assert!(trees.len() > 10);
    let wanted: Vec<Rect> = trees
        .iter()
        .map(|tree| {
            let size = tree_pictures::drawn_size(&tree_sizes(), tree.variant, tree.scale);
            Rect::at(tree.at - Vec2::new(size.x() * 0.5, size.y()), size)
        })
        .collect();
    assert_eq!(stood, wanted);
}
