//! What a body's kind answers where it has nothing of its own to say, and the one reading of where it may stand.

use super::*;
use base::{CitySizes, StreetId, StreetLattice, TileType};
use facts::{CityDraft, CityMap, HeldFor, Today, TrafficSignals};
use ports::{
    CrowdId, CrowdView, FakeCrowd, FakeField, FakeLaneBody, FakePastHer, FakeTraffic, FakeWays,
    WalkerId,
};

/// A kind that says only what a kind has to say: it may be placed on a sidewalk or a road, and a body of soft seals
/// stops it.
#[derive(Default)]
struct Plain {
    may_off_the_map: bool,
    door_shuts: bool,
}

impl LaneKind for Plain {
    fn mover(&self) -> Mover {
        Mover::of(Mover::SOFT_SEALS)
    }
    fn shape(&self) -> GroundShape {
        GroundShape::point(1.0)
    }
    fn run_along(&mut self, _: bool) {}
    fn nose(&self) -> f64 {
        1.0
    }
    fn speeds(&self) -> (f64, f64) {
        (1.0, 2.0)
    }
    fn stride_length(&self) -> f64 {
        1.0
    }
    fn picture_reach(&self, _: bool) -> f64 {
        1.0
    }
    fn coats(&self) -> &[Color] {
        &[]
    }
    fn clear_ground_kind(&self, _: bool) -> i64 {
        0
    }
    fn lane_offsets(&self, _: CityNow<'_>, _: &LaneNow, _: i64) -> Vec<i64> {
        Vec::new()
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, _: &LaneNow, tile: Cell) -> bool {
        city.tile_at(tile) != TileType::Crossing
    }
    fn may_stand_on(&self, _: CityNow<'_>, _: &LaneNow, _: Cell) -> bool {
        true
    }
    fn cannot_go_on(&self, _: CityNow<'_>, _: &LaneNow, _: bool, _: Cell) -> bool {
        false
    }
    fn may_stand_off_the_map(&self, _: CityNow<'_>, _: &LaneNow, _: Cell) -> bool {
        self.may_off_the_map
    }
    fn is_shut_by_the_door(&self, _: StreetId) -> bool {
        self.door_shuts
    }
    fn choose_a_lane(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {}
    fn lane_center_here(&self, _: CityNow<'_>, _: &LaneNow) -> f64 {
        0.0
    }
    fn enter_at_an_end(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: i64) -> bool {
        false
    }
    fn has_left_the_map(&self, _: CityNow<'_>, _: &LaneNow, _: f64) -> bool {
        false
    }
    fn on_recycled(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {}
    fn begin_step(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) -> bool {
        false
    }
    fn give_way_on_the_step(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {}
    fn divert(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>, _: f64) {}
    fn on_turned_round(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {}
}

/// Streets of two blocks' worth: a sidewalk tile and a crosswalk tile of one street, and a building tile.
struct Ground {
    map: CityMap,
    today: Today,
}

const SIDEWALK: Cell = Cell { x: 0, y: 10 };
const PAINT: Cell = Cell { x: 1, y: 10 };
const BUILDING: Cell = Cell { x: 9, y: 9 };

impl Ground {
    fn new() -> Self {
        let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
        let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
        draft.set_tile(SIDEWALK, TileType::Sidewalk);
        draft.set_tile(PAINT, TileType::Crossing);
        let map = draft.finish();
        Self {
            today: Today::new(&map),
            map,
        }
    }
    fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    /// The street `tile` is on.
    fn street_of(&self, tile: Cell) -> StreetId {
        let network = self.map.street_network();
        network.segment_containing(tile).expect("a street").key()
    }
    /// A lane of a body that stands on `tile`.
    fn at(&self, tile: Cell) -> LaneNow {
        let place = self
            .city()
            .tile_rect_to_world(base::CellRect::at(tile, Cell::ONE))
            .center();
        let mut moves = facts::Moves::default();
        let id = CrowdId::Walker(WalkerId(0));
        FakeLaneBody::standing(id, place, Vec2::DOWN, &mut moves).lane
    }
    fn may(&self, kind: &Plain, tile: Cell) -> bool {
        kind.may_stand_here(self.city(), &self.at(tile))
    }
}

#[test]
fn a_body_may_stand_on_an_open_street_where_it_may_be_placed() {
    let ground = Ground::new();
    let kind = Plain::default();
    assert!(ground.may(&kind, SIDEWALK));
    assert!(
        !ground.may(&kind, PAINT),
        "its kind may not be placed there"
    );
    assert!(!ground.may(&kind, BUILDING), "no street");
    let off = Cell::new(-1, 10);
    assert!(!ground.may(&kind, off), "off the map");
    let goes_off = Plain {
        may_off_the_map: true,
        ..Plain::default()
    };
    assert!(ground.may(&goes_off, off));
    let mut ground = Ground::new();
    ground.today.seal_soft_tile(SIDEWALK);
    assert!(!ground.may(&kind, SIDEWALK), "a soft seal stops it");
}

/// A street held for the day is shut; one held for a door stays open but to who the door turns back.
#[test]
fn a_held_street_is_shut_but_for_a_door_that_lets_it_by() {
    let shut_to = Plain {
        door_shuts: true,
        ..Plain::default()
    };
    let open_to = Plain::default();
    for (why, shut_open, shut_turned_back) in [
        (HeldFor::Wall, true, true),
        (HeldFor::Door, false, true),
        (HeldFor::Home, false, false),
    ] {
        let mut ground = Ground::new();
        let street = ground.street_of(SIDEWALK);
        assert!(
            !open_to.is_street_shut_at(ground.city(), SIDEWALK),
            "not held"
        );
        ground.today.hold_segment(street, why);
        let city = ground.city();
        assert_eq!(
            open_to.is_street_shut_at(city, SIDEWALK),
            shut_open,
            "{why:?}"
        );
        assert_eq!(
            shut_to.is_street_shut_at(city, SIDEWALK),
            shut_turned_back,
            "{why:?}"
        );
        assert_eq!(ground.may(&open_to, SIDEWALK), !shut_open, "{why:?}");
    }
}

/// What a kind has nothing to say to says nothing: it stops nothing, hides nothing and changes nothing.
#[test]
fn a_kind_with_nothing_to_say_says_nothing() {
    let ground = Ground::new();
    let lane = ground.at(SIDEWALK);
    let mut kind = Plain::default();
    let city = ground.city();
    let lights = TrafficSignals::new(&ground.map);
    let (mut traffic, mut curbs) = (FakeTraffic::default(), FakeTraffic::default());
    let mut huts = FakeCrowd::default();
    let (past_her, ways) = (FakePastHer::default(), FakeWays::default());
    let field = FakeField(base::Rect::default());
    let turns = FakePastHer::default();
    let view = CrowdView::default();
    let mut moves = facts::Moves::default();
    let id = CrowdId::Walker(WalkerId(0));
    let body = FakeLaneBody::standing(id, lane.place, Vec2::DOWN, &mut moves);
    let streets = Streets {
        traffic: &mut traffic,
        curbs: &mut curbs,
        huts: &mut huts,
        past_her: &past_her,
        turns: &turns,
        ways: &ways,
        field: &field,
        pockets: &field,
        clear: &field,
        view: &view,
        city,
        lights: &lights,
        moves: &mut moves,
    };
    assert_eq!(kind.acts_within_tiles(), 1);
    assert!(!kind.scans_from_its_lane());
    assert_eq!(kind.placement_problem(city, &lane), None);
    assert!(kind.may_be_rolled_onto(city, &lane, SIDEWALK));
    assert!(kind.is_shut_by_a_hold());
    assert!(!kind.is_in_a_pocket(&lane, &streets));
    assert_eq!(kind.entry_room(city, &lane, true), 0.0);
    assert!(kind.has_room_here(&body, &streets));
    assert!(kind.is_clear_of_crossing_traffic(&body, &streets));
    assert!(kind.can_go_on_from_here(city, &lane));
    assert_eq!(kind.paced(&lane, &streets, 77.0), 77.0);
    assert_eq!(kind.paced_velocity(&lane, &streets, Vec2::LEFT), Vec2::LEFT);
    assert_eq!(kind.heading_in_the_arc(), Vec2::default());
    assert_eq!(kind.pace_seen_in_the_arc(), 1.0);
    assert!(!kind.is_blocked_by_a_figure(&lane, streets.moves));
    assert!(!kind.has_nowhere_to_turn());
    assert_eq!(
        (
            kind.steps_ahead(&lane, &streets),
            kind.is_quiet_for(&lane, &streets)
        ),
        (0, 0)
    );
    assert!(!kind.waits_for_people() && !kind.has_its_turn());
    assert_eq!(kind.has_stood(), 0.0);
    assert_eq!(
        kind.road_before_a_figure(&lane, streets.moves, 500.0),
        f64::INFINITY
    );
    assert!(!kind.sounds_its_horn_at(&body, Vec2::ZERO, 1.0));
    assert!(!kind.is_held_at_a_hut());
    assert_eq!(kind.past_her(), PastHerAnswer::NOTHING);
    let mut seen = ground_seen(lane.place);
    kind.dress(&mut seen, 41);
    assert_eq!(seen.dress, 41);
    assert_eq!(seen.coat, ground_seen(lane.place).coat);
}

fn ground_seen(at: Vec2) -> CrowdSeen {
    let mut moves = facts::Moves::default();
    FakeLaneBody::standing(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN, &mut moves).seen
}
