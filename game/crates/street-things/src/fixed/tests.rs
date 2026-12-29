//! What is fixed for the run: where it stands, what it looks like and what hides it.

use super::{HEAD_FEET, HEAD_SHADOW_FOOT, WALK_FEET, WALK_FIGURES, WALK_SHADOW_FOOT, foot_in};
use crate::StreetThings;
use crate::tests::{
    city, drawn, kept_to_each_side, laid_on, left_out_just_beyond, names, pictures, show_only,
    sized, tree_sizes, written,
};
use base::{Cell, CellRect, Rect, TileType, Vec2, hash, palette};
use facts::{AuthoredScene, CityDraft, CityMap, Stretch, Today, TrafficSignals};
use paint::{DrawList, FakePictures, Layer, Look, PictureNow, Shape, Shine};
use ports::SolidThings;
use rows::city_kit::drawn_art::{self, SOLID};
use rows::{PictureSizes, city_kit, fixture, fixture_kinds, tree_pictures};

#[test]
fn a_fallen_tree_leaves_its_row_with_its_bed() {
    let plain = city(&[]);
    let at = plain.laid().grid().middle_of(Cell::new(2, 2));
    let tree = rows::Fixture::new(
        fixture::Kind::StreetTree,
        at,
        Cell::new(2, 2),
        plain.laid().street_segments()[0].key(),
        Vec2::new(16.0, 16.0),
    );
    let draft = city(&[tree]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let count = |things: &StreetThings| {
        drawn(things, &signals, &table, PictureNow::default())
            .iter()
            .filter(|name| name.starts_with("props/tree"))
            .count()
    };
    assert_eq!(count(&things), 2, "the bed and the tree");
    let mut today = Today::new(map);
    today.set_closure_tree_pits(&[Cell::new(2, 2)]);
    things.refresh_street_trees(&today);
    assert_eq!(count(&things), 0);
}

#[test]
fn a_lamp_is_lit_where_the_street_lamps_are() {
    let plain = city(&[]);
    let at = Vec2::new(80.0, 80.0);
    let draft = city(&[crate::tests::lamp(plain.laid(), at)]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let at_dusk = |strength| {
        let now = PictureNow {
            lamps: strength,
            ..PictureNow::default()
        };
        drawn(&things, &signals, &table, now)
            .into_iter()
            .filter(|name| name.contains("street_lamp"))
            .collect::<Vec<_>>()
    };
    let dark = at_dusk(0.0);
    assert!(dark.contains(&"illustrated/street-fixtures/street_lamp_south".to_string()));
    assert!(!dark.iter().any(|name| name.ends_with("_glass")));
    // From the first faint step of dusk.
    assert!(
        at_dusk(1e-9).contains(&"illustrated/street-fixtures/street_lamp_south_lit".to_string())
    );
    let lit = at_dusk(0.5);
    for wanted in [
        "illustrated/street-fixtures/street_lamp_south_lit",
        "illustrated/street-fixtures/street_lamp_south_glass",
        "props/street_lamp_light",
    ] {
        assert!(lit.contains(&wanted.to_string()), "{wanted}");
    }
}

#[test]
fn a_heads_picture_is_its_lamp_and_dark_without_power() {
    let draft = city(&[]);
    let map = draft.laid();
    let mut signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let seen = |signals: &TrafficSignals| {
        drawn(&things, signals, &table, PictureNow::default())
            .into_iter()
            .filter(|name| name.contains("/signal_") && name.contains("street-fixtures"))
            .collect::<Vec<_>>()
    };
    let lit = seen(&signals);
    assert!(!lit.is_empty());
    assert!(lit.iter().any(|name| name.ends_with("_green")));
    assert!(lit.iter().any(|name| name.ends_with("_red")));
    // The head facing up the screen shows its back in every state.
    assert!(
        lit.iter()
            .filter(|name| name.contains("_north_"))
            .all(|name| name.ends_with("_dark"))
    );
    signals.use_power(false);
    assert!(seen(&signals).iter().all(|name| name.ends_with("_dark")));
}

#[test]
fn what_lies_outside_the_view_is_not_written() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let now = PictureNow {
        view: base::Rect::new(-5000.0, -5000.0, 10.0, 10.0),
        ..PictureNow::default()
    };
    assert!(drawn(&things, &signals, &table, now).is_empty());
}

#[test]
fn a_picture_the_table_has_not_is_named_once() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&[]);
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let missing = things.missing_pictures();
    assert!(!missing.is_empty());
    let mut once = missing.to_vec();
    once.sort();
    once.dedup();
    assert_eq!(once.len(), missing.len());
}

#[test]
fn traffic_coming_down_the_screen_is_stopped_by_a_head_that_shows_its_back() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let mut list = DrawList::default();
    things.draw(&signals, 1.0, &table, &mut list);
    let head = signals
        .heads()
        .iter()
        .find(|head| head.heading().y() > 0.0)
        .expect("the main road has traffic going down");
    let back = Rect::at(head.place() - Vec2::new(10.0, 79.0), Vec2::new(10.0, 20.0));
    assert!(list.drawn().iter().any(|one| matches!(
        one.what,
        Shape::Picture { picture, on, .. }
            if on == back && paint::Pictures::name(&table, picture).ends_with("signal_north_dark")
    )));
}

#[test]
fn a_walk_light_says_whether_the_walk_is_open_and_only_the_lit_figure_glows() {
    let plain = city(&[]);
    let lattice = plain.laid().lattice().clone();
    let tile = lattice.box_origin(Cell::new(2, 1));
    let at = plain.laid().grid().middle_of(tile);
    for (faces, way) in [(Cell::LEFT, "west"), (Cell::RIGHT, "east")] {
        let draft = city(&[rows::Fixture::in_a_crossing(
            fixture::Kind::WalkLight,
            at,
            tile,
            faces,
        )]);
        let map = draft.laid();
        let junction = map.lattice().junction_at(tile);
        let mut signals = TrafficSignals::new(map);
        let table = pictures(&names());
        let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        let figure = format!("illustrated/street-fixtures/walk_{way}");
        let shadow = format!("illustrated/long-shadows/walk_{way}");
        // The post, its glow if it has one, and the one long shadow of its way.
        let shows = |signals: &TrafficSignals, post: &str, glow: Option<&str>| {
            let seen = written(&things, signals, &table, PictureNow::default());
            let posts: Vec<_> = seen
                .iter()
                .filter(|(name, _)| name.starts_with(&figure))
                .collect();
            let mut wanted = vec![format!("{figure}_{post}")];
            wanted.extend(glow.map(|glow| format!("{figure}_{glow}")));
            let names: Vec<&String> = posts.iter().map(|(name, _)| name).collect();
            assert_eq!(names, wanted.iter().collect::<Vec<_>>());
            if let [(_, post), (_, glow)] = posts[..] {
                // In its own colors, on the post's own picture, whatever the light of the day.
                assert_eq!(glow.shine, Shine::InItsOwnColor);
                assert_eq!(laid_on(glow), laid_on(post));
            }
            assert_eq!(seen.iter().filter(|(name, _)| *name == shadow).count(), 1);
        };
        // The clock is stood where the walk is shut, and then where it is open.
        let wait_until = |signals: &mut TrafficSignals, open: bool| {
            for _ in 0..1000 {
                if signals.walk_is_open(junction) == open {
                    return;
                }
                signals.advance(0.5);
            }
            panic!("the walk never turns");
        };
        wait_until(&mut signals, false);
        shows(&signals, "stop", Some("stop_glow"));
        wait_until(&mut signals, true);
        shows(&signals, "walk", Some("walk_glow"));
        signals.use_power(false);
        shows(&signals, "dark", None);
        // It stops nobody.
        let mut solid = Vec::new();
        things.solid_within(base::Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
        assert!(solid.is_empty());
    }
}

const WAYS: [(Cell, &str); 4] = [
    (Cell::UP, "north"),
    (Cell::DOWN, "south"),
    (Cell::LEFT, "west"),
    (Cell::RIGHT, "east"),
];

#[test]
fn a_street_lamp_stands_by_its_row_throws_a_long_shadow_from_its_foot_and_stops_nobody() {
    let plain = city(&[]);
    let at = Vec2::new(400.0, 300.0);
    let row = fixture_kinds::of(fixture::Kind::StreetLamp).expect("lamps have a row");
    for (faces, way) in WAYS {
        let draft = city(&[rows::Fixture::in_a_crossing(
            fixture::Kind::StreetLamp,
            at,
            plain.laid().grid().tile_at(at),
            faces,
        )]);
        let map = draft.laid();
        let signals = TrafficSignals::new(map);
        let pool = Vec2::new(200.0, 80.0);
        let table = sized(pictures(&names()), &[("props/street_lamp_light", pool)]);
        let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        let now = PictureNow {
            lamps: 1.0,
            ..PictureNow::default()
        };
        let seen = written(&things, &signals, &table, now);
        let of = |name: String| {
            let found: Vec<_> = seen.iter().filter(|(of, _)| *of == name).collect();
            assert_eq!(found.len(), 1, "{name}");
            found[0].1.clone()
        };
        let foot = row.foot_on_picture(faces);
        let picture = Rect::at(at - foot, Vec2::new(10.0, 20.0));
        let lit = of(format!("illustrated/street-fixtures/street_lamp_{way}_lit"));
        assert_eq!((laid_on(&lit), lit.feet), (picture, at.y()));
        let glass = of(format!(
            "illustrated/street-fixtures/street_lamp_{way}_glass"
        ));
        assert_eq!(laid_on(&glass), picture);
        // The glass sorts with its lamp.
        assert_eq!((glass.layer, glass.feet), (Layer::Entities, at.y()));
        let light = of("props/street_lamp_light".to_string());
        let middle = at + row.light_on_ground(faces);
        assert_eq!(laid_on(&light), Rect::at(middle - pool * 0.5, pool));
        let shadow = of(format!("illustrated/long-shadows/street_lamp_{way}"));
        assert_eq!(shadow.layer, Layer::Shadows);
        assert_eq!(laid_on(&shadow).position, at - row.foot_on_shadow());
        let dark = written(&things, &signals, &table, PictureNow::default());
        let unlit = format!("illustrated/street-fixtures/street_lamp_{way}");
        let found = dark.iter().find(|(name, _)| *name == unlit).expect("unlit");
        assert_eq!(laid_on(&found.1), picture);
        let mut solid = Vec::new();
        things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
        assert!(solid.is_empty());
        assert!(kept_to_each_side(&things, &signals, &table, now) > 0);
        left_out_just_beyond(&things, &signals, &table, now);
    }
}

/// Where the foot of each signal head's picture lies on it, and of its long shadow: what the pictures are drawn to.
const HEADS: [(&str, Vec2); 4] = [
    ("south", Vec2::new(10.0, 74.0)),
    ("east", Vec2::new(7.0, 80.0)),
    ("north", Vec2::new(10.0, 79.0)),
    ("west", Vec2::new(12.0, 80.0)),
];

#[test]
fn every_head_stands_on_its_place_facing_its_traffic_with_its_long_shadow_and_its_amber() {
    let draft = city(&[]);
    let map = draft.laid();
    let mut signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let heads = signals.heads().to_vec();
    let mut faced = Vec::new();
    let mut ambers = vec![false; heads.len()];
    for _ in 0..600 {
        signals.advance(0.25);
        let seen = written(&things, &signals, &table, PictureNow::default());
        for (number, head) in heads.iter().enumerate() {
            let heading = head.heading();
            // The head shows its face to the traffic it stops, which drives the other way.
            let way = match (heading.x() > 0.0, heading.x() < 0.0, heading.y() > 0.0) {
                (true, _, _) => "west",
                (_, true, _) => "east",
                (_, _, true) => "north",
                _ => "south",
            };
            faced.push(way);
            let foot = HEADS.iter().find(|(of, _)| *of == way).expect("a way").1;
            let rect = Rect::at(head.place() - foot, Vec2::new(10.0, 20.0));
            let prefix = format!("illustrated/street-fixtures/signal_{way}_");
            let shown: Vec<&str> = seen
                .iter()
                .filter(|(name, one)| name.starts_with(&prefix) && laid_on(one) == rect)
                .map(|(name, _)| &name[prefix.len()..])
                .collect();
            let vertical = heading.y().abs() > 0.0;
            let wanted = if way == "north" {
                "dark"
            } else if signals.green_for(head.junction(), vertical) {
                "green"
            } else if signals.amber_for(head.junction(), vertical) {
                ambers[number] = true;
                "amber"
            } else {
                "red"
            };
            assert_eq!(shown, [wanted], "head {number} {way}");
            let shadow = format!("illustrated/long-shadows/signal_{way}");
            assert!(seen.iter().any(|(name, one)| *name == shadow
                && one.layer == Layer::Shadows
                && laid_on(one).position == head.place() - Vec2::new(56.0, 4.0)));
        }
    }
    for (_, way) in WAYS {
        assert!(faced.contains(&way), "no head faces {way}");
    }
    assert!(ambers.iter().any(|&was| was));
}

#[test]
fn a_light_for_people_on_foot_stands_on_its_place_with_its_long_shadow() {
    let plain = city(&[]);
    let lattice = plain.laid().lattice().clone();
    let tile = lattice.box_origin(Cell::new(2, 1));
    let at = plain.laid().grid().middle_of(tile);
    for (faces, way, foot) in [(Cell::LEFT, "west", 11.0), (Cell::RIGHT, "east", 7.0)] {
        let draft = city(&[rows::Fixture::in_a_crossing(
            fixture::Kind::WalkLight,
            at,
            tile,
            faces,
        )]);
        let map = draft.laid();
        let signals = TrafficSignals::new(map);
        let table = pictures(&names());
        let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        let seen = written(&things, &signals, &table, PictureNow::default());
        let figure = format!("illustrated/street-fixtures/walk_{way}_");
        let posts: Vec<_> = seen
            .iter()
            .filter(|(name, _)| name.starts_with(&figure))
            .collect();
        assert!(!posts.is_empty());
        for (_, one) in posts {
            assert_eq!(laid_on(one).position, at - Vec2::new(foot, 60.0));
            assert_eq!(one.feet, at.y());
        }
        let shadow = format!("illustrated/long-shadows/walk_{way}");
        let found = seen.iter().find(|(name, _)| *name == shadow).expect("one");
        assert_eq!(laid_on(&found.1).position, at - Vec2::new(43.0, 4.0));
        assert!(kept_to_each_side(&things, &signals, &table, PictureNow::default()) > 0);
    }
}

/// Every state of a light has a picture of its own, and any of them may be the one that reaches furthest: each in turn
/// is the large one.
#[test]
fn a_light_is_written_to_the_last_px_of_whichever_picture_it_shows() {
    let plain = city(&[]);
    let lattice = plain.laid().lattice().clone();
    let tile = lattice.box_origin(Cell::new(2, 1));
    let at = plain.laid().grid().middle_of(tile);
    let draft = city(&[rows::Fixture::in_a_crossing(
        fixture::Kind::WalkLight,
        at,
        tile,
        Cell::LEFT,
    )]);
    let map = draft.laid();
    let walk = ["stop", "walk", "dark", "stop_glow", "walk_glow"]
        .map(|figure| format!("illustrated/street-fixtures/walk_west_{figure}"));
    let heads: Vec<String> = ["red", "amber", "green", "dark"]
        .iter()
        .flat_map(|lamp| {
            ["north", "south", "east", "west"]
                .map(|way| format!("illustrated/street-fixtures/signal_{way}_{lamp}"))
        })
        .collect();
    let large: Vec<Vec<String>> = walk
        .iter()
        .map(|name| vec![name.clone()])
        .chain(heads.chunks(4).map(<[String]>::to_vec))
        .collect();
    for names_of_the_large in large {
        let mut signals = TrafficSignals::new(map);
        let mut table = pictures(&names());
        for name in walk.iter().chain(&heads) {
            table = sized(table, &[(name, Vec2::new(2.0, 2.0))]);
        }
        for name in &names_of_the_large {
            table = sized(table, &[(name, Vec2::new(150.0, 150.0))]);
        }
        let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        for powered in [true, false] {
            signals.use_power(powered);
            for _ in 0..120 {
                signals.advance(1.0);
                let now = PictureNow::default();
                assert!(kept_to_each_side(&things, &signals, &table, now) > 0);
            }
        }
    }
}

fn a_tree(draft: &CityDraft, tile: Cell) -> rows::Fixture {
    rows::Fixture::new(
        fixture::Kind::StreetTree,
        draft.laid().grid().middle_of(tile),
        tile,
        draft.laid().street_segments()[0].key(),
        Vec2::new(16.0, 16.0),
    )
}

#[test]
fn a_street_tree_stands_in_its_bed_and_its_variant_says_which_tree_and_which_way() {
    let plain = city(&[]);
    let trees: Vec<rows::Fixture> = (2..20).map(|x| a_tree(&plain, Cell::new(x, 2))).collect();
    let draft = city(&trees);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &tree_sizes(), &table);
    let seen = written(&things, &signals, &table, PictureNow::default());
    let mut mirrored = Vec::new();
    for tree in &trees {
        let at = tree.place();
        let bed_on = Rect::at(at - Vec2::new(5.0, 10.0), Vec2::new(10.0, 20.0));
        assert!(seen.iter().any(|(name, one)| name == "props/tree_pit"
            && one.layer == Layer::Ground
            && laid_on(one) == bed_on));
        let variant = hash::hash_vec2(at);
        let size = tree_pictures::street_tree_size(&tree_sizes(), variant);
        let on = Rect::at(at - Vec2::new(size.x() * 0.5, size.y()), size);
        let found = seen
            .iter()
            .find(|(name, one)| name == tree_pictures::region(variant) && laid_on(one) == on)
            .expect("the tree");
        let Shape::Picture { turn, .. } = found.1.what else {
            panic!("a picture");
        };
        // Two of every four variants face the other way.
        assert_eq!(
            turn.is_mirrored,
            variant.rem_euclid(4) < 2 && variant >= 0
                || variant < 0 && variant.unsigned_abs() % 4 < 2
        );
        mirrored.push(turn.is_mirrored);
        for oval in tree_pictures::street_tree_shape(&tree_sizes(), variant).shadow_ovals(at) {
            assert!(
                seen.iter()
                    .any(|(name, one)| name == "shadows/oval" && laid_on(one) == oval)
            );
        }
    }
    assert!(mirrored.contains(&true) && mirrored.contains(&false));
    let now = PictureNow::default();
    assert!(kept_to_each_side(&things, &signals, &table, now) > trees.len());
    left_out_just_beyond(&things, &signals, &table, now);
}

/// Her front yards' shadow lies on the ground from two and a half bays left of the middle of her doorstep, at its
/// bottom edge.
#[test]
fn a_front_yard_lays_the_shadow_of_her_garden_before_her_door() {
    let mut draft = city(&[]);
    let home = CellRect::new(25, 25, 2, 2);
    draft.lay_home(home);
    let part = city_kit::her_gardens_shadow();
    let table = pictures(&[part.picture().to_string()]);
    let shadow = |draft: &CityDraft| {
        let map = draft.laid();
        let signals = TrafficSignals::new(map);
        let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        written(&things, &signals, &table, PictureNow::default())
            .into_iter()
            .filter(|(name, _)| name == part.picture())
            .map(|(_, one)| one)
            .collect::<Vec<_>>()
    };
    assert!(shadow(&draft).is_empty(), "no yard, no garden");
    draft.add_front_yard(CellRect::new(23, 25, 2, 2));
    let found = shadow(&draft);
    assert_eq!(found.len(), 1);
    let stoop = draft.laid().grid().rect_of(home);
    let corner = Vec2::new(stoop.center().x() - 160.0, stoop.end().y()) - part.ground_point();
    assert_eq!(laid_on(&found[0]).position, corner);
    assert_eq!(found[0].layer, Layer::GroundMarks);
    assert_eq!(found[0].tint, palette::SHADOW);
    // Nor where her door is outside the scene.
    show_only(&mut draft, CellRect::new(0, 0, 1, 1));
    assert!(shadow(&draft).is_empty());
}

/// A street tree at each of two places, a lamp at each and a walk light at each.
fn two_of_each() -> (CityDraft, [Vec2; 2]) {
    let plain = city(&[]);
    let lattice = plain.laid().lattice().clone();
    let grid = plain.laid().grid().clone();
    let tiles = [
        lattice.box_origin(Cell::new(0, 0)),
        lattice.box_origin(Cell::new(2, 2)),
    ];
    let mut fixtures = Vec::new();
    for tile in tiles {
        let at = grid.middle_of(tile);
        fixtures.push(a_tree(&plain, tile));
        fixtures.push(crate::tests::lamp(plain.laid(), at));
        fixtures.push(rows::Fixture::in_a_crossing(
            fixture::Kind::WalkLight,
            at,
            tile,
            Cell::LEFT,
        ));
    }
    (city(&fixtures), tiles.map(|tile| grid.middle_of(tile)))
}

/// How many of each kind a city's fixed things write.
fn counted(map: &CityMap) -> [usize; 5] {
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &tree_sizes(), &table);
    let seen = written(&things, &signals, &table, PictureNow::default());
    let count = |wanted: fn(&str) -> bool| seen.iter().filter(|(name, _)| wanted(name)).count();
    [
        count(|name| name == "props/tree_pit"),
        count(|name| name.starts_with("props/tree_") && name != "props/tree_pit"),
        count(|name| name.starts_with("illustrated/street-fixtures/street_lamp")),
        count(|name| name.starts_with("illustrated/street-fixtures/walk_")),
        count(|name| name.starts_with("illustrated/street-fixtures/signal_")),
    ]
}

#[test]
fn what_is_fixed_outside_an_authored_scene_is_not_stood() {
    let (mut draft, [near, _far]) = two_of_each();
    let [beds, trees, lamps, walks, heads] = counted(draft.laid());
    assert_eq!([beds, trees, lamps], [2, 2, 2]);
    assert!(walks > 0 && heads > 0);
    // A window round the first of them: the beds are ground and stay, what stands is only what is in it.
    let grid = draft.laid().grid().clone();
    let tile = grid.tile_at(near);
    let window = CellRect::new(tile.x - 1, tile.y - 1, 3, 3);
    show_only(&mut draft, window);
    let [beds, trees, lamps, walks_in, heads_in] = counted(draft.laid());
    assert_eq!([beds, trees, lamps], [2, 1, 1]);
    assert_eq!(walks_in * 2, walks);
    assert!(heads_in < heads);
    // The same city asked for the whole of itself has everything.
    let whole = draft.laid().whole_city();
    assert_eq!(counted(&whole), [2, 2, 2, walks, heads]);
    // A stretch of its own: the same, and no bed out in the void.
    let (mut draft, _) = two_of_each();
    let mut stretch = Stretch::default();
    for cell in window.cells() {
        stretch.tiles.insert(cell, TileType::Road);
    }
    draft.lay_a_scene(AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let [beds, trees, lamps, walks_on, heads_on] = counted(draft.laid());
    assert_eq!([beds, trees, lamps], [1, 1, 1]);
    assert_eq!(walks_on * 2, walks);
    assert!(heads_on < heads);
}

/// Where a street tree's pit is emptied the tree and its bed go, and only there.
#[test]
fn only_the_emptied_pit_loses_its_tree() {
    let plain = city(&[]);
    let tiles = [Cell::new(2, 2), Cell::new(6, 2)];
    let draft = city(&tiles.map(|tile| a_tree(&plain, tile)));
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table: FakePictures = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &tree_sizes(), &table);
    let trees = |things: &StreetThings| {
        written(things, &signals, &table, PictureNow::default())
            .into_iter()
            .filter(|(name, _)| name.starts_with("props/tree"))
            .map(|(_, one)| (one.layer, laid_on(&one).center().x()))
            .collect::<Vec<_>>()
    };
    let mut today = Today::new(map);
    today.set_closure_tree_pits(&tiles[..1]);
    things.refresh_street_trees(&today);
    let kept = map.grid().middle_of(tiles[1]).x();
    assert_eq!(
        trees(&things),
        [(Layer::Ground, kept), (Layer::Entities, kept)]
    );
}

/// The lowest row of `art` with a pixel more than half opaque.
fn lowest_solid_row(art: &drawn_art::Picture) -> i64 {
    let whole = (0, 0, art.width(), art.height());
    let solid = art.rect_within(whole, SOLID).expect("something solid");
    solid.end().y() as i64 - 1
}

/// A shadow's picture laid with `foot` on the fixture's place starts at the post and runs west and south of it, at
/// least `west` px and `south` px.
fn a_shadow_falls_from_the_post(named: &str, foot: Vec2, west: f64, south: f64) {
    let corner = -foot;
    let end = corner + drawn_art::picture(named).size();
    assert!(
        corner.x() < -west
            && (0.0..=10.0).contains(&end.x())
            && (-8.0..=0.0).contains(&corner.y())
            && end.y() > south,
        "{named}: it does not start at the post and run west and south ({corner:?} to {end:?})"
    );
}

/// Carried over from `tests/test_traffic_light.gd`: a head stands on its post and its shadow starts there. Judged
/// from the picture's own pixels, never from the table alone: its lowest solid row within a few px of the head's
/// place and its base centered on it. A foot of zero, one picture's foot given to another, a foot sunk into the
/// ground and a shadow laid by the wrong sign each fail one of these.
#[test]
fn a_signal_head_stands_on_its_post_and_its_shadow_falls_from_it() {
    for way in ["south", "east", "north", "west"] {
        let lamp = if way == "north" { "dark" } else { "red" };
        let named = format!("illustrated/street-fixtures/signal_{way}_{lamp}");
        let art = drawn_art::picture(&named);
        let foot = foot_in(&HEAD_FEET, way);
        let low = lowest_solid_row(&art);
        let below = low as f64 - foot.y();
        assert!(
            (0.0..=4.0).contains(&below),
            "{named}: its lowest solid row lies {below} px below the head's place"
        );
        let (mut total, mut count) = (0, 0);
        for y in low - 2..=low {
            for x in (0..art.width()).filter(|&x| art.shows(x, y, SOLID)) {
                total += x;
                count += 1;
            }
        }
        let center = total as f64 / f64::from(count.max(1)) - foot.x();
        assert!(
            center.abs() <= 1.5,
            "{named}: its base is {center} px off the post"
        );
        let shadow = format!("illustrated/long-shadows/signal_{way}");
        a_shadow_falls_from_the_post(&shadow, HEAD_SHADOW_FOOT, 40.0, 40.0);
    }
}

/// Carried over from `tests/test_walk_light.gd`: the picture stands with the middle of its base on the light's
/// place, the lit side toward the way it is turned.
#[test]
fn a_walk_light_stands_on_its_post_turned_its_way() {
    for (way, toward) in [("west", -1.0), ("east", 1.0)] {
        let foot = foot_in(&WALK_FEET, way);
        for figure in WALK_FIGURES {
            let named = format!("illustrated/street-fixtures/walk_{way}_{figure}");
            let art = drawn_art::picture(&named);
            let low = lowest_solid_row(&art);
            let below = low as f64 - foot.y();
            assert!(
                (0.0..=5.0).contains(&below),
                "{named}: its lowest solid row lies {below} px below its place"
            );
            let base = art
                .rect_within((0, low - 2, art.width(), 1), SOLID)
                .expect("a base over its lowest row");
            let middle = (base.position.x() + base.end().x()) * 0.5 - foot.x();
            assert!(middle.abs() <= 1.5, "{named}: its base is {middle} px off");
            let reach = art.width() as f64 * 0.5 - foot.x();
            assert_eq!(
                reach.signum(),
                toward,
                "{named}: its lamps do not reach out the way it is turned"
            );
        }
        let shadow = format!("illustrated/long-shadows/walk_{way}");
        a_shadow_falls_from_the_post(&shadow, WALK_SHADOW_FOOT, 30.0, 30.0);
    }
}

/// With the power out no glass is lit: in the dark picture of every head and walk light no solid pixel's channels
/// differ by more than the paint, the pale rim of a plate and the button's box do, in levels of 255. A dim red,
/// amber or green glass is over it.
#[test]
fn no_glass_is_colored_with_the_power_out() {
    const UNLIT: u8 = 24;
    let heads = HEAD_FEET.map(|(way, _)| format!("illustrated/street-fixtures/signal_{way}_dark"));
    let walks = WALK_FEET.map(|(way, _)| format!("illustrated/street-fixtures/walk_{way}_dark"));
    for named in heads.iter().chain(&walks) {
        let art = drawn_art::picture(named);
        let mut most = 0;
        for y in 0..art.height() {
            for x in (0..art.width()).filter(|&x| art.shows(x, y, SOLID)) {
                let [r, g, b, _] = art.pixel(x, y);
                most = most.max(r.max(g).max(b) - r.min(g).min(b));
            }
        }
        assert!(most <= UNLIT, "{named} holds a color of {most}");
    }
}
