//! What the list and the day's plans keep of one another: who is made and on what ground, what a plan remembers of an event
//! that left, what comes again, and what the events charge the baby.

use super::super::living::{age_when_warned, warned_to_come};
use super::{AroundTheEvents, EAST, StreamsBy, Street, dressed};
use base::{Vec2, tuning};
use facts::{EventId, EventPlan, PlanId, WorldMap};
use ports::{
    DaysPlans, EventWord, EventsAtHand, ExcitementSources, LiveEvents, SourceId, Spawn, Told,
};

const AT: Vec2 = Vec2::new(500.0, 48.0);
/// Farther from her than anything is heard, streamed or watched.
const FAR: Vec2 = Vec2::new(4000.0, 48.0);

impl Street {
    fn living_on<R>(
        &mut self,
        call: impl FnOnce(&mut super::super::Living, &mut AroundTheEvents<'_>) -> R,
    ) -> R {
        self.with(|manager, around| call(manager.living_mut(), around))
    }

    fn stream(&mut self, plan: PlanId, into_the_world: bool) -> Option<EventId> {
        self.living_on(|living, around| living.stream(&mut around.on(), plan, into_the_world))
    }

    fn of(&self, plan: PlanId) -> Option<EventId> {
        self.manager.living().of_plan(plan)
    }

    fn lay_solid(&mut self, id: &str, at: Vec2) -> PlanId {
        let plan = self.lay(id, at);
        self.living_on(|_, around| around.on().take_the_ground_of(plan));
        plan
    }

    fn shut_tiles(&self) -> Vec<base::Cell> {
        self.ground.obstructed_tiles().keys().copied().collect()
    }

    fn told_times(&self, told: &Told) -> usize {
        self.told.iter().filter(|one| *one == told).count()
    }

    /// A plan that comes again every ten seconds, the first after five, laid and found.
    fn comes_again(&mut self, at: Vec2, dress: fn(&mut EventPlan)) -> PlanId {
        let mut plan = EventPlan::as_it_stands(&self.row("dog_walker"), at, EAST);
        plan.come_again_every(10.0);
        plan.come_first_in(5.0);
        dress(&mut plan);
        let id = self.plans.add(plan);
        self.living_on(|living, around| living.find_what_repeats(&*around.plans));
        id
    }
}

#[test]
fn what_is_made_takes_its_ground_after_the_heaps_there_gave_way() {
    let mut street = Street::new(dressed::a_body_that_stands);
    let id = street.spawn("market_stall", AT);
    assert_eq!(street.ground.made_way, [AT]);
    let first = street.shut_tiles();
    assert!(!first.is_empty());
    // Moved, it gives that ground back and takes the new, the heaps there giving way again.
    let to = AT + EAST * 320.0;
    street.tell(id, EventWord::MoveTo(to));
    assert_eq!(street.ground.made_way, [AT, to]);
    let moved = street.shut_tiles();
    assert!(first.iter().all(|tile| !moved.contains(tile)), "{moved:?}");
    // The old ground is free before the heaps look for somewhere to go.
    assert_eq!(street.ground.held_at_each_way, [0, 0]);
    // The old writing is taken off before the new one, so no tile counts it twice.
    let counts = street.ground.obstructed_tiles().values();
    assert!(counts.copied().all(|owners| owners == 1));
    assert!(!street.shut_tiles().is_empty());
    street.tell(id, EventWord::TakeAway);
    street.step(0.1);
    assert!(street.shut_tiles().is_empty());
}

#[test]
fn a_scar_is_left_the_first_time_a_plan_is_in_the_world_and_never_again() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("burning_building", AT);
    for _ in 0..2 {
        street.stream(plan, true);
        street.stream(plan, false);
    }
    let scar = Told::ScarLeft("burnt_shell", AT);
    assert_eq!(street.told_times(&scar), 1);
    let one_shot = Told::OneShotSpent("burning_building");
    assert_eq!(street.told_times(&one_shot), 1);
    // A thing with no scar tells none.
    street.spawn("dog_walker", AT);
    let scars = |told: &&Told| matches!(told, Told::ScarLeft(..));
    assert_eq!(street.told.iter().filter(scars).count(), 1);
}

#[test]
fn what_comes_from_outside_the_walls_bangs_as_it_is_made() {
    let mut street = Street::new(dressed::nothing);
    let row = street.rows.explosion_outside().clone();
    street.spawn_row(&Spawn::at(&row, AT, EAST));
    assert_eq!(street.told_times(&Told::BangOutside), 1);
}

#[test]
fn a_rider_that_may_be_the_pelican_draws_from_the_bag_and_the_pelican_is_told() {
    let mut street = Street::new(dressed::nothing);
    for (id, draws) in [("dog_walker", 0), ("cyclist", 1)] {
        let row = street.row(id);
        street.living_on(|living, around| living.rolls_a_pelican(&mut around.on(), &row));
        assert_eq!(street.told_times(&Told::PelicanDrawn), draws);
    }
    let asked = Spawn {
        is_the_pelican: true,
        ..Spawn::at(&street.row("cyclist"), AT, EAST)
    };
    let id = street.spawn_row(&asked);
    assert_eq!(street.told_times(&Told::PelicanSpawned(id, "cyclist")), 1);
    let source = SourceId::Event(id);
    for _ in 0..2 {
        let mut told = Vec::new();
        street
            .manager
            .living_mut()
            .take_what_landed(source, 2.0, &mut told);
        street.told.append(&mut told);
    }
    let excited = Told::PelicanExcitedHer(id, "cyclist");
    assert_eq!(street.told_times(&excited), 1, "the first point alone");
}

#[test]
fn each_who_chases_has_a_way_of_its_own_to_her_for_as_long_as_it_lives() {
    let mut street = Street::new(dressed::nothing);
    let chasers = [
        street.spawn("charging_dog", AT),
        street.spawn("charging_dog", AT),
    ];
    let walker = street.spawn("dog_walker", AT);
    let way_of = |street: &mut Street, id| {
        let at = |_: &mut _, way: &mut dyn ports::ChaseWays, _: &dyn LiveEvents| {
            std::ptr::from_mut(way).cast::<u8>() as usize
        };
        street.manager.living_mut().lend(id, at).expect("it lives")
    };
    let first = way_of(&mut street, chasers[0]);
    assert_ne!(first, way_of(&mut street, chasers[1]));
    assert_eq!(first, way_of(&mut street, chasers[0]));
    assert_ne!(first, way_of(&mut street, walker));
}

#[test]
fn a_plan_is_told_where_its_event_came_to_and_that_it_is_over() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", AT);
    let id = street.stream(plan, true).expect("it came");
    let to = AT + EAST * 64.0;
    street.tell(id, EventWord::MoveTo(to));
    let where_it_is = |street: &Street| {
        let today = street.plans.today(plan);
        today.where_it_stands_now(street.plans.plan(plan))
    };
    assert_eq!(where_it_is(&street), to);
    assert!(!street.plans.today(plan).its_event_is_gone());
    street.tell(id, EventWord::Retire);
    assert!(street.plans.today(plan).its_event_is_gone());
}

/// The stretch beyond the streaming's reach, and an event she may still be watching.
#[test]
fn what_she_may_still_be_watching_stays_however_far_the_streaming_reaches() {
    let mut street = Street::new(dressed::watched_from_far);
    street
        .manager
        .living_mut()
        .stream_by(StreamsBy::HowNearSheIs(100.0));
    let plan = street.lay("dog_walker", Vec2::new(100.0, 48.0));
    street.step(0.1);
    let sight = dressed::WATCHED_WITHIN;
    street.her_at(Vec2::new(99.0 + sight, 48.0));
    street.step(0.1);
    assert!(street.of(plan).is_some(), "she could be watching it");
    street.her_at(Vec2::new(101.0 + sight, 48.0));
    street.step(0.1);
    assert!(street.of(plan).is_none());
}

#[test]
fn a_plan_that_leaves_the_world_over_is_spent_and_gives_its_body_back() {
    for (dress, word, spent) in [
        (dressed::nothing as fn(&mut _), EventWord::Retire, true),
        (dressed::a_hut, EventWord::Retire, true),
        // The guard who walks away leaves the barrier, which comes back as the barrier alone.
        (
            dressed::a_barrier_whose_guard_left,
            EventWord::Retire,
            false,
        ),
        (dressed::nothing, EventWord::Silence, false),
    ] {
        let mut street = Street::new(dress);
        let plan = street.lay_solid("market_stall", AT);
        let id = street.stream(plan, true).expect("it came");
        street.tell(id, word);
        street.stream(plan, false);
        assert_eq!(street.plans.today(plan).is_spent(), spent);
        assert_eq!(street.shut_tiles().is_empty(), spent);
    }
}

#[test]
fn an_event_that_is_over_is_spent_and_its_plans_body_given_back() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay_solid("market_stall", AT);
    let id = street.stream(plan, true).expect("it came");
    street.tell(id, EventWord::TakeAway);
    street.step(0.5);
    assert!(street.shut_tiles().is_empty());
    let today = street.plans.today(plan);
    assert!(today.is_spent() && !today.is_in_the_world());
}

#[test]
fn a_mast_silenced_while_out_of_the_world_comes_in_silent() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", AT);
    street.plans.today_mut(plan).silence();
    let id = street.stream(plan, true).expect("it came");
    assert!(
        street
            .manager
            .living()
            .now(id)
            .expect("it lives")
            .is
            .silenced
    );
}

#[test]
fn what_is_brought_in_far_from_her_is_asked_after_and_goes_again() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", FAR);
    // The plans near her are picked before it is set off.
    street.step(0.1);
    street.living_on(|living, around| living.set_off(&mut around.on(), plan));
    assert!(street.of(plan).is_some());
    street.step(0.1);
    assert!(street.of(plan).is_none());
}

#[test]
fn a_plan_sets_off_once_and_only_while_it_may() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("dog_walker", AT);
    let spent = street.lay("dog_walker", AT);
    street.plans.today_mut(spent).spend();
    let row = street.row("dog_walker");
    let nowhere = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let may = |street: &Street, which| {
        let living = street.manager.living();
        living.may_set_off(&street.plans, which)
    };
    assert!(may(&street, plan));
    assert!(!may(&street, spent) && !may(&street, nowhere));
    for (which, goes) in [
        (plan, true),
        (plan, false),
        (spent, false),
        (nowhere, false),
    ] {
        let id = street.living_on(|living, around| living.set_off(&mut around.on(), which));
        assert_eq!(id.is_some(), goes);
    }
    assert!(!may(&street, plan), "it is in the world");
}

/// The last night's explosions go off once: she is still near the place as the event goes, and no badge may come up for
/// it again.
#[test]
fn what_went_off_and_is_over_may_not_set_off_again() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("finale_explosion", AT);
    let id = street.living_on(|living, around| living.set_off(&mut around.on(), plan));
    street.tell(id.expect("it came"), EventWord::TakeAway);
    street.step(0.1);
    assert!(street.of(plan).is_none());
    assert!(!street.manager.living().may_set_off(&street.plans, plan));
}

#[test]
fn what_a_place_sets_off_comes_with_its_warning_behind_it() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("finale_explosion", AT);
    let id = street.living_on(|living, around| living.set_off(&mut around.on(), plan));
    let now = street.manager.living().now(id.expect("it came"));
    let spent = age_when_warned(&street.row("finale_explosion"));
    assert!(spent > 0.0);
    assert_eq!(now.expect("it lives").age, spent);
}

/// The ground was found out of her sight for both, and by the next step she may have walked on.
#[test]
fn what_a_place_sets_off_leaves_what_it_leaves_behind_in_the_same_step() {
    let mut street = Street::new(dressed::the_first_of_all_leaves_one);
    let plan = street.lay("dog_walker", AT);
    street.living_on(|living, around| living.set_off(&mut around.on(), plan));
    assert_eq!(LiveEvents::ids(street.manager.living()).len(), 2);
}

#[test]
fn a_body_is_moved_with_its_plan() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay_solid("market_stall", AT);
    let before = street.shut_tiles();
    let sited = EventPlan::as_it_stands(&street.row("market_stall"), AT + EAST * 640.0, EAST);
    street.plans.stand_where(plan, &sited);
    street.living_on(|living, around| living.move_the_body(&mut around.on(), plan));
    let after = street.shut_tiles();
    assert!(!after.is_empty() && before.iter().all(|tile| !after.contains(tile)));
}

#[test]
fn a_section_is_swapped_in_one_step_and_the_new_one_stays() {
    let mut street = Street::new(dressed::nothing);
    let old = street.lay_solid("market_stall", AT);
    street.stream(old, true);
    let new = street.lay("market_stall", FAR);
    let id = street.living_on(|living, around| living.swap_section(&mut around.on(), &[old], new));
    assert_eq!(id, street.of(new));
    assert!(street.of(old).is_none() && street.plans.today(old).is_spent());
    assert!(street.shut_tiles().is_empty(), "the old one's ground");
    for _ in 0..3 {
        street.step(0.1);
    }
    assert_eq!(street.of(new), id, "far from her, and kept");
}

#[test]
fn what_comes_again_comes_on_its_own_clock_and_rests_between() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.comes_again(AT, |plan| plan.arrive_aged(2.0));
    street.step(4.5);
    assert!(street.of(plan).is_none());
    street.step(0.6);
    let first = street.of(plan).expect("five seconds have gone");
    street.tell(first, EventWord::Retire);
    street.step(0.1);
    assert!(street.of(plan).is_none(), "its run is over as it sets off");
    assert!(!street.plans.today(plan).is_spent());
    assert_eq!(street.plans.today(plan).saved().age(), 2.0);
    street.tell(first, EventWord::TakeAway);
    street.step(9.0);
    assert!(street.of(plan).is_none());
    street.step(1.0);
    let second = street.of(plan).expect("ten seconds after the first");
    // Two seconds into its life as it comes, and the step it takes then.
    assert_eq!(
        street.manager.living().now(second).expect("it lives").age,
        3.0
    );
}

#[test]
fn what_is_spent_comes_no_more() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.comes_again(AT, |_| {});
    street.plans.today_mut(plan).spend();
    street.step(6.0);
    assert!(street.of(plan).is_none());
}

#[test]
fn what_a_place_sets_off_has_no_clock() {
    let mut street = Street::new(dressed::nothing);
    let row = {
        let mut rows = street.rows.all().iter();
        let row = rows.find(|row| row.is_set_off_by_a_place());
        row.expect("a row of the catalogue").clone()
    };
    let mut plan = EventPlan::new(&row, AT, &[]);
    plan.come_again_every(10.0);
    let plan = street.plans.add(plan);
    street.living_on(|living, around| {
        living.find_what_repeats(&*around.plans);
        living.stream_around(FAR, &mut around.on());
    });
    street.she_is_here = false;
    street.step(30.0);
    assert!(street.of(plan).is_none());
}

/// The explosion on the stairs: it comes where she is, waits for her to leave the ground it stays off, and bangs with
/// nobody there.
#[test]
fn what_comes_where_she_stands_waits_off_its_ground_and_bangs_with_nobody_there() {
    let off = base::Rect::at(Vec2::new(0.0, 0.0), Vec2::new(100.0, 100.0));
    let lay = |street: &mut Street| {
        let row = street.rows.explosion_outside().clone();
        let mut plan = EventPlan::as_it_stands(&row, FAR, EAST);
        plan.come_again_every(10.0);
        plan.come_first_in(1.0);
        plan.come_where_she_stands();
        plan.stay_off(
            base::Rect::at(Vec2::new(0.0, 0.0), Vec2::new(100.0, 100.0)),
            2.0,
        );
        let plan = street.plans.add(plan);
        street.living_on(|living, around| living.find_what_repeats(&*around.plans));
        plan
    };
    let mut street = Street::new(dressed::nothing);
    let plan = lay(&mut street);
    assert!(off.has_point(street.her.place));
    street.step(1.5);
    assert!(street.of(plan).is_none(), "she stands where it stays off");
    let her = Vec2::new(300.0, 48.0);
    street.her_at(her);
    street.step(1.5);
    assert!(street.of(plan).is_none(), "two seconds after she left");
    street.step(1.0);
    street.step(0.1);
    assert!(street.of(plan).is_some());
    assert_eq!(street.plans.plan(plan).placed_at(), her);

    // With nobody in the city its bang goes off and nothing stands.
    let mut street = Street::new(dressed::nothing);
    let plan = lay(&mut street);
    street.she_is_here = false;
    street.step(1.5);
    assert!(street.of(plan).is_none());
    assert_eq!(street.told_times(&Told::BangOutside), 1);
}

/// A later one that falls due while she stands off its ground is left out, the next coming at its own time.
#[test]
fn a_later_one_that_falls_due_on_that_ground_is_left_out() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.comes_again(AT, |plan| {
        plan.come_where_she_stands();
        plan.stay_off(
            base::Rect::at(Vec2::new(0.0, 0.0), Vec2::new(100.0, 100.0)),
            0.0,
        );
    });
    street
        .plans
        .today_mut(plan)
        .enter_the_world(facts::Standing {
            at: AT,
            facing: EAST,
        });
    street.step(6.0);
    street.her_at(Vec2::new(300.0, 48.0));
    street.step(1.0);
    assert!(street.of(plan).is_none(), "that one is gone by");
    street.step(9.0);
    assert!(street.of(plan).is_some());
}

#[test]
fn the_last_one_goes_so_a_fresh_one_may_start_unless_she_could_be_watching() {
    let mut street = Street::new(dressed::watched_from_far);
    let plan = street.lay_solid("market_stall", AT);
    street.stream(plan, true);
    let sight = dressed::WATCHED_WITHIN;
    let let_go = |street: &mut Street, her: Vec2| {
        street.living_on(|living, around| {
            living.let_go_of_the_last(&mut around.on(), plan, her);
        });
    };
    let_go(&mut street, AT + EAST * (sight - 1.0));
    assert!(street.of(plan).is_some());
    let_go(&mut street, AT + EAST * (sight + 1.0));
    assert!(street.of(plan).is_none() && LiveEvents::ids(street.manager.living()).is_empty());
    assert!(!street.plans.today(plan).is_spent());
    assert!(street.shut_tiles().is_empty());
    let outlasted = |told: &&Told| matches!(told, Told::PursuitEnded { .. });
    assert_eq!(street.told.iter().filter(outlasted).count(), 1);
}

#[test]
fn a_day_that_ends_leaves_every_plan_out_of_the_world_and_every_clock_at_nothing() {
    let mut street = Street::new(dressed::nothing);
    let repeats = street.comes_again(FAR, |_| {});
    let plan = street.lay("dog_walker", AT);
    street.step(2.5);
    assert!(street.plans.today(plan).is_in_the_world());
    street.with(|manager, around| manager.clear(&mut around.on()));
    assert!(!street.plans.today(plan).is_in_the_world());
    assert_eq!(street.of(plan), None);
    // What came again is found no more, and the masts' clock begins anew.
    street.plans.today_mut(plan).spend();
    let row = street.rows.mast().expect("a row of the catalogue");
    let mut mast = EventPlan::as_it_stands(&row, AT, EAST);
    mast.stand_as_a_mast("mast");
    let mast = street.plans.add(mast);
    street.step(1.0);
    assert_eq!(street.of(repeats), None);
    let id = street.of(mast).expect("it is near");
    assert_eq!(street.manager.living().now(id).expect("it lives").age, 2.0);
}

#[test]
fn one_who_was_warned_of_comes_as_old_as_its_warning_and_is_loudest_as_it_reaches_her() {
    let street = Street::new(dressed::nothing);
    let pulses = street.row("loose_dog").as_warned_first();
    let beat = pulses.pulses_every();
    let flight = base::offscreen::min_boundary() / (pulses.speed() + tuning::WALK_SPEED);
    let age = age_when_warned(&pulses);
    let spent = pulses.telegraphs_for();
    assert!(age >= spent - beat * 0.001 && age < spent + beat);
    let into_its_beat = (age + flight) % beat;
    assert!((into_its_beat - beat * 0.5).abs() < 1e-9, "{into_its_beat}");
    let still = street.row("charging_dog");
    assert_eq!(age_when_warned(&still), still.telegraphs_for());
    let way = vec![AT, AT + EAST * 100.0];
    let asked = warned_to_come(&pulses, way.clone(), &street.ground);
    assert!(asked.was_warned);
    assert_eq!((asked.at, asked.aged), (AT, age));
    // One who waits before he charges gives his notice where she sees him.
    let waits = {
        let mut rows = street.rows.all().iter();
        let row = rows
            .find(|row| row.pursues() && !row.starts_by(rows::pursuit_spec::Start::ArrivesChasing));
        row.expect("a row of the catalogue")
    };
    assert_eq!(warned_to_come(waits, way, &street.ground).aged, 0.0);
}

#[test]
fn inside_a_hut_nothing_but_its_toll_charges_her() {
    let mut street = Street::new(dressed::a_hut_that_gives);
    let hut = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let at = Vec2::new(280.0, 48.0);
    let both = street.manager.living().sources_at(&street.ground, at);
    assert_eq!(both.len(), 2);
    street.tell(hut, EventWord::StartTheChat);
    let alone = street.manager.living().sources_at(&street.ground, at);
    assert_eq!(alone, [(SourceId::Event(hut), 10.0)]);
    assert!(street.manager.living().holds_her_alone(at));
    let outside = Vec2::new(200.0, 48.0);
    assert!(!street.manager.living().holds_her_alone(outside));
    assert_eq!(
        street
            .manager
            .living()
            .sources_at(&street.ground, outside)
            .len(),
        2
    );
}

#[test]
fn what_gives_nothing_is_no_source_at_a_place() {
    let mut street = Street::new(dressed::nothing);
    street.spawn("dog_walker", AT);
    assert!(
        street
            .manager
            .living()
            .sources_at(&street.ground, AT)
            .is_empty()
    );
    assert_eq!(street.manager.living().sources().len(), 1);
}

/// What others read of a source is the event's own answer, and nothing for one that is outranked.
#[test]
fn a_source_answers_for_its_event() {
    let mut street = Street::new(dressed::barriers_that_give_their_place);
    let weak = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let strong = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    let lone = street.spawn("dog_walker", Vec2::new(100.0, 48.0));
    street.step(0.1);
    let living = street.manager.living();
    let (ground, her) = (&street.ground, &street.her);
    let source = SourceId::Event(lone);
    let row = living.row_of(source).expect("it is an event");
    assert_eq!(row.id(), "dog_walker");
    let event = living.live.get(lone).expect("it lives");
    let expected = ports::expected_impact(&**event, her.place, None, ground);
    assert_eq!(
        living.expected_impact(source, ground, her.place, None),
        expected
    );
    let will_give = |id| {
        let mut series = vec![0.0; 8];
        living.add_what_it_will_give(SourceId::Event(id), ground, her, &mut series);
        series
    };
    let mut own = vec![0.0; 8];
    ports::add_what_it_will_give(&**event, her, ground, &mut own);
    assert_ne!(own, vec![0.0; 8]);
    assert_eq!(will_give(lone), own);
    assert_eq!(will_give(weak), vec![0.0; 8]);
    assert_ne!(will_give(strong), vec![0.0; 8]);
}

#[test]
fn a_source_says_what_landed_of_it_and_whether_it_will_strike() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let id = street.spawn("dog_walker", AT);
    let source = SourceId::Event(id);
    let mut told = Vec::new();
    street
        .manager
        .living_mut()
        .take_what_landed(source, 3.0, &mut told);
    let living = street.manager.living();
    assert_eq!(ExcitementSources::landed(living, source).ever, 3.0);
    assert!(living.will_be_lethal(source, &street.ground, &street.her));
}

/// A plan that is moved near her comes, though it was not among those near her before.
#[test]
fn a_plan_moved_near_her_is_looked_at_again() {
    let mut street = Street::new(dressed::nothing);
    let plan = street.lay("market_stall", FAR);
    street.step(0.1);
    let sited = EventPlan::as_it_stands(&street.row("market_stall"), AT, EAST);
    street.plans.stand_where(plan, &sited);
    street.living_on(|living, around| living.move_the_body(&mut around.on(), plan));
    street.step(0.1);
    assert!(street.of(plan).is_some());
}

#[test]
fn what_is_left_behind_faces_east_whichever_way_the_one_before_it_faced() {
    let mut street = Street::new(dressed::the_first_of_all_leaves_one);
    let row = street.row("dog_walker");
    let first = street.spawn_row(&Spawn::at(&row, AT, EAST * -1.0));
    street.step(0.1);
    let living = street.manager.living();
    let ids = LiveEvents::ids(living);
    assert_eq!((ids.len(), ids[0]), (2, first));
    assert_eq!(living.now(ids[1]).expect("it lives").facing, EAST);
}

/// A step runs past the time the next one is due, and the clock keeps what it ran over.
#[test]
fn the_clock_of_what_comes_again_keeps_what_a_step_ran_over() {
    let mut street = Street::new(dressed::nothing);
    // Due at 5 s and every ten after.
    let plan = street.comes_again(AT, |_| {});
    street.step(5.9);
    let first = street.of(plan).expect("it was due");
    street.tell(first, EventWord::TakeAway);
    street.step(9.0);
    assert!(street.of(plan).is_none(), "14.9 s");
    street.step(0.2);
    assert!(street.of(plan).is_some(), "15.1 s");
}

/// He is seen when eight tenths of him are in the picture, not at his first pixel.
#[test]
fn a_pelican_is_sighted_once_eight_tenths_of_him_are_in_the_picture() {
    let mut street = Street::new(dressed::draws_a_square);
    let asked = Spawn {
        is_the_pelican: true,
        ..Spawn::at(&street.row("cyclist"), AT, EAST)
    };
    let id = street.spawn_row(&asked);
    let sighted = Told::PelicanSighted(id, "cyclist");
    // His 16 px square begins 8 px west of his place.
    let picture =
        |px: f64| base::Rect::at(Vec2::new(AT.x() - 108.0 + px, 0.0), Vec2::new(100.0, 100.0));
    street.view.picture = picture(12.0);
    street.step(0.1);
    assert_eq!(street.told_times(&sighted), 0, "three quarters");
    street.view.picture = picture(14.0);
    street.step(0.1);
    street.step(0.1);
    assert_eq!(street.told_times(&sighted), 1, "seven eighths, told once");
}
