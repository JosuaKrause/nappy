//! The city of the places' tests, drawn with pictures as large as the game's own, since where a piece of a way out
//! lies follows from its size.

use super::{EdgeLook, PICTURES};
use crate::Edge;
use base::{Cell, CitySizes, Rect, StreetLattice, StreetSizes, Vec2, palette, tuning};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, PictureNow, Pictures, Shape, Shine};
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX, ROOF_PX};

const WORLD: Vec2 = Vec2::new(2048.0, 1000.0);
/// The main road's middle.
const SPINE: f64 = 608.0;

fn edge() -> Edge {
    let street = StreetSizes::new(64, 64, 2, 2);
    let sizes = CitySizes::new(
        Cell::new(10, 10),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        1,
        0,
    );
    Edge::new(&StreetLattice::new(&sizes, None), 1, WORLD)
}

fn size_of(name: &str) -> Vec2 {
    let (width, height) = match name.rsplit('/').next().expect("a name") {
        "bridge_cables" => (24.0, 474.0),
        "bridge_deck" => (200.0, 256.0),
        "bridge_glow_east" | "bridge_glow_west" => (62.0, 160.0),
        "bridge_landing_east" | "bridge_landing_west" => (62.0, 160.0),
        "bridge_shadow" => (139.0, 509.0),
        "bridge_sign" => (256.0, 60.0),
        "bridge_tower" => (256.0, 291.0),
        "quay_lantern" | "quay_lantern_glass" => (32.0, 88.0),
        "quay_rail" => (64.0, 28.0),
        "tunnel_dark" | "tunnel_dark_off" | "tunnel_inside" | "tunnel_lamps"
        | "tunnel_lamps_off" => (168.0, 92.0),
        "tunnel_east" | "tunnel_west" => (170.0, 394.0),
        "tunnel_feet" => (300.0, 60.0),
        "tunnel_glow_east" | "tunnel_glow_west" => (100.0, 100.0),
        "tunnel_over" => (300.0, 334.0),
        "street_lamp_light" => (96.0, 64.0),
        other => panic!("no size for {other}"),
    };
    Vec2::new(width, height)
}

fn pictures() -> FakePictures {
    FakePictures(
        PICTURES
            .iter()
            .map(|(name, _)| ((*name).to_string(), size_of(name)))
            .collect(),
    )
}

/// Everything of the edge, with this much of the day's light on the lamps and this power.
fn drawn(lamps: f64, is_powered: bool, view: Rect) -> (Vec<Drawn>, FakePictures) {
    let pictures = pictures();
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        lamps,
        is_powered,
        ..PictureNow::default()
    });
    EdgeLook::new(&pictures).draw(&edge(), 1.0, &pictures, &mut list);
    (list.drawn().to_vec(), pictures)
}

const EVERYWHERE: Rect = Rect::new(-1.0e5, -1.0e5, 2.0e5, 2.0e5);

fn name_of(drawn: &Drawn, pictures: &FakePictures) -> String {
    let (Shape::Picture { picture, .. } | Shape::Part { picture, .. }) = drawn.what else {
        panic!("a picture: {:?}", drawn.what);
    };
    let name = pictures.name(picture);
    name.rsplit('/').next().expect("a name").to_string()
}

fn on(drawn: &Drawn) -> Rect {
    match drawn.what {
        Shape::Picture { on, .. } | Shape::Part { on, .. } => on,
        _ => panic!("a picture: {:?}", drawn.what),
    }
}

/// The names drawn on a layer, in the order they are drawn in.
fn on_layer(list: &[Drawn], layer: Layer, pictures: &FakePictures) -> Vec<String> {
    list.iter()
        .filter(|drawn| drawn.layer == layer)
        .map(|drawn| name_of(drawn, pictures))
        .collect()
}

fn count(list: &[Drawn], name: &str, pictures: &FakePictures) -> usize {
    list.iter()
        .filter(|drawn| name_of(drawn, pictures) == name)
        .count()
}

/// The dark and the front over the arch and the towers and cables lie over the entities; the deck, its shadow and the
/// road inside are ground; the foot of the front and the stone the bridge comes ashore on stand among the walkers.
#[test]
fn each_piece_of_a_way_out_is_on_its_side_of_a_car() {
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    let over = on_layer(&list, Layer::Overhangs, &pictures);
    assert_eq!(
        over[..3],
        ["tunnel_dark", "tunnel_over", "tunnel_lamps"].map(String::from),
        "{over:?}"
    );
    assert!(
        over[3..].iter().all(|name| name.starts_with("bridge_")),
        "{over:?}"
    );
    let ground = on_layer(&list, Layer::Buildings, &pictures);
    assert_eq!(ground[0], "tunnel_inside");
    assert!(
        ground[1..]
            .iter()
            .all(|name| name == "bridge_shadow" || name == "bridge_deck"),
        "{ground:?}"
    );
    let standing = on_layer(&list, Layer::Entities, &pictures);
    for name in [
        "tunnel_west",
        "tunnel_east",
        "tunnel_feet",
        "bridge_landing_west",
        "bridge_landing_east",
        "quay_rail",
        "quay_lantern",
    ] {
        assert!(standing.iter().any(|here| here == name), "{name}");
    }
    assert!(list.iter().all(|one| one.layer < Layer::Warning));
}

/// Her walk in the escape ends at the deck's end, and the view reaches on past her by half its height and more.
#[test]
fn the_bridge_goes_on_past_the_last_picture_she_has_of_it() {
    let last_seen = WORLD.y()
        + BRIDGE_DECK_PX
        + tuning::VIEW_HALF_EXTENT.y()
        + tuning::CAMERA_LOOK_AHEAD
        + tuning::CAMERA_LEAD_GROWS_DOWN
        + tuning::VIEW_SHAKE_PX;
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    for layer in [Layer::Buildings, Layer::Overhangs] {
        let end = list
            .iter()
            .filter(|one| one.layer == layer && name_of(one, &pictures).starts_with("bridge_"))
            .map(|one| on(one).end().y())
            .fold(0.0, f64::max);
        assert!(end >= last_seen, "{layer:?} ends at {end}, not {last_seen}");
    }
    // Nor is it let go of while its far end is all the view shows.
    let far_end = Rect::new(SPINE - 50.0, last_seen - 100.0, 100.0, 100.0);
    let (list, pictures) = drawn(0.0, true, far_end);
    for name in ["bridge_deck", "bridge_tower", "bridge_cables"] {
        assert!(count(&list, name, &pictures) > 0, "{name}");
    }
}

/// The towers and the cables follow one another down with no gap, and the plate hangs whole on the first tower.
#[test]
fn the_cables_and_the_towers_leave_no_gap_and_the_name_is_on_the_first() {
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    let hanging: Vec<&Drawn> = list
        .iter()
        .filter(|one| {
            one.layer == Layer::Overhangs && name_of(one, &pictures).starts_with("bridge_")
        })
        .collect();
    let (sign, rest) = hanging.split_last().expect("a bridge");
    assert_eq!(name_of(sign, &pictures), "bridge_sign");
    let towers: Vec<Rect> = rest
        .iter()
        .filter(|one| name_of(one, &pictures) == "bridge_tower")
        .map(|one| on(one))
        .collect();
    let mut covered = WORLD.y();
    for one in rest {
        let area = on(one);
        assert!(area.position.y() <= covered + 0.01, "a gap above {area:?}");
        covered = covered.max(area.end().y());
    }
    assert!(
        towers.len() >= 2 && towers[0].encloses(on(sign)),
        "{towers:?}"
    );
    assert!(on(sign).position.y() > WORLD.y());
}

/// The deck is laid end to end and its shadow comes round with the towers, in the color of the city's shadows.
#[test]
fn the_deck_and_its_shadow_are_laid_to_the_bridges_end() {
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    let deck: Vec<Rect> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "bridge_deck")
        .map(on)
        .collect();
    assert_eq!(deck.len(), 7, "1792 px in rows of 256");
    for (row, area) in deck.iter().enumerate() {
        let top = WORLD.y() + 256.0 * row as f64;
        assert_eq!(*area, Rect::new(SPINE - 100.0, top, 200.0, 256.0));
    }
    let shadow: Vec<&Drawn> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "bridge_shadow")
        .collect();
    assert!(shadow.iter().all(|one| one.tint == palette::SHADOW));
    // The first stretch of it is the whole picture's height at twice its size, the next begins at its row 338.
    let parts: Vec<Rect> = shadow
        .iter()
        .map(|one| match one.what {
            Shape::Part { part, .. } => part,
            _ => panic!("a part"),
        })
        .collect();
    assert_eq!(parts[0], Rect::new(0.0, 0.0, 110.0, 509.0));
    assert_eq!(parts[1], Rect::new(110.0, 0.0, 29.0, 509.0));
    assert_eq!(parts[2], Rect::new(0.0, 169.0, 110.0, 340.0));
}

/// Four lights a way out at dusk, each a glass in its own color and a light added to the ground; none by day.
#[test]
fn the_lanterns_burn_when_the_street_lamps_do() {
    let glows = [
        "tunnel_glow_west",
        "tunnel_glow_east",
        "bridge_glow_west",
        "bridge_glow_east",
        "quay_lantern_glass",
    ];
    let (day, pictures) = drawn(0.0, true, EVERYWHERE);
    for name in glows.iter().chain(&["street_lamp_light"]) {
        assert_eq!(count(&day, name, &pictures), 0, "{name}");
    }
    let (dusk, pictures) = drawn(0.5, true, EVERYWHERE);
    let lanterns = edge().lanterns().len();
    for name in &glows[..4] {
        assert_eq!(count(&dusk, name, &pictures), 1, "{name}");
    }
    assert_eq!(count(&dusk, "quay_lantern_glass", &pictures), lanterns);
    let pools: Vec<&Drawn> = dusk
        .iter()
        .filter(|one| name_of(one, &pictures) == "street_lamp_light")
        .collect();
    assert_eq!(pools.len(), 4 + lanterns);
    for pool in pools {
        assert_eq!(pool.layer, Layer::GroundLight);
        assert_eq!(pool.shine, Shine::Light);
        assert_eq!(pool.tint.a, 0.5);
    }
}

/// The light of a way out's lantern lies as far to one side of the road as the other.
#[test]
fn a_way_outs_two_lights_lie_alike_on_either_side() {
    let (list, pictures) = drawn(0.5, true, EVERYWHERE);
    let pools: Vec<Vec2> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "street_lamp_light")
        .take(4)
        .map(|one| on(one).center())
        .collect();
    let [tunnel_west, tunnel_east, bridge_west, bridge_east] = pools[..] else {
        panic!("four: {pools:?}");
    };
    assert_eq!(tunnel_west, Vec2::new(SPINE - 123.0, 12.0));
    assert_eq!(tunnel_east, Vec2::new(SPINE + 123.0, 12.0));
    assert_eq!(bridge_west, Vec2::new(SPINE - 97.0, WORLD.y() - 10.0));
    assert_eq!(bridge_east, Vec2::new(SPINE + 97.0, WORLD.y() - 10.0));
}

#[test]
fn the_tunnels_own_lamps_burn_by_day_and_are_out_without_power() {
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    let lamps: Vec<&Drawn> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "tunnel_lamps")
        .collect();
    let [lamps] = lamps.as_slice() else {
        panic!("the lamps: {lamps:?}");
    };
    assert_eq!(lamps.shine, Shine::InItsOwnColor);
    assert_eq!(count(&list, "tunnel_lamps_off", &pictures), 0);
    assert_eq!(count(&list, "tunnel_dark_off", &pictures), 0);
    let (dark, pictures) = drawn(0.0, false, EVERYWHERE);
    assert_eq!(count(&dark, "tunnel_lamps", &pictures), 0);
    assert_eq!(count(&dark, "tunnel_dark", &pictures), 0);
    let over = on_layer(&dark, Layer::Overhangs, &pictures);
    assert_eq!(
        over[..3],
        ["tunnel_dark_off", "tunnel_lamps_off", "tunnel_over"].map(String::from)
    );
}

/// A run is laid in segments of 64 px, the last cut where the run ends.
#[test]
fn the_rail_is_laid_segment_by_segment_to_the_bridges_stone() {
    let (list, pictures) = drawn(0.0, true, EVERYWHERE);
    let segments: Vec<&Drawn> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "quay_rail")
        .collect();
    let west = edge().rails()[0];
    let count = (west.length / 64.0).ceil() as usize;
    let first = &segments[..count];
    assert_eq!(on(first[0]).position, Vec2::new(-553.0, 979.5));
    for pair in first.windows(2) {
        assert_eq!(on(pair[0]).end().x(), on(pair[1]).position.x());
    }
    let last = on(first[count - 1]);
    assert_eq!(last.end().x(), SPINE - 119.0);
    let Shape::Part { part, .. } = first[count - 1].what else {
        panic!("a part");
    };
    assert_eq!(part, Rect::new(0.0, 0.0, last.size.x(), 28.0));
    assert_eq!(on(segments[count]).position.x(), SPINE + 119.0);
    assert!(
        segments
            .iter()
            .all(|one| one.feet == 1004.5 && one.layer == Layer::Entities)
    );
}

/// Each piece is drawn whole or not at all, and the run of rail east of the bridge is its own.
#[test]
fn what_is_out_of_view_is_not_drawn() {
    let far = Rect::new(SPINE - 40.0, -5000.0, 80.0, 80.0);
    assert!(drawn(1.0, true, far).0.is_empty());
    let west = Rect::new(-550.0, 900.0, 20.0, 200.0);
    let (list, pictures) = drawn(0.0, true, west);
    let rail: Vec<Rect> = list
        .iter()
        .filter(|one| name_of(one, &pictures) == "quay_rail")
        .map(on)
        .collect();
    assert!(
        rail.iter().all(|area| area.position.x() < SPINE),
        "{rail:?}"
    );
    assert!(
        rail.iter().any(|area| area.end().x() > SPINE - 200.0),
        "the run whole"
    );
    assert_eq!(count(&list, "tunnel_over", &pictures), 0);
}

#[test]
fn what_hangs_over_the_street_is_the_front_the_towers_and_each_lantern() {
    let pictures = pictures();
    let edge = edge();
    let areas = EdgeLook::new(&pictures).overhangs(&edge, &pictures);
    assert_eq!(areas.len(), 2 + edge.lanterns().len());
    let (front, dark) = areas[0];
    assert_eq!(front, Rect::new(SPINE - 150.0, -384.0, 300.0, 384.0));
    assert_eq!(
        dark,
        Rect::new(SPINE - 320.0, -ROOF_PX, 640.0, ROOF_PX - DARK_FROM_PX)
    );
    let (towers, none) = areas[1];
    assert_eq!(towers, Rect::new(SPINE - 128.0, WORLD.y(), 256.0, 1792.0));
    assert_eq!(none.size, Vec2::default());
    let foot = edge.lanterns()[0];
    let (lantern, none) = areas[2];
    assert_eq!(
        lantern,
        Rect::at(foot - Vec2::new(16.0, 82.0), Vec2::new(32.0, 88.0))
    );
    assert_eq!(none.size, Vec2::default());
}

#[test]
fn a_picture_the_table_has_not_is_left_out_and_named() {
    let mut table = pictures();
    table.0.retain(|(name, _)| !name.ends_with("quay_rail"));
    let look = EdgeLook::new(&table);
    assert_eq!(
        look.missing().collect::<Vec<_>>(),
        ["illustrated/city-edge/quay_rail"]
    );
    let mut list = DrawList::default();
    look.draw(&edge(), 1.0, &table, &mut list);
    assert!(!list.drawn().is_empty());
    assert_eq!(count(list.drawn(), "quay_rail", &table), 0);
    assert!(EdgeLook::new(&pictures()).missing().next().is_none());
}

/// The four views beside one side of `reach` each: one that only touches the side, and one that reaches half a px in.
fn beside(reach: Rect) -> [(&'static str, Rect, Rect); 4] {
    let (x, y) = (reach.position.x(), reach.position.y());
    let (wide, high) = (reach.size.x(), reach.size.y());
    let (right, bottom) = (x + wide, y + high);
    [
        (
            "left",
            Rect::new(x - 10.0, y, 10.0, high),
            Rect::new(x - 10.0, y, 10.5, high),
        ),
        (
            "right",
            Rect::new(right, y, 10.0, high),
            Rect::new(right - 0.5, y, 10.5, high),
        ),
        (
            "top",
            Rect::new(x, y - 10.0, wide, 10.0),
            Rect::new(x, y - 10.0, wide, 10.5),
        ),
        (
            "bottom",
            Rect::new(x, bottom, wide, 10.0),
            Rect::new(x, bottom - 0.5, wide, 10.5),
        ),
    ]
}

/// The piece whose pictures `is_its` picks reaches exactly over `reach`: it is drawn whole while the view reaches into
/// that box from any side, and not at all while the view only touches it.
fn holds_the_bound(reach: Rect, is_its: impl Fn(&Drawn, &str) -> bool) {
    let piece = |view: Rect| -> Vec<Drawn> {
        let (list, pictures) = drawn(0.5, true, view);
        list.into_iter()
            .filter(|one| is_its(one, &name_of(one, &pictures)))
            .collect()
    };
    let whole = piece(EVERYWHERE);
    assert!(!whole.is_empty());
    let round = whole.iter().map(on).reduce(Rect::merge);
    assert_eq!(round, Some(reach), "the box round all of the piece");
    for (side, out, into) in beside(reach) {
        assert_eq!(piece(out), [], "just out at the {side}");
        assert_eq!(piece(into), whole, "just in at the {side}");
    }
}

/// The front and the mountain are 640 px wide and reach 384 up; the two pools of light reach 44 px below the edge,
/// further than any picture of the arch.
#[test]
fn the_tunnel_is_left_out_only_when_none_of_it_can_be_seen() {
    holds_the_bound(Rect::new(SPINE - 320.0, -384.0, 640.0, 428.0), |one, _| {
        one.feet == 0.0
    });
}

fn is_ashore(name: &str) -> bool {
    name.starts_with("bridge_landing")
        || name.starts_with("bridge_glow")
        || name == "street_lamp_light"
}

/// The deck, its shadow, which lies furthest west, and the towers and cables over them, from the shore to the deck's end.
#[test]
fn the_length_of_the_bridge_is_left_out_only_when_none_of_it_can_be_seen() {
    holds_the_bound(
        Rect::new(SPINE - 290.0, WORLD.y(), 418.0, 1792.0),
        |one, name| one.feet == WORLD.y() && !is_ashore(name),
    );
}

/// The stone ashore reaches 52 px north of the edge and 108 south of it, and the pools 145 px either side.
#[test]
fn the_bridges_stone_ashore_is_left_out_only_when_none_of_it_can_be_seen() {
    holds_the_bound(
        Rect::new(SPINE - 145.0, WORLD.y() - 52.0, 290.0, 160.0),
        |one, name| one.feet == WORLD.y() && is_ashore(name),
    );
}

/// A run reaches from its first post to its cut end and is as high as its picture.
#[test]
fn a_run_of_the_rail_is_left_out_only_when_none_of_it_can_be_seen() {
    for run in edge().rails() {
        holds_the_bound(
            Rect::new(run.foot.x(), 979.5, run.length, 28.0),
            |one, name| {
                name == "quay_rail" && (on(one).position.x() < SPINE) == (run.foot.x() < SPINE)
            },
        );
    }
}

/// A lantern stands 82 px over its foot, and the pool round the foot is wider than it and reaches further down.
#[test]
fn a_lantern_is_left_out_only_when_none_of_it_can_be_seen() {
    let foot = edge().lanterns()[0];
    holds_the_bound(
        Rect::new(foot.x() - 48.0, foot.y() - 82.0, 96.0, 114.0),
        |one, name| {
            name != "quay_rail"
                && one.feet == foot.y()
                && (on(one).center().x() - foot.x()).abs() < 1.0
        },
    );
}

/// The rule all the bounds keep: whatever of the whole edge the view meets is on the list drawn for that view. Views all
/// round both ways out and along the shore, by day and by night, with the power on and off.
#[test]
fn no_picture_the_view_meets_is_left_out() {
    let pictures = pictures();
    let look = EdgeLook::new(&pictures);
    let edge = edge();
    let mut list = DrawList::default();
    let mut drawn_in = |view: Rect, lamps: f64, is_powered: bool| {
        list.begin(PictureNow {
            view,
            lamps,
            is_powered,
            ..PictureNow::default()
        });
        look.draw(&edge, 1.0, &pictures, &mut list);
        list.drawn().to_vec()
    };
    for (lamps, is_powered) in [(0.0, true), (0.5, true), (0.0, false)] {
        let whole = drawn_in(EVERYWHERE, lamps, is_powered);
        for column in 0..100 {
            for row in 0..100 {
                let corner = Vec2::new(
                    -650.0 + 34.0 * f64::from(column),
                    -450.0 + 34.0 * f64::from(row),
                );
                let view = Rect::at(corner, Vec2::new(20.0, 20.0));
                let seen = drawn_in(view, lamps, is_powered);
                for one in whole.iter().filter(|one| on(one).intersects(view)) {
                    assert!(seen.contains(one), "{view:?} leaves out {one:?}");
                }
            }
        }
    }
}

/// What a piece is left out by is read off the pictures: one the table holds wider is kept as far as it reaches, the
/// dark of a city without power too.
#[test]
fn a_wider_picture_is_kept_as_far_as_it_reaches() {
    let mut table = pictures();
    for (name, size) in &mut table.0 {
        if name.ends_with("bridge_tower") || name.ends_with("tunnel_dark_off") {
            *size = Vec2::new(800.0, size.y());
        }
    }
    let look = EdgeLook::new(&table);
    for (name, is_powered, view) in [
        (
            "bridge_tower",
            true,
            Rect::new(SPINE + 660.0, WORLD.y() + 100.0, 10.0, 10.0),
        ),
        (
            "tunnel_dark_off",
            false,
            Rect::new(SPINE + 700.0, -50.0, 10.0, 10.0),
        ),
    ] {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            is_powered,
            ..PictureNow::default()
        });
        look.draw(&edge(), 1.0, &table, &mut list);
        assert!(count(list.drawn(), name, &table) > 0, "{name}");
    }
}
