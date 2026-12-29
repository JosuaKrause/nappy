//! The second half of each city's questions: what a day holds, seals and stands bodies on, its gates and the plan of
//! its regions, and what its streets answer, the fires, an escape's walk and the siting round the regions' bodies.

use super::*;
use base::{Disc, OrderedSet, ShutLanes};
use facts::{
    BodyOwner, CLOSURE_KINDS, DayStreets, DayWalk, EscapeWalk, EventPlan, FireStreets, GateState,
    HeldFor, HeldStreets, RegionPlan,
};

const WHYS: [HeldFor; 6] = [
    HeldFor::Closure,
    HeldFor::Wall,
    HeldFor::Door,
    HeldFor::Home,
    HeldFor::Seal,
    HeldFor::Noise,
];

fn holds(old: &mut Old<'_>, faults: &mut Faults, map: &CityMap, today: &mut Today) {
    let version = today.record_version();
    today.clear_day_holds();
    for _ in 0..old.count() {
        let key = old.key();
        let why = old.count();
        today.hold_segment(key, WHYS[why]);
        let held: &HeldStreets = today.held_streets();
        let size = old.count();
        faults.same("how many held", size as i64, held.size());
        let theirs: Vec<StreetId> = (0..size).map(|_| old.key()).collect();
        faults.same("held keys", theirs, held.keys());
        let asked = old.key();
        faults.same("has", old.yes(), held.has(asked));
        for reason in WHYS {
            faults.same("is for", old.yes(), held.is_for(asked, reason));
        }
        faults.same("a body across", old.yes(), held.has_a_body_across(asked));
        faults.same("shut by noise", old.yes(), held.is_shut_by_noise(asked));
        faults.same("crossable", old.yes(), held.is_crossable(asked));
    }
    let now = CityNow { map, today };
    for _ in 0..40 {
        let tile = old.cell();
        faults.same("held at", old.yes(), now.is_held_at(tile));
        faults.same("barred at", old.yes(), now.is_barred_at(tile));
    }
    let walled = old.rects();
    for _ in 0..40 {
        let tile = old.cell();
        faults.same(
            "in a walled alley",
            old.yes(),
            now.is_in_walled_alley(tile, &walled),
        );
    }
    faults.same(
        "versions of the holds",
        old.whole(),
        today.record_version() - version,
    );
}

fn pits_and_seals(old: &mut Old<'_>, faults: &mut Faults, today: &mut Today) {
    let version = today.record_version();
    for _ in 0..old.count() {
        today.set_closure_tree_pits(&old.cells());
        today.set_seal_tree_pits(&old.cells());
        for tile in old.cells() {
            faults.same("pit emptied", old.yes(), today.is_tree_pit_emptied(tile));
        }
        if old.yes() {
            today.clear_day_soft_seals();
        }
        for tile in old.cells() {
            today.seal_soft_tile(tile);
        }
        faults.same(
            "soft seals",
            old.cells(),
            today
                .soft_sealed_tiles()
                .iter()
                .copied()
                .collect::<Vec<_>>(),
        );
    }
    faults.same(
        "versions of the seals",
        old.whole(),
        today.record_version() - version,
    );
}

fn bodies(old: &mut Old<'_>, faults: &mut Faults, map: &CityMap, today: &mut Today) {
    today.clear_day_obstructions();
    let version = today.blocked().body_ground_changes();
    for _ in 0..old.count() {
        let owner = BodyOwner::Garbage(old.count() as u32);
        let what = old.whole();
        if what == 0 {
            today.release_obstruction(owner);
        } else if what == 1 && old.yes() {
            today.clear_day_obstructions();
        } else {
            let tiles = old.cells();
            let gives_way = old.yes();
            if old.yes() {
                let shut = ShutLanes::under(map.lattice(), &old.cells());
                today.obstruct_body(owner, &tiles, &shut);
            } else {
                today.obstruct_tiles(owner, &tiles, gives_way);
            }
        }
        let theirs: Vec<(Cell, i64)> = (0..old.count())
            .map(|_| {
                let tile = old.cell();
                (tile, old.whole())
            })
            .collect();
        let mine: Vec<(Cell, i64)> = today
            .blocked()
            .todays_body_tiles()
            .iter()
            .map(|(&tile, &count)| (tile, count))
            .collect();
        faults.same("body tiles", theirs, mine);
        faults.same(
            "any body",
            old.yes(),
            !today.blocked().todays_body_tiles().is_empty(),
        );
        faults.same(
            "changes of the body ground",
            old.whole(),
            today.blocked().body_ground_changes() - version,
        );
        for _ in 0..6 {
            let tile = old.cell();
            let layers = old.whole();
            faults.same(
                &format!("blocks layers {layers}"),
                old.yes(),
                today.blocked().blocks(tile, layers),
            );
        }
    }
}

fn gates(old: &mut Old<'_>, faults: &mut Faults, map: &CityMap) {
    let mut plan = RegionPlan::new();
    for _ in 0..old.count() {
        match old.whole() {
            what @ (0 | 1) => {
                let segment = *map
                    .street_network()
                    .by_key(old.key())
                    .expect("a street of the lattice");
                if what == 0 {
                    plan.add_wall(segment);
                } else {
                    plan.add_door(segment);
                }
            }
            2 => plan.add_walled_alley(old.rect()),
            3 => plan.take_down_lights(&old.places()),
            _ => {
                let at = old.place();
                plan.add_gate(GateState::new(at, old.yes()));
            }
        }
    }
    let keys = |streets: &[facts::Segment]| -> Vec<StreetId> {
        streets.iter().map(|street| street.key()).collect()
    };
    faults.same("walls", old.keys(), keys(plan.wall_segments()));
    faults.same("doors", old.keys(), keys(plan.door_segments()));
    faults.same("walled alleys", old.rects(), plan.walled_alleys().to_vec());
    faults.same(
        "lights down",
        old.places(),
        plan.lights_taken_down().to_vec(),
    );
    let mut gates = plan.gates().all().to_vec();
    faults.same("how many gates", old.count(), gates.len());
    for gate in &mut gates {
        faults.same("gate's place", old.place(), gate.ground_point());
        faults.same("gate holds cars", old.yes(), gate.holds_cars());
        faults.same("boom at first", old.yes(), gate.is_boom_up());
        for _ in 0..old.count() {
            match old.whole() {
                0 => gate.set_boom_up(old.yes()),
                1 => gate.release_hold(),
                _ => gate.hold_for(old.number()),
            }
            faults.same("boom", old.yes(), gate.is_boom_up());
            faults.same(
                "held for",
                old.number().to_bits(),
                gate.held_for().to_bits(),
            );
        }
    }
}

fn escape(cells: &[CellRect]) -> DayWalk {
    DayWalk::Escape(Box::new(EscapeWalk {
        streets: Vec::new(),
        tiles: cells.iter().flat_map(|cell| cell.cells()).collect(),
        street_tiles: Default::default(),
        end_tiles: Default::default(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }))
}

fn day_streets(
    old: &mut Old<'_>,
    faults: &mut Faults,
    map: &CityMap,
    today: &Today,
    rows: &EventCatalogue,
) {
    for row in &CLOSURE_KINDS {
        let kind = row.kind;
        if !old.yes() {
            faults.same("a row for the kind", false, true);
            continue;
        }
        faults.same(
            "name",
            old.text(),
            RoadClosure::display_name(kind).to_string(),
        );
        faults.same("first day", old.whole(), row.first_day);
        faults.same("weight", old.number().to_bits(), row.weight.to_bits());
        faults.same(
            "offered by street",
            old.yes(),
            RoadClosure::offered_by_street(kind),
        );
        faults.same(
            "a crane may take",
            old.yes(),
            RoadClosure::a_crane_may_take(kind),
        );
    }
    for day in 1..15 {
        let theirs: Vec<ClosureKind> = (0..old.count())
            .map(|_| CLOSURE_KINDS[old.count()].kind)
            .collect();
        faults.same(
            &format!("kinds of day {day}"),
            theirs,
            RoadClosure::kinds_on(day),
        );
    }
    let street = |key| {
        *map.street_network()
            .by_key(key)
            .expect("a street of the lattice")
    };
    let closures: Vec<RoadClosure> = (0..old.count())
        .map(|_| {
            let segment = street(old.key());
            RoadClosure::of_a_street(CLOSURE_KINDS[old.count()].kind, segment)
        })
        .collect();
    let may_burn: OrderedSet<StreetId> = old.keys().into_iter().collect();
    let kept_open: OrderedSet<StreetId> = old.keys().into_iter().collect();
    let fires = FireStreets {
        may_burn,
        kept_open,
    };
    let now = CityNow { map, today };
    let day = DayStreets::new(now, escape(&[]), None, RegionPlan::new(), closures, fires);
    faults.same("closure summary", old.text(), day.closure_summary());
    faults.same("fire summary", old.text(), day.fires().summary_words());
    faults.same("nothing kept open", old.yes(), day.fires().is_empty());
    for _ in 0..12 {
        let key = old.key();
        faults.same("may burn on", old.yes(), day.fires().may_burn.has(&key));
        faults.same("keeps open", old.yes(), day.fires().keeps_open(key));
    }
    let walk = escape(&old.rects());
    for _ in 0..old.count() {
        let segment = street(old.key());
        let along = old.whole();
        faults.same(
            "walks the street",
            old.yes(),
            walk.walks_the_street(&segment, (along >= 0).then_some(along)),
        );
    }
    let walled = old.rects();
    let mut plan = RegionPlan::new();
    for &rect in &walled {
        plan.add_walled_alley(rect);
    }
    for wall in 0..2 {
        for _ in 0..old.count() {
            let id = old.text();
            let row = rows.by_id(&id).expect("a row of the old game");
            let at = old.place();
            let body = EventPlan::new(&row, at, &[]);
            if wall == 0 {
                plan.add_wall_plan(body);
            } else {
                plan.add_door_plan(body);
            }
        }
    }
    let day = DayStreets::new(
        now,
        escape(&[]),
        None,
        plan,
        Vec::new(),
        FireStreets::default(),
    );
    let region = day.siting_region();
    faults.same(
        "siting's walled alleys",
        old.rects(),
        region.walled_alleys.clone(),
    );
    let centers = old.places();
    let radii: Vec<u64> = (0..old.count()).map(|_| old.number().to_bits()).collect();
    let theirs: Vec<(Vec2, u64)> = centers.into_iter().zip(radii).collect();
    let mine: Vec<(Vec2, u64)> = region
        .discs
        .iter()
        .map(|&Disc { middle, radius }| (middle, f64::from(radius).to_bits()))
        .collect();
    faults.same("siting's discs", theirs, mine);
}

pub(super) fn ask(
    old: &mut Old<'_>,
    faults: &mut Faults,
    map: &CityMap,
    today: &mut Today,
    rows: &EventCatalogue,
) {
    holds(old, faults, map, today);
    pits_and_seals(old, faults, today);
    bodies(old, faults, map, today);
    gates(old, faults, map);
    day_streets(old, faults, map, today, rows);
}
