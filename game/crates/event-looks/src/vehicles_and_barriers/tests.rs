//! The rules of the looks of vehicles, barriers, wreckage, what fills a street and fire, on a table that has every
//! picture it is asked for.

use super::*;
use crate::tests::{hunting, seen};
use base::{Color, Rect, Vec2};
use facts::BodyStance;
use paint::{
    DrawList, Drawn, Layer, Look, PartOf, PictureId, PictureNow, Pictures, Region, Shape, Shine,
};
use ports::{
    Caret, EventNow, EventPhase, EventSeen, FarGuardSeen, FigurePose, FrontParts, GuardNow,
    ModelledFigure, PostsSeen,
};
use rows::EventCatalogue;
use rows::barrier_kit::{Force, Piece};
use std::cell::RefCell;
use std::rc::Rc;

/// Every picture asked for is there, 200 by 200.
#[derive(Default)]
struct Every(RefCell<Vec<&'static str>>);

const SIZE: Vec2 = Vec2::new(200.0, 200.0);

impl Pictures for Every {
    fn find(&self, name: &str) -> Option<PictureId> {
        let mut all = self.0.borrow_mut();
        let line = all
            .iter()
            .position(|here| *here == name)
            .unwrap_or_else(|| {
                all.push(Box::leak(name.into()));
                all.len() - 1
            });
        u32::try_from(line).ok().map(PictureId)
    }
    fn region(&self, _: PictureId) -> Region {
        let table = paint::FakePictures(vec![(String::new(), SIZE)]);
        table.region(PictureId(0))
    }
    fn name(&self, picture: PictureId) -> &str {
        self.0.borrow()[picture.0 as usize]
    }
    fn of_the_ground(&self, _: i64, _: u32) -> Option<PictureId> {
        None
    }
}

/// What a look laid, in the order it laid it, each with its picture's name.
pub(super) fn laid(look: &dyn Look<EventSeen>, seen: &EventSeen) -> Vec<(String, Drawn)> {
    laid_between(look, seen, 1.0)
}

/// As [`laid`], at this share of the way from the step before to this one.
fn laid_between(look: &dyn Look<EventSeen>, seen: &EventSeen, share: f64) -> Vec<(String, Drawn)> {
    laid_in_light(look, seen, share, Color::WHITE)
}

/// The same under `light` in place of white.
fn laid_in_light(
    look: &dyn Look<EventSeen>,
    seen: &EventSeen,
    share: f64,
    light: Color,
) -> Vec<(String, Drawn)> {
    let pictures = Every::default();
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-3000.0, -3000.0, 6000.0, 6000.0),
        light,
        ..PictureNow::default()
    });
    look.draw(seen, share, &pictures, &mut list);
    let named = |drawn: &Drawn| {
        let name = match drawn.what {
            Shape::Picture { picture, .. }
            | Shape::Part { picture, .. }
            | Shape::Faded { picture, .. } => pictures.name(picture).to_owned(),
            _ => String::new(),
        };
        (name, drawn.clone())
    };
    list.drawn().iter().map(named).collect()
}

fn box_of(drawn: &Drawn) -> Rect {
    match drawn.what {
        Shape::Picture { on, .. } | Shape::Part { on, .. } => on,
        _ => Rect::default(),
    }
}

/// The names that have `part` in them, in the order laid.
fn with<'a>(all: &'a [(String, Drawn)], part: &str) -> Vec<&'a str> {
    let names = all.iter().map(|(name, _)| name.as_str());
    names.filter(|name| name.contains(part)).collect()
}

/// A row's event, at the middle of a tile, with the stance its row stands by.
fn standing(id: &str) -> EventSeen {
    let mut one = seen(id);
    one.stance = Some(Rc::new(BodyStance::by_the_lattice(
        &one.row, one.place, one.facing,
    )));
    one
}

/// Turns what stands to run along `way`, and its street with it.
fn turn_with_its_street(one: &mut EventSeen, way: Vec2) {
    (one.facing, one.axis) = (way, way);
    let (row, up) = (&one.row, way.y() != 0.0);
    let lattice = row.lattice();
    let on = (Some(lattice.grid()), Some(lattice));
    let stance = BodyStance::new(row, one.place, up, false, way, on.0, on.1);
    one.stance = Some(Rc::new(stance));
}

fn guard(is_warning: bool, inside: bool) -> GuardNow {
    GuardNow {
        is_a_boom: false,
        is_raised: false,
        moved_at: f64::NEG_INFINITY,
        detains_her: true,
        detains_again: true,
        inspects_her: true,
        is_chatting: inside,
        has_chatted: false,
        is_warning,
        is_gone: false,
        detain_distance: 0.0,
        detains_for: 0.0,
        feet: Vec2::new(70.0, 100.0),
    }
}

#[test]
fn a_hut_shows_its_door_and_its_guard_who_warns_and_is_not_seen_while_he_is_inside_with_her() {
    let mut one = seen("checkpoint_hut");
    one.guard = Some(guard(false, false));
    let calm = laid(&CheckpointLook, &one);
    assert_eq!(with(&calm, "barrier-kit/").len(), 2, "{calm:?}");
    let standing: Vec<&str> = with(&calm, "guard/");
    assert!(!standing.is_empty());
    one.guard = Some(guard(true, false));
    let warned = laid(&CheckpointLook, &one);
    assert_ne!(with(&warned, "guard/"), standing);
    one.is_its_door_open = true;
    assert_ne!(
        with(&laid(&CheckpointLook, &one), "barrier-kit/"),
        with(&warned, "barrier-kit/")
    );
    one.guard = Some(guard(false, true));
    assert!(with(&laid(&CheckpointLook, &one), "guard/").is_empty());
    // One who lets her by and never takes her in again stays in sight.
    one.guard = Some(GuardNow {
        detains_again: false,
        ..guard(false, true)
    });
    assert!(!with(&laid(&CheckpointLook, &one), "guard/").is_empty());
    // His picture stands at his own feet.
    let feet = laid(&CheckpointLook, &one);
    let man = feet
        .iter()
        .find(|(name, _)| name.starts_with("illustrated/guard/"));
    let man = box_of(&man.expect("a guard").1);
    assert!((man.center().x() - 70.0).abs() < 0.001, "{man:?}");
}

#[test]
fn a_boom_casts_the_shadow_of_the_picture_it_shows_and_its_slices_stand_at_their_own_feet() {
    let mut one = seen("checkpoint_gate");
    for facing in [Vec2::RIGHT, Vec2::DOWN] {
        one.facing = facing;
        let all = laid(&BoomLook, &one);
        let shadows: Vec<_> = all
            .iter()
            .filter(|(_, d)| d.layer == Layer::Shadows)
            .collect();
        assert_eq!(shadows.len(), 1);
        let slices: Vec<_> = all
            .iter()
            .filter(|(_, d)| d.layer == Layer::Entities)
            .collect();
        assert!(slices.len() > 1);
        assert!(slices.windows(2).all(|two| two[0].1.feet <= two[1].1.feet));
        let shadow = shadows[0]
            .0
            .replace("long-shadows/", "")
            .replace("_shadow", "");
        let shown = slices[0].0.replace("barrier-kit/", "");
        assert_eq!(shadow.contains("boom"), shown.contains("boom"));
    }
    // Over a street running across, the arm lies between the two lanes and its fork before them.
    one.facing = Vec2::RIGHT;
    let feet: Vec<f64> = laid(&BoomLook, &one)
        .iter()
        .filter(|(_, d)| d.layer == Layer::Entities)
        .map(|(_, d)| d.feet - one.body_place.y())
        .collect();
    assert!(
        feet.iter().any(|at| *at < 0.0) && feet.iter().any(|at| *at > 0.0),
        "{feet:?}"
    );
}

#[test]
fn a_crash_lays_the_road_under_all_and_everybody_at_their_own_feet_from_the_farthest_on() {
    let mut one = seen("car_accident");
    one.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let all = laid(&CrashLook, &one);
    let on_road: Vec<_> = all
        .iter()
        .filter(|(_, d)| d.layer == Layer::Ground)
        .collect();
    assert_eq!(on_road.len(), 1);
    let standing: Vec<_> = all
        .iter()
        .filter(|(name, d)| d.layer == Layer::Entities && !name.is_empty())
        .collect();
    assert!(standing.len() > 4);
    assert!(
        standing
            .windows(2)
            .all(|two| two[0].1.feet <= two[1].1.feet)
    );
    // The mark is over the cars: at their feet, clear of everybody else.
    let marks = |all: &[(String, Drawn)]| {
        let unnamed = all
            .iter()
            .filter(|(name, d)| name.is_empty() && d.layer == Layer::Entities);
        unnamed.map(|(_, d)| d.feet).collect::<Vec<f64>>()
    };
    let cars = standing.iter().find(|(name, _)| {
        ["across", "up"]
            .iter()
            .any(|way| name.ends_with(&format!("car-crash/{way}")))
    });
    let cars_feet = cars.map(|(_, d)| d.feet).expect("the cars");
    assert!(!marks(&all).is_empty());
    assert!(marks(&all).iter().all(|at| *at == cars_feet));
    // Another moment shows other pictures of the people and the same cars.
    one.clock = 1.7;
    let later = laid(&CrashLook, &one);
    assert_ne!(with(&later, "people"), with(&all, "people"));
    assert_eq!(
        with(&later, "car-crash/across").len(),
        with(&all, "car-crash/across").len()
    );
    // Two crashes are not in step.
    one.clock = 0.0;
    one.carried.idle_offset = 0.43;
    assert_ne!(
        with(&laid(&CrashLook, &one), "people"),
        with(&all, "people")
    );
}

#[test]
fn what_fills_a_sidewalk_is_under_everybody_who_is_there_and_they_move_by_its_clock() {
    let mut one = standing("cafe_tables");
    one.variant = 1;
    let all = laid(&SidewalkFillingLook, &one);
    let pictures: Vec<&str> = with(&all, "illustrated/");
    let shadow = with(&all, "_shadow");
    assert!(!shadow.is_empty() && pictures.len() > 3, "{pictures:?}");
    let first = all.iter().position(|(_, d)| d.layer == Layer::Entities);
    assert!(all[first.expect("a picture")].0.contains("restaurant"));
    let pictured = |one: &EventSeen| with(&laid(&SidewalkFillingLook, one), "people").join(",");
    let now = pictured(&one);
    let changes = |one: &EventSeen| {
        let mut later = one.clone();
        (1..40).any(|tenth| {
            later.clock = f64::from(tenth) * 0.37;
            pictured(&later) != now
        })
    };
    assert!(changes(&one));
    one.carried.idle_offset = 0.43;
    assert_ne!(pictured(&one), now);
}

#[test]
fn a_dug_up_sidewalk_has_its_two_or_nobody() {
    let mut one = standing("construction");
    one.variant = 1;
    let worked = laid(&SidewalkFillingLook, &one).len();
    one.variant = 0;
    let left = laid(&SidewalkFillingLook, &one).len();
    assert!(left < worked, "{left} {worked}");
}

#[test]
fn what_shuts_a_street_turns_its_pictures_by_the_clock_of_the_event_and_two_are_not_in_step() {
    let mut one = standing("burst_water_main");
    let all = |one: &EventSeen| {
        let laid = laid(&StreetLoopLook, one);
        laid.into_iter().map(|(name, _)| name).collect::<Vec<_>>()
    };
    let first = all(&one);
    assert_eq!(all(&one), first);
    one.clock = rows::street_loop::SECONDS_A_PICTURE * 1.5;
    assert_ne!(all(&one), first);
    one.clock = 0.0;
    one.carried.idle_offset = 0.37;
    assert_ne!(all(&one), first);
    // Each part is sorted at the foot it stands on, which is not the street's middle for all.
    let feet: Vec<f64> = laid(&StreetLoopLook, &one)
        .iter()
        .filter(|(_, d)| d.layer == Layer::Entities)
        .map(|(_, d)| d.feet)
        .collect();
    assert!(feet.iter().any(|at| *at != feet[0]));
    // The fence casts one shadow and the main none.
    let shadows = |id: &str| {
        let all = laid(&StreetLoopLook, &standing(id));
        all.iter()
            .filter(|(_, d)| d.layer == Layer::Shadows)
            .count()
    };
    assert_eq!(
        (shadows("works_fence"), shadows("burst_water_main")),
        (1, 0)
    );
}

#[test]
fn a_vehicle_from_a_model_bobs_on_its_wheels_over_its_shadow_and_lights_its_lamps_on_a_call() {
    let mut one = seen("police_patrol");
    one.has_a_way = true;
    let still = laid(&VehicleLook, &one);
    let body = |all: &[(String, Drawn)]| {
        let is_body = |name: &str| name.ends_with("police_car_east");
        let found = all
            .iter()
            .find(|(name, d)| is_body(name) && d.layer == Layer::Entities);
        box_of(&found.expect("the body").1)
    };
    let wheels = |all: &[(String, Drawn)]| {
        let found = all.iter().find(|(name, _)| name.contains("wheels"));
        let (name, drawn) = found.expect("wheels");
        (name.clone(), box_of(drawn))
    };
    let shadow = |all: &[(String, Drawn)]| {
        let found = all.iter().find(|(_, d)| d.layer == Layer::Shadows);
        box_of(&found.expect("a shadow").1)
    };
    // It drives on until its bob is up.
    one.covered_last_step = 2.0;
    one.is_walking = true;
    let step = rows::event_pictures::WHEELS_BY_LOOK.len() as f64;
    let mut up = one.clone();
    let mut risen = 0.0;
    for tenth in 1..400 {
        up.travelled = f64::from(tenth) * 0.5 + step * 0.0;
        risen = body(&laid(&VehicleLook, &up)).position.y() - body(&still).position.y();
        if risen != 0.0 {
            break;
        }
    }
    assert!(risen < 0.0, "the body rides up: {risen}");
    let driving = laid(&VehicleLook, &up);
    assert_eq!(wheels(&driving).1, wheels(&still).1);
    assert_eq!(shadow(&driving), shadow(&still));
    let turned = (1..40).any(|tenth| {
        up.travelled = f64::from(tenth) * 2.0;
        wheels(&laid(&VehicleLook, &up)).0 != wheels(&still).0
    });
    assert!(turned);
    // Lamps only on a call, each on the body's foot, in its own colors, over the mark.
    one.travelled = 0.0;
    one.is_walking = false;
    one.covered_last_step = 0.0;
    let lamps = |all: &[(String, Drawn)]| {
        let own = all.iter().filter(|(_, d)| d.shine == Shine::InItsOwnColor);
        own.map(|(name, _)| name.clone()).collect::<Vec<_>>()
    };
    assert!(lamps(&laid(&VehicleLook, &one)).is_empty());
    one.is_on_a_call = true;
    one.caret = Some(Caret {
        is_lethal: true,
        is_hollow: false,
        strength: 1.0,
    });
    let called = laid(&VehicleLook, &one);
    assert!(!lamps(&called).is_empty());
    assert_eq!(
        called.last().map(|(_, d)| d.shine),
        Some(Shine::InItsOwnColor)
    );
    one.clock = 0.1;
    assert_ne!(lamps(&laid(&VehicleLook, &one)), lamps(&called));
}

#[test]
fn a_vehicle_stands_the_picture_of_its_way_and_the_ones_drawn_keep_their_shadow_on_the_road() {
    let mut one = seen("police_patrol");
    let mut seen_ways = Vec::new();
    for way in 0..8 {
        one.way = way;
        one.facing = Vec2::RIGHT.rotated(f64::from(way) * std::f64::consts::FRAC_PI_4);
        let all = laid(&VehicleLook, &one);
        assert!(all.iter().all(|(_, d)| match d.what {
            Shape::Picture { turn, .. } => !turn.is_mirrored,
            _ => true,
        }));
        seen_ways.push(with(&all, "police_car_").join(","));
    }
    let mut unlike = seen_ways.clone();
    unlike.sort();
    unlike.dedup();
    assert_eq!(unlike.len(), 8);
    for id in ["abduction", "military_convoy"] {
        let mut one = seen(id);
        let under = |one: &EventSeen| {
            let all = laid(&VehicleLook, one);
            let shadows = all.iter().filter(|(_, d)| d.layer == Layer::Shadows);
            shadows.map(|(_, d)| d.what.clone()).collect::<Vec<_>>()
        };
        let still = under(&one);
        assert!(!still.is_empty(), "{id}");
        one.is_walking = true;
        one.covered_last_step = 2.0;
        for tenth in 1..100 {
            one.travelled = f64::from(tenth) * 0.5;
            assert_eq!(under(&one), still, "{id}");
        }
    }
}

#[test]
fn a_parked_one_is_the_vehicle_its_number_picks_and_whoever_works_there_is_drawn_at_it() {
    let mut named = Vec::new();
    for variant in 0..6 {
        let mut one = standing("delivery_van");
        one.variant = variant;
        let all = laid(&VehicleLook, &one);
        let body = all
            .iter()
            .find(|(name, d)| d.layer == Layer::Entities && name.contains("event-vehicles/"));
        named.push(body.expect("a van").0.clone());
    }
    named.sort();
    named.dedup();
    assert!(named.len() > 1, "{named:?}");
    let mut one = standing("ice_cream_van");
    let without = laid(&VehicleLook, &one).len();
    let mut crew = ports::VanCrew::new(true, 1, Vec::new());
    let mut seen_at_work = false;
    for tenth in 0..400 {
        crew.go_on_to(f64::from(tenth) * 0.1);
        one.carried.crew = Some(crew.clone());
        seen_at_work |= laid(&VehicleLook, &one).len() > without;
    }
    assert!(seen_at_work);
}

fn front() -> FrontParts {
    let window = |x: i32, y: i32| {
        let at = Vec2::new(f64::from(x) * 32.0 + 16.0, -12.0 - f64::from(y) * 32.0);
        (base::Cell::new(x, y), at)
    };
    FrontParts {
        foot: Vec2::new(100.0, 100.0),
        head: -96.0,
        roof_rows: 3,
        windows: (0..3)
            .flat_map(|y| (0..5).map(move |x| window(x, y)))
            .collect(),
        tall: Vec::new(),
        kept_from_fire: Vec::new(),
        in_stone: Vec::new(),
        open_wall: vec![(0.0, 160.0)],
        standing_out: Vec::new(),
        entrance: None,
        portico: None,
        stone_entrance: None,
        shops: Vec::new(),
        roof_units: Vec::new(),
    }
}

fn burning(front: FrontParts) -> EventSeen {
    let mut one = seen("burning_building");
    one.front = Some(Rc::new(front));
    one
}

/// The flames' places, without the smoke.
fn flames(one: &EventSeen) -> Vec<(String, Rect)> {
    let all = laid(&FireLook, one).into_iter();
    all.filter(|(name, _)| name.contains("front-fire/"))
        .map(|(name, drawn)| (name, box_of(&drawn)))
        .collect()
}

#[test]
fn a_front_burns_in_every_window_from_the_top_floor_down_and_each_floor_from_the_east() {
    let all = flames(&burning(front()));
    assert_eq!(all.len(), 16, "the hole and fifteen windows: {all:?}");
    assert!(all[0].0.contains("roof_"));
    let order: Vec<(f64, f64)> = all[1..]
        .iter()
        .map(|(_, on)| (on.position.y(), on.position.x()))
        .collect();
    assert!(order[..5].windows(2).all(|two| two[1].1 < two[0].1));
    assert!(
        order[4].0 < order[5].0 && order[9].0 < order[10].0,
        "{order:?}"
    );
    // Every picture of it sorts just before the foot of the wall.
    let feet = laid(&FireLook, &burning(front()));
    let at = feet[0].1.feet;
    assert!(
        (at - 100.0).abs() <= 1.0 && feet.iter().all(|(_, d)| d.feet == at),
        "{at}"
    );
    // The ground floor's windows have bars, and no tall flame burns in the last of a floor.
    assert!(all[11..].iter().all(|(name, _)| name.contains("barred")));
    assert!(!all[1].0.contains("tall") && !all[6].0.contains("tall"));
    // The loops go on with the age of the fire.
    let mut later = burning(front());
    later.age = 0.3;
    assert_ne!(flames(&later), all);
}

#[test]
fn what_is_kept_from_fire_does_not_burn_and_what_stands_at_the_door_does() {
    let mut parts = front();
    parts.kept_from_fire = vec![base::Cell::new(2, 1)];
    parts.entrance = Some(Vec2::new(40.0, 0.0));
    parts.shops = vec![Vec2::new(90.0, 0.0)];
    parts.portico = Some(Vec2::new(120.0, 0.0));
    parts.stone_entrance = Some((rows::city_kit::Entrance::UnderAFace, Vec2::new(140.0, 0.0)));
    parts.standing_out = vec![("something_out", Rect::new(3.0, -40.0, 8.0, 9.0))];
    let all = flames(&burning(parts));
    assert_eq!(all.len(), 19, "{all:?}");
    let doors = &all[1..5];
    assert!(
        doors
            .windows(2)
            .all(|two| two[0].1.position.x() < two[1].1.position.x())
    );
    let out = laid(&FireLook, &burning(front()));
    assert!(with(&out, "something_out").is_empty());
}

#[test]
fn the_roof_burns_where_nothing_stands_and_not_on_a_small_front() {
    let hole = |parts: FrontParts| {
        let all = flames(&burning(parts));
        all.into_iter()
            .find(|(name, _)| name.contains("roof_"))
            .map(|(_, on)| on.position.x())
    };
    let free = hole(front()).expect("a hole");
    let mut taken = front();
    taken.roof_units = vec![(1, 70.0)];
    let moved = hole(taken).expect("a hole beside");
    assert_ne!(free, moved);
    let mut narrow = front();
    narrow.open_wall = vec![(0.0, 30.0)];
    assert_eq!(hole(narrow), None);
    let mut low = front();
    low.roof_rows = 1;
    assert_eq!(hole(low), None);
    // The widest stretch of open wall has it.
    let mut parted = front();
    parted.open_wall = vec![(0.0, 40.0), (60.0, 160.0)];
    assert!(hole(parted).expect("a hole") > free);
}

#[test]
fn the_stairs_burn_in_their_own_light_and_a_fire_with_no_front_stands_as_high_as_it_is_loud() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut one = EventSeen::of(&EventNow::standing(
        rows.building_fire(),
        Vec2::new(10.0, 10.0),
    ));
    let first = laid(&FireLook, &one);
    assert_eq!(first.len(), 1);
    assert!(first[0].0.starts_with("illustrated/escape-rooms/fire_"));
    one.age = 0.2;
    assert_ne!(laid(&FireLook, &one)[0].0, first[0].0);
    let mut one = seen("burning_building");
    let high = |one: &EventSeen| {
        let all = laid(&FireLook, one);
        assert_eq!(all.len(), 5);
        box_of(&all[2].1).size.y()
    };
    one.intensity = 1.0;
    let loud = high(&one);
    one.intensity = 0.5;
    assert!((high(&one) - loud * 0.5).abs() < 0.001);
    one.intensity = 0.0;
    assert!((high(&one) - loud * 0.2).abs() < 0.001);
    let low = |one: &EventSeen| box_of(&laid(&FireLook, one)[1].1).size.y();
    one.age = 0.4;
    assert_ne!(low(&one), loud * 0.2);
}

fn pieces(_: &BodyStance) -> Vec<PieceLaid> {
    vec![
        PieceLaid {
            piece: Piece::Sidewalk,
            along: -64.0,
            length: 32.0,
        },
        PieceLaid {
            piece: Piece::Road,
            along: 0.0,
            length: 96.0,
        },
    ]
}

fn roadblock() -> RoadblockLook {
    RoadblockLook::new(Force::Police, ModelledFigure::Policeman, pieces, |_, _| {
        FigurePose::Alert
    })
}

#[test]
fn a_roadblocks_men_stand_at_their_own_feet_and_the_one_after_her_is_drawn_once_he_set_off() {
    for facing in [Vec2::RIGHT, Vec2::DOWN] {
        let mut one = standing("roadblock");
        (one.facing, one.axis) = (facing, facing);
        one.way = 2;
        let men = |one: &EventSeen| {
            let all = laid(&roadblock(), one);
            let men = all.into_iter().filter(|(name, d)| {
                name.contains("police") && !name.contains("barrier") && d.layer == Layer::Entities
            });
            men.map(|(name, d)| (name, box_of(&d), d.feet))
                .collect::<Vec<_>>()
        };
        assert!(men(&one).is_empty());
        one.posts = Some(PostsSeen {
            chaser_side: 0,
            posted: vec![-1, 1],
            far_guard: None,
        });
        let posted = men(&one);
        assert_eq!(posted.len(), 2);
        let middle = |on: Rect| on.center().x() - one.body_place.x();
        if facing.y() == 0.0 {
            assert!(posted[0].2 == posted[1].2 || middle(posted[0].1) == middle(posted[1].1));
        }
        assert!(posted[0].1 != posted[1].1);
        assert!(posted.iter().all(|(_, on, feet)| *feet >= on.center().y()));
        one.posts = Some(PostsSeen {
            chaser_side: -1,
            posted: vec![1],
            far_guard: Some(FarGuardSeen {
                place: Vec2::new(300.0, 300.0),
                place_before: Vec2::new(300.0, 300.0),
                heading: Vec2::RIGHT,
                travelled: 4.0,
                way: 0,
            }),
        });
        let after = men(&one);
        assert_eq!(after.len(), 3);
        assert!(after[0].1.center().x() == one.place.x());
        assert!(after[2].2 == 300.0);
        one.phase = EventPhase::BarrierAlone;
        assert_eq!(men(&one).len(), 2);
    }
}

/// While its men stand at it the whole of a roadblock is one thing; once one is after her it is he, and the barrier with the
/// other man is the street's again; the one who walks away never was.
#[test]
fn the_man_who_set_off_from_a_roadblock_is_what_is_after_her() {
    let mut one = standing("roadblock");
    let loud = |one: &EventSeen| {
        let all = laid(&roadblock(), one);
        let its = all.iter().filter(|(name, d)| {
            d.of == PartOf::TheThing && d.layer == Layer::Entities && !name.is_empty()
        });
        let (barriers, men): (Vec<_>, Vec<_>) = its.partition(|(name, _)| name.contains("barrier"));
        [barriers.len(), men.len()]
    };
    let far_guard = Some(FarGuardSeen {
        place: Vec2::new(300.0, 300.0),
        place_before: Vec2::new(300.0, 300.0),
        heading: Vec2::RIGHT,
        travelled: 4.0,
        way: 0,
    });
    one.posts = Some(PostsSeen {
        chaser_side: 0,
        posted: vec![-1, 1],
        far_guard: None,
    });
    let [barriers, men] = loud(&one);
    assert!(barriers > 0 && men == 2);
    one.posts = Some(PostsSeen {
        chaser_side: -1,
        posted: vec![1],
        far_guard,
    });
    assert_eq!(loud(&one), [0, 1]);
    one.phase = EventPhase::BarrierAlone;
    assert_eq!(loud(&one), [barriers, 1]);
}

#[test]
fn a_barrier_lies_whole_across_the_screen_and_in_runs_down_it() {
    let mut one = standing("roadblock");
    for (facing, runs) in [(Vec2::RIGHT, false), (Vec2::DOWN, true)] {
        turn_with_its_street(&mut one, facing);
        let all = laid(&roadblock(), &one);
        let barrier: Vec<_> = all
            .iter()
            .filter(|(name, d)| name.contains("barrier-kit/") && d.layer == Layer::Entities)
            .collect();
        let shadows = all
            .iter()
            .filter(|(_, d)| d.layer == Layer::Shadows)
            .count();
        assert_eq!(shadows, 2);
        // Each lies on the line through the body: what its kit calls its middle is on that line.
        for (name, drawn) in &barrier {
            let its = pieces(one.stance.as_ref().expect("a stance"))
                .into_iter()
                .map(|piece| rows::barrier_kit::piece(Force::Police, piece.piece, !runs))
                .find(|its| its.picture() == *name)
                .expect("a piece of the kit");
            let middle = box_of(drawn).position + its.middle() - one.body_place;
            if runs {
                assert!(middle.x().abs() < 0.001, "{name}: {middle:?}");
            } else {
                assert!(middle.y().abs() < 0.001, "{name}: {middle:?}");
            }
        }
        if runs {
            // The short piece is one run and the long one three, each at its own foot, abutting and together whole.
            assert_eq!(barrier.len(), 4);
            let long: Vec<Rect> = barrier[1..].iter().map(|(_, d)| box_of(d)).collect();
            assert!(
                long.windows(2)
                    .all(|two| two[0].end().y() == two[1].position.y())
            );
            assert_eq!(long.iter().map(|on| on.size.y()).sum::<f64>(), 200.0);
            assert!(
                barrier[1..]
                    .windows(2)
                    .all(|two| two[0].1.feet < two[1].1.feet)
            );
        } else {
            assert_eq!(barrier.len(), 2);
            assert!(barrier.iter().all(|(_, d)| d.feet == one.body_place.y()));
            assert!(box_of(&barrier[0].1).position.x() < box_of(&barrier[1].1).position.x());
        }
    }
}

#[test]
fn the_guard_on_his_way_off_is_drawn_between_the_two_steps() {
    let mut one = standing("roadblock");
    one.posts = Some(PostsSeen {
        chaser_side: 0,
        posted: Vec::new(),
        far_guard: Some(FarGuardSeen {
            place: Vec2::new(300.0, 300.0),
            place_before: Vec2::new(280.0, 300.0),
            heading: Vec2::RIGHT,
            travelled: 4.0,
            way: 0,
        }),
    });
    let man = |share: f64| {
        let all = laid_between(&roadblock(), &one, share);
        let found = all.into_iter().find(|(name, d)| {
            d.layer == Layer::Entities && d.feet == 300.0 && name.contains("police")
        });
        box_of(&found.expect("the far guard").1).center().x()
    };
    assert_eq!(man(0.5) - man(0.0), 10.0);
    assert_eq!(man(1.0) - man(0.0), 20.0);
}

/// Where the picture named `name` lies, the first one laid on `layer`.
fn lies(all: &[(String, Drawn)], name: &str, layer: Layer) -> Rect {
    let found = all.iter().find(|(its, d)| its == name && d.layer == layer);
    box_of(&found.unwrap_or_else(|| panic!("no {name} in {all:?}")).1)
}

/// The box of a picture of 200 by 200 that stands with the middle of its lower edge at `foot`.
fn standing_at(foot: Vec2) -> Rect {
    Rect::at(foot - Vec2::new(100.0, 200.0), SIZE)
}

#[test]
fn a_barrier_stays_where_it_stood_however_far_the_man_who_set_off_has_walked() {
    for facing in [Vec2::RIGHT, Vec2::DOWN] {
        let mut one = standing("roadblock");
        turn_with_its_street(&mut one, facing);
        one.posts = Some(PostsSeen {
            chaser_side: -1,
            posted: vec![1],
            far_guard: None,
        });
        let before = laid(&roadblock(), &one);
        let walked = Vec2::new(150.0, 90.0);
        one.place += walked;
        one.place_before = one.place;
        let after = laid(&roadblock(), &one);
        assert_eq!(before.len(), after.len());
        let moved: Vec<bool> = before
            .iter()
            .zip(&after)
            .map(|(one, then)| one != then)
            .collect();
        // Only the man and his shadow go with him.
        assert_eq!(moved.iter().filter(|&&is| is).count(), 2, "{after:?}");
        for ((name, was), (_, is)) in before.iter().zip(&after).filter(|(one, then)| one != then) {
            assert!(name.contains("police"), "{name}");
            let by = box_of(is).position - box_of(was).position;
            assert!((by - walked).length() < 0.001, "{name} {by:?}");
        }
    }
}

#[test]
fn each_posted_man_stands_on_his_side_of_the_barrier_and_looks_out_from_it() {
    let man = ModelledFigure::Policeman;
    for facing in [Vec2::RIGHT, Vec2::DOWN] {
        let mut one = standing("roadblock");
        turn_with_its_street(&mut one, facing);
        for side in [-1, 1] {
            one.posts = Some(PostsSeen {
                chaser_side: 0,
                posted: vec![side],
                far_guard: None,
            });
            // A barrier down the screen has a man to each side of it, one across it has them behind and before.
            let out = if facing == Vec2::DOWN {
                Vec2::new(f64::from(side), 0.0)
            } else {
                Vec2::new(0.0, f64::from(side))
            };
            let way = base::eight_direction::nearest(out) as u8;
            let name = man.picture(FigurePose::Standing, way, 0.0, None);
            let all = laid(&roadblock(), &one);
            // His long shadow lies from his own post.
            let (shadow, corner) = man.shadow(FigurePose::Standing, way, 0.0);
            let cast = lies(&all, &shadow, Layer::Shadows);
            let post = rows::event_boxes::guard_post_offset(facing == Vec2::DOWN, side.into());
            assert_eq!(cast.position, one.body_place + post + corner);
            let drawn = lies(&all, &name, Layer::Entities);
            let feet = all.iter().find(|(its, _)| *its == name);
            let off = feet.expect("him").1.feet - one.body_place.y();
            if facing == Vec2::DOWN {
                assert_eq!(off, 0.0);
                let middle = drawn.center().x() - one.body_place.x();
                assert!(middle * f64::from(side) > 10.0, "{middle}");
            } else {
                assert!(off * f64::from(side) > 10.0, "{off}");
            }
        }
    }
}

#[test]
fn the_man_after_her_takes_the_pose_he_is_handed_and_both_who_walk_face_their_way() {
    let man = ModelledFigure::Guard;
    let look = RoadblockLook::new(Force::Army, man, pieces, |_, _| FigurePose::Jogging);
    let mut one = standing("roadblock");
    (one.way, one.travelled) = (3, 11.0);
    one.posts = Some(PostsSeen {
        chaser_side: 1,
        posted: Vec::new(),
        far_guard: Some(FarGuardSeen {
            place: Vec2::new(300.0, 300.0),
            place_before: Vec2::new(300.0, 300.0),
            heading: Vec2::LEFT,
            travelled: 23.0,
            way: 5,
        }),
    });
    let all = laid(&look, &one);
    for name in [
        man.picture(FigurePose::Jogging, 3, 11.0, None),
        man.picture(FigurePose::Jogging, 5, 23.0, None),
    ] {
        assert!(all.iter().any(|(its, _)| *its == name), "{name}: {all:?}");
    }
    // Each has his long shadow, and the barrier is the army's.
    let shadows = all.iter().filter(|(_, d)| d.layer == Layer::Shadows);
    assert_eq!(shadows.count(), 4);
    assert!(!with(&all, "army_road").is_empty() && with(&all, "police").is_empty());
}

#[test]
fn what_is_handed_as_the_pieces_is_what_lies_there() {
    fn nothing(_: &BodyStance) -> Vec<PieceLaid> {
        Vec::new()
    }
    fn a_mouth(_: &BodyStance) -> Vec<PieceLaid> {
        vec![PieceLaid {
            piece: Piece::Alley,
            along: 24.0,
            length: 32.0,
        }]
    }
    let barrier = |pieces: PiecesOf, one: &EventSeen| {
        let look = RoadblockLook::new(Force::Police, ModelledFigure::Policeman, pieces, |_, _| {
            FigurePose::Alert
        });
        laid(&look, one)
    };
    let one = standing("roadblock");
    assert!(with(&barrier(nothing, &one), "barrier-kit/").is_empty());
    let all = barrier(a_mouth, &one);
    // It lies across the screen: its own picture, its middle as far along as was said.
    let its = rows::barrier_kit::piece(Force::Police, Piece::Alley, true);
    let on = lies(&all, &its.picture(), Layer::Entities);
    assert_eq!(
        on.position,
        one.body_place + Vec2::new(24.0, 0.0) - its.middle()
    );
    let shadow = lies(&all, &its.shadow(), Layer::Shadows);
    let at = one.body_place + Vec2::new(24.0, 0.0) - its.middle_of_the_shadow();
    assert_eq!(shadow.position, at);
    assert_eq!(with(&all, "police_").len(), 2);
}

#[test]
fn a_boom_shows_how_far_it_is_up_for_the_way_its_street_runs_and_whether_it_has_power() {
    use rows::barrier_kit::{boom, boom_steps};
    let mut one = seen("checkpoint_gate");
    one.clock = 100.0;
    for (facing, runs_up) in [(Vec2::DOWN, true), (Vec2::RIGHT, false)] {
        one.facing = facing;
        let runs_up = rows::event_pictures::gate_runs_north_south(facing) && runs_up;
        for (is_raised, step) in [(false, 0), (true, boom_steps() - 1)] {
            for powered in [true, false] {
                one.has_power = powered;
                one.guard = Some(GuardNow {
                    is_a_boom: true,
                    is_raised,
                    ..guard(false, false)
                });
                let all = laid(&BoomLook, &one);
                let its = boom(runs_up, step, powered);
                let shadow = lies(&all, &its.shadow(), Layer::Shadows);
                assert_eq!(shadow.position, one.place - its.middle_of_the_shadow());
                let slices: Vec<_> = all
                    .iter()
                    .filter(|(_, d)| d.layer == Layer::Entities)
                    .collect();
                assert!(slices.iter().all(|(name, _)| *name == its.picture()));
                // Every slice is its part of one picture laid with its middle on the boom.
                for (_, drawn) in slices {
                    let Shape::Part { part, on, .. } = drawn.what else {
                        panic!("a slice is a part");
                    };
                    assert_eq!(on.position - part.position, one.body_place - its.middle());
                    assert_eq!(on.size, part.size);
                }
            }
        }
    }
}

#[test]
fn the_hut_is_the_booth_of_its_sidewalk_with_its_door_as_it_stands_and_its_guard_before_it() {
    use base::Cell;
    use rows::{barrier_kit::booth, event_boxes::hut_place};
    let mut one = seen("checkpoint_hut");
    one.guard = Some(guard(false, false));
    for doorway in [Cell::UP, Cell::RIGHT, Cell::LEFT, Cell::DOWN] {
        for (open, powered) in [(false, true), (true, true), (false, false)] {
            (one.doorway, one.is_its_door_open, one.has_power) = (doorway, open, powered);
            let all = laid(&CheckpointLook, &one);
            let its = booth(hut_place(doorway), open, powered);
            let on = lies(&all, &its.picture(), Layer::Entities);
            assert_eq!(on.position, one.place - its.middle());
            let shadow = lies(&all, &its.shadow(), Layer::Shadows);
            assert_eq!(shadow.position, one.place - its.middle_of_the_shadow());
        }
    }
    // He faces down the screen, standing, and raises his hand as he warns.
    let man = ModelledFigure::Guard;
    let south = base::eight_direction::nearest(Vec2::DOWN) as u8;
    for (warns, pose) in [(false, FigurePose::Standing), (true, FigurePose::Alert)] {
        one.guard = Some(guard(warns, false));
        let all = laid(&CheckpointLook, &one);
        let name = man.picture(pose, south, 0.0, None);
        assert!(all.iter().any(|(its, _)| *its == name), "{name}: {all:?}");
        assert_eq!(
            all.iter()
                .filter(|(_, d)| d.layer == Layer::Shadows)
                .count(),
            2
        );
    }
}

fn marked(mut one: EventSeen) -> EventSeen {
    one.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    one
}

#[test]
fn the_caret_lies_over_the_thing_it_marks() {
    let mut hut = seen("checkpoint_hut");
    hut.guard = Some(guard(false, false));
    let mut block = standing("roadblock");
    block.posts = Some(PostsSeen {
        chaser_side: 1,
        posted: Vec::new(),
        far_guard: None,
    });
    let mut filling = standing("cafe_tables");
    filling.variant = 1;
    let all: [(&dyn Look<EventSeen>, EventSeen); 10] = [
        (&BoomLook, seen("checkpoint_gate")),
        (&CheckpointLook, hut),
        (&CrashLook, seen("car_accident")),
        (&FireLook, burning(front())),
        (&SidewalkFillingLook, filling),
        (&StreetLoopLook, standing("works_fence")),
        (&VehicleLook, standing("delivery_van")),
        (&VehicleLook, seen("police_patrol")),
        (&VehicleLook, seen("abduction")),
        (&roadblock(), block),
    ];
    for (look, one) in all {
        let id = one.row.id().to_owned();
        let without = laid(look, &one);
        let with_it = laid(look, &marked(one));
        assert!(with_it.len() > without.len(), "{id} has no caret");
        let added = with_it.len() - without.len();
        // The caret is what is new, after everything else of the thing, and no farther back than what it marks.
        let first = without
            .iter()
            .zip(&with_it)
            .position(|(one, then)| one != then)
            .unwrap_or(without.len());
        let caret = &with_it[first..first + added];
        assert!(caret.iter().all(|(name, _)| name.is_empty()), "{id}");
        if id == "car_accident" {
            continue;
        }
        assert_eq!(first, without.len(), "{id}");
    }
}

#[test]
fn a_vehicle_heading_one_of_the_eight_ways_shows_that_ways_pictures_all_on_one_foot() {
    use rows::VehicleKit;
    for id in ["police_patrol", "fire_truck"] {
        let mut one = seen(id);
        let kit = VehicleKit::driving_as(one.row.look().picture()).expect("a kit");
        for (way, name) in paint::SHADOW_WAYS.iter().enumerate() {
            one.way = way as u8;
            let all = laid(&VehicleLook, &one);
            let body = lies(&all, &kit.body(name), Layer::Entities);
            // The wheels are on the body's own canvas, and whoever rides in it is placed on that canvas.
            let wheels = lies(&all, &kit.wheels(name, one.travelled), Layer::Entities);
            assert_eq!(wheels, body, "{id} {name}");
            for person in kit.people(name) {
                let on = lies(&all, person.picture(), Layer::Entities);
                assert_eq!(on.position, body.position + person.at(), "{id} {name}");
            }
            // Its long shadow lies under it: the shadow's ground point is where the thing stands.
            let shadow = lies(&all, &kit.shadow(name), Layer::Shadows);
            let ground = shadow.position + kit.ground_point_on_the_shadow() - one.place;
            assert_eq!(ground.x(), 0.0);
            let foot = body.end().y() - one.place.y();
            assert!(foot >= ground.y() - 0.001, "{id} {name}: {foot} {ground:?}");
        }
    }
}

#[test]
fn a_lamp_is_on_the_body_it_belongs_to_and_rides_with_it() {
    use rows::VehicleKit;
    let mut one = seen("police_patrol");
    let kit = VehicleKit::driving_as(one.row.look().picture()).expect("a kit");
    (one.is_on_a_call, one.has_a_way, one.is_walking) = (true, true, true);
    one.covered_last_step = 2.0;
    let mut heights = Vec::new();
    for tenth in 0..40 {
        one.travelled = f64::from(tenth) * 1.3;
        one.way = 2;
        let all = laid(&VehicleLook, &one);
        let body = lies(&all, &kit.body("south"), Layer::Entities);
        let lamps: Vec<_> = all
            .iter()
            .filter(|(_, d)| d.shine == Shine::InItsOwnColor)
            .collect();
        assert!(!lamps.is_empty());
        for (name, drawn) in &lamps {
            let on = box_of(drawn);
            assert!((on.position - body.position).length() < 0.001, "{name}");
            assert_eq!(drawn.feet, one.place.y(), "a lamp sorts with its vehicle");
            assert_eq!(drawn.of, PartOf::ItsCompany, "no glow traces a lamp");
        }
        heights.push(body.position.y());
    }
    assert!(
        heights.iter().any(|at| *at != heights[0]),
        "it never bobbed"
    );
}

#[test]
fn a_drawn_van_and_truck_face_the_way_they_head() {
    use rows::event_pictures::{ARMY_TRUCK_BY_VIEW, UNMARKED_VAN_BY_VIEW};
    for (id, views) in [
        ("abduction", UNMARKED_VAN_BY_VIEW),
        ("military_convoy", ARMY_TRUCK_BY_VIEW),
    ] {
        let mut one = seen(id);
        // The ways from east on, clockwise, and whether the picture is turned over: the side picture is painted
        // heading west and the diagonal ones heading east.
        let ways = [
            ("side", true),
            ("front_diagonal", false),
            ("front", false),
            ("front_diagonal", true),
            ("side", false),
            ("back_diagonal", true),
            ("back", false),
            ("back_diagonal", false),
        ];
        for (way, (view, turned)) in ways.into_iter().enumerate() {
            one.way = way as u8;
            let name = crate::common::picture_of(views, view).expect("a view");
            let all = laid(&VehicleLook, &one);
            let found = all.iter().find(|(its, _)| its == name);
            let drawn = &found.unwrap_or_else(|| panic!("{id} {way}: {all:?}")).1;
            let Shape::Picture { turn, .. } = drawn.what else {
                panic!("a picture");
            };
            assert_eq!(turn.is_mirrored, turned, "{id} {way}");
            // Its wheels, a picture of their own, are turned the same way.
            for (name, other) in &all {
                if let Shape::Picture { turn, .. } = other.what
                    && other.layer == Layer::Entities
                {
                    assert_eq!(turn.is_mirrored, turned, "{id} {way} {name}");
                }
            }
        }
    }
}

/// A stance of the parked vehicle `id` somewhere on the lattice where `is` holds, seen heading north or south.
fn parked_where(is: impl Fn(&BodyStance, Vec2) -> bool) -> EventSeen {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    for row in rows
        .all()
        .iter()
        .filter(|r| !r.body().vehicles().is_empty())
    {
        for x in 0..120 {
            for y in [5, 12, 19] {
                let at = Vec2::new(f64::from(x) * 32.0 + 16.0, f64::from(y) * 32.0 + 16.0);
                for facing in [Vec2::DOWN, Vec2::UP, Vec2::RIGHT] {
                    let stance = BodyStance::by_the_lattice(row, at, facing);
                    if is(&stance, facing) {
                        let mut one = seen(row.id());
                        (one.place, one.place_before) = (stance.center(), stance.center());
                        one.body_place = stance.center();
                        (one.facing, one.axis) = (facing, facing);
                        one.way = base::eight_direction::nearest(facing) as u8;
                        one.stance = Some(Rc::new(stance));
                        return one;
                    }
                }
            }
        }
    }
    panic!("no parked vehicle stands so")
}

fn parked_kit(one: &EventSeen) -> &'static rows::VehicleKit {
    let vehicles = one.row.body().vehicles();
    rows::VehicleKit::of(vehicles[one.variant as usize % vehicles.len()]).expect("a kit")
}

#[test]
fn the_row_on_the_road_beside_one_is_over_it_where_it_is_nearer_and_under_it_where_it_is_farther() {
    use rows::VehicleKit;
    for below in [true, false] {
        let one = parked_where(|stance, _| {
            let row = stance.row_on_the_road();
            row.has_area() && (row.center().y() > 0.0) == below
        });
        let kit = parked_kit(&one);
        let stance = one.stance.as_ref().expect("a stance");
        let way = kit.standing_way(one.row.body(), i64::from(one.way));
        let other = VehicleKit::of(one.row.body().row_on_the_road()).expect("the row's kit");
        let row = stance.row_on_the_road();
        let all = laid(&VehicleLook, &one);
        let at = |name: &str| {
            let found = all
                .iter()
                .position(|(its, d)| its == name && d.layer == Layer::Entities);
            found.unwrap_or_else(|| panic!("no {name}: {all:?}"))
        };
        let (mine, theirs) = (at(&kit.body(way)), at(&other.body(way)));
        assert_eq!(theirs > mine, below);
        // It stands abreast of the thing where the road is, its shadow under it.
        let along = base::floats::clampf(0.0, row.position.x(), row.end().x());
        let foot = one.place + Vec2::new(along, row.end().y());
        assert_eq!(box_of(&all[theirs].1), standing_at(foot));
        let shadow = lies(&all, &other.shadow(way), Layer::Shadows);
        assert_eq!(shadow.position, foot - other.ground_point_on_the_shadow());
    }
}

#[test]
fn whoever_works_at_a_parked_one_is_placed_on_its_canvas_and_its_shadow_lies_under_it() {
    let mut one = standing("ice_cream_van");
    let mut crew = ports::VanCrew::new(true, 1, Vec::new());
    let way = parked_kit(&one).standing_way(one.row.body(), i64::from(one.way));
    let kit = parked_kit(&one);
    let mut found = false;
    for tenth in 0..400 {
        crew.go_on_to(f64::from(tenth) * 0.1);
        one.carried.crew = Some(crew.clone());
        let all = laid(&VehicleLook, &one);
        let body = lies(&all, &kit.body(way), Layer::Entities);
        for person in kit.people(way) {
            if all.iter().any(|(name, _)| name == person.picture()) {
                found = true;
                let on = lies(&all, person.picture(), Layer::Entities);
                assert!((on.position - (body.position + person.at())).length() < 0.001);
            }
        }
        let shadow = lies(&all, &kit.shadow(way), Layer::Shadows);
        let ground = shadow.position + kit.ground_point_on_the_shadow();
        assert!(
            (ground.x() - body.center().x()).abs() < 0.001,
            "{ground:?} {body:?}"
        );
    }
    assert!(found);
}

#[test]
fn every_piece_of_a_canvas_that_shuts_a_street_lies_where_it_lies_on_the_canvas() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let shutting: Vec<_> = rows
        .all()
        .iter()
        .filter(|row| !row.body().loops_as().is_empty())
        .collect();
    assert!(
        shutting.len() > 2,
        "the main, the fence and the fallen front"
    );
    for row in shutting {
        let id = row.id();
        let one = standing(id);
        let stance = one.stance.clone().expect("a stance");
        let it = stance.street_loop().expect("a loop");
        let it = it.parts();
        let all = laid(&StreetLoopLook, &one);
        let pieces: Vec<_> = all
            .iter()
            .filter(|(_, d)| d.layer == Layer::Entities)
            .collect();
        let each: usize = it.iter().map(|part| part.piece().parts().len()).sum();
        assert_eq!(
            pieces.len(),
            each,
            "{id}: every piece of every part is there"
        );
        for (name, drawn) in pieces {
            let part = it
                .iter()
                .find(|part| part.pictures().contains(name))
                .unwrap_or_else(|| panic!("{name} is no part"));
            assert_eq!(drawn.tint, part.color(), "{name}");
            // A row's two ends may be one picture at two feet.
            let at_a_foot = it.iter().any(|part| {
                part.pictures().contains(name)
                    && drawn.feet == one.body_place.y() + part.piece().foot()
            });
            assert!(
                at_a_foot,
                "{name} sorts at its own foot, not {}",
                drawn.feet
            );
            let corner = one.body_place - part.middle();
            match drawn.what {
                Shape::Part { part, on, .. } => {
                    assert_eq!(on.position - part.position, corner, "{name}");
                    assert_eq!(on.size, part.size);
                }
                _ => assert_eq!(box_of(drawn).position, corner, "{name}"),
            }
        }
    }
}

#[test]
fn what_fills_a_sidewalk_and_whoever_is_there_lie_round_the_events_own_place() {
    let mut one = standing("cafe_tables");
    one.variant = 1;
    let stance = one.stance.clone().expect("a stance");
    let here = stance.filling_picture().expect("a filling");
    let all = laid(&SidewalkFillingLook, &one);
    let thing = lies(&all, &here.picture(), Layer::Entities);
    assert_eq!(thing.position, one.place - here.middle());
    let shadow = lies(&all, &here.shadow(), Layer::Shadows);
    assert_eq!(shadow.position, one.place - here.middle_of_the_shadow());
    let now = one.clock + one.carried.idle_offset * here.people()[0].round_seconds();
    let at = |name: &str| {
        all.iter()
            .position(|(its, d)| its == name && d.layer == Layer::Entities)
    };
    let mut last = at(&here.picture()).expect("the thing");
    for person in here.people() {
        let name = person.picture(now);
        let next = at(&name).unwrap_or_else(|| panic!("no {name}"));
        assert!(next > last, "{name} is over what was laid before");
        last = next;
        assert_eq!(box_of(&all[next].1).position, one.place - person.middle());
        if person.has_shadows() {
            let shadow = lies(&all, &person.shadow(now), Layer::Shadows);
            assert_eq!(shadow.position, one.place - person.middle_of_the_shadow());
        }
    }
}

#[test]
fn a_crash_has_its_cars_steam_and_every_person_on_the_place_it_happened_each_with_its_shadow() {
    for facing in [Vec2::RIGHT, Vec2::DOWN] {
        let mut one = seen("car_accident");
        (one.facing, one.axis) = (facing, facing);
        let vertical = facing == Vec2::DOWN;
        let scene = rows::car_crash::on(!vertical);
        let now = one.clock + one.carried.idle_offset * scene.people()[0].round_seconds();
        let all = laid(&CrashLook, &one);
        let cars = lies(&all, &scene.picture(), Layer::Entities);
        assert_eq!(cars.position, one.body_place - scene.middle());
        let steam = scene.steam();
        let over = lies(&all, &steam.picture(now), Layer::Entities);
        assert_eq!(over.position, one.body_place - steam.middle());
        let at = |name: &str| all.iter().position(|(its, _)| its == name);
        assert!(at(&steam.picture(now)) > at(&scene.picture()));
        let standing = |name: &str| {
            let of_it = all
                .iter()
                .filter(|(its, d)| its == name && d.layer == Layer::Entities);
            of_it.count()
        };
        assert_eq!(standing(&scene.picture()), 1, "the cars are drawn once");
        for person in scene.people() {
            assert_eq!(standing(&person.picture(now)), 1, "and each person once");
        }
        let loud = all.iter().filter(|(_, d)| {
            d.of == PartOf::TheThing && matches!(d.layer, Layer::Entities | Layer::Ground)
        });
        let loud: Vec<&String> = loud.map(|(name, _)| name).collect();
        assert_eq!(loud, [&scene.picture()], "the cars alone are what is loud");
        let road = lies(&all, &scene.on_the_road(), Layer::Ground);
        assert_eq!(road.position, one.place - scene.middle_of_the_road());
        let shadow = lies(&all, &scene.shadow(), Layer::Shadows);
        assert_eq!(shadow.position, one.place - scene.middle_of_the_shadow());
        assert!(!scene.people().is_empty());
        for person in scene.people() {
            let on = lies(&all, &person.picture(now), Layer::Entities);
            assert_eq!(on.position, one.body_place - person.middle());
            if person.has_shadows() {
                let shadow = lies(&all, &person.shadow(now), Layer::Shadows);
                assert_eq!(shadow.position, one.place - person.middle_of_the_shadow());
            }
        }
    }
}

#[test]
fn a_fronts_fire_is_drawn_while_any_of_it_is_in_view_and_not_while_all_of_it_is_out() {
    let mut one = burning(front());
    // Its event stands far off, so that only where the front burns can bring it into view.
    (one.place, one.place_before) = (Vec2::new(-5000.0, 0.0), Vec2::new(-5000.0, 0.0));
    let drawn = |view: Rect| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        FireLook.draw(&one, 1.0, &Every::default(), &mut list);
        !list.drawn().is_empty()
    };
    // The front's foot is at (100, 100), its head 96 over it, its windows and open wall run 160 px east. The fire is
    // taken to reach 64 px past either end of them, 200 over the head and 64 under the foot.
    let (west, east, top, foot) = (36.0, 324.0, -196.0, 164.0);
    let at = |x: f64, y: f64| Rect::new(x, y, 10.0, 10.0);
    for (within, beyond) in [
        (at(west - 9.0, 0.0), at(west - 11.0, 0.0)),
        (at(east - 1.0, 0.0), at(east + 1.0, 0.0)),
        (at(150.0, top - 9.0), at(150.0, top - 11.0)),
        (at(150.0, foot - 1.0), at(150.0, foot + 1.0)),
    ] {
        assert!(drawn(within), "{within:?}");
        assert!(!drawn(beyond), "{beyond:?}");
    }
    // Where the open wall runs on past the last window, the fire reaches with it.
    let mut wide = front();
    wide.open_wall = vec![(0.0, 400.0)];
    one = burning(wide);
    (one.place, one.place_before) = (Vec2::new(-5000.0, 0.0), Vec2::new(-5000.0, 0.0));
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: at(east + 200.0, 0.0),
        ..PictureNow::default()
    });
    FireLook.draw(&one, 1.0, &Every::default(), &mut list);
    assert!(!list.drawn().is_empty());
}

#[test]
fn the_flames_where_no_front_stands_are_five_side_by_side_flickering_out_of_step() {
    let mut one = seen("burning_building");
    one.intensity = 1.0;
    let mut heights: [Vec<f64>; 5] = Default::default();
    for moment in 0..200 {
        one.age = f64::from(moment) * 0.02;
        let all = laid(&FireLook, &one);
        assert_eq!(all.len(), 5);
        for (flame, (name, drawn)) in all.iter().enumerate() {
            assert_eq!(name, rows::event_pictures::FLAME);
            let on = box_of(drawn);
            // Evenly spaced round the event's place, their feet on it.
            let along = (flame as f64 - 2.0) * 11.0;
            assert_eq!(on.center().x() - one.place.x(), along);
            assert!((on.end().y() - one.place.y()).abs() < 0.001);
            assert_eq!(on.size.x(), 18.0);
            heights[flame].push(on.size.y());
        }
    }
    for (flame, all) in heights.iter().enumerate() {
        // Every second one stands higher, and each moves a quarter of its height each way.
        let base = if flame % 2 == 0 { 34.0 } else { 48.0 };
        let least = all.iter().copied().fold(f64::MAX, f64::min);
        let most = all.iter().copied().fold(f64::MIN, f64::max);
        assert!((least - base * 0.75).abs() < 0.1, "{flame}: {least}");
        assert!((most - base * 1.25).abs() < 0.1, "{flame}: {most}");
    }
    for pair in heights.windows(2) {
        let apart = pair[0]
            .iter()
            .zip(&pair[1])
            .any(|(a, b)| (a / pair[0][0] - b / pair[1][0]).abs() > 0.1);
        assert!(apart, "two neighbors flicker in step");
    }
}

#[test]
fn the_stairs_fire_fills_its_flight_and_runs_through_its_eight_pictures() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let at = Vec2::new(10.0, 20.0);
    let mut one = EventSeen::of(&EventNow::standing(rows.building_fire(), at));
    let mut names = Vec::new();
    for moment in 0..24 {
        one.age = f64::from(moment) * 0.1 + 0.05;
        let all = laid(&FireLook, &one);
        // The picture is made for the flight it burns on: from 89 px west and 58 over the event, 104 by 179.
        let on = Rect::new(at.x() - 89.0, at.y() - 58.0, 104.0, 179.0);
        assert_eq!(box_of(&all[0].1), on);
        names.push(all[0].0.clone());
    }
    assert_eq!(names[..8], names[8..16]);
    let mut unlike = names[..8].to_vec();
    unlike.sort();
    unlike.dedup();
    assert_eq!(unlike.len(), 8);
}

#[test]
fn a_front_of_fewer_than_six_windows_has_a_flame_in_each_and_a_larger_one_some_that_burn_inside() {
    let inside = |columns: i32| {
        let mut parts = front();
        parts.open_wall = Vec::new();
        parts
            .windows
            .retain(|(cell, _)| cell.y == 1 && cell.x < columns);
        parts.windows.extend(
            front()
                .windows
                .into_iter()
                .filter(|(cell, _)| cell.y == 2 && cell.x < columns),
        );
        let all = flames(&burning(parts));
        assert_eq!(all.len(), 2 * columns as usize);
        all.iter()
            .filter(|(name, _)| name.contains("alight"))
            .count()
    };
    assert_eq!((1..3).map(inside).sum::<usize>(), 0);
    assert!(inside(5) > 0 && inside(5) < 10);
}

#[test]
fn on_the_top_floor_the_windows_under_the_roofs_fire_burn_low_and_no_others_change() {
    let mut with_the_hole = front();
    with_the_hole.windows.retain(|(cell, _)| cell.y < 2);
    with_the_hole.open_wall = vec![(60.0, 260.0)];
    let mut without = with_the_hole.clone();
    without.roof_rows = 1;
    let (burns, plain) = (
        flames(&burning(with_the_hole.clone())),
        flames(&burning(without)),
    );
    assert_eq!(burns.len(), plain.len() + 1);
    let hole = burns[0].1.center().x() - with_the_hole.foot.x();
    let mut lowered = 0;
    for ((name, _), (other, was)) in burns[1..].iter().zip(&plain) {
        if name == other {
            continue;
        }
        lowered += 1;
        // The ground floor's windows have bars, so what changes is on the floor over it.
        assert!(!other.contains("barred"), "{other} is not on the top floor");
        let from_the_bay = hole - (was.center().x() - with_the_hole.foot.x());
        assert!((8.0..=96.0).contains(&from_the_bay), "{from_the_bay}");
        assert!(name.contains("window_c_"), "{name} is not the low flame");
    }
    assert!(lowered > 0);
}

#[test]
fn a_stone_house_burns_with_the_stones_pictures_barred_on_the_ground() {
    let mut parts = front();
    parts.open_wall = Vec::new();
    parts.in_stone = parts.windows.iter().map(|(cell, _)| *cell).collect();
    parts.tall = parts.in_stone.clone();
    let all = flames(&burning(parts));
    let barred = all
        .iter()
        .filter(|(name, _)| name.contains("window_open_barred_"));
    assert_eq!(barred.count(), 5);
    assert!(all.iter().all(|(name, _)| name.contains("window_open_")));
    // In brick a floor two floors high burns tall, and the ground floor's bars hold all the same.
    let mut parts = front();
    parts.open_wall = Vec::new();
    parts.tall = parts.windows.iter().map(|(cell, _)| *cell).collect();
    let all = flames(&burning(parts));
    let tall = all.iter().filter(|(name, _)| name.contains("window_tall_"));
    assert_eq!(tall.count(), 10);
    let barred = all
        .iter()
        .filter(|(name, _)| name.contains("window_barred_"));
    assert_eq!(barred.count(), 5);
}

#[test]
fn what_burns_at_the_ground_and_what_stands_out_of_it_lies_where_the_front_says_from_its_foot() {
    use rows::city_kit::Entrance;
    use rows::kit_fire::{door, entrance, porch, shop};
    let mut parts = front();
    parts.windows = Vec::new();
    parts.open_wall = Vec::new();
    parts.entrance = Some(Vec2::new(40.0, 0.0));
    parts.shops = vec![Vec2::new(90.0, 0.0), Vec2::new(190.0, 0.0)];
    parts.portico = Some(Vec2::new(120.0, 0.0));
    parts.stone_entrance = Some((Entrance::UnderAFace, Vec2::new(140.0, 0.0)));
    parts.standing_out = vec![("something_out", Rect::new(3.0, -40.0, 8.0, 9.0))];
    let foot = parts.foot;
    let burning_things = [
        (door(), 40.0),
        (shop(), 90.0),
        (shop(), 190.0),
        (porch(), 120.0),
        (entrance(Entrance::UnderAFace), 140.0),
    ];
    let mut one = burning(parts);
    for step in 0..8 {
        one.age = step as f64 * 0.1 + 0.05;
        let all = laid(&FireLook, &one);
        assert_eq!(all.len(), 6, "{all:?}");
        for (before, ((loop_of, along), (name, drawn))) in
            burning_things.iter().zip(&all).enumerate()
        {
            // Each begins three pictures after the one before it.
            assert_eq!(*name, loop_of.picture(step + 3 * before as i64));
            let at = foot + Vec2::new(*along, 0.0) - loop_of.ground_point();
            assert_eq!(box_of(drawn).position, at, "{name}");
        }
        assert_eq!(all[5].0, "something_out");
        assert_eq!(box_of(&all[5].1), Rect::new(103.0, 60.0, 8.0, 9.0));
    }
}

#[test]
fn the_trucks_shadow_lies_under_it_whichever_way_it_lies() {
    let mut one = seen("military_convoy");
    for (way, axis) in [(0, Vec2::RIGHT), (2, Vec2::DOWN), (4, Vec2::LEFT)] {
        (one.way, one.facing, one.axis) = (way, axis, axis);
        let all = laid(&VehicleLook, &one);
        let shadow: Vec<Rect> = all
            .iter()
            .filter(|(_, d)| d.layer == Layer::Shadows)
            .map(|(_, d)| box_of(d))
            .collect();
        assert!(!shadow.is_empty(), "{way}");
        let north = shadow
            .iter()
            .map(|on| on.position.y())
            .fold(f64::MAX, f64::min);
        let south = shadow
            .iter()
            .map(|on| on.end().y())
            .fold(f64::MIN, f64::max);
        let west = shadow
            .iter()
            .map(|on| on.position.x())
            .fold(f64::MAX, f64::min);
        let east = shadow
            .iter()
            .map(|on| on.end().x())
            .fold(f64::MIN, f64::max);
        let off = Vec2::new((west + east) * 0.5, (north + south) * 0.5) - one.place;
        // Its shadow is round its own place: a light from the upper left moves it by a few px at most.
        assert!(
            off.x().abs() < 12.0 && off.y().abs() < 12.0,
            "{way}: {off:?}"
        );
    }
}

#[test]
fn a_man_who_stands_is_drawn_holding_himself_as_it_is_said_of_him() {
    let stands = ports::StandsNow {
        breathes_out: true,
        ..ports::StandsNow::default()
    };
    let south = base::eight_direction::nearest(Vec2::DOWN) as u8;
    let has = |all: &[(String, Drawn)], man: ModelledFigure, pose, way| {
        let name = man.picture(pose, way, 0.0, Some(stands));
        assert_ne!(name, man.picture(pose, way, 0.0, None));
        assert!(all.iter().any(|(its, _)| *its == name), "{name}: {all:?}");
    };
    let mut hut = seen("checkpoint_hut");
    hut.guard = Some(guard(false, false));
    hut.stands = vec![stands];
    let all = laid(&CheckpointLook, &hut);
    has(&all, ModelledFigure::Guard, FigurePose::Standing, south);
    // At a barrier the last motions of the list are the posted men's, the first the man's who set off.
    let mut block = standing("roadblock");
    block.way = 0;
    block.posts = Some(PostsSeen {
        chaser_side: -1,
        posted: vec![1],
        far_guard: None,
    });
    block.stands = vec![ports::StandsNow::default(), stands];
    let look = RoadblockLook::new(Force::Police, ModelledFigure::Policeman, pieces, |_, _| {
        FigurePose::Standing
    });
    let way = base::eight_direction::nearest(Vec2::DOWN) as u8;
    let man = ModelledFigure::Policeman;
    has(&laid(&look, &block), man, FigurePose::Standing, way);
    block.stands = vec![stands, ports::StandsNow::default()];
    has(&laid(&look, &block), man, FigurePose::Standing, 0);
}

#[test]
fn every_person_at_a_filling_who_casts_a_shadow_has_it_at_his_feet() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut shadowed = 0;
    for row in rows
        .all()
        .iter()
        .filter(|r| !r.body().fills_as().is_empty())
    {
        let mut one = standing(row.id());
        one.variant = 1;
        let stance = one.stance.clone().expect("a stance");
        let here = stance.filling_picture().expect("a filling");
        let all = laid(&SidewalkFillingLook, &one);
        for person in here.people().iter().filter(|person| person.has_shadows()) {
            let now = one.clock + one.carried.idle_offset * here.people()[0].round_seconds();
            let shadow = lies(&all, &person.shadow(now), Layer::Shadows);
            assert_eq!(shadow.position, one.place - person.middle_of_the_shadow());
            shadowed += 1;
        }
    }
    assert!(shadowed > 0);
}

/// Every picture, those of numbers among them: the colors of the burst main's pages stand in the ninth row.
#[derive(Default)]
struct Numbers(Every);

impl Pictures for Numbers {
    fn find(&self, name: &str) -> Option<PictureId> {
        self.0.find(name)
    }
    fn region(&self, picture: PictureId) -> Region {
        let mut region = self.0.region(picture);
        let name = self.0.name(picture);
        let is_colors = name.ends_with("_colors");
        region.is_by_number = !is_colors;
        if is_colors && name.starts_with("burst_water_main_") {
            region.rect.position = Vec2::new(0.0, 9.0);
        }
        region
    }
    fn name(&self, picture: PictureId) -> &str {
        self.0.name(picture)
    }
    fn of_the_ground(&self, _: i64, _: u32) -> Option<PictureId> {
        None
    }
}

#[test]
fn a_picture_of_numbers_is_colored_by_the_row_of_its_own_page() {
    let one = standing("burst_water_main");
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-3000.0, -3000.0, 6000.0, 6000.0),
        ..PictureNow::default()
    });
    StreetLoopLook.draw(&one, 1.0, &Numbers::default(), &mut list);
    assert!(!list.drawn().is_empty());
    for drawn in list.drawn() {
        assert_eq!(drawn.shine, Shine::ByNumber(9), "{drawn:?}");
    }
}

#[test]
fn a_large_front_burns_with_every_kind_of_flame() {
    let mut parts = front();
    parts.open_wall = Vec::new();
    let window = |x: i32, y: i32| {
        let at = Vec2::new(f64::from(x) * 32.0 + 16.0, -12.0 - f64::from(y) * 32.0);
        (base::Cell::new(x, y), at)
    };
    parts.windows = (0..3)
        .flat_map(|y| (0..12).map(move |x| window(x, y)))
        .collect();
    let all = flames(&burning(parts));
    for kind in ["window_a_", "window_b_", "window_c_", "window_alight_"] {
        assert!(all.iter().any(|(name, _)| name.contains(kind)), "{kind}");
    }
}

#[test]
fn a_front_that_burns_has_no_flames_on_the_events_own_place() {
    let all = laid(&FireLook, &burning(front()));
    assert!(with(&all, rows::event_pictures::FLAME).is_empty());
}

#[test]
fn a_vehicle_from_a_model_comes_down_on_its_wheels_as_it_stops_and_casts_only_its_long_shadow() {
    let mut one = seen("police_patrol");
    let body = |one: &EventSeen| {
        let all = laid(&VehicleLook, one);
        let shadows = all.iter().filter(|(_, d)| d.layer == Layer::Shadows);
        assert_eq!(shadows.count(), 1);
        let found = all
            .iter()
            .find(|(name, d)| name.ends_with("police_car_east") && d.layer == Layer::Entities);
        let wheels = with(&all, "wheels").join(",");
        (box_of(&found.expect("the body").1), wheels)
    };
    let rest = body(&one).0;
    (one.is_walking, one.covered_last_step) = (true, 2.0);
    let mut risen = 0;
    for tenth in 1..400 {
        one.travelled = f64::from(tenth) * 0.5;
        let driving = body(&one);
        risen += usize::from(driving.0.position.y() < rest.position.y());
        let mut stopped = one.clone();
        (stopped.is_walking, stopped.covered_last_step) = (false, 0.0);
        let now = body(&stopped);
        assert_eq!(now.0, rest, "down on its wheels");
        assert_eq!(now.1, driving.1, "which stand as they stopped");
    }
    assert!(risen > 0);
}

#[test]
fn a_round_of_what_shuts_a_street_shows_each_picture_once_and_what_stands_still_stays() {
    let mut one = standing("burst_water_main");
    let stance = one.stance.clone().expect("a stance");
    let it = stance.street_loop().expect("a loop");
    let most = it.parts().iter().map(|part| part.pictures().len()).max();
    let most = most.expect("parts");
    assert!(most > 1);
    let moments: Vec<Vec<String>> = (0..=most)
        .map(|frame| {
            one.clock = (frame as f64 + 0.5) * rows::street_loop::SECONDS_A_PICTURE;
            let all = laid(&StreetLoopLook, &one);
            all.into_iter().map(|(name, _)| name).collect()
        })
        .collect();
    assert_eq!(moments[0], moments[most], "a round");
    let mut unlike = moments[..most].to_vec();
    unlike.sort();
    unlike.dedup();
    assert_eq!(unlike.len(), most);
    for part in it.parts().iter().filter(|part| part.pictures().len() == 1) {
        assert!(moments.iter().all(|all| all.contains(&part.pictures()[0])));
    }
}

#[test]
fn what_fills_a_sidewalk_stays_as_it_is_while_its_people_move() {
    let mut one = standing("cafe_tables");
    one.variant = 1;
    let stance = one.stance.clone().expect("a stance");
    let here = stance.filling_picture().expect("a filling");
    let first = lies(
        &laid(&SidewalkFillingLook, &one),
        &here.picture(),
        Layer::Entities,
    );
    for tenth in 1..50 {
        one.clock = f64::from(tenth) * 0.31;
        let all = laid(&SidewalkFillingLook, &one);
        assert_eq!(lies(&all, &here.picture(), Layer::Entities), first);
    }
}

/// The box round the points of the caret on the list: its arrowheads are the outlines among what stands.
fn caret_box(all: &[(String, Drawn)]) -> Rect {
    let mut points = Vec::new();
    for (_, drawn) in all.iter().filter(|(_, d)| d.layer == Layer::Entities) {
        if let Shape::Outline(its) = &drawn.what {
            points.extend_from_slice(its);
        }
    }
    let first = Rect::at(*points.first().expect("a caret"), Vec2::ZERO);
    points.iter().fold(first, |all, &point| all.expand(point))
}

#[test]
fn the_caret_of_a_crash_is_over_the_blue_car_and_on_nobody() {
    use rows::car_crash;
    // A thing that lies across the screen is on a street that runs up it.
    for (axis, runs_up) in [(Vec2::RIGHT, true), (Vec2::DOWN, false)] {
        let scene = car_crash::on(runs_up);
        // At its smallest and lowest, and at its largest and highest.
        for strength in [0.0, 1.0] {
            let mut one = seen("car_accident");
            (one.facing, one.axis) = (axis, axis);
            one.caret = Some(Caret {
                is_lethal: false,
                is_hollow: false,
                strength,
            });
            let mark = caret_box(&laid(&CrashLook, &one));
            // The red car is the first of the two and the blue one the second.
            let is_over = |car: usize| {
                let its = &car_crash::cars()[car];
                let from = mark.center().x() - one.body_place.x() - its.middle_on(runs_up).x();
                from.abs() <= its.shape_on(runs_up).rect_half_extents().x()
            };
            assert!(is_over(1) && !is_over(0), "{axis:?}: {mark:?}");
            for (who, &feet) in scene.people().iter().zip(scene.feet()) {
                // The middle of the canvas's width lies at his feet, and the sides of it are empty.
                let feet_on_it = who.middle() + feet;
                let figure = Rect::new(
                    one.body_place.x() - who.middle().x() + 8.0,
                    one.body_place.y() - who.middle().y(),
                    feet_on_it.x() * 2.0 - 16.0,
                    feet_on_it.y(),
                );
                assert!(!figure.intersects(mark), "{axis:?}: {figure:?} {mark:?}");
            }
        }
    }
}

#[test]
fn the_steam_of_a_crash_rises_and_each_ones_shadow_moves_as_he_does() {
    let mut one = seen("car_accident");
    let named = |all: &[(String, Drawn)], part: &str, layer: Layer| {
        let its = all
            .iter()
            .filter(|(name, d)| name.contains(part) && d.layer == layer);
        let mut names: Vec<String> = its.map(|(name, _)| name.clone()).collect();
        names.sort();
        names
    };
    let still = laid(&CrashLook, &one);
    for clock in [0.0, 0.5, 1.7, 3.3, 5.0, 8.0] {
        one.clock = clock;
        let all = laid(&CrashLook, &one);
        let standing = named(&all, "people", Layer::Entities);
        let cast: Vec<String> = standing.iter().map(|n| format!("{n}_shadow")).collect();
        assert_eq!(named(&all, "people", Layer::Shadows), cast, "at {clock}");
        assert_eq!(named(&all, "steam", Layer::Entities).len(), 1);
        if clock == 0.5 {
            let steam = |all: &[(String, Drawn)]| named(all, "steam", Layer::Entities);
            assert_ne!(steam(&all), steam(&still));
        }
    }
}

#[test]
fn a_lorry_backed_into_a_house_ends_at_the_wall_with_its_nose_at_the_curb() {
    let mut one = seen("reversing_lorry");
    // A tile of a sidewalk of a street that runs up the screen: the house is beside it and not above it.
    let (place, stance) = (0..60)
        .flat_map(|x| (0..60).map(move |y| Vec2::new(f64::from(x), f64::from(y))))
        .map(|tile| tile * 32.0 + Vec2::new(16.0, 16.0))
        .map(|at| (at, BodyStance::by_the_lattice(&one.row, at, one.facing)))
        .find(|(_, stance)| stance.backs_in_over().has_area())
        .expect("a sidewalk of a street running up");
    let house = stance.backs_in_over();
    (one.place, one.place_before, one.body_place) = (place, place, place);
    one.stance = Some(Rc::new(stance));
    let half = base::VehicleFootprint::of("backing_truck").half_length(false);
    // The fourth way of eight faces west, so that the house is to the east of it, and the first faces east.
    for (way, name) in [(4, "west"), (0, "east")] {
        one.way = way;
        let all = laid(&VehicleLook, &one);
        let kit = rows::VehicleKit::of("backing_truck").expect("its kit");
        let found = all
            .iter()
            .find(|(its, d)| *its == kit.body(name) && d.layer == Layer::Entities);
        let Some((_, drawn)) = found else {
            panic!("no body heading {name}: {all:?}");
        };
        let Shape::Part { part, on, .. } = drawn.what else {
            panic!("the house has a part of it: {:?}", drawn.what);
        };
        assert_eq!(on.size, part.size);
        assert_eq!(on.size.y(), SIZE.y());
        // Where the left edge of the whole canvas would lie: what is shown is the same part of it.
        let canvas = on.position.x() - part.position.x() - place.x();
        let middle = canvas + SIZE.x() * 0.5;
        let shown = (on.position.x() - place.x(), on.end().x() - place.x());
        if name == "west" {
            assert_eq!(part.position.x(), 0.0);
            assert_eq!(shown.1, house.end().x(), "it ends at the wall");
            assert_eq!(middle - half, house.position.x(), "its nose at the curb");
        } else {
            assert_eq!(shown.0, house.position.x(), "it ends at the wall");
            assert_eq!(part.end().x(), SIZE.x());
            assert_eq!(middle + half, house.end().x(), "its nose at the curb");
        }
    }
}

#[test]
fn the_windows_of_a_front_do_not_flicker_as_one() {
    let all = flames(&burning(front()));
    // A picture's name ends in which of its loop it is. The hole comes first, then three floors of five.
    let shown: Vec<&str> = all[1..]
        .iter()
        .map(|(name, _)| name.rsplit('_').next().expect("a number"))
        .collect();
    for floor in shown.chunks(5) {
        assert!(floor.windows(2).all(|two| two[0] != two[1]), "{shown:?}");
    }
    // Nor do two that lie one over the other.
    for at in 0..10 {
        assert_ne!(shown[at], shown[at + 5], "{shown:?}");
    }
}

#[test]
fn the_fire_on_the_stairs_keeps_its_color_in_a_dim_hall() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let one = EventSeen::of(&EventNow::standing(rows.building_fire(), Vec2::ZERO));
    let light = Color::new(0.4, 0.5, 0.8);
    let all = laid_in_light(&FireLook, &one, 1.0, light);
    let tint = all[0].1.tint;
    for (is, under) in [(tint.r, light.r), (tint.g, light.g), (tint.b, light.b)] {
        assert!((is * under - 1.0).abs() < 1e-5, "{tint:?}");
    }
}

#[test]
fn the_guard_on_his_way_off_strides_by_the_ground_he_has_walked() {
    let man = ModelledFigure::Guard;
    let look = RoadblockLook::new(Force::Army, man, pieces, |_, _| FigurePose::Jogging);
    let jogs = |ground: f64| man.picture(FigurePose::Jogging, 5, ground, None);
    // His partner stands still, and he is where his legs show another picture than standing ground does.
    let walked = (1..40)
        .map(|k| f64::from(k) * 4.0)
        .find(|&ground| jogs(ground) != jogs(0.0))
        .expect("a stride");
    let mut one = standing("roadblock");
    one.travelled = 0.0;
    one.posts = Some(PostsSeen {
        chaser_side: 0,
        posted: Vec::new(),
        far_guard: Some(FarGuardSeen {
            place: Vec2::new(300.0, 300.0),
            place_before: Vec2::new(300.0, 300.0),
            heading: Vec2::LEFT,
            travelled: walked,
            way: 5,
        }),
    });
    let all = laid(&look, &one);
    assert!(!with(&all, &jogs(walked)).is_empty(), "{all:?}");
    let (shadow, _) = man.shadow(FigurePose::Jogging, 5, walked);
    assert!(with(&all, &shadow).len() == 1, "{all:?}");
}

/// The canvases of the views end at different heights under the wheels: one whose canvas goes on under them is stood that
/// much lower, so that the wheels stay on their shadow.
#[test]
fn a_parked_one_stands_its_canvas_as_far_under_its_shadows_ground_as_the_view_is_empty() {
    let mut empty_below = 0;
    for id in ["delivery_van", "ice_cream_van", "repair_van", "moving_van"] {
        let mut one = standing(id);
        for (way, view) in [(0, "side"), (2, "front"), (6, "back")] {
            one.way = way;
            let all = laid(&VehicleLook, &one);
            let kit = rows::VehicleKit::of(one.row.body().vehicles()[0]).expect("a kit");
            let heading = kit.standing_way(one.row.body(), way.into());
            let body = lies(&all, &kit.body(heading), Layer::Entities);
            let shadow = lies(&all, &kit.shadow(heading), Layer::Shadows);
            let ground = shadow.position.y() + kit.ground_point_on_the_shadow().y();
            let margin = kit.canvas_margins().get(&view).copied().unwrap_or(0.0);
            assert!(
                (body.end().y() - ground - margin).abs() < 0.001,
                "{id} {heading}"
            );
            empty_below += usize::from(margin > 0.0);
        }
    }
    assert!(empty_below > 0);
    // A wreck lies across its street and has one of its two ends, so its front's margin and its back's are its own.
    for variant in 0..4 {
        let mut one = standing("burnt_out_car");
        one.variant = variant;
        let all = laid(&VehicleLook, &one);
        let vehicles = one.row.body().vehicles();
        let kit = rows::VehicleKit::of(vehicles[variant as usize % vehicles.len()]).expect("a kit");
        let heading = kit.standing_way(one.row.body(), one.way.into());
        let view = if heading == "north" { "back" } else { "front" };
        let margin = kit.canvas_margins().get(&view).copied().expect("an end");
        let body = lies(&all, &kit.body(heading), Layer::Entities);
        let shadow = lies(&all, &kit.shadow(heading), Layer::Shadows);
        let ground = shadow.position.y() + kit.ground_point_on_the_shadow().y();
        assert!(
            (body.end().y() - ground - margin).abs() < 0.001,
            "{heading}"
        );
    }
}

#[test]
fn the_cars_of_a_crash_sort_below_the_middle_of_the_road() {
    for axis in [Vec2::RIGHT, Vec2::DOWN] {
        let mut one = seen("car_accident");
        (one.facing, one.axis) = (axis, axis);
        let all = laid(&CrashLook, &one);
        let cars = all.iter().find(|(name, d)| {
            let is_them = ["car-crash/across", "car-crash/up"]
                .iter()
                .any(|way| name.ends_with(way));
            is_them && d.layer == Layer::Entities
        });
        // Whoever walks just behind the middle is under them.
        assert!(
            cars.expect("the cars").1.feet > one.body_place.y(),
            "{axis:?}"
        );
    }
}

#[test]
fn a_roadblocks_man_with_his_hand_up_is_over_the_street_with_his_carets_and_nothing_else_of_it_is()
{
    for row in ["roadblock", "closing_roadblock"] {
        let mut one = standing(row);
        one.row = hunting(row);
        one.posts = Some(PostsSeen {
            chaser_side: -1,
            posted: vec![1],
            far_guard: Some(FarGuardSeen {
                place: Vec2::new(300.0, 300.0),
                place_before: Vec2::new(300.0, 300.0),
                heading: Vec2::RIGHT,
                travelled: 4.0,
                way: 0,
            }),
        });
        one.caret = Some(Caret {
            is_lethal: true,
            is_hollow: true,
            strength: 1.0,
        });
        one.is_telegraphing = true;
        let calm = laid(&roadblock(), &one);
        assert!(calm.iter().all(|(_, d)| d.layer != Layer::Warning), "{row}");
        one.is_standing_for_its_notice = true;
        let up = laid(&roadblock(), &one);
        assert_eq!(up.len(), calm.len());
        let (mut men, mut marks) = (0, 0);
        for ((name, now), (_, before)) in up.iter().zip(&calm) {
            if now.layer == before.layer {
                assert_eq!(now, before);
                continue;
            }
            assert_eq!(now.layer, Layer::Warning);
            assert_eq!((before.layer, now.feet), (Layer::Entities, one.place.y()));
            if name.is_empty() {
                marks += 1;
            } else {
                assert!(
                    name.contains("police") && !name.contains("barrier"),
                    "{name}"
                );
                men += 1;
            }
        }
        // He, and the two carets of what may end the day.
        assert_eq!(men, 1, "{row}");
        let mut alone = DrawList::default();
        paint::carets(Vec2::ZERO, 10.0, Color::WHITE, true, true, 0.0, &mut alone);
        assert_eq!(marks, alone.drawn().len(), "{row}");
        // The posted guard and the far one stay where they were.
        let police = |(name, d): &&(String, Drawn)| {
            d.layer == Layer::Entities && name.contains("police") && !name.contains("barrier")
        };
        assert_eq!(up.iter().filter(police).count(), 2, "{row}");
    }
}

#[test]
fn a_man_of_a_row_that_does_not_say_so_stands_with_his_hand_up_among_the_street() {
    let look = crate::PursuerLook::new(|_, _| FigurePose::Alert);
    let mut one = seen("alley_robbery");
    one.row = hunting("alley_robbery");
    one.caret = Some(Caret {
        is_lethal: true,
        is_hollow: true,
        strength: 1.0,
    });
    one.is_telegraphing = true;
    one.is_standing_for_its_notice = true;
    let all = laid(&look, &one);
    assert!(!all.is_empty());
    assert!(
        all.iter().all(|(_, d)| d.layer != Layer::Warning),
        "{all:?}"
    );
}

/// Carried from `tests/test_building_rooms.gd`: the flames on the stairs show their own colors, whatever the light of
/// the stairwell.
#[test]
fn the_flames_on_the_stairs_keep_their_color_under_the_red_light() {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let one = EventSeen::of(&EventNow::standing(rows.building_fire(), Vec2::ZERO));
    let red = Color::new(1.0, 0.5, 0.25);
    let all = laid_in_light(&FireLook, &one, 1.0, red);
    let tint = all[0].1.tint;
    let shown = [tint.r * red.r, tint.g * red.g, tint.b * red.b];
    assert_eq!(shown, [1.0, 1.0, 1.0]);
}
