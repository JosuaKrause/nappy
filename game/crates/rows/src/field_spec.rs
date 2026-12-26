//! Replaces `src/events/data/parts/field_spec.gd`.

/// **The noise a row adds: the field of excitement the baby is charged for, as one value.** Its peak rate at
/// the centre, the two radii it falls away between, the louder core a few rows carry, the curve of the drop,
/// how it beats or swells, whether it reaches through walls, whether several of it count as one barrier, and
/// whether it is priced from a point. A row holds one (`EventDef::field()`); nothing changes it once it exists
/// (a refinement returns a new value), so a row's copies share it by reference and a cache over it (the
/// distance beyond which it is silent) is worked out once, when the value is made.
///
/// **The maths of the field is here and nowhere else**: `emission_at_distance()` is the price of every point of
/// ground in the game (the cost table's integral, the placement rules, an event's
/// `ExcitementSource::contribution_at()`, which is what the baby is actually charged). What spans parts stays
/// the row's: where the datum lies (the body's shape unless the field is priced from its centre), a flock's sum
/// over its birds, the price of walking through it.
#[derive(Clone, Debug)]
pub struct FieldSpec {
    /// Peak excitement per second at the centre. Starts as `0.0`.
    peak: f64,
    /// Where the field starts to fall, in px: the core of the field. Starts as `0.0`.
    inner: f64,
    /// Where it has fallen to nothing, in px. Starts as `0.0`.
    outer: f64,
    /// **A louder inner part of the same field**, for a row that has to be one thing to walk past and another
    /// to stand a street away from: the rate out to `_inner`, which has fallen to nothing at `_core_reach`, on
    /// the same curve the field uses. Both zero means no core, which is every row but the leaf blower.
    /// `emission_at_distance()` answers **the larger of the two**, so a core adds rather than replaces: past
    /// `_core_reach` the row is its plain field. **A flock has no core**, and `EventDef::validate()` refuses
    /// one: a flock's field is already a sum over bodies rather than one disc. Starts as `0.0`.
    core_rate: f64,
    /// Starts as `0.0`.
    core_reach: f64,
    /// Seconds per cycle of its beat, for a row that pulses rather than holds. 0 is constant. Starts as `0.0`.
    pulse: f64,
    /// The multiplier its peak reaches at the end of the row's duration. 1.0 holds steady; above 1.0 swells (a
    /// protest gathering), below 1.0 fades. Starts as `1.0`.
    swell: f64,
    /// **Something outside the walls of the world she is in**, which reaches her through them: what lands on
    /// her from it ignores every wall between, where every other field stops at the middle of one
    /// (`WorldMap::wall_between()`). The explosion outside the building. Starts as `false`.
    passes_walls: bool,
    /// Whether several of it count as the strongest one only: the pieces of a street being held (the region
    /// boundary's own structures), whose fields do not add up. **It is a flag rather than a list of ids**, so
    /// the rule is a property of the row and a renamed or added row cannot silently fall out of a table
    /// elsewhere. `EventSources::sources_at()` is the one place that takes the maximum, and the halo, the caret
    /// and the meter all read that same answer (`ExcitementSource::is_outranked()`). Starts as `false`.
    one_barrier: bool,
    /// **Its field is priced from its centre, a point, rather than from its body.** The body is the datum by
    /// default (`GroundShape::field_distance()`: a standing capsule's field is a stadium about its spine). Set
    /// on `fire_truck` alone, whose field `docs/COSTS.md` prices as a point's: the body it is given to be solid
    /// is not a reason for the street beside a parked engine to cost more, and the 340px the fire's siting
    /// check closes about its kerb (`WalkSiting`) is then the whole of its field. Starts as `false`.
    from_its_centre: bool,
    /// A straight-line distance from the centre beyond which the field is exactly zero (not counting the body's
    /// own reach), worked out when the value is made. Starts as `0.0`.
    silent: f64,
}

impl FieldSpec {
    /// A field peaking at `peak` per second at its centre, holding out to `inner` and fallen to nothing at
    /// `outer`, on the catalogue's own curve.
    pub fn of(peak: f64, inner: f64, outer: f64) -> Self {
        Self {
            peak,
            inner,
            outer,
            core_rate: 0.0,
            core_reach: 0.0,
            pulse: 0.0,
            swell: 1.0,
            passes_walls: false,
            one_barrier: false,
            from_its_centre: false,
            silent: 0.0,
        }
        .made()
    }

    /// The same field with a louder core: `rate` per second out to its inner radius, fallen to nothing at
    /// `reach`.
    pub fn with_a_core(&self, rate: f64, reach: f64) -> Self {
        let mut next = self.clone();
        next.core_rate = rate;
        next.core_reach = reach;
        next.made()
    }

    /// The same field beating once every `seconds`.
    pub fn pulsing_every(&self, seconds: f64) -> Self {
        let mut next = self.clone();
        next.pulse = seconds;
        next.made()
    }

    /// The same field whose peak reaches `multiplier` times itself by the end of the row's duration.
    pub fn swelling_by(&self, multiplier: f64) -> Self {
        let mut next = self.clone();
        next.swell = multiplier;
        next.made()
    }

    /// The same field reaching her through every wall.
    pub fn through_walls(&self) -> Self {
        let mut next = self.clone();
        next.passes_walls = true;
        next.made()
    }

    /// The same field counted as one barrier with the others of its kind.
    pub fn as_one_barrier(&self) -> Self {
        let mut next = self.clone();
        next.one_barrier = true;
        next.made()
    }

    /// The same field priced from its centre rather than its body.
    pub fn from_its_centre(self) -> Self {
        let mut next = self;
        next.from_its_centre = true;
        next.made()
    }

    /// The same field at another peak rate: the copy the resistance's heat makes of a pressing row.
    pub fn at_peak(&self, rate: f64) -> Self {
        let mut next = self.clone();
        next.peak = rate;
        next.made()
    }

    /// The same field holding at full out to `inner` before it starts to fall.
    pub fn holding_to(&self, inner: f64) -> Self {
        let mut next = self.clone();
        next.inner = inner;
        next.made()
    }

    /// The same field reaching out to `outer`: the copy the resistance's heat makes of a hunting row, widened
    /// to where it notices her.
    pub fn reaching(&self, outer: f64) -> Self {
        let mut next = self.clone();
        next.outer = outer;
        next.made()
    }

    /// Whether it is a field at all (a peak above zero): a silent body bills nothing round it, so standing
    /// clear of it is standing clear of its body.
    pub fn has_a_field(&self) -> bool {
        self.peak > 0.0
    }

    /// The peak rate at its centre, before a swell, a pulse or a phase moves it, or 0 for a row with no field:
    /// what the share it emits now is measured against.
    pub fn peak(&self) -> f64 {
        self.peak
    }

    /// How far from its centre its core reaches (its inner radius): the span a dog walker's dog is led ahead at
    /// is a share of it.
    pub fn core_within(&self) -> f64 {
        self.inner
    }

    /// How far from its centre it reaches her at all (its outer radius): where the badge measures the gap to.
    pub fn heard_within(&self) -> f64 {
        self.outer
    }

    /// The rate of the louder core, or 0 for a field with none.
    pub fn core_rate(&self) -> f64 {
        self.core_rate
    }

    /// Where the louder core has fallen to nothing, or 0 for a field with none.
    pub fn core_reach(&self) -> f64 {
        self.core_reach
    }

    /// How many seconds one beat of its pulse lasts, or 0 for a field that does not pulse.
    pub fn pulses_every(&self) -> f64 {
        self.pulse
    }

    /// How far into a beat of its pulse it is at `age`, 0 to 1: quietest at 0 and loudest at 0.5. 0 for a field
    /// that does not pulse.
    pub fn into_a_beat(&self, age: f64) -> f64 {
        if self.pulse > 0.0 {
            base::floats::fposmod(age / self.pulse, 1.0)
        } else {
            0.0
        }
    }

    /// Whether what it lands on her ignores every wall between, where every other field stops at one.
    pub fn passes_walls(&self) -> bool {
        self.passes_walls
    }

    /// Whether several of it count as the strongest one only.
    pub fn counts_as_one_barrier(&self) -> bool {
        self.one_barrier
    }

    /// Whether it is priced from its centre rather than from the body it stands in.
    pub fn is_priced_from_its_centre(&self) -> bool {
        self.from_its_centre
    }

    /// **The peak of the field at its centre**, before a phase damps it: its peak, swelled toward its
    /// multiplier over `lasts` (the row's duration) and beating with its pulse. `into_its_burst` is how long
    /// its burst has been running, which the swell is measured on; `age` is its own clock, which the pulse
    /// beats on, since a pulse is the thing's own rhythm whether or not anybody has walked up to it.
    ///
    /// The pulse's reading is `0.25 + 0.75 × (0.5 − 0.5·cos(phase))`, so a pulsing field is never entirely
    /// silent between beats; `beat` (`< 0.0` means "not given") replaces that reading with a multiplier the
    /// caller worked out, the caret's mean over its horizon (`EventInstance::caret_intensity_over_horizon()`).
    /// A field that neither swells nor pulses answers its peak.
    ///
    /// Where a caller has none of its own: `beat` is `-1.0`.
    pub fn peak_through(&self, age: f64, into_its_burst: f64, lasts: f64, beat: f64) -> f64 {
        let mut value = self.peak;
        if !base::floats::is_equal_approx(self.swell, 1.0) && lasts > 0.0 {
            let through = base::floats::clampf(into_its_burst / lasts, 0.0, 1.0);
            value *= base::floats::lerpf(1.0, self.swell, through);
        }
        if self.pulse > 0.0 {
            if beat >= 0.0 {
                value *= beat;
            } else {
                let phase = std::f64::consts::TAU * self.into_a_beat(age);
                value *= 0.25 + 0.75 * (0.5 - 0.5 * base::angles::cos(phase));
            }
        }
        value
    }

    /// What the field gives at a distance from its centre: the field, and the core over the top of it where
    /// there is one. **Every price in the game goes through here.**
    ///
    /// `at_intensity` is the peak the *caller* is carrying rather than the catalogued one (an instance's
    /// `current_intensity()`, after the telegraph damping and the pulse envelope). **The core is scaled by the
    /// same fraction**, so a two-part field damps as one thing. A field with no core is `field::falloff` on its
    /// own curve, bit for bit: the fraction is applied to the peak handed in rather than divided back out of
    /// it. No suite walks the catalogue to hold that.
    ///
    /// Where a caller has none of its own: `at_intensity` is `-1.0`.
    pub fn emission_at_distance(&self, at_distance: f64, at_intensity: f64) -> f64 {
        let peak = if at_intensity < 0.0 {
            self.peak
        } else {
            at_intensity
        };
        let field = base::field::falloff(at_distance, peak, self.inner, self.outer);
        if self.core_rate <= 0.0 {
            return field;
        }
        let mut core = self.core_rate;
        if at_intensity >= 0.0 && self.peak > 0.0 {
            core *= at_intensity / self.peak;
        }
        base::floats::maxf(
            field,
            base::field::falloff(at_distance, core, self.inner, self.core_reach),
        )
    }

    /// What one of a flock's birds emits at `at_distance` from the bird, carrying `share` of the peak over a
    /// field that ends at `outer`: its own core edge and its own drop-off. Each bird is its own point, so a
    /// flock is priced as the sum of these, by the row and by its live event alike.
    pub fn bird_emission_at(&self, at_distance: f64, share: f64, outer: f64) -> f64 {
        base::field::falloff(at_distance, share, self.inner, outer)
    }

    /// How far from the centre the field still emits more than `rate`, over both parts of it: the field itself,
    /// and the core where it has one (a cored row's loud part can outlive its quiet one).
    pub fn reach_above(&self, rate: f64) -> f64 {
        base::floats::maxf(
            Self::band_crossing(self.peak, self.inner, self.outer, rate),
            Self::band_crossing(self.core_rate, self.inner, self.core_reach, rate),
        )
    }

    /// A straight-line distance from the centre beyond which the field is exactly zero, whatever its rate,
    /// speed, heading or the way its body lies, not counting that body's own reach, so an event's source
    /// (`EventExcitement::_field()`) can answer zero for a far source without working the field out.
    ///
    /// **Why it is safe.** `emission_at_distance()` is zero once the field distance it is handed is past every
    /// radius it reads: the two radii and, with a core, the core's reach. The field distance is never shorter
    /// than the straight distance less the body's own `reach()`, shrunk by at most `1 −
    /// tuning::FIELD_ECCENTRICITY_MAX` for a moving source's forward stretch
    /// (`GroundShape::eccentric_distance()`). The extra pixel swallows the last bit a rotation can round.
    ///
    /// **Not the row's `field_reach()`**, which is the field's own extent for the planners; this is the looser
    /// figure nothing can be past and still charge her.
    pub fn silent_beyond(&self) -> f64 {
        self.silent
    }
}

impl FieldSpec {
    fn made(mut self) -> Self {
        let mut level = base::floats::maxf(self.inner, self.outer);
        if self.core_rate > 0.0 {
            level = base::floats::maxf(level, self.core_reach);
        }
        self.silent = (level + 1.0) / (1.0 - base::tuning::FIELD_ECCENTRICITY_MAX);
        self
    }

    fn band_crossing(rate_at_centre: f64, inner: f64, outer: f64, rate: f64) -> f64 {
        if rate_at_centre <= rate || outer <= inner {
            return 0.0;
        }
        let left = 1.0 - rate / rate_at_centre;
        inner + left.sqrt() * (outer - inner)
    }
}
