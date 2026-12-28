//! A walk with each day's task beside the old game's, to the bit: what is asked at each step and in what order, what
//! stands on offer after it and what it rides on, what is told and logged, and where the day's stream of draws stands.
//! `game/recordings/resistance/ask_walks.sh` asks the old game and says how these are held to a larger set, with
//! `cargo test --release -p resistance --lib tasks::old_walks`.
//!
//! She stands where she stood, and what another part answers is taken from the recording, looked up by the question. Where
//! whoever comes after her sets out is another part's to find, so that he is sent is held here and not his place.

use super::lending::Sweep;
use super::old_game::{asked, begun, bits_of, maybe, of, tile};
use super::*;
use crate::testing::old_ground::{WALKS, cells, list, place, whole};
use crate::testing::{Siting, Stage};
use base::{Json, Rect};
use facts::{BodyStance, CityMap, WorldMap};
use ports::{DaysPlans, EventNow, FakePlans, SeenGround};

struct Ways {
    answers: Vec<(Cell, bool)>,
    asked: Vec<Cell>,
}

impl ConfirmsAWay for Ways {
    fn a_way_stands(
        &mut self,
        tile: Cell,
        _: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        _: &mut AroundHer<'_>,
    ) -> bool {
        self.asked.push(tile);
        self.answers.iter().any(|&(of, yes)| of == tile && yes)
    }
}

/// The walk home of every tile over the ground of the recorded day, with the roads left out or not.
struct Walked {
    city: ports::FakeCity,
    closed: Vec<Cell>,
    standing: Vec<Cell>,
    field: Vec<i32>,
}

impl Walked {
    fn with(stage: &Stage, closed: &[Cell]) -> Self {
        Self {
            city: stage.city.clone(),
            closed: closed.to_vec(),
            standing: Vec::new(),
            field: Vec::new(),
        }
    }
}

impl ports::KeptWalk for Walked {
    fn forget(&mut self) {}
    fn lay(&mut self, door: Cell, shut: &[Cell]) -> &[i32] {
        let all = [&self.closed[..], &self.standing[..], shut].concat();
        let shut = all.into_iter().filter(|tile| *tile != door).collect();
        let (map, today) = (&self.city.map, &self.city.today);
        self.field = facts::CityNow { map, today }.walk_field(door, &shut);
        &self.field
    }
    fn outside(&mut self, _: base::CellRect, _: &[Cell]) -> &[i32] {
        panic!("not asked")
    }
}

/// An event as its body stands on the old game's ground: the fake puts it down with none.
fn with_its_body(map: &CityMap, today: &facts::Today, event: &mut EventNow) {
    let city = facts::CityNow { map, today };
    let stance = BodyStance::of(&city, &event.row, event.place, event.facing);
    event.solid_box = Some(stance.parked_ground());
    event.is.waiting = true;
}

fn stand_the_bodies(stage: &mut Stage) {
    let ids: Vec<EventId> = ports::LiveEvents::ids(&stage.events).to_vec();
    for id in ids {
        if let Some(event) = stage.events.live.get_mut(id) {
            with_its_body(&stage.city.map, &stage.city.today, event);
        }
    }
}

fn plan_of(stage: &Stage, line: &Json) -> Option<facts::EventPlan> {
    let parts = line.as_list().expect("a row, its place and its facing");
    let row = stage.rows.by_id(parts[0].as_str().expect("a row"))?;
    let walks: Vec<Vec2> = parts.get(4).map_or_else(Vec::new, |way| {
        way.as_list().expect("a way").iter().map(place).collect()
    });
    let mut plan = facts::EventPlan::new(&row, place(&parts[1]), &walks);
    plan.face(place(&parts[2]));
    if let Some(mast) = parts.get(3).and_then(Json::as_str)
        && !mast.is_empty()
    {
        plan.stand_as_a_mast(mast);
    }
    Some(plan)
}

/// The districts of the day as the step that placed day 9's task had them.
fn districts(stage: &Stage, step: &Json) -> Option<RegionPlan> {
    let doors = step.get("doors")?;
    let mut plan = RegionPlan::new();
    for door in cells(doors) {
        let network = stage.city.map.street_network();
        plan.add_door(*network.segment_containing(door).expect("a street"));
    }
    for body in list(step, "bodies") {
        plan.add_door_plan(plan_of(stage, body).expect("a row of the catalogue"));
    }
    Some(plan)
}

/// What the sender answered where the step put the task's row among the next things on her route.
fn next_on_her_route(step: &Json) -> Option<ports::Sent> {
    let line = list(step, "notes").iter().find_map(|note| {
        let line = note.as_list().expect("a kind and a line")[1].as_str()?;
        let (_, names) = line.split_once(" on her route are drawn from a rigged bag: ")?;
        Some(names)
    })?;
    let names = line.split(", ").map(str::to_owned).collect();
    Some(ports::Sent::NextOnHerRoute(names))
}

/// The middle of the tile a step's task was put down on, and where the old game's event then stood.
fn stood_aside(stage: &Stage, step: &Json) -> Option<(Vec2, Vec2)> {
    step.get("plans")?;
    let ground = step.get("ground").filter(|tile| **tile != Json::Null)?;
    let rider = step.get("rider").filter(|rider| **rider != Json::Null)?;
    let rider = place(rider);
    // A roadblock stands off the middle of its tile too, and she is sent to a tile beside it.
    let roadblock = stage.plans.ids().iter().find_map(|&id| {
        let plan = stage.plans.plan(id);
        let is_it = plan.row_id() == "roadblock" && plan.placed_at().distance_to(rider) < 64.0;
        is_it.then(|| plan.placed_at())
    });
    let at = roadblock.unwrap_or_else(|| stage.city.tile_to_world(tile(ground)));
    Some((at, rider))
}

fn check(map: &CityMap, walk: &Json, label: &str) -> usize {
    let dawn = of(walk, "dawn");
    let day = whole(of(dawn, "day"));
    let (mut stage, mut tasks) = begun(map, dawn, day, label);
    stage.sizes = crate::testing::baked_sizes();
    let mut happenings = ResistanceHappenings::new();
    let steps = list(walk, "steps");
    let region = steps.iter().find_map(|step| districts(&stage, step));
    let roads = facts::CityNow {
        map,
        today: &stage.city.today,
    }
    .tiles_of_type(base::TileType::Road);
    let mut on_the_sidewalks = Walked::with(&stage, roads);
    let mut anywhere = Walked::with(&stage, &[]);
    let mut alike: Vec<EventId> = Vec::new();
    let mut held = 0;
    // No sweep of a whole city is done within so few steps.
    let [mut all, mut all_next, mut one, mut one_next] = std::array::from_fn(|_| Sweep {
        size: u32::MAX,
        ..Sweep::default()
    });
    for (number, step) in steps.iter().enumerate() {
        let label = format!("{label} day {day} step {number}");
        // The day's sections are not in the recording, so where a roadblock is put across one the walk is held up to that.
        if is_said(step, "is put across a section") {
            break;
        }
        let her = place(of(step, "her"));
        stage.her.place = her;
        let camera: Vec<Vec2> = list(step, "view").iter().map(place).collect();
        stage.view = SeenGround {
            picture: Rect::at(camera[0], camera[1] - camera[0]),
            margin: 0.0,
            covered: None,
        };
        for id in alike.drain(..) {
            stage.events.live.take(id);
        }
        let on_offer = tasks.on_offer().map(|offer| offer.step.task_event_id);
        for at in list(step, "alike") {
            let row = stage.rows.by_id(on_offer.expect("a task")).expect("a row");
            alike.push(stage.events.stand(EventNow::standing(&row, place(at))));
        }
        // Lost: what it rode on was taken away before this step.
        if is_said(step, "lost its contact")
            && let Some(rider) = tasks.on_offer().and_then(|offer| offer.rider)
        {
            stage.events.live.take(rider);
        }
        stand_the_bodies(&mut stage);
        if let Some(plans) = step.get("plans") {
            stage.plans = FakePlans::default();
            for line in plans.as_list().expect("plans") {
                let Some(plan) = plan_of(&stage, line) else {
                    continue;
                };
                // The one mast of no site of the city's is put up in this step.
                if plan.mast_id().starts_with("added") {
                    stage.sender.lays = Some(plan);
                } else {
                    stage.plans.add(plan);
                }
            }
        }
        if let Some(burned) = step.get("burned") {
            stage.run.add_scar("burnt_shell", place(burned));
        }
        let old = asked(step);
        let mut siting = Siting::that_allows(StartRule::OutOfSight);
        siting.answers.clone_from(&old.siting);
        // Whoever comes after her had a start, or was owed. Where the search drew nothing he came from across the street.
        let state = tasks.chance.as_ref().expect("a day has begun").state();
        let draws = state_of(step);
        siting.start = (!is_said(step, "has no open way at her")).then_some(ports::Start {
            at: her,
            clear: true,
            beside: false,
            across: false,
        });
        siting.across = if draws == state { her } else { Vec2::INF };
        stage.siting = Some(siting);
        stage.reach.shut = step.get("shut").map_or_else(Vec::new, cells);
        stage.ways.hidden.clone_from(&old.hidden);
        stage.reach.paths.clear();
        if step.get("plans").is_some() && day == 13 {
            let city = facts::CityNow {
                map,
                today: &stage.city.today,
            };
            let far = *facts::mark_rings(map.lattice()).last().expect("three");
            let paths = paths_over(city, &stage.reach.shut, her, far);
            stage.reach.paths.push((far, paths));
        }
        stage.reach.shut.extend(&old.unreached);
        if let Some(fronts) = step.get("fronts") {
            stage.dawn.offers = cells(fronts).into_iter().map(|tile| (tile, 1.0)).collect();
            stage.fronts.way_in = Some(place(of(step, "way_in"))).filter(|at| *at != Vec2::INF);
        }
        stage.events.set_aside = stood_aside(&stage, step);
        // The bodies of the day that no plan shut the ground of, which the walk home is held clear of.
        if let Some(standing) = step.get("standing") {
            let standing = cells(standing);
            on_the_sidewalks.standing.clone_from(&standing);
            anywhere.standing = standing;
        }
        if let Some(offered) = step.get("starts") {
            let siting = stage.siting.as_mut().expect("set for the step");
            siting.starts = Some(cells(offered));
        }
        stage.sender.answer = next_on_her_route(step);
        let mut ways = Ways {
            answers: old.ways.clone(),
            asked: Vec::new(),
        };
        let crossing = is_said(step, "she crossed the district door");
        let axis = region.as_ref().and_then(|region| {
            let boom = region
                .door_plans()
                .iter()
                .find(|plan| plan.placed_at() == her);
            boom.map(facts::EventPlan::faces)
        });
        stage.told.clear();
        stage.lend(|around, beside| {
            let mut lent = ForTheTask {
                confirms: &mut ways,
                sender: &mut *beside.sender,
                happenings: &mut happenings,
                cordon: &mut *beside.cordon,
                neighbors_walks: [&mut on_the_sidewalks, &mut anywhere],
                sweeps: [[&mut all, &mut all_next], [&mut one, &mut one_next]],
                districts: region.as_ref(),
            };
            tasks.step(0.5, around, &mut lent);
            tasks.touch(0.5, around);
            tasks.carry_out_the_touch(around, &mut lent);
            if crossing {
                tasks.crossed_a_door(her, axis.expect("the door's boom"), false, around);
                tasks.carry_out_the_touch(around, &mut lent);
            }
        });
        compare(&mut stage, &tasks, step, &old, &ways.asked, &label);
        held += 1;
    }
    held
}

/// Whether a line the step logged says this.
fn is_said(step: &Json, words: &str) -> bool {
    list(step, "notes").iter().any(|note| {
        let line = note.as_list().expect("a kind and a line")[1].as_str();
        line.is_some_and(|line| line.contains(words))
    })
}

/// The tiles her paths reach over the recorded ground without leaving the circle, each with how far off it lies.
fn paths_over(city: facts::CityNow<'_>, shut: &[Cell], her: Vec2, far: f64) -> Vec<(Cell, f64)> {
    let start = city.world_to_tile(her);
    let center = city.tile_to_world(start);
    let mut found = vec![(start, 0.0)];
    let mut known: base::OrderedSet<Cell> = shut.iter().copied().collect();
    known.insert(start);
    let mut head = 0;
    while let Some(&(tile, _)) = found.get(head) {
        head += 1;
        for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
            let next = tile + step;
            let away = city.tile_to_world(next).distance_to(center);
            if away < far && city.map.is_walkable(next) && known.insert(next) {
                found.push((next, away));
            }
        }
    }
    found
}

fn compare(
    stage: &mut Stage,
    tasks: &ResistanceTasks,
    step: &Json,
    old: &super::old_game::Asked,
    ways: &[Cell],
    label: &str,
) {
    let index = of(step, "step");
    let offer = tasks.on_offer();
    let notes: Vec<String> = stage
        .trace
        .take()
        .into_iter()
        .map(|note| note.text)
        .collect();
    let old_notes: Vec<String> = list(step, "notes")
        .iter()
        .map(|note| note.as_list().expect("a kind and a line")[1].clone())
        .map(|line| line.as_str().expect("a line").to_owned())
        .collect();
    assert_eq!(notes, old_notes, "{label}: the log");
    let siting = stage.siting.as_ref().expect("set for the step");
    let now: Vec<(Vec<StartRule>, [u64; 2])> = siting
        .asked
        .borrow()
        .iter()
        .filter(|(rules, _, at)| *at != Vec2::INF && rules[..] != [StartRule::ClearRun])
        .map(|(rules, _, at)| (rules.clone(), bits_of(*at)))
        .collect();
    let is_open = matches!(tasks.today, Today::Open { .. });
    let before: Vec<(Vec<StartRule>, [u64; 2])> = old
        .siting
        .iter()
        .map(|(rules, at, _)| (rules.clone(), bits_of(*at)))
        .collect();
    // Once a task is done the old director went on to ask where whoever comes after her sets out.
    if is_open {
        let first_apart = now.iter().zip(&before).position(|(one, old)| one != old);
        let asked = (now.len(), before.len());
        assert_eq!(
            first_apart, None,
            "{label}: what the siting was asked, of {asked:?}"
        );
        assert_eq!(asked.0, asked.1, "{label}: how often the siting was asked");
    } else {
        assert!(
            before.starts_with(&now),
            "{label}: what the siting was asked"
        );
    }
    let old_ways: Vec<Cell> = old.ways.iter().map(|&(tile, _)| tile).collect();
    assert_eq!(ways, old_ways, "{label}: the ways asked about");
    assert_eq!(
        offer.map(|offer| offer.step.index),
        (*index != Json::Null).then(|| whole(index)),
        "{label}: the step"
    );
    assert_eq!(Some(is_open), of(step, "open").as_bool(), "{label}: open");
    assert_eq!(
        offer.map(|offer| bits_of(offer.at)),
        maybe(of(step, "at")),
        "{label}: where it stands"
    );
    assert_eq!(
        tasks.read_mark().map(bits_of),
        maybe(of(step, "read")),
        "{label}: the mark she read"
    );
    if let Some(rider) = offer.and_then(|offer| contact_place(stage, offer)) {
        assert_eq!(
            Some(bits_of(rider)),
            maybe(of(step, "rider")),
            "{label}: what it rides on"
        );
    }
    let told: Vec<i64> = stage
        .told
        .iter()
        .filter_map(|told| match told {
            Told::ResistanceContactAvailable(step) => Some(i64::from(*step)),
            Told::ResistanceMarkSeen(step) => Some(-i64::from(*step)),
            _ => None,
        })
        .collect();
    let old_told: Vec<i64> = list(step, "told").iter().map(whole).collect();
    assert_eq!(told, old_told, "{label}: what was told");
    if is_open {
        let arrow = tasks.arrow_points_at(&stage.events).map(bits_of);
        assert_eq!(arrow, maybe(of(step, "arrow")), "{label}: the arrow");
    }
    let placards = tasks.placards_point_at(&stage.events).map(bits_of);
    let old_placards = maybe(of(step, "placards"));
    assert_eq!(placards, old_placards, "{label}: the placards");
    let now = tasks.chance.as_ref().expect("a day has begun").state();
    assert_eq!(now, state_of(step), "{label}: the draws");
}

/// Where the day's stream of draws stood after the step.
fn state_of(step: &Json) -> i64 {
    let state = of(step, "draws").as_str().expect("a state");
    state.parse().expect("a number")
}

fn contact_place(stage: &Stage, offer: &OnOffer) -> Option<Vec2> {
    let rider = ports::LiveEvents::now(&stage.events, offer.rider?)?;
    Some(rider.place)
}

#[test]
fn a_walk_with_a_task_goes_as_it_went_in_the_old_game() {
    let (mut walks, mut steps) = (0, 0);
    for line in WALKS.text("walks.list").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let [seed, answers, sizes] = words[..] else {
            panic!("a seed, a run and its sizes: {line:?}");
        };
        let map = WALKS.city(seed.parse().expect("a seed"), sizes);
        let all = WALKS.json(&format!("walks-{seed}-{answers}.json"));
        for walk in all.as_list().expect("walks") {
            steps += check(&map, walk, &format!("{seed} {answers}"));
            walks += 1;
        }
    }
    assert!(steps > walks, "some walk had steps");
    println!("{walks} walks, {steps} steps");
}
