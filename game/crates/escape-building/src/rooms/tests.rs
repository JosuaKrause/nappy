//! Holds too the pixel case of `tests/test_building_rooms.gd`: a grate lies in the basement's picture under every vent.

use super::*;
use crate::building::Building;
use base::{CitySizes, GroundRule, StreetLattice, palette};
use facts::{EventPlan, WorldMap};
use paint::{FakePictures, PictureNow};
use rows::EventCatalogue;
use rows::city_kit::drawn_art;
use std::rc::Rc;

/// Every picture the rooms ask for, each of a size of its own.
fn pictures() -> FakePictures {
    let mut names: Vec<String> = [
        "interior/hallway_floor_edge_n",
        "interior/hallway_floor_edge_s",
        "interior/stairwell_floor",
        "interior/hallway_wall_window",
        "interior/hallway_wall_window_flash",
        "interior/wall_lamp",
        "interior/lift_door_dead",
        "interior/entrance_door",
        "interior/entrance_barricade",
        "interior/open_threshold",
    ]
    .map(str::to_string)
    .to_vec();
    for name in ["hallway_top", "hallway_lower", "chandelier"] {
        names.push(format!("{ROOMS}{name}"));
        names.push(format!("{ROOMS}{name}_flash"));
    }
    for name in [
        "hallway_lower_firelight",
        "stairwell",
        "stairwell_rails",
        "stairwell_burning",
        "stairwell_burning_firelight",
        "stairwell_burning_rail_upper",
        "stairwell_burning_rail_upper_firelight",
        "stairwell_burning_rail_lower",
        "stairwell_burning_rail_lower_firelight",
    ] {
        names.push(format!("{ROOMS}{name}"));
    }
    for stem in ["haze", "smoke", "sparks"] {
        names.extend((0..16).map(|at| format!("{ROOMS}{stem}_{at}")));
    }
    names.push(format!("{BASEMENT}basement"));
    names.extend((0..12).map(|at| format!("{BASEMENT}rat_{at}")));
    FakePictures(
        names
            .into_iter()
            .enumerate()
            .map(|(at, name)| (name, Vec2::new(20.0 + at as f64, 30.0 + at as f64)))
            .collect(),
    )
}

fn building() -> Building {
    Building::new(GroundRule::shipped())
}

/// A line of the picture with the name of what it shows.
fn drawn_of(rooms: &Rooms, flash: bool, view: Option<Rect>) -> Vec<(String, Drawn)> {
    let pictures = pictures();
    let mut list = DrawList::default();
    if let Some(view) = view {
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
    }
    rooms.draw(flash, &mut list);
    list.drawn()
        .iter()
        .map(|drawn| {
            let Shape::Picture { picture, .. } = drawn.what else {
                panic!("{drawn:?}");
            };
            (pictures.name(picture).to_string(), drawn.clone())
        })
        .collect()
}

fn whole() -> Vec<(String, Drawn)> {
    drawn_of(&Rooms::new(&building(), &pictures()), false, None)
}

fn on(drawn: &Drawn) -> Rect {
    let Shape::Picture { on, .. } = drawn.what else {
        panic!("{drawn:?}");
    };
    on
}

/// The first tile of a part's picture: its place, less where that stands in it.
fn corner(here: &Building, part: Part, within: Cell) -> Vec2 {
    (here.plan.start_of(part) - within).to_vec2() * TILE
}

#[test]
fn only_the_rails_and_the_sparks_sort_with_her_and_only_the_chandeliers_hang_over_her() {
    let mut chandeliers = 0;
    for (name, drawn) in whole() {
        match drawn.layer {
            Layer::Entities => {
                assert!(name.contains("rail") || name.contains("sparks"), "{name}");
            }
            Layer::Overhead => {
                assert!(name.contains("chandelier"), "{name}");
                chandeliers += 1;
            }
            Layer::Doors => assert_eq!(name, "interior/open_threshold"),
            Layer::Ground => assert!(name.contains("floor"), "{name}"),
            Layer::Buildings => {
                assert!(
                    !name.contains("rail") && !name.contains("chandelier"),
                    "{name}"
                );
            }
            other => panic!("{other:?}"),
        }
    }
    assert_eq!(chandeliers, 2);
}

#[test]
fn every_room_is_laid_and_the_lobby_is_tiles_with_its_wall_and_sills() {
    let names: Vec<String> = whole().into_iter().map(|(name, _)| name).collect();
    let count = |name: &str| names.iter().filter(|here| *here == name).count();
    for one in [
        "hallway_top",
        "hallway_lower",
        "stairwell",
        "stairwell_rails",
        "stairwell_burning",
        "stairwell_burning_firelight",
        "stairwell_burning_rail_upper",
        "stairwell_burning_rail_upper_firelight",
        "stairwell_burning_rail_lower",
        "stairwell_burning_rail_lower_firelight",
        "hallway_lower_firelight",
        "haze_0",
        "smoke_0",
        "sparks_0",
    ] {
        assert_eq!(count(&format!("{ROOMS}{one}")), 1, "{one}");
    }
    assert_eq!(count(&format!("{ROOMS}chandelier")), 2);
    assert_eq!(count(&format!("{BASEMENT}basement")), 1);
    assert_eq!(count(&format!("{BASEMENT}rat_0")), 1);
    assert_eq!(count("interior/hallway_floor_edge_n"), 15);
    assert_eq!(count("interior/hallway_floor_edge_s"), 12);
    assert_eq!(count("interior/stairwell_floor"), 3);
    assert_eq!(count("interior/hallway_wall_window"), 11);
    assert_eq!(count("interior/wall_lamp"), 2);
    assert_eq!(count("interior/lift_door_dead"), 1);
    assert_eq!(count("interior/entrance_door"), 1);
    assert_eq!(count("interior/entrance_barricade"), 1);
    assert_eq!(count("interior/open_threshold"), 3);
}

#[test]
fn a_piece_of_the_lobby_stands_with_its_foot_at_the_middle_of_its_lower_edge() {
    let here = building();
    let pictures = pictures();
    for (name, drawn) in whole() {
        if name != "interior/open_threshold" && name != "interior/entrance_barricade" {
            continue;
        }
        let at = on(&drawn);
        let size = pictures.region(pictures.find(&name).expect("it")).size;
        assert_eq!(at.size, size);
        assert!((drawn.feet - at.end().y()).abs() < 0.01, "{name}");
        let tile = here.world_to_tile(Vec2::new(at.center().x(), drawn.feet - 1.0));
        assert_eq!(Part::at(tile), Some(Part::Lobby), "{name}");
        if name == "interior/entrance_barricade" {
            assert_eq!(
                at.center().x(),
                (f64::from(here.plan.entrance.x) + 0.5) * TILE
            );
            assert_eq!(drawn.feet, f64::from(here.plan.entrance.y) * TILE + 16.0);
        }
    }
    // The wide doors are laid after every other piece of the wall, so that none beside one crops it.
    let wall: Vec<String> = whole()
        .into_iter()
        .filter(|(name, _)| {
            name.contains("wall") || name.contains("lift") || name == "interior/entrance_door"
        })
        .map(|(name, _)| name)
        .collect();
    let wide = |name: &String| name.contains("lift") || name == "interior/entrance_door";
    assert!(wall[wall.len() - 2..].iter().all(wide), "{wall:?}");
}

/// The upper flight's rail stands behind the fire and the lower one's before it, by their feet.
#[test]
fn the_fire_on_the_stairs_stands_between_the_two_rails() {
    let here = building();
    let fire = here
        .plan
        .place("stairwell_left:landing_first")
        .expect("a landing")
        + Cell::DOWN;
    let feet = here.tile_to_world(fire).y();
    let drawn = whole();
    let of = |name: &str| {
        drawn
            .iter()
            .find(|(here, _)| *here == format!("{ROOMS}{name}"))
            .map(|(_, drawn)| drawn.feet)
            .expect(name)
    };
    assert!(of("stairwell_burning_rail_upper") < feet);
    assert!(of("stairwell_burning_rail_lower") > feet);
    assert_eq!(of("sparks_0"), of("stairwell_burning_rail_lower"));
    let stairs = corner(&here, Part::StairwellLeft, STAIRWELL_TOP_LANDING);
    assert_eq!(of("stairwell_burning_rail_upper"), stairs.y() + 288.0);
    assert_eq!(of("stairwell_burning_rail_lower"), stairs.y() + 576.0);
}

#[test]
fn what_shines_by_itself_and_what_the_fire_lights_say_so() {
    let mut own = 0;
    let mut lit = 0;
    for (name, drawn) in whole() {
        let shines = name.contains("smoke") || name.contains("sparks") || name.contains("haze");
        assert_eq!(drawn.shine == Shine::InItsOwnColor, shines, "{name}");
        assert_eq!(
            drawn.shine == Shine::Light,
            name.contains("firelight"),
            "{name}"
        );
        assert_eq!(drawn.is_smooth, name.contains("smoke"), "{name}");
        own += usize::from(shines);
        lit += usize::from(drawn.shine == Shine::Light);
    }
    assert_eq!((own, lit), (3, 4));
}

#[test]
fn every_window_is_lit_while_they_flash_and_every_one_dark_otherwise() {
    let rooms = Rooms::new(&building(), &pictures());
    let windows = |flash| {
        drawn_of(&rooms, flash, None)
            .into_iter()
            .map(|(name, _)| name)
            .filter(|name| {
                name.contains("window")
                    || name.contains("hallway_top")
                    || name.contains("chandelier")
                    || name.contains("hallway_lower") && !name.contains("firelight")
            })
            .collect::<Vec<_>>()
    };
    let dark = windows(false);
    assert_eq!(dark.len(), 11 + 4);
    assert!(
        dark.iter().all(|name| !name.ends_with("_flash")),
        "{dark:?}"
    );
    assert!(windows(true).iter().all(|name| name.ends_with("_flash")));
    assert_eq!(windows(true).len(), dark.len());
}

/// The names of what moves as they stand after `seconds`.
fn moving_after(seconds: f64) -> Vec<String> {
    let mut rooms = Rooms::new(&building(), &pictures());
    rooms.picture(seconds);
    drawn_of(&rooms, false, None)
        .into_iter()
        .map(|(name, _)| name)
        .filter(|name| {
            ["haze_", "smoke_", "sparks_", "rat_"]
                .iter()
                .any(|stem| name.contains(stem))
        })
        .collect()
}

#[test]
fn what_moves_takes_its_next_picture_each_tenth_the_haze_each_third_tenth_and_goes_round() {
    let numbers = |seconds| -> Vec<String> {
        moving_after(seconds)
            .iter()
            .map(|name| name.rsplit('_').next().expect("a number").to_string())
            .collect()
    };
    // The haze, the smoke, the sparks and the rat, in the order they are laid.
    assert_eq!(numbers(0.0), ["0", "0", "0", "0"]);
    assert_eq!(numbers(0.15), ["0", "1", "1", "1"]);
    assert_eq!(numbers(0.35), ["1", "3", "3", "3"]);
    assert_eq!(numbers(1.75), ["5", "1", "1", "5"]);
    let mut rooms = Rooms::new(&building(), &pictures());
    rooms.picture(-1.0);
    rooms.picture(0.15);
    assert_eq!(rooms.going_for, 0.15, "time never goes back");
}

#[test]
fn the_fire_lights_her_near_it_and_at_the_hallways_end_beside_it_and_nowhere_else() {
    let here = building();
    let rooms = Rooms::new(&here, &pictures());
    let red = palette::ESCAPE_EMERGENCY_RED;
    let stairs = corner(&here, Part::StairwellLeft, STAIRWELL_TOP_LANDING);
    let hallway = corner(
        &here,
        Part::HallwayFirst,
        Cell::new(HALLWAY_START_COLUMN, 1),
    );
    let near = rooms.firelight_on(stairs + Vec2::new(246.0, 332.0), red);
    assert!(near.r > 1.0 && near.r * red.r > near.b * red.b, "{near:?}");
    let lit = |at: Vec2| rooms.firelight_on(at, red) != Color::WHITE;
    assert!(lit(hallway + Vec2::new(16.0, 60.0)));
    assert!(!lit(hallway + Vec2::new(464.0, 60.0)));
    assert!(!lit(here.tile_to_world(here.plan.start)));
    assert!(!lit(stairs + Vec2::new(2000.0, 332.0)));
    // It falls off with the distance.
    let farther = rooms.firelight_on(stairs + Vec2::new(246.0, 332.0 + 105.0), red);
    assert!(farther.r < near.r && farther.r > 1.0);
}

#[test]
fn the_fire_breathes_slowly_and_within_a_fifth() {
    let (mut least, mut most) = (f64::MAX, f64::MIN);
    let mut before = flicker(0.0);
    for step in 1..6000 {
        let now = flicker(f64::from(step) / 60.0);
        assert!((now - before).abs() < 0.05, "it never jumps");
        before = now;
        least = base::floats::minf(least, now);
        most = base::floats::maxf(most, now);
    }
    assert!((0.8..0.9).contains(&least), "{least}");
    assert!((1.1..=1.2).contains(&most), "{most}");
}

/// What lies just inside the view is drawn and what lies just past it is not, on each of the four sides.
#[test]
fn only_what_is_in_view_is_drawn() {
    let rooms = Rooms::new(&building(), &pictures());
    let all = drawn_of(&rooms, false, None);
    let (name, drawn) = all
        .iter()
        .find(|(name, _)| name.ends_with("basement/basement"))
        .expect("the basement");
    let at = on(drawn);
    let seen = |view| {
        drawn_of(&rooms, false, Some(view))
            .iter()
            .any(|(here, _)| here == name)
    };
    let edge = 4.0;
    for (inside, outside) in [
        (at.position.x() - edge + 1.0, at.position.x() - edge - 1.0),
        (at.end().x() - 1.0, at.end().x() + 1.0),
    ] {
        assert!(seen(Rect::new(inside, at.position.y(), edge, edge)));
        assert!(!seen(Rect::new(outside, at.position.y(), edge, edge)));
    }
    for (inside, outside) in [
        (at.position.y() - edge + 1.0, at.position.y() - edge - 1.0),
        (at.end().y() - 1.0, at.end().y() + 1.0),
    ] {
        assert!(seen(Rect::new(at.position.x(), inside, edge, edge)));
        assert!(!seen(Rect::new(at.position.x(), outside, edge, edge)));
    }
}

#[test]
fn a_picture_the_table_does_not_have_is_left_out() {
    let rooms = Rooms::new(&building(), &FakePictures(Vec::new()));
    let mut list = DrawList::default();
    rooms.draw(true, &mut list);
    assert!(list.drawn().is_empty());
}

/// What the fire lights breathes with it.
#[test]
fn the_fires_light_on_the_pictures_is_as_strong_as_the_fire_is() {
    let mut rooms = Rooms::new(&building(), &pictures());
    rooms.picture(0.4);
    let strength = flicker(0.4);
    assert_ne!(strength, flicker(0.0));
    let mut lit = 0;
    for (name, drawn) in drawn_of(&rooms, false, None) {
        if name.contains("firelight") {
            assert_eq!(
                drawn.tint,
                Color::new(strength, strength, strength),
                "{name}"
            );
            lit += 1;
        } else {
            assert_eq!(drawn.tint, Color::WHITE, "{name}");
        }
    }
    assert_eq!(lit, 4);
}

/// Where each picture of a room lies on it, as the old game lays them.
#[test]
fn each_rooms_pictures_lie_where_they_belong_on_it() {
    let here = building();
    let drawn = whole();
    let at = |name: &str| {
        drawn
            .iter()
            .find(|(here, _)| here == name)
            .map(|(_, drawn)| on(drawn))
            .expect(name)
    };
    let pictures = pictures();
    let size = |name: &str| pictures.region(pictures.find(name).expect(name)).size;
    let stairs = corner(&here, Part::StairwellLeft, STAIRWELL_TOP_LANDING);
    let room = stairs + Vec2::new(23.0, -48.0);
    for (name, from) in [
        ("stairwell_burning", (0.0, 0.0)),
        ("stairwell_burning_firelight", (0.0, 0.0)),
        ("smoke_0", (7.0, 10.0)),
        ("sparks_0", (155.0, 219.0)),
        ("stairwell_burning_rail_upper", (9.0, 132.0)),
        ("stairwell_burning_rail_lower", (42.0, 388.0)),
    ] {
        let name = format!("{ROOMS}{name}");
        assert_eq!(
            at(&name).position,
            room + Vec2::new(from.0, from.1),
            "{name}"
        );
    }
    let smoke = format!("{ROOMS}smoke_0");
    assert_eq!(at(&smoke).size, size(&smoke) * 2.0, "drawn twice its size");
    let right = corner(&here, Part::StairwellRight, STAIRWELL_TOP_LANDING);
    let name = format!("{ROOMS}stairwell");
    assert_eq!(at(&name).position, right + Vec2::new(23.0, -48.0));
    let middle = Cell::new(HALLWAY_START_COLUMN, 1);
    let lower = corner(&here, Part::HallwayFirst, middle) + Vec2::new(-9.0, -82.0);
    assert_eq!(at(&format!("{ROOMS}hallway_lower")).position, lower);
    assert_eq!(
        at(&format!("{ROOMS}haze_0")).position,
        lower + Vec2::new(9.0, 6.0)
    );
    let upper = corner(&here, Part::HallwaySecond, middle) + Vec2::new(-9.0, -82.0);
    assert_eq!(at(&format!("{ROOMS}hallway_top")).position, upper);
    let basement = corner(&here, Part::Basement, BASEMENT_ENTRY);
    assert_eq!(
        at(&format!("{BASEMENT}basement")).position,
        basement + Vec2::new(-9.0, -118.0)
    );
    assert_eq!(
        at(&format!("{BASEMENT}rat_0")).position,
        basement + Vec2::new(61.0, 68.0)
    );
}

/// The fire lights her by three quarters of its strength where it is brightest, and by a third of that as far off as it
/// reaches: at the fire itself, and where its light comes through the opening into the hallway beside it.
#[test]
fn the_fires_light_on_her_falls_off_by_its_reach() {
    let here = building();
    let rooms = Rooms::new(&here, &pictures());
    let stairs = corner(&here, Part::StairwellLeft, STAIRWELL_TOP_LANDING);
    let hallway = corner(
        &here,
        Part::HallwayFirst,
        Cell::new(HALLWAY_START_COLUMN, 1),
    );
    let strength = 0.75 * flicker(0.0);
    for (from, reach) in [
        (stairs + Vec2::new(246.0, 332.0), 105.0),
        (hallway + Vec2::new(16.0, 84.0), 90.0),
    ] {
        for (off, share) in [(0.0, strength), (reach, strength * exp(-1.0))] {
            let lit = rooms.firelight_on(from + Vec2::new(0.0, off), Color::WHITE);
            assert!(
                (f64::from(lit.r) - 1.0 - share).abs() < 1.0e-4,
                "{off}: {lit:?}"
            );
        }
    }
}

/// Carried over from `tests/test_building_rooms.gd`: **every vent the building places stands on a grate one sees**,
/// and nowhere else on the walk lies one. The plan says where a vent is and the room's picture where a grate is, so
/// nothing but this holds the two together. A grate is known by its bars: from one pixel to the next it is light and
/// dark in turn, as no other ground here is.
#[test]
fn every_vent_stands_on_a_grate_of_the_basements_picture() {
    let here = building();
    let named = format!("{BASEMENT}basement");
    let art = drawn_art::picture(&named);
    let table = FakePictures([(named.clone(), art.size())].into_iter().collect());
    let mut list = DrawList::default();
    Rooms::new(&here, &table).draw(false, &mut list);
    let corner = list
        .drawn()
        .iter()
        .find_map(|drawn| match drawn.what {
            Shape::Picture { picture, on, .. } if table.name(picture) == named => Some(on.position),
            _ => None,
        })
        .expect("the basement's picture is laid");
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let vents: Vec<Vec2> = crate::inside::plans(&rows, &here)
        .iter()
        .filter(|plan| plan.row_id() == "basement_steam")
        .map(EventPlan::placed_at)
        .collect();
    assert!(!vents.is_empty());
    let mut grates = 0;
    for tile in here.basement_walk() {
        let at = here.tile_to_world(tile);
        let (mx, my) = ((at.x() - corner.x()) as i64, (at.y() - corner.y()) as i64);
        let mut steps = 0.0;
        for y in my - 9..my + 9 {
            for x in mx - 11..mx + 10 {
                steps += (art.luminance(x, y) - art.luminance(x + 1, y)).abs();
            }
        }
        let step = steps / (18.0 * 21.0);
        let is_a_grate = step > 0.06;
        grates += usize::from(is_a_grate);
        assert_eq!(
            is_a_grate,
            vents.contains(&at),
            "a grate lies where a vent blows and nowhere else on the way out ({tile:?}: {step:.3} from pixel to pixel)"
        );
    }
    assert_eq!(grates, vents.len(), "every vent is on the way out");
}
