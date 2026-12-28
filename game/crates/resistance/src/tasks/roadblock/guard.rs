//! **The robber who guards a roadblock**: within his notice of whoever touches it, on its far side from where she comes.
//! He goes with her, unseen, to whichever she comes to, and once she has done the task he comes after her from wherever
//! he stands.

use super::super::{Lent, REACH, contact, guard, mark, near};
use base::floats::maxf;
use base::{Cell, OrderedMap, Random, Rect, TileType, Vec2, run_trace, tuning, words};
use facts::{EventId, Mover, WorldMap};
use ports::{AroundHer, EventNow, EventWord, Spawn, StartRule};
use rows::EventDef;

/// How far past his band he may stand where all of it is refused, in whole tiles, and at the least in px.
const RING_TILES: f64 = 3.0;
const FARTHEST_LEAST: f64 = tuning::OUT_OF_SIGHT;
/// After how long a search that found him nowhere better is made again with nothing changed, in seconds.
const LOOKS_AGAIN_AFTER: f64 = 3.0;

const TILE: f64 = tuning::TILE_SIZE as f64;

/// What a search for his place read, by which one that found nothing is not made again at once.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Asked {
    roadblock: EventId,
    her: Cell,
    facing: Vec2,
    him: Cell,
    obstructions: i64,
    day_record: i64,
    side_is_decided: bool,
}

/// The guard of a day's roadblocks, or of none.
#[derive(Default)]
pub(super) struct Guard {
    him: Option<EventId>,
    /// The roadblock he waits at, and whether he stands in its band and not on the ring past it.
    over: Option<EventId>,
    is_in_band: bool,
    /// His own stream, so that how often he moves changes no draw of the day.
    moves: Option<Random>,
    /// The roadblock he was last asked to go to.
    asked_to: Option<EventId>,
    /// The way she came to each roadblock when it was first in her picture, from its body, by the body's tile.
    approaches: OrderedMap<Cell, Vec2>,
    found_nothing: Option<Asked>,
    since_then: f64,
    /// The task is done, and he is on her picture but not all in her sight: he waits until he is one or the other.
    is_held: bool,
}

/// The band round a roadblock's body: a touch at its edge is outside his catch and inside his notice.
struct Band {
    from: f64,
    to: f64,
}

impl Band {
    fn round(roadblock: &EventNow, around: &AroundHer<'_>) -> Self {
        let him = around.rows.task_guard();
        let reach = contact::body_reach(roadblock.row.solid_reach(), REACH);
        Self {
            from: him.core_within() + reach,
            to: him.notice_within() + reach,
        }
    }

    /// How far out he may stand where all of the band is refused.
    fn farthest(&self) -> f64 {
        maxf(
            FARTHEST_LEAST,
            ((self.to / TILE).ceil() + RING_TILES) * TILE,
        )
    }
}

impl Guard {
    pub(super) fn grows_older(&mut self, delta: f64) {
        self.since_then += delta;
    }

    pub(super) fn was_asked_to(&self) -> Option<EventId> {
        self.asked_to
    }

    pub(super) fn is_held(&self) -> bool {
        self.is_held
    }

    /// Sets him over the roadblock the task was just given. **None is better than one in a wall.**
    pub(super) fn set_over(&mut self, roadblock: EventId, lent: &mut Lent<'_, '_, '_>) {
        let (chance, around) = (&mut *lent.chance, &mut *lent.around);
        self.note_her_approach(Some(roadblock), around);
        let Some(target) = contact::there(around, roadblock).cloned() else {
            return;
        };
        let approach = self.approach_to(&target, around);
        let Some(at) = spot_for(&target, approach, true, chance, around) else {
            let line = "task unguarded: no walkable ground for the robber in 24 draws";
            around.trace.note("roll", line.to_owned());
            return;
        };
        let away = words::fixed(target.body_place.distance_to(at), 0);
        let line = format!("task guarded (band): robber {away}px away");
        around.trace.note("roll", line);
        let row = around.rows.task_guard().clone();
        let facing = facts::unplanned_heading(&*around.on.ground, &row, at);
        let asked = Spawn::at(&row, at, facing);
        self.him = Some(around.events.spawn(&mut around.on, &asked));
        self.over = Some(roadblock);
        self.is_in_band = is_guarding(at, &target, around);
        let seed = format!("{}:{}:task-guard-moves", chance.seed(), lent.day);
        self.moves = Some(Random::new(base::hash::hash_text(&seed)));
    }

    /// Keeps the way she comes to the roadblock from in the first step it is in her picture: which side its guard takes is
    /// decided then and for the rest of the day. Says whether it was now.
    pub(super) fn note_her_approach(
        &mut self,
        roadblock: Option<EventId>,
        around: &mut AroundHer<'_>,
    ) -> bool {
        let Some(target) = roadblock.and_then(|id| contact::there(around, id)) else {
            return false;
        };
        let tile = around.on.ground.world_to_tile(target.body_place);
        if self.approaches.has(&tile) || near::is_unseen(around, target.place) {
            return false;
        }
        let from_it = around.her.place - target.body_place;
        let away = words::fixed(around.her.place.distance_to(target.body_place), 0);
        self.approaches.insert(tile, from_it);
        let tile = run_trace::tile(tile);
        let line = format!(
            "the roadblock at {tile} comes on screen: its guard's side is the far one from her, {away}px off"
        );
        around.trace.note("roll", line);
        true
    }

    /// The way she comes to it, from its body: as it was decided, before that from where she stands now.
    fn approach_to(&self, target: &EventNow, around: &AroundHer<'_>) -> Vec2 {
        let tile = around.on.ground.world_to_tile(target.body_place);
        let decided = self.approaches.get(&tile).copied();
        decided.unwrap_or_else(|| around.her.place - target.body_place)
    }

    /// He goes to the roadblock the arrow points at, unless he guards it already. **He is moved only while neither he nor
    /// the place he goes to is in her view**, and asked again until he is not.
    pub(super) fn go_to(&mut self, roadblock: Option<EventId>, around: &mut AroundHer<'_>) {
        self.asked_to = roadblock;
        let (Some(roadblock), Some(over), Some(id)) = (roadblock, self.over, self.him) else {
            return;
        };
        let (Some(target), Some(him)) = (
            contact::there(around, roadblock).cloned(),
            contact::there(around, id).cloned(),
        ) else {
            return;
        };
        let approach = self.approach_to(&target, around);
        let is_over_it = over == roadblock;
        let is_beyond = is_on_the_far_side(him.place, target.body_place, approach);
        if (is_over_it && self.is_in_band && is_beyond) || !him.is.waiting {
            return;
        }
        if is_beyond && is_guarding(him.place, &target, around) {
            if !is_over_it {
                let away = words::fixed(him.place.distance_to(target.body_place), 0);
                let line = format!(
                    "the task's guard already stands over the roadblock she approaches, {away}px from it"
                );
                around.trace.note("roll", line);
            }
            self.over = Some(roadblock);
            self.is_in_band = true;
            return;
        }
        if !mark::is_unseen(around, guard::BOX, him.place) {
            return;
        }
        let world = &*around.on.ground;
        let asked = Asked {
            roadblock,
            her: world.world_to_tile(around.her.place),
            facing: around.her.facing.snapped(Vec2::new(0.5, 0.5)),
            him: world.world_to_tile(him.place),
            obstructions: world.obstruction_version(),
            day_record: world.day_record_version(),
            side_is_decided: self.approaches.has(&world.world_to_tile(target.body_place)),
        };
        if self.found_nothing == Some(asked) && self.since_then < LOOKS_AGAIN_AFTER {
            return;
        }
        let Some(moves) = &mut self.moves else {
            return;
        };
        let found = spot_for(&target, approach, false, moves, around);
        let better = found
            .map(|at| (at, is_guarding(at, &target, around)))
            // Another place on the ring he stands on already is no nearer.
            .filter(|&(_, is_in_band)| !is_over_it || is_in_band || !is_beyond);
        let Some((at, is_in_band)) = better else {
            self.found_nothing = Some(asked);
            self.since_then = 0.0;
            return;
        };
        let her = Some(around.her);
        around
            .events
            .tell(&mut around.on, her, id, EventWord::MoveTo(at));
        self.over = Some(roadblock);
        self.is_in_band = is_in_band;
        let line = format!(
            "the task's guard moves, unseen, to the roadblock she approaches, {}px from it{}",
            words::fixed(at.distance_to(target.body_place), 0),
            if is_in_band { "" } else { ", past its band" }
        );
        around.trace.note("roll", line);
    }

    /// The task is done: he comes after her from wherever he stands. All in her sight he warns her there and charges; off
    /// her picture he is taken away and sent at her like anybody a task sends; between the two he waits, since a warning
    /// there is one she cannot see and taking him away there would be seen.
    pub(super) fn come_after_her(&mut self, lent: &mut Lent<'_, '_, '_>) {
        let around = &mut *lent.around;
        let was_held = std::mem::take(&mut self.is_held);
        let Some(him) = self.him.and_then(|id| contact::there(around, id)).cloned() else {
            return;
        };
        if !him.is.waiting && !(him.is.telegraphing && him.is.warning_by_radius) {
            return;
        }
        let her = around.her.place;
        let away = words::fixed(him.place.distance_to(her), 0);
        if around.view.sees_all(warning_of(&him)) {
            let notice = EventWord::NoticeHer {
                her,
                notice: Some(tuning::WARNING_ALONE_MAX),
                stand: true,
            };
            let who = Some(around.her);
            around.events.tell(&mut around.on, who, him.id, notice);
            let line = format!(
                "the roadblock is done: the task's guard, in her sight, warns her and comes after her from {away}px away"
            );
            around.trace.note("roll", line);
            return;
        }
        if !mark::is_unseen(around, guard::BOX, him.place) {
            self.is_held = true;
            if !was_held {
                let line = format!(
                    "the roadblock is done: the task's guard, on her view but not all in her sight {away}px away, waits until he is in it or off it"
                );
                around.trace.note("roll", line);
            }
            return;
        }
        let who = Some(around.her);
        around
            .events
            .tell(&mut around.on, who, him.id, EventWord::TakeAway);
        self.him = None;
        let line = format!(
            "the roadblock is done: the task's guard, out of her view {away}px away, is sent at her under a badge"
        );
        around.trace.note("roll", line);
        let sent = around.rows.task_guard_sent().clone();
        lent.pursuers
            .send(&sent, false, "a robber", lent.chance, around);
    }
}

/// The ground the picture of his raised hand fills.
fn warning_of(him: &EventNow) -> Rect {
    let size = rows::event_boxes::warning_picture_size(him.row.look());
    Rect::at(him.place - Vec2::new(size.x() * 0.5, size.y()), size)
}

/// Whether he guards the roadblock from `at`: in its band, with a clear line to its body.
fn is_guarding(at: Vec2, target: &EventNow, around: &AroundHer<'_>) -> bool {
    let band = Band::round(target, around);
    let far = at.distance_to(target.body_place);
    far >= band.from && far <= band.to && sees_it(at, target.body_place, around)
}

/// Whether nothing stands between `at` and the body, walked out from the body. A heap of garbage is no hindrance.
fn sees_it(at: Vec2, body: Vec2, around: &AroundHer<'_>) -> bool {
    let world = &*around.on.ground;
    around
        .ways
        .clear_line(world, body, at, Mover::put_down(), &[])
}

/// Whether `at` lies on the other side of the body from the way she comes.
fn is_on_the_far_side(at: Vec2, body: Vec2, approach: Vec2) -> bool {
    (at - body).dot(approach) <= 0.0
}

/// The places on one side of a roadblock, the best first: an alley of the band, the rest of the band, then ring by ring
/// past it.
#[derive(Default)]
struct Side {
    alleys: Vec<Vec2>,
    band: Vec<Vec2>,
    past: std::collections::BTreeMap<i64, Vec<Vec2>>,
}

impl Side {
    /// The first place there is, each group drawn into an order of its own. **Every group is drawn**, so that what is
    /// drawn hangs on where he may stand alone.
    fn first_drawn(&mut self, chance: &mut Random) -> Option<Vec2> {
        let mut first = None;
        let groups = [&mut self.alleys, &mut self.band];
        for places in groups.into_iter().chain(self.past.values_mut()) {
            for last in (1..places.len()).rev() {
                let last_drawn = i64::try_from(last).expect("few tiles");
                let other = usize::try_from(chance.randi_range(0, last_drawn)).expect("a place");
                places.swap(last, other);
            }
            first = first.or(places.first().copied());
        }
        first
    }
}

/// Where he may stand for this roadblock: the middle of a tile in the band or on the ring past it, open, out of his notice
/// of her and out of her view, with a clear line to the body. On its far side from her; where that has no place, on her
/// own side only as he is first set.
fn spot_for(
    target: &EventNow,
    approach: Vec2,
    near_side_too: bool,
    chance: &mut Random,
    around: &mut AroundHer<'_>,
) -> Option<Vec2> {
    let [mut far_side, mut her_side] = places_round(target, approach, around)?;
    let beyond = far_side.first_drawn(chance);
    if beyond.is_some() || !near_side_too {
        return beyond;
    }
    let at = her_side.first_drawn(chance)?;
    let away = words::fixed(at.distance_to(target.body_place), 0);
    let line = format!(
        "no spot on the far side of the roadblock from her takes its guard; he stands on her side, {away}px from it"
    );
    around.trace.note("roll", line);
    Some(at)
}

fn places_round(target: &EventNow, approach: Vec2, around: &AroundHer<'_>) -> Option<[Side; 2]> {
    let city = around.on.ground.city()?;
    let him: &EventDef = around.rows.task_guard();
    let band = Band::round(target, around);
    let farthest = band.farthest();
    let body = target.body_place;
    let center = city.world_to_tile(body);
    let span = i32::try_from(city.grid().most_tiles_in(farthest)).expect("a few tiles");
    let mut sides = [Side::default(), Side::default()];
    for down in -span..=span {
        for across in -span..=span {
            let tile = center + Cell::new(across, down);
            let at = city.tile_to_world(tile);
            let far = at.distance_to(body);
            if far < band.from
                || far > farthest
                || !mark::is_open(around, &StartRule::CONTACT_GROUND, at)
                || at.distance_to(around.her.place) <= him.notice_within()
                || !mark::is_unseen(around, guard::BOX, at)
                || !sees_it(at, body, around)
            {
                continue;
            }
            let side = &mut sides[usize::from(!is_on_the_far_side(at, body, approach))];
            if far > band.to {
                let ring = ((far - band.to) / TILE) as i64;
                side.past.entry(ring).or_default().push(at);
            } else if city.tile_at(tile) == TileType::Alley {
                side.alleys.push(at);
            } else {
                side.band.push(at);
            }
        }
    }
    Some(sides)
}

#[cfg(test)]
mod tests;
