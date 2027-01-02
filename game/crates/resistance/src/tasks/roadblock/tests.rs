//! Which roadblock is the task's.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, across_start, lattice, town, town_with, up_start};
use base::tuning;
use facts::{Location, LocationKind, PlanId};
use ports::{DaysPlans, EventNow, LiveEvents};
use rows::resistance_steps;

fn the_roadblock() -> Step {
    let steps = resistance_steps::all();
    let task = |step: &Step| step.is_a_guarded_band;
    steps.into_iter().find(task).expect("day 13 has a task")
}

/// Her on the sidewalk of the third street across, and roadblocks on its road so many tiles east of her.
fn with_roadblocks(east: &[i32]) -> Stage {
    let lattice = lattice();
    let mut stage = Stage::on(town());
    let start = Cell::new(up_start(&lattice, 1), across_start(&lattice, 2));
    stage.her.place = stage.city.tile_to_world(start);
    let row = stage.rows.by_id("roadblock").expect("a row");
    for &tiles in east {
        let at = stage.city.tile_to_world(start + Cell::new(tiles, 1));
        let mut plan = EventPlan::new(&row, at, &[]);
        plan.face(Vec2::RIGHT);
        stage.plans.add(plan);
    }
    let farthest = *mark_rings(&lattice).last().expect("three");
    let paths = (1..60).map(|tiles| (start + Cell::new(tiles, 0), f64::from(tiles) * 32.0));
    stage.reach.paths = vec![(farthest, paths.collect())];
    stage
}

fn placed(stage: &mut Stage) -> Option<OnOffer> {
    let mark = stage.her.place;
    let mut task = Roadblock::default();
    Bench::where_a_way(true).lend(stage, |lent| task.place(&the_roadblock(), mark, lent))
}

#[test]
fn the_nearest_the_day_placed_is_the_task_and_stays_in_the_world() {
    // Both within the first of the three distances, the nearer one placed last.
    let mut stage = with_roadblocks(&[16, 14]);
    let offer = placed(&mut stage).expect("two are near");
    let near = stage.plans.ids()[1];
    assert_eq!(offer.at, stage.plans.plan(near).placed_at());
    assert_eq!(
        stage.events.of_plans,
        [(near, offer.rider.expect("it rides on it"))]
    );
    assert!(stage.plans.today(near).is_kept_in_the_world());
    assert!(
        !stage
            .plans
            .today(stage.plans.ids()[0])
            .is_kept_in_the_world()
    );
}

#[test]
fn with_none_near_and_no_section_to_swap_there_is_no_task() {
    let mut stage = with_roadblocks(&[]);
    assert!(placed(&mut stage).is_none());
    let said = stage.said();
    assert!(said[0].ends_with("the task has no roadblock"), "{said:?}");
}

/// A section of the third street across, four tiles long, so many tiles east of her.
fn section(stage: &Stage, east: i32) -> Location {
    let lattice = lattice();
    let start = stage.city.world_to_tile(stage.her.place);
    let network = stage.city.map.street_network();
    let street = network
        .segment_containing(start + Cell::new(15, 3))
        .expect("a street");
    let wide = i32::try_from(lattice.across().width()).expect("tiles");
    let tiles = CellRect::new(start.x + east, start.y, 4, wide);
    let center = stage.city.tile_to_world(tiles.position + Cell::new(2, 3));
    let (view, kind) = (PlacementView::RouteAdjacent, LocationKind::Section);
    let none = CellRect::default();
    Location::new(Some(*street), 0, tiles, center, view, true, kind, none)
}

/// Refuses the way to one tile, and what is drawn for it stands on another from then on.
struct DrawsAsItRefuses {
    refuses: Cell,
    shuts: Cell,
    asked: Vec<Cell>,
}

impl ports::ConfirmsAWay for DrawsAsItRefuses {
    fn a_way_stands(
        &mut self,
        tile: Cell,
        _: ports::WayOnFoot,
        _: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
    ) -> bool {
        self.asked.push(tile);
        if tile != self.refuses {
            return true;
        }
        let row = around.rows.by_id("busker").expect("a row");
        let at = around.on.ground.tile_to_world(self.shuts);
        let drawn = EventPlan::new(&row, at, &[]);
        let city = around.on.ground.city().expect("a city");
        around.reach.shut_more(city, &[&drawn]);
        false
    }
}

#[test]
fn a_section_whose_nearest_tile_was_shut_by_an_earlier_refusal_takes_it_on_its_next_tile() {
    let mut stage = with_roadblocks(&[]);
    let start = stage.city.world_to_tile(stage.her.place);
    stage.book.places = vec![(section(&stage, 18), None), (section(&stage, 12), None)];
    let row = stage.rows.by_id("roadblock").expect("a row");
    let at = stage.city.tile_to_world(start + Cell::new(14, 3));
    stage.builds.plan = Some(EventPlan::new(&row, at, &[]));
    let paths: Paths = stage.reach.paths[0].1.iter().copied().collect();
    let mut confirms = DrawsAsItRefuses {
        refuses: start + Cell::new(12, 0),
        shuts: start + Cell::new(18, 0),
        asked: Vec::new(),
    };
    let found = Bench::where_a_way(true).lend_with(&mut stage, &mut confirms, |lent| {
        section_to_swap(&row, &paths, WayOnFoot::AlongARoad, lent)
    });
    let (id, _, ground) = found.expect("the farther section still has ground she can reach");
    assert_eq!(id, LocationId(0));
    assert!(!stage.reach.shut.contains(&ground));
    assert_eq!(ground.y, start.y);
    assert_eq!(confirms.asked, [start + Cell::new(12, 0), ground]);
}

#[test]
fn a_section_beside_her_routes_out_of_her_view_has_its_content_replaced_by_a_roadblock() {
    let mut stage = with_roadblocks(&[]);
    let start = stage.city.world_to_tile(stage.her.place);
    stage.book.places = vec![(section(&stage, 18), None), (section(&stage, 12), None)];
    let row = stage.rows.by_id("roadblock").expect("a row");
    let at = stage.city.tile_to_world(start + Cell::new(14, 3));
    stage.builds.plan = Some(EventPlan::new(&row, at, &[]));
    let mut stands = EventPlan::new(&row, at, &[]);
    stands.face(Vec2::RIGHT);
    stage.sender.lays = Some(stands);
    stage.events.of_plans = vec![(
        PlanId(0),
        EventId {
            seat: 0,
            filling: 1,
        },
    )];
    let live = stage.events.stand(EventNow::standing(&row, at));
    stage.events.of_plans[0].1 = live;
    let offer = placed(&mut stage).expect("the nearer section takes it");
    assert_eq!(offer.rider, Some(live));
    assert_eq!(
        offer.ground,
        start + Cell::new(12, 0),
        "the nearest tile of the nearer one"
    );
    let asked = stage.sender.asked.iter();
    let sections: Vec<LocationId> = asked
        .filter_map(|ask| match ask {
            SendAsk::InASection(id, _) => Some(*id),
            _ => None,
        })
        .collect();
    assert_eq!(sections, [LocationId(1)]);
}

#[test]
fn a_spent_a_doors_or_a_walls_roadblock_or_one_past_the_reach_is_never_the_task() {
    let mut stage = with_roadblocks(&[14]);
    let id = stage.plans.ids()[0];
    let row = stage.rows.by_id("roadblock").expect("a row");
    let paths: Paths = stage.reach.paths[0].1.iter().copied().collect();
    let found = |stage: &mut Stage, reach: f64| {
        stage.lend(|around, _| {
            the_days_nearest(&row, &paths, (reach, WayOnFoot::AlongARoad), around)
        })
    };
    let (_, ground) = found(&mut stage, 5000.0).expect("it stands near");
    let far = paths.get(&ground).copied().expect("on her paths");
    assert_eq!(found(&mut stage, far), None);
    assert!(found(&mut stage, far + 1.0).is_some());
    let whole = stage.plans.plan(id).clone();
    let mut door = whole.clone();
    door.stand_as_a_door();
    let mut wall = whole.clone();
    wall.stand_in_the_wall();
    for other in [door, wall] {
        *stage.plans.plan_mut(id) = other;
        assert_eq!(found(&mut stage, 5000.0), None);
    }
    *stage.plans.plan_mut(id) = whole;
    stage.plans.today_mut(id).spend();
    assert_eq!(found(&mut stage, 5000.0), None);
}

#[test]
fn the_guard_is_set_as_the_task_is_told_of_goes_where_the_arrow_points_and_comes_once_done() {
    let mut stage = with_roadblocks(&[14, 30]);
    let mut siting = crate::testing::Siting::that_allows(ports::StartRule::LegalGround);
    siting.by_the_view = true;
    siting.start = Some(ports::Start {
        at: stage.her.place + Vec2::new(0.0, 500.0),
        clear: true,
        beside: false,
        across: false,
    });
    stage.siting = Some(siting);
    stage.view.picture = base::Rect::at(stage.her.place, Vec2::new(1.0, 1.0));
    let mark = stage.her.place;
    let mut bench = Bench::where_a_way(true);
    let mut task = Roadblock::default();
    let mut offer = bench
        .lend(&mut stage, |lent| task.place(&the_roadblock(), mark, lent))
        .expect("a roadblock");
    bench.lend(&mut stage, |lent| task.is_told_of(&offer, lent));
    let (him, _) = stage.events.spawned.last().expect("its guard").clone();
    stage
        .events
        .live
        .get_mut(him)
        .expect("he stands")
        .is
        .waiting = true;
    // Her beside the other, far from the first: the arrow and he go to it.
    let other = stage.plans.ids()[1];
    let there = stage.plans.plan(other).placed_at();
    let other_event = stage
        .lend(|around, _| kept::the_days_own("roadblock", there, around).expect("the day's own"));
    task.arrow = Arrow::at(Target::Event(other_event));
    stage.events.told.clear();
    let his = stage.events.live.get(him).expect("he stands").place;
    stage.view.picture = base::Rect::at(his - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
    bench.lend(&mut stage, |lent| task.step(0.1, &mut offer, lent));
    assert!(stage.events.told.is_empty(), "never while she sees him");
    // Asked again as the arrow next chooses, with nothing else changed.
    stage.view.picture = base::Rect::at(stage.her.place, Vec2::new(1.0, 1.0));
    bench.lend(&mut stage, |lent| task.step(0.5, &mut offer, lent));
    assert!(
        stage
            .events
            .told
            .iter()
            .any(|(id, word)| *id == him && matches!(word, ports::EventWord::MoveTo(_))),
        "{:?}",
        stage.said()
    );
    stage.said();
    bench.lend(&mut stage, |lent| task.done(&offer, lent));
    assert!(stage.said()[0].starts_with("the roadblock is done"));
}

/// A street with one section twelve tiles east of her and the roadblock that may go across it, and that roadblock's place.
fn one_section() -> (Stage, Vec2) {
    let mut stage = with_roadblocks(&[]);
    let mut siting = crate::testing::Siting::that_allows(ports::StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    stage.view.picture = base::Rect::at(Vec2::new(-900.0, -900.0), Vec2::new(1.0, 1.0));
    let start = stage.city.world_to_tile(stage.her.place);
    stage.book.places = vec![(section(&stage, 12), None)];
    let row = stage.rows.by_id("roadblock").expect("a row");
    let at = stage.city.tile_to_world(start + Cell::new(14, 3));
    stage.builds.plan = Some(EventPlan::new(&row, at, &[]));
    (stage, at)
}

fn takes_the_section(stage: &mut Stage, a_way_stands: bool) -> bool {
    let row = stage.rows.by_id("roadblock").expect("a row");
    let paths: Paths = stage.reach.paths[0].1.iter().copied().collect();
    Bench::where_a_way(a_way_stands)
        .lend(stage, |lent| {
            section_to_swap(&row, &paths, WayOnFoot::AlongARoad, lent)
        })
        .is_some()
}

#[test]
fn a_section_takes_no_roadblock_without_a_way_in_her_picture_or_over_what_stands_for_good_or_is_seen()
 {
    let (mut stage, at) = one_section();
    assert!(takes_the_section(&mut stage, true));
    assert!(!takes_the_section(&mut stage, false), "no way stands to it");
    let nowhere = stage.view;
    stage.view.picture = base::Rect::at(at, Vec2::new(1.0, 1.0));
    assert!(!takes_the_section(&mut stage, true), "in her picture");
    stage.view = nowhere;
    // What the section holds: a fixed part of the city stays, anything else goes unless she sees it.
    let row = stage.rows.by_id("busker").expect("a row");
    let there = stage
        .city
        .tile_to_world(stage.city.world_to_tile(at) - Cell::new(0, 2));
    let id = stage.plans.add(EventPlan::new(&row, there, &[]));
    assert!(takes_the_section(&mut stage, true));
    stage.plans.plan_mut(id).stand_as_a_seal();
    assert!(!takes_the_section(&mut stage, true), "a fixed part");
}

#[test]
fn no_roadblock_is_put_across_the_main_road() {
    let (mut stage, _) = one_section();
    let street = *stage.book.places[0].0.segment().expect("a street");
    let mut plan = town_with(|draft, _| draft.lay_main_road(3));
    std::mem::swap(&mut stage.city.map, &mut plan);
    assert!(
        takes_the_section(&mut stage, true),
        "a street across it is none of it"
    );
    let network = stage.city.map.street_network();
    let middle = stage.city.map.lattice().up().middle_px(3);
    let on_it = Vec2::new(
        middle,
        stage
            .city
            .tile_to_world(Cell::new(0, across_start(&lattice(), 2) - 4))
            .y(),
    );
    let main = *network
        .segment_containing(stage.city.world_to_tile(on_it))
        .expect("the main road");
    assert!(
        stage.city.map.is_main_road_segment(&main) && !stage.city.map.is_main_road_segment(&street)
    );
    let whole = stage.book.places[0].0.clone();
    let kind = LocationKind::Section;
    let view = PlacementView::RouteAdjacent;
    stage.book.places[0].0 = Location::new(
        Some(main),
        0,
        whole.tiles(),
        whole.center(),
        view,
        true,
        kind,
        CellRect::default(),
    );
    assert!(!takes_the_section(&mut stage, true));
}

#[test]
fn with_no_section_near_the_whole_city_is_looked_over() {
    let (mut stage, at) = one_section();
    let row = stage.rows.by_id("roadblock").expect("a row");
    let live = stage.events.stand(EventNow::standing(&row, at));
    stage.events.of_plans = vec![(PlanId(0), live)];
    let mut stands = EventPlan::new(&row, at, &[]);
    stands.face(Vec2::RIGHT);
    stage.sender.lays = Some(stands);
    let far = stage.reach.paths[0].1.clone();
    let whole = stage.city.world_size().length();
    stage.reach.paths[0].1 = far[..4].to_vec();
    stage.reach.paths.push((whole, far));
    assert_eq!(placed(&mut stage).and_then(|offer| offer.rider), Some(live));
}

#[test]
fn a_guard_half_in_her_picture_as_she_is_done_comes_once_he_is_off_it() {
    let mut stage = with_roadblocks(&[14]);
    let mut siting = crate::testing::Siting::that_allows(ports::StartRule::LegalGround);
    siting.by_the_view = true;
    siting.start = Some(ports::Start {
        at: stage.her.place + Vec2::new(0.0, 500.0),
        clear: true,
        beside: false,
        across: false,
    });
    stage.siting = Some(siting);
    stage.view.picture = base::Rect::at(stage.her.place, Vec2::new(1.0, 1.0));
    let mark = stage.her.place;
    let mut bench = Bench::where_a_way(true);
    let mut task = Roadblock::default();
    let offer = bench
        .lend(&mut stage, |lent| task.place(&the_roadblock(), mark, lent))
        .expect("a roadblock");
    bench.lend(&mut stage, |lent| task.is_told_of(&offer, lent));
    let him = stage.events.spawned.last().expect("its guard").0;
    let robber = stage.events.live.get_mut(him).expect("he stands");
    robber.is.waiting = true;
    let feet = robber.place;
    stage.view.picture = base::Rect::at(feet - Vec2::new(2.0, 4.0), Vec2::new(4.0, 8.0));
    bench.lend(&mut stage, |lent| task.done(&offer, lent));
    bench.lend(&mut stage, |lent| task.after(0.1, lent));
    assert!(stage.warnings.badges().is_empty(), "he waits where he is");
    stage.view.picture = base::Rect::at(mark, Vec2::new(1.0, 1.0));
    bench.lend(&mut stage, |lent| task.after(0.1, lent));
    assert_eq!(stage.warnings.badges().len(), 1);
    // Once: he is not sent again in the steps after.
    bench.lend(&mut stage, |lent| task.after(0.1, lent));
    assert_eq!(stage.warnings.badges().len(), 1);
}

#[test]
fn a_roadblock_in_the_farthest_of_the_three_rings_is_still_the_days() {
    let mut stage = with_roadblocks(&[14]);
    let rings = mark_rings(&lattice());
    // Every tile of her paths is farther than the second ring and within the third.
    let far = rings[1] + 1.0;
    for (_, paths) in &mut stage.reach.paths {
        for tile in paths {
            tile.1 = far;
        }
    }
    assert!(placed(&mut stage).is_some());
    assert!(stage.said()[0].starts_with("the task takes the roadblock the day placed"));
}

#[test]
fn a_section_is_not_cleared_of_a_fixed_part_or_of_a_thing_she_can_see() {
    let mut stage = with_roadblocks(&[]);
    stage.sizes = crate::testing::baked_sizes();
    let mut siting = crate::testing::Siting::that_allows(ports::StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    stage.book.places = vec![(section(&stage, 12), None)];
    let start = stage.city.world_to_tile(stage.her.place);
    let at = stage.city.tile_to_world(start + Cell::new(14, 3));
    let row = stage.rows.by_id("busker").expect("a row");
    let id = stage.plans.add(EventPlan::new(&row, at, &[]));
    let may = |stage: &mut Stage| stage.lend(|around, _| may_be_replaced(LocationId(0), around));
    stage.view.picture = base::Rect::at(Vec2::ZERO, Vec2::ZERO);
    assert!(may(&mut stage), "out of her view");
    stage.view.picture = base::Rect::at(at - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
    assert!(!may(&mut stage), "she sees it");
    stage.plans.today_mut(id).spend();
    assert!(may(&mut stage), "it is over");
}

/// A roadblock is a body, touched from any side of it: farther from its middle than a bare place is.
#[test]
fn a_second_roadblock_she_touches_at_its_body_is_where_the_task_is_done_instead() {
    let mut stage = with_roadblocks(&[14, 30]);
    let mark = stage.her.place;
    let mut bench = Bench::where_a_way(true);
    let mut task = Roadblock::default();
    let mut offer = bench
        .lend(&mut stage, |lent| task.place(&the_roadblock(), mark, lent))
        .expect("a roadblock");
    let second = stage.plans.ids()[1];
    let there = stage.plans.plan(second).placed_at();
    let other = stage
        .lend(|around, _| kept::the_days_own("roadblock", there, around).expect("the day's own"));
    assert_ne!(offer.rider, Some(other));
    // Its row as it stands across this street, which reaches less far than the row as it is written.
    let solid = stage
        .events
        .now(other)
        .expect("it stands")
        .row
        .solid_reach();
    assert!(solid > 1.0, "it has a body");
    let within = solid + tuning::PLAYER_BODY_RADIUS + crate::tasks::REACH;
    stage.her.place = there + Vec2::LEFT * (within - 1.0);
    bench.lend(&mut stage, |lent| task.step(0.1, &mut offer, lent));
    assert_eq!(offer.rider, Some(other));
    assert_eq!(offer.at, there);
}

#[test]
fn a_roadblock_reached_along_a_road_alone_gives_way_to_one_farther_off() {
    let taken = |along_a_road: &[usize]| {
        let mut stage = with_roadblocks(&[14, 30]);
        let ids = stage.plans.ids().to_vec();
        for &which in along_a_road {
            let plan = stage.plans.plan(ids[which]);
            let beside = facts::tiles_touching(&stage.city.map, plan);
            stage.reach.along_a_road.extend(beside);
        }
        let offer = placed(&mut stage).expect("two are near");
        ids.iter()
            .position(|id| stage.plans.plan(*id).placed_at() == offer.at)
    };
    assert_eq!(taken(&[]), Some(0));
    assert_eq!(taken(&[0]), Some(1));
    assert_eq!(taken(&[0, 1]), Some(0));
}
