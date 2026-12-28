//! What her walk is still owed, in what order and how long apart: the queue of things the day sends her, the marble bag
//! that says which row a thing on her route is, and the clock that runs only while she walks. Nothing here knows where
//! anything goes.
//!
//! Replaces the queue, the bag and the clock of `src/events/simulation/event_director.gd`.

use base::{EventKind, MarbleBag, OrderedMap, Random, TileType, floats, hash, marble_bag, tuning};
use facts::EventPlan;
use ports::{DaysPlans, RouteBag};
use rows::day_spec::DirectorSends;
use rows::event_def::SpawnMode;
use rows::{EventCatalogue, EventDef};
use std::collections::VecDeque;
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// Seconds of walking between two things sent, drawn anew each time.
const AHEAD_INTERVAL: (f64, f64) = (11.0, 26.0);
/// The same on the way home of a day that owes patrols: closer, so that they fit into it.
const RETURN_PATROL_INTERVAL: (f64, f64) = (9.0, 16.0);
/// How many patrols the way home is owed, by act.
const RETURN_PATROLS_PER_ACT: [u32; 4] = [0, 0, 2, 3];
/// Each patrol comes among this many things, counted from the one before it.
const RETURN_PATROL_WITHIN_THE_NEXT: usize = 2;
const RETURN_PATROL: &str = "police_patrol";
/// How likely the running lesson's dog comes again on a later day.
const CHARGING_DOG_SPRINKLE_CHANCE: f64 = 0.25;
const CHARGING_DOG: &str = "charging_dog";
/// The dog's share of the route's bag, which its weight does not say: the weight is the dawn's as well.
const CHARGING_DOG_SHARE: f64 = 2.0 / 16.0;
/// Marbles in the route's bag for a weight of 1.
const ROUTE_BAG_MARBLES_PER_WEIGHT: f64 = 2.0;
/// Day 1 meets two dog walkers among her first three things, or as the first two where the day has a lesson for one.
const DAY_ONE_DOG_WALKERS: usize = 2;
const DAY_ONE_DOG_WALKERS_WITHIN: usize = 3;
pub(super) const DAY_ONE_DOG_WALKER: &str = "dog_walker";
/// The robber with a policeman behind him comes among the first four things of a day that has him.
const STREET_CHASE: &str = "street_chase";
const CHASE_WITHIN: usize = 4;
/// How far into its day the running lesson lands, in seconds of walking.
const LESSON_DELAY: f64 = 6.0;
/// How many marbles in a row may be spent on rows that had their day: more than a whole bag.
const ROUTE_SKIP_LIMIT: usize = 64;

/// One thing owed: a row by itself, or `None` for a marble of the route's bag, which says only at its turn what it is.
type OwedThing = Option<Rc<EventDef>>;

/// What the next thing is, still owed.
#[derive(Clone, Debug)]
pub(super) struct Next {
    pub row: Rc<EventDef>,
    pub is_a_marble: bool,
}

/// What a day begins the queue with.
#[derive(Clone, Copy)]
pub(super) struct DayStart<'a> {
    pub day: i64,
    pub heat: i64,
    pub sends: DirectorSends,
    pub wait_share: f64,
    /// The first day's way with its lessons is walked, one of which is a dog walker.
    pub has_a_way_with_lessons: bool,
    pub plans: &'a dyn DaysPlans,
}

/// See the module.
#[derive(Clone, Debug)]
pub(super) struct Queue {
    day: i64,
    random: Random,
    owed: VecDeque<OwedThing>,
    /// `None` on a day that sends her nothing of its own.
    route: Option<MarbleBag<String>>,
    /// Today's row for each marble there can be.
    route_rows: OrderedMap<String, Rc<EventDef>>,
    /// Those the bag is filled with by itself, whose number in a day is bounded.
    ordinary: Vec<String>,
    met_today: OrderedMap<String, i64>,
    /// Which of its two kinds the next vehicle of a row is, for a row whose vehicles share the day.
    kinds: OrderedMap<String, MarbleBag<bool>>,
    cold_copies: OrderedMap<String, Rc<EventDef>>,
    /// Rows that name no ground, with the copy that is offered the sidewalk. Kept for the run, since a row's ground is read
    /// once for each copy.
    with_ground: Vec<(Rc<EventDef>, Rc<EventDef>)>,
    next_in: f64,
    wait_share: f64,
    sends_the_days_rows: bool,
    return_was_owed: bool,
    is_paced_for_the_return: bool,
    return_patrols_left: u32,
    patrol_bag_left: usize,
    /// The running lesson, until it is handed out.
    lesson: Option<Rc<EventDef>>,
    /// The one row a dev flag asks for, and how many seconds apart.
    forced: Option<(Rc<EventDef>, f64)>,
}

impl Default for Queue {
    fn default() -> Self {
        Self {
            day: 0,
            random: Random::new(0),
            owed: VecDeque::new(),
            route: None,
            route_rows: OrderedMap::new(),
            ordinary: Vec::new(),
            met_today: OrderedMap::new(),
            kinds: OrderedMap::new(),
            cold_copies: OrderedMap::new(),
            with_ground: Vec::new(),
            next_in: 0.0,
            wait_share: 1.0,
            sends_the_days_rows: true,
            return_was_owed: false,
            is_paced_for_the_return: false,
            return_patrols_left: 0,
            patrol_bag_left: 0,
            lesson: None,
            forced: None,
        }
    }
}

impl Queue {
    /// A day begins: what the dawn left for her walk is owed, in the order of the day's list, with what each day puts
    /// before it. `random` is the day's own for this.
    pub(super) fn start_day(&mut self, start: DayStart<'_>, random: Random, rows: &EventCatalogue) {
        let (day, heat) = (start.day, start.heat);
        *self = Self {
            day,
            random,
            wait_share: start.wait_share,
            sends_the_days_rows: start.sends == DirectorSends::TheDaysRows,
            with_ground: std::mem::take(&mut self.with_ground),
            forced: self.forced.take(),
            ..Self::default()
        };
        self.fill_the_route_bag(heat, rows);
        let mut lesson: Option<Rc<EventDef>> = None;
        let mut trucks = Vec::new();
        for id in start.plans.ids() {
            let plan = start.plans.plan(*id);
            if !self.sends_the_days_rows {
                let is_a_truck = start.sends == DirectorSends::SentAheadRowsOfItsPlan;
                if is_a_truck && plan.is_sent_ahead() && !plan.is_placed() {
                    trucks.push(plan.row().clone());
                }
                continue;
            }
            if is_owed_as_a_moment(plan, day) {
                if plan.pursues() && lesson.is_none() {
                    lesson = Some(plan.row().clone());
                }
                let is_a_marble = self.route_rows.has(&plan.row().id().to_owned());
                self.owed
                    .push_back((!is_a_marble).then(|| plan.row().clone()));
            }
        }
        if self.sends_the_days_rows {
            self.owe_the_dog_again(rows);
        }
        self.owe_the_trucks(&trucks, heat, rows);
        if let Some((row, _)) = &self.forced {
            self.owed = VecDeque::from([Some(row.clone())]);
        }
        self.next_in = self.roll_a_wait();
        if self.forced.is_some() {
            return;
        }
        let taught = self.is_taught_from_the_bag(lesson.as_ref());
        let chase = self.rig_the_chase(heat, usize::from(taught), rows);
        self.teach_the_run(lesson, chase);
        if day == 1 && self.route_rows.has(&DAY_ONE_DOG_WALKER.to_owned()) {
            let within = if start.has_a_way_with_lessons {
                DAY_ONE_DOG_WALKERS
            } else {
                DAY_ONE_DOG_WALKERS_WITHIN
            };
            let walkers = vec![DAY_ONE_DOG_WALKER.to_owned(); DAY_ONE_DOG_WALKERS];
            self.rig(&walkers, within, heat, rows);
        }
    }

    /// A staged scene's route, behind [`Queue::start_day`]: what she is owed becomes marbles of `bag`, whose own rows have
    /// their day's bounds, and what is asked for the day's way home is not owed yet. All else is as on a day.
    pub(super) fn start_a_scenes_route(
        &mut self,
        bag: &RouteBag,
        heat: i64,
        rows: &EventCatalogue,
    ) {
        self.route_rows = OrderedMap::new();
        self.kinds = OrderedMap::new();
        self.cold_copies = OrderedMap::new();
        self.return_patrols_left = 0;
        self.patrol_bag_left = 0;
        for row in bag.marbles.iter().chain(&bag.before) {
            let id = row.id().to_owned();
            if !self.route_rows.has(&id) {
                let routed = self.routed(row, heat, rows);
                self.route_rows.insert(id, routed);
            }
        }
        let names = |rows: &[Rc<EventDef>]| -> Vec<String> {
            rows.iter().map(|row| row.id().to_owned()).collect()
        };
        let marbles = names(&bag.marbles);
        let seed = self.seed_of("");
        self.route = Some(MarbleBag::new(&names(&bag.before), &marbles, seed));
        self.ordinary = marbles;
        self.owed = (0..bag.owed).map(|_| None).collect();
        self.next_in = bag.first_after.unwrap_or_else(|| self.roll_a_wait());
    }

    /// From the next day on, this row alone, every so many seconds.
    pub(super) fn force(&mut self, row: &Rc<EventDef>, every: f64) {
        self.forced = Some((row.as_sent_ahead(), every));
    }

    pub(super) fn day(&self) -> i64 {
        self.day
    }

    /// How many things are owed, without those that wait for room.
    pub(super) fn owed(&self) -> usize {
        self.owed.len()
    }

    /// The first thing owed is a marble, which on the first day's way is what the lesson's dog walker has to be.
    pub(super) fn begins_with_a_marble(&self) -> bool {
        matches!(self.owed.front(), Some(None))
    }

    /// The clock runs on. True once the wait is over.
    pub(super) fn is_due(&mut self, delta: f64) -> bool {
        self.next_in -= delta;
        self.next_in <= 0.0
    }

    /// The same turn comes again after `seconds`: nothing was sent on it.
    pub(super) fn ask_again_after(&mut self, seconds: f64) {
        self.next_in = seconds;
    }

    /// Something that had waited for room was sent, which is a turn of the clock.
    pub(super) fn begin_a_wait(&mut self) {
        self.next_in = self.roll_a_wait();
    }

    /// What the next thing is. **It stays owed**: one that finds no place is asked about again. A marble with nothing
    /// left to be today is given up.
    pub(super) fn peek(&mut self) -> Option<Next> {
        match self.owed.front()?.clone() {
            Some(row) => Some(Next {
                row,
                is_a_marble: false,
            }),
            None => {
                let next = self.next_marble();
                if next.is_none() {
                    self.owed.pop_front();
                }
                next.map(|row| Next {
                    row,
                    is_a_marble: true,
                })
            }
        }
    }

    /// The row the next marble names. Marbles of rows that came as often as they may today are spent unmet.
    pub(super) fn next_marble(&mut self) -> Option<Rc<EventDef>> {
        for _ in 0..ROUTE_SKIP_LIMIT {
            let id = self.route.as_mut()?.peek()?;
            let met = self.met_today.get(&id).copied().unwrap_or(0);
            if let Some(row) = self.route_rows.get(&id)
                && (!self.ordinary.contains(&id) || met < row.most_in_a_day())
            {
                return Some(row.clone());
            }
            self.draw_a_marble();
        }
        None
    }

    /// The next thing goes out, or waits for room: it is owed no longer. The copy of its row that comes.
    pub(super) fn hand_out(&mut self, next: &Next, rows: &EventCatalogue) -> Rc<EventDef> {
        self.next_in = self.roll_a_wait();
        self.owed.pop_front();
        if next.is_a_marble {
            self.draw_a_marble();
        }
        let mut handed = next.row.clone();
        *self
            .met_today
            .get_or_insert_with(handed.id().to_owned(), || 0) += 1;
        if self
            .lesson
            .as_ref()
            .is_some_and(|lesson| lesson.id() == handed.id())
        {
            handed = rows.lesson_of(&handed);
            self.lesson = None;
        }
        if next.is_a_marble {
            handed = self.of_its_kind(handed, rows);
        }
        if let Some((row, _)) = self.forced.as_ref().filter(|_| self.owed.is_empty()) {
            self.owed.push_back(Some(row.clone()));
        }
        handed
    }

    /// A marble that names a place and no moment is handed to her walk, which finds it one. Whether there is a walk that
    /// can, is the caller's to say: without one the marble is spent and nothing comes of it.
    pub(super) fn hand_to_her_walk(&mut self, row: &EventDef, can_be_laid: bool) {
        self.next_in = self.roll_a_wait();
        self.owed.pop_front();
        self.draw_a_marble();
        if can_be_laid {
            *self.met_today.get_or_insert_with(row.id().to_owned(), || 0) += 1;
        }
    }

    /// The baby has settled and she goes home: the acts under curfew owe that way patrols of its own, once a day.
    pub(super) fn owe_the_return(&mut self, heat: i64, rows: &EventCatalogue) {
        if self.return_was_owed || self.forced.is_some() {
            return;
        }
        self.return_was_owed = true;
        let act = usize::try_from(tuning::act_for_day(self.day) - 1).unwrap_or(0);
        let count = RETURN_PATROLS_PER_ACT.get(act).copied().unwrap_or(0);
        if count == 0 {
            return;
        }
        let id = RETURN_PATROL.to_owned();
        if !self.route_rows.has(&id) {
            let Some(cold) = rows.by_id(RETURN_PATROL) else {
                return;
            };
            let routed = self.routed(&cold, heat, rows);
            self.route_rows.insert(id, routed);
        }
        self.owed.extend((0..count).map(|_| None));
        self.return_patrols_left = count;
        self.rig_the_next_patrol();
        self.is_paced_for_the_return = true;
        // Never later than it would have been: a way home of half a minute cannot spend the most of it on the wait that ran.
        self.next_in = floats::minf(self.next_in, self.roll_a_wait());
    }

    /// These rows come among the next `size` things on her route. The marbles in front of her bag then, empty where the day
    /// has no route to rig.
    pub(super) fn rig(
        &mut self,
        ids: &[String],
        size: usize,
        heat: i64,
        rows: &EventCatalogue,
    ) -> Vec<String> {
        if self.forced.is_some() || self.route.is_none() {
            return Vec::new();
        }
        let mut ensured = Vec::new();
        for id in ids {
            let Some(row) = rows.by_id(id) else { continue };
            if !self.route_rows.has(id) {
                let routed = self.routed(&row, heat, rows);
                self.route_rows.insert(id.clone(), routed);
            }
            ensured.push(id.clone());
        }
        let Some(route) = self.route.as_mut() else {
            return Vec::new();
        };
        route.rig(&ensured, size);
        let rigged = route.bag_in_front().to_vec();
        self.make_the_next_marbles(rigged.len());
        rigged
    }

    pub(super) fn has_a_route(&self) -> bool {
        self.route.is_some()
    }

    /// Today's row of a marble.
    pub(super) fn route_row(&self, id: &str) -> Option<&Rc<EventDef>> {
        self.route_rows.get(&id.to_owned())
    }

    /// A number of the queue's own stream, 0 to 1: which side a thing crosses from, how far along his beat a walker is.
    pub(super) fn draw(&mut self) -> f64 {
        self.random.randf()
    }

    /// The row as her route hands it out: hotter by what the resistance did, as it is sent, and with ground to stand on.
    pub(super) fn routed(
        &mut self,
        row: &Rc<EventDef>,
        heat: i64,
        rows: &EventCatalogue,
    ) -> Rc<EventDef> {
        let heated = rows.heated(row, heat);
        if heated.is_sent_ahead() {
            return heated.as_sent_ahead();
        }
        if let Some((_, known)) = self
            .with_ground
            .iter()
            .find(|(known, _)| Rc::ptr_eq(known, &heated))
        {
            return known.clone();
        }
        let copy = if heated.ground_kinds().is_empty() && heated.is_placed_on_the_map() {
            let mut draft = heated.redraft();
            draft.ground(&[TileType::Sidewalk, TileType::Square]);
            draft.build()
        } else {
            heated.clone()
        };
        self.with_ground.push((heated, copy.clone()));
        copy
    }

    fn fill_the_route_bag(&mut self, heat: i64, rows: &EventCatalogue) {
        if !self.sends_the_days_rows {
            return;
        }
        let on_the_route = rows_on_the_route(rows, self.day, heat);
        let marbles = ordinary_marbles(&on_the_route);
        for row in on_the_route {
            self.ordinary.push(row.id().to_owned());
            self.route_rows.insert(row.id().to_owned(), row);
        }
        self.route = Some(MarbleBag::new(&[], &marbles, self.seed_of("")));
    }

    /// A walk whose plan holds vehicles and no rows of the day: the bag is made of them alone.
    fn owe_the_trucks(&mut self, trucks: &[Rc<EventDef>], heat: i64, rows: &EventCatalogue) {
        if trucks.is_empty() {
            return;
        }
        let mut marbles = Vec::new();
        for truck in trucks {
            let routed = self.routed(truck, heat, rows);
            self.route_rows.insert(truck.id().to_owned(), routed);
            marbles.push(truck.id().to_owned());
            self.owed.push_back(None);
        }
        self.route = Some(MarbleBag::new(&[], &marbles, self.seed_of("")));
    }

    fn owe_the_dog_again(&mut self, rows: &EventCatalogue) {
        let Some(dog) = rows
            .by_id(CHARGING_DOG)
            .filter(|dog| dog.is_past_its_switch_on(self.day))
        else {
            return;
        };
        if self.random.randf() < CHARGING_DOG_SPRINKLE_CHANCE {
            self.owed.push_front(Some(dog));
        }
    }

    /// How many marbles were put in front for it.
    fn rig_the_chase(&mut self, heat: i64, before_it: usize, rows: &EventCatalogue) -> usize {
        let id = STREET_CHASE.to_owned();
        let marbles = self.owed.iter().filter(|owed| owed.is_none()).count();
        let within = CHASE_WITHIN.min(marbles.saturating_sub(before_it));
        if !self.route_rows.has(&id) || within == 0 {
            return 0;
        }
        self.rig(&[id], within, heat, rows).len()
    }

    /// The day running is the answer opens with a thing that asks for it.
    fn teach_the_run(&mut self, lesson: Option<Rc<EventDef>>, behind: usize) {
        let Some(lesson) = lesson.filter(|_| self.day == tuning::RUN_TAUGHT_DAY) else {
            return;
        };
        let id = lesson.id().to_owned();
        if self.route_rows.has(&id) {
            if !self.is_taught_from_the_bag(Some(&lesson)) {
                return;
            }
            if let Some(route) = self.route.as_mut() {
                route.rig(&[id], 1);
            }
            self.make_the_next_marbles(1 + behind);
        } else {
            let is_it =
                |owed: &OwedThing| owed.as_ref().is_some_and(|row| Rc::ptr_eq(row, &lesson));
            let Some(at) = self.owed.iter().position(is_it) else {
                return;
            };
            let it = self.owed.remove(at).flatten();
            self.owed.push_front(it);
        }
        self.next_in = LESSON_DELAY;
        self.lesson = Some(lesson);
    }

    fn is_taught_from_the_bag(&self, lesson: Option<&Rc<EventDef>>) -> bool {
        self.day == tuning::RUN_TAUGHT_DAY
            && lesson.is_some_and(|lesson| self.route_rows.has(&lesson.id().to_owned()))
            && self.owed.iter().any(Option::is_none)
    }

    /// The next `count` things owed are marbles, taken from further back in the queue or added.
    fn make_the_next_marbles(&mut self, count: usize) {
        let mut taken = 0;
        self.owed.retain(|owed| {
            let is_taken = owed.is_none() && taken < count;
            taken += usize::from(is_taken);
            !is_taken
        });
        for _ in 0..count {
            self.owed.push_front(None);
        }
    }

    fn draw_a_marble(&mut self) {
        if let Some(route) = self.route.as_mut() {
            route.draw();
        }
        if self.patrol_bag_left > 0 {
            self.patrol_bag_left -= 1;
            if self.patrol_bag_left == 0 {
                self.rig_the_next_patrol();
            }
        }
    }

    fn rig_the_next_patrol(&mut self) {
        let Some(route) = self.route.as_mut().filter(|_| self.return_patrols_left > 0) else {
            return;
        };
        self.return_patrols_left -= 1;
        route.rig(&[RETURN_PATROL.to_owned()], RETURN_PATROL_WITHIN_THE_NEXT);
        self.patrol_bag_left = route.bag_in_front().len();
        self.make_the_next_marbles(self.patrol_bag_left);
    }

    /// For a row whose vehicles come for her one in so many: a bag of its own says which this one is, so that a run of the
    /// one kind has an end.
    fn of_its_kind(&mut self, row: Rc<EventDef>, rows: &EventCatalogue) -> Rc<EventDef> {
        let share = row.comes_for_her_one_in();
        if share <= 1 {
            return row;
        }
        let id = row.id().to_owned();
        let seed = self.seed_of(&format!(":{id}"));
        let kinds = self.kinds.get_or_insert_with(id.clone(), || {
            let mut marbles = vec![true];
            marbles.extend((1..share).map(|_| false));
            MarbleBag::new(&[], &marbles, seed)
        });
        if kinds.draw().unwrap_or(true) {
            return row;
        }
        if let Some(cold) = self.cold_copies.get(&id) {
            return cold.clone();
        }
        let Some(cold) = rows.by_id(&id) else {
            return row;
        };
        let cold = self.routed(&cold, 0, rows);
        self.cold_copies.insert(id, cold.clone());
        cold
    }

    fn seed_of(&self, what: &str) -> i64 {
        hash::hash_text(&format!("{}:route-bag{what}", self.random.seed()))
    }

    fn roll_a_wait(&mut self) -> f64 {
        if let Some((_, every)) = &self.forced {
            return *every;
        }
        if self.is_paced_for_the_return {
            let (least, most) = RETURN_PATROL_INTERVAL;
            return self.random.randf_range(least, most);
        }
        let (least, most) = AHEAD_INTERVAL;
        self.random.randf_range(least, most) * self.wait_share
    }
}

/// Whether the dawn left this to be sent: a row that crosses her path or comes at her, and one sent ahead of her that
/// nothing stood somewhere.
fn is_owed_as_a_moment(plan: &EventPlan, day: i64) -> bool {
    plan.spawn_mode_on(day) != SpawnMode::Map || (plan.is_sent_ahead() && !plan.is_placed())
}

fn rows_on_the_route(rows: &EventCatalogue, day: i64, heat: i64) -> Vec<Rc<EventDef>> {
    let of_the_day = rows.of_kind(EventKind::Recurring, day, heat);
    of_the_day
        .into_iter()
        .filter_map(|row| {
            if row.is_sent_ahead() {
                Some(row.as_sent_ahead())
            } else {
                (row.spawn_mode_on(day) != SpawnMode::Map).then_some(row)
            }
        })
        .collect()
}

/// Each row by its weight, the dog by a share of its own.
fn ordinary_marbles(on_the_route: &[Rc<EventDef>]) -> Vec<String> {
    let (mut weights, mut others) = (OrderedMap::new(), OrderedMap::new());
    for row in on_the_route {
        weights.insert(row.id().to_owned(), row.drawn_as_often());
        if row.id() != CHARGING_DOG {
            others.insert(row.id().to_owned(), row.drawn_as_often());
        }
    }
    let mut counts = OrderedMap::new();
    if weights.has(&CHARGING_DOG.to_owned()) {
        let of_the_others =
            marble_bag::in_proportion(&others, ROUTE_BAG_MARBLES_PER_WEIGHT, &counts).len();
        let share = CHARGING_DOG_SHARE;
        let dogs = floats::roundi(of_the_others as f64 * share / (1.0 - share));
        counts.insert(CHARGING_DOG.to_owned(), dogs.max(1));
    }
    marble_bag::in_proportion(&weights, ROUTE_BAG_MARBLES_PER_WEIGHT, &counts)
}
