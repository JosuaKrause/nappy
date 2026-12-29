//! Over many cities: does a second calm area stay reachable when the straight way and the way behind her are shut?
use super::{Laid, key, laid, name, rig, say, segment_rect};
use base::{Cell, CellRect, RunTrace, StreetId, Vec2};
use facts::{CityNow, Mover, Tile, TutorialRoute, WorldMap as _};
use ports::LessonRoutes as _;
use routes::{LaidWalks, routes_for_day};
use rows::day_spec::TutorialWalk;
use rows::fixture::Kind;
use std::collections::{BTreeSet, VecDeque};
use std::rc::Rc;
use the_game::{City, Made};

type Tiles = BTreeSet<(i32, i32)>;

fn add(to: &mut Tiles, rect: CellRect) {
    to.extend(rect.cells().map(|c| (c.x, c.y)));
}

/// How many calm areas but the tutorial's are walked to from her door on sidewalks, off `shut`.
fn others(city: CityNow<'_>, route: &TutorialRoute, shut: &Tiles) -> usize {
    let no = Cell::new(-1, -1);
    let map = city.map;
    let mover = Mover::of(Mover::GROUND | Mover::CLOSED);
    let may = |tile: Cell| {
        city.in_bounds(tile)
            && city.passable(tile, mover)
            && !shut.contains(&(tile.x, tile.y))
            && !route.kept_ground().has(&tile)
            && (map.lattice().junction_at(tile) != no
                || !(Tile::is_road(city.tile_at(tile))
                    || map.main_road_corridor() >= 0
                        && map.street_kind_at(true, tile) == base::StreetKind::Main))
    };
    let door = city.world_to_tile(map.doorstep_world_position());
    let mut seen: Tiles = [(door.x, door.y)].into();
    let mut queue = VecDeque::from([door]);
    while let Some(at) = queue.pop_front() {
        // A park is no way through.
        if Tile::is_calm(city.tile_at(at)) {
            continue;
        }
        for d in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
            let next = at + d;
            if !seen.contains(&(next.x, next.y)) && may(next) {
                seen.insert((next.x, next.y));
                queue.push_back(next);
            }
        }
    }
    city.calm_areas()
        .iter()
        .filter(|area| area.block != route.park_block())
        .filter(|area| area.rect.cells().any(|t| Tile::is_calm(city.tile_at(t)) && seen.contains(&(t.x, t.y))))
        .count()
}

/// The day's branches but the tutorial's with `shut` kept off every one of them.
fn branches(city: CityNow<'_>, route: &TutorialRoute, shut: &Tiles) -> usize {
    let mut found = route.found().clone();
    for (x, y) in shut {
        found.kept_ground.insert(Cell::new(*x, *y));
    }
    let route = TutorialRoute::laid(found, city.map);
    let tree = routes_for_day(city, 1, Some(&route));
    tree.branches().iter().filter(|b| b.area != route.park_block()).count()
}

fn half(rect: CellRect, near: Vec2, city: CityNow<'_>, horizontal: bool) -> CellRect {
    let (mut a, mut b) = (rect, rect);
    if horizontal {
        a.size.x /= 2;
        b.position.x += rect.size.x - a.size.x;
        b.size.x = a.size.x;
    } else {
        a.size.y /= 2;
        b.position.y += rect.size.y - a.size.y;
        b.size.y = a.size.y;
    }
    let d = |r: CellRect| city.tile_rect_to_world(r).center().distance_to(near);
    if d(a) < d(b) { a } else { b }
}

pub fn over(cities: std::ops::RangeInclusive<i64>) {
    let made = Rc::new(Made::of(&the_game::table_of_the_checkout()).expect("the table"));
    let config = the_game::run_config("day=1");
    for seed in cities {
        let whole = City::of_a_seed(seed, &config, &made, &mut RunTrace::new()).expect("a city");
        let city = whole.now();
        let walks = LaidWalks::on(city);
        let route = walks.route_for(TutorialWalk::First).expect("a walk").clone();
        let l: Laid = laid(&route);
        let lattice = city.map.lattice();
        let j0 = super::box_px(city, l.j0);
        let door = city.map.doorstep_world_position();
        let mut line = format!("FIT {seed} {}{}", if l.across.x > 0 { "east" } else { "west" }, if l.turn.y > 0 { "down" } else { "up" });
        // The three streets: what they are and what could stand in the mouth of the first.
        for street in &l.direct {
            let segment = city.map.street_network().by_key(*street).expect("a street");
            let trees = city.map.fixtures().streets_with(Kind::StreetTree).has(street);
            let rect = segment.tile_rect();
            let alley = city.map.alley_lots().iter().any(|lot| lot.grow(1).intersects(rect));
            line += &format!(
                " {}:{}{}{}{}{}",
                name(*street),
                if city.map.has_street(*street) { "" } else { "absent" },
                if city.map.is_main_road_segment(segment) { "main" } else { "" },
                if city.map.is_a_precinct(segment) { "precinct" } else { "" },
                if trees { "T" } else { "" },
                if alley { "A" } else { "" },
            );
        }
        let first = segment_rect(city, l.direct[0]);
        let first_near = half(first, j0, city, false);
        // A tree's pit in the near half of the first street.
        let pits = city.map.fixtures().nearest_first(Kind::StreetTree, l.direct[0], j0);
        if let Some(pit) = pits.first() {
            let at = city.tile_to_world(pit.tile());
            let half_box = city.tile_rect_to_world(lattice.box_rect(l.j0)).size.y() * 0.5;
            line += &format!(" pit {:.0} px from the box", (at.y() - j0.y()).abs() - half_box);
        }
        // Behind her: her street from two tiles past her door to its other end.
        let home = segment_rect(city, route.doorstep_street());
        let mut behind = home;
        let door_tile = city.world_to_tile(door);
        if l.across.x > 0 {
            behind.size.x = door_tile.x - 2 - home.position.x;
        } else {
            behind.position.x = door_tile.x + 3;
            behind.size.x = home.end().x - behind.position.x;
        }
        line += &format!(" behind {} of {} tiles", behind.size.x, home.size.x);
        let opposite: StreetId = l.opposite.unwrap_or(key(l.j0, l.j0));
        let other_half = l.opposite.filter(|k| city.map.has_street(*k)).map(|_| half(segment_rect(city, opposite), j0, city, false));
        line += if other_half.is_some() { "" } else { " NO-OPPOSITE" };
        let mut shut = Tiles::new();
        line += &format!(" | today {} b{}", others(city, &route, &shut), branches(city, &route, &shut));
        add(&mut shut, first);
        line += &format!(" | direct {} b{}", others(city, &route, &shut), branches(city, &route, &shut));
        for street in &l.direct {
            add(&mut shut, segment_rect(city, *street));
        }
        line += &format!(" | all three {} b{}", others(city, &route, &shut), branches(city, &route, &shut));
        let mut west = shut.clone();
        add(&mut west, behind);
        line += &format!(" | and behind {} b{}", others(city, &route, &west), branches(city, &route, &west));
        let mut south = shut.clone();
        if let Some(half) = other_half {
            add(&mut south, half);
        }
        line += &format!(" | and opposite {} b{}", others(city, &route, &south), branches(city, &route, &south));
        let _ = first_near;
        // The wished day, laid with the game's own seals: the first street's mouth named the burst main.
        let opens_at_a = {
            let segment = city.map.street_network().by_key(l.direct[0]).expect("a street");
            segment.a() == l.j0
        };
        let mut found = route.found().clone();
        for (x, y) in &shut {
            found.kept_ground.insert(Cell::new(*x, *y));
        }
        if city.map.has_street(l.direct[0]) {
            found.side_street_mouths.push(facts::LessonMouth { street: l.direct[0], opens_at_a });
            found.named_mouths.insert((l.direct[0], opens_at_a), "burst_main_seal".into());
        }
        let wished = TutorialRoute::laid(found, city.map);
        let tree = routes_for_day(city, 1, Some(&wished));
        let run = the_game::run_of(seed, &config);
        let spec = rows::DaySpec::for_day(1, config.day_length_for(1));
        let timing = rows::EventCatalogue::shipped_charger_timing();
        let catalogue = rows::EventCatalogue::new(&timing, &Rc::new(lattice.clone()));
        let mut today = facts::Today::new(city.map);
        today.recompute_calm(city.map, &facts::CityState::new());
        let walk = facts::DayWalk::Routes(Box::new(tree));
        let none = base::OrderedSet::new();
        let no_alleys = base::OrderedSet::new();
        let asked = seals::DayToSeal {
            spec: &spec, walk: &walk, skip_streets: &none, skip_alleys: &no_alleys, tutorial: Some(&wished),
            doors: &[], wall: &[], windows: None, house_doors: None, fires: None, holds_streets: true,
        };
        let sealed = seals::plan_day(asked, &catalogue, city.map, &mut today, &mut run.day_rng(1, "seals"), None);
        for (n, street) in l.direct.iter().enumerate() {
            let rect = city.tile_rect_to_world(segment_rect(city, *street));
            let there: Vec<String> = sealed.iter().filter(|p| rect.has_point(p.body_at())).map(|p| {
                let g = p.shut_ground().bounds(0.0);
                let face = if l.turn.y > 0 { g.position.y() - rect.position.y() } else { rect.end().y() - g.end().y() };
                format!("{} face {face:.0}", p.row_id())
            }).collect();
            let segment = city.map.street_network().by_key(*street).expect("a street");
            let ground = city.tile_at(segment.tile_rect().position + Cell::new(4, 6));
            line += &format!(" | WISH D{} {} {:?}", n + 1, if there.is_empty() { format!("NOTHING on {ground:?} absent {}", !city.map.has_street(*street)) } else { there.join(",") }, city.map.is_a_precinct(segment));
        }
        if seed == 1 {
            for id in ["skip", "scaffolding", "cafe_tables", "market_stall", "delivery_van", "moving_van", "burst_water_main"] {
                let row = catalogue.by_id(id).expect("a row");
                say(&format!("LONG {id}: {:.0} px across the screen, {:.0} up it", row.body().half_along_its_street(false) * 2.0, row.body().half_along_its_street(true) * 2.0));
            }
            let rect = city.tile_rect_to_world(home);
            say(&format!("HOME street {:.0} px long, door {:.0} px from its west end, box {:?} px", rect.size.x(), door.x() - rect.position.x(), city.tile_rect_to_world(lattice.box_rect(l.j0)).size));
        }
        say(&line);
    }
    let _ = rig::STEP;
}
