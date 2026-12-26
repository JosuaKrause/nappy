//! Replaces `src/events/data/parts/warning_spec.gd`.

/// Seconds of visible warning before full intensity, during which it emits only
/// `tuning::TELEGRAPH_INTENSITY_FRACTION` of its peak. The catalogue's rows write their own.
pub const DEFAULT_SECONDS: f64 = 2.5;

/// **How a row warns of its coming**, as one value: the seconds of telegraph it gives, whether it holds still
/// through them, whether its coming is announced at the screen edge, whether it is warned of before it exists,
/// and how long that badge is up alone. A row holds one (`EventDef::warning()`); nothing changes it once it
/// exists (a refinement returns a new value), so a row's copies share it by reference.
///
/// **The warning time is the row's own number** (PLAYTEST-145 1): nothing about where a thing is created is
/// derived from its telegraph. The fairness contract that holds it against the row's geometry
/// (`tuning::unfair_warning_for()`) is asked of the row, which spans the field and the speed.
#[derive(Clone, Debug)]
pub struct WarningSpec {
    /// Seconds of visible warning before full intensity. Starts as `DEFAULT_SECONDS`.
    seconds: f64,
    /// **Holds still until the telegraph is over, then goes.** Right for a telegraph that is a *posture*: the
    /// cat crouches and then bolts, and a crouch already travelling is not a crouch. The default is to move
    /// from the first frame, right for anything whose telegraph is *the approach* (a fire engine is audible
    /// three streets away and has to cover them). Starts as `false`.
    holds_still: bool,
    /// Whether its coming is announced (PLAYTEST-145 21). A thing telegraphs its coming only if it goes fast,
    /// comes toward her, and carries a heavy penalty. **One that does not is outside the screen-edge badge and
    /// warning-first placement, rather than exempted from them**: nothing announces its coming before she can
    /// see it. Starts as `true`.
    announced: bool,
    /// Whether it only ever enters the world under a warning that runs before it exists
    /// (`EventManager::warn_first()`), held by the fairness contract to a flat minimum rather than a floor
    /// worked out from its field and speed, and its badge alone to `tuning::WARNING_ALONE_MAX`. Starts as
    /// `false`.
    warned_first: bool,
    /// Seconds of notice from off screen before it can be seen: its badge up alone for a pursuer warned of
    /// first, the closing lead of a row created at once from beyond the edge of the view. `charging_dog` sets
    /// it to 0.5 (`badged_for()`), the half second its badge is up alone before it is placed: the pursuing
    /// dog's day-3 timing is the one the others are fitted to (PLAYTEST-145 9). The resistance's two pursuers
    /// read the dog's own. Starts as `tuning::OFFSCREEN_NOTICE`.
    badge_notice: f64,
    /// **Whether the man this warns of warns by his raised hand alone**: through the seconds he stands for his
    /// notice (`PursuitSpec::stands_for_its_notice()`) he raises neither the mark over her head nor the doubled
    /// red caret, hollow or filled, and from his first charging frame he raises both as any pursuer does. True
    /// of the man an unmarked van lets out, the escape van's included: the one who comes for her and the one
    /// who takes a passer-by must look alike until the dangerous one charges (inbox #2016 in downy-owl: the two
    /// vans cannot be told apart). Starts as `false`.
    by_the_raised_hand_alone: bool,
    /// **How near her it may come before its warning is over, in px, for a warning that begins when she sees
    /// it** (`from_the_moment_she_sees_it()`); negative for one whose clock runs from the moment the row
    /// exists. Starts as `-1.0`.
    seen_until_within: f64,
}

impl WarningSpec {
    /// A warning that lasts `seconds`: announced, moving through it, not warned of first, with the default
    /// notice.
    pub fn lasting(seconds: f64) -> Self {
        Self {
            seconds,
            holds_still: false,
            announced: true,
            warned_first: false,
            badge_notice: base::tuning::OFFSCREEN_NOTICE,
            by_the_raised_hand_alone: false,
            seen_until_within: -1.0,
        }
    }

    /// The same warning, holding still through its telegraph.
    pub fn holding_still(&self) -> Self {
        let mut next = self.clone();
        next.holds_still = true;
        next
    }

    /// The same warning with its coming not announced at the screen edge.
    pub fn unannounced(&self) -> Self {
        let mut next = self.clone();
        next.announced = false;
        next
    }

    /// The same warning for a row warned of before it exists.
    pub fn warned_first(self) -> Self {
        let mut next = self;
        next.warned_first = true;
        next
    }

    /// The same warning with its badge up alone for `seconds`. The day-3 dog's half second is the timing the
    /// other pursuers are fitted to (PLAYTEST-145 9); `_badge_notice` says which rows read it.
    pub fn badged_for(&self, seconds: f64) -> Self {
        let mut next = self.clone();
        next.badge_notice = seconds;
        next
    }

    /// The same warning given by the raised hand alone (see `_by_the_raised_hand_alone`).
    pub fn by_the_raised_hand_alone(self) -> Self {
        let mut next = self;
        next.by_the_raised_hand_alone = true;
        next
    }

    /// **The same warning, run from the tick she sees the whole of the thing, for `seconds`, or until it is
    /// within `near` px of her, whichever comes first** (`EventSeenWarning`): what comes toward her quietly and
    /// is loud a moment later. The two numbers are one setting. The dog the director sends her on day 1's
    /// tutorial street is the one that asks for it.
    pub fn from_the_moment_she_sees_it(&self, seconds: f64, near: f64) -> Self {
        debug_assert!(seconds > 0.0, "a warning is a stretch of time");
        debug_assert!(near >= 0.0, "how near is a distance");
        let mut next = self.clone();
        next.seconds = seconds;
        next.seen_until_within = near;
        next
    }

    /// The same warning, no longer than `seconds`: the copy warned first has its badge cut to
    /// `tuning::WARNING_ALONE_MAX`.
    pub fn cut_to(&self, seconds: f64) -> Self {
        let mut next = self.clone();
        next.seconds = self.seconds.min(seconds);
        next
    }

    /// How long its telegraph lasts, in seconds.
    pub fn telegraphs_for(&self) -> f64 {
        self.seconds
    }

    /// Whether it holds still through its telegraph.
    pub fn holds_still(&self) -> bool {
        self.holds_still
    }

    /// Whether its warning begins when she sees the whole of it rather than when it exists.
    pub fn begins_when_she_sees_it(&self) -> bool {
        self.seen_until_within >= 0.0
    }

    /// How near her it may come, in px, before a warning that begins when she sees it is over.
    pub fn over_within(&self) -> f64 {
        self.seen_until_within
    }

    /// Whether its coming is announced at the screen edge.
    pub fn telegraphs_its_coming(&self) -> bool {
        self.announced
    }

    /// Whether it only enters the world under a warning that runs before it exists.
    pub fn is_warned_first(&self) -> bool {
        self.warned_first
    }

    /// Whether the man warns by his raised hand alone while he stands for his notice.
    pub fn warns_by_the_raised_hand_alone(&self) -> bool {
        self.by_the_raised_hand_alone
    }

    /// How many seconds of notice it gives from off screen: its badge alone, for a row warned of first.
    pub fn badge_notice(&self) -> f64 {
        self.badge_notice
    }
}
