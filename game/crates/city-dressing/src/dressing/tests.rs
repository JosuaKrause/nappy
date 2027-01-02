use super::*;
use crate::fixtures::tests::{answers, bits, cells_of, recorded, same, summed};
use base::tuning::RUN_LENGTH_DAYS;
use base::{CellRect, Json, Random};
use facts::map::city_draft::{AuthoredScene, Stretch};
use facts::{EventPlan, Mover, ShutGround};
use ports::{
    DaysPlans, Dressing as _, FakePlans, Solid, SolidOf, SolidShape, SolidThings, WhatComesToStand,
};
use rows::{EventCatalogue, EventDef};

pub(crate) mod large;

/// The dressing of a run, whose one map is the whole city.
fn of_a_run(map: &Rc<CityMap>) -> Dressing {
    Dressing::new(Rc::clone(map), Rc::clone(map))
}

#[test]
fn a_late_day_lays_more_than_an_early_one_and_its_solid_heaps_are_on_the_ground() {
    let (map, draft) = recorded(4242, false);
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_day(&mut today, 1, &[], &[], &[]);
    assert!(
        dressing.laid().is_empty(),
        "nothing lies before the fifth day"
    );
    dressing.lay_the_day(&mut today, 6, &[], &[], &[]);
    let early = dressing.laid().len();
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    assert!(dressing.laid().len() > early && early > 0);
    let sacks = &dressing
        .garbage
        .as_ref()
        .expect("the day has its garbage")
        .sacks;
    let heaps: Vec<_> = sacks.placed().filter(|(_, one)| one.stops_her()).collect();
    assert!(!heaps.is_empty(), "large heaps stand on the last day");
    let now = CityNow {
        map: &map,
        today: &today,
    };
    for (_, heap) in &heaps {
        for tile in heap.tiles_under(map.grid()) {
            assert!(now.is_obstructed(tile), "{tile:?}");
        }
    }
    dressing.lay_the_day(&mut today, 1, &[], &[], &[]);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(
        now.obstructed_tiles().is_empty(),
        "the ground is given back"
    );
}

#[test]
fn a_city_on_its_last_day_keeps_every_thing_clear_of_the_next() {
    let (map, draft) = recorded(4245, false);
    let today = draft.so_far().today.clone();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let sites = sacks::sites_on(city, RUN_LENGTH_DAYS);
    assert_eq!(
        sacks::alley_pile_tiles(city, RUN_LENGTH_DAYS),
        sites
            .iter()
            .filter(|site| site.pile && site.in_an_alley)
            .map(|site| site.tile)
            .collect::<Vec<_>>()
    );
    let ground: std::collections::BTreeSet<i64> = (0..map.size_in_tiles().x)
        .flat_map(|x| (0..map.size_in_tiles().y).map(move |y| Cell::new(x, y)))
        .map(|tile| ground::ground_of(city, tile, i64::from(RUN_LENGTH_DAYS as u32)))
        .collect();
    assert!(ground.contains(&rows::ground_tiles::SIDEWALK_KERB_MAIN_E));
    assert!(ground.contains(&rows::ground_tiles::ROAD_CRACKED_BROKEN_A));
}

/// Made-up ground kept free and kept open: a rect before every so many sidewalk tiles with a wall behind them.
fn kept(city: CityNow<'_>, every: i32, size: Vec2) -> Vec<Rect> {
    let across = city.map.size_in_tiles();
    let mut found = Vec::new();
    for y in 0..across.y {
        for x in 0..across.x {
            let tile = Cell::new(x, y);
            if (x * 7 + y * 13) % every == 0 && sacks::wall_behind(city, tile) != Cell::ZERO {
                found.push(Rect::at(city.tile_to_world(tile) - size * 0.5, size));
            }
        }
    }
    found
}

/// Each thing that is out, in the order it was stood: its number, its name, its place and its site's tile.
fn things(dressing: &Dressing) -> Vec<(bool, Vec<Cell>, String)> {
    let grid = dressing.shown.grid();
    let sacks = &dressing
        .garbage
        .as_ref()
        .expect("the day has its garbage")
        .sacks;
    sacks
        .placed()
        .map(|(_, thing)| {
            let name = thing.picture().rsplit('/').next().expect("a name");
            let line = format!("{name} {} {}", bits(thing.at), cells_of([thing.site.tile]));
            let stops = thing.stops_her();
            let under = if stops {
                thing.tiles_under(grid)
            } else {
                Vec::new()
            };
            (stops, under, line)
        })
        .collect()
}

/// Made-up plans where every so many things lie, of these rows in turn; the last walks.
fn plans(
    rows: &EventCatalogue,
    out: &[(bool, Vec<Cell>, String)],
    places: &[Vec2],
) -> Vec<EventPlan> {
    const ROWS: [&str; 6] = [
        "market_stall",
        "delivery_van",
        "construction",
        "cafe_tables",
        "burnt_shell",
        "dog_walker",
    ];
    let mut found: Vec<EventPlan> = Vec::new();
    for (index, ((stops_her, _, _), &place)) in out.iter().zip(places).enumerate() {
        if index % 9 != 0 && !(*stops_her && index % 2 == 0) {
            continue;
        }
        let id = ROWS[found.len() % ROWS.len()];
        let row = rows.by_id(id).expect("a row of the catalogue");
        let at = place + Vec2::new((found.len() % 5) as f64 * 7.0 - 14.0, 3.0);
        let route = [at - Vec2::new(96.0, 0.0), at + Vec2::new(96.0, 0.0)];
        let route: &[Vec2] = if id == "dog_walker" { &route } else { &[] };
        found.push(EventPlan::new(&row, at, route));
    }
    found
}

fn places_of(dressing: &Dressing) -> Vec<Vec2> {
    let sacks = &dressing
        .garbage
        .as_ref()
        .expect("the day has its garbage")
        .sacks;
    sacks.placed().map(|(_, thing)| thing.at).collect()
}

fn lines_of(things: &[(bool, Vec<Cell>, String)]) -> Vec<String> {
    things.iter().map(|(_, _, line)| line.clone()).collect()
}

/// Every tile's piece of ground, a line a row.
fn the_ground_of(
    dressing: &Dressing,
    map: &CityMap,
    today: &Today,
    of: &str,
    day: u32,
) -> Vec<String> {
    let city = CityNow { map, today };
    let size = map.size_in_tiles();
    (0..size.y)
        .map(|y| {
            let row: Vec<String> = (0..size.x)
                .map(|x| {
                    let piece = dressing.ground_of(city, Cell::new(x, y), day);
                    piece.to_string()
                })
                .collect();
            let hash = base::hash::hash_text(&row.join(" "));
            format!("ground {of} {day} {y} {hash}")
        })
        .collect()
}

fn before_the_large_heaps(map: &Rc<CityMap>, today: &Today, seed: i64) -> String {
    let city = CityNow { map, today };
    let free = kept(city, 23, Vec2::new(32.0, 40.0));
    let heaps = of_a_run(map).before_a_large_heap(today, &free);
    let hash = base::hash::hash_text(&cells_of(heaps.iter().copied()));
    format!("before {seed} {} {hash}", heaps.len())
}

/// The ground's pieces, the piles, the sacks and the litter of a day of a city, with and without plans, as
/// `dressing.gd` writes them.
fn a_day_of(
    map: &Rc<CityMap>,
    today: &Today,
    seed: i64,
    rows: &EventCatalogue,
    day: u32,
) -> Vec<String> {
    let mut ground = of_a_run(map);
    let mut now = today.clone();
    let city = CityNow { map, today };
    let mut lines = the_ground_of(&ground, map, today, &seed.to_string(), day);
    let piles = ground.alley_piles(city, day);
    let hash = base::hash::hash_text(&cells_of(piles.iter().copied()));
    lines.push(format!("piles {seed} {day} {} {hash}", piles.len()));

    let kept_free = kept(city, 23, Vec2::new(32.0, 40.0));
    let kept_open = kept(city, 17, Vec2::new(2.0, 32.0));
    let day_long = i64::from(day);
    ground.lay_the_day(&mut now, day_long, &[], &kept_free, &kept_open);
    let out = things(&ground);
    let written = lines_of(&out);
    lines.push(format!("sacks {seed} {day} {}", summed(&written)));
    for (index, line) in written.iter().enumerate().step_by(25) {
        lines.push(format!("sack {seed} {day} {index} {line}"));
    }
    let under: Vec<String> = out
        .iter()
        .filter(|(stops, _, _)| *stops)
        .map(|(_, under, _)| cells_of(under.iter().copied()))
        .collect();
    lines.push(format!("under {seed} {day} {}", summed(&under)));
    let litter: Vec<String> = ground
        .litter
        .iter()
        .map(|&(picture, at)| format!("{picture} {}", bits(at)))
        .collect();
    lines.push(format!("litter {seed} {day} {}", summed(&litter)));
    for (index, line) in litter.iter().enumerate().step_by(100) {
        lines.push(format!("piece {seed} {day} {index} {line}"));
    }

    let made = plans(rows, &out, &places_of(&ground));
    let mut at_dawn = of_a_run(map);
    let mut dawn = today.clone();
    at_dawn.lay_the_day(&mut dawn, day_long, &made, &kept_free, &kept_open);
    let written = lines_of(&things(&at_dawn));
    lines.push(format!(
        "dawn {seed} {day} {} {}",
        made.len(),
        summed(&written)
    ));
    let mut walked = FakePlans::default();
    let ids: Vec<_> = made.into_iter().map(|plan| walked.add(plan)).collect();
    for (index, id) in ids.into_iter().enumerate() {
        if index % 3 == 1 {
            walked.today_mut(id).spend();
        }
        ground.make_way_for(WhatComesToStand::Plan(id), &walked, &mut now);
    }
    let mut written = lines_of(&things(&ground));
    written.sort();
    lines.push(format!("after {seed} {day} {}", summed(&written)));
    lines
}

/// The tags of the run over the walls of a city, as `dressing.gd` writes them.
fn the_tags_of(map: &Rc<CityMap>, today: &Today, seed: i64) -> Vec<String> {
    let city = CityNow { map, today };
    let size = map.size_in_tiles();
    let mut cells = Vec::new();
    for y in 0..size.y {
        for x in 0..size.x {
            let tile = Cell::new(x, y);
            if (x + y * 3) % 5 == 0 && sacks::wall_behind(city, tile) == Cell::UP {
                cells.push(tile);
            }
        }
    }
    let home = map.home_tile_rect();
    let door = Cell::new(home.position.x, home.end().y);
    let mut draws = Random::new(base::hash::hash_text(&format!("graffiti-ask:{seed}")));
    let mut dressing = of_a_run(map);
    dressing.lay_the_tags(GraffitiPlaces::of(&cells, door, &mut draws));
    let mut lines = vec![format!("cells {seed} {} {}", cells.len(), cells_of([door]))];
    for progress in [0, 1, 2, 5, 8, 9] {
        dressing.count_the_tasks(progress);
        let tags: Vec<String> = cells
            .iter()
            .filter_map(|&tile| {
                let tag = dressing.tag_at(tile)?;
                let sign = tag.sign as i32;
                let shift = tag.shift as i64;
                Some(format!(
                    "{}:{sign}:{}:{shift}",
                    cells_of([tile]),
                    tag.picture
                ))
            })
            .collect();
        let standing = dressing.standing();
        lines.push(format!(
            "tags {seed} {progress} {standing} {}",
            tags.join(" ")
        ));
    }
    let bare = cells
        .iter()
        .copied()
        .filter(|&tile| dressing.keeps_bare(tile));
    lines.push(format!("bare {seed} {}", cells_of(bare)));
    lines
}

#[test]
fn the_old_game_lays_the_same_on_three_cities_on_four_days() {
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (map, draft) = recorded(seed, uneven);
        let lattice = Rc::new(draft.so_far().map.lattice().clone());
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let map = Rc::new(map);
        let today = draft.so_far().today.clone();
        let mut ours = Vec::new();
        for day in [1, 5, 9, 14] {
            ours.extend(a_day_of(&map, &today, seed, &rows, day));
        }
        ours.push(before_the_large_heaps(&map, &today, seed));
        ours.extend(the_tags_of(&map, &today, seed));
        let mut theirs = answers(&format!("city-{seed}.txt"));
        theirs.retain(|line| !line.starts_with("walk ") && !line.starts_with("fixture "));
        same(&ours, &theirs);
    }
}

/// A scene that lays a stretch lists its own garbage and litter, and the day rolls none. The kinds are the scene
/// file's words.
#[test]
fn a_scene_lays_what_it_lists_and_nothing_of_the_days_own() {
    let (map, mut draft) = recorded(4242, false);
    let size = map.size_in_tiles();
    let today = draft.so_far().today.clone();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let fronts: Vec<Vec2> = sacks::sites_on(city, RUN_LENGTH_DAYS)
        .iter()
        .filter(|site| !site.in_an_alley)
        .step_by(40)
        .take(3)
        .map(|site| city.tile_to_world(site.tile))
        .collect();
    let listed = |kind: &str, at: Vec2| {
        let text = format!(r#"{{"kind":"{kind}","at":[{},{}]}}"#, at.x(), at.y());
        Json::parse(&text).expect("JSON")
    };
    let stretch = Stretch {
        props: vec![
            listed("sack", fronts[0]),
            listed("bench", fronts[1]),
            listed("sack_pile", fronts[2]),
        ],
        litter: vec![listed("cup", fronts[1]), listed("gold", fronts[1])],
        // The whole city is the stretch here, so that nothing of it is void.
        tiles: (0..size.y)
            .flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)))
            .map(|tile| (tile, city.tile_at(tile)))
            .collect(),
        ..Stretch::default()
    };
    draft.lay_a_scene(AuthoredScene {
        window: CellRect::new(0, 0, size.x, size.y),
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let scene = Rc::new(draft.finish());
    let mut today = today.clone();
    let mut dressing = Dressing::new(Rc::clone(&scene), Rc::new(scene.whole_city()));
    assert!(dressing.before_a_large_heap(&today, &[]).is_empty());
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let names: Vec<&str> = dressing
        .laid()
        .iter()
        .map(|(name, _)| name.rsplit('/').next().expect("a name"))
        .collect();
    assert_eq!(names.len(), 3, "{names:?}");
    assert_eq!(names[0], "litter_cup");
    assert!(names[1].starts_with("heap"), "piles go first: {names:?}");
    assert!(names[2].starts_with("sack_"), "{names:?}");
    assert_eq!(dressing.laid()[0].1, fronts[1]);
}

/// A plan laid after dawn moves what lies on it, whether it has a number or not.
#[test]
fn what_lies_where_a_plan_is_laid_after_dawn_gives_way() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let places = places_of(&dressing);
    let stands = EventPlan::as_it_stands(&row, places[0], Vec2::RIGHT);
    let mut walked = FakePlans::default();
    let id = walked.add(EventPlan::new(&row, places[1], &[]));
    dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &walked, &mut today);
    dressing.make_way_for(WhatComesToStand::Plan(id), &walked, &mut today);
    let now = places_of(&dressing);
    assert!(!now.contains(&places[0]) && !now.contains(&places[1]));
    assert!(!dressing.laid().iter().any(|&(_, at)| at == places[0]));
}

/// Yesterday's garbage knows yesterday's plans by their numbers. A day whose plans are being made, one told after
/// another before anything is laid, has none of it in the way.
#[test]
fn a_day_begins_with_yesterdays_garbage_gone_and_its_plans_are_told_one_by_one() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_tags(GraffitiPlaces::of(
        &[Cell::new(40, 40)],
        Cell::new(3, 4),
        &mut Random::new(1),
    ));
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS - 1, &[], &[], &[]);
    let yesterday: Vec<EventPlan> = places_of(&dressing)
        .into_iter()
        .step_by(4)
        .map(|at| EventPlan::new(&row, at, &[]))
        .collect();
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS - 1, &yesterday, &[], &[]);
    let heaps = places_of(&dressing);
    assert!(!today_is_clear(&map, &today) && !dressing.laid().is_empty());

    dressing.begin_the_day(&mut today);
    assert!(today_is_clear(&map, &today), "the ground is given back");
    assert!(dressing.laid().is_empty());
    assert!(dressing.has_a_place_at(Cell::new(40, 40)), "the tags stay");
    let mut plans = FakePlans::default();
    for &at in heaps.iter().take(40) {
        let id = plans.add(EventPlan::new(&row, at, &[]));
        dressing.make_way_for(WhatComesToStand::Plan(id), &plans, &mut today);
    }
    assert!(dressing.laid().is_empty() && today_is_clear(&map, &today));

    let mut anew = of_a_run(&map);
    let mut ground = draft.so_far().today.clone();
    for (laid, now) in [(&mut dressing, &mut today), (&mut anew, &mut ground)] {
        laid.lay_the_day(now, RUN_LENGTH_DAYS, &[], &[], &[]);
    }
    assert_eq!(dressing.laid(), anew.laid(), "yesterday leaves nothing");
}

fn today_is_clear(map: &CityMap, today: &Today) -> bool {
    CityNow { map, today }.obstructed_tiles().is_empty()
}

/// Solid on the day is the ground under the heaps that stand, all of it and no more.
fn the_solid_ground_is_that_of_the_heaps(map: &CityMap, today: &Today, dressing: &Dressing) {
    let by_place = |tile: &Cell| (tile.y, tile.x);
    let mut under: Vec<Cell> = things(dressing)
        .into_iter()
        .flat_map(|(_, under, _)| under)
        .collect();
    under.sort_by_key(by_place);
    under.dedup();
    let city = CityNow { map, today };
    let mut solid: Vec<Cell> = city
        .obstructed_tiles()
        .iter()
        .map(|(tile, _)| *tile)
        .collect();
    solid.sort_by_key(by_place);
    assert_eq!(under, solid);
}

/// A courtyard that becomes another block opens its passage at a second end, and a mark may stand there from then on.
/// The city's number is changed until the day rolls something onto such a tile, a heap in one and litter in another.
#[test]
fn nothing_lies_over_a_mark_that_moved_since_the_city_was_laid() {
    let (map, draft) = recorded(4247, true);
    let day = RUN_LENGTH_DAYS - 1;
    let now = large::painted(&map, draft.so_far().today, day);
    let marks = ChalkMarks::of(CityNow {
        map: &map,
        today: &now,
    });
    let before = map.chalk_marks();
    assert!(marks.tiles().iter().any(|&tile| !before.may_stand_on(tile)));
    let hidden = |name: &str, at: Vec2| {
        if name.contains("litter") {
            return marks.is_hidden_by(Rect::at(at, Vec2::ZERO).grow(11.0));
        }
        let (name, size) = sacks::tests::picture_of(name);
        let corner = at - rows::trash_kit::ground_point(name);
        marks.is_hidden_by(Rect::at(corner, size))
    };
    let moved: Vec<Vec2> = marks
        .tiles()
        .iter()
        .filter(|&&tile| !before.may_stand_on(tile))
        .map(|&tile| map.grid().middle_of(tile))
        .collect();
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(map.lattice().clone()),
    );
    // One who stands on ground: a sack or a small heap gives way to nobody else.
    let row = rows.by_id("busker").expect("a row of the catalogue");
    let (mut heaps, mut litter) = (0, 0);
    for number in 1..120 {
        if heaps > 2 && litter > 0 {
            break;
        }
        let mut other = draft.clone();
        other.generated_from(number);
        let map = Rc::new(other.finish());
        let city = CityNow {
            map: &map,
            today: &now,
        };
        let rolled = litter::placed(city, day, before);
        let litter_there = rolled.iter().any(|&(name, at)| hidden(name, at));
        let heap_there = sacks::sites_on(city, day)
            .iter()
            .any(|site| marks.may_stand_on(site.tile) && !before.may_stand_on(site.tile));
        if !litter_there && !heap_there && number > 25 {
            continue;
        }
        litter += i32::from(litter_there);
        heaps += i32::from(heap_there);
        let mut dressing = of_a_run(&map);
        let mut walked = now.clone();
        dressing.lay_the_day(&mut walked, day, &[], &[], &[]);
        let none_hides = |dressing: &Dressing| {
            for &(name, at) in dressing.laid() {
                assert!(!hidden(name, at), "{name} at {at:?} in city {number}");
            }
        };
        none_hides(&dressing);
        // And what gives way beside such a mark does not go onto it.
        let plans = FakePlans::default();
        for at in places_of(&dressing) {
            if moved.iter().any(|mark| mark.distance_to(at) < 130.0) {
                let stands = EventPlan::as_it_stands(&row, at, Vec2::RIGHT);
                dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &plans, &mut walked);
                none_hides(&dressing);
            }
        }
    }
    assert!(heaps > 0 && litter > 0, "{heaps} heaps, {litter} litter");
}

/// What she is stopped by is what she sees: a heap that goes takes its ground with it, one after the other until none is
/// left. Whoever puts a figure down on a heap overlooks it, since it gives way.
#[test]
fn a_large_heap_is_solid_until_it_gives_way_and_no_longer() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    the_solid_ground_is_that_of_the_heaps(&map, &today, &dressing);
    let large: Vec<Vec2> = dressing
        .laid()
        .iter()
        .filter(|(name, _)| name.contains("heap_large"))
        .map(|&(_, at)| at)
        .collect();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    assert!(large.len() > 3 && !city.obstructed_tiles().is_empty());
    for (tile, _) in city.obstructed_tiles().iter() {
        assert!(!city.passable(*tile, Mover::of(Mover::BODIES)));
        assert!(city.passable(*tile, Mover::of(Mover::BODIES_THAT_STAY)));
    }
    let plans = FakePlans::default();
    for at in large {
        let stands = EventPlan::as_it_stands(&row, at, Vec2::RIGHT);
        dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &plans, &mut today);
        assert!(!dressing.laid().iter().any(|&(_, there)| there == at));
        the_solid_ground_is_that_of_the_heaps(&map, &today, &dressing);
    }
    assert!(
        today_is_clear(&map, &today),
        "none stands anew as a large one"
    );
}

/// What is sent at her is put down just out of her picture, and the heap beside it reaches into it: what only passes there
/// leaves all of it as it lies, and what stands and waits there does not.
#[test]
fn no_garbage_gives_way_to_what_only_passes_through() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = |id| rows.by_id(id).expect("a row of the catalogue");
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&Rc::new(map));
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let plans = FakePlans::default();
    let laid = dressing.laid().to_vec();
    let mut lay = |row: &Rc<EventDef>, at: Vec2| {
        let plan = EventPlan::as_it_stands(row, at, Vec2::RIGHT);
        dressing.make_way_for(WhatComesToStand::WithNoPlan(&plan), &plans, &mut today);
        dressing.laid().to_vec()
    };
    for passes in [
        row("charging_dog").as_warned(),
        row("loose_dog"),
        row("robber_giving_chase"),
        row("cat_dash"),
    ] {
        for &(_, at) in &laid {
            assert!(lay(&passes, at) == laid, "{} at {at:?}", passes.id());
        }
    }
    let waits = row("alley_robbery");
    let (_, at) = *laid
        .iter()
        .find(|(name, _)| name.contains("sack"))
        .expect("a sack");
    assert!(lay(&waits, at) != laid, "he stands there");

    // A walk of the day's plan is drawn where she is not, and goes over no large heap.
    let (_, at) = *laid
        .iter()
        .find(|(name, _)| name.contains("heap_large"))
        .expect("a large heap");
    let walk = [at - Vec2::new(60.0, 0.0), at + Vec2::new(60.0, 0.0)];
    let mut plans = FakePlans::default();
    let walks = plans.add(EventPlan::new(&row("dog_walker"), walk[0], &walk));
    dressing.make_way_for(WhatComesToStand::Plan(walks), &plans, &mut today);
    assert!(
        !dressing
            .laid()
            .iter()
            .any(|(name, there)| name.contains("heap_large") && *there == at)
    );
}

/// What `dressing` puts on the list of what is solid near her.
fn solid_of(dressing: &Dressing, within: Rect) -> Vec<Solid> {
    let mut out = Vec::new();
    dressing.solid_within(within, &mut out);
    out
}

/// More than any city.
fn everywhere() -> Rect {
    Rect::at(Vec2::ZERO, Vec2::new(100_000.0, 100_000.0))
}

/// Her slide is stopped by the large heaps alone: by each rectangle of each that stands, where it reaches into what is
/// asked about, and by none that has given way.
#[test]
fn she_is_stopped_by_every_rectangle_of_every_large_heap_that_stands() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    assert!(solid_of(&dressing, everywhere()).is_empty());
    dressing.lay_the_day(&mut today, sacks::LARGE_DAY - 1, &[], &[], &[]);
    assert!(
        solid_of(&dressing, everywhere()).is_empty(),
        "heaps, none large"
    );
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let bodies = |dressing: &Dressing| -> Vec<Solid> {
        let garbage = dressing.garbage.as_ref().expect("a day's garbage");
        let large = garbage.sacks.placed().filter(|(_, one)| one.stops_her());
        large
            .flat_map(|(_, heap)| heap.solid())
            .map(|rect| Solid {
                at: rect.position + rect.size * 0.5,
                axis: Vec2::RIGHT,
                shape: SolidShape::Rectangle(rect.size * 0.5),
                of: SolidOf::StreetThing,
            })
            .collect()
    };
    let all = solid_of(&dressing, everywhere());
    assert!(all.len() > 6, "{}", all.len());
    assert_eq!(all, bodies(&dressing));

    let SolidShape::Rectangle(half) = all[0].shape else {
        panic!("a heap is rectangles");
    };
    let left = all[0].at - half;
    let beside = |into: f64| {
        let corner = left - Vec2::new(10.0 - into, 0.0);
        solid_of(&dressing, Rect::at(corner, Vec2::new(10.0, 1.0)))
    };
    assert!(beside(1.0).contains(&all[0]));
    assert!(!beside(-1.0).contains(&all[0]));

    let mut out = vec![all[0].clone()];
    dressing.solid_within(
        Rect::at(left - Vec2::new(9000.0, 9000.0), Vec2::ONE),
        &mut out,
    );
    assert_eq!(out.len(), 1, "what others put there stays");

    let plans = FakePlans::default();
    let large: Vec<Vec2> = dressing
        .laid()
        .iter()
        .filter(|(name, _)| name.contains("heap_large"))
        .map(|&(_, at)| at)
        .collect();
    let mut were = all.len();
    for at in large {
        let stands = EventPlan::as_it_stands(&row, at, Vec2::RIGHT);
        dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &plans, &mut today);
        let now = solid_of(&dressing, everywhere());
        assert!(now.len() <= were, "none anew as a large one");
        assert_eq!(now, bodies(&dressing));
        were = now.len();
    }
    assert_eq!(were, 0);
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    dressing.begin_the_day(&mut today);
    assert!(
        solid_of(&dressing, everywhere()).is_empty(),
        "yesterday's are gone"
    );
}

/// A scene that shows a window of its city has the litter in it alone, and the garbage of the whole city, which leans on
/// no edge of the window. What gives way while she walks stands anew only where the scene shows it.
#[test]
fn a_scene_through_a_window_has_the_litter_of_the_window_and_the_garbage_of_the_city() {
    let (map, mut draft) = recorded(4242, false);
    let mut today = draft.so_far().today.clone();
    let day = RUN_LENGTH_DAYS;
    let mut of_the_city = of_a_run(&Rc::new(map));
    of_the_city.lay_the_day(&mut today.clone(), day, &[], &[], &[]);
    let size = draft.laid().size_in_tiles();
    let window = CellRect::new(size.x / 3, size.y / 3, size.x / 3, size.y / 3);
    draft.lay_a_scene(AuthoredScene {
        window,
        has_exterior: true,
        ..AuthoredScene::default()
    });
    let shown = Rc::new(draft.finish());
    let whole = Rc::new(shown.whole_city());
    let mut dressing = Dressing::new(Rc::clone(&shown), whole);
    dressing.lay_the_day(&mut today, day, &[], &[], &[]);
    let tile_of = |at: Vec2| shown.grid().tile_at(at);
    let inner = CellRect::at(window.position + Cell::ONE, window.size - Cell::new(2, 2));
    let inside = |litter: &[(&'static str, Vec2)]| -> Vec<(&'static str, Vec2)> {
        let of_it = |&(_, at): &(&str, Vec2)| inner.has_cell(tile_of(at));
        litter.iter().copied().filter(of_it).collect()
    };
    assert!(
        dressing
            .litter
            .iter()
            .all(|&(_, at)| window.has_cell(tile_of(at)))
    );
    assert!(!inside(&dressing.litter).is_empty());
    assert_eq!(inside(&dressing.litter), inside(&of_the_city.litter));
    assert_eq!(places_of(&dressing), places_of(&of_the_city));
    let garbage = |of: &Dressing| of.laid()[of.litter.len()..].to_vec();
    assert_eq!(
        garbage(&dressing),
        garbage(&of_the_city),
        "all of it is out"
    );

    let lattice = Rc::new(shown.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let dawn: Vec<Vec2> = dressing.laid().iter().map(|&(_, at)| at).collect();
    let plans = FakePlans::default();
    for at in places_of(&dressing) {
        let stands = EventPlan::as_it_stands(&row, at, Vec2::RIGHT);
        dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &plans, &mut today);
    }
    let anew = dressing.laid().iter().filter(|(_, at)| !dawn.contains(at));
    let anew: Vec<Vec2> = anew.map(|&(_, at)| at).collect();
    assert!(!anew.is_empty() && anew.iter().all(|&at| window.has_cell(tile_of(at))));
}

/// A heap a stretch lists outside itself is neither seen nor solid.
#[test]
fn a_stretch_shows_and_stops_her_with_nothing_beyond_its_edge() {
    let (map, mut draft) = recorded(4242, false);
    let mut today = draft.so_far().today.clone();
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let piles: Vec<Cell> = sacks::sites_on(city, RUN_LENGTH_DAYS)
        .iter()
        .filter(|site| site.pile && !site.in_an_alley && site.roll < 50)
        .step_by(5)
        .take(8)
        .map(|site| site.tile)
        .collect();
    let half = piles[4].y;
    let size = map.size_in_tiles();
    let listed = |tile: &Cell| {
        let at = city.tile_to_world(*tile);
        let text = format!(r#"{{"kind":"sack_pile","at":[{},{}]}}"#, at.x(), at.y());
        Json::parse(&text).expect("JSON")
    };
    let stretch = Stretch {
        props: piles.iter().map(listed).collect(),
        tiles: CellRect::new(0, 0, size.x, half)
            .cells()
            .map(|tile| (tile, city.tile_at(tile)))
            .collect(),
        ..Stretch::default()
    };
    draft.lay_a_scene(AuthoredScene {
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
    let shown = Rc::new(draft.finish());
    let whole = Rc::new(shown.whole_city());
    let mut dressing = Dressing::new(Rc::clone(&shown), whole);
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let row_of = |at: Vec2| shown.grid().tile_at(at).y;
    assert!(places_of(&dressing).iter().any(|&at| row_of(at) >= half));
    assert!(!dressing.laid().is_empty());
    assert!(dressing.laid().iter().all(|&(_, at)| row_of(at) < half));
    let solid = CityNow {
        map: &shown,
        today: &today,
    };
    let solid = solid.obstructed_tiles();
    assert!(!solid.is_empty() && solid.iter().all(|(tile, _)| tile.y < half));
    let stops = solid_of(&dressing, everywhere());
    assert!(!stops.is_empty() && stops.iter().all(|one| row_of(one.at) < half));
    let garbage = dressing.garbage.as_ref().expect("a day's garbage");
    let large = garbage.sacks.placed().filter(|(_, one)| one.stops_her());
    assert!(
        { large }.any(|(_, one)| row_of(one.at) >= half),
        "one lies where the scene shows nothing"
    );
}

/// Ground the day is handed as kept free, or that a plan of its dawn stands on, gets no garbage, though something lies
/// there on a day that is handed neither.
#[test]
fn no_garbage_is_laid_on_ground_kept_free_or_where_a_plan_of_the_dawn_stands() {
    let (map, draft) = recorded(4242, false);
    let lattice = Rc::new(map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &[], &[], &[]);
    let places = places_of(&dressing);
    let (first, second) = (places[0], places[places.len() / 2]);
    let kept_free = [Rect::at(
        first - Vec2::new(16.0, 20.0),
        Vec2::new(32.0, 40.0),
    )];
    let plans = [EventPlan::new(&row, second, &[])];
    dressing.lay_the_day(&mut today, RUN_LENGTH_DAYS, &plans, &kept_free, &[]);
    assert!(!places_of(&dressing).is_empty());
    let sacks = &dressing
        .garbage
        .as_ref()
        .expect("the day has its garbage")
        .sacks;
    for (_, thing) in sacks.placed() {
        let name = thing.picture().rsplit('/').next().expect("a name");
        let covers = rows::trash_kit::covers(name);
        let ground = Rect::at(thing.at + covers.position, covers.size);
        assert!(!ground.intersects(kept_free[0]), "kept free: {ground:?}");
        let stood_on = plans[0].standing_ground();
        assert!(
            !stood_on.overlaps(&ShutGround::rect(ground)),
            "under the plan: {ground:?}"
        );
    }
}

/// The walls told of before a run's posters are pasted: along each, large heaps come to lie on the last day, were
/// nothing planned, every one of them before a wall she sees.
#[test]
fn the_walls_the_large_heaps_come_to_are_known() {
    let (map, draft) = recorded(4242, false);
    let map = Rc::new(map);
    let today = draft.so_far().today.clone();
    let told = of_a_run(&map).before_a_large_heap(&today, &[]);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    assert!(told.len() > 10);
    let before_a_wall = told
        .iter()
        .filter(|&&tile| sacks::wall_behind(city, tile) == Cell::UP);
    assert_eq!(before_a_wall.count(), told.len());
    let mut last = today.clone();
    let mut dressing = of_a_run(&map);
    dressing.lay_the_day(&mut last, RUN_LENGTH_DAYS, &[], &[], &[]);
    let solid = CityNow {
        map: &map,
        today: &last,
    };
    let stand = told
        .iter()
        .filter(|&&tile| solid.is_obstructed(tile))
        .count();
    assert!(stand * 10 > told.len() * 9, "{stand} of {}", told.len());
}
