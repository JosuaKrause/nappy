//! The judge, the ground and the builder as another part asks them, on a drawn city of nothing but streets with one route
//! east along a street, and the catalogue's own rows. The rules are asked together because their order, and which of them a
//! refusal is told of, is what the judge adds to them.

use crate::{PlanBuilder, StreetRules};
use base::{
    BlockerRole, Cell, CellRect, CitySizes, OrderedMap, Random, Rect, StreetId, StreetLattice,
    TileType, Vec2,
};
use facts::{
    CityDraft, CityMap, CityNow, Corridor, DrawnBox, EventPlan, FoundCorridor, ReachabilityGrid,
    Today, WorldMap,
};
use ports::{
    BuildAsk, BuildsPlans, FakeDrawnBoxes, MakesTheRules, RoomLeft, RoomOnTheStreet, RulesAsk,
};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

struct Street {
    map: CityMap,
    today: Today,
    corridor: Corridor,
    rows: EventCatalogue,
    pictures: FakeDrawnBoxes,
}

fn key(x: i32, y: i32) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up: false,
    }
}

/// The streets with a route along the upper sidewalk of the street from junction (3, 3) to (4, 3), and its boxes.
fn a_street() -> Street {
    a_street_with(|_| {})
}

/// The same, with what `lay` puts into the city before it is finished.
fn a_street_with(lay: impl FnOnce(&mut CityDraft)) -> Street {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let into = lattice.offsets_at(tile);
        let is_road =
            |section: &base::StreetSection, at: i32| at >= 0 && section.is_road(i64::from(at));
        if is_road(lattice.up(), into.x) || is_road(lattice.across(), into.y) {
            draft.set_tile(tile, TileType::Road);
        } else if into.x >= 0 || into.y >= 0 {
            draft.set_tile(tile, TileType::Sidewalk);
        }
    }
    lay(&mut draft);
    let map = draft.finish();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let grid = Rc::new(ReachabilityGrid::build(city, None));
    let mut node_depth = vec![Corridor::DEEP as u8; grid.node_count() as usize];
    let street = map.street_network().by_key(key(3, 3)).expect("a street");
    let band = map.lattice().sidewalk_bands(street.tile_rect(), true)[0];
    let boxes = [Cell::new(3, 3), Cell::new(4, 3)].map(|at| map.lattice().box_rect(at));
    let walked = band.merge(boxes[0].intersection(CellRect::new(
        0,
        band.position.y,
        i32::MAX / 2,
        band.size.y,
    )));
    for tile in walked.cells().chain(boxes[1].cells()) {
        node_depth[grid.node_at(tile) as usize] = 0;
    }
    let mut segment_depth: OrderedMap<StreetId, i64> = map
        .street_network()
        .segments()
        .iter()
        .map(|segment| (segment.key(), 1))
        .collect();
    segment_depth.insert(key(3, 3), 0);
    let found = FoundCorridor {
        node_depth,
        segment_depth,
        gaps: [key(3, 4)].into_iter().collect(),
        junctions: vec![Cell::new(3, 3), Cell::new(4, 3)],
        home_street: None,
    };
    let corridor = Corridor::new(found, grid, &map);
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &Rc::new(lattice));
    Street {
        map,
        today,
        corridor,
        rows,
        pictures: FakeDrawnBoxes::default(),
    }
}

impl Street {
    fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// `across` tiles into the street from its upper front and `along` tiles from its west end.
    fn tile(&self, street: StreetId, along: i32, across: i32) -> Cell {
        let street = self.map.street_network().by_key(street).expect("a street");
        street.tile_rect().position + Cell::new(along, across)
    }

    fn plan(&self, id: &str, tile: Cell) -> EventPlan {
        let asked = BuildAsk {
            row: self.row(id),
            tile,
            within: CellRect::default(),
            passes_todays_bodies: false,
        };
        PlanBuilder
            .build(self.city(), &asked, &mut Random::new(1))
            .expect("room for a plan")
    }

    fn rules(&self) -> StreetRules {
        StreetRules::new(Rc::new(self.pictures.clone()))
    }

    fn judge(&self, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        self.rules().room(self.city(), asked)
    }

    fn left(&self, plan: &EventPlan, asked: &RulesAsk<'_>, among: &[&EventPlan]) -> RoomLeft {
        let tile = self.city().world_to_tile(plan.placed_at());
        let mut judge = self.judge(asked);
        judge.room(self.city(), plan, BlockerRole::Friction, tile, among)
    }

    fn routes(&self) -> RulesAsk<'_> {
        RulesAsk {
            corridor: Some(&self.corridor),
            ..RulesAsk::default()
        }
    }
}

/// A street no route comes near.
const FAR_OFF: (i32, i32) = (7, 7);

fn far_off() -> StreetId {
    key(FAR_OFF.0, FAR_OFF.1)
}

#[test]
fn a_like_row_near_by_leaves_less_room_and_one_on_the_spot_none() {
    let street = a_street();
    let nothing = RulesAsk::default();
    let first = street.plan("busker", street.tile(far_off(), 1, 1));
    let near = street.plan("busker", street.tile(far_off(), 5, 1));
    let on_it = street.plan("busker", street.tile(far_off(), 2, 1));
    let away = street.plan("busker", street.tile(key(2, 2), 1, 1));
    assert_eq!(street.left(&first, &nothing, &[]).room, f64::INFINITY);
    assert_eq!(
        street.left(&near, &nothing, &[&first]).room,
        near.gap_to(&first)
    );
    assert_eq!(
        street.left(&on_it, &nothing, &[&first]).room,
        f64::NEG_INFINITY
    );
    assert_eq!(street.left(&away, &nothing, &[&first]).room, f64::INFINITY);
}

#[test]
fn the_plan_asked_about_is_not_in_its_own_way() {
    let street = a_street();
    let plan = street.plan("busker", street.tile(far_off(), 2, 1));
    let left = street.left(&plan, &RulesAsk::default(), &[&plan]);
    assert_eq!(left.room, f64::INFINITY);
}

#[test]
fn a_walker_sets_out_beside_a_seal_where_nothing_may_stand() {
    let street = a_street();
    let mut seal = street.plan("busker", street.tile(far_off(), 4, 1));
    let beside = street.tile(far_off(), 3, 0);
    let walker = street.plan("dog_walker", beside);
    let stands = street.plan("food_cart", beside);
    let nothing = RulesAsk::default();
    assert_eq!(
        street.left(&walker, &nothing, &[&seal]).room,
        f64::NEG_INFINITY
    );
    seal.stand_as_a_seal();
    assert_eq!(street.left(&walker, &nothing, &[&seal]).room, f64::INFINITY);
    let left = street.left(&stands, &nothing, &[&seal]);
    assert_eq!(left.room, f64::NEG_INFINITY);
    assert!(
        !left.is_the_grounds,
        "another place among other plans may do"
    );
}

#[test]
fn what_the_ground_refuses_is_refused_among_any_plans() {
    let street = a_street();
    let plan = street.plan("busker", street.tile(far_off(), 2, 1));
    let calm = [Rect::at(plan.placed_at(), Vec2::new(64.0, 64.0))];
    let doors = [plan.placed_at() + Vec2::new(100.0, 0.0)];
    let by_the_calm = RulesAsk {
        leave_alone: &calm,
        ..RulesAsk::default()
    };
    let by_a_door = RulesAsk {
        doors: &doors,
        ..RulesAsk::default()
    };
    for asked in [by_the_calm, by_a_door] {
        let left = street.left(&plan, &asked, &[]);
        assert_eq!((left.room, left.is_the_grounds), (f64::NEG_INFINITY, true));
    }
}

#[test]
fn quiet_ground_refuses_what_is_loud_on_it_from_then_on() {
    let street = a_street();
    let plan = street.plan("leaf_blower", street.tile(far_off(), 2, 1));
    let tile = street.tile(far_off(), 2, 1);
    let mut judge = street.judge(&RulesAsk::default());
    let room = |judge: &mut Box<dyn RoomOnTheStreet>| {
        judge
            .room(street.city(), &plan, BlockerRole::Friction, tile, &[])
            .room
    };
    assert_eq!(room(&mut judge), f64::INFINITY);
    judge.keep_quiet(&[Rect::at(plan.placed_at(), Vec2::new(8.0, 8.0))]);
    assert_eq!(room(&mut judge), f64::NEG_INFINITY);
}

#[test]
fn a_van_stands_across_from_the_route_and_never_on_its_sidewalk() {
    let street = a_street();
    let width = street.map.lattice().across().width() as i32;
    let on_it = street.plan("delivery_van", street.tile(key(3, 3), 4, 1));
    let across = street.plan("delivery_van", street.tile(key(3, 3), 4, width - 2));
    assert_eq!(
        street.left(&on_it, &street.routes(), &[]).room,
        f64::NEG_INFINITY
    );
    assert_eq!(
        street.left(&across, &street.routes(), &[]).room,
        f64::INFINITY
    );
    assert_eq!(
        street.left(&on_it, &RulesAsk::default(), &[]).room,
        f64::INFINITY,
        "it is the route that refuses it"
    );
}

#[test]
fn her_line_is_kept_through_a_box_her_route_crosses() {
    let street = a_street();
    let mut judge = street.judge(&street.routes());
    let corner = street.map.lattice().box_rect(Cell::new(4, 3)).position;
    let in_the_box = street.plan("leaf_blower", corner);
    let elsewhere = street.plan("leaf_blower", street.tile(far_off(), 4, 1));
    assert!(!judge.keeps_her_lines(street.city(), &in_the_box, &[]));
    assert!(judge.keeps_her_lines(street.city(), &elsewhere, &[]));
}

#[test]
fn an_answer_taken_a_rule_at_a_time_is_the_same_answer() {
    let street = a_street();
    let first = street.plan("busker", street.tile(far_off(), 1, 1));
    let near = street.plan("busker", street.tile(far_off(), 5, 1));
    let tile = street.tile(far_off(), 5, 1);
    let mut judge = street.judge(&street.routes());
    let mut ask = |among: &[&EventPlan]| {
        judge.go_on_with_room(street.city(), &near, BlockerRole::Friction, tile, among)
    };
    assert_eq!(ask(&[&first]), None, "one rule is not all of them");
    assert_eq!(ask(&[]), None, "among others it begins anew");
    let answer = (0..100).find_map(|_| ask(&[&first])).expect("an end");
    assert_eq!(answer, street.left(&near, &street.routes(), &[&first]));
    assert_eq!(answer.room, near.gap_to(&first));
}

#[test]
fn nobody_stands_under_a_vehicles_picture_whichever_comes_second() {
    let mut street = a_street();
    let wide = Rect::new(-200.0, -200.0, 400.0, 400.0);
    street.pictures = FakeDrawnBoxes {
        vehicles: vec![("delivery_van", DrawnBox::new(wide, 100.0, 0.0))],
        people: vec![(
            "busker",
            DrawnBox::new(Rect::new(-8.0, -40.0, 16.0, 40.0), 0.0, 0.0),
        )],
    };
    let person = street.plan("busker", street.tile(far_off(), 1, 1));
    let van = street.plan("delivery_van", street.tile(far_off(), 6, 1));
    let asked = RulesAsk {
        judges_what_is_drawn: true,
        ..RulesAsk::default()
    };
    assert_eq!(
        street.left(&person, &asked, &[&van]).room,
        f64::NEG_INFINITY
    );
    assert_eq!(
        street.left(&van, &asked, &[&person]).room,
        f64::NEG_INFINITY
    );
    let unseen = RulesAsk::default();
    assert_eq!(street.left(&person, &unseen, &[&van]).room, f64::INFINITY);
}

#[test]
fn a_wall_is_offered_no_tile_of_a_route_and_is_drawn_to_its_rim() {
    let street = a_street();
    let ground = street
        .rules()
        .ground(street.city(), Some(&street.corridor), false);
    let row = street.row("delivery_van");
    let costly = street.row("leaf_blower");
    for (row, role) in [
        (&row, BlockerRole::Wall),
        (&costly, BlockerRole::Wall),
        (&costly, BlockerRole::Friction),
    ] {
        let offers = ground.offers_for_role(row, role);
        assert!(!offers.is_empty(), "there is ground to ask about");
        for (tile, times) in ground.offers_for(row, None) {
            let offered = offers.iter().find(|(offered, _)| offered == tile);
            let is_a_routes = street.corridor.carries_a_route(*tile);
            assert_eq!(
                offered.is_some(),
                role != BlockerRole::Wall || !is_a_routes,
                "{tile:?}"
            );
            assert_eq!(ground.is_offered(row, role, *tile), offered.is_some());
            assert!(offered.is_none_or(|(_, more)| more >= times));
        }
    }
    let times = |tile: Cell| {
        let offers = ground.offers_for_role(&costly, BlockerRole::Wall);
        offers
            .iter()
            .find(|(offered, _)| *offered == tile)
            .map_or(0.0, |(_, times)| *times)
    };
    assert!(ground.is_a_wall_by_cost(&costly), "the row this asks about");
    let gap = times(street.tile(key(3, 4), 4, 1));
    let rim = times(street.tile(key(2, 3), 4, 1));
    assert!(
        gap > rim && rim > 0.0,
        "{gap} between two routes, {rim} beside"
    );
}

#[test]
fn a_route_stays_in_the_ground_it_is_kept_to() {
    let street = a_street();
    let tile = street.tile(far_off(), 2, 1);
    let mut asked = BuildAsk {
        row: street.row("dog_walker"),
        tile,
        within: CellRect::at(tile - Cell::new(1, 0), Cell::new(3, 1)),
        passes_todays_bodies: true,
    };
    let build = |asked: &BuildAsk| PlanBuilder.build(street.city(), asked, &mut Random::new(7));
    let plan = build(&asked).expect("a tile each way is room");
    let ends: Vec<Cell> = plan
        .walks()
        .iter()
        .map(|at| street.city().world_to_tile(*at))
        .collect();
    assert_eq!(ends[0], tile);
    assert!((ends[1] - tile).abs() == Cell::new(1, 0));
    asked.within = CellRect::at(tile, Cell::ONE);
    assert!(build(&asked).is_none(), "there is nowhere to go");
}

/// The middle of the road, across a street that runs along the screen.
fn mid_road(street: &Street) -> i32 {
    street.map.lattice().across().width() as i32 / 2
}

#[test]
fn nothing_with_a_body_stands_on_the_main_roads_carriageway_while_it_is_kept_open() {
    let main = i64::from(FAR_OFF.0);
    let street = a_street_with(|draft| draft.lay_main_road(main));
    let up = StreetId {
        junction: Cell::new(FAR_OFF.0, FAR_OFF.1),
        runs_up: true,
    };
    let wide = street.map.lattice().up().width() as i32;
    let kept = RulesAsk {
        keeps_the_main_road_open: true,
        ..RulesAsk::default()
    };
    let refused = |id: &str, across: i32, asked: &RulesAsk<'_>| {
        let left = street.left(&street.plan(id, street.tile(up, across, 5)), asked, &[]);
        assert!(left.room == f64::INFINITY || left.is_the_grounds);
        left.room == f64::NEG_INFINITY
    };
    assert!(refused("food_cart", wide / 2, &kept));
    assert!(
        !refused("food_cart", 0, &kept),
        "its sidewalk is no carriageway"
    );
    assert!(
        !refused("pigeon_flock", wide / 2, &kept),
        "a flock has no body"
    );
    assert!(!refused("food_cart", wide / 2, &RulesAsk::default()));
    let without = a_street();
    let there = without.plan("food_cart", without.tile(up, wide / 2, 5));
    let left = without.left(&there, &kept, &[]);
    assert_eq!(
        left.room,
        f64::INFINITY,
        "a city with no main road keeps none open"
    );
}

#[test]
fn nothing_with_a_body_stands_in_the_road_kept_for_the_engine() {
    let street = a_street();
    let fires = facts::FireStreets {
        kept_open: [far_off()].into_iter().collect(),
        ..facts::FireStreets::default()
    };
    let kept = RulesAsk {
        fires: Some(&fires),
        ..RulesAsk::default()
    };
    let refused = |id: &str, on: StreetId, across: i32| {
        let plan = street.plan(id, street.tile(on, 5, across));
        street.left(&plan, &kept, &[]).room == f64::NEG_INFINITY
    };
    let middle = mid_road(&street);
    assert!(refused("food_cart", far_off(), middle));
    assert!(
        !refused("food_cart", far_off(), 0),
        "the engine drives on the road"
    );
    assert!(!refused("pigeon_flock", far_off(), middle));
    assert!(!refused("food_cart", key(2, 2), middle), "another street");
}

#[test]
fn one_waiting_guard_at_a_time_notices_her_on_the_escape() {
    let street = a_street();
    let first = street.plan("alley_robbery", street.tile(far_off(), 0, 0));
    let near = street.plan("alley_robbery", street.tile(far_off(), 10, 0));
    let away = street.plan("alley_robbery", street.tile(key(2, 2), 0, 0));
    let stands = street.plan("busker", street.tile(far_off(), 10, 0));
    let both = first.notice_within() + near.notice_within();
    let apart = first.placed_at().distance_to(near.placed_at());
    assert!(apart < both, "their notices meet");
    let one = RulesAsk {
        notices_one_at_a_time: true,
        ..RulesAsk::default()
    };
    let room = |plan: &EventPlan, asked: &RulesAsk<'_>| street.left(plan, asked, &[&first]).room;
    assert_eq!(room(&near, &one), f64::NEG_INFINITY);
    assert_eq!(room(&near, &RulesAsk::default()), f64::INFINITY);
    assert_eq!(room(&away, &one), f64::INFINITY);
    assert_eq!(
        room(&stands, &one),
        f64::INFINITY,
        "a busker waits for nobody"
    );
}

/// The escape's walk along the street `far_off()`, from its west end to its east end.
fn an_escape(street: &Street) -> facts::DayWalk {
    let run = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street");
    let rect = run.tile_rect();
    let at = |along: i32| {
        street
            .city()
            .tile_to_world(street.tile(far_off(), along, 1))
    };
    facts::DayWalk::Escape(Box::new(facts::EscapeWalk {
        streets: vec![far_off()],
        tiles: rect.cells().collect(),
        street_tiles: rect.cells().collect(),
        end_tiles: [street.tile(far_off(), rect.size.x - 1, 1)]
            .into_iter()
            .collect(),
        starts_in: Some(far_off()),
        start: at(0),
        ends: vec![at(rect.size.x - 1)],
        corridor: None,
    }))
}

#[test]
fn the_escapes_walk_keeps_one_sidewalk_of_each_of_its_streets() {
    let street = a_street();
    let walk = an_escape(&street);
    let width = street.map.lattice().across().width() as i32;
    let below = street.plan("skip", street.tile(far_off(), 3, width - 1));
    let above = street.plan("barricade", street.tile(far_off(), 10, 0));
    let mut seal = below.clone();
    seal.stand_as_a_seal();
    let standing = [seal.clone()];
    let nothing: [EventPlan; 0] = [];
    let open = |standing| RulesAsk {
        keeps_her_walk_open: Some((standing, &walk)),
        ..RulesAsk::default()
    };
    let room = |plan: &EventPlan, asked: &RulesAsk<'_>, among: &[&EventPlan]| {
        street.left(plan, asked, among).room
    };
    assert_eq!(room(&above, &open(&nothing), &[]), f64::INFINITY);
    let by_what_the_walk_placed = room(&above, &open(&nothing), &[&below]);
    assert_eq!(by_what_the_walk_placed, f64::NEG_INFINITY);
    let by_what_stood_before = room(&above, &open(&standing), &[&seal]);
    assert_eq!(by_what_stood_before, f64::NEG_INFINITY);
    assert_eq!(room(&above, &RulesAsk::default(), &[&below]), f64::INFINITY);
    let leaves_a_lane = street.plan("busker", street.tile(far_off(), 10, 0));
    assert_eq!(
        room(&leaves_a_lane, &open(&nothing), &[&below]),
        f64::INFINITY
    );
    let elsewhere = street.plan("barricade", street.tile(key(2, 2), 10, 0));
    assert_eq!(room(&elsewhere, &open(&nothing), &[&below]), f64::INFINITY);
}

#[test]
fn a_street_of_her_routes_keeps_a_sidewalk_past_bodies_that_cost_nothing() {
    let street = a_street();
    let last = street.map.lattice().across().width() as i32 - 1;
    let on = |id: &str, of: StreetId, along: i32, across: i32| {
        street.plan(id, street.tile(of, along, across))
    };
    let below = on("skip", key(3, 3), 9, last);
    let waits = on("robber_giving_chase", key(3, 3), 2, 0);
    assert!(
        !waits.counts_against_the_line(),
        "he costs her line nothing"
    );
    let room =
        |plan: &EventPlan, among: &[&EventPlan]| street.left(plan, &street.routes(), among).room;
    assert_eq!(room(&below, &[]), f64::INFINITY);
    assert_eq!(room(&below, &[&waits]), f64::NEG_INFINITY);
    let free = street.left(&below, &RulesAsk::default(), &[&waits]);
    assert_eq!(
        free.room,
        f64::INFINITY,
        "it is her route that asks for one"
    );
    let on_no_route = on("skip", far_off(), 9, last);
    let waits_there = on("robber_giving_chase", far_off(), 2, 0);
    assert_eq!(room(&on_no_route, &[&waits_there]), f64::INFINITY);
}

#[test]
fn a_front_has_a_stop_each_way_in_the_lane_that_drives_that_way() {
    let street = a_street();
    let city = street.city();
    let ground = street.rules().ground(city, None, false);
    let run = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street");
    let length = run.tile_rect().size.x;
    let across = street.map.lattice().across();
    let middle = across.middle_px(i64::from(FAR_OFF.1));
    let stops = |along: i32| {
        let at = city.tile_to_world(street.tile(far_off(), along, 0));
        let stops = ground.stops_for(city, at, 1000.0, at);
        assert_eq!(stops.len(), 1, "road runs before the front");
        (at, stops[0].0.clone())
    };
    let (at, both) = stops(length / 2);
    let [onward, back] = both.as_slice() else {
        panic!("one stop each way")
    };
    assert_eq!(
        (onward.out, back.out),
        (Vec2::new(1.0, 0.0), Vec2::new(-1.0, 0.0))
    );
    assert_eq!(
        (onward.at.x(), back.at.x()),
        (at.x(), at.x()),
        "before the fire"
    );
    assert!(
        onward.at.y() < middle && middle < back.at.y(),
        "the engine comes in against the way out, and keeps to its right"
    );
    assert!(onward.furthest.x() < at.x() && at.x() < back.furthest.x());
    let (at, by_the_corner) = stops(0);
    assert!(by_the_corner[0].at.x() > at.x(), "clear of the crossing");
    assert_eq!(by_the_corner[0].at.x(), by_the_corner[0].furthest.x());
}

#[test]
fn a_front_with_nothing_but_a_building_before_it_has_no_stop() {
    let street = a_street();
    let ground = street.rules().ground(street.city(), None, false);
    let inside = street.map.lattice().block_rect(Cell::new(5, 5)).position + Cell::new(4, 4);
    let at = street.city().tile_to_world(inside);
    assert!(ground.stops_for(street.city(), at, 1000.0, at).is_empty());
}

#[test]
fn a_man_whose_beat_walls_his_sidewalk_becomes_a_wall() {
    let street = a_street();
    let row = street
        .rows
        .all()
        .iter()
        .find(|row| {
            let paces = EventPlan::new(row, Vec2::ZERO, &[Vec2::ZERO, Vec2::new(64.0, 0.0)]);
            paces.paces_a_beat() && rows::event_rules::leaves_no_line_along_a_sidewalk(row)
        })
        .expect("a man whose field leaves no line");
    let beat = |on: StreetId, from: i32, to: i32| {
        let at = |along: i32| street.city().tile_to_world(street.tile(on, along, 1));
        EventPlan::new(row, at(from), &[at(from), at(to)])
    };
    let mut judge = street.judge(&street.routes());
    let city = street.city();
    let short = beat(far_off(), 3, 7);
    let to_the_corner = beat(far_off(), 3, -1);
    let friction = BlockerRole::Friction;
    assert_eq!(
        judge.role_it_takes(city, &short, friction),
        BlockerRole::Wall
    );
    assert_eq!(
        judge.role_it_takes(city, &to_the_corner, friction),
        friction
    );
    let on_her_route = beat(key(3, 3), 3, 7);
    let tile = street.tile(key(3, 3), 3, 1);
    let left = judge.room(city, &on_her_route, friction, tile, &[]);
    assert_eq!((left.room, left.is_the_grounds), (f64::NEG_INFINITY, true));
}

/// Every row a plan of which answers yes, stood on a tile of the street no route comes near.
fn rows_whose(street: &Street, answers: impl Fn(&EventPlan) -> bool) -> Vec<String> {
    let at = street.city().tile_to_world(street.tile(far_off(), 5, 1));
    let rows = street.rows.all().iter();
    rows.filter(|row| {
        let mut plan = EventPlan::new(row, at, &[]);
        plan.give_role(BlockerRole::Friction);
        !row.moves() && answers(&plan)
    })
    .map(|row| row.id().to_owned())
    .collect()
}

#[test]
fn nothing_else_happens_inside_the_field_of_what_ends_the_day() {
    let street = a_street();
    let lethal = rows_whose(&street, |plan| {
        plan.keeps_its_field_clear() && plan.field_reach() > 200.0
    });
    let id = lethal
        .first()
        .expect("a row that ends the day where it stands");
    let mut deadly = street.plan(id, street.tile(far_off(), 2, 1));
    deadly.give_role(BlockerRole::Friction);
    let inside = street.plan("busker", street.tile(far_off(), 7, 1));
    let gap = inside.gap_to(&deadly);
    assert!(rows::event_rules::EVENT_SPACING_ANY < gap && gap < deadly.field_reach());
    let nothing = RulesAsk::default();
    let refused = f64::NEG_INFINITY;
    assert_eq!(street.left(&inside, &nothing, &[&deadly]).room, refused);
    assert_eq!(street.left(&deadly, &nothing, &[&inside]).room, refused);
    let mut a_wall = deadly.clone();
    a_wall.give_role(BlockerRole::Wall);
    let beside_a_wall = street.left(&inside, &nothing, &[&a_wall]).room;
    assert_eq!(beside_a_wall, f64::INFINITY, "a wall is off her routes");
}

#[test]
fn two_long_vehicles_do_not_stand_in_each_other() {
    let street = a_street();
    let first = street.plan("moving_van", street.tile(far_off(), 2, 1));
    let touching = (3..14)
        .map(|along| street.plan("moving_van", street.tile(far_off(), along, 1)))
        .rfind(|plan| plan.shares_ground_with(&first))
        .expect("a van whose end lies in the other");
    assert!(touching.gap_to(&first) >= rows::event_rules::EVENT_SPACING_ANY);
    let left = street.left(&touching, &RulesAsk::default(), &[&first]);
    assert_eq!(left.room, f64::NEG_INFINITY);
}

#[test]
fn a_door_keeps_a_whole_field_away() {
    let street = a_street();
    let loud = street.plan("leaf_blower", street.tile(far_off(), 5, 1));
    let quiet = street.plan("food_cart", street.tile(far_off(), 5, 1));
    assert!(loud.field_reach() > quiet.field_reach());
    let clear = base::tuning::CHECKPOINT_EVENT_GAP;
    let between = clear + (loud.field_reach() + quiet.field_reach()) * 0.5;
    let doors = [loud.placed_at() + Vec2::new(between, 0.0)];
    let asked = RulesAsk {
        doors: &doors,
        ..RulesAsk::default()
    };
    assert_eq!(street.left(&loud, &asked, &[]).room, f64::NEG_INFINITY);
    assert_eq!(street.left(&quiet, &asked, &[]).room, f64::INFINITY);
}

#[test]
fn a_man_can_be_left_by_ground_off_the_street() {
    let depth = |deep: i32| {
        move |draft: &mut CityDraft| {
            let street = draft
                .so_far()
                .map
                .street_network()
                .by_key(far_off())
                .expect("a street");
            let mouth = street.tile_rect().position + Cell::new(5, -deep);
            draft.fill_rect(CellRect::new(mouth.x, mouth.y, 1, deep), TileType::Alley);
        }
    };
    let role = |street: &Street| {
        let at = |along: i32| {
            street
                .city()
                .tile_to_world(street.tile(far_off(), along, 1))
        };
        let row = street.rows.all().iter().find(|row| {
            let paces = EventPlan::new(row, at(3), &[at(3), at(7)]);
            paces.paces_a_beat() && rows::event_rules::leaves_no_line_along_a_sidewalk(row)
        });
        let beat = EventPlan::new(row.expect("a man"), at(3), &[at(3), at(7)]);
        let judge = street.judge(&RulesAsk::default());
        judge.role_it_takes(street.city(), &beat, BlockerRole::Friction)
    };
    assert_eq!(role(&a_street_with(depth(3))), BlockerRole::Friction);
    let doorway = a_street_with(depth(1));
    assert_eq!(role(&doorway), BlockerRole::Wall, "one tile is a doorway");
}

#[test]
fn what_stands_is_not_put_over_a_lamps_foot_and_what_walks_may_pass_it() {
    let street = a_street_with(|draft| {
        let map = draft.so_far().map;
        let run = map.street_network().by_key(far_off()).expect("a street");
        let tile = run.tile_rect().position + Cell::new(5, 0);
        let at = map.grid().middle_of(tile);
        let lamp = rows::fixture::Fixture::in_a_crossing(
            rows::fixture::Kind::StreetLamp,
            at,
            tile,
            Cell::LEFT,
        );
        let grid = map.grid().clone();
        draft.lay_fixtures(facts::map::fixtures::CityFixtures::new(&[lamp], &grid));
    });
    let tile = street.tile(far_off(), 5, 0);
    let nothing = RulesAsk::default();
    let room = |id: &str| street.left(&street.plan(id, tile), &nothing, &[]).room;
    assert_eq!(room("night_raid"), f64::NEG_INFINITY);
    assert_eq!(room("dog_walker"), f64::INFINITY);
}

#[test]
fn a_flock_is_never_too_loud_for_quiet_ground() {
    let street = a_street();
    let tile = street.tile(far_off(), 5, 1);
    let flock = street.plan("pigeon_flock", tile);
    let ground = Rect::at(flock.placed_at(), Vec2::new(8.0, 8.0));
    assert!(flock.is_loud_on(ground), "it is its kind that lets it be");
    let mut judge = street.judge(&RulesAsk::default());
    judge.keep_quiet(&[ground]);
    let left = judge.room(street.city(), &flock, BlockerRole::None, tile, &[]);
    assert_eq!(left.room, f64::INFINITY);
}

#[test]
fn a_car_drives_the_way_of_its_lane_and_a_walker_stays_on_its_street() {
    /// Far enough from every edge of the city that a whole way fits either way, with more room to the east: where there is
    /// more to the west he goes there without a draw.
    const MIDDLE: StreetId = StreetId {
        junction: Cell::new(5, 5),
        runs_up: false,
    };
    let street = a_street();
    let drives = street
        .rows
        .all()
        .iter()
        .find(|row| {
            row.drives_at_its_real_size()
                && row.route().kind() == rows::route_spec::Kind::AlongStreet
        })
        .expect("a car that drives");
    let city = street.city();
    let run = |row: &Rc<EventDef>, across: i32, seed: i64| {
        let asked = BuildAsk {
            row: Rc::clone(row),
            tile: street.tile(MIDDLE, 3, across),
            within: CellRect::default(),
            passes_todays_bodies: false,
        };
        let plan = PlanBuilder.build(city, &asked, &mut Random::new(seed))?;
        let (from, to) = (plan.walks()[0], plan.walks()[1]);
        Some((to.x() - from.x(), from.y(), to.y()))
    };
    let across = street.map.lattice().across();
    let middle = across.middle_px(5);
    let lanes = across.road_lanes();
    for lane in [lanes[0], lanes[lanes.len() - 1]] {
        let (goes, from, to) = run(drives, lane as i32, 1).expect("a way");
        assert_eq!(from, to, "it keeps its lane");
        assert_eq!(goes > 0.0, from > middle, "it drives on the right");
    }
    let walkers = street.rows.all().iter().filter(|row| {
        row.route().kind() == rows::route_spec::Kind::AlongStreet && !row.drives_at_its_real_size()
    });
    let walker = walkers
        .min_by_key(|row| row.route().tiles(false))
        .expect("somebody who walks");
    let ways: Vec<bool> = (0..40)
        .filter_map(|seed| run(walker, 0, seed))
        .map(|(goes, ..)| goes > 0.0)
        .collect();
    assert!(
        ways.contains(&true) && ways.contains(&false),
        "either way, by a draw"
    );
}

#[test]
fn what_backs_in_looks_out_of_the_wall_behind_it() {
    let street = a_street();
    let lorry = street.row("reversing_lorry");
    assert_eq!(
        lorry.sidewalk_lane(),
        rows::event_def::Pavement::AgainstTheBuilding
    );
    let above = street.plan("reversing_lorry", street.tile(far_off(), 5, 0));
    let last = street.map.lattice().across().width() as i32 - 1;
    let below = street.plan("reversing_lorry", street.tile(far_off(), 5, last));
    assert_eq!(above.faces(), Vec2::new(0.0, 1.0));
    assert_eq!(below.faces(), Vec2::new(0.0, -1.0));
}
