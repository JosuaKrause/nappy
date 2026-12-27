//! The posters on the city's walls: what goes up each dawn, what a crew pastes while she watches, and the sheet she tears
//! down by pushing against the wall. Replaces `src/city/poster_walls.gd`.
//!
//! Every front faces south, so each place a sheet may hang is named by the sidewalk's tile before it: a crew is sited on
//! it, she pushes from it, and the run keeps its sheet by it ([`facts::PosterState`]). What hangs is the run's; this reads
//! and writes it, and tells each house what to draw ([`Pasting::hang`]).
//!
//! **Nothing takes a sheet down but her.** One stays torn until a dawn or a crew pastes that wall again.
//!
//! **A tag lies over the paper or beneath it by one rule**: it was sprayed in the night, so it is over bare wall and over a
//! whole sheet that hung at dawn, and beneath a sheet a crew pasted since and behind one she tore.

use base::hash::hash_text;
use base::whole::posmod;
use base::{
    Cell, CellRect, MarbleBag, OrderedMap, OrderedSet, Random, RunTrace, TileType, run_trace,
    tuning,
};
use facts::{CityNow, RouteTree, RunState, WorldMap};
use ports::{
    Dressing, Fronts, HerNow, HungNow, InView, LiveEvents, PastePlace, PasteWall, Pasting, Told,
};
use rows::picture_names::{PRESS_REACH, PRESS_TO_TEAR};
use rows::poster_art::{Kind, TEARS};

/// The first day a poster is on any wall, and the first of the crews.
const FIRST_DAY: i64 = 4;
/// The row of those who paste.
const CREW: &str = "poster_crew";
/// The share of the walls each dawn works, by act: on the streets of the day's routes, and off them.
const DAWN_SHARE_ON_ROUTES: [f64; 4] = [0.0, 0.65, 0.90, 0.95];
const DAWN_SHARE_OFF_ROUTES: [f64; 4] = [0.0, 0.40, 0.65, 0.70];
/// What the first morning of an act adds to it.
const ACT_MORNING_SHARE: f64 = 0.25;
/// The share of new sheets that leave the older one to be seen beside them; the rest cover it.
const OVERPASTE_SHARE: f64 = 0.25;
/// A crew pastes a sheet every so many seconds while she sees it, its first this soon.
const PASTE_EVERY: f64 = 2.0;
const FIRST_PASTE_AFTER: f64 = 0.8;
/// How far her steering has to point into the wall to be a push: the sine of its angle with the wall's line.
const PRESS_INTO: f64 = 0.5;
/// No tag stands on a wall with alley ground within so many tiles of the wall's own tile, across and down: an alley's
/// ground is where a chalk mark tells a task, and the chalk stays the one sign of the resistance at an alley's mouth.
const ALLEY_CLEARANCE_OF_A_TAG: i32 = 3;
/// The marbles of a tear, `true` for one that brings somebody after her: the run's first tear is safe, then one in ten.
const TEAR_PRE_BAG: [bool; 1] = [false];
const TEAR_BAG: [bool; 10] = [
    true, false, false, false, false, false, false, false, false, false,
];

/// How often each kind is taken in an act, in the order they are asked.
fn weights(act: i64) -> &'static [(Kind, f64)] {
    match act {
        2 => &[(Kind::Leader, 1.0), (Kind::Rules, 1.0), (Kind::Curfew, 1.0)],
        3 => &[
            (Kind::Uniform, 3.0),
            (Kind::Leader, 1.0),
            (Kind::Rules, 1.0),
            (Kind::Curfew, 1.0),
        ],
        4 => &[
            (Kind::Leader, 3.0),
            (Kind::Wanted, 2.0),
            (Kind::Uniform, 1.0),
            (Kind::Rules, 0.5),
            (Kind::Curfew, 0.5),
        ],
        _ => &[],
    }
}

/// The day a kind joins the walls. One that has come stays.
fn first_day_of(kind: Kind) -> i64 {
    match kind {
        Kind::Leader | Kind::Rules => 4,
        Kind::Curfew => 6,
        Kind::Uniform => 8,
        Kind::Wanted => 12,
    }
}

fn word_for(kind: Kind) -> &'static str {
    match kind {
        Kind::Leader => "leader",
        Kind::Rules => "rules",
        Kind::Curfew => "curfew",
        Kind::Uniform => "uniform",
        Kind::Wanted => "wanted",
    }
}

const KINDS: [Kind; 5] = [
    Kind::Leader,
    Kind::Rules,
    Kind::Curfew,
    Kind::Uniform,
    Kind::Wanted,
];

/// What the walls are lent for one call.
pub struct AroundTheWalls<'a> {
    pub city: CityNow<'a>,
    pub run: &'a mut RunState,
    pub fronts: &'a mut dyn Pasting,
    pub dressing: &'a dyn Dressing,
    pub told: &'a mut Vec<Told>,
    pub trace: &'a mut RunTrace,
}

/// How a day finds its walls.
#[derive(Clone, Copy)]
pub enum Pastes<'a> {
    /// A morning in the city, with the day's routes: the streets she uses most.
    ThisMorning(Option<&'a RouteTree>),
    /// The escape's city: the walls as the run left them, nobody at work, nothing to tear.
    Nothing,
}

/// The walls of a city, kept as long as the city is.
#[derive(Clone, Debug, Default)]
pub struct PosterWalls {
    day: i64,
    is_a_day: bool,
    walls: Vec<PasteWall>,
    /// The wall of a tile, and which of its places.
    by_tile: OrderedMap<Cell, (usize, usize)>,
    /// Each crew's work, by the tile it stands on, so that one who comes into the world again goes on with it.
    jobs: OrderedMap<Cell, Job>,
    pasted_today: OrderedSet<Cell>,
    /// Where a large heap comes to lean on the wall: no first sheet, since she could not get to it.
    behind_heaps: Vec<Cell>,
    /// How long she has pushed at an intact sheet, and whether this push has torn one.
    pressed_for: f64,
    is_sliding: bool,
    bag: Option<(i64, MarbleBag<bool>)>,
}

#[derive(Clone, Debug)]
struct Job {
    /// What is still to be pasted, the next one last.
    queue: Vec<Cell>,
    total: usize,
    pasted: usize,
    kind: Kind,
    next_in: f64,
    draws: Random,
}

impl PosterWalls {
    /// The tiles before a wall where a tag of the resistance may be sprayed, house by house from the west: every place
    /// that has room for a sign and whose wall is clear of alleys. Asked once, as the city is put up and before its first
    /// day, since a shop boarded up later has other places and the run's tags stay where they were laid.
    pub fn cells_for_tags(city: CityNow<'_>, fronts: &dyn Fronts) -> Vec<Cell> {
        walls_with_places(fronts)
            .flat_map(|wall| wall.places)
            .filter(|place| place.takes_a_sign && is_clear_of_alleys(city, place.tile + Cell::UP))
            .map(|place| place.tile)
            .collect()
    }

    /// Before the first day: `tiles` are those of the city's large heaps ([`PosterWalls::behind_heaps`]).
    pub fn leave_bare(&mut self, tiles: &[Cell]) {
        self.behind_heaps = tiles.to_vec();
    }

    /// Every tile a crew may stand on to paste today, for the ground of its row ([`ports::GroundForRows::posters_go_up_at`]).
    pub fn tiles(&self) -> impl Iterator<Item = Cell> {
        self.by_tile.keys().copied()
    }

    /// Dresses the walls for `day`: each morning since the first that was not pasted yet is, so that a run begun later has
    /// them all. After the day's closures and the photograph of the run, so that a day begun again pastes the same.
    pub fn begin_day(&mut self, day: i64, pastes: Pastes<'_>, lent: &mut AroundTheWalls<'_>) {
        self.pasted_today = OrderedSet::new();
        self.jobs = OrderedMap::new();
        self.day = day;
        self.read_the_places(lent);
        if let Pastes::ThisMorning(routes) = pastes {
            self.is_a_day = true;
            self.let_go();
            let first = (lent.run.posters().pasted_through() + 1).max(FIRST_DAY);
            for dawn in first..=day {
                self.paste_a_dawn(dawn, routes, lent);
            }
            lent.run.posters_mut().mark_pasted_through(day);
        } else {
            self.is_a_day = false;
        }
        for line in 0..self.walls.len() {
            self.hand_over(line, lent);
        }
    }

    /// The places of today: a shop that was boarded up overnight has other ones.
    fn read_the_places(&mut self, lent: &AroundTheWalls<'_>) {
        self.walls.clear();
        self.by_tile = OrderedMap::new();
        for wall in walls_with_places(&*lent.fronts) {
            for (i, place) in wall.places.iter().enumerate() {
                self.by_tile.insert(place.tile, (self.walls.len(), i));
            }
            self.walls.push(wall);
        }
    }

    /// Tells a house all that hangs on it.
    fn hand_over(&self, line: usize, lent: &mut AroundTheWalls<'_>) {
        let wall = &self.walls[line];
        let state = lent.run.posters();
        let mut hung = HungNow {
            neighbor_was_taken: lent.run.neighbor_was_taken(),
            ..HungNow::default()
        };
        for place in &wall.places {
            let sheet = state.sheet_at(place.tile);
            hung.posters
                .extend(sheet.map(|sheet| (place.column, *sheet)));
            let Some(tag) = lent.dressing.tag_at(place.tile) else {
                continue;
            };
            let is_beneath = sheet.is_some()
                && (state.is_torn(place.tile) || self.pasted_today.has(&place.tile));
            let layer = if is_beneath {
                &mut hung.under
            } else {
                &mut hung.over
            };
            layer.push((place.column, tag));
        }
        lent.fronts.hang(wall.house, hung);
    }

    /// One morning's pasting, of its own stream of draws. Each wall is asked in the houses' order, burnt or not; a burnt one
    /// leaves out the draws of its working.
    fn paste_a_dawn(&self, day: i64, routes: Option<&RouteTree>, lent: &mut AroundTheWalls<'_>) {
        let mut draws = lent.run.day_rng(day, "posters");
        let act = tuning::act_for_day(day);
        let in_act = usize::try_from(act - 1).expect("a day has an act");
        let is_first_of_an_act = day == FIRST_DAY || tuning::ACT_START_DAYS.contains(&day);
        for wall in &self.walls {
            let tiles: Vec<Cell> = wall.places.iter().map(|place| place.tile).collect();
            let is_on_routes = routes.is_some_and(|routes| routes.carries_a_route(tiles[0]));
            let shares = if is_on_routes {
                DAWN_SHARE_ON_ROUTES
            } else {
                DAWN_SHARE_OFF_ROUTES
            };
            let more = if is_first_of_an_act {
                ACT_MORNING_SHARE
            } else {
                0.0
            };
            let roll = draws.randf();
            let kind = kind_for(day, &mut draws);
            if wall.is_burnt {
                continue;
            }
            // A tag on glass is painted on a sheet, so one hangs there whatever the roll.
            for place in &wall.places {
                if place.is_glass
                    && lent.dressing.has_a_tag_place(place.tile)
                    && !lent.run.posters().has_sheet(place.tile)
                {
                    paste_one(place.tile, kind, &mut draws, true, lent.run);
                }
            }
            if roll >= shares[in_act] + more {
                continue;
            }
            let count = sheets_for(kind, act, tiles.len(), &mut draws);
            let first = draws.randi_range(0, (tiles.len() - count) as i64) as usize;
            for place in &wall.places[first..first + count] {
                let may_hang = !self.behind_heaps.contains(&place.tile)
                    && (place.is_glass || !lent.dressing.keeps_bare(place.tile));
                paste_one(place.tile, kind, &mut draws, may_hang, lent.run);
            }
            // A wall that is worked is worked whole: what she tore of it goes under new paste as well.
            for tile in tiles {
                if lent.run.posters().is_torn(tile) {
                    paste_one(tile, kind, &mut draws, true, lent.run);
                }
            }
        }
    }

    /// The part of the step that is the walls' ([`ports::StepPart::Posters`]). True where a tear brings somebody after her,
    /// whom the caller asks for at once ([`ports::SendAsk::APursuer`]).
    pub fn step(
        &mut self,
        delta: f64,
        her: &HerNow,
        view: &dyn InView,
        events: &dyn LiveEvents,
        lent: &mut AroundTheWalls<'_>,
    ) -> bool {
        if !self.is_a_day || self.walls.is_empty() {
            return false;
        }
        self.work_the_crews(delta, view, events, lent);
        self.push_to_tear(delta, her, lent)
    }

    /// Every crew she sees pastes the wall it stands at: the place before it, then outward, then what is torn of the wall.
    fn work_the_crews(
        &mut self,
        delta: f64,
        view: &dyn InView,
        events: &dyn LiveEvents,
        lent: &mut AroundTheWalls<'_>,
    ) {
        for id in events.ids() {
            let Some(crew) = events.now(*id).filter(|now| now.row.id() == CREW) else {
                continue;
            };
            let tile = lent.city.world_to_tile(crew.place);
            let Some(&(line, at)) = self.by_tile.get(&tile) else {
                continue;
            };
            if !view.sees(crew.place) {
                continue;
            }
            if !self.jobs.has(&tile) {
                let job = job_for(self.day, tile, &self.walls[line], at, lent);
                self.jobs.insert(tile, job);
            }
            let job = self.jobs.get_mut(&tile).expect("it was just given");
            if job.queue.is_empty() {
                continue;
            }
            job.next_in -= delta;
            if job.next_in > 0.0 {
                continue;
            }
            job.next_in = PASTE_EVERY;
            let Some(next) = job.queue.pop() else {
                continue;
            };
            paste_one(next, job.kind, &mut job.draws, true, lent.run);
            job.pasted += 1;
            let (here, what) = (run_trace::tile(tile), word_for(job.kind));
            let note = if job.pasted == 1 {
                Some(format!(
                    "a poster crew at {here} starts pasting {what} sheets on the wall, {} to go",
                    job.total
                ))
            } else if job.queue.is_empty() {
                Some(format!(
                    "the poster crew at {here} has pasted its wall: {} {what} sheets",
                    job.pasted
                ))
            } else {
                None
            };
            // Before the wall is handed over: a sheet pasted while she watches covers the paint.
            self.pasted_today.insert(next);
            self.hand_over(line, lent);
            if let Some(note) = note {
                lent.trace.note("scar", note);
            }
        }
    }

    /// She tears a sheet by steering into the wall with her feet at its face for as long as [`PRESS_TO_TEAR`]. Held on along
    /// the wall, a push tears each next sheet at once; across a door it goes on, and it ends as she turns or steps away.
    fn push_to_tear(&mut self, delta: f64, her: &HerNow, lent: &mut AroundTheWalls<'_>) -> bool {
        let tile = lent.city.world_to_tile(her.place);
        let line = self.by_tile.get(&tile).map(|(line, _)| *line);
        let is_at_a_front = line.is_some() || is_a_front(lent.city, tile);
        if !is_at_a_front || !presses_into_the_wall(lent.city, tile, her) {
            self.let_go();
            return false;
        }
        let Some(line) = line.filter(|_| lent.run.posters().has_intact_sheet(tile)) else {
            return false;
        };
        if !self.is_sliding {
            self.pressed_for += delta;
            if self.pressed_for < PRESS_TO_TEAR {
                return false;
            }
            self.pressed_for = 0.0;
            self.is_sliding = true;
        }
        self.tear(tile, line, lent)
    }

    fn let_go(&mut self) {
        self.pressed_for = 0.0;
        self.is_sliding = false;
    }

    /// Tears the sheet before `tile`. Which way it tears is worked out and not drawn; whether somebody comes is the next
    /// marble of the run's own bag.
    fn tear(&mut self, tile: Cell, line: usize, lent: &mut AroundTheWalls<'_>) -> bool {
        let seed = lent.run.header().run_seed();
        let state = lent.run.posters_mut();
        let Some(sheet) = state.sheet_at(tile).copied() else {
            return false;
        };
        let text = format!("{seed}:{}:{}:{}:tear", tile.x, tile.y, state.tears_made());
        let tears_as = posmod(hash_text(&text), TEARS);
        let bag = the_bag(&mut self.bag, seed, state.tears_made());
        if !state.tear(tile, tears_as) {
            return false;
        }
        let brings_somebody = bag.draw().unwrap_or(false);
        state.count_a_tear();
        let (made, left) = (state.tears_made(), bag.left());
        self.hand_over(line, lent);
        lent.told.push(Told::PosterTorn);
        let kind = KINDS.iter().find(|kind| **kind as i64 == sheet.kind);
        let what = kind.map_or("", |kind| word_for(*kind));
        let here = run_trace::tile(tile);
        lent.trace.note(
            "scar",
            format!("she tears down the {what} sheet at {here}, tear {made} of the run"),
        );
        let marble = if brings_somebody {
            "pursuit"
        } else {
            "no-pursuit"
        };
        lent.trace.note(
            "roll",
            format!("poster tear {made} draws a {marble} marble, {left} left in the bag"),
        );
        brings_somebody
    }
}

/// Every wall with a place for a sheet. Of two places before one wide tile the first counts.
fn walls_with_places(fronts: &dyn Fronts) -> impl Iterator<Item = PasteWall> {
    fronts
        .walls_to_paste_on()
        .into_iter()
        .filter_map(|mut wall| {
            let mut places: Vec<PastePlace> = Vec::new();
            for place in wall.places {
                if places.iter().all(|taken| taken.tile != place.tile) {
                    places.push(place);
                }
            }
            wall.places = places;
            (!wall.places.is_empty()).then_some(wall)
        })
}

/// Whether no alley ground lies near `wall`, a tile of a house's front.
fn is_clear_of_alleys(city: CityNow<'_>, wall: Cell) -> bool {
    let reach = -ALLEY_CLEARANCE_OF_A_TAG..=ALLEY_CLEARANCE_OF_A_TAG;
    reach.clone().all(|down| {
        let mut across = reach.clone();
        across.all(|across| city.tile_at(wall + Cell::new(across, down)) != TileType::Alley)
    })
}

/// The run's bag of tears with `tears` drawn: made anew where the run is another or was given back.
fn the_bag(
    kept: &mut Option<(i64, MarbleBag<bool>)>,
    run_seed: i64,
    tears: i64,
) -> &mut MarbleBag<bool> {
    let seed = hash_text(&format!("{run_seed}:poster-tears"));
    let fits = |(of, bag): &(i64, MarbleBag<bool>)| *of == seed && bag.draws_made() == tears;
    if !kept.as_ref().is_some_and(fits) {
        *kept = None;
    }
    let (_, bag) = kept.get_or_insert_with(|| {
        let mut bag = MarbleBag::new(&TEAR_PRE_BAG, &TEAR_BAG, seed);
        bag.skip(tears);
        (seed, bag)
    });
    bag
}

/// A crew's work, of its own stream of draws: its own place first, then outward by turns, none that a solid body stands
/// before, since she could not get to the sheet.
fn job_for(day: i64, tile: Cell, wall: &PasteWall, at: usize, lent: &AroundTheWalls<'_>) -> Job {
    let seed = lent.run.header().run_seed();
    let text = format!("{seed}:{day}:{}:{}:poster-crew", tile.x, tile.y);
    let mut draws = Random::new(hash_text(&text));
    let kind = kind_for(day, &mut draws);
    let places = wall.places.len();
    let count = sheets_for(kind, tuning::act_for_day(day), places, &mut draws);
    let mut queue: Vec<Cell> = Vec::new();
    for step in 0..places * 2 {
        let off = step.div_ceil(2);
        let line = if step % 2 == 1 {
            Some(at + off)
        } else {
            at.checked_sub(off)
        };
        let Some(place) = line.and_then(|line| wall.places.get(line)) else {
            continue;
        };
        let is_shut = place.tile != tile && lent.city.is_obstructed(place.tile);
        if queue.len() < count && !is_shut && !queue.contains(&place.tile) {
            queue.push(place.tile);
        }
    }
    for place in &wall.places {
        let is_torn = lent.run.posters().is_torn(place.tile);
        if is_torn && !queue.contains(&place.tile) && !lent.city.is_obstructed(place.tile) {
            queue.push(place.tile);
        }
    }
    let total = queue.len();
    queue.reverse();
    Job {
        queue,
        total,
        pasted: 0,
        kind,
        next_in: FIRST_PASTE_AFTER,
        draws,
    }
}

/// One kind for a wall worked on `day`, by its act's weights among those that have come. Always one draw.
fn kind_for(day: i64, draws: &mut Random) -> Kind {
    let weights = weights(tuning::act_for_day(day)).iter();
    let come = weights.filter(|(kind, _)| day >= first_day_of(*kind));
    let total = come.clone().fold(0.0, |sum, (_, weight)| sum + weight);
    let mut pick = draws.randf() * total;
    let mut chosen = Kind::Leader;
    for (kind, weight) in come {
        chosen = *kind;
        pick -= weight;
        if pick < 0.0 {
            break;
        }
    }
    chosen
}

/// How many of a wall's `places` one working covers: two to four, from act IV on at least half of them, all of them for the
/// uniform's. Always one draw.
fn sheets_for(kind: Kind, act: i64, places: usize, draws: &mut Random) -> usize {
    let roll = draws.randi_range(0, 1 << 16) as usize;
    if kind == Kind::Uniform {
        return places;
    }
    let (low, high) = if act >= 4 {
        (places.div_ceil(2), places)
    } else {
        (2, 4)
    };
    let low = low.max(1).min(places);
    let high = high.max(low).min(places);
    low + roll % (high - low + 1)
}

/// Pastes one sheet over whatever is there, sometimes beside it, never beside one of its own kind. Always two draws, also
/// where a first sheet may not hang there and the place stays bare.
fn paste_one(
    tile: Cell,
    kind: Kind,
    draws: &mut Random,
    may_hang_the_first: bool,
    run: &mut RunState,
) {
    let offset_roll = draws.randf();
    let side = if draws.randf() < 0.5 { 1 } else { -1 };
    let state = run.posters_mut();
    let old = state.sheet_at(tile).map(|sheet| sheet.kind);
    if old.is_none() && !may_hang_the_first {
        return;
    }
    let is_another = old.is_some_and(|old| old != kind as i64);
    let is_beside = offset_roll < OVERPASTE_SHARE && is_another;
    state.paste(tile, kind as i64, is_beside, side);
}

/// Whether the wall right north of a sidewalk's tile is a house's front.
fn is_a_front(city: CityNow<'_>, tile: Cell) -> bool {
    city.sidewalk_inward(tile) == Cell::UP && city.tile_at(tile + Cell::UP) == TileType::Building
}

/// Whether she steers into the wall before `tile`, which is north, with her feet at its face.
fn presses_into_the_wall(city: CityNow<'_>, tile: Cell, her: &HerNow) -> bool {
    if her.steering.normalized().y() > -PRESS_INTO {
        return false;
    }
    let face = city.tile_rect_to_world(CellRect::new(tile.x, tile.y, 1, 1));
    her.place.y() - face.position.y() <= PRESS_REACH
}
