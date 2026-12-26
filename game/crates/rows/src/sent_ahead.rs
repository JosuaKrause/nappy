//! Replaces `src/events/data/parts/sent_ahead.gd`.

/// **How the director sends a row ahead of her on an ordinary day** (`EventDraft::sent_ahead()`): the dog
/// walker, the police patrol and the military convoy, drawn when she is close by and put just ahead of her on
/// the street she is walking. *(inbox #1460 in silky-lemur: "neither of these should be drawn at the beginning.
/// they all should be drawn when the player is close by to guarantee an encounter", "just spawn in the car just
/// ahead of the player? then you guarantee an encounter", "the same for the dog walker and the convoy".)*
///
/// A row carrying one is a marble of her route's bag (`EventDirector`) and is drawn by no unit
/// (`EventDef::is_drawn_by_units()`). The catalogue row stays `MAP`: whatever else places it (the escape's bag,
/// a scene recipe, a happening) reads none of this.
///
/// Data, a value type as `DaySwitch` is.
#[derive(Clone, Debug)]
pub struct SentAhead {
    /// Whether it is warned of first: its screen-edge badge alone for its own second, then created just out of
    /// sight in its lane (the convoy, as day 13's column is). False for a row created at once (the dog walker,
    /// slower than a walk; the patrol, warned the way a car warns). Starts as `false`.
    warned: bool,
}

impl SentAhead {
    /// **Created at once just ahead of her, coming toward her** (the dog walker down her sidewalk, the patrol
    /// down the carriageway lane that drives toward her): no warning first, and never from behind her.
    pub fn at_once() -> Self {
        Self { warned: false }
    }

    /// **Warned of first in the lane beside her** (the convoy): its badge alone for its own second, then
    /// created just out of sight up the lane ahead of her, as day 13's column is, driving toward her.
    pub fn warned_first() -> Self {
        Self { warned: true }
    }

    /// Whether it is warned of first.
    pub fn is_warned_first(&self) -> bool {
        self.warned
    }
}
