//! Replaces `src/events/data/parts/hunt_spec.gd`.

use crate::{LethalSpec, PursuitSpec, TakeSpec};

/// Which rung of the resistance's ladder it answers on.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Rung {
    /// **More of them, and more expensive to stand near, and past a threshold it investigates**: it never ends
    /// the day, and the man it lets out costs her when he reaches her rather than ending the day
    /// (`PursuitSpec::stop_excitement()`).
    Presses,
    /// **It stops being a place and starts being a hunter**: the lethal rung, whose catch ends the day.
    Hunts,
}

/// **How a row hunts her once the resistance has heated it past its rung's threshold**: the behaviour
/// `EventDef::at_heat()` attaches to its copy, authored on the cold row (`EventDef::answers_to_heat()` says
/// which rows have one). One of two shapes, never both:
///
/// - **A vehicle that lets men out** (`lets_out()`): once it notices her it stops and lets that many men out on
///   foot, who pursue her (`EventInvestigation`); the vehicle itself never chases. The patrol car on the
///   `PRESSES` rung lets one out, the two vans on the `HUNTS` rung two.
/// - **A man who pursues her himself** (`pursuit()`): the roadblock's guard, whose hunting copy takes this
///   `PursuitSpec` at the ladder's own speed and notice.
///
/// **It carries its rung**: a row answers to heat exactly when it holds one. `pressing()` is the `PRESSES`
/// rung, the patrol that investigates and never hunts; `letting_out()` and `pursuing()` are the `HUNTS` rung. A
/// value: built once by a factory, never changed, held by the cold row and by its heated copy alike.
///
/// Its numbers are the row's; when it starts and how far off it notices her are the rung's
/// (`event_def::HEAT_INVESTIGATES_LEVEL` and `event_def::HEAT_INVESTIGATE_WITHIN` for `PRESSES`,
/// `event_def::HEAT_HUNTS_LEVEL` and `event_def::HEAT_HUNTS_WITHIN` for `HUNTS`).
#[derive(Clone, Debug)]
pub struct HuntSpec {
    /// Starts as `Rung::Hunts`.
    rung: Rung,
    /// How many men the vehicle lets out once it stops for her, or 0 for a hunt that pursues. *(Inbox #669 in
    /// coral-lark: "Van stops, men get out" — men, so more than one; two for a van is chosen while building,
    /// open to overturn.)* Starts as `0`.
    lets_out: i64,
    /// How the hunting copy pursues her, or `None` for a vehicle that lets men out.
    pursuit: Option<PursuitSpec>,
    /// **Whether the hunting copy's own catch ends the day**, which the copy takes as its `EventDef::lethal()`:
    /// the roadblock's guard, a man whose catch is a pursuer's, at a man's reach rather than at his band's
    /// core. A vehicle that lets men out keeps its cold row's lethality; its men's catch is their own row's
    /// (`EventCatalogue::man_out_of()`). Starts as `LethalSpec::none()`.
    catch: LethalSpec,
    /// **Whether the men it lets out get out no nearer her than their least gap**
    /// (`pursuit::least_gap_beside_her()`): the vehicle does not stop for her while a place they may get
    /// out is nearer her than that, so a man who charges her never gets out too near for her to answer his
    /// raised hand. Said by the van whose men come for her; the patrol car's catch is a stop and the raid's
    /// vans stand where they stand. Starts as `false`.
    keeps_his_least_gap: bool,
    /// **Whether the man it lets out warns by his raised hand alone**
    /// (`WarningSpec::by_the_raised_hand_alone()`): through the second he stands with his hand up he raises
    /// neither the mark over her head nor the doubled caret. Said by the unmarked van and the escape van, whose
    /// man comes for her or takes a passer-by and must look the same either way; a setting of its own, so a
    /// vehicle given a least gap for its own reasons does not silently lose the mark for a lethal man. Starts
    /// as `false`.
    its_man_warns_by_his_hand_alone: bool,
    /// **Whom the men it lets out come after**: a passer-by (`TakeSpec`), or `None` for a man who comes for
    /// her. Said by the van's cold copy, whose man's errand is a passer-by and never her day; he asks the crowd
    /// through `PassersBy` and walks back with nobody only when none is reached. The rung's copy leaves it out
    /// and its man comes for her.
    take: Option<TakeSpec>,
    /// **What the counter calls the men it lets out**, or "" for men counted under their own row
    /// (`EventDef::charges_counted_as()`). Said by the unmarked van, whose two kinds of man are counted apart
    /// for analysis though she cannot tell them apart. Starts as `""`.
    counts_its_men_as: &'static str,
    /// **Whether a catch by the men it lets out is the vehicle's**: the day is lost to the vehicle's id
    /// (`EventInstance::loss_cause()`), which selects the vehicle's own line and counts under the vehicle's
    /// name, where the raid's men are caught under their own. Starts as `false`.
    names_its_mens_catch: bool,
    /// **How many of the vehicles this hunt is on come for her, as one in this many**: the other vehicles,
    /// which are the row's cold copy, take a passer-by (`EventDirector` draws which each one is from a bag of
    /// this many marbles, one of them "for her", refilled when it runs empty: each run of this many drawn in
    /// turn, the first of the day and the next, holds exactly one that comes for her; a run that straddles a
    /// refill need not). 1 for a hunt that every vehicle keeps. Said by the unmarked van's rung, whose live
    /// hunt is the taker's below the rung and the one that comes for her from it (`one_in()`); the escape's van
    /// is the same hunt at one in one. Starts as `1`.
    comes_for_her_one_in: i64,
}

impl HuntSpec {
    /// **The patrol rung's hunt**: the vehicle stops for her and lets one man out, whose catch is a stop and
    /// not the end of the day.
    pub fn pressing() -> Self {
        Self {
            rung: Rung::Presses,
            lets_out: 1,
            pursuit: None,
            catch: LethalSpec::none(),
            keeps_his_least_gap: false,
            its_man_warns_by_his_hand_alone: false,
            take: None,
            counts_its_men_as: "",
            names_its_mens_catch: false,
            comes_for_her_one_in: 1,
        }
    }

    /// A vehicle's hunt on the lethal rung: it stops for her and lets `men` out, at least one.
    pub fn letting_out(men: i64) -> Self {
        debug_assert!(men > 0, "a vehicle's hunt lets at least one man out");
        let mut next = Self::pressing();
        next.rung = Rung::Hunts;
        next.lets_out = men;
        next
    }

    /// A man's hunt on the lethal rung: he pursues her as `chase` says, and his catch, `catches`, ends the day.
    pub fn pursuing(chase: &PursuitSpec, catches: &LethalSpec) -> Self {
        debug_assert!(
            catches.ends_the_day(),
            "a man's hunt on the lethal rung ends the day"
        );
        Self {
            rung: Rung::Hunts,
            lets_out: 0,
            pursuit: Some(chase.clone()),
            catch: catches.clone(),
            keeps_his_least_gap: false,
            its_man_warns_by_his_hand_alone: false,
            take: None,
            counts_its_men_as: "",
            names_its_mens_catch: false,
            comes_for_her_one_in: 1,
        }
    }

    /// The same hunt whose men get out no nearer her than their least gap.
    pub fn keeping_his_least_gap(&self) -> Self {
        let mut next = self.clone();
        next.keeps_his_least_gap = true;
        next
    }

    /// The same hunt whose man warns by his raised hand alone.
    pub fn warning_by_his_raised_hand_alone(&self) -> Self {
        let mut next = self.clone();
        next.its_man_warns_by_his_hand_alone = true;
        next
    }

    /// The same hunt whose men take a passer-by as `take` says, instead of coming for her.
    pub fn taking_a_passer_by(&self, take: &TakeSpec) -> Self {
        let mut next = self.clone();
        next.take = Some(take.clone());
        next
    }

    /// The same hunt whose men are counted under `name` (`EventDef::charges_counted_as()`).
    pub fn counting_its_men_as(&self, name: &'static str) -> Self {
        debug_assert!(
            !name.is_empty(),
            "a hunt that counts its men says under what name"
        );
        let mut next = self.clone();
        next.counts_its_men_as = name;
        next
    }

    /// The same hunt whose men's catch is named as the vehicle's.
    pub fn naming_its_mens_catch(&self) -> Self {
        let mut next = self.clone();
        next.names_its_mens_catch = true;
        next
    }

    /// The same hunt on one vehicle in `share`, the rest taking the row's cold copy's errand instead.
    pub fn one_in(&self, share: i64) -> Self {
        debug_assert!(share >= 1, "a hunt is on one vehicle in at least one");
        let mut next = self.clone();
        next.comes_for_her_one_in = share;
        next
    }

    /// Whether it is the patrol rung's hunt, which investigates and never hunts.
    pub fn presses(&self) -> bool {
        self.rung == Rung::Presses
    }

    /// Of how many vehicles one is on this hunt (`one_in()`): 1 when every vehicle is.
    pub fn comes_for_her_one_in(&self) -> i64 {
        self.comes_for_her_one_in
    }

    /// How many men the vehicle lets out once it stops for her, or 0 for a hunt that pursues.
    pub fn lets_out(&self) -> i64 {
        self.lets_out
    }

    /// How the hunting copy pursues her, or `None` for a vehicle that lets men out.
    pub fn pursuit(&self) -> Option<&PursuitSpec> {
        self.pursuit.as_ref()
    }

    /// Whether the hunting copy's own catch ends the day.
    pub fn ends_the_day(&self) -> bool {
        self.catch.ends_the_day()
    }

    /// The hunting copy's own catch: what its row holds in place of its cold row's, for a hunt that ends the
    /// day by it (`ends_the_day()`).
    pub fn catch(&self) -> &LethalSpec {
        &self.catch
    }

    /// Whether the men it lets out get out no nearer her than their least gap.
    pub fn keeps_his_least_gap(&self) -> bool {
        self.keeps_his_least_gap
    }

    /// Whether the man it lets out warns by his raised hand alone.
    pub fn warns_by_his_raised_hand_alone(&self) -> bool {
        self.its_man_warns_by_his_hand_alone
    }

    /// How the men it lets out take a passer-by, or `None` when they come for her.
    pub fn take(&self) -> Option<&TakeSpec> {
        self.take.as_ref()
    }

    /// What the counter calls the men it lets out, or "" when it calls them by their row.
    pub fn its_men_counted_as(&self) -> &'static str {
        self.counts_its_men_as
    }

    /// Whether a catch by the men it lets out is the vehicle's.
    pub fn names_its_mens_catch(&self) -> bool {
        self.names_its_mens_catch
    }
}
