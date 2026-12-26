//! Replaces `src/events/data/parts/aftermath.gd`.

use crate::EventDef;
use std::rc::Rc;

/// **The rows an event brings after it** (a row's own, asked through `EventDef::scar_id()`,
/// `EventDef::leaves_behind()` and `EventDef::calls_in()`): the scar it leaves on the run, the row it leaves
/// where it goes off, and the row it calls in once she has seen it. One resource because they are one thing to
/// take away: the escape's rows and the seals' are made without them
/// (`EventCatalogue::without_its_aftermath()`, `SealPlanner`), where the run has no mornings left for those
/// marks to mean anything.
#[derive(Clone, Debug)]
pub struct Aftermath {
    /// Event id to leave permanently at this event's position for the rest of the run. A fire leaves a
    /// burnt-out shell; the shell is still there on day 12. Starts as `""`.
    scar: &'static str,
    /// The row to spawn where this one goes off, the moment its telegraph is over
    /// (`EventInstance::take_what_it_leaves()`), or `None` for none. How the escape's explosion leaves its
    /// crater in the road as it bangs, so the crater stands wherever the bang could not be seen. The row
    /// itself, the catalogue's own, so what it leaves is known without a catalogue to look it up in.
    on_finish: Option<Rc<EventDef>>,
    /// Event id to spawn the moment this one is first seen: what arrives once she has found it, where
    /// `on_finish` names what it leaves behind where it goes off. How the burning building calls in the fire
    /// engine — `EventManager` owns the trigger, since it already owns the successor mechanism and her
    /// position; see `EventSpawner::summon_what_has_been_sighted()`. Starts as `""`.
    on_sight: &'static str,
}

impl Aftermath {
    /// **No aftermath**: no scar, nothing left where it goes off, nothing called in.
    pub fn none() -> Self {
        Self {
            scar: "",
            on_finish: None,
            on_sight: "",
        }
    }

    /// The same aftermath leaving the scar `id` on the run.
    pub fn scarring(&self, id: &'static str) -> Self {
        let mut next = self.clone();
        next.scar = id;
        next
    }

    /// The same aftermath spawning `row` where this one goes off.
    pub fn then(&self, row: &Rc<EventDef>) -> Self {
        let mut next = self.clone();
        next.on_finish = Some(row.clone());
        next
    }

    /// The same aftermath calling in row `id` the moment this one is first seen.
    pub fn calling_in(&self, id: &'static str) -> Self {
        let mut next = self.clone();
        next.on_sight = id;
        next
    }

    /// The id of the row it leaves where it goes off (`then()`), or "" for none.
    pub fn leaves_behind(&self) -> &'static str {
        self.on_finish.as_ref().map_or("", |row| row.id())
    }

    /// The row it leaves where it goes off (`then()`), or `None` for none.
    pub fn left_behind(&self) -> Option<Rc<EventDef>> {
        self.on_finish.clone()
    }

    /// The id of the row it calls in the moment it is first seen (`calling_in()`), or "" for one that calls
    /// none.
    pub fn calls_in(&self) -> &'static str {
        self.on_sight
    }

    /// The id of the scar it leaves on the run (`scarring()`), or "" for none.
    pub fn scar_id(&self) -> &'static str {
        self.scar
    }

    /// Whether the scar it leaves is the one `scar_id` names.
    pub fn leaves_the_scar(&self, scar_id: &str) -> bool {
        self.scar == scar_id
    }
}
