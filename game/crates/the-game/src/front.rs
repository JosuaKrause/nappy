//! The screens before the game, joined: which one hears a press, and what each is handed of the game as a value. No screen
//! asks the game anything, and what a press asks for is answered for the page to carry out.

use crate::debug_view::DebugView;
use crate::evening::standing_line;
use crate::{Made, Play};
use base::floats::maxf;
use base::screen::DESIGN_SIZE;
use base::{Bucket, Color, DrawKind, FrameTiming, NoFrameTiming, Rect, Vec2};
use controls::Controls;
use day_flow::{Mode, Moment};
use facts::RunState;
use paint::{DrawList, Drawn, Layer, Shape};
use ports::{LiveEvents, ScreenFit, ScreenInput, Told};
use rows::RunConfig;
use rows::day_spec::Goal;
use screens::{
    Camera, DangerEdge, Hud, HudNow, HudSetup, Paper, Pause, Pressed, SummaryScreen, Title,
    TitleOpens,
};
use shell::STEPS_A_SECOND;

/// Which screen stands over the game.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Stands {
    Title,
    Pause,
    Summary,
    Nothing,
}

pub(crate) struct Front {
    hud: Hud,
    title: Title,
    pause: Pause,
    summary: SummaryScreen,
    edge: DangerEdge,
    /// The seconds of play at the last picture: the badges' sign flashes by them, so that it stands still in a pause.
    seconds_seen: f64,
    /// The meters of one picture.
    meters: DrawList,
    /// The HUD speaks of the day that begins: said anew for each morning, the same day's after a loss too, so that a lesson
    /// she did not come to is taught again.
    has_told_the_day: bool,
    /// The walk that begins has words of its own, the escape's sections', which are said in the moment she is the player's.
    owes_the_walks_words: bool,
    is_joystick: bool,
}

impl Front {
    pub fn new(config: &RunConfig) -> Self {
        Self::with_the_developers_lines(config, false)
    }

    /// `is_debug` for the lines a build of the developer's says beside the meters, as the old game's recordings have them.
    fn with_the_developers_lines(config: &RunConfig, is_debug: bool) -> Self {
        Self {
            hud: Hud::new(HudSetup {
                is_debug,
                is_invincible: config.is_invincible(),
                lessons_learned: false,
            }),
            title: Title::new(false),
            pause: Pause::new(false),
            summary: SummaryScreen::default(),
            edge: DangerEdge::default(),
            seconds_seen: 0.0,
            meters: DrawList::default(),
            has_told_the_day: false,
            owes_the_walks_words: false,
            is_joystick: false,
        }
    }

    /// The build's version, which stands in a corner of the title.
    pub fn shows_the_version(&mut self, version: &'static str) {
        self.title.shows_the_version(version);
    }

    /// How she is steered, for the words of the lessons.
    pub fn steers_by(&mut self, is_joystick: bool) {
        self.is_joystick = is_joystick;
        self.has_told_the_day = false;
    }

    pub fn stands(&self) -> Stands {
        if self.pause.is_open() {
            Stands::Pause
        } else if self.title.is_open() {
            Stands::Title
        } else if self.summary.is_showing() {
            Stands::Summary
        } else {
            Stands::Nothing
        }
    }

    /// `since_restart` is how many seconds ago the last run was thrown away, for a title that stands where one was. Each restart
    /// makes everything anew, so no title follows a run it could speak of. Over a run that `is_saved` the mode is chosen, and
    /// named where a new one's is asked.
    pub fn open_the_title(&mut self, since_restart: Option<f64>, run: &RunState, is_saved: bool) {
        self.title.open(TitleOpens {
            again: false,
            new_game: !is_saved,
            mode_decided: is_saved,
            in_hard_mode: run.in_hard_mode(),
            since_restart,
        });
    }

    /// Whether the title's box asks for hard mode now.
    pub fn asks_for_hard_mode(&self) -> bool {
        self.title.is_checked()
    }

    pub fn close_the_title(&mut self) {
        self.title.close();
    }

    /// Escape, the pause button or a window that was left while she walks: a pause opens where the day's moment takes one, and
    /// over no screen but a won day's.
    pub fn open_the_pause(&mut self, play: &Play) -> bool {
        let over_a_screen = self.stands() == Stands::Summary;
        let may = match self.stands() {
            Stands::Nothing | Stands::Summary => play.flow().takes_a_pause(play.day().flow()),
            Stands::Title | Stands::Pause => false,
        };
        if may {
            let standing = standing_line(play.run());
            self.pause.open(standing, over_a_screen, self.is_joystick);
        }
        may
    }

    /// The evening's screen, once it is due, and the ending that follows it.
    pub fn show_the_evening(&mut self, play: &Play) {
        if self.summary.is_showing() || !play.is_the_evening_due() {
            return;
        }
        if let Some(evening) = play.evening() {
            self.summary
                .show(evening.clone(), play.flow().mode().number());
        }
    }

    pub fn put_the_summary_down(&mut self) {
        self.summary.dismiss();
        self.has_told_the_day = false;
    }

    pub fn close_the_pause(&mut self) {
        self.pause.close();
    }

    /// Hands a press to the screen that stands. Escape opens nothing here: the page asks for the pause.
    pub fn input(&mut self, input: &ScreenInput, fit: ScreenFit, made: &Made) -> Option<Pressed> {
        let paper = paper(made);
        match self.stands() {
            Stands::Title => self.title.input(input, fit, &paper),
            Stands::Pause => self.pause.input(input, fit),
            Stands::Summary => self.summary.input(input, fit),
            Stands::Nothing => None,
        }
    }

    /// One picture, `delta` seconds after the last, the badges charged to the cues in `timing`. A button that was shown
    /// pressed answers now.
    pub fn step(
        &mut self,
        delta: f64,
        play: &Play,
        timing: &mut dyn FrameTiming,
    ) -> Option<Pressed> {
        let spec = play.day().flow().spec();
        if !self.has_told_the_day && play.flow().mode() != Mode::Title {
            self.has_told_the_day = true;
            self.hud.use_the_day(spec, self.is_joystick);
            self.owes_the_walks_words = !spec.title().is_empty();
            // It was put on offer as the day dawned, before there was a day to speak of.
            if let Some(offer) = play.events().tasks().on_offer() {
                let step = u32::try_from(offer.step.index).unwrap_or(0);
                let told = Told::ResistanceContactAvailable(step);
                self.hud.hear(&told, play.run(), &|_: &str| None);
            }
        }
        if self.owes_the_walks_words && play.is_she_walked() {
            self.owes_the_walks_words = false;
            self.hud.say_once(spec.title());
        }
        self.hud.step(delta, &self.hud_now(play));
        let events = play.events();
        let her = play.day().her();
        let view = play.day().view();
        let badges = events.manager().warnings().badges();
        let seconds = play.seconds();
        let played = seconds - std::mem::replace(&mut self.seconds_seen, seconds);
        let before = timing.enter(Bucket::Cues);
        self.edge
            .measure(delta, her.now().place, events.living(), &badges, &view);
        self.edge.flash(maxf(played, 0.0));
        timing.leave(before);
        match self.stands() {
            Stands::Title => self.title.step(delta),
            Stands::Pause => self.pause.step(delta),
            Stands::Summary => self.summary.step(delta),
            Stands::Nothing => None,
        }
    }

    /// The meters and her words stand from the moment she is the player's to the day's end.
    fn shows_the_meters(&self, play: &Play) -> bool {
        play.flow().mode() != Mode::Title
            && matches!(play.day().flow().moment(), Moment::Walking(_))
    }

    /// The badges stand as long, and behind a won day's screen as they stood when she came home; a loss takes them down, and
    /// so does the way out of the city, on which nothing can reach her.
    pub(crate) fn shows_the_badges(&self, play: &Play) -> bool {
        let is_won = |end: &day_flow::DayOver| end.result == base::DayResult::Won;
        let is_out = play.flow().mode() == Mode::Epilogue;
        self.shows_the_meters(play) || !is_out && play.end().is_some_and(is_won)
    }

    pub(crate) fn hud_now<'a>(&self, play: &'a Play) -> HudNow<'a> {
        let day = play.day();
        let clock = day.flow().clock();
        let is_going_home = day.phase() == base::DayPhase::Returning;
        let is_won_at_home = day.flow().spec().goal_kind() == Goal::Home;
        HudNow {
            run: play.run(),
            baby: Some(day.baby().now()),
            her: play.has_been_met().then(|| day.her().now()),
            ground: play.config().ground_rule(),
            is_stopped: self.stands() != Stands::Nothing || !self.shows_the_meters(play),
            time_left: clock.seconds_left(),
            time_total: clock.seconds_total(),
            home: (is_going_home && is_won_at_home).then(|| play.city().map.home_world_position()),
            task: play.events().arrow_points_at(),
            camera: camera_of(play, 1.0),
        }
    }

    /// Takes what a step told.
    pub fn hear(&mut self, play: &Play) {
        for told in play.told() {
            // What is told of is asked for its own row, as the old HUD asks the instance it is handed: the run
            // lesson's dog has a row that no name finds in the catalogue.
            let of_it = match told {
                Told::EventTelegraphed(id, _) => play.events().living().now(*id),
                _ => None,
            };
            let row = |_: &str| of_it.map(|event| (*event.row).clone());
            self.hud.hear(told, play.run(), &row);
        }
    }

    /// What the clock says in the picture `between` two steps. **Only the escape's, which is read to the hundredth, runs on
    /// between them**: a day's says the second the last step came to, and one that stands still runs nowhere.
    fn seconds_shown(&self, play: &Play, now: &HudNow<'_>, between: f64) -> f64 {
        let runs_on = play.day().flow().spec().counts_in_hundredths()
            && !play.config().is_invincible()
            && !now.is_stopped;
        if runs_on {
            let clock = play.day().flow().clock();
            clock.seconds_shown(between / STEPS_A_SECOND)
        } else {
            now.time_left
        }
    }

    /// Everything that lies over the world, in the picture `between` two steps. The meters come in with the controls, `share`
    /// of them there.
    pub fn draw(&mut self, play: &Play, laid: Laid, made: &Made, list: &mut DrawList) {
        let Laid {
            between,
            share,
            fit,
            over,
        } = laid;
        if over == Over::Nothing {
            return;
        }
        let paper = paper(made);
        let of_the_step = self.hud_now(play);
        let now = HudNow {
            camera: camera_of(play, between),
            time_left: self.seconds_shown(play, &of_the_step, between),
            ..of_the_step
        };
        if self.shows_the_badges(play) {
            list.count_as(DrawKind::Badges);
            self.edge.draw(now.camera, fit, &paper, list);
            list.count_as(DrawKind::Other);
        }
        // The meters keep their colors over a loss and lie under the evening's screen.
        let is_over = play.end().is_some() && play.flow().mode() != Mode::Epilogue;
        if self.shows_the_meters(play) || is_over {
            self.meters.begin(list.now());
            self.hud.draw(&now, fit, &paper, &mut self.meters);
            for drawn in self.meters.drawn() {
                let tint = drawn.tint.faded_to(f64::from(drawn.tint.a) * share);
                list.add(drawn.clone().tinted(tint));
            }
        }
        let flow = play.day().flow();
        if let (Some(hold), Some(evening)) = (flow.loss_hold(), play.evening())
            && hold.shows_the_words()
        {
            SummaryScreen::draw_the_reason(evening, &paper, list);
        }
        self.summary.draw(&paper, list);
        self.title.draw(&paper, list);
        if matches!(over, Over::TheDark | Over::OnlyTheDark) {
            let all = Rect::at(Vec2::ZERO, DESIGN_SIZE);
            let dark = Drawn::new(Layer::Screen, 0.0, Shape::Filled(all));
            list.add(dark.tinted(Color::BLACK));
        }
        if over != Over::OnlyTheDark {
            self.pause.draw(&paper, list);
        }
    }
}

/// What a picture has over its world. **Nobody is told that something is still on its way**: a title comes once all of it
/// can, over a street that fills up meanwhile, and a day that has no such street before it comes out of the dark.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Over {
    /// The screen that stands, and the controls.
    TheScreens,
    /// Nothing: the title waits for what it is drawn from.
    Nothing,
    /// Black, and the pause alone over it: the walk that begins waits for its pictures.
    TheDark,
    /// Black and nothing else: the city is given up, and this picture stays until there is another.
    OnlyTheDark,
}

/// How a picture lies on the glass: how far it is into the step, how much of the meters and controls is there, the window, and
/// what is over the world.
#[derive(Clone, Copy)]
pub(crate) struct Laid {
    pub between: f64,
    pub share: f64,
    pub fit: ScreenFit,
    pub over: Over,
}

/// One picture whole, in its order: the world, the screens over it, the controls, and what `debug` has on. `over` is filled
/// anew.
pub(crate) fn lay_the_picture<'a>(
    play: &'a mut Play,
    (front, controls, debug): (&mut Front, &Controls, Option<&mut DebugView>),
    laid: Laid,
    made: &Made,
    over: &mut DrawList,
) -> &'a mut DrawList {
    let her = play.day().her().now().clone();
    let rule = play.config().ground_rule().clone();
    over.begin(play.last_drawn().now());
    over.count_as(DrawKind::Other);
    front.draw(play, laid, made, over);
    let list = play.draw(laid.between);
    for drawn in over.drawn() {
        list.add(drawn.clone());
    }
    controls.draw(Some(&her), &rule, laid.share, list);
    if let Some(debug) = debug {
        debug.count_what_is_drawn(over, list);
        debug.draw(play);
    }
    play.finish_the_picture()
}

/// The screens over a day that is played with no page: what a recorded walk is compared with. On the old game's own window,
/// with a mouse and keys, everything there from the first step on, and the developer's lines beside the meters.
pub struct Shown {
    front: Front,
    controls: Controls,
    over: DrawList,
    fit: ScreenFit,
}

impl Shown {
    pub fn new(config: &RunConfig, made: &Made) -> Self {
        let mut controls = Controls::new(false, made.pictures());
        controls.match_the_pause(false);
        Self {
            front: Front::with_the_developers_lines(config, true),
            controls,
            over: DrawList::default(),
            fit: ScreenFit::of(DESIGN_SIZE, false),
        }
    }

    /// The continue of the screen over the last walk was pressed, and the next one has begun.
    pub fn goes_on(&mut self) {
        self.front.put_the_summary_down();
    }

    /// The step `play` has just taken, `delta` seconds long, with a picture of its own.
    pub fn follow(&mut self, delta: f64, play: &mut Play) {
        self.front.hear(play);
        self.front.show_the_evening(play);
        self.front.step(delta, play, &mut NoFrameTiming);
        // Led out of the city she has no pause button, as on the page.
        self.controls
            .match_the_pause(play.pause() == ports::Pause::SheAlone);
        let made = play.made();
        let laid = Laid {
            between: 1.0,
            share: 1.0,
            fit: self.fit,
            over: Over::TheScreens,
        };
        let over = &mut self.over;
        lay_the_picture(
            play,
            (&mut self.front, &self.controls, None),
            laid,
            &made,
            over,
        );
        // In the old game's recordings a rim is a picture behind what it is for.
        play.light_the_rims(delta);
    }
}

pub(crate) fn paper(made: &Made) -> Paper<'_> {
    Paper {
        pictures: made.pictures(),
        letters: made.letters(),
    }
}

fn camera_of(play: &Play, between: f64) -> Camera {
    let view = play.view(between);
    Camera {
        middle: view.center,
        zoom: view.zoom,
    }
}

#[cfg(test)]
mod tests;
