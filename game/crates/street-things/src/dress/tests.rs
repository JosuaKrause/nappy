//! What a day puts on the pavements and in the parks: the posts, the monuments, and what stands in a park, on a
//! hand-drawn city. Where a park's things stand, and that her way stays free between them, are `facts::ParkFurniture`'s;
//! here each is drawn and made solid where that answer has it. Walking past them is the root's, where her slide is.

use crate::StreetThings;
use crate::tests::{city, laid_on, names, pictures, sized, written};
use base::{BlockPurpose, Cell, CellRect, Color, GroundShape, Rect, Vec2, tuning};
use facts::{
    BlockLayout, BlockPlan, CityDraft, CityState, Monument, ParkStanding, Playground, PrecinctSpan,
    TrafficSignals,
};
use paint::{FakePictures, Layer, PictureNow, Shine};
use ports::{Solid, SolidShape, SolidThings};
use rows::picture_names::MONUMENT_FOOTING_RADIUS;
use rows::{PictureSizes, fixture, park_bin, park_seat, park_things};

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
    draft.fill_rect(OPEN, base::TileType::Park);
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
        assert_eq!(body.at, at);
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
    draft.fill_rect(OPEN, base::TileType::Park);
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
        assert_eq!(bodies[0].at, middle);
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
                    assert!(corners.len() >= 8, "{thing}");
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
