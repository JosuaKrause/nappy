//! Rules of the judge of a place: which tiles it asks about, in what order, which it takes, and what a place weighs a row.

use super::*;
use crate::tests::{lattice, row};
use base::{TileType, Vec2};
use facts::map::city_draft::CityDraft;
use facts::map::city_map::PrecinctSpan;
use facts::{FoundCorridor, Mover, ReachabilityGrid, Segment};
use ports::{FakeStreet, GroundWeights, RoomLeft};
use rows::PlacementView;
use std::cell::RefCell;

const REFUSED: f64 = f64::NEG_INFINITY;
const ROOMY: f64 = f64::INFINITY;

/// A builder and rules that answer by the tile and write down what they are asked.
#[derive(Clone, Default)]
struct Rules {
    /// How much room a tile leaves, all round where nothing is said.
    rooms: Rc<RefCell<OrderedMap<Cell, f64>>>,
    /// The tiles refused by the ground alone.
    by_the_ground: Rc<RefCell<Vec<Cell>>>,
    /// The tiles no route has room from.
    unbuilt: Vec<Cell>,
    /// Each plan asked for: the tile and the ground its route stays in.
    built: Rc<RefCell<Vec<(Cell, CellRect)>>>,
    /// How many plans each question was asked among.
    among: Rc<RefCell<Vec<usize>>>,
    /// How many rules there are to ask of a plan, one where nothing is said.
    rules: u32,
    asked: u32,
    /// The day the rows' roles are asked of, the first where nothing is said.
    day: i64,
}

fn middle(tile: Cell) -> Vec2 {
    lattice().grid().middle_of(tile)
}

fn tile_of(plan: Option<EventPlan>) -> Option<Cell> {
    Some(lattice().grid().tile_at(plan?.placed_at()))
}

impl BuildsPlans for Rules {
    fn build(&self, _: CityNow<'_>, asked: &BuildAsk, _: &mut Random) -> Option<EventPlan> {
        self.built.borrow_mut().push((asked.tile, asked.within));
        assert!(asked.passes_todays_bodies, "as the judge was told");
        (!self.unbuilt.contains(&asked.tile))
            .then(|| EventPlan::new(&asked.row, middle(asked.tile), &[]))
    }
    fn room_along(&self, _: CityNow<'_>, _: Cell, _: Cell) -> u32 {
        unreachable!("the judge asks for whole plans")
    }
}

impl RoomOnTheStreet for Rules {
    fn room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft {
        self.asked = self.rules;
        let left = self.go_on_with_room(city, candidate, role, tile, among);
        left.expect("every rule was asked")
    }
    fn go_on_with_room(
        &mut self,
        _: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        self.asked += 1;
        if self.asked < self.rules {
            return None;
        }
        self.asked = 0;
        self.among.borrow_mut().push(among.len());
        assert_eq!(role, role_for(candidate.row(), self.day.max(1)));
        assert_eq!(
            candidate.role(),
            BlockerRole::SetPiece,
            "it has the role it takes"
        );
        let said = self.rooms.borrow().get(&tile).copied();
        Some(RoomLeft {
            room: said.unwrap_or(ROOMY),
            is_the_grounds: self.by_the_ground.borrow().contains(&tile),
        })
    }
    fn role_it_takes(&self, _: CityNow<'_>, _: &EventPlan, _: BlockerRole) -> BlockerRole {
        BlockerRole::SetPiece
    }
    fn keeps_her_lines(&mut self, _: CityNow<'_>, _: &EventPlan, _: &[&EventPlan]) -> bool {
        unreachable!("dawn asks this")
    }
    fn keep_quiet(&mut self, _: &[base::Rect]) {}
    fn round(&self, _: &EventPlan, _: &[&EventPlan]) -> Vec<usize> {
        unreachable!("nobody here asks this")
    }
}

/// The street across the screen from the junction (1, 1), with sidewalks along it, a precinct where told.
fn street_of(draft: &mut CityDraft, is_precinct: bool) -> Segment {
    let street = Segment::new(&lattice(), Cell::new(1, 1), true);
    draft.fill_rect(street.tile_rect(), TileType::Road);
    for band in lattice().sidewalk_bands(street.tile_rect(), true) {
        draft.fill_rect(band, TileType::Sidewalk);
    }
    if is_precinct {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 1,
            from_block: 1,
            to_block: 1,
        });
    }
    street
}

fn drawn() -> CityDraft {
    CityDraft::new(&lattice(), lattice().ground_rule())
}

/// Three tiles of the street's near sidewalk.
fn place_on(street: Segment, first: i32) -> Location {
    let at = street.tile_rect().position + Cell::new(first, 0);
    let tiles = CellRect::at(at, Cell::new(3, 1));
    Location::new(
        Some(street),
        0,
        tiles,
        middle(at + Cell::new(1, 0)),
        PlacementView::OnTheRoute,
        true,
        LocationKind::Sidewalk,
        CellRect::default(),
    )
}

fn everywhere(place: &Location) -> FakeStreet {
    let around = place.tiles().grow(3);
    FakeStreet {
        offers: around.cells().map(|tile| (tile, 1.0)).collect(),
        ..FakeStreet::default()
    }
}

/// A judge over `rules` that takes the first tile allowed.
fn judge_of(rules: &Rules, ground: FakeStreet, asked: &JudgeAsk<'_>) -> Ground {
    let asked = JudgeAsk {
        day: 1,
        seed: 7,
        passes_todays_bodies: true,
        ..*asked
    };
    Ground::new(
        &asked,
        Rc::new(rules.clone()),
        Rc::new(ground),
        Box::new(rules.clone()),
    )
}

#[test]
fn the_first_tile_allowed_is_taken_or_the_roomiest_where_the_judge_is_told_so() {
    let mut draft = drawn();
    let place = place_on(street_of(&mut draft, false), 2);
    let city = draft.so_far();
    let tiles: Vec<Cell> = place.tiles().cells().collect();
    let cafe = row("cafe_tables");
    let rules = Rules::default();
    let roomiest = JudgeAsk {
        takes_the_roomiest: true,
        ..JudgeAsk::default()
    };
    let built = || rules.built.take().len();
    let rooms = |of: [f64; 3]| {
        rules.rooms.replace(tiles.iter().copied().zip(of).collect());
    };
    let asks = |of: &JudgeAsk<'_>| {
        let mut judge = judge_of(&rules, everywhere(&place), of);
        tile_of(judge.offer_on(city, &cafe, &place, &tiles, &[]))
    };
    rooms([REFUSED, 4.0, 9.0]);
    assert_eq!((asks(&JudgeAsk::default()), built()), (Some(tiles[1]), 2));
    assert_eq!((asks(&roomiest), built()), (Some(tiles[2]), 3));
    rooms([9.0, 4.0, 9.0]);
    assert_eq!(
        (asks(&roomiest), built()),
        (Some(tiles[0]), 3),
        "the first of equals"
    );
    rooms([9.0, ROOMY, ROOMY]);
    assert_eq!(
        (asks(&roomiest), built()),
        (Some(tiles[1]), 2),
        "room all round ends it"
    );
    rooms([REFUSED; 3]);
    assert_eq!((asks(&roomiest), built()), (None, 3));
    // In the order handed, and nothing for no tiles.
    rooms([4.0; 3]);
    let mut judge = judge_of(&rules, everywhere(&place), &JudgeAsk::default());
    let backwards: Vec<Cell> = tiles.iter().rev().copied().collect();
    let taken = judge.offer_on(city, &cafe, &place, &backwards, &[]);
    assert_eq!(tile_of(taken), Some(tiles[2]));
    assert!(judge.offer_on(city, &cafe, &place, &[], &[]).is_none());
}

#[test]
fn a_row_is_asked_about_on_every_tile_that_suits_it_in_an_order_of_the_places_own() {
    let mut draft = drawn();
    let street = street_of(&mut draft, false);
    let place = place_on(street, 2);
    let city = draft.so_far();
    let tiles: Vec<Cell> = place.tiles().cells().collect();
    let (cafe, stall) = (row("cafe_tables"), row("market_stall"));
    let asked = |row: &Rc<EventDef>, place: &Location, ground: FakeStreet, of: JudgeAsk<'_>| {
        let rules = Rules::default();
        let every = place.tiles().grow(2).cells().map(|tile| (tile, REFUSED));
        rules.rooms.replace(every.collect());
        let mut judge = judge_of(&rules, ground, &of);
        assert!(judge.offer(city, row, place, &[]).is_none());
        let built = rules.built.take();
        built.into_iter().map(|(tile, _)| tile).collect::<Vec<_>>()
    };
    let plain = |row: &Rc<EventDef>, place: &Location| {
        asked(row, place, everywhere(place), JudgeAsk::default())
    };
    let order = plain(&cafe, &place);
    assert_eq!(plain(&cafe, &place), order, "the same whenever it is asked");
    let mut sorted = order.clone();
    sorted.sort_unstable();
    assert_eq!(sorted, tiles, "each tile once");
    // Another row and another place have an order of their own.
    let others: Vec<Vec<Cell>> = (0..5)
        .flat_map(|first| {
            let shift = Cell::new(first - 2, 0);
            let back = move |order: Vec<Cell>| order.into_iter().map(|at| at - shift).collect();
            let there = place_on(street, first);
            [&cafe, &stall].map(|row| back(plain(row, &there)))
        })
        .collect();
    assert!(others.iter().any(|other| *other != order));
    // A tile that is not the row's ground, or none of the place's kind, is not asked about.
    let mut narrow = everywhere(&place);
    narrow.offers.retain(|(tile, _)| *tile != tiles[1]);
    let left = asked(&cafe, &place, narrow, JudgeAsk::default());
    assert!(left.len() == 2 && !left.contains(&tiles[1]));
    let section = Location::new(
        Some(street),
        0,
        place.tiles().grow(1),
        place.center(),
        PlacementView::OnTheRoute,
        true,
        LocationKind::Section,
        CellRect::default(),
    );
    let roads = plain(&cafe, &section);
    assert!(
        roads
            .iter()
            .all(|tile| city.tile_at(*tile) == TileType::Road),
        "{roads:?}"
    );
    // Nor one so near to where she is put down that it could hurt her there.
    let clear = clearance_around_her(&cafe);
    for (short_of_it, count) in [(1.0, 2), (-1.0, 3)] {
        let start = middle(tiles[0]) - Vec2::new(clear - short_of_it, 0.0);
        let beside_her = JudgeAsk {
            she_starts_at: Some(start),
            ..JudgeAsk::default()
        };
        let left = asked(&cafe, &place, everywhere(&place), beside_her);
        assert_eq!(left.len(), count, "{left:?}");
        assert_eq!(left.contains(&tiles[0]), count == 3);
    }
}

#[test]
fn a_row_drawn_to_the_piles_is_asked_beside_one_first_and_weighs_a_place_beside_one_more() {
    let mut draft = drawn();
    let street = street_of(&mut draft, false);
    let city = draft.so_far();
    let mouse = row("alley_mouse");
    assert!(mouse.is_drawn_to_sack_piles());
    for first in 0..4 {
        let place = place_on(street, first);
        let tiles: Vec<Cell> = place.tiles().cells().collect();
        let pile = [tiles[2] + Cell::new(1, 1)];
        let asked = JudgeAsk {
            sack_piles: &pile,
            ..JudgeAsk::default()
        };
        let rules = Rules::default();
        let mut judge = judge_of(&rules, everywhere(&place), &asked);
        assert_eq!(
            tile_of(judge.offer(city, &mouse, &place, &[])),
            Some(tiles[2])
        );
        assert_eq!(judge.scale(city, &mouse, &place), 5.0);
        assert_eq!(judge.scale(city, &row("cafe_tables"), &place), 1.0);
        assert_eq!(judge.scale(city, &mouse, &place_on(street, first - 2)), 1.0);
    }
}

#[test]
fn a_route_is_built_inside_its_places_run_where_the_judge_is_told_so() {
    let mut draft = drawn();
    let place = place_on(street_of(&mut draft, false), 2);
    for keeps in [true, false] {
        let rules = Rules::default();
        let asked = JudgeAsk {
            keeps_routes_on_the_run: keeps,
            ..JudgeAsk::default()
        };
        let mut judge = judge_of(&rules, everywhere(&place), &asked);
        judge.offer(draft.so_far(), &row("chatting_mother"), &place, &[]);
        let within = rules.built.take()[0].1;
        let run = if keeps {
            place.run()
        } else {
            CellRect::default()
        };
        assert_eq!(within, run);
    }
}

/// What only the ground refuses is refused whatever is placed, so it is not asked again; what a plan refuses is.
#[test]
fn a_row_the_ground_alone_refuses_everywhere_is_asked_about_once() {
    let mut draft = drawn();
    let street = street_of(&mut draft, false);
    let (place, other) = (place_on(street, 0), place_on(street, 4));
    let city = draft.so_far();
    let (cafe, stall) = (row("cafe_tables"), row("market_stall"));
    let rules = Rules::default();
    let all: Vec<Cell> = street.tile_rect().cells().collect();
    rules
        .rooms
        .replace(all.iter().map(|tile| (*tile, REFUSED)).collect());
    rules.by_the_ground.replace(all.clone());
    let ground = FakeStreet {
        offers: all.iter().map(|tile| (*tile, 1.0)).collect(),
        ..FakeStreet::default()
    };
    let standing = EventPlan::new(&stall, Vec2::new(3000.0, 3000.0), &[]);
    let mut judge = judge_of(&rules, ground.clone(), &JudgeAsk::default());
    let mut asks = |row: &Rc<EventDef>, place: &Location, among: &[&EventPlan]| {
        assert!(judge.offer(city, row, place, among).is_none());
        rules.built.take().len()
    };
    assert_eq!(asks(&cafe, &place, &[]), 3);
    assert_eq!(asks(&cafe, &place, &[&standing]), 0);
    assert_eq!(asks(&cafe, &other, &[]), 3);
    assert_eq!(asks(&stall, &place, &[]), 3);
    // The tiles a caller brings are no answer for the whole place.
    let tiles: Vec<Cell> = place.tiles().cells().take(1).collect();
    let mut brought = judge_of(&rules, ground.clone(), &JudgeAsk::default());
    assert!(brought.offer_on(city, &cafe, &place, &tiles, &[]).is_none());
    rules.built.take();
    assert!(brought.offer(city, &cafe, &place, &[]).is_none());
    assert_eq!(rules.built.take().len(), 3);
    // One tile refused by what is placed, and the row is asked about again.
    rules
        .by_the_ground
        .borrow_mut()
        .retain(|tile| *tile != tiles[0]);
    let mut by_a_plan = judge_of(&rules, ground, &JudgeAsk::default());
    for _ in 0..2 {
        assert!(by_a_plan.offer(city, &cafe, &place, &[]).is_none());
        assert_eq!(rules.built.take().len(), 3);
    }
}

#[test]
fn a_question_asked_a_piece_at_a_time_takes_a_rule_a_step_and_ends_as_the_whole_one() {
    let mut draft = drawn();
    let place = place_on(street_of(&mut draft, false), 2);
    let city = draft.so_far();
    let cafe = row("cafe_tables");
    let standing = [EventPlan::new(&cafe, Vec2::new(3000.0, 3000.0), &[])];
    let asked = JudgeAsk {
        standing: &standing,
        ..JudgeAsk::default()
    };
    let rules = Rules {
        rules: 3,
        ..Rules::default()
    };
    let mut judge = judge_of(&rules, everywhere(&place), &asked);
    let whole = judge.offer(city, &cafe, &place, &[]);
    assert_eq!(rules.among.take(), [1], "among what stands besides");
    let first = tile_of(whole).expect("the first tile is taken");
    rules.rooms.borrow_mut().insert(first, REFUSED);
    rules.built.take();
    let beside = EventPlan::new(&cafe, Vec2::new(2000.0, 2000.0), &[]);
    let mut steps = 0;
    let taken = loop {
        steps += 1;
        let answer = judge.go_on_with_offer(city, &cafe, &place, &[&beside]);
        assert_eq!(rules.built.borrow().len(), if steps <= 3 { 1 } else { 2 });
        if let Some(answer) = answer {
            break answer;
        }
    };
    assert_eq!(steps, 6, "three rules of each of two tiles");
    assert_eq!(rules.among.take(), [2, 2]);
    assert_ne!(tile_of(taken), Some(first));
    // Another question in the middle begins this one again.
    rules.built.take();
    assert!(judge.go_on_with_offer(city, &cafe, &place, &[]).is_none());
    assert!(
        judge
            .go_on_with_offer(city, &cafe, &place, &[&beside])
            .is_none()
    );
    assert_eq!(rules.built.take().len(), 2);
    judge.prepare();
    assert!(
        judge
            .go_on_with_offer(city, &cafe, &place, &[&beside])
            .is_none()
    );
    assert_eq!(rules.built.take().len(), 1, "and so does a new round");
    // Asked whole in the middle, it goes on from the tile it had come to, whose rules are asked again.
    let taken = judge.offer(city, &cafe, &place, &[&beside]);
    assert_eq!(rules.built.take().len(), 1, "the second tile alone");
    assert_ne!(tile_of(taken).expect("it is taken"), first);
    // Where the tile it had come to is allowed, that is the one taken; and a whole question among other plans is another.
    for (among, built) in [(vec![&beside], 0), (vec![], 1)] {
        let free = Rules {
            rules: 3,
            ..Rules::default()
        };
        let mut judge = judge_of(&free, everywhere(&place), &asked);
        let answer = judge.go_on_with_offer(city, &cafe, &place, &[&beside]);
        assert!(answer.is_none());
        free.built.take();
        let taken = judge.offer(city, &cafe, &place, &among);
        assert_eq!(free.built.take().len(), built);
        assert_eq!(tile_of(taken), Some(first));
    }
    // So does the same row standing somewhere else, and the same plan laid anew where it stood.
    let elsewhere = EventPlan::new(&cafe, Vec2::new(2500.0, 2000.0), &[]);
    let mut again = beside.clone();
    again.stand_where(&beside);
    assert!(again.version() > beside.version() && again.placed_at() == beside.placed_at());
    for other in [&elsewhere, &again] {
        // A judge of its own, so that the rules it is asked count from the first one again.
        let mut judge = judge_of(&rules, everywhere(&place), &asked);
        rules.built.take();
        for among in [&beside, other] {
            assert!(
                judge
                    .go_on_with_offer(city, &cafe, &place, &[among])
                    .is_none()
            );
        }
        assert_eq!(rules.built.take().len(), 2, "begun again");
    }
    // A tile no route has room from is passed over within a step.
    let unbuilt = Rules {
        unbuilt: vec![first],
        ..Rules::default()
    };
    let mut judge = judge_of(&unbuilt, everywhere(&place), &JudgeAsk::default());
    assert!(
        judge
            .go_on_with_offer(city, &cafe, &place, &[])
            .flatten()
            .is_some()
    );
    assert_eq!(unbuilt.built.take().len(), 2);
}

/// A precinct's copies for every row, a gap's besides for a wall by its cost that does not end the day; off the streets
/// neither.
#[test]
fn a_place_weighs_a_row_by_its_own_ground_whoever_asks_first() {
    let truck = row("military_convoy");
    let cafe = row("cafe_tables");
    let day = 1;
    let weights = GroundWeights {
        precinct: 4,
        gap: 6,
        rim: 50,
        deep: 70,
    };
    for (is_precinct, is_gap) in [(true, true), (true, false), (false, true), (false, false)] {
        let mut draft = drawn();
        let street = street_of(&mut draft, is_precinct);
        let place = place_on(street, 2);
        let city = draft.so_far();
        let grid = Rc::new(ReachabilityGrid::build(city, Some(Mover::ground())));
        let found = FoundCorridor {
            gaps: is_gap.then(|| street.key()).into_iter().collect(),
            ..FoundCorridor::default()
        };
        let corridor = Corridor::new(found, grid, draft.laid());
        let off_the_streets = Location::new(
            None,
            0,
            place.tiles(),
            place.center(),
            PlacementView::OnTheRoute,
            true,
            LocationKind::Open,
            place.tiles(),
        );
        let ends_it =
            rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice());
        let ends_it = ends_it
            .all()
            .iter()
            .find(|row| row.ends_the_day() && role_for(row, day) == BlockerRole::Wall);
        let ends_it = Rc::clone(ends_it.expect("a row that ends the day"));
        assert_eq!(role_for(&truck, day), BlockerRole::Wall);
        let friction =
            rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice());
        let friction = friction.all().iter().find(|row| {
            role_for(row, day) == BlockerRole::Friction && !row.is_drawn_to_sack_piles()
        });
        let friction = Rc::clone(friction.expect("a row of friction"));
        let ground = FakeStreet {
            // The cost makes a wall of a row the day does not take for one too.
            walls: vec![truck.id(), ends_it.id(), friction.id()],
            weights,
            ..FakeStreet::default()
        };
        let precinct = if is_precinct { 4.0 } else { 1.0 };
        let gap = if is_gap { 6.0 } else { 1.0 };
        for truck_first in [true, false] {
            let asked = JudgeAsk {
                corridor: Some(&corridor),
                ..JudgeAsk::default()
            };
            let mut judge = judge_of(&Rules::default(), ground.clone(), &asked);
            let mut wanted = [
                (&truck, precinct * gap),
                (&cafe, precinct),
                (&ends_it, precinct),
            ];
            if !truck_first {
                wanted.reverse();
            }
            assert_eq!(judge.scale(city, &friction, &place), precinct);
            for (row, weight) in wanted.iter().chain(&wanted) {
                assert_eq!(judge.scale(city, row, &place), *weight, "{}", row.id());
                assert_eq!(judge.scale(city, row, &off_the_streets), 1.0);
            }
        }
        // A walk with no routes has no gap.
        let mut judge = judge_of(&Rules::default(), ground, &JudgeAsk::default());
        assert_eq!(judge.scale(city, &truck, &place), precinct);
        assert_eq!(judge.ground().weights(), weights);
    }
}

/// A precinct is one whichever way its street runs.
#[test]
fn a_precinct_down_the_screen_weighs_as_one_across() {
    let mut draft = drawn();
    let street = Segment::new(&lattice(), Cell::new(1, 1), false);
    draft.fill_rect(street.tile_rect(), TileType::Road);
    draft.add_precinct(PrecinctSpan {
        runs_up: true,
        corridor: 1,
        from_block: 1,
        to_block: 1,
    });
    let at = street.tile_rect().position + Cell::new(0, 2);
    let tiles = CellRect::at(at, Cell::new(1, 3));
    let place = Location::new(
        Some(street),
        0,
        tiles,
        middle(at + Cell::new(0, 1)),
        PlacementView::OnTheRoute,
        true,
        LocationKind::Sidewalk,
        CellRect::default(),
    );
    let ground = FakeStreet {
        weights: GroundWeights {
            precinct: 4,
            gap: 6,
            rim: 50,
            deep: 70,
        },
        ..FakeStreet::default()
    };
    let mut judge = judge_of(&Rules::default(), ground, &JudgeAsk::default());
    assert_eq!(
        judge.scale(draft.so_far(), &row("cafe_tables"), &place),
        4.0
    );
}

/// The order a judge made as the root makes it asks about the tiles of a place.
fn asked_in_order(
    city: CityNow<'_>,
    place: &Location,
    row: &Rc<EventDef>,
    day: i64,
    seed: i64,
) -> Vec<Cell> {
    let rules = Rules::default();
    let every = place.tiles().cells().map(|tile| (tile, REFUSED));
    rules.rooms.replace(every.collect());
    let asked = JudgeAsk {
        day,
        seed,
        passes_todays_bodies: true,
        ..JudgeAsk::default()
    };
    let mut judge = ports::MakesTheDraw::judge(
        &crate::DawnDraws,
        &asked,
        Rc::new(rules.clone()),
        Rc::new(everywhere(place)),
        Box::new(rules.clone()),
    );
    assert!(judge.offer(city, row, place, &[]).is_none());
    let built = rules.built.take();
    built.into_iter().map(|(tile, _)| tile).collect()
}

#[test]
fn the_order_of_a_places_tiles_is_the_days_the_places_and_the_rows() {
    let mut draft = drawn();
    let street = street_of(&mut draft, false);
    let city = draft.so_far();
    let (cafe, stall) = (row("cafe_tables"), row("market_stall"));
    let of = |row: &Rc<EventDef>, seed: i64| -> Vec<Vec<Cell>> {
        (0..5)
            .map(|first| asked_in_order(city, &place_on(street, first), row, 1, seed))
            .collect()
    };
    let first = of(&cafe, 7);
    assert_eq!(of(&cafe, 7), first);
    assert_ne!(of(&cafe, 8), first, "another day");
    assert_ne!(of(&stall, 7), first, "another row");
}

/// A row the director sends on the early days stands on the map later, and is something else to the routes then.
#[test]
fn what_a_row_is_to_the_routes_is_asked_of_the_day() {
    let rows =
        rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice());
    let row = rows
        .all()
        .iter()
        .find(|row| role_for(row, 1) != role_for(row, 14))
        .expect("a row whose siting switches");
    let row = Rc::clone(row);
    let mut draft = drawn();
    let place = place_on(street_of(&mut draft, false), 2);
    for day in [1, 14] {
        let rules = Rules {
            day,
            ..Rules::default()
        };
        let asked = JudgeAsk {
            day,
            passes_todays_bodies: true,
            ..JudgeAsk::default()
        };
        let mut judge = Ground::new(
            &asked,
            Rc::new(rules.clone()),
            Rc::new(everywhere(&place)),
            Box::new(rules.clone()),
        );
        assert!(judge.offer(draft.so_far(), &row, &place, &[]).is_some());
        assert_eq!(
            rules.among.borrow().len(),
            1,
            "asked in the role of day {day}"
        );
    }
}
