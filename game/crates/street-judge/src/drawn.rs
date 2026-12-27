//! A drawn city of nothing but streets with one route east along a street, the catalogue's own rows on it, and one rule
//! asked by itself. Every suite of the crate builds on it.

use crate::line_ground::LineGround;
use crate::reads::Reads;
use crate::rules::{Asked, Rule};
use crate::{PlanBuilder, StreetRules};
use base::{
    BlockerRole, Cell, CellRect, CitySizes, OrderedMap, Random, StreetId, StreetLattice, TileType,
};
use facts::{
    CityDraft, CityMap, CityNow, Corridor, EventPlan, FoundCorridor, ReachabilityGrid, Today,
    WorldMap,
};
use ports::{
    BuildAsk, BuildsPlans, FakeDrawnBoxes, MakesTheRules, RoomLeft, RoomOnTheStreet, RulesAsk,
};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

pub(crate) struct Street {
    pub(crate) map: CityMap,
    pub(crate) today: Today,
    pub(crate) corridor: Corridor,
    pub(crate) rows: EventCatalogue,
    pub(crate) pictures: FakeDrawnBoxes,
}

pub(crate) fn key(x: i32, y: i32) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up: false,
    }
}

/// The streets with a route along the upper sidewalk of the street from junction (3, 3) to (4, 3), and its boxes.
pub(crate) fn a_street() -> Street {
    a_street_with(|_| {})
}

/// The same, with what `lay` puts into the city before it is finished. A route runs over every forest tile it lays: ground
/// off the streets that a route goes along.
pub(crate) fn a_street_with(lay: impl FnOnce(&mut CityDraft)) -> Street {
    a_street_starting(None, lay)
}

/// The same, with her walk setting off on the street `home`.
pub(crate) fn a_street_starting(
    home: Option<StreetId>,
    lay: impl FnOnce(&mut CityDraft),
) -> Street {
    a_street_routed(home, lay, |_| Vec::new())
}

/// The same, with her route changed: `rerouted` names ground the route runs over (`true`) or leaves out (`false`) beside
/// what is drawn.
pub(crate) fn a_street_routed(
    home: Option<StreetId>,
    lay: impl FnOnce(&mut CityDraft),
    rerouted: impl FnOnce(&CityMap) -> Vec<(CellRect, bool)>,
) -> Street {
    a_street_over(home, lay, rerouted, &[])
}

/// Her route with the streets of `more` on it too, each walked along one of its two sidewalks: 0 for the upper or western
/// one, 1 for the other.
pub(crate) fn a_street_crossing(more: &[(StreetId, usize)]) -> Street {
    let walked = |map: &CityMap| {
        let band = |(of, side): &(StreetId, usize)| {
            let street = map.street_network().by_key(*of).expect("a street");
            let bands = map
                .lattice()
                .sidewalk_bands(street.tile_rect(), street.is_horizontal());
            (bands[*side], true)
        };
        more.iter().map(band).collect()
    };
    let streets: Vec<StreetId> = more.iter().map(|(of, _)| *of).collect();
    a_street_over(None, |_| {}, walked, &streets)
}

fn a_street_over(
    home: Option<StreetId>,
    lay: impl FnOnce(&mut CityDraft),
    rerouted: impl FnOnce(&CityMap) -> Vec<(CellRect, bool)>,
    routes: &[StreetId],
) -> Street {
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
    for tile in CellRect::at(Cell::ZERO, map.lattice().map_tiles()).cells() {
        if city.tile_at(tile) == TileType::Forest {
            node_depth[grid.node_at(tile) as usize] = 0;
        }
    }
    for (rect, is_walked) in rerouted(&map) {
        let depth = if is_walked { 0 } else { Corridor::DEEP as u8 };
        for tile in rect.cells() {
            node_depth[grid.node_at(tile) as usize] = depth;
        }
    }
    let mut segment_depth: OrderedMap<StreetId, i64> = map
        .street_network()
        .segments()
        .iter()
        .map(|segment| (segment.key(), 1))
        .collect();
    segment_depth.insert(key(3, 3), 0);
    segment_depth.insert(key(8, 2), 2);
    for street in routes {
        segment_depth.insert(*street, 0);
    }
    let found = FoundCorridor {
        node_depth,
        segment_depth,
        gaps: [key(3, 4)].into_iter().collect(),
        junctions: vec![Cell::new(3, 3), Cell::new(4, 3)],
        home_street: home,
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
    pub(crate) fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    pub(crate) fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// `across` tiles into the street from its upper front and `along` tiles from its west end.
    pub(crate) fn tile(&self, street: StreetId, along: i32, across: i32) -> Cell {
        let street = self.map.street_network().by_key(street).expect("a street");
        street.tile_rect().position + Cell::new(along, across)
    }

    pub(crate) fn plan(&self, id: &str, tile: Cell) -> EventPlan {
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

    pub(crate) fn rules(&self) -> StreetRules {
        StreetRules::new(Rc::new(self.pictures.clone()))
    }

    pub(crate) fn judge(&self, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        self.rules().room(self.city(), asked)
    }

    pub(crate) fn left(
        &self,
        plan: &EventPlan,
        asked: &RulesAsk<'_>,
        among: &[&EventPlan],
    ) -> RoomLeft {
        let tile = self.city().world_to_tile(plan.placed_at());
        let mut judge = self.judge(asked);
        judge.room(self.city(), plan, BlockerRole::Friction, tile, among)
    }

    pub(crate) fn routes(&self) -> RulesAsk<'_> {
        RulesAsk {
            corridor: Some(&self.corridor),
            ..RulesAsk::default()
        }
    }
}

/// A street no route comes near.
pub(crate) const FAR_OFF: (i32, i32) = (7, 7);

pub(crate) fn far_off() -> StreetId {
    key(FAR_OFF.0, FAR_OFF.1)
}

/// The escape's walk along the street `far_off()`, from its west end to its east end.
pub(crate) fn an_escape(street: &Street) -> facts::DayWalk {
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

/// What one rule says of `candidate`, built at the tile it is put on, among `among`.
pub(crate) fn allows(
    rule: &mut dyn Rule,
    city: CityNow<'_>,
    candidate: &EventPlan,
    among: &[&EventPlan],
) -> bool {
    let mut reads = Reads::default();
    reads.ask_among(Some(candidate), among);
    let candidate = reads.read_anew(candidate);
    let mut lines = LineGround::new(None);
    let mut asked = Asked {
        city,
        tile: city.world_to_tile(candidate.plan.placed_at()),
        candidate: &candidate,
        among: reads.among(),
        lines: &mut lines,
    };
    rule.allows(&mut asked)
}
