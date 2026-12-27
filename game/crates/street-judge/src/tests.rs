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
