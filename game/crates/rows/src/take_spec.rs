//! Replaces `src/events/data/parts/take_spec.gd`.

/// **How the man a van lets out takes a passer-by** instead of coming for her
/// (`PursuitSpec::after_a_passer_by()`, `EventGrab`): how near a passer-by must be to where he gets out for the
/// van to stop at all, how near him one must be for him to run at it when his raised-hand second ends, how fast
/// he runs at it, how near he has to come to grab it and how long he tries.
///
/// The van stops as the van that comes for her does and asks one thing more, that a passer-by is on the street
/// by its man's door: the reach is wide enough that the taking van stops wherever the other kind would with
/// people about, so the stop alone does not tell the two kinds apart and the walker beside the door is not
/// marked as the one about to be taken (inbox #2016 in downy-owl: the two vans alike until the reveal).
///
/// Every distance here is a relation `tests/test_take_spec.gd` holds and no number to assert: his reach is wide
/// enough that the walker the van stopped for is still in it when his second ends; he runs faster than the
/// crowd's walkers hurry out of his way and inside the band every pursuer on foot is held to; he tries long
/// enough to cover his reach at that pace after a walker walking away or making way for him; and the contact
/// clears the crowd's own clearance round an event figure (the man's body 9px, a walker's 7px, and 4px more).
///
/// A value: built once by `a_passer_by()`, never changed, shared by a row and its copies.
#[derive(Clone, Debug)]
pub struct TakeSpec {
    /// How near the place he gets out a passer-by must stand for the van to stop for him, in px
    /// (`EventInvestigation`: a van that takes a passer-by does not stop where nobody is in reach). Starts as
    /// `240.0`.
    stops_within: f64,
    /// How near him, when his second ends, a passer-by must stand for him to run at it, and how far from him
    /// the one he runs at may get before he lets them go, in px. Starts as `320.0`.
    grabs_within: f64,
    /// How fast he runs at a passer-by, in px/s: inside the band every pursuer on foot is held to
    /// (`tuning::pursuit_speed_floor()` to `pursuit_speed_ceiling()`), so a man can be outrun, and no faster
    /// than the man who comes for her (`tuning::PURSUER_SPEED`). What it is set against is the crowd's walkers,
    /// whose pace is not hers. Starts as `148.0`.
    runs_at: f64,
    /// How near him a passer-by is when he has it, in px. Starts as `22.0`.
    contact: f64,
    /// How long he runs at one before he gives it up and walks back with nobody, in seconds. Starts as `8.0`.
    gives_up_after: f64,
}

impl TakeSpec {
    /// The take the unmarked van's man makes.
    pub fn a_passer_by() -> Self {
        Self {
            stops_within: 240.0,
            grabs_within: 320.0,
            runs_at: 148.0,
            contact: 22.0,
            gives_up_after: 8.0,
        }
    }

    /// How near the place he gets out a passer-by must stand, whole in her view, for the van to stop for him,
    /// in px.
    pub fn stops_within(&self) -> f64 {
        self.stops_within
    }

    /// How near him, when his second ends, a passer-by must stand for him to run at it, and how far from him
    /// the one he runs at may get before they are no longer his, in px.
    pub fn grabs_within(&self) -> f64 {
        self.grabs_within
    }

    /// How fast he runs at a passer-by, in px/s. The walk back with the one he holds is his own departure pace
    /// (`EventDef::departure_speed()`).
    pub fn runs_at(&self) -> f64 {
        self.runs_at
    }

    /// How near him a passer-by is when he has it, in px.
    pub fn contact(&self) -> f64 {
        self.contact
    }

    /// How long he runs at a passer-by before he walks back with nobody, in seconds.
    pub fn gives_up_after(&self) -> f64 {
        self.gives_up_after
    }
}

#[cfg(test)]
mod tests;
