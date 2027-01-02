//! She walks the escape's building with her own step and her real slide: every flight at its slope, a stick held down a
//! landing, every line past the fire, the steps below it, the walls, and the whole way out through the doors, from every
//! place she can stand in.
//!
//! It stands in the root and not in `escape-building`, since it takes her step (`her`), her slide (`slide`) and the
//! building at once.

use base::angles::{atan2, cos, sin};
use base::floats::{deg_to_rad, rad_to_deg};
use base::{Cell, GroundRule, Rect, Vec2, polygons, tuning};
use escape_building::{Building, Doors};
use event_looks::FireLook;
use facts::WorldMap;
use her::{Her, HerMakeup, press_for};
use paint::{DrawList, FakePictures, Look, PictureNow, Pictures, Shape};
use ports::{
    EventNow, EventSeen, HerFigure, HerKeys, HerOrder, PlansTheEscape, Slid, Slide, Solid,
    SolidNearHer, SolidOf, SolidShape, SolidThings, TakesOrders, Told,
};
use rows::EventCatalogue;
use rows::city_kit::drawn_art;
use slide::BodySlide;
use std::cell::Cell as Count;
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
const TILE: f64 = tuning::TILE_SIZE as f64;
/// How far round her the walls are gathered, in px: more than a step and her body.
const REACH: f64 = 64.0;

/// Her slide, counting the steps on which she touched something.
#[derive(Default)]
struct Touching(Count<usize>);

impl Slide for Touching {
    fn slide(
        &self,
        from: Vec2,
        stroller: Option<Vec2>,
        by: Vec2,
        solid: &SolidNearHer,
        along_from: f64,
    ) -> Slid {
        let slid = BodySlide.slide(from, stroller, by, solid, along_from);
        self.0.set(self.0.get() + usize::from(!slid.met.is_empty()));
        slid
    }
    fn push(&self, from: Vec2, stroller: Option<Vec2>, by: Vec2, solid: &SolidNearHer) -> Slid {
        BodySlide.push(from, stroller, by, solid)
    }
}

/// Her in the building, the baby on her arm.
struct Walker {
    her: Her,
    slide: Touching,
    solid: SolidNearHer,
    /// The fire's own body, which is an event's and no wall of the building.
    fire: Option<Solid>,
}

impl Walker {
    fn at(place: Vec2) -> Self {
        let makeup = HerMakeup {
            figure: HerFigure {
                is_the_father: false,
                is_carrying: true,
            },
            step_rate: Vec2::new(1.0, 1.0),
            lead_grows: Vec2::ZERO,
        };
        let mut her = Her::new(makeup, place, Vec2::DOWN);
        her.carry_out(&[HerOrder::ResetAt(place, Vec2::DOWN)]);
        Self {
            her,
            slide: Touching::default(),
            solid: SolidNearHer::new(),
            fire: None,
        }
    }
    /// The same with the fire burning on the left stairs.
    fn beside(fire: &Solid, place: Vec2) -> Self {
        let mut walker = Self::at(place);
        walker.fire = Some(fire.clone());
        walker
    }
    fn place(&self) -> Vec2 {
        self.her.now().place
    }
    fn step(&mut self, building: &Building, way: Vec2, runs: bool) {
        self.solid.clear();
        let near = Rect::at(self.place(), Vec2::ZERO).grow(REACH);
        building.solid_within(near, &mut self.solid);
        self.solid.extend(self.fire.clone());
        let keys = HerKeys { way, runs };
        self.her
            .step(STEP, &keys, building, &self.slide, &self.solid);
        self.her.end_the_step();
    }
}

fn building() -> Building {
    Building::new(GroundRule::shipped())
}

/// The first tile's corner of a stairwell, from the place on its top landing, which is its tile (1, 2).
fn corner(building: &Building, side: &str) -> Vec2 {
    let at = building
        .start_in(&format!("stairwell:{side}"))
        .expect("a part of the building");
    building.tile_to_world(building.world_to_tile(at) - Cell::new(1, 2)) - Vec2::new(16.0, 16.0)
}

fn middle(building: &Building, side: &str, x: i32, y: i32) -> Vec2 {
    corner(building, side) + Vec2::new(f64::from(x) + 0.5, f64::from(y) + 0.5) * TILE
}

/// Each flight, held down one sideways key from a landing to the next: she goes at 45 degrees and reaches it, and one who
/// begins level with the flight's end tread never touches its sides. On the burning stairs that holds down to the ground
/// before the fire, along which she goes on level.
#[test]
fn she_walks_every_flight_at_its_slope() {
    let here = building();
    // The tile of the stairwell she begins on, the column of the next landing, the key, and whether she begins a tile
    // under the flight's own line.
    let walks = [
        (1, 2, 8, 1.0, false),
        (1, 3, 8, 1.0, true),
        (8, 8, 1, -1.0, false),
        (8, 10, 1, -1.0, false),
        (8, 11, 1, -1.0, true),
        (1, 16, 8, 1.0, false),
    ];
    let edge = burning_before(the_fire(&here)).position.y() - tuning::PLAYER_BODY_RADIUS;
    let mut asked = 0;
    for side in ["left", "right"] {
        let origin = corner(&here, side);
        for (x, y, column, way, second_row) in walks {
            // The burning stairs' lower flight is no walk: its steps are shut.
            if side == "left" && y > 8 {
                continue;
            }
            let label = format!("{side} from {x},{y}");
            let start = middle(&here, side, x, y);
            let mut walker = Walker::at(start);
            let column_at = |at: Vec2| ((at.x() - origin.x()) / TILE).floor() as i64;
            let (mut last, mut sampled, mut there) = (start, 0, false);
            for tick in 1..=180 {
                let before = walker.place();
                let touched = walker.slide.0.get();
                walker.step(&here, Vec2::new(way, 0.0), false);
                let now = walker.place();
                let is_led_past_the_fire = side == "left" && now.y() > edge - 1.0;
                if !second_row && !is_led_past_the_fire && here.slope_dir_at(before) != 0 {
                    assert_eq!(walker.slide.0.get(), touched, "{label}: touched at {now:?}");
                }
                if column_at(now) == column && here.slope_dir_at(now) == 0 {
                    there = true;
                    break;
                }
                if tick % 3 != 0 {
                    continue;
                }
                let along = (last.x() - start.x()).abs();
                let on_the_flight = !is_led_past_the_fire
                    && here.slope_dir_at(last) != 0
                    && here.slope_dir_at(now) != 0;
                let moved = now - last;
                if on_the_flight
                    && moved.length() > 1.0
                    && along >= TILE * if second_row { 2.0 } else { 1.0 }
                {
                    let off = rad_to_deg(atan2(moved.y().abs(), moved.x().abs()));
                    assert!((off - 45.0).abs() <= 2.0, "{label}: {off} at {now:?}");
                    sampled += 1;
                }
                last = now;
            }
            assert!(there, "{label}: ended at {:?}", walker.place() - origin);
            assert!(sampled >= 10, "{label}: {sampled}");
            asked += 1;
        }
    }
    assert_eq!(asked, 9);
}

/// A stick held anywhere from straight left to steeply down, anywhere on the landing below the middle door of the right
/// stairs, takes her onto the flight: she never stands still against the point where the two flights meet.
#[test]
fn no_stick_held_down_the_landing_stands_her_still() {
    let here = building();
    let origin = corner(&here, "right");
    let first = origin + Vec2::new(8.5, 8.5) * TILE;
    let last = origin.y() + 12.0 * TILE - tuning::PLAYER_BODY_RADIUS;
    for step in 0..=16 {
        let degrees = f64::from(step) * 5.0;
        let turned = deg_to_rad(degrees);
        let way = Vec2::new(-cos(turned), sin(turned));
        for runs in [false, true] {
            let mut y = first.y();
            while y <= last {
                let mut walker = Walker::at(Vec2::new(first.x(), y));
                let (mut was, mut still, mut on) = (walker.place(), 0, false);
                for _ in 0..66 {
                    walker.step(&here, way, runs);
                    let now = walker.place();
                    if (now.x() - origin.x()) / TILE < 6.0 {
                        on = true;
                        break;
                    }
                    still = if now.distance_to(was) < 0.5 {
                        still + 1
                    } else {
                        0
                    };
                    assert!(
                        still < 3,
                        "{degrees} degrees from {y}, running {runs}: at {now:?}"
                    );
                    was = now;
                }
                assert!(on, "{degrees} degrees from {y}, running {runs}");
                y += 4.0;
            }
        }
    }
}

/// Where the fire of the left stairs stands.
fn the_fire(building: &Building) -> Vec2 {
    the_fires_body(building).at
}

/// What the fire of the left stairs is for her body: its row's ground where its plan stands it.
fn the_fires_body(building: &Building) -> Solid {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.building_fire();
    let plans = building.plans_of_the_building(&rows);
    let plan = plans.iter().find(|plan| plan.row_id() == row.id());
    Solid {
        at: plan.expect("a fire").placed_at(),
        axis: Vec2::RIGHT,
        shape: SolidShape::Ground(row.ground_shape().expect("a body")),
        of: SolidOf::City,
    }
}

/// The ground before the fire whose upper edge leads her past it: from 31 px above the fire's middle to the foot of its
/// tile, and two tiles to the left of it.
fn burning_before(fire: Vec2) -> Rect {
    Rect::new(fire.x() - 16.0 - 64.0, fire.y() - 31.0, 96.0, 47.0)
}

/// She holds `way` until she stands still or `ticks` have gone.
fn hold(walker: &mut Walker, building: &Building, way: Vec2, runs: bool, ticks: usize) {
    let mut still = 0;
    for _ in 0..ticks {
        let was = walker.place();
        walker.step(building, way, runs);
        still = if walker.place().distance_to(was) < 0.1 {
            still + 1
        } else {
            0
        };
        if still > 5 {
            break;
        }
    }
}

/// **Every line on the stairs leads past the fire**: she keeps the line she came onto a flight by, so from anywhere on the
/// landing at its top one way held down and then a press up has her in the door above the fire, and from anywhere below
/// that door the same has her back up in the one she came by.
#[test]
fn every_line_on_the_burning_stairs_leads_past_the_fire() {
    let here = building();
    let fire = the_fires_body(&here);
    let origin = corner(&here, "left");
    let radius = tuning::PLAYER_BODY_RADIUS;
    let door = |x: i32, y: i32| here.world_to_tile(middle(&here, "left", x, y));
    // The landing's column, its first row and its foot, the way off it, and the door that way leads to.
    let landings = [
        (1, 2.0 * TILE, 4.0 * TILE - radius, 1.0, door(8, 7)),
        (
            8,
            7.5 * TILE,
            fire.at.y() - origin.y() - 45.0,
            -1.0,
            door(1, 1),
        ),
    ];
    let mut lines = 0;
    for (column, first, last, side, to) in landings {
        for degrees in [-45.0, 0.0, 20.0, 45.0] {
            let turned = deg_to_rad(degrees);
            let way = Vec2::new(side * cos(turned), side * sin(turned));
            for runs in [false, true] {
                let mut y = first;
                while y <= last {
                    let x = (f64::from(column) + 0.5) * TILE;
                    let mut walker = Walker::beside(&fire, origin + Vec2::new(x, y));
                    hold(&mut walker, &here, Vec2::new(side, 0.0), runs, 8);
                    hold(&mut walker, &here, way, runs, 150);
                    let stood = walker.place() - origin;
                    let mut is_there = here.world_to_tile(walker.place()) == to;
                    for _ in 0..30 {
                        if is_there {
                            break;
                        }
                        walker.step(&here, Vec2::new(0.0, -1.0), runs);
                        is_there = here.world_to_tile(walker.place()) == to;
                    }
                    assert!(
                        is_there,
                        "from {x},{y} at {degrees} degrees, running {runs}: she stands at {stood:?}"
                    );
                    lines += 1;
                    y += 2.0;
                }
            }
        }
    }
    assert!(lines > 250, "{lines}");
}

/// The steps that burn below the fire: from the foot of its tile 110 px down and 128 px to its left.
fn burning_below(fire: Vec2) -> Rect {
    Rect::new(fire.x() - 16.0 - 128.0, fire.y() + 16.0, 160.0, 110.0)
}

/// How far to each side of her feet and how high over them she is drawn, both parents, and how far below her feet no
/// flame may come either.
const HER_HALF_WIDTH: f64 = 10.0;
const HER_HEIGHT: f64 = 46.0;
const BEHIND_HER_FEET: f64 = 3.0;

/// The pictures of one round of the flames on the stairs, each with where the fire's look lays it.
fn flames_on_the_stairs(fire: Vec2) -> Vec<(String, Rect)> {
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let pictures = FakePictures(
        (0..8)
            .map(|frame| {
                let name = format!("illustrated/escape-rooms/fire_{frame}");
                let size = drawn_art::picture(&name).size();
                (name, size)
            })
            .collect(),
    );
    let mut one = EventSeen::of(&EventNow::standing(rows.building_fire(), fire));
    (0..8)
        .map(|frame| {
            one.age = (f64::from(frame) + 0.5) / 10.0;
            let mut list = DrawList::default();
            list.begin(PictureNow::default());
            FireLook.draw(&one, 1.0, &pictures, &mut list);
            let flames: Vec<_> = list
                .drawn()
                .iter()
                .filter_map(|drawn| match drawn.what {
                    Shape::Picture { picture, on, .. } => {
                        Some((pictures.name(picture).to_owned(), on))
                    }
                    _ => None,
                })
                .collect();
            assert_eq!(flames.len(), 1, "picture {frame} of the stairs' fire");
            flames[0].clone()
        })
        .collect()
}

/// No flame of any picture of the loop is over her or behind her feet where she stands at `at`.
fn assert_no_flame_over_her(at: Vec2, fire: Vec2) {
    let flames = flames_on_the_stairs(fire);
    let names: std::collections::BTreeSet<_> = flames.iter().map(|(name, _)| name).collect();
    assert_eq!(names.len(), 8, "every picture of the loop is asked about");
    for (name, on) in &flames {
        let art = drawn_art::picture(name);
        assert_eq!(on.size, art.size(), "{name} is laid at its own size");
        let corner = at - Vec2::new(HER_HALF_WIDTH, HER_HEIGHT) - on.position;
        let over_her = (
            corner.x() as i64,
            corner.y() as i64,
            (2.0 * HER_HALF_WIDTH) as i64,
            (HER_HEIGHT + BEHIND_HER_FEET) as i64,
        );
        assert_eq!(
            art.rect_within(over_her, 1),
            None,
            "{name} is over her, {:?} from the fire's foot",
            at - fire
        );
    }
}

/// Whoever comes up the burning stairs from the lobby is held below the lowest flame, whichever way they lean there, and
/// can turn round and go down.
#[test]
fn the_steps_below_the_fire_stop_her_and_let_her_go_back() {
    let here = building();
    let fire = the_fire(&here);
    let burning = burning_below(fire).grow(tuning::PLAYER_BODY_RADIUS - 1.0);
    // The landing below the stairs' door to the lobby.
    let start = middle(&here, "left", 1, 16);
    let diagonal = std::f64::consts::FRAC_1_SQRT_2;
    let mut walker = Walker::at(start);
    for way in [
        Vec2::new(1.0, 0.0),
        Vec2::new(diagonal, -diagonal),
        Vec2::new(diagonal, diagonal),
        Vec2::new(0.0, -1.0),
    ] {
        let (mut was, mut ticks) = (walker.place(), 0);
        while ticks < 600 && (ticks < 30 || walker.place().distance_to(was) > 0.01) {
            was = walker.place();
            walker.step(&here, way, false);
            assert!(
                !burning.has_point(walker.place()),
                "{way:?}: {:?}",
                walker.place()
            );
            ticks += 1;
        }
        let at = walker.place();
        assert!(ticks < 600, "{way:?}: still going at {at:?}");
        assert!(at.distance_to(start) > 4.0 * TILE, "{way:?}: {at:?}");
        assert_no_flame_over_her(at, fire);
    }
    for _ in 0..90 {
        walker.step(&here, Vec2::new(-1.0, 0.0), false);
    }
    assert!(
        walker.place().y() > fire.y() + 5.0 * TILE,
        "{:?}",
        walker.place()
    );
}

/// Whether `at` lies inside one of the walls near it.
fn is_in_a_wall(building: &Building, at: Vec2) -> bool {
    let mut near = SolidNearHer::new();
    building.solid_within(Rect::at(at, Vec2::ZERO).grow(1.0), &mut near);
    near.iter().any(|solid| match &solid.shape {
        SolidShape::Rectangle(half) => {
            let off = at - solid.at;
            off.x().abs() < half.x() && off.y().abs() < half.y()
        }
        SolidShape::Outline(corners) => polygons::is_inside(at - solid.at, corners),
        other => panic!("a wall of {other:?}"),
    })
}

/// From every tile of floor she can come to, run eight ways: no wall lets her in, and nothing takes her out of the part
/// she is in.
#[test]
fn no_wall_of_the_building_lets_her_through() {
    let here = building();
    let size = here.size_in_tiles();
    let fire = the_fire(&here);
    let burning = [burning_before(fire), burning_below(fire)];
    let diagonal = std::f64::consts::FRAC_1_SQRT_2;
    let mut asked = 0;
    for y in 0..size.y {
        for x in 0..size.x {
            let tile = Cell::new(x, y);
            let start = here.tile_to_world(tile);
            if !here.is_walkable(tile) || burning.iter().any(|ground| ground.has_point(start)) {
                continue;
            }
            for (dx, dy) in [
                (1.0, 0.0),
                (-1.0, 0.0),
                (0.0, 1.0),
                (0.0, -1.0),
                (diagonal, diagonal),
                (-diagonal, diagonal),
                (diagonal, -diagonal),
                (-diagonal, -diagonal),
            ] {
                let mut walker = Walker::at(start);
                for _ in 0..20 {
                    walker.step(&here, Vec2::new(dx, dy), true);
                    let at = walker.place();
                    assert!(
                        !is_in_a_wall(&here, at),
                        "from {tile:?} by {dx},{dy}: {at:?}"
                    );
                    assert_eq!(here.part_at(at), here.part_at(start));
                }
                asked += 1;
            }
        }
    }
    assert!(asked > 1000, "{asked}");
}

/// The keys of one who walks `leg` tile by tile, `next` the one she is heading for; none held at its end.
fn toward(building: &Building, at: Vec2, leg: &[Cell], next: &mut usize) -> Vec2 {
    let Some(tile) = leg.get(*next) else {
        return Vec2::ZERO;
    };
    let off = building.tile_to_world(*tile) - at;
    // On a flight a press goes along the slope and keeps her line, so what matters there is how far along it she is.
    let is_on_a_flight = building.slope_dir_at(at) != 0;
    let left = if is_on_a_flight {
        off.x().abs()
    } else {
        off.length()
    };
    if left < 12.0 {
        *next += 1;
    }
    let heading = if is_on_a_flight && off.x().abs() > 2.0 {
        Vec2::new(off.x().signum(), 0.0)
    } else {
        off.normalized()
    };
    press_for(building, heading)
}

/// **Nobody is stuck in the building**: from every place she can stand in, the way out is walked to its next door, whichever
/// line on the stairs and whichever end of a hallway she begins at. A door puts her down in one of those places again, so
/// this is the whole way to the street.
#[test]
fn from_every_place_in_the_building_she_gets_to_the_next_door_of_the_way_out() {
    const EVERY: usize = 8;
    let here = building();
    let fire = the_fires_body(&here);
    let burning = [burning_before(fire.at), burning_below(fire.at)];
    let burning = burning.map(|ground| ground.grow(tuning::PLAYER_BODY_RADIUS));
    let mut shut = base::OrderedSet::new();
    shut.insert(here.world_to_tile(fire.at));
    let size = here.size_in_tiles();
    let mut asked = 0;
    let tiles = (0..size.y).flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)));
    for tile in tiles.filter(|tile| here.is_walkable(*tile)) {
        let legs = here.way_out(tile, &shut);
        // None from the door the way out ends on, and none from the fire's own tile, where nobody stands.
        let Some(leg) = legs.first() else {
            continue;
        };
        let to = *leg.last().expect("a leg has tiles");
        for (across, down) in (0..32)
            .step_by(EVERY)
            .flat_map(|x| (0..32).step_by(EVERY).map(move |y| (x, y)))
        {
            let start = here.tile_to_world(tile)
                + Vec2::new(
                    f64::from(across as i32) - 16.0,
                    f64::from(down as i32) - 16.0,
                );
            if burning.iter().any(|ground| ground.has_point(start)) {
                continue;
            }
            let mut walker = Walker::beside(&fire, start);
            walker.step(&here, Vec2::ZERO, false);
            if walker.place().distance_to(start) > 0.5 {
                // No room for her there: she is moved out of a wall.
                continue;
            }
            let mut next = 1;
            let mut ticks = 0;
            while here.world_to_tile(walker.place()) != to {
                let way = toward(&here, walker.place(), leg, &mut next);
                walker.step(&here, way, false);
                ticks += 1;
                assert!(
                    ticks < 300,
                    "from {start:?} to {to:?}: she stands at {:?}",
                    walker.place()
                );
            }
            asked += 1;
        }
    }
    assert!(asked > 1500, "{asked}");
}

/// From her own door to the exit on her own feet: down the left stairs, across the floor below the fire, down the right
/// stairs, through the lobby and the basement, each door taking her as she steps on it.
#[test]
fn she_walks_from_her_door_out_of_the_building() {
    let here = building();
    let fire = the_fire(&here);
    let mut shut = base::OrderedSet::new();
    shut.insert(here.world_to_tile(fire));
    let legs = here.way_out(here.world_to_tile(here.start()), &shut);
    assert_eq!(legs.len(), 6);
    let mut walker = Walker::at(here.start());
    let mut doors = Doors::new(&here);
    let mut told = Vec::new();
    for (number, leg) in legs.iter().enumerate() {
        let mut next = 1;
        let came = told.len();
        for tick in 0.. {
            assert!(
                tick < 900,
                "leg {number}: at {:?} for {:?}",
                walker.place(),
                leg[next.min(leg.len() - 1)]
            );
            let way = toward(&here, walker.place(), leg, &mut next);
            walker.step(&here, way, false);
            doors.picture(&here, walker.place(), false, STEP, &mut told);
            if told.len() > came {
                break;
            }
        }
        match &told[came] {
            Told::CameThroughADoor { at, look, .. } => {
                walker.her.carry_out(&[HerOrder::ResetAt(*at, *look)]);
            }
            Told::ReachedTheExit => assert_eq!(number, legs.len() - 1),
            other => panic!("{other:?}"),
        }
    }
    assert_eq!(told.last(), Some(&Told::ReachedTheExit));
}
