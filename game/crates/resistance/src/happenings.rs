//! What the resistance's story puts in the street that is not a task: the neighbor leaving for work on the mornings
//! before day 10, and the once-only happenings of days 10 to 13 that are not the scheduler's to plan.
//!
//! **Each happening arrives a different way, and each leaves something the run keeps**: day 10's raid is waiting at home
//! and the neighbor is gone from the next morning ([`raid`]); day 11's market is found gone, a block ahead of her
//! boarded up before she gets there, and it stays boarded ([`market`]); day 12's park closes in front of her once she
//! has reached its swing, and stays requisitioned ([`park`]); day 13's column comes down the main road on her way and
//! leaves nothing ([`column`]).
//!
//! **Deterministic from the run seed and the day**: its own stream of draws, so nothing here moves a draw the director
//! or the scheduler makes.
//!
//! Replaces `src/resistance/happenings.gd`.

mod column;
mod market;
mod neighbor;
#[cfg(test)]
mod old_game;
mod park;
mod raid;

use base::{Cell, Random, Vec2};
use column::Column;
use facts::EventId;
use market::Market;
use park::Park;
use ports::{
    AroundHer, Comes, ComesBy, Cordon, FrontOrder, KeptWalk, Owed, OwnsWarnings, ParkFolk,
    SendsToHer, Warned, WarningId,
};
use raid::Raid;
use rows::{VehicleKit, picture_names, resistance_steps};

/// The day the market is gone, and the day the neighbor's window is boarded on her own building's front: both are the
/// next morning of day 10's raid.
pub const MARKET_DAY: i64 = 11;
/// The day the column comes down the main road.
pub const COLUMN_DAY: i64 = 13;

/// The atlas pages `day` draws and no other: the raid's vans on the day they come, and the policemen carrying the
/// barrier's poles on the day of the park. Whoever holds the pages takes them before the day begins and lets them go at
/// its end, so none is read while she walks.
pub fn pages_of(day: i64) -> Vec<&'static str> {
    let mut pages = Vec::new();
    if day == resistance_steps::NEIGHBOR_DAY {
        pages.push(
            VehicleKit::of("riot_van")
                .expect("the riot van is a vehicle of the kit")
                .page(),
        );
    }
    if day == resistance_steps::swing_day() {
        pages.push(picture_names::ATLAS_GROUP);
    }
    pages
}

/// Every page some day draws alone ([`pages_of`]): what is let go of on the others.
pub fn every_days_pages() -> Vec<&'static str> {
    (1..=base::tuning::RUN_LENGTH_DAYS)
        .flat_map(pages_of)
        .collect()
}

/// What the happenings are lent besides what everybody is lent who sends things to her ([`AroundHer`]).
pub struct BesideHer<'a> {
    /// Who draws the ground round a place before it is looked at.
    pub sender: &'a mut dyn SendsToHer,
    /// Day 12's cordon, which the root holds.
    pub cordon: &'a mut dyn Cordon,
    pub folk: &'a mut dyn ParkFolk,
    /// The ground outside day 12's park, swept ahead of the cordon so that no step waits on it.
    pub park_ground: &'a mut dyn KeptWalk,
}

/// What goes on beside the tasks on the day that is walked.
#[derive(Clone, Debug, Default)]
pub struct ResistanceHappenings {
    day: i64,
    /// The day's own stream of draws, none before a day has begun.
    chance: Option<Random>,
    /// How long today has run.
    elapsed: f64,
    /// How much of it she has spent going somewhere: what a happening on her way waits for.
    walked: f64,
    /// The way she is going, of length 1, read off her velocity while she moves.
    heading: Vec2,
    raid: Raid,
    market: Market,
    column: Column,
    park: Park,
}

impl ResistanceHappenings {
    pub fn new() -> Self {
        Self::default()
    }

    /// Starts `day`'s happenings: on the mornings before day 10 the neighbor walks out of her building beside her and
    /// off along her street, day 10 plans its raid, and from day 11 the neighbor's window is boarded.
    ///
    /// The root calls this once the day's events have begun and before the ground round her start is drawn, after it has
    /// taken down the day before's cordon. `with_its_events` false starts the day with none of them owed, for a scene
    /// recipe's task, which installs only what it selects; the park is still taken when its swing is reached.
    pub fn begin_day(
        &mut self,
        day: i64,
        with_its_events: bool,
        around: &mut AroundHer<'_>,
        beside: &mut BesideHer<'_>,
    ) {
        self.day = day;
        let mut chance = around.run.day_rng(day, "happenings");
        self.elapsed = 0.0;
        self.walked = 0.0;
        self.heading = Vec2::ZERO;
        self.raid = Raid::default();
        self.market = Market::of(with_its_events && day == MARKET_DAY);
        self.column = Column::of(with_its_events && day == COLUMN_DAY);
        self.park = Park::default();
        self.park.look_ahead(day, around, beside.park_ground);
        if !with_its_events {
            self.chance = Some(chance);
            return;
        }
        if day < resistance_steps::NEIGHBOR_DAY {
            neighbor::send_to_work(&mut chance, around, beside.sender);
        }
        if day == resistance_steps::NEIGHBOR_DAY {
            self.raid.plan(around);
        }
        if day >= MARKET_DAY {
            around.fronts_do.push(FrontOrder::BoardNeighborWindow);
        }
        self.chance = Some(chance);
    }

    /// Once a step the walk stepped, at the resistance's place in it: brings in whatever the day is waiting to bring in.
    pub fn step(&mut self, delta: f64, around: &mut AroundHer<'_>, beside: &mut BesideHer<'_>) {
        self.elapsed += delta;
        if let Some(city) = around.on.ground.city() {
            let velocity = around.her.velocity;
            if city.map.ground_rule().travel().length(velocity) >= base::tuning::AHEAD_MIN_SPEED {
                self.heading = velocity.normalized();
                self.walked += delta;
            }
        }
        self.raid.step(around);
        let way = market::Way {
            walked: self.walked,
            elapsed: self.elapsed,
            heading: self.heading,
        };
        self.market
            .step(delta, self.day, way, around, beside.sender);
        self.park.step(delta, around, beside);
        if let Some(chance) = &mut self.chance {
            self.column.step(self.walked, self.elapsed, chance, around);
        }
    }

    /// Day 12: the park is taken, and it closes round her. Called by the director as the swing is reached; `day_shut` is
    /// what the day keeps shut as the director's own answer of reach has it, which the cordon's last gap is checked
    /// under. Whether the park was taken.
    pub fn take_the_park(
        &mut self,
        day_shut: &[Cell],
        around: &mut AroundHer<'_>,
        cordon: &mut dyn Cordon,
    ) -> bool {
        self.park.take(self.day, day_shut, around, cordon)
    }

    /// Boards `block` up now and takes its market away: the arc's own next step, taken today, the buildings shown
    /// shuttered, and the stalls at its frontage gone from the day's plan. Whether the block moved.
    pub fn board_up(
        &mut self,
        block: Cell,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
    ) -> bool {
        self.market.board_up(self.day, block, around, sender)
    }

    /// Whether a column coming `going` (1 south, -1 north) with its front truck at `place` stands in the main road's
    /// lane, its front and its back both on the map. For a scene recipe that sets one there.
    pub fn column_fits_at(city: facts::CityNow<'_>, place: Vec2, going: f64) -> bool {
        column::fits_at(city, place, going)
    }

    /// Creates the column's trucks with the front one at `place`, coming `going` down the main road, front first. For a
    /// scene recipe; [`ResistanceHappenings::column_fits_at`] says whether the place holds the whole column.
    pub fn bring_the_column_at(
        place: Vec2,
        going: f64,
        around: &mut AroundHer<'_>,
    ) -> Vec<EventId> {
        column::bring_at(place, going, around)
    }
}

/// The happenings put up one warning, day 13's column's ([`ComesBy::ItsLane`]); what comes of any other is the
/// director's.
impl OwnsWarnings for ResistanceHappenings {
    fn comes(&mut self, warning: &Warned, _id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        column::comes(warning, around)
    }
    fn search_again(&mut self, _owed: Owed, _around: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, warning: &Warned, _id: WarningId, _around: &mut AroundHer<'_>) {
        if matches!(warning.way, ComesBy::ItsLane { .. }) {
            self.column.owe_again();
        }
    }
}

#[cfg(test)]
mod tests;
