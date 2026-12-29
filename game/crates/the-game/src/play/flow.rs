//! What stands before and behind her walk: the title over a city that lives, the morning at her door, how a day that ended
//! is settled, and the next one's dawn. Replaces what `src/main.gd` did between two walks.

use super::*;
use crate::day::{Laid, walked_ground};
use crate::evening::{brief, ending};
use crate::front::paper;
use ports::HeldGround;
use rows::day_spec::{Goal, Start};
use saves_and_counts::{TakenUp, Walk};
use screens::{ExcitementHalo, SummaryScreen};

/// Her own camera's zoom, from which the view closes in on what ended a day.
pub(super) const HER_ZOOM: f64 =
    base::screen::DESIGN_SIZE.x as f64 / (tuning::VIEW_HALF_EXTENT.x as f64 * 2.0);
/// How near her door she has to begin for a morning to bring her out of it.
const AT_HER_DOOR: f64 = 1.0;

impl Play {
    /// The title was left. Over a day that opens on a shot of the city it fades first, and stands until
    /// [`Play::advance_the_fade`] says that the picture is black; answers whether it does.
    pub fn leave_the_title(&mut self) -> bool {
        if self.opens_on_a_shot() {
            self.day.flow.fade_from_the_title();
            return true;
        }
        self.begin_the_morning(false);
        false
    }

    /// A picture later in the fade. True as it is black, when the title goes and the morning stands behind it.
    pub fn advance_the_fade(&mut self, delta: f64) -> bool {
        let is_black = self.day.flow.advance_the_fade(delta);
        if is_black {
            self.begin_the_morning(true);
        }
        is_black
    }

    /// Once a picture, from the title until the day is hers: the street round her door is kept stocked, since what happens
    /// streams round whoever walks and nobody does.
    pub fn stock_the_street(&mut self) {
        if self.flow.mode() == Mode::Title {
            let at = self.day.her.now().place;
            self.with_the_events(|events, among| events.stock_the_street(at, among));
        }
    }

    /// The title was left over a run that was saved: a screen says where it stands and what the load cost, and the day
    /// begins from there; or the run's ending, where the load spent its last nerve. The city lives on behind either.
    pub fn open_the_brief(&mut self, taken_up: TakenUp) {
        if self.run.header().ending() != base::Ending::None {
            self.flow.show_ending();
            self.evening = Some(ending(&self.run));
            return;
        }
        if self.day.spec.section_kind() != Section::None {
            self.open_the_sections_brief();
            return;
        }
        self.flow.open_brief(&mut self.told);
        self.evening = Some(brief(&self.run, taken_up));
    }

    /// The load has cost what the file does not say yet: the dawn is written, once it is made.
    pub fn owe_the_dawn(&mut self) {
        self.owe_a_save(Walk::Nothing);
    }

    pub(super) fn owe_a_save(&mut self, walk: Walk) {
        let run = Box::new(self.run.clone());
        self.dues.push(Due::Write(walk, run));
    }

    fn stands_at_her_door(&self) -> bool {
        let door = self.city.map.stepping_out_position();
        self.day.spec.start_point() == Start::Doorstep
            && self.day.her.now().place.distance_to(door) <= AT_HER_DOOR
    }

    pub(crate) fn opens_on_a_shot(&self) -> bool {
        self.day.spec.opens_on_a_shot()
            && self.stands_at_her_door()
            && self.day.streets.tutorial().is_some()
    }

    /// She waits inside and comes out as the door opens, where `shows_the_way` once the view has come back from the park;
    /// where she begins elsewhere she is the player's at once. **The park is shown behind the title alone**: whoever lost
    /// the first day and begins it again has seen it.
    pub(super) fn begin_the_morning(&mut self, shows_the_way: bool) {
        self.is_at_the_title = false;
        let mut news = Vec::new();
        if !self.stands_at_her_door() {
            self.day.flow.engage(&mut news);
            self.hear_the_scenes(news);
            return;
        }
        self.day.step_out = None;
        self.stands_aside = true;
        let map = &self.city.map;
        let (mut to, mut facing) = (map.stepping_out_position(), Vec2::DOWN);
        let lesson = self.day.streets.tutorial();
        if let Some(lesson) = lesson.filter(|_| self.day.spec.walks_the_tutorial()) {
            let doorstep = map.doorstep_world_position();
            to = Vec2::new(to.x(), doorstep.y());
            facing = lesson.facing_from(doorstep);
        }
        let line = lesson.map(|route| OpeningShot::line_for(route, map.lattice()));
        let walk = StepOut::wait_behind(
            self.city.houses.home_doorway(),
            to,
            facing,
            &mut self.orders,
        );
        self.carry_out_her_orders();
        let mut fronts = Vec::new();
        match line.filter(|_| shows_the_way) {
            Some(line) => {
                let picture = seen_from(to).shown;
                let her = self.day.her.now();
                self.day
                    .flow
                    .open_with_a_shot(walk, &line, to, picture, her, &mut news);
                self.show_the_way(&line);
            }
            None => {
                self.keep_the_crowd_off_her_doorstep();
                self.day.flow.open_the_door(walk, &mut fronts);
            }
        }
        self.tell_the_fronts(&fronts);
        self.hear_the_scenes(news);
    }

    /// What the day has on the way of the opening shot stands there, and its streets are peopled and driven, before the first
    /// picture: the events first, so that nobody is put on the ground they take.
    fn show_the_way(&mut self, line: &[Vec2]) {
        let Some(camera) = self.day.flow.way_of_the_shot(self.day.her.now()) else {
            return;
        };
        self.with_the_events(|events, among| events.show_along(line, &camera, among));
        self.keep_the_crowd_off_her_doorstep();
        self.with_the_people(|people, streets, looks_at| {
            people.go_along(streets, looks_at, &camera);
        });
    }

    /// Nobody walks where she comes out. Asked as a morning begins and not at dawn: behind the title they still cross it.
    fn keep_the_crowd_off_her_doorstep(&mut self) {
        self.day.hold_the_doorstep(&mut self.city);
    }

    /// Lends the people the streets and the middle of the picture.
    fn with_the_people(&mut self, call: impl FnOnce(&mut People, Streets<'_>, Vec2)) {
        let at = self.looks_at();
        let City {
            signals,
            map,
            today,
            ..
        } = &mut self.city;
        let streets = Streets {
            city: CityNow { map, today },
            lights: signals,
        };
        call(&mut self.people, streets, at);
    }

    fn carry_out_her_orders(&mut self) {
        self.day.her.carry_out(&self.orders);
        self.carried_out.append(&mut self.orders);
    }

    fn tell_the_fronts(&mut self, orders: &[ports::FrontOrder]) {
        if !orders.is_empty() {
            let City { houses, map, .. } = &mut self.city;
            houses.carry_out(orders, map, &self.run, &mut self.trace);
        }
    }

    /// Her street door shuts in the first picture in which nothing of her lies over it any more, and is drawn shut in it.
    pub(super) fn shut_the_door_behind_her(&mut self, between: f64) {
        let mut fronts = Vec::new();
        let doorway = self.city.houses.home_doorway();
        let (her, look) = (self.day.her.seen(), &self.made.her);
        let flow = &mut self.day.flow;
        flow.watch_the_door(her, between, look, doorway, &mut fronts);
        self.tell_the_fronts(&fronts);
    }

    /// A press while no screen stands: it cuts the shot to her door, and at her door she is out at once.
    pub fn press(&mut self) {
        let (mut fronts, mut news) = (Vec::new(), Vec::new());
        let her = self.day.her.now().clone();
        self.day
            .flow
            .press(&her, &mut self.orders, &mut fronts, &mut news);
        self.carry_out_her_orders();
        self.tell_the_fronts(&fronts);
        self.hear_the_scenes(news);
    }

    /// [`StepPart::LedByAScene`].
    pub(super) fn lead_her(&mut self, delta: f64) {
        let mut news = Vec::new();
        let ground = walked_ground(self.city.now(), &self.day.streets, &self.day.spec);
        let her = self.day.her.now().clone();
        let flow = &mut self.day.flow;
        let stand_at = flow.lead(
            delta,
            &her,
            ground,
            &mut self.orders,
            &mut self.told,
            &mut news,
        );
        if let Some(height) = stand_at {
            self.day.her.stand_level_with(height);
        }
        self.carry_out_her_orders();
        self.hear_the_scenes(news);
    }

    /// The flow's own share of [`StepPart::Scenes`].
    pub(super) fn run_the_scenes(&mut self, delta: f64) {
        let (mut fronts, mut news) = (Vec::new(), Vec::new());
        let her = self.day.her.now().clone();
        self.day
            .flow
            .scenes(delta, &her, &mut self.orders, &mut fronts, &mut news);
        self.carry_out_her_orders();
        self.tell_the_fronts(&fronts);
        self.hear_the_scenes(news);
    }

    fn hear_the_scenes(&mut self, news: Vec<SceneNews>) {
        for news in news {
            match news {
                SceneNews::HoldCarsOn(ground) => self.hold_new_cars(Some(ground)),
                SceneNews::LetCarsIn => self.people.let_new_cars_in(),
                SceneNews::ShotCutToHerDoor => {
                    self.with_the_events(Events::show_no_more);
                    self.with_the_people(People::cut_to);
                }
                SceneNews::ShotOver => {
                    self.with_the_events(Events::show_no_more);
                    self.with_the_people(People::let_go_of_the_shot);
                }
                SceneNews::DayBegins => {
                    self.stands_aside = false;
                    self.has_been_met = true;
                    self.flow.engage();
                    self.has_begun = true;
                    if let Some(walk) = Walk::of_the_walk_that_begins(&self.day.spec) {
                        self.owe_a_save(walk);
                    }
                    self.set_the_meters_asked_for();
                }
                // The page asks for the evening's screen itself ([`Play::evening`]).
                SceneNews::LossShown | SceneNews::WalkedIn => {}
            }
        }
    }

    /// The word `meters` in the address, the baby's sleep and its excitement, from which a day is tried without being walked
    /// up to there. A full sleep is a baby that sleeps, since one left to settle by itself never would. The first day walked has
    /// them and no other after it, and no section of the escape, which begins with a baby that sleeps.
    pub(super) fn set_the_meters_asked_for(&mut self) {
        let asked = self.config.meters_override();
        let is_in_the_escape = self.day.spec.section_kind() != Section::None;
        if asked.x() < 0.0
            || std::mem::replace(&mut self.has_set_the_meters, true)
            || is_in_the_escape
        {
            return;
        }
        self.day.baby.set_meters(asked.x(), asked.y());
        if asked.x() < tuning::METER_MAX {
            return;
        }
        let mut told = Vec::new();
        self.day.baby.fall_asleep(&mut told);
        let city = self.city.now();
        self.day.hear(&told, city, &mut self.run, &mut self.trace);
        self.settle_the_day();
        if self.end().is_none() {
            self.with_the_events(Events::owe_the_return);
        }
    }

    fn hold_new_cars(&mut self, on: Option<HeldGround>) {
        self.with_the_people(|people, streets, at| people.hold_new_cars(streets, at, on));
    }

    /// What a stopped game still steps: the city alone behind the title, and else what the day's moment says.
    pub(crate) fn pause(&self) -> Pause {
        if self.stands_still_behind_a_screen() {
            return Pause::Still;
        }
        if self.is_at_the_title {
            return Pause::CityAlone;
        }
        self.day.flow.pause()
    }

    /// The view of the opening shot rests on the park and starts back to her door in a step of `delta` seconds from now.
    pub(crate) fn leaves_the_park_in(&self, delta: f64) -> bool {
        let shot = self.day.flow.shot();
        shot.is_some_and(|shot| shot.starts_back_in(delta))
    }

    /// The view rests on the park in the step that comes too, and the city lives on in it.
    pub(crate) fn rest_at_the_park_for_a_step(&mut self) {
        self.day.flow.stay_on_the_shot_for_a_step();
    }

    /// The opening shot runs, whose view a press cuts to her door.
    pub(crate) fn is_on_the_opening_shot(&self) -> bool {
        self.day.flow.shot().is_some()
    }

    /// The middle of what the picture shows: her camera's, but for the opening shot.
    pub(super) fn looks_at(&self) -> Vec2 {
        let shot = self.day.flow.shot();
        shot.map_or(self.day.her.camera().place(), OpeningShot::looks_at)
    }

    /// The middle of her own camera's picture `between` two steps.
    pub(crate) fn her_view(&self, between: f64) -> Vec2 {
        let camera = self.day.her.camera();
        camera.drawn_from(drawn_at(self.moved.camera, between))
    }

    /// The view of the picture `between` two steps, with its zoom.
    pub(crate) fn view(&self, between: f64) -> LossView {
        let framed = self.day.flow.framed(between);
        framed.unwrap_or(LossView {
            center: match self.day.flow.shot() {
                Some(shot) => shot.drawn_from(between),
                None => self.her_view(between),
            },
            zoom: HER_ZOOM,
        })
    }

    /// The ground the picture shows `between` two steps.
    pub(super) fn shown(&self, between: f64) -> Rect {
        let looks = self.view(between);
        let half = tuning::VIEW_HALF_EXTENT * (HER_ZOOM / looks.zoom);
        Rect::at(looks.center - half, half * 2.0)
    }

    /// Where the day has just ended: what did it, what the calendar makes of it, and what the evening will say. Nothing of a day
    /// that runs or was settled.
    pub(super) fn settle_the_day(&mut self) {
        let Some(over) = self.day.flow.end_to_settle().cloned() else {
            return;
        };
        let her = self.day.her.now().place;
        if over.result == base::DayResult::Won && self.day.spec.goal_kind() == Goal::Home {
            self.with_the_events(|events, among| events.light_what_she_never_met(her, among));
        }
        let (cause, behind) = {
            let manager = self.events.manager();
            let loss = TheLoss {
                struck: manager.struck_by(),
                events: Some(self.events.living() as &dyn LiveEvents),
                crowd: Some((self.people.crowd(), self.people.sources())),
                from_herself: self.day.baby.now().from_herself,
            };
            what_ended_the_day(&over, &loss)
        };
        self.loss_behind = behind;
        self.log.take(&mut self.trace);
        let mut news = Vec::new();
        let end = finish_day(
            &mut self.day.flow,
            (&cause, behind),
            her,
            self.flow.escape_follows(),
            &mut self.run,
            &mut EndsWithTheDay(&mut self.events),
            &mut news,
            &mut self.told,
            &mut self.trace,
        );
        self.told.extend(news.into_iter().map(told_of));
        let Some(end) = end else {
            return;
        };
        let reason = end.loss_reason().to_owned();
        self.with_the_log(|log, watched, _, told, trace| {
            log.the_day_ends(watched, told, &reason, trace);
        });
        self.run
            .facts_mut()
            .set_last_day_seconds(end.lasted_seconds());
        if end.ends_a_section() {
            self.finish_the_section(&end);
            return;
        }
        self.flow.day_ended(&end);
        // Before the write, or a game closed on this evening's screen comes back to day 14.
        if end.continues_into_the_escape() {
            let building = Section::Building as i64;
            self.run.facts_mut().set_escape_section(building);
        }
        if end.ends_the_run() {
            self.dues.push(Due::Clear);
        } else {
            self.owe_a_save(Walk::Nothing);
        }
        self.evening = Some(day_over(&self.run, &end));
    }

    /// A lost day holds its beat on what did it. Nothing for a won one, or once the beat is over.
    pub(super) fn hold_the_loss(&mut self) {
        let behind = self.loss_behind.take();
        let paper = paper(&self.made);
        let words_end = self.evening.as_ref();
        let words_end = words_end.map_or(0.0, |said| SummaryScreen::reason_ends_at(said, &paper));
        let framing = LossFraming {
            drawn: self.view(1.0),
            // On a phone held upright the layout is turned with all that is in it, the world too.
            turned: 0.0,
            view_size: base::screen::DESIGN_SIZE,
            her: self.day.her.now().place,
            cause: behind.map(|behind| behind.at),
            words_end,
        };
        let source = behind.map(|behind| behind.source);
        self.day
            .flow
            .hold_the_loss(framing, source, &mut self.orders);
        self.carry_out_her_orders();
    }

    /// What the evening says, from the step the day ended in; the screen itself stands once the beat on a loss is over.
    pub fn evening(&self) -> Option<&Summary> {
        self.evening.as_ref()
    }

    pub fn is_the_evening_due(&self) -> bool {
        let is_before_a_walk = matches!(self.flow.mode(), Mode::Brief | Mode::Ending);
        self.evening.is_some()
            && (is_before_a_walk
                || matches!(
                    self.day.flow.moment(),
                    Moment::Settled(_) | Moment::LossShown(_) | Moment::WalkedIn(_)
                ))
    }

    pub fn flow(&self) -> &RunFlow {
        &self.flow
    }

    /// She became the player's since this was asked last.
    pub fn take_the_beginning(&mut self) -> bool {
        std::mem::take(&mut self.has_begun)
    }

    /// What the continue of a screen raised in this mode leads to, carried out here where it is the run's own. The rest is
    /// answered for the page.
    pub fn go_on_from(&mut self, raised_in: u32) -> day_flow::Step {
        let step = self.flow.continued(raised_in);
        match step {
            day_flow::Step::NextDay => self.begin_the_next_day(),
            day_flow::Step::ShowEnding => self.evening = Some(ending(&self.run)),
            day_flow::Step::Engage => {
                self.evening = None;
                self.begin_the_morning(self.opens_on_a_shot());
            }
            day_flow::Step::RetrySection => {
                self.begin_the_section(self.day.spec.section_kind());
            }
            day_flow::Step::Nothing
            | day_flow::Step::CarryToCheckpoint
            | day_flow::Step::RestartRun
            | day_flow::Step::ReloadScene
            | day_flow::Step::RetryAuthored
            | day_flow::Step::ShowOutcome => {}
        }
        step
    }

    /// Whether another day follows the one that is over in this city.
    fn has_a_next_day(&self) -> bool {
        self.flow.mode() == Mode::DayOver
    }

    /// One piece of the day that comes, while the evening's screen stands over a world nobody steps: the city is changed
    /// under it, so the picture is not drawn anew meanwhile. Answers whether there was one to do.
    pub fn dawn_behind_the_evening(&mut self) -> bool {
        if !self.has_a_next_day() || matches!(self.dawning, Some(Dawning::Done(_))) {
            return false;
        }
        if self.dawning.is_none() {
            self.draw(1.0);
            self.still = Some(self.list.clone());
        }
        let days = (&mut self.run, &mut self.trace, &mut self.told_at_dawn);
        let further = match self.dawning.take() {
            None => first_light(
                (&mut self.city, &mut self.people),
                (&self.config, &self.made),
                (days.0, days.1),
            ),
            Some(dawning) => go_on_dawning(
                dawning,
                (&mut self.city, &mut self.people),
                (&self.config, &self.made, None),
                days,
                (&self.clock, Opens::OnHerWalk),
            ),
        };
        self.dawning = Some(further);
        true
    }

    /// The rims round what charges the meter, `delta` seconds after the last picture. None while no day is walked.
    pub fn light_the_rims(&mut self, delta: f64) {
        if self.pause() != Pause::No {
            return;
        }
        let (here, baby) = (self.day.her.now().place, self.day.baby.now());
        let owners: [&dyn ExcitementSources; 2] = [self.events.living(), self.people.sources()];
        let city = self.city.now();
        let world = world_of(&self.indoors, &city);
        self.halo.step(delta, &owners, world, here, baby);
    }

    /// She has walked these streets since the title.
    pub fn has_been_met(&self) -> bool {
        self.has_been_met
    }

    /// Her keys and the pause button are the player's.
    pub fn is_she_walked(&self) -> bool {
        self.flow.mode() == Mode::Walking && self.day.flow.is_running() && self.pause() == Pause::No
    }

    /// The window was left. Answers whether the pause opens now; left in a morning, it opens as play begins.
    pub fn leave_the_window(&mut self) -> bool {
        !self.config.skips_the_focus_pause() && self.day.flow.focus_lost()
    }

    /// The window was left in the morning that has just gone over into her walk: the pause opens now. Asked once.
    pub fn take_the_owed_pause(&mut self) -> bool {
        self.day.flow.take_the_owed_pause()
    }

    /// The title's checkbox, read as a new run leaves it.
    pub fn choose_the_mode(&mut self, is_hard: bool) {
        self.run.choose_mode(is_hard, &mut self.trace);
        self.told.push(Told::RunModeChosen {
            hard: is_hard,
            day: u32::try_from(self.run.day()).unwrap_or(0),
        });
    }

    /// Which moment the page's figures name a long picture by.
    pub fn moment_named(&self) -> &'static str {
        if self.is_at_the_title {
            return "pictures_apart_ms_at_the_title";
        }
        match self.day.flow.moment() {
            Moment::Morning(_) => "pictures_apart_ms_in_the_morning",
            Moment::Walking(_) => "pictures_apart_ms_while_she_walks",
            Moment::LossHeld(_) => "pictures_apart_ms_at_the_loss",
            Moment::WalkingIn(_) => "pictures_apart_ms_on_the_way_out",
            Moment::Ended(_) | Moment::Settled(_) | Moment::LossShown(_) | Moment::WalkedIn(_) => {
                "pictures_apart_ms_in_the_evening"
            }
        }
    }

    fn begin_the_next_day(&mut self) {
        if self.dawning.is_none() {
            self.dawning = Some(first_light(
                (&mut self.city, &mut self.people),
                (&self.config, &self.made),
                (&mut self.run, &mut self.trace),
            ));
        }
        while let Some(dawning) = self.dawning.take() {
            if let Dawning::Done(day) = dawning {
                let covered = self.day.covered;
                (self.day, self.events) = *day;
                self.day.covered = covered;
                break;
            }
            self.dawning = Some(go_on_dawning(
                dawning,
                (&mut self.city, &mut self.people),
                (&self.config, &self.made, None),
                (&mut self.run, &mut self.trace, &mut self.told_at_dawn),
                (&self.clock, Opens::OnHerWalk),
            ));
        }
        self.days_begun += 1;
        self.told.push(Told::DayStarted);
        self.told.append(&mut self.told_at_dawn);
        self.still = None;
        self.halo = ExcitementHalo::default();
        self.evening = None;
        self.loss_behind = None;
        self.lands = None;
        self.orders.clear();
        self.log_the_walk_that_begins(false);
        self.begin_to_think();
        self.begin_the_morning(false);
    }
}

/// A dawn in one go, for the first day of all, which has at most a title before it.
pub(super) fn dawn_whole(
    (city, people): (&mut City, &mut People),
    (config, made): (&RunConfig, &Made),
    (run, trace, told): (&mut RunState, &mut RunTrace, &mut Vec<Told>),
    at: Option<Vec2>,
    (clock, opens): (&Rc<dyn WorkClock>, Opens),
) -> (Day, Events) {
    let mut dawning = first_light(
        (&mut *city, &mut *people),
        (config, made),
        (&mut *run, &mut *trace),
    );
    loop {
        let days = (&mut *run, &mut *trace, &mut *told);
        let city = (&mut *city, &mut *people);
        match go_on_dawning(dawning, city, (config, made, at), days, (clock, opens)) {
            Dawning::Done(done) => return *done,
            further => dawning = further,
        }
    }
}

/// The first piece of a dawn: the ground of the day, once yesterday's cordon is down.
pub(super) fn first_light(
    (city, people): (&mut City, &mut People),
    (config, made): (&RunConfig, &Made),
    (run, trace): (&mut RunState, &mut RunTrace),
) -> Dawning {
    let moves = people.lent_to_the_events().moves;
    city.cordon.come_down(&mut city.today, moves);
    let day = StreetsInTheMaking::begin(city, run, config, made, trace);
    Dawning::Painted(Box::new(day))
}

/// The next piece: what is placed on the day, in many, and she, `at` for another place than her door; the live events round her, what lies on the ground and gives way to them, then who else is out.
pub(super) fn go_on_dawning(
    dawning: Dawning,
    (city, people): (&mut City, &mut People),
    (config, made, at): (&RunConfig, &Made, Option<Vec2>),
    (run, trace, told): (&mut RunState, &mut RunTrace, &mut Vec<Told>),
    (clock, opens): (&Rc<dyn WorkClock>, Opens),
) -> Dawning {
    // What a dawn orders is ordered to nobody: her day has not begun.
    let (mut orders, told_before) = (HerOrders::new(), told.len());
    let further = match dawning {
        Dawning::Painted(streets) => match streets.go_on(city, run, made, trace) {
            Laid::MoreToCome(streets) => Dawning::Painted(streets),
            Laid::Whole(day) => Dawning::Begun(day),
        },
        Dawning::Begun(mut day) => {
            if day.go_on(city, run) {
                Dawning::Begun(day)
            } else {
                let mut day = day.done(city, run, config, at, trace);
                if at.is_none() {
                    day.begin_at_her_door(city, A_STEP);
                }
                Dawning::Planned(Box::new(day))
            }
        }
        Dawning::Planned(mut day) => {
            people.clear_for_the_day(day.planned.plan().gates().clone());
            let parts = day.planned.parts.take();
            let parts = parts.expect("a dawn makes them, and nobody has taken them");
            let mut among = AmongTheOthers {
                city,
                building: None,
                day: &mut day,
                run,
                people,
                made,
                is_she_here: &true,
                lands: None,
                orders: &mut orders,
                told: &mut *told,
                trace,
            };
            let mut events = Events::begin(parts, Rc::clone(clock), &mut among);
            events.try_out(config, &among.city.rows, among.trace);
            Dawning::Draws(Box::new((*day, events)))
        }
        Dawning::Draws(mut both) => {
            let (day, events) = &mut *both;
            let mut among = AmongTheOthers {
                city,
                building: None,
                day,
                run,
                people,
                made,
                is_she_here: &true,
                lands: None,
                orders: &mut orders,
                told: &mut *told,
                trace,
            };
            if events.draw_a_few_round_her(&mut among) {
                Dawning::Draws(both)
            } else {
                events.stand_round_her(&mut among);
                Dawning::Happens(both)
            }
        }
        Dawning::Happens(mut both) => {
            let (day, events) = &mut *both;
            day.lay_the_ground(city, run, events.plans().plans());
            Dawning::Heaped(both)
        }
        Dawning::Heaped(both) => {
            let (day, events) = &*both;
            day.stand_what_lies_there(city, run, made, events.plans().plans());
            Dawning::Peopled(both)
        }
        Dawning::Peopled(mut both) => {
            let (day, events) = &mut *both;
            let mut among = AmongTheOthers {
                city: &mut *city,
                building: None,
                day,
                run,
                people,
                made,
                is_she_here: &true,
                lands: None,
                orders: &mut orders,
                told: &mut *told,
                trace,
            };
            events.the_happenings_begin(&mut among);
            // A window is boarded before the day's mark is chalked.
            let boards = events.take_what_the_fronts_do();
            let City { houses, map, .. } = &mut *among.city;
            houses.carry_out(&boards, map, among.run, among.trace);
            events.the_tasks_begin(&mut among);
            Dawning::DrawsAhead(both)
        }
        Dawning::DrawsAhead(mut both) => {
            let (day, events) = &mut *both;
            let mut among = AmongTheOthers {
                city: &mut *city,
                building: None,
                day,
                run,
                people,
                made,
                is_she_here: &true,
                lands: None,
                orders: &mut orders,
                told: &mut *told,
                trace,
            };
            if events.draw_a_few_round_her_start(&mut among) {
                let of_the_city = (city.now(), &*city.rows);
                keep_for_the_days_to_come((run, trace), of_the_city, &told[told_before..]);
                return Dawning::DrawsAhead(both);
            }
            events.stand_round_her(&mut among);
            let fronts = events.take_what_the_fronts_do();
            if events.has_moved_a_heap() {
                city.things
                    .lay(&city.map, city.dressing.laid(), &made.pictures);
            }
            city.houses.carry_out(&fronts, &city.map, run, trace);
            Dawning::Laid(both)
        }
        Dawning::Laid(mut both) => {
            let day = &mut both.0;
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
            let keeps_cars = opens == Opens::AtTheTitle;
            let of_the_day = (&day.streets, &day.spec, keeps_cars);
            people.begin_the_day(streets, of_the_day, begins, &mut draws);
            Dawning::Done(both)
        }
        Dawning::Done(both) => Dawning::Done(both),
    };
    let of_the_city = (city.now(), &*city.rows);
    keep_for_the_days_to_come((run, trace), of_the_city, &told[told_before..]);
    further
}
