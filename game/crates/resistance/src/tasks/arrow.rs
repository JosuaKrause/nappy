//! **What the red arrow points at where several places answer the task**: the nearest on foot from where she stands, any
//! man shouting, any roadblock, any live mast. A place that is about as near as the one it points at does not take it
//! over, so it never flickers between two.
//!
//! How far she walks is read from two sweeps laid out from the places and not from her, each a slice a step: one from all
//! of them, which says which is nearest, one from the place it points at alone, which says how much farther that one is.
//! Until the first is done it points at the place the task was given.

use super::Lent;
use base::{Cell, Vec2};
use facts::{EventId, PlanId, WorldMap};
use ports::{SweptWalks, goal_of};

/// How often it chooses again, in seconds.
const CHOOSES_EVERY: f64 = 0.5;
/// How many tiles nearer another place has to be before the arrow leaves the one it points at.
const HOLDS_WITHIN: i64 = 4;
/// How many tiles of the sweeps one step takes.
const TILES_A_STEP: u32 = 1000;

/// A place that answers the task.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Target {
    Event(EventId),
    Mast(PlanId),
}

/// One of the places, as a sweep begins from it: a touch counts within `reach` of `at` and of any place of `beat`.
pub(super) struct Place {
    pub(super) target: Target,
    pub(super) at: Vec2,
    pub(super) reach: f64,
    pub(super) beat: Vec<Vec2>,
}

/// The task the arrow points for.
pub(super) trait PointedAt {
    /// Every place that answers it now.
    fn places(&self, lent: &mut Lent<'_, '_, '_>) -> Vec<Place>;
    /// The place it was given or she came to.
    fn own(&self) -> Option<Target>;
    fn is_there(&self, target: Target, lent: &Lent<'_, '_, '_>) -> bool;
    /// Whether the arrow may go to this place, and what else goes there with it.
    fn may_point_at(&mut self, place: &Place, lent: &mut Lent<'_, '_, '_>) -> bool;
    /// The step's number, for the log.
    fn index(&self) -> i64;
}

/// How often what blocks her had changed, as a sweep reads it.
type Versions = (i64, i64);

fn versions(lent: &Lent<'_, '_, '_>) -> Versions {
    let world = &*lent.around.on.ground;
    (world.day_record_version(), world.obstruction_version())
}

/// What a sweep was begun from: each place with the tile it stood on, by the number the sweep has for it.
#[derive(Clone, Debug)]
struct Swept {
    from: Vec<(Target, Cell)>,
    versions: Versions,
}

/// Where a place stands for a sweep: where its beat begins, which stays as it walks it.
fn anchor(place: &Place, world: &dyn WorldMap) -> Cell {
    world.world_to_tile(place.beat.first().copied().unwrap_or(place.at))
}

/// One of the two measures: the finished sweep it is read from, and the one under way that takes its place. They are the
/// two of a pair that is lent, and `read` says which of it is the finished one.
#[derive(Clone, Debug, Default)]
struct Measure {
    done: Option<Swept>,
    next: Option<Swept>,
    read: usize,
}

type Pair<'p, 'a> = &'p mut [&'a mut dyn SweptWalks; 2];

impl Measure {
    /// Begins a sweep from `places` unless the newest one is of just these, over ground that has not changed since.
    fn begin(
        &mut self,
        places: &[&Place],
        versions: Versions,
        world: &dyn WorldMap,
        pair: Pair<'_, '_>,
    ) {
        let newest = self.next.as_ref().or(self.done.as_ref());
        let is_of_these = newest.is_some_and(|swept| {
            swept.versions == versions
                && swept.from.len() == places.len()
                && places
                    .iter()
                    .all(|place| swept.from.contains(&(place.target, anchor(place, world))))
        });
        if is_of_these {
            return;
        }
        let goals: Vec<(u32, Vec<Cell>)> = (0..)
            .zip(places)
            .map(|(number, place)| goal_of(world, number, place.at, place.reach, &place.beat))
            .collect();
        let sweep = &mut *pair[1 - self.read];
        // One begun from the same places over the same ground would stand as it is, done long ago.
        sweep.sweep(world, &[]);
        sweep.sweep(world, &goals);
        self.next = Some(Swept {
            from: places
                .iter()
                .map(|place| (place.target, anchor(place, world)))
                .collect(),
            versions,
        });
    }

    /// Works on for `tiles` at most: how many it took, and whether it is done with it.
    fn advance(&mut self, tiles: u32, world: &dyn WorldMap, pair: Pair<'_, '_>) -> (u32, bool) {
        if self.next.is_none() {
            return (0, false);
        }
        let sweep = &mut *pair[1 - self.read];
        let took = sweep.advance(world, tiles);
        let is_done = sweep.is_done();
        if is_done {
            self.done = self.next.take();
            self.read = 1 - self.read;
        }
        (took, is_done)
    }

    fn nearest_at(&self, tile: Cell, pair: Pair<'_, '_>) -> Option<Target> {
        let number = pair[self.read].nearest_at(tile)?;
        let from = &self.done.as_ref()?.from;
        let place = from.get(usize::try_from(number).ok()?)?;
        Some(place.0)
    }

    fn length_at(&self, tile: Cell, pair: Pair<'_, '_>) -> Option<i64> {
        self.done.as_ref()?;
        pair[self.read].length_at(tile).map(i64::from)
    }
}

/// The arrow of a task several places answer.
#[derive(Clone, Debug, Default)]
pub(super) struct Arrow {
    at: Option<Target>,
    /// Since it last chose, in seconds.
    waited: f64,
    /// From every place, and from the one it points at.
    nearest: Measure,
    own: Measure,
    /// The ground the sweeps were last laid out over. Laying it out anew is a step's work of its own.
    laid_out: Option<Versions>,
}

impl Arrow {
    /// The arrow of a task just placed at `target`.
    pub(super) fn at(target: Target) -> Self {
        Self {
            at: Some(target),
            ..Self::default()
        }
    }

    /// The thing in the street it points at.
    pub(super) fn event(&self) -> Option<EventId> {
        match self.at? {
            Target::Event(id) => Some(id),
            Target::Mast(_) => None,
        }
    }

    /// Chooses again where it is time to, and at once where what it points at has gone. Says whether it did.
    pub(super) fn choose_in_time(
        &mut self,
        delta: f64,
        task: &mut dyn PointedAt,
        lent: &mut Lent<'_, '_, '_>,
    ) -> bool {
        self.waited += delta;
        let is_lost = self.at.is_some_and(|at| !task.is_there(at, lent));
        if self.waited < CHOOSES_EVERY && !is_lost {
            return false;
        }
        self.waited = 0.0;
        self.choose_again(task, lent);
        true
    }

    /// Works on the sweeps under way, that of every place first, and chooses again as one of them is done.
    pub(super) fn sweep_on(&mut self, task: &mut dyn PointedAt, lent: &mut Lent<'_, '_, '_>) {
        if self.nearest.next.is_none() && self.own.next.is_none() {
            return;
        }
        let now = Some(versions(lent));
        if self.laid_out != now {
            self.laid_out = now;
            return;
        }
        let world = &*lent.around.on.ground;
        let [nearest, own] = &mut lent.task.sweeps;
        let (took, mut is_done) = self.nearest.advance(TILES_A_STEP, world, nearest);
        if took < TILES_A_STEP {
            is_done |= self.own.advance(TILES_A_STEP - took, world, own).1;
        }
        if is_done {
            self.choose_again(task, lent);
        }
    }

    fn choose_again(&mut self, task: &mut dyn PointedAt, lent: &mut Lent<'_, '_, '_>) {
        let places = task.places(lent);
        let now = versions(lent);
        if places.is_empty() {
            self.nearest.next = None;
        } else {
            let all: Vec<&Place> = places.iter().collect();
            let world = &*lent.around.on.ground;
            self.nearest
                .begin(&all, now, world, &mut lent.task.sweeps[0]);
        }
        let Some(chosen) = self.choice(&places, task.own(), lent) else {
            if self.at.is_some_and(|at| !task.is_there(at, lent)) {
                self.at = None;
            }
            return;
        };
        if self.at != Some(chosen)
            && let Some(place) = places.iter().find(|place| place.target == chosen)
        {
            self.point_at(place, task, lent);
        }
        if let Some(place) = places.iter().find(|place| Some(place.target) == self.at) {
            let world = &*lent.around.on.ground;
            self.own
                .begin(&[place], now, world, &mut lent.task.sweeps[1]);
        }
    }

    /// Points it at `place`, where the task goes along with that.
    pub(super) fn point_at(
        &mut self,
        place: &Place,
        task: &mut dyn PointedAt,
        lent: &mut Lent<'_, '_, '_>,
    ) {
        if !task.may_point_at(place, lent) {
            return;
        }
        if self.at.is_some_and(|at| at != place.target) {
            let index = task.index();
            let line = format!("step {index}: the red arrow moves to a closer target on foot");
            lent.around.trace.note("contact", line);
        }
        self.at = Some(place.target);
    }

    /// The place to point at of `places`, `None` to leave it as it is.
    fn choice(
        &self,
        places: &[Place],
        own: Option<Target>,
        lent: &mut Lent<'_, '_, '_>,
    ) -> Option<Target> {
        let is_one = |target: &Target| places.iter().any(|place| place.target == *target);
        if places.is_empty() {
            return None;
        }
        let tile = lent.around.on.ground.world_to_tile(lent.around.her.place);
        let [all, alone] = &mut lent.task.sweeps;
        let nearest = self.nearest.nearest_at(tile, all).filter(is_one);
        let Some(current) = self.at.filter(is_one) else {
            return nearest.or_else(|| own.filter(is_one));
        };
        let Some(nearest) = nearest.filter(|nearest| *nearest != current) else {
            return Some(current);
        };
        let Some(swept) = &self.own.done else {
            // The first choice of the task: there is nothing yet for it to flicker away from.
            return Some(nearest);
        };
        if swept.from[0].0 != current {
            // How far the one it points at is has not been swept yet.
            return Some(current);
        }
        let Some(current_far) = self.own.length_at(tile, alone) else {
            return Some(nearest);
        };
        let nearest_far = self.nearest.length_at(tile, all).unwrap_or(-1);
        Some(if nearest_far <= current_far - HOLDS_WITHIN {
            nearest
        } else {
            current
        })
    }
}

#[cfg(test)]
mod tests;
