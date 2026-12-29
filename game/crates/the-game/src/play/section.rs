//! The escape's two sections in the run: how one begins, its brief, what stands between the building and the city, how it is
//! settled and how the last night ends. Replaces what `src/main.gd` did of it.

use super::*;
use crate::day::Day;
use crate::escape::{day_in_the_building, day_in_the_city, section_of, seed_of_the_building};
use crate::evening::{epilogue, section_brief, section_over};
use crate::last_puffs::Blowing;
use base::{Color, DayResult};
use day_flow::Opening;
use facts::{DayEnd, Gates};
use picture_tables::{LookFamily, look_family};
use ports::EventPhase;
use saves_and_counts::Walk;
use screens::ExcitementHalo;

/// The section a game opens on: the address's word, else the run's own.
pub(super) fn first_section(config: &RunConfig, run: &RunState) -> Section {
    if !config.starts_in_the_escape() {
        section_of(run)
    } else if config.start_escape_at() == "city" {
        Section::City
    } else {
        Section::Building
    }
}

/// How this game came to the walk it opens on.
pub(super) fn opening_of(config: &RunConfig, section: Section, opens: Opens) -> Opening {
    match opens {
        _ if section == Section::None => Opening::Fresh,
        _ if config.starts_in_the_escape() => Opening::EscapeByFlag,
        Opens::AtTheTitle => Opening::EscapeResumed,
        Opens::AtHerDoor | Opens::AtItsBrief | Opens::OnHerWalk => Opening::EscapeHandedOver,
    }
}

/// A section begins, the first time or again: its world stands, everything in it is placed, she is put down with the baby
/// asleep on her arm, and the run knows where it is. `part` is where in the building the address has her begin, "" for her
/// own door.
pub(super) fn set_out_in(
    (section, part): (Section, &str),
    (city, people, indoors): (&mut City, &mut People, &mut Option<Indoors>),
    (config, made): (&RunConfig, &Made),
    (run, trace, told): (&mut RunState, &mut RunTrace, &mut Vec<Told>),
    clock: &Rc<dyn WorkClock>,
) -> (Day, Events) {
    run.facts_mut().set_escape_section(section as i64);
    let mut day = if section == Section::Building {
        let indoors = indoors.get_or_insert_with(|| {
            Indoors::new(config, made.pictures(), seed_of_the_building(run))
        });
        indoors.she_goes_in();
        let building = indoors.building();
        let at = building.start_in(part).unwrap_or_else(|| building.start());
        let mut day = day_in_the_building(city, building, (run, config), at);
        let camera = day.her.camera_mut();
        camera.stays_within(Some(building.camera_bounds()));
        day.her.carry_out(&[HerOrder::ResetAt(at, Vec2::UP)]);
        day
    } else {
        if let Some(indoors) = indoors {
            indoors.she_goes_out();
        }
        people.clear_for_the_day(Gates::default());
        day_in_the_city(city, run, config, made, trace)
    };
    let parts = day.planned.parts.take();
    let parts = parts.expect("the section was planned a line above");
    let mut orders = HerOrders::new();
    let mut among = AmongTheOthers {
        city: &mut *city,
        building: indoors.as_mut().and_then(Indoors::walked_mut),
        day: &mut day,
        run: &mut *run,
        people: &mut *people,
        made,
        is_she_here: &true,
        lands: None,
        orders: &mut orders,
        told: &mut *told,
        trace: &mut *trace,
    };
    let mut events = Events::begin(parts, Rc::clone(clock), &mut among);
    // All of it at once: she is behind the black of a door or a screen, and in the building the whole of it is round her.
    while events.draw_a_few_round_her(&mut among) {}
    events.stand_round_her(&mut among);
    if section != Section::Building {
        among
            .day
            .lay(among.city, among.run, made, events.plans().plans());
        // It is dark before its first picture, the one behind the brief.
        events.darken(&mut among);
        people_nobody(city, people, &day, run);
        if let Some(indoors) = indoors {
            indoors.the_city_stands();
        }
    }
    // The day is not told: she is on no way home, and only a baby that wakes and sleeps again puts her on one.
    day.baby.fall_asleep(told);
    (day, events)
}

/// The streets of the last night, on which nobody is out: whoever was there before is gone.
fn people_nobody(city: &mut City, people: &mut People, day: &Day, run: &RunState) {
    let mut draws = run.day_rng(run.day(), "crowd");
    let streets = Streets {
        city: CityNow {
            map: &city.map,
            today: &city.today,
        },
        lights: &mut city.signals,
    };
    let view = seen_from(day.her.camera().place());
    let begins = (day.her.now().place, &view);
    people.begin_the_day(
        streets,
        (&day.streets, &day.spec, false),
        begins,
        &mut draws,
    );
}

impl Play {
    /// She walks in the escape's building, and the city takes no part.
    pub(crate) fn is_indoors(&self) -> bool {
        self.indoors.as_ref().and_then(Indoors::walked).is_some()
    }

    /// Behind a section's brief, and behind the title over one, nothing moves: its clock runs from the moment she is the
    /// player's.
    pub(super) fn stands_still_behind_a_screen(&self) -> bool {
        self.day.spec.section_kind() != Section::None
            && matches!(self.flow.mode(), Mode::Title | Mode::Brief)
    }

    /// What goes on in the rest of the step a day ends in.
    pub(super) fn what_the_end_leaves_going(&self) -> Pause {
        if self.flow.mode() == Mode::Epilogue {
            Pause::SheAlone
        } else {
            Pause::Still
        }
    }

    /// The section's own words over the world she stands in. **The escape's one checkpoint is here**: a game that is closed
    /// comes back to this screen, at no cost.
    pub(super) fn open_the_sections_brief(&mut self) {
        self.is_at_the_title = false;
        self.flow.open_brief(&mut self.told);
        self.owe_a_save(Walk::Nothing);
        self.evening = Some(section_brief(&self.run, self.day.spec.title()));
    }

    /// Starts `section` in the game that runs, behind its brief: the city after the building, or a lost one again from its own
    /// start.
    pub(super) fn begin_the_section(&mut self, section: Section) {
        self.told.push(Told::DayStarted);
        let is_tried_again = self.day.spec.section_kind() == section;
        let (day, events) = set_out_in(
            (section, ""),
            (&mut self.city, &mut self.people, &mut self.indoors),
            (&self.config, &self.made),
            (&mut self.run, &mut self.trace, &mut self.told),
            &self.clock,
        );
        let covered = self.day.covered;
        (self.day, self.events) = (day, events);
        self.day.covered = covered;
        self.dawned_at = self.day.her.now().place;
        self.halo = ExcitementHalo::default();
        self.loss_behind = None;
        self.lands = None;
        self.orders.clear();
        self.log_the_walk_that_begins(is_tried_again);
        self.begin_to_think();
        self.begin_the_night_of_the_bombs();
        self.open_the_sections_brief();
    }

    /// The same bombs on every try: their light has one row of draws for the run.
    pub(super) fn begin_the_night_of_the_bombs(&mut self) {
        self.blast = BlastLight::default();
        if self.day.spec.section_kind() == Section::City {
            let mut draws = self.run.day_rng(self.run.day(), "finale-city-night");
            self.blast.start_the_night(draws.randi());
        }
    }

    /// What was told in this part of the step that lights the night: a bang outside the building's windows, and an explosion
    /// in the street, which shakes her view as well.
    pub(super) fn light_what_went_off(&mut self, told_before: usize) {
        let told = &self.told[told_before..];
        if self.is_indoors() {
            if let Some(indoors) = &mut self.indoors {
                indoors.hear(told);
            }
            return;
        }
        if self.day.spec.section_kind() != Section::City {
            return;
        }
        let her = self.day.her.now().place;
        for told in told {
            let Told::EventActivated(id, _) = told else {
                continue;
            };
            let Some(event) = self.events.living().now(*id) else {
                continue;
            };
            let shaken = self.blast.see_it_go_off(&event.row, event.place, Some(her));
            if let Some(share) = shaken {
                let order = HerOrder::ShakeTheView(share);
                self.day.her.carry_out(std::slice::from_ref(&order));
                self.carried_out.push(order);
            }
        }
    }

    /// Once a picture, unless the game is stopped, before it is drawn ([`ports::PicturePart::BuildingsDoors`]): a door under
    /// her takes her through, and the building's exit into the city. Answers whether another walk has begun behind it.
    pub fn go_through_the_doors(&mut self, delta: f64) -> bool {
        let is_stopped = self.pause() == Pause::Still;
        let Some(indoors) = self.indoors.as_mut().filter(|_| !is_stopped) else {
            return false;
        };
        let told_before = self.told.len();
        let her = self.day.her.now();
        let is_chased = self.events.living().is_chased(her);
        indoors.picture(delta, her.place, is_chased, &mut self.told);
        for at in told_before..self.told.len() {
            match self.told[at] {
                Told::CameThroughADoor { at, look, black } => {
                    let orders = [HerOrder::ResetAt(at, look), HerOrder::Detain(black)];
                    self.day.her.carry_out(&orders);
                }
                Told::ReachedTheExit => {
                    self.day.flow.reach_the_exit();
                    self.settle_the_day();
                    return true;
                }
                _ => {}
            }
        }
        false
    }

    /// A section has ended as a day does, and this is what its own rules make of it: a loss costs what they say and is tried
    /// again, the building leads into the city, and the city out of the game.
    pub(super) fn finish_the_section(&mut self, end: &DayEnd) {
        let spec = self.day.spec.clone();
        let is_won = end.outcome() == DayResult::Won;
        let next = spec.a_win_leads_into();
        self.told
            .push(match self.day.end().and_then(|over| over.exit) {
                _ if !is_won => Told::EscapeLost {
                    section: spec.section_kind() as u32,
                    result: end.outcome(),
                },
                Some(exit) => Told::EscapeOut(exit),
                None => Told::EscapeCityEntered,
            });
        // The escape the address asks for is no run's: getting out of it settles nothing.
        let mut is_over = false;
        if !is_won || self.flow.escape_from_a_run() {
            let (mut news, trace) = (Vec::new(), &mut self.trace);
            is_over = !self
                .run
                .finish_day(end.outcome(), Some(&spec), &mut news, trace);
            self.told.extend(news.into_iter().map(told_of));
        }
        if is_over {
            self.dues.push(Due::Clear);
        }
        if !is_won {
            self.flow.section_lost(is_over);
            if !is_over {
                self.owe_a_save(Walk::Nothing);
            }
            self.evening = Some(section_over(&self.run, end, spec.title()));
        } else if next == Section::None {
            self.flow.escape_won();
            self.evening = Some(epilogue(&self.run, end));
        } else {
            self.begin_the_section(next);
        }
    }

    /// Won at the tunnel or at the bridge she is led on by herself, into the dark or over the whole deck, and the last screen
    /// comes once she is in.
    pub(super) fn walk_her_out_of_the_city(&mut self) {
        if self.flow.mode() == Mode::Epilogue {
            let her = self.day.her.now().clone();
            self.day.flow.walk_into_the_way_out(&her, &mut self.orders);
            self.day.her.carry_out(&self.orders);
            self.carried_out.append(&mut self.orders);
        }
    }

    /// The picture of the building, in place of the city's: its rooms, she in the fire's light, and what happens there.
    pub(super) fn draw_the_building(&mut self, between: f64) -> &mut DrawList {
        let looks = self.view(between);
        let hers = drawn_at(self.moved.her, between);
        let of_the_events = drawn_at(self.moved.events, between);
        let mut glows = self.rims_now();
        let half = tuning::VIEW_HALF_EXTENT * (HER_ZOOM / looks.zoom);
        let view = Rect::at(looks.center - half, half * 2.0);
        let (list, day, made) = (&mut self.list, &self.day, &*self.made);
        let indoors = self.indoors.as_ref();
        let indoors = indoors.expect("the building is drawn for whoever walks in it");
        // A rim keeps its glow's own color under the light of a room, so that it is seen in a red stairwell too.
        let over = indoors.light();
        for (_, glow) in &mut glows {
            glow.color.r /= over.r;
            glow.color.g /= over.g;
            glow.color.b /= over.b;
        }
        list.begin(PictureNow {
            view,
            seconds: self.seconds,
            light: indoors.light(),
            daylight: 0.0,
            lamps: 0.0,
            is_powered: false,
        });
        list.show_carets(day.flow.loss_marks().is_none());
        list.count_as(DrawKind::Scenery);
        indoors.draw(&made.pictures, list);
        list.count_as(DrawKind::Player);
        if !self.is_at_the_title {
            let light = indoors.firelight_on(day.her.now().place);
            let alone = &mut self.cause;
            alone.begin(list.now());
            made.her.draw(day.her.seen(), hers, &made.pictures, alone);
            for drawn in alone.drawn() {
                // The fire lights her and not what hangs over her.
                if drawn.layer != Layer::Entities {
                    list.add(drawn.clone());
                    continue;
                }
                let tint = drawn.tint;
                let lit = Color {
                    r: tint.r * light.r,
                    g: tint.g * light.g,
                    b: tint.b * light.b,
                    a: tint.a,
                };
                list.add(drawn.clone().tinted(lit));
            }
        }
        list.count_as(DrawKind::Events);
        let from = list.drawn().len();
        self.events
            .draw(of_the_events, &glows, &made.pictures, list);
        self.cast = [0..0, from..list.drawn().len(), 0..0];
        list.count_as(DrawKind::Other);
        self.draw_the_end_of_the_day(view, [of_the_events, 1.0]);
        self.draw_the_black_of_a_door();
        &mut self.list
    }

    /// The vents of the basement that blow now, for what each leaves in the air once it has stopped.
    pub(super) fn watch_the_vents(&mut self, delta: f64) {
        let Some(indoors) = self.indoors.as_mut() else {
            return;
        };
        let living = self.events.living();
        let blowing = living.ids().iter().filter_map(|id| {
            let event = LiveEvents::seen(living, *id)?;
            let steams = look_family(event.row.look().picture()) == LookFamily::Steam;
            if !steams || event.phase == EventPhase::Gone {
                return None;
            }
            let mut plans = self.events.plans().plans().iter();
            let its = plans.find(|plan| {
                plan.row().id() == event.row.id() && plan.placed_at() == event.place
            })?;
            Some(Blowing {
                at: event.place,
                rests_for: its.rests_for(),
            })
        });
        indoors.watch_the_vents(delta, blowing.collect());
    }

    /// Over the world, and under all that lies on the glass for her: the meters, the controls, the edge's badges, and every
    /// screen, a section's brief among them.
    pub(super) fn draw_the_black_of_a_door(&mut self) {
        if let Some(indoors) = &self.indoors {
            let screen = Rect::new(0.0, 0.0, DESIGN_SIZE.x(), DESIGN_SIZE.y());
            indoors.draw_the_black(screen, &mut self.list);
        }
    }

    /// The sheets of all the building's rooms, none outside of it.
    pub(super) fn sheets_of_the_building(&mut self) -> Vec<SheetId> {
        if !self.is_indoors() {
            return Vec::new();
        }
        self.sheets_of_the_events()
    }
}
