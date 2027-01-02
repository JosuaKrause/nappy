//! The live events of the day and who sends them to her, with everything they ask of the others, which is why they are
//! joined here: the manager names no other part, and what it is lent for a call is made of the city, the day, the crowd,
//! the ways and the judge of places.
//!
//! What a step hands them is `the_event_manager::AroundTheEvents`. **What the resistance's story puts in the street beside
//! its tasks is one of who sends**: the neighbor who leaves for work, the raid, the market, the column. The tasks
//! come behind them in the same part of a step, and the warnings of both are answered for by one owner
//! ([`resistance::ResistanceWarnings`]). The cordon of day 12's park steps inside the happenings' part ([`CordonedPark`]).

use crate::chalk_marks::MarksNow;
use crate::cordon::CordonedPark;
use crate::day::Day;
use crate::ground::GroundNow;
use crate::looks::EventLooks;
use crate::no_streets::NoStreets;
use crate::people::People;
use crate::tasks_ask::TasksAsk;
use crate::{City, Made};
use an_event::{EveryAbility, Kit, WayOn};
use base::{Cell, DrawKind, RunTrace, Vec2};
use dawn_draws::DawnDraws;
use dawn_phases::PartsOfADay;
use escape_building::Building;
use facts::{CityNow, DayStreets, EventId, Mover, RegionPlan, RunState, ThroughRoads};
use finding_the_way::{ChaseWay, Navigator, SpawnSiting, WayPastHer};
use paint::{DrawList, HaloNow, Pictures, trace_halo};
use park_people::ParkPeople;
use picture_tables::PlacementPictures;
use ports::{
    AllThatLands, AroundHer, CameraWay, DawnsDraw, DayReach, FrontOrder, GroundForRows, HerOrder,
    HoldsGround, JudgeAsk, LiveEvents as _, MakesTheDraw, MakesTheRules, PlaceBook, PlaceJudge,
    RulesAsk, SendAsk, SendsToHer, Sent, SourceId, Told, WorkClock,
};
use resistance::{
    BesideHer, ForTheTask, ResistanceHappenings, ResistanceTasks, ResistanceWarnings,
};
use rows::{EventCatalogue, RunConfig};
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};
use the_event_manager::{
    AroundTheEvents, Director, EventManager, Living, PlannedBy, StreamsBy, WalkPlans,
};

/// How many units a piece of a dawn draws.
const FEW: u32 = 16;

/// The live events, the day's plans and what sends more of them to her.
pub struct Events {
    manager: EventManager,
    sender: Director,
    happenings: ResistanceHappenings,
    tasks: ResistanceTasks,
    plans: WalkPlans,
    book: Box<dyn PlaceBook>,
    ground_for_rows: Rc<dyn GroundForRows>,
    draw: Box<dyn DawnsDraw>,
    judge: Box<dyn PlaceJudge>,
    reach: Box<dyn DayReach>,
    looks: EventLooks,
    legs: WayOn,
    starts: SpawnSiting,
    clock: Rc<dyn WorkClock>,
    /// What the fronts and the cars are to do for what was laid since they were last told.
    fronts_do: Vec<FrontOrder>,
    cars_leave: Vec<Cell>,
    heaps_moved: bool,
    /// Whether she is sent what her walk is owed. Not in a staged scene, unless its file owes her route something.
    sends_on_her_way: bool,
    planned_by: PlannedBy,
    /// Her walk's plans are at hand and who sends more of them knows the day.
    has_begun: bool,
    /// The row the address forces, asked for before her walk begins.
    forced: Option<SendAsk>,
}

/// What of the rest a call of the events reads and what of it they change. Lent for that call.
pub(crate) struct AmongTheOthers<'a> {
    pub city: &'a mut City,
    /// The escape's building while she walks in it, the ground of everything then.
    pub building: Option<&'a mut Building>,
    pub day: &'a mut Day,
    pub run: &'a mut RunState,
    pub people: &'a mut People,
    pub made: &'a Made,
    /// Not while she waits behind the title or her door.
    pub is_she_here: &'a bool,
    pub lands: Option<&'a AllThatLands>,
    pub orders: &'a mut Vec<HerOrder>,
    pub told: &'a mut Vec<Told>,
    pub trace: &'a mut RunTrace,
}

/// Who brings events into the street, lent for one call: each is its own, so that one may ask another.
struct WhoSends<'a> {
    manager: &'a mut EventManager,
    sender: &'a mut Director,
    happenings: &'a mut ResistanceHappenings,
    tasks: &'a mut ResistanceTasks,
    folk: &'a mut ParkPeople,
    park: &'a mut CordonedPark,
    asks: &'a mut TasksAsk,
    districts: &'a RegionPlan,
}

impl WhoSends<'_> {
    /// Has the happenings do something among all the others. **What was drawn for her walk as the park was cleared is laid on
    /// it right behind**, since the cordon is lent nobody who sends things to her.
    fn happen(
        self,
        around: &mut AroundTheEvents<'_>,
        call: impl FnOnce(&mut ResistanceHappenings, &mut AroundHer<'_>, &mut BesideHer<'_>),
    ) {
        let (living, warnings) = self.manager.at_hand();
        let around = &mut around.around_her(living, warnings);
        let (cordon, park_ground) = self.park.lent();
        let mut beside = BesideHer {
            sender: self.sender,
            cordon,
            folk: self.folk,
            park_ground,
        };
        call(self.happenings, around, &mut beside);
        for plan in self.park.take_what_her_walk_is_owed() {
            self.sender.ask(SendAsk::OnHerWay(plan), around);
        }
    }

    /// Has the day's task do something among all the others. **What it drew for her walk on the way is laid on it right
    /// behind**: a crew drawn on the way to a task stands nowhere until who sends things to her is told of it.
    fn do_a_task(
        self,
        around: &mut AroundTheEvents<'_>,
        call: impl FnOnce(&mut ResistanceTasks, &mut AroundHer<'_>, &mut ForTheTask<'_>),
    ) {
        let (living, warnings) = self.manager.at_hand();
        let around = &mut around.around_her(living, warnings);
        let TasksAsk {
            confirms,
            neighbors_walks: [aside, over],
            sweeps: [[all, all_next], [one, one_next]],
        } = self.asks;
        let mut lent = ForTheTask {
            confirms,
            sender: self.sender,
            happenings: self.happenings,
            cordon: self.park.lent().0,
            neighbors_walks: [aside, over],
            districts: Some(self.districts),
            sweeps: [[all, all_next], [one, one_next]],
        };
        call(self.tasks, around, &mut lent);
        for plan in lent.confirms.take_what_her_walk_is_owed() {
            lent.sender.ask(SendAsk::OnHerWay(plan), around);
        }
        self.park.hand_over_the_ground();
    }
}

/// What every row laid while she walks takes its way and its facing from: a stream of the run's own that has the day in its
/// name, and none of the day's streams.
fn seed_of_the_siting(run: &RunState, day: i64) -> i64 {
    run.run_rng(&format!("siting:{day}")).seed()
}

/// The judge of what is laid while she walks: today's rules of the street over the calm she has not used and the doors,
/// asked for the first tile no rule refuses. Replaces `src/events/simulation/siting_maker.gd`.
pub(crate) fn judge_of_the_walk(
    city: CityNow<'_>,
    day: &Day,
    run: &RunState,
    ground: &Rc<dyn GroundForRows>,
    made: &Made,
) -> Box<dyn PlaceJudge> {
    let (plan, spec, streets) = (day.planned.plan(), &day.spec, &day.streets);
    let corridor = streets.walk().corridor();
    let rules = StreetRules::new(Rc::new(PlacementPictures::new(Rc::clone(&made.sizes))));
    let room = rules.room(
        city,
        &RulesAsk {
            corridor,
            leave_alone: &plan.calm().unused_ground(),
            doors: plan.doors(),
            notices_one_at_a_time: false,
            keeps_her_walk_open: None,
            keeps_the_main_road_open: !spec.seals_off_the_main_road(),
            fires: Some(streets.fires()),
            judges_what_is_drawn: true,
        },
    );
    let number = spec.day_number();
    let asked = JudgeAsk {
        day: number,
        corridor,
        seed: seed_of_the_siting(run, number),
        keeps_routes_on_the_run: true,
        ..JudgeAsk::default()
    };
    DawnDraws.judge(&asked, Rc::new(PlanBuilder), Rc::clone(ground), room)
}

fn way_on(city: CityNow<'_>, people: &People) -> WayOn {
    let roads = ThroughRoads::over(city, Mover::vehicle(0.0));
    WayOn::new(roads, Rc::new(Navigator), people.turns())
}

/// Draws the rim of what was put on `list` from line `from` on, if it is one of `glows`. It counts as a rim, and what comes
/// after it as `kind` again.
pub(crate) fn trace_its_rim(
    glows: &[(SourceId, HaloNow)],
    whose: SourceId,
    (from, kind): (usize, DrawKind),
    list: &mut DrawList,
) {
    let lit = (0..).zip(glows).find(|(_, (id, _))| *id == whose);
    if let Some((number, (_, glow))) = lit {
        list.count_as(DrawKind::Halos);
        trace_halo(*glow, number, from, list);
        list.count_as(kind);
    }
}

impl Events {
    /// The events of a planned day whose streets are sealed and whose ground nobody has laid a heap on yet. **Nothing round her
    /// is drawn or stands when this is through**: that is [`Events::draw_a_few_round_her`] until it has no more, then
    /// [`Events::stand_round_her`]. In the escape's building that is everything there is, since she comes on it by doors.
    ///
    /// **The escape's own plans write no body on the ground**: nobody walks there who would have to go round one.
    pub(crate) fn begin(
        parts: PartsOfADay,
        clock: Rc<dyn WorkClock>,
        among: &mut AmongTheOthers<'_>,
    ) -> Self {
        let (_, book, ground_for_rows, draw) = parts;
        let (rows, now) = (Rc::clone(&among.city.rows), among.city.now());
        let day = &*among.day;
        let plans = WalkPlans::of_the_dawn(day.planned.plan().plans());
        let is_indoors = among.building.is_some();
        let (judge, reach): (Box<dyn PlaceJudge>, Box<dyn DayReach>) = if is_indoors {
            (Box::new(NoStreets), Box::new(NoStreets))
        } else {
            (
                judge_of_the_walk(now, day, among.run, &ground_for_rows, among.made),
                DawnDraws.reach(now, &plans.plans().iter().collect::<Vec<_>>()),
            )
        };
        let planned_by = if day.planned.plan().belongs_to_a_day() {
            PlannedBy::Dawn
        } else {
            PlannedBy::TheEscape
        };
        let kit = Kit::new(Rc::clone(&among.made.sizes), Box::new(EveryAbility));
        let mut events = Self {
            manager: EventManager::new(
                Box::new(kit),
                || Box::new(ChaseWay::new()),
                rows.charger_timing().warning(),
                rows.door_guard(),
            ),
            sender: Director::default(),
            happenings: ResistanceHappenings::new(),
            tasks: ResistanceTasks::new().with_mark_guards_within(among.made.mark_guards_within),
            plans,
            book,
            ground_for_rows,
            draw,
            judge,
            reach,
            looks: EventLooks::of(&day.spec, &among.made.sizes),
            legs: way_on(now, among.people),
            starts: SpawnSiting::new(day.streets.siting_region().clone()),
            clock,
            fronts_do: Vec::new(),
            cars_leave: Vec::new(),
            heaps_moved: false,
            sends_on_her_way: true,
            planned_by,
            has_begun: false,
            forced: None,
        };
        if is_indoors {
            events.manager.living_mut().stream_by(StreamsBy::AllAtOnce);
        }
        if planned_by == PlannedBy::Dawn {
            events.lent(among, |WhoSends { manager, .. }, around| {
                manager.living().write_the_bodies(&mut around.on());
            });
            // Made once the dawn's bodies are down, so that no through road leads into one.
            events.legs = way_on(among.city.now(), among.people);
        }
        events
    }

    /// What the address tries of the day's events: one row sent to her every so many seconds, and every rider the pelican.
    pub(crate) fn try_out(
        &mut self,
        config: &RunConfig,
        rows: &EventCatalogue,
        trace: &mut RunTrace,
    ) {
        if config.draws_cyclists_as_the_pelican() {
            self.manager.living_mut().draw_every_rider_as_the_pelican();
        }
        let name = config.forced_row();
        if name.is_empty() {
            return;
        }
        match rows.by_id(name) {
            Some(row) => self.forced = Some(SendAsk::Force(row, config.forced_interval())),
            None => trace.note(
                "plan",
                format!("--force names no event in the catalogue: '{name}'"),
            ),
        }
    }

    /// The next few of the units that stand round her as the day begins, for a piece of the dawn, behind a first piece in which her
    /// walk begins. Answers whether more are to come.
    pub(crate) fn draw_a_few_round_her(&mut self, among: &mut AmongTheOthers<'_>) -> bool {
        if !self.has_begun {
            self.has_begun = true;
            let (spec, forced) = (among.day.spec.clone(), self.forced.take());
            let planned_by = self.planned_by;
            self.lent(
                among,
                |WhoSends {
                     manager, sender, ..
                 },
                 around| {
                    if let Some(row) = forced {
                        let (living, warnings) = manager.at_hand();
                        sender.ask(row, &mut around.around_her(living, warnings));
                    }
                    manager.begin_the_walk(&spec, planned_by, sender, around);
                },
            );
            return true;
        }
        self.draw_a_few(self.living().stream_radius(), among)
    }

    /// What is planned round her stands in the street, once all of it is drawn.
    pub(crate) fn stand_round_her(&mut self, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |WhoSends { manager, .. }, around| {
            manager.stand_what_is_round_her(around);
        });
        // Yesterday's cars are gone and today's not there yet.
        self.cars_leave.clear();
    }

    /// Draws the next [`FEW`] of the units within `reach` of her, **in the order one ask for all of them draws them in**. Answers
    /// whether there were any.
    fn draw_a_few(&mut self, reach: f64, among: &mut AmongTheOthers<'_>) -> bool {
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                let asked = SendAsk::AFewOfTheGroundRound(around.her.place, reach, FEW);
                let (living, warnings) = manager.at_hand();
                let sent = sender.ask(asked, &mut around.around_her(living, warnings));
                sent != Sent::Nothing
            },
        )
    }

    /// The next few of the units twice as far ahead of her start as they are drawn while she walks, so that none is drawn in her
    /// first steps, once the heaps lie. Answers whether more are to come; [`Events::stand_round_her`] is what follows the last.
    pub(crate) fn draw_a_few_round_her_start(&mut self, among: &mut AmongTheOthers<'_>) -> bool {
        let reach = self.living().stream_radius() + self.draw.draw_ahead() * 2.0;
        self.draw_a_few(reach, among)
    }

    /// While nobody walks the events do not stream round her, and what stood in the street at dawn would play out and leave it
    /// empty: they are brought in round `at` by themselves. Nothing that is owed ahead of her is placed.
    pub(crate) fn stock_the_street(&mut self, at: Vec2, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |WhoSends { manager, .. }, around| {
            manager.living_mut().stream_around(at, &mut around.on());
        });
    }

    /// What the resistance's story puts in the street this morning, once the heaps lie and before the ground round her start is
    /// drawn: her neighbor sets off for work, and the raid is planned.
    pub(crate) fn the_happenings_begin(&mut self, among: &mut AmongTheOthers<'_>) {
        let day = among.day.spec.day_number();
        self.lent(among, |who, around| {
            who.happen(around, |happenings, around, beside| {
                happenings.begin_day(day, true, around, beside);
            });
        });
    }

    /// The day's mark is chalked and guarded, behind the happenings.
    pub(crate) fn the_tasks_begin(&mut self, among: &mut AmongTheOthers<'_>) {
        let day = among.day.spec.day_number();
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, lent| {
                tasks.begin_day(day, around, lent.confirms);
            });
        });
    }

    /// [`ports::StepPart::Resistance`].
    pub(crate) fn happen(&mut self, delta: f64, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |who, around| {
            who.happen(around, |happenings, around, beside| {
                happenings.step(delta, around, beside);
            });
        });
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, lent| {
                tasks.step(delta, around, lent);
            });
        });
    }

    /// [`ports::StepPart::Contact`]: whether she touches the place of the day's task, from where she is now.
    pub(crate) fn touch(&mut self, delta: f64, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, _| tasks.touch(delta, around));
        });
    }

    /// [`ports::StepPart::TaskDone`]: what she touched there is done.
    pub(crate) fn carry_out_the_touch(&mut self, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, lent| {
                tasks.carry_out_the_touch(around, lent);
            });
        });
    }

    /// She crossed a door of the districts, which is the task of day 9 where it is that door.
    fn cross_a_door(
        &mut self,
        (at, axis, inspected): (Vec2, Vec2, bool),
        among: &mut AmongTheOthers<'_>,
    ) {
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, lent| {
                tasks.crossed_a_door(at, axis, inspected, around);
                tasks.carry_out_the_touch(around, lent);
            });
        });
    }

    /// Where today's chalk mark waits to be found, for the thought about it.
    pub(crate) fn mark_on_offer(&self) -> Option<Vec2> {
        self.tasks.mark_on_offer()
    }

    /// Where the day's marks stand for their pictures.
    pub(crate) fn marks(&self) -> MarksNow {
        MarksNow {
            on_offer: self.tasks.mark_on_offer(),
            pulsed: self.tasks.pulsed_for(),
            read: self.tasks.read_mark(),
        }
    }

    /// Where the red arrow ends.
    pub fn arrow_points_at(&self) -> Option<Vec2> {
        self.tasks.arrow_points_at(self.living())
    }

    /// The day's step of the resistance.
    pub fn tasks(&self) -> &ResistanceTasks {
        &self.tasks
    }

    /// Somebody outside the day's plan comes.
    #[cfg(test)]
    pub(crate) fn spawn(
        &mut self,
        asked: &ports::Spawn,
        among: &mut AmongTheOthers<'_>,
    ) -> EventId {
        use ports::EventsAtHand as _;
        self.lent(among, |WhoSends { manager, .. }, around| {
            manager.living_mut().spawn(&mut around.on(), asked)
        })
    }

    /// [`ports::StepPart::Events`].
    pub(crate) fn step(&mut self, delta: f64, among: &mut AmongTheOthers<'_>) {
        let told_before = among.told.len();
        self.lent(among, |who, around| {
            let WhoSends {
                manager,
                sender,
                happenings,
                tasks,
                ..
            } = who;
            let mut warnings = ResistanceWarnings { tasks, happenings };
            manager.step(delta, sender, &mut warnings, around);
        });
        let crossed = |told: &Told| match *told {
            Told::DoorCrossed { at, way, inspected } => Some((at, way, inspected)),
            _ => None,
        };
        let doors: Vec<_> = among.told[told_before..]
            .iter()
            .filter_map(crossed)
            .collect();
        for door in doors {
            self.cross_a_door(door, among);
        }
    }

    /// The crossing of the last night to a city without power: [`ports::StepPart::Blackout`].
    pub(crate) fn darken(&mut self, among: &mut AmongTheOthers<'_>) {
        let is_sabotaged = among.run.resistance().sabotage_went_through();
        let AmongTheOthers {
            city,
            day,
            people,
            told,
            ..
        } = among;
        let City {
            map,
            today,
            dressing,
            signals,
            blackout,
            ..
        } = &mut **city;
        let Some(blackout) = blackout else {
            return;
        };
        let others = people.lent_to_the_events();
        let mut ground = GroundNow {
            map,
            today,
            dressing,
            cars_leave: &mut self.cars_leave,
            heaps_moved: &mut self.heaps_moved,
        };
        let mut on = ports::GroundAndPlans {
            ground: &mut ground,
            ways: &Navigator,
            plans: &mut self.plans,
            moves: others.moves,
            gates: others.gates,
            told,
        };
        let her = day.her.now().place;
        let living = self.manager.living_mut();
        blackout.step(her, is_sabotaged, signals, living, &mut on);
    }

    /// The tiles a body was laid on since this was asked last, for the cars on them.
    pub(crate) fn take_the_ground_cars_leave(&mut self) -> Vec<Cell> {
        std::mem::take(&mut self.cars_leave)
    }

    /// What the fronts are to do since this was asked last.
    pub(crate) fn take_what_the_fronts_do(&mut self) -> Vec<FrontOrder> {
        std::mem::take(&mut self.fronts_do)
    }

    /// Whether a heap has given way since this was asked last.
    pub(crate) fn has_moved_a_heap(&mut self) -> bool {
        std::mem::take(&mut self.heaps_moved)
    }

    /// Everything that is over with the day: every charge that runs is cut short, every encounter still open is counted.
    pub(crate) fn end_the_day(&mut self, told: &mut Vec<Told>) {
        self.manager.end_the_charges_still_running(told);
        told.extend(self.sender.end_day());
    }

    /// The baby sleeps and she turns home: the way back is owed its patrols.
    pub(crate) fn owe_the_return(&mut self, among: &mut AmongTheOthers<'_>) {
        if !self.sends_on_her_way {
            return;
        }
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                let (living, warnings) = manager.at_hand();
                sender.ask(
                    SendAsk::OweTheReturn,
                    &mut around.around_her(living, warnings),
                );
            },
        );
    }

    /// A sheet she tore brings somebody after her.
    pub(crate) fn send_a_pursuer(&mut self, among: &mut AmongTheOthers<'_>) {
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                let (living, warnings) = manager.at_hand();
                sender.ask(SendAsk::APursuer, &mut around.around_her(living, warnings));
            },
        );
    }

    /// A fire her walk was owed and she never came by is lit where nobody is.
    pub(crate) fn light_what_she_never_met(&mut self, her: Vec2, among: &mut AmongTheOthers<'_>) {
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                let (living, warnings) = manager.at_hand();
                sender.ask(
                    SendAsk::WhatSheNeverMet(her),
                    &mut around.around_her(living, warnings),
                );
            },
        );
    }

    /// One live event alone, for the beat on what ended the day.
    pub(crate) fn draw_one(
        &self,
        id: EventId,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        if let Some(seen) = self.manager.living().seen(id) {
            self.looks.draw(seen, between, pictures, list);
        }
    }

    /// What the day has along `way` stands there for the camera of the opening shot, until [`Events::show_no_more`].
    pub(crate) fn show_along(
        &mut self,
        way: &[Vec2],
        camera: &dyn CameraWay,
        among: &mut AmongTheOthers<'_>,
    ) {
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                manager.show_along(way, camera, sender, around);
            },
        );
    }

    pub(crate) fn show_no_more(&mut self, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |WhoSends { manager, .. }, around| {
            manager.show_no_more(&mut around.on());
        });
    }

    /// Every live event `between` its last two steps, in the order they came: who stands before whom is the list's to say.
    /// Each that has one of `glows` gets its rim.
    pub(crate) fn draw(
        &self,
        between: f64,
        glows: &[(SourceId, HaloNow)],
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let living = self.manager.living();
        for id in living
            .ids()
            .iter()
            .chain(self.manager.figures_of_the_shot())
        {
            if let Some(seen) = living.seen(*id) {
                let from = list.drawn().len();
                self.looks.draw(seen, between, pictures, list);
                trace_its_rim(glows, SourceId::Event(*id), (from, DrawKind::Events), list);
            }
        }
    }

    #[cfg(test)]
    pub(crate) fn looks(&self) -> &EventLooks {
        &self.looks
    }

    pub fn living(&self) -> &Living {
        self.manager.living()
    }

    pub(crate) fn living_mut(&mut self) -> &mut Living {
        self.manager.living_mut()
    }

    pub fn manager(&self) -> &EventManager {
        &self.manager
    }

    /// How many things her walk is still owed.
    pub fn owed(&self) -> u32 {
        self.sender.owed()
    }

    /// The day's plans of now, dawn's first.
    pub fn plans(&self) -> &WalkPlans {
        &self.plans
    }

    /// As whoever lays a plan while she walks does it.
    #[cfg(test)]
    pub(crate) fn lay(&mut self, plan: facts::EventPlan, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |_, around| {
            around.on().lay(plan);
        });
    }

    /// The director sends this row once, after `after` seconds of her walk, and nothing else of its own: the word
    /// `force` ([`SendAsk::Force`]), with the day's beginning told to it once more, since it takes the word before a day,
    /// and the word once more with a wait that never ends.
    #[cfg(test)]
    pub(crate) fn send_once(
        &mut self,
        row: &Rc<rows::EventDef>,
        after: f64,
        among: &mut AmongTheOthers<'_>,
    ) {
        let spec = among.day.spec.clone();
        self.lent(
            among,
            |WhoSends {
                 manager, sender, ..
             },
             around| {
                let (living, warnings) = manager.at_hand();
                let mut lent = around.around_her(living, warnings);
                sender.ask(SendAsk::Force(Rc::clone(row), after), &mut lent);
                sender.begin_day(&spec, &mut lent);
                sender.ask(SendAsk::Force(Rc::clone(row), f64::MAX), &mut lent);
            },
        );
    }

    /// What the walk's judge offers of `row` on `tile`, in the place of the day that holds it.
    #[cfg(test)]
    pub(crate) fn offered_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<rows::EventDef>,
        tile: Cell,
    ) -> Option<facts::EventPlan> {
        let id = self.book.holding(tile, city.tile_at(tile))?;
        let location = self.book.get(id)?.clone();
        self.judge.prepare();
        self.judge.offer_on(city, row, &location, &[tile], &[])
    }

    /// How many units there are still to draw.
    #[cfg(test)]
    pub(crate) fn undrawn_within(&self, at: Vec2, reach: f64) -> usize {
        self.draw.undrawn_within(at, reach).len()
    }

    /// The legs of what drives and leaves.
    #[cfg(test)]
    pub(crate) fn legs(&self) -> &WayOn {
        &self.legs
    }

    /// Lends the manager and the sender all they ask for one call.
    fn lent<T>(
        &mut self,
        among: &mut AmongTheOthers<'_>,
        call: impl FnOnce(WhoSends<'_>, &mut AroundTheEvents<'_>) -> T,
    ) -> T {
        let AmongTheOthers {
            city,
            building,
            day,
            run,
            people,
            made,
            is_she_here,
            lands,
            orders,
            told,
            trace,
        } = among;
        let mut her = day.her.now().clone();
        let on_the_street = people.what_she_is_to_a_car(&her, city.now());
        let view = day.last_look();
        let camera = day.flow.way_of_the_shot(&her);
        let City {
            map,
            today,
            dressing,
            houses,
            signals,
            rows,
            blackout,
            park_people,
            tasks_ask,
            cordon,
            ..
        } = &mut **city;
        let placards = self.tasks.placards_point_at(self.manager.living());
        let blackout = blackout
            .as_ref()
            .expect("the city has its power since the day was planned");
        let lamps = blackout.lamps(day.left());
        let others = people.lent_to_the_events();
        let mut in_the_city = GroundNow {
            map,
            today,
            dressing,
            cars_leave: &mut self.cars_leave,
            heaps_moved: &mut self.heaps_moved,
        };
        let ground: &mut dyn HoldsGround = match building {
            Some(building) => &mut **building,
            None => &mut in_the_city,
        };
        let streets: &DayStreets = &day.streets;
        let mut around = AroundTheEvents {
            her: &mut her,
            she_is_here: is_she_here,
            sends_on_her_way: &self.sends_on_her_way,
            lets_her_out: &mut day.her,
            on_the_street: &on_the_street,
            baby: day.baby.now(),
            rows,
            sizes: &made.sizes,
            routes: streets.routes(),
            first_days_route: streets.tutorial(),
            fires: streets.fires(),
            run,
            view: &view,
            ways: &Navigator,
            starts: &self.starts,
            ground_for_rows: &*self.ground_for_rows,
            builds: &PlanBuilder,
            legs: &self.legs,
            turns: others.turns,
            past_her: &WayPastHer,
            fronts: &*houses,
            lamps: &lamps,
            placards_point_at: placards.as_ref(),
            lands: *lands,
            lights: signals,
            clock: &*self.clock,
            shot: camera.as_ref().map(|camera| camera as &dyn CameraWay),
            ground,
            plans: &mut self.plans,
            moves: others.moves,
            gates: others.gates,
            told,
            judge: &mut *self.judge,
            book: &mut *self.book,
            draw: &mut *self.draw,
            reach: &mut *self.reach,
            fronts_do: &mut self.fronts_do,
            passers_by: others.passers_by,
            huts: others.huts,
            orders,
            trace,
        };
        let who = WhoSends {
            manager: &mut self.manager,
            sender: &mut self.sender,
            happenings: &mut self.happenings,
            tasks: &mut self.tasks,
            folk: park_people,
            park: cordon,
            asks: tasks_ask,
            districts: streets.region_plan(),
        };
        call(who, &mut around)
    }
}

/// A clock that stands still, so that work done ahead never runs out of time and comes as far in every run: the proofs'.
#[derive(Clone, Copy, Debug, Default)]
pub struct StandsStill;

impl WorkClock for StandsStill {
    fn now(&self) -> i64 {
        0
    }
}

mod staged;
#[cfg(test)]
mod tests;
