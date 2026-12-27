//! The screens before the game, joined: which one hears a press, and what each is handed of the game as a value. No screen
//! asks the game anything, and what a press asks for is answered for the page to carry out.

use crate::evening::standing_line;
use crate::{Made, Play};
use day_flow::{Mode, Moment};
use paint::DrawList;
use ports::{ScreenFit, ScreenInput, SeenGround};
use rows::RunConfig;
use screens::{
    Camera, DangerEdge, Hud, HudNow, HudSetup, Paper, Pause, Pressed, SummaryScreen, Title,
    TitleOpens,
};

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
    /// The day the HUD speaks of.
    day_of_the_hud: Option<i64>,
    is_joystick: bool,
}

impl Front {
    pub fn new(config: &RunConfig) -> Self {
        Self {
            hud: Hud::new(HudSetup {
                is_debug: false,
                is_invincible: config.is_invincible(),
                lessons_learned: false,
            }),
            title: Title::new(false),
            pause: Pause::new(false),
            summary: SummaryScreen::default(),
            edge: DangerEdge::default(),
            day_of_the_hud: None,
            is_joystick: false,
        }
    }

    /// How she is steered, for the words of the lessons.
    pub fn steers_by(&mut self, is_joystick: bool) {
        self.is_joystick = is_joystick;
        self.day_of_the_hud = None;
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

    pub fn open_the_title(&mut self, again: bool) {
        self.title.open(TitleOpens {
            again,
            new_game: true,
            ..TitleOpens::default()
        });
    }

    pub fn close_the_title(&mut self) {
        self.title.close();
    }

    /// Escape, the pause button or a window that was left: a pause opens where the day's moment takes one, and never over a
    /// screen but a won day's.
    pub fn open_the_pause(&mut self, play: &Play) -> bool {
        let over_a_screen = self.stands() == Stands::Summary;
        let may = match self.stands() {
            Stands::Nothing => play.day().flow().takes_a_pause() && play.end().is_none(),
            Stands::Summary => !self.summary.shows_a_loss(),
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

    /// One picture, `delta` seconds after the last. A button that was shown pressed answers now.
    pub fn step(&mut self, delta: f64, play: &Play) -> Option<Pressed> {
        let spec = play.day().flow().spec();
        if self.day_of_the_hud != Some(spec.day_number()) && self.shows_the_meters(play) {
            self.day_of_the_hud = Some(spec.day_number());
            self.hud.use_the_day(spec, self.is_joystick);
        }
        self.hud.step(delta, &self.hud_now(play));
        let events = play.events();
        let her = play.day().her();
        let view: SeenGround = her.camera().view(None);
        let badges = events.manager().warnings().badges();
        self.edge
            .measure(delta, her.now().place, events.living(), &badges, &view);
        match self.stands() {
            Stands::Title => self.title.step(delta),
            Stands::Pause => self.pause.step(delta),
            Stands::Summary => self.summary.step(delta),
            Stands::Nothing => None,
        }
    }

    /// The meters, the badges and her words stand from the moment she is the player's to the day's end.
    fn shows_the_meters(&self, play: &Play) -> bool {
        play.flow().mode() != Mode::Title
            && matches!(play.day().flow().moment(), Moment::Walking(_))
    }

    fn hud_now<'a>(&self, play: &'a Play) -> HudNow<'a> {
        let day = play.day();
        let clock = day.flow().clock();
        let is_going_home = day.phase() == base::DayPhase::Returning;
        HudNow {
            run: play.run(),
            baby: Some(day.baby().now()),
            her: Some(day.her().now()),
            ground: play.config().ground_rule(),
            is_stopped: self.stands() != Stands::Nothing || !self.shows_the_meters(play),
            time_left: clock.seconds_left(),
            time_total: clock.seconds_total(),
            home: is_going_home.then(|| play.city().map.home_world_position()),
            task: None,
            camera: camera_of(play, 1.0),
        }
    }

    /// Takes what a step told.
    pub fn hear(&mut self, play: &Play) {
        let rows = &play.city().rows;
        let row = |id: &str| rows.by_id(id).map(|row| (*row).clone());
        for told in play.told() {
            self.hud.hear(told, play.run(), &row);
        }
    }

    /// Everything that lies over the world, in the picture `between` two steps.
    pub fn draw(
        &mut self,
        play: &Play,
        between: f64,
        fit: ScreenFit,
        made: &Made,
        list: &mut DrawList,
    ) {
        let paper = paper(made);
        if self.shows_the_meters(play) {
            let now = HudNow {
                camera: camera_of(play, between),
                ..self.hud_now(play)
            };
            self.edge.draw(now.camera, fit, &paper, list);
            self.hud.draw(&now, fit, &paper, list);
        }
        let flow = play.day().flow();
        if let (Some(hold), Some(evening)) = (flow.loss_hold(), play.evening())
            && hold.shows_the_words()
        {
            SummaryScreen::draw_the_reason(evening, &paper, list);
        }
        self.summary.draw(&paper, list);
        self.title.draw(&paper, list);
        self.pause.draw(&paper, list);
    }
}

fn paper(made: &Made) -> Paper<'_> {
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
