//! How what sends events to her, in `the-event-manager`, gets everything it asks: the hardest askers of its three files
//! (`walk_siting.gd`, `event_director.gd`, `events_ahead.gd`) as calls against [`AroundHer`], and a street of fakes they
//! run on.
//!
//! This is the contract's own proof and no beginning of the part: each asker goes only as deep as its calls need.

use base::{Cell, CellRect, CitySizes, OrderedMap, Rect, RunTrace, StreetLattice, Vec2, tuning};
use facts::{
    BodyOwner, CityDraft, CityNow, Corridor, EventId, EventPlan, FireStreets, FoundCorridor, Gates,
    GrownRoutes, Location, LocationKind, Moves, PlanId, ReachabilityGrid, RouteBranch, RouteTree,
    RunState, Today,
};
use ports::{
    AroundHer, AskedAgain, Comes, ComesBy, DaysPlans, DrawnStreet, EventNow, EventWord, FakeCity,
    FakeClock, FakeCrowd, FakeDawn, FakeEvents, FakeFronts, FakeLegs, FakePlaces, FakePlans,
    FakeReach, FakeStreet, FakeUnit, FakeWays, GoesOnBy, GroundAndPlans, HerNow, InView,
    LocationId, MayGoOn, Owed, OwnsWarnings, PlaceBook, Readiness, SeenGround, Sight, Spawn, Start,
    StartAsk, StartRule, Told, VehicleNow, Warned, WarnedBy, WarningBoard, WarningId, WhatStands,
    WhereToStart,
};
use rows::{EventCatalogue, EventDef, PictureSizes};
use std::cell::RefCell;
use std::rc::Rc;

/// What the part keeps of its own between two steps, as far as the askers below need it.
#[derive(Default)]
struct Sender {
    /// The day's doors, and what is owed to her walk by its number.
    doors: Vec<Vec2>,
    on_her_way: Vec<PlanId>,
    laid: OrderedMap<PlanId, LocationId>,
    sent: Vec<EventId>,
    owed_again: Vec<String>,
}

/// A place is free to her walk while nobody holds it: one no unit has drawn yet, or one that was drawn and left empty.
fn is_free(around: &AroundHer<'_>, place: LocationId) -> bool {
    around
        .book
        .get(place)
        .is_some_and(|it| it.is_available() && !it.is_taken())
}

fn drawing_of(row: &Rc<EventDef>, sizes: &PictureSizes) -> Rect {
    rows::event_boxes::arriving_footprint_of(sizes, row)
}

/// `walk_siting.gd`, `lay_ahead()`: on a day that keeps streets open for the engine, a row that burns its front is offered
/// the places on those alone, where the nearest of them is within ten blocks of the nearest of all.
fn on_a_fire_street_if_as_near(
    around: &AroundHer<'_>,
    row: &EventDef,
    offers: OrderedMap<LocationId, Vec<Cell>>,
) -> OrderedMap<LocationId, Vec<Cell>> {
    let Some(city) = around.on.ground.city() else {
        return offers;
    };
    if !row.burns_its_front() || around.fires.is_empty() {
        return offers;
    }
    let may_burn = |tile: &Cell| {
        let street = city.map.street_network().segment_containing(*tile);
        street.is_some_and(|street| around.fires.may_burn.has(&street.key()))
    };
    let mut preferred = OrderedMap::new();
    for (place, tiles) in offers.iter() {
        let burning: Vec<Cell> = tiles.iter().copied().filter(may_burn).collect();
        if !burning.is_empty() {
            preferred.insert(*place, burning);
        }
    }
    let walk = |offers: &OrderedMap<LocationId, Vec<Cell>>| {
        let first = offers.values().next().and_then(|tiles| tiles.first());
        first.map_or(f64::INFINITY, |tile| {
            around
                .on
                .ground
                .tile_to_world(*tile)
                .distance_to(around.her.place)
        })
    };
    let as_far_as = walk(&offers) + 10.0 * city.map.lattice().longest_period_px();
    if walk(&preferred) <= as_far_as && !preferred.is_empty() {
        preferred
    } else {
        offers
    }
}

/// `walk_siting.gd`: the ground on her branch, its tiles grouped by the place that holds them, the places no unit has
/// drawn yet before those that were drawn and left empty.
fn on_her_branch(around: &AroundHer<'_>, row: &Rc<EventDef>) -> OrderedMap<LocationId, Vec<Cell>> {
    let (mut undrawn, mut left_empty) = (OrderedMap::new(), OrderedMap::new());
    let Some(city) = around.on.ground.city() else {
        return undrawn;
    };
    let Some(routes) = around.routes else {
        return undrawn;
    };
    let her = around.her;
    let ahead = routes.cells_ahead(her.place, her.facing, tuning::EVENT_STREAM_RADIUS * 4.0);
    for (tile, _) in around.ground.offers_for(row, None) {
        let here = around.on.ground.tile_to_world(*tile);
        let is_on_it = ahead.has(&city.map.route_cells().cell_of(*tile));
        if !is_on_it || around.view.to_place_out_of().sees(here) {
            continue;
        }
        let Some(place) = around.book.holding(*tile, city.tile_at(*tile)) else {
            continue;
        };
        if is_free(around, place) && !routes.branches_on(*tile).is_empty() {
            let places = if around.book.get(place).is_some_and(Location::is_drawn) {
                &mut left_empty
            } else {
                &mut undrawn
            };
            places.get_or_insert_with(place, Vec::new).push(*tile);
        }
    }
    for (place, tiles) in left_empty.iter() {
        undrawn.insert(*place, tiles.clone());
    }
    undrawn
}

impl Sender {
    /// `walk_siting.gd`, `lay_ahead()` and `_stand()`: a plan that is in the day's list already, laid for the first time or
    /// laid again, takes the place, the route, the facing and the role of what the judge offers.
    fn lay_ahead(&mut self, id: PlanId, around: &mut AroundHer<'_>) -> bool {
        let row = around.on.plans.plan(id).row().clone();
        let offers = on_a_fire_street_if_as_near(around, &row, on_her_branch(around, &row));
        for (place, tiles) in offers.iter() {
            let offered = {
                let plans = &*around.on.plans;
                let others = plans.ids().iter().filter(|other| **other != id);
                let among: Vec<&EventPlan> = others.map(|other| plans.plan(*other)).collect();
                let (Some(city), Some(location)) =
                    (around.on.ground.city(), around.book.get(*place))
                else {
                    return false;
                };
                around.judge.offer_on(city, &row, location, tiles, &among)
            };
            let Some(sited) = offered else { continue };
            if let Some(before) = self.laid.get(&id) {
                around.book.give_back(*before, id);
            }
            around.on.plans.stand_where(id, &sited);
            around.book.take_for_her_walk(*place, id);
            around.events.move_the_body(&mut around.on, id);
            self.laid.insert(id, *place);
            return true;
        }
        false
    }

    /// `event_director.gd`, `site_what_is_on_her_way()`: what has been in the world or is spent is no longer the walk's to
    /// move; what she turned away from is laid again.
    fn site_what_is_on_her_way(&mut self, around: &mut AroundHer<'_>) {
        self.on_her_way.retain(|id| {
            let today = around.on.plans.today(*id);
            !today.has_been_in_the_world() && !today.is_spent()
        });
        let her = around.her;
        for id in self.on_her_way.clone() {
            let plan = around.on.plans.plan(id);
            let is_ahead = |plan: &EventPlan| {
                around
                    .routes
                    .is_some_and(|routes| routes.is_ahead(her.place, her.facing, plan.placed_at()))
            };
            if !plan.is_placed() || !is_ahead(plan) {
                self.lay_ahead(id, around);
            }
        }
    }

    /// `events_ahead.gd`, `_draw_what_is_wanted()` and `_work_the_units_ahead()`: a unit she could see is drawn now, one
    /// farther off is worked at for what is left of the step.
    fn draw_what_comes_near(&mut self, stream_radius: f64, around: &mut AroundHer<'_>) {
        let her = around.her.place;
        for unit in around.draw.undrawn_within(her, stream_radius) {
            let laid = around.draw.draw(unit, &mut around.on, around.book);
            for id in &laid {
                if around.on.plans.plan(*id).is_handed_to_her_walk() {
                    self.on_her_way.push(*id);
                }
            }
            let plans = &*around.on.plans;
            let placed: Vec<&EventPlan> = laid.iter().map(|id| plans.plan(*id)).collect();
            if let Some(city) = around.on.ground.city() {
                around.reach.shut_more(city, &placed);
            }
        }
        let began = around.clock.now();
        let clock = around.clock;
        let mut spent = || clock.now() - began >= base::work_budgets::WORK_AHEAD_BUDGET_USEC;
        let farther = stream_radius + around.draw.draw_ahead();
        for unit in around.draw.undrawn_within(her, farther) {
            let Some(city) = around.on.ground.city() else {
                return;
            };
            let street = DrawnStreet {
                city,
                plans: &*around.on.plans,
                book: &*around.book,
            };
            let is_ready = around.draw.readiness(unit, street) == Readiness::Ready;
            if !is_ready && !around.draw.work_towards(unit, street, &mut spent) {
                return;
            }
        }
    }

    /// `events_ahead.gd`, `_warn_down_her_line()`: the first place is found here, and everything later questions need goes
    /// up with the badge.
    fn warn_down_her_line(
        &mut self,
        row: &Rc<EventDef>,
        around: &mut AroundHer<'_>,
    ) -> Option<WarningId> {
        let is_the_pelican = around.events.rolls_a_pelican(&mut around.on, row);
        let (her, direction) = (around.her.place, around.her.facing);
        let sight = Sight {
            world: &*around.on.ground,
            view: around.view,
        };
        let asked = StartAsk {
            her,
            drawing: drawing_of(row, around.sizes),
            mover: Some(ports::mover_for(row)),
            in_sight: true,
        };
        let place = around
            .starts
            .just_out_of_sight(sight, asked.drawing, her, direction);
        if !around.starts.comes_to_her(sight, &asked, place, -direction) {
            let again = AskedAgain::default();
            let owed = Owed {
                row: row.clone(),
                by: WarnedBy::Sender,
                which: 0,
                again,
            };
            around.warnings.owe(owed, her);
            return None;
        }
        Some(around.warnings.put_up(Warned {
            row: row.clone(),
            logged_name: row.id().to_owned(),
            is_the_pelican,
            by: WarnedBy::Sender,
            way: ComesBy::HerLine { direction },
            place,
            her,
            along: Some(direction),
        }))
    }

    /// `event_director.gd`, `clear_to_send()` and `_clear_of_the_plans()`.
    fn is_clear_to_send(&self, on: WhatStands<'_>, row: &Rc<EventDef>, path: &[Vec2]) -> bool {
        self.may_take(on, GoesOnBy::TheDaysRule, row, path)
    }

    /// `events_ahead.gd`, `light_what_she_never_met()`: what she never came by is laid off her path, seen by nobody,
    /// spent, and its ground given back.
    fn light_what_she_never_met(&mut self, around: &mut AroundHer<'_>) -> Option<PlanId> {
        let id = around.on.plans.ids().iter().copied().find(|id| {
            let today = around.on.plans.today(*id);
            around.on.plans.plan(*id).is_a_set_piece_on_her_way()
                && !today.has_been_in_the_world()
                && !today.is_spent()
        })?;
        if !self.lay_ahead(id, around) {
            return None;
        }
        around.events.stream(&mut around.on, id, true);
        around.events.stream(&mut around.on, id, false);
        around.on.plans.today_mut(id).spend();
        around.on.ground.release(BodyOwner::Plan(id));
        around
            .on
            .told
            .push(Told::EventLitUnmet(around.on.plans.plan(id).row().id()));
        Some(id)
    }

    /// `events_ahead.gd`, `let_the_officers_out()`: a vehicle that has stopped lets its men out, clear of her and each
    /// other.
    fn let_the_officers_out(&mut self, around: &mut AroundHer<'_>) {
        for id in around.events.ids().to_vec() {
            let Some(vehicle) = around
                .events
                .now(id)
                .and_then(|event| event.vehicle.clone())
            else {
                continue;
            };
            let Some(man) = vehicle.lets_out.filter(|_| vehicle.has_parked) else {
                continue;
            };
            let ways = vehicle.doors.iter().take(vehicle.officers_owed as usize);
            for at in ways.filter_map(|way| way.last()) {
                let out = Spawn {
                    was_warned: true,
                    ..Spawn::at(&man, *at, (around.her.place - *at).normalized())
                };
                let officer = around.events.spawn(&mut around.on, &out);
                let word = ports::EventWord::LetOut(officer);
                around
                    .events
                    .tell(&mut around.on, Some(around.her), id, word);
            }
        }
    }
}

impl MayGoOn for Sender {
    /// `event_director.gd`, `clear_to_go_on()`: clear of the day's doors, and of the field of every placed plan that is
    /// not spent and keeps it clear.
    fn may_take(
        &self,
        on: WhatStands<'_>,
        rule: GoesOnBy,
        row: &Rc<EventDef>,
        leg: &[Vec2],
    ) -> bool {
        let Some(from) = leg.first().copied() else {
            return false;
        };
        if rule == GoesOnBy::AnyWay {
            return true;
        }
        if !ports::is_clear_of_the_doors(from, leg, &self.doors, row.field_reach()) {
            return false;
        }
        let going_on = EventPlan::new(row, from, leg);
        on.plans.ids().iter().all(|id| {
            let (plan, today) = (on.plans.plan(*id), on.plans.today(*id));
            let counts = plan.is_placed() && !today.is_spent() && plan.keeps_its_field_clear();
            !counts || going_on.gap_to(plan) >= plan.field_reach()
        })
    }
}

impl OwnsWarnings for Sender {
    /// `events_ahead.gd`, the end of `_warn_down_her_line()`: it comes further along the line that was fixed, never along
    /// where she faces now. A way that is blocked there, or that would touch what stands, is no matter of waiting: the
    /// warning is withdrawn at once. Only a thing with no place to begin at is asked again.
    fn comes(&mut self, warned: &Warned, _: WarningId, around: &mut AroundHer<'_>) -> Comes {
        let her = around.her.place;
        let at = match &warned.way {
            ComesBy::HerLine { direction } | ComesBy::HerHeading { direction } => {
                let level = warned.place + *direction * (her - warned.place).dot(*direction);
                let out = around
                    .view
                    .clear_of_sight(level, *direction, Rect::default(), 0.0);
                level + *direction * out
            }
            ComesBy::ItsLane {
                lane,
                going,
                low,
                high,
            } => {
                let along = (her - *lane).dot(*going).clamp(*low, *high);
                *lane + *going * along
            }
            ComesBy::OutOfSight {
                start: Start { at, .. },
                ..
            } => *at,
            ComesBy::SetsOff(plan) => {
                if !around.events.may_set_off(&*around.on.plans, *plan) {
                    return Comes::NotYet;
                }
                let set_off = around.events.set_off(&mut around.on, *plan);
                return set_off.map_or(Comes::NotYet, |id| Comes::Came(vec![id]));
            }
            ComesBy::ToAStop(road) => match road.last() {
                Some(far) => *far,
                None => return Comes::Never,
            },
            ComesBy::ItsOwners(_) => return Comes::Never,
        };
        let world = &*around.on.ground;
        let route = [at, her];
        let path = around
            .ways
            .trim(world, &route, ports::mover_for(&warned.row));
        let on = WhatStands {
            world,
            plans: &*around.on.plans,
        };
        if path.len() < 2 || !self.is_clear_to_send(on, &warned.row, &path) {
            return Comes::Never;
        }
        let asked = Spawn {
            route: path,
            goes_on_by: GoesOnBy::ItsRouteAlone,
            is_the_pelican: warned.is_the_pelican,
            was_warned: true,
            ..Spawn::at(&warned.row, at, (her - at).normalized())
        };
        let id = around.events.spawn(&mut around.on, &asked);
        self.sent.push(id);
        Comes::Came(vec![id])
    }

    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        around.warnings.owe(owed, around.her.place);
    }

    /// `_owe_pursuer_again()` and its like.
    fn was_withdrawn(&mut self, warned: &Warned, _: WarningId, _: &mut AroundHer<'_>) {
        self.owed_again.push(warned.logged_name.clone());
    }
}

/// A straight street of fakes with her on it, and everything [`AroundHer`] lends.
struct Street {
    her: HerNow,
    rows: EventCatalogue,
    sizes: PictureSizes,
    routes: RouteTree,
    fires: FireStreets,
    run: RunState,
    view: SeenGround,
    passers: FakeCrowd,
    ways: FakeWays,
    dawn: FakeStreet,
    legs: FakeLegs,
    fronts: FakeFronts,
    lights: facts::TrafficSignals,
    clock: FakeClock,
    ground: FakeCity,
    plans: FakePlans,
    judge: FakePlaces,
    book: FakePlaces,
    draw: FakeDawn,
    reach: FakeReach,
    events: FakeEvents,
    warnings: WarningBoard,
    fronts_do: Vec<ports::FrontOrder>,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    trace: RunTrace,
}

/// Rows of the catalogue the tests stand on.
const RIDES_AT_HER: &str = "cyclist";
const WALKS_A_BEAT: &str = "dog_walker";

fn at(tile: Cell) -> Vec2 {
    Vec2::new(
        f64::from(tile.x) * 32.0 + 16.0,
        f64::from(tile.y) * 32.0 + 16.0,
    )
}

fn sidewalk(first: i32) -> Location {
    let tiles = CellRect::new(first, 2, 4, 1);
    let middle = at(Cell::new(first + 2, 2));
    let kind = LocationKind::Sidewalk;
    Location::new(
        None,
        0,
        tiles,
        middle,
        rows::PlacementView::OnTheRoute,
        true,
        kind,
        tiles,
    )
}

impl Street {
    /// A road between two sidewalks, her on the upper one at its left end, facing right.
    fn new() -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let rows = [
            "#".repeat(80),
            ".".repeat(80),
            ".".repeat(80),
            "=".repeat(80),
            ".".repeat(80),
        ];
        let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
        let map = CityDraft::drawn(&lattice, &rows)
            .expect("letters it knows")
            .finish();
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let grid = Rc::new(ReachabilityGrid::build(city, None));
        let corridor = Corridor::new(FoundCorridor::default(), grid.clone(), &map);
        // Her one route, from its far end to her: the whole of the sidewalk she is on.
        let on_it = |x| Cell::new(x, 2);
        let mut route: Vec<Cell> = (0..80)
            .rev()
            .map(|x| map.route_cells().cell_of(on_it(x)))
            .collect();
        route.dedup();
        let grown = GrownRoutes {
            branches: vec![RouteBranch {
                area: Cell::default(),
                routes: vec![route],
            }],
            parents: OrderedMap::new(),
            branches_of_node: (0..80).map(|x| (grid.node_at(on_it(x)), vec![0])).collect(),
            home_nodes: Vec::new(),
            home_street: None,
            streets: Vec::new(),
            adopted: Vec::new(),
            end_tiles: base::OrderedSet::new(),
        };
        let routes = RouteTree::grown(grown, grid, corridor, &map);
        let her = at(Cell::new(2, 2));
        Self {
            lights: facts::TrafficSignals::new(&map),
            her: HerNow::standing(her, Vec2::new(1.0, 0.0)),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            sizes: PictureSizes::default(),
            routes,
            fires: FireStreets::default(),
            run: RunState::new(),
            passers: FakeCrowd::default(),
            view: SeenGround {
                picture: Rect::at(her - Vec2::new(300.0, 200.0), Vec2::new(600.0, 400.0)),
                margin: 0.0,
                covered: None,
            },
            ways: FakeWays::default(),
            dawn: FakeStreet::default(),
            legs: FakeLegs::default(),
            fronts: FakeFronts::default(),
            clock: FakeClock::default(),
            ground: FakeCity::new(map),
            plans: FakePlans::default(),
            judge: FakePlaces::default(),
            book: FakePlaces::default(),
            draw: FakeDawn::default(),
            reach: FakeReach::default(),
            events: FakeEvents::default(),
            warnings: WarningBoard::default(),
            fronts_do: Vec::new(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            trace: RunTrace::new(),
        }
    }

    fn around(&mut self) -> AroundHer<'_> {
        AroundHer {
            lands: None,
            her: &self.her,
            rows: &self.rows,
            sizes: &self.sizes,
            routes: Some(&self.routes),
            first_days_route: None,
            fires: &self.fires,
            run: &mut self.run,
            view: &self.view,
            passers_by: &self.passers,
            ways: &self.ways,
            starts: &self.ways,
            ground: &self.dawn,
            builds: &self.dawn,
            legs: &self.legs,
            fronts: &self.fronts,
            lights: &self.lights,
            clock: &self.clock,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &self.ways,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            judge: &mut self.judge,
            book: &mut self.book,
            draw: &mut self.draw,
            reach: &mut self.reach,
            events: &mut self.events,
            warnings: &mut self.warnings,
            fronts_do: &mut self.fronts_do,
            trace: &mut self.trace,
        }
    }

    fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// Two places ahead of her, out of her picture, and what the judge offers for `row` on each: a beat along it.
    fn two_places_for(&mut self, row: &Rc<EventDef>) -> [EventPlan; 2] {
        let offers = [20, 40].map(|first| {
            let place = sidewalk(first);
            let (from, to) = (at(Cell::new(first, 2)), at(Cell::new(first + 3, 2)));
            let plan = EventPlan::new(row, from, &[from, to]);
            self.judge
                .offers
                .say((row.id(), place.tiles()), Some(plan.clone()));
            self.dawn.offers.push((Cell::new(first, 2), 1.0));
            self.book.places.push((place, None));
            self.book.drawn.push(LocationId(
                u32::try_from(self.book.drawn.len()).expect("two"),
            ));
            plan
        });
        self.judge.offers.otherwise(None);
        offers
    }

    /// So many seconds of the board alone, with `sender` answering for every warning.
    fn run_the_board(&mut self, sender: &mut Sender, seconds: f64) {
        for _ in 0..(seconds * 60.0).ceil() as u32 {
            let mut around = self.around();
            ports::run_the_warnings(1.0 / 60.0, &mut around, &mut |_, ask| ask(sender));
        }
    }
}

#[test]
fn a_warned_rider_comes_down_the_line_fixed_as_his_badge_went_up() {
    let mut street = Street::new();
    let rider = street.row(RIDES_AT_HER).as_warned_first();
    let mut sender = Sender::default();
    let up = sender.warn_down_her_line(&rider, &mut street.around());
    assert!(up.is_some());
    // She turns and walks down across the line: the badge does not go with her, and he comes along the old line.
    street.her.facing = Vec2::new(0.0, 1.0);
    street.her.place += Vec2::new(0.0, 60.0);
    street.run_the_board(&mut sender, rider.warned_for() / 2.0);
    let badge = street.warnings.badges().pop().expect("it is still up");
    assert_eq!(badge.points_at.y(), at(Cell::new(2, 2)).y());
    assert!(badge.seconds_left > 0.0 && street.events.spawned.is_empty());
    street.run_the_board(&mut sender, rider.warned_for());
    let (id, spawn) = street.events.spawned.first().expect("he came");
    assert_eq!(sender.sent, [*id]);
    assert_eq!(spawn.at.y(), at(Cell::new(2, 2)).y());
    assert!(spawn.was_warned && street.warnings.badges().is_empty());
}

#[test]
fn a_warning_with_no_place_to_begin_is_withdrawn_after_twice_its_time_and_owed_again() {
    let mut street = Street::new();
    let rider = street.row(RIDES_AT_HER).as_warned_first();
    let mut sender = Sender::default();
    // A waiting event that has nowhere to set off from.
    let place = at(Cell::new(20, 2));
    let id = street.plans.add(EventPlan::new(&rider, place, &[]));
    street.warnings.put_up(Warned {
        row: rider.clone(),
        logged_name: RIDES_AT_HER.to_owned(),
        is_the_pelican: false,
        by: WarnedBy::Sender,
        way: ComesBy::SetsOff(id),
        place,
        her: street.her.place,
        along: None,
    });
    street.run_the_board(&mut sender, rider.warned_for() * 1.5);
    assert_eq!(street.warnings.badges().len(), 1);
    assert!(sender.owed_again.is_empty());
    street.run_the_board(&mut sender, rider.warned_for());
    assert!(street.warnings.badges().is_empty() && street.events.spawned.is_empty());
    assert_eq!(sender.owed_again, [RIDES_AT_HER]);
}

#[test]
fn a_warning_whose_way_is_not_clear_is_withdrawn_the_moment_its_time_is_over() {
    let mut street = Street::new();
    let rider = street.row(RIDES_AT_HER).as_warned_first();
    let mut sender = Sender::default();
    sender.warn_down_her_line(&rider, &mut street.around());
    // A door he would pass too near.
    sender.doors.push(street.her.place);
    street.run_the_board(&mut sender, rider.warned_for() / 2.0);
    assert_eq!(street.warnings.badges().len(), 1);
    street.run_the_board(&mut sender, rider.warned_for() * 0.6);
    assert!(street.warnings.badges().is_empty() && street.events.spawned.is_empty());
    assert_eq!(sender.owed_again, [RIDES_AT_HER]);
}

/// The manager's own warnings: which fire called which engine.
#[derive(Default)]
struct Called {
    by: OrderedMap<WarningId, PlanId>,
    /// The fires that have an engine on its way or here.
    answered: Vec<PlanId>,
}

impl OwnsWarnings for Called {
    fn comes(&mut self, warned: &Warned, id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        let ComesBy::ToAStop(road) = &warned.way else {
            return Comes::Never;
        };
        // No room up the road that is out of her sight.
        let Some(at) = road.last().filter(|at| !around.view.sees(**at)) else {
            return Comes::NotYet;
        };
        self.by.erase(&id);
        let spawn = Spawn::at(&warned.row, *at, Vec2::new(-1.0, 0.0));
        Comes::Came(vec![around.events.spawn(&mut around.on, &spawn)])
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, id: WarningId, _: &mut AroundHer<'_>) {
        let fire = self.by.get(&id).copied();
        self.answered.retain(|here| Some(*here) != fire);
    }
}

#[test]
fn a_fire_whose_engine_was_withdrawn_is_free_to_call_again() {
    let mut street = Street::new();
    let engine = street.row(RIDES_AT_HER).as_warned_first();
    let (stop, in_sight) = (at(Cell::new(30, 3)), at(Cell::new(6, 3)));
    let fire = street.plans.add(EventPlan::new(&engine, stop, &[]));
    let mut manager = Called::default();
    let mut sender = Sender::default();
    for (far, comes) in [(in_sight, false), (at(Cell::new(60, 3)), true)] {
        let id = street.warnings.put_up(Warned {
            row: engine.clone(),
            logged_name: RIDES_AT_HER.to_owned(),
            is_the_pelican: false,
            by: WarnedBy::Manager,
            way: ComesBy::ToAStop(vec![stop, far]),
            place: far,
            her: street.her.place,
            along: None,
        });
        manager.by.insert(id, fire);
        manager.answered.push(fire);
        for _ in 0..(engine.warned_for() * 2.5 * 60.0).ceil() as u32 {
            let mut around = street.around();
            ports::run_the_warnings(1.0 / 60.0, &mut around, &mut |by, ask| match by {
                WarnedBy::Manager => ask(&mut manager),
                _ => ask(&mut sender),
            });
        }
        assert!(street.warnings.badges().is_empty());
        assert_eq!(street.events.spawned.len(), usize::from(comes));
        assert_eq!(manager.answered.contains(&fire), comes);
    }
    assert!(sender.owed_again.is_empty());
}

#[test]
fn a_plan_left_behind_is_laid_again_with_the_route_and_the_role_of_its_new_place() {
    let mut street = Street::new();
    let walker = street.row(WALKS_A_BEAT);
    let [first, second] = street.two_places_for(&walker);
    let mut sender = Sender::default();
    let id = street.plans.add(EventPlan::new(&walker, Vec2::INF, &[]));
    sender.on_her_way.push(id);
    sender.site_what_is_on_her_way(&mut street.around());
    assert_eq!(street.plans.plan(id).placed_at(), first.placed_at());
    assert_eq!(street.book.held_by(LocationId(0)), Some(id));
    // She walks past it.
    street.her.place = at(Cell::new(30, 2));
    street.view.picture.position = street.her.place - Vec2::new(300.0, 200.0);
    sender.site_what_is_on_her_way(&mut street.around());
    let plan = street.plans.plan(id);
    assert_eq!(
        (plan.placed_at(), plan.role()),
        (second.placed_at(), second.role())
    );
    assert_eq!(plan.walks(), second.walks());
    assert_eq!(street.plans.ids(), [id]);
    assert_eq!(street.book.held_by(LocationId(0)), None);
    assert_eq!(street.plans.within(second.placed_at(), 1.0), [id]);
    // Once it is spent, it stays where it is.
    street.plans.today_mut(id).spend();
    street.her.place = at(Cell::new(60, 2));
    sender.site_what_is_on_her_way(&mut street.around());
    assert!(sender.on_her_way.is_empty());
}

#[test]
fn a_place_no_unit_has_drawn_is_offered_her_walk_before_one_that_was_left_empty() {
    let mut street = Street::new();
    let walker = street.row(WALKS_A_BEAT);
    let [_, farther] = street.two_places_for(&walker);
    // The nearer one was drawn, and nothing stands there.
    street.book.places[0].0.record(None);
    let mut sender = Sender::default();
    let id = street.plans.add(EventPlan::new(&walker, Vec2::INF, &[]));
    assert!(sender.lay_ahead(id, &mut street.around()));
    assert_eq!(street.plans.plan(id).placed_at(), farther.placed_at());
}

#[test]
fn a_leg_through_the_field_of_a_plan_that_is_not_spent_may_not_be_gone() {
    let mut street = Street::new();
    let (rider, walker) = (street.row(RIDES_AT_HER), street.row(WALKS_A_BEAT));
    let place = at(Cell::new(20, 2));
    let id = street.plans.add(EventPlan::new(&walker, place, &[]));
    let sender = Sender::default();
    let leg = [place - Vec2::new(400.0, 0.0), place + Vec2::new(400.0, 0.0)];
    let may = |street: &Street, rule| {
        let on = WhatStands {
            world: &street.ground,
            plans: &street.plans,
        };
        sender.may_take(on, rule, &rider, &leg)
    };
    let keeps_it_clear = street.plans.plan(id).keeps_its_field_clear();
    assert_eq!(may(&street, GoesOnBy::TheDaysRule), !keeps_it_clear);
    assert!(may(&street, GoesOnBy::AnyWay));
    street.plans.today_mut(id).spend();
    assert!(may(&street, GoesOnBy::TheDaysRule));
}

#[test]
fn a_unit_she_could_see_is_drawn_and_its_places_are_known_by_their_plans_numbers() {
    let mut street = Street::new();
    let walker = street.row(WALKS_A_BEAT);
    let [near, _] = street.two_places_for(&walker);
    let unit = |first: i32, plans| FakeUnit {
        ground: Rect::at(at(Cell::new(first, 0)), Vec2::new(200.0, 160.0)),
        work: 3,
        done: 0,
        plans,
        is_drawn: false,
    };
    street.draw.units = vec![unit(5, vec![(LocationId(0), near)]), unit(30, Vec::new())];
    street.draw.draw_ahead = 2000.0;
    street.clock.a_look_takes = base::work_budgets::WORK_AHEAD_BUDGET_USEC / 2;
    let mut sender = Sender::default();
    sender.draw_what_comes_near(300.0, &mut street.around());
    let id = street.plans.ids()[0];
    assert_eq!(street.book.held_by(LocationId(0)), Some(id));
    assert!(street.draw.units[0].is_drawn && !street.draw.units[1].is_drawn);
    assert_eq!(street.reach.laid.len(), 1);
    // The farther one is only begun in this step, and stands after a few more.
    assert!(street.draw.units[1].done < 3);
    for _ in 0..3 {
        sender.draw_what_comes_near(300.0, &mut street.around());
    }
    assert_eq!(street.draw.units[1].done, 3);
}

#[test]
fn what_the_picture_shows_leaves_out_the_corners_under_her_thumbs() {
    let corner = |x| Rect::at(Vec2::new(x, 300.0), Vec2::new(100.0, 100.0));
    let view = SeenGround {
        picture: Rect::at(Vec2::new(0.0, 0.0), Vec2::new(600.0, 400.0)),
        margin: 40.0,
        covered: Some([corner(0.0), corner(500.0)]),
    };
    assert!(view.sees(Vec2::new(300.0, 350.0)) && !view.sees(Vec2::new(50.0, 350.0)));
    // The margin counts for a place and not for what is seen.
    let just_outside = Vec2::new(620.0, 200.0);
    assert!(!view.sees(just_outside) && view.to_place_out_of().sees(just_outside));
    // Down through the corner a thing is out of sight as it goes under the thumb, not at the picture's edge.
    let thing = Rect::at(Vec2::new(-5.0, -5.0), Vec2::new(10.0, 10.0));
    let down = Vec2::new(0.0, 1.0);
    let far = view.clear_of_sight(Vec2::new(50.0, 200.0), down, thing, 0.0);
    assert!((100.0..110.0).contains(&far), "{far}");
    let far = view.clear_of_sight(Vec2::new(300.0, 200.0), down, thing, 0.0);
    assert_eq!(far, 206.0);
    assert_eq!(
        view.comes_into_view_after(Vec2::new(300.0, 505.0), -down, thing),
        100.0
    );
}

#[test]
fn men_get_out_by_the_doors_of_a_vehicle_that_has_stopped() {
    let mut street = Street::new();
    let (car, man) = (street.row(RIDES_AT_HER), street.row(WALKS_A_BEAT));
    let door = at(Cell::new(9, 2));
    let mut stopped = EventNow::standing(&car, at(Cell::new(8, 3)));
    stopped.vehicle = Some(VehicleNow {
        has_parked: true,
        officers_owed: 1,
        lets_out: Some(man),
        doors: vec![vec![door], vec![at(Cell::new(7, 2))]],
        officers: Vec::new(),
    });
    let vehicle = street.events.stand(stopped);
    Sender::default().let_the_officers_out(&mut street.around());
    let (officer, out) = street.events.spawned.first().expect("one gets out");
    assert_eq!((out.at, street.events.spawned.len()), (door, 1));
    assert!(
        matches!(street.events.told.as_slice(), [(id, EventWord::LetOut(who))] if *id == vehicle && who == officer)
    );
}

#[test]
fn what_she_never_met_is_lit_once_and_its_ground_given_back() {
    let mut street = Street::new();
    let place = at(Cell::new(20, 2));
    let is_owed_once =
        |row: &&Rc<EventDef>| EventPlan::new(row, place, &[]).is_a_set_piece_on_her_way();
    let fire = street
        .rows
        .all()
        .iter()
        .find(is_owed_once)
        .expect("the days owe her some")
        .clone();
    street.two_places_for(&fire);
    let id = street.plans.add(EventPlan::new(&fire, Vec2::INF, &[]));
    let mut sender = Sender::default();
    assert_eq!(
        sender.light_what_she_never_met(&mut street.around()),
        Some(id)
    );
    assert!(street.plans.today(id).is_spent() && street.events.live.ids().is_empty());
    assert_eq!(street.events.streamed, [(id, true), (id, false)]);
    assert_eq!(street.told, [Told::EventLitUnmet(fire.id())]);
    assert_eq!(sender.light_what_she_never_met(&mut street.around()), None);
}

/// A siting that keeps what it is asked and allows a start under one rule alone.
struct KeptSiting {
    yes_to: StartRule,
    asked: RefCell<Vec<(Vec<StartRule>, StartAsk, Vec2)>>,
}

impl KeptSiting {
    fn that_allows(yes_to: StartRule) -> Self {
        Self {
            yes_to,
            asked: RefCell::default(),
        }
    }
}

impl WhereToStart for KeptSiting {
    fn allows(&self, _: Sight<'_>, rules: &[StartRule], ask: &StartAsk, at: Vec2) -> bool {
        self.asked.borrow_mut().push((rules.to_vec(), *ask, at));
        rules == [self.yes_to]
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        panic!("not asked")
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        panic!("not asked")
    }
    fn start_out_of_sight(&self, _: Sight<'_>, _: &StartAsk, _: &[Vec2], _: bool) -> Option<Start> {
        panic!("not asked")
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        panic!("not asked")
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        panic!("not asked")
    }
}

/// A street whose pictures have their baked sizes, so that a thing draws something.
fn street_with_drawings() -> Street {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let mut street = Street::new();
    street.sizes = PictureSizes::read(&base::Json::parse(&text).expect("JSON")).expect("sizes");
    street
}

/// A picture of no size: the camera has looked through none, so the picture about her is asked.
fn no_picture() -> SeenGround {
    SeenGround {
        picture: Rect::at(Vec2::ZERO, Vec2::ZERO),
        margin: 0.0,
        covered: None,
    }
}

const WEST: Vec2 = Vec2::new(-1.0, 0.0);
const NORTH: Vec2 = Vec2::new(0.0, -1.0);
const NO_ENDS: (f64, f64) = (-1.0e6, 1.0e6);

#[test]
fn a_thing_in_its_lane_is_made_level_with_the_place_asked_about_just_out_of_her_picture_and_margin()
{
    let mut street = street_with_drawings();
    let row = street.row(RIDES_AT_HER);
    let drawing = drawing_of(&row, &street.sizes);
    assert_ne!(
        drawing,
        rows::event_boxes::footprint_of(&street.sizes, &row),
        "a fast row draws further on the step it is made"
    );
    let her = street.her.place + Vec2::new(512.0, 64.0);
    let half = tuning::VIEW_HALF_EXTENT;
    for margin in [0.0, 40.0] {
        street.view = SeenGround {
            picture: Rect::at(her - half, half * 2.0),
            margin,
            covered: None,
        };
        // Going west, it comes from the east of her: past the picture's right edge with all of its drawing.
        let lane = Vec2::new(0.0, her.y() + 32.0);
        let at =
            ports::in_its_lane(&row, her, lane, WEST, NO_ENDS, &street.around()).expect("a place");
        let out = half.x() + margin - drawing.position.x() + 1.0;
        assert_eq!(at, Vec2::new(her.x() + out, lane.y()));
        // Going north, it comes from below.
        let lane = Vec2::new(her.x() + 32.0, 0.0);
        let at =
            ports::in_its_lane(&row, her, lane, NORTH, NO_ENDS, &street.around()).expect("a place");
        let out = half.y() + margin - drawing.position.y() + 1.0;
        assert_eq!(at, Vec2::new(lane.x(), her.y() + out));
    }
    // With no picture looked through, the one about the place asked about.
    street.view = no_picture();
    let lane = Vec2::new(0.0, her.y() + 32.0);
    let at = ports::in_its_lane(&row, her, lane, WEST, NO_ENDS, &street.around()).expect("a place");
    let out = half.x() - drawing.position.x() + 1.0;
    assert_eq!(at, Vec2::new(her.x() + out, lane.y()));
}

#[test]
fn a_thing_in_its_lane_is_never_made_nearer_than_its_row_says() {
    let mut street = street_with_drawings();
    let row = street.row(RIDES_AT_HER);
    let her = street.her.place;
    let small = Vec2::new(8.0, 8.0);
    street.view = SeenGround {
        picture: Rect::at(her - small, small * 2.0),
        margin: 0.0,
        covered: None,
    };
    let lane = Vec2::new(0.0, her.y());
    let at = ports::in_its_lane(&row, her, lane, WEST, NO_ENDS, &street.around()).expect("a place");
    let out = row.nearest_it_is_created();
    assert_eq!(at, Vec2::new(her.x() + out, lane.y()));
}

#[test]
fn only_a_place_that_an_end_of_the_road_holds_it_at_is_asked_whether_she_would_see_it() {
    let mut street = street_with_drawings();
    let row = street.row(RIDES_AT_HER);
    let her = street.her.place + Vec2::new(512.0, 64.0);
    street.view = no_picture();
    let lane = Vec2::new(0.0, her.y() + 32.0);
    let held = her.x() + 10.0;
    let end = Vec2::new(held, lane.y());
    for (rule, place) in [
        (StartRule::OutOfSight, Some(end)),
        (StartRule::DrawingOffTheView, None),
    ] {
        let siting = KeptSiting::that_allows(rule);
        let mut around = street.around();
        around.starts = &siting;
        let free = ports::in_its_lane(&row, her, lane, WEST, NO_ENDS, &around);
        assert!(free.is_some() && siting.asked.borrow().is_empty());
        let at = ports::in_its_lane(&row, her, lane, WEST, (0.0, held), &around);
        assert_eq!(at, place);
        let asked = siting.asked.borrow();
        let [(rules, ask, where_)] = &asked[..] else {
            panic!("asked once: {}", asked.len());
        };
        assert_eq!(rules, &[StartRule::OutOfSight]);
        assert_eq!(*where_, end);
        assert_eq!(ask.her, her);
        assert_eq!(ask.drawing, drawing_of(&row, around.sizes));
        assert!(ask.mover.is_none() && ask.in_sight);
    }
    // Going east it comes from the west, where the road's other end holds it.
    let low = her.x() - 10.0;
    let at = ports::in_its_lane(&row, her, lane, -WEST, (low, 1.0e6), &street.around());
    assert_eq!(at, Some(Vec2::new(low, lane.y())));
}

#[test]
fn a_thing_in_its_lane_is_not_made_under_a_corner_the_controls_cover() {
    let mut street = street_with_drawings();
    let row = street.row(RIDES_AT_HER);
    let her = street.her.place;
    let half = tuning::VIEW_HALF_EXTENT;
    // The two bottom corners, a third of the picture wide and half of it high, which the controls cover.
    let corner = Vec2::new(half.x() * 2.0 / 3.0, half.y());
    let low = her.y() + half.y() - corner.y();
    let right = her.x() + half.x() - corner.x();
    street.view = SeenGround {
        picture: Rect::at(her - half, half * 2.0),
        margin: 0.0,
        covered: Some([
            Rect::at(Vec2::new(her.x() - half.x(), low), corner),
            Rect::at(Vec2::new(right, low), corner),
        ]),
    };
    let mut made = |lane_x: f64| {
        let lane = Vec2::new(lane_x, 0.0);
        ports::in_its_lane(&row, her, lane, NORTH, NO_ENDS, &street.around()).expect("a place")
    };
    let in_the_middle = made(her.x());
    let under_the_corner = made(right + corner.x() * 0.5);
    assert_eq!(under_the_corner.y(), in_the_middle.y());
    assert!(in_the_middle.y() > her.y() + half.y());
}
