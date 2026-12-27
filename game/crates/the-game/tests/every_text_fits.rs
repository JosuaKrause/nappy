//! Every text of the game laid on its screen with the page's own letters, in the windows the game is played in: no
//! line runs out of its box or off the screen, none lies on another, and none lies under a button. It stands in the
//! root since it takes two parts, `screens` and `text-and-menus`. Carries the rule of the old suite
//! `test_sentence_lines_render.gd` to every text. Where each line breaks as in the old game is held by the
//! comparison of `screens`, while the old game's answers are there.
//!
//! Every letter of every line laid here is on the sheet: the words are asked of the screens as the game puts them
//! together, so a letter a text reaches by any way is seen.

use base::{Cell, Rect, Vec2, screen};
use facts::RunState;
use paint::{DrawList, Drawn, FakePictures, Letters, Shape, SheetId};
use ports::{BabyNow, HerNow, ScreenFit, Summary, Thought, Told};
use rows::picture_names::{HUT, SHUT_WAY};
use rows::resistance_steps;
use rows::seen_case::{self, Kind};
use rows::texts;
use screens::{Camera, Hud, HudNow, HudSetup, Paper, Pause, SummaryScreen, Title, TitleOpens};
use text_and_menus::LetterSheet;

/// The widths the old game's labels wrap at, each about the screen's middle.
const COLUMN: f64 = 900.0;
const PAUSE_BODY: f64 = 1120.0;
const TEACH: f64 = 1040.0;
/// Her thought's box, between the two corners the on-screen controls cover. Its label does not wrap.
const THOUGHT: f64 = 680.0;
/// The sizes of letters that tell the two lines low on the screen from the others.
const TEACH_SIZE: f64 = 38.0;
const THOUGHT_SIZE: f64 = 26.0;
const DISC: f64 = 92.0;

/// A line of text as it lies in the design box.
#[derive(Debug)]
struct Line {
    words: String,
    size: f64,
    on: Rect,
}

/// The page's letters, and no picture: a line's place hangs on none.
struct Desk {
    letters: LetterSheet,
    pictures: FakePictures,
}

impl Desk {
    fn new() -> Self {
        Self {
            letters: LetterSheet::new(SheetId(0)),
            pictures: FakePictures(Vec::new()),
        }
    }

    fn paper(&self) -> Paper<'_> {
        Paper {
            pictures: &self.pictures,
            letters: &self.letters,
        }
    }

    /// Every letter of these words is on the page's sheet, which leaves out what it has not without a word.
    fn can_write(&self, words: &str) {
        for letter in words.chars() {
            let found = self.letters.letter(letter, 20.0, None);
            assert!(found.is_some(), "no {letter:?} on the sheet: {words:?}");
        }
    }

    fn lines(&self, list: &DrawList) -> Vec<Line> {
        let line = |drawn: &Drawn| match &drawn.what {
            Shape::Text {
                words, at, size, ..
            } => {
                // Open Sans's ascender and descender over and under the base line, in an em of 2048.
                let top = at.y() - size * 2189.0 / 2048.0;
                let high = size * (2189.0 + 600.0) / 2048.0;
                self.can_write(words);
                let wide = self.paper().width(words, *size);
                Some(Line {
                    words: words.clone(),
                    size: *size,
                    on: Rect::new(at.x(), top, wide, high),
                })
            }
            _ => None,
        };
        list.drawn().iter().filter_map(line).collect()
    }

    /// Holds every line of a screen inside the design box, off the other lines and off the buttons. A button's own
    /// letter stands on its disc.
    fn hold(&self, list: &DrawList, what: &str) -> Vec<Line> {
        let all = self.lines(list);
        let buttons = discs(list);
        for (number, line) in all.iter().enumerate() {
            let (from, to) = (line.on.position, line.on.end());
            assert!(
                from.x() >= 0.0
                    && from.y() >= 0.0
                    && to.x() <= screen::DESIGN_SIZE.x()
                    && to.y() <= screen::DESIGN_SIZE.y(),
                "{what}: {line:?} is off the screen"
            );
            for other in &all[number + 1..] {
                let apart = !lie_on_each_other(line.on, other.on);
                assert!(apart, "{what}: {line:?} lies on {other:?}");
            }
            let is_a_letter = line.words.chars().count() == 1;
            for disc in &buttons {
                let clear = is_a_letter || !lie_on_each_other(line.on, *disc);
                assert!(clear, "{what}: {line:?} lies under a button");
            }
        }
        all
    }
}

/// The buttons' discs: the only rounds of their size.
fn discs(list: &DrawList) -> Vec<Rect> {
    let disc = |drawn: &Drawn| match &drawn.what {
        Shape::Outline(points) if points.len() == 64 => {
            let least =
                |part: fn(&Vec2) -> f64| points.iter().map(part).fold(f64::INFINITY, f64::min);
            let (left, top) = (least(|point| point.x()), least(|point| point.y()));
            let across = -least(|point| -point.x()) - left;
            (across > DISC - 1.0).then(|| Rect::new(left, top, DISC, DISC))
        }
        _ => None,
    };
    list.drawn().iter().filter_map(disc).collect()
}

/// Whether two boxes share more than the half px two lines that touch may.
fn lie_on_each_other(one: Rect, other: Rect) -> bool {
    one.position.x() < other.end().x() - 0.5
        && other.position.x() < one.end().x() - 0.5
        && one.position.y() < other.end().y() - 0.5
        && other.position.y() < one.end().y() - 0.5
}

/// Holds a line inside the box of this width about the screen's middle. A line is put on a whole px, up to one left
/// of where its middle is the screen's.
fn hold_the_box(line: &Line, wide: f64, what: &str) {
    let middle = screen::DESIGN_SIZE.x() / 2.0;
    let inside = line.on.position.x() >= middle - wide / 2.0 - 1.0
        && line.on.end().x() <= middle + wide / 2.0 + 1.0;
    assert!(inside, "{what}: {line:?} runs out of its box of {wide}");
}

fn longest_brief() -> &'static str {
    let found = texts::DAY_BRIEF.iter().max_by_key(|(_, text)| text.len());
    found.expect("a brief").1
}

/// `shape` with each `%s` and `%d` of it filled in turn.
fn filled(shape: &str, with: &[&str]) -> String {
    let mut words = shape.to_owned();
    for part in with {
        let at = words
            .find("%s")
            .into_iter()
            .chain(words.find("%d"))
            .min()
            .expect("a place for each part");
        words.replace_range(at..at + 2, part);
    }
    words
}

/// The heaviest body a lost day has: the day, the nerves, what comes next and the errands with what was lost.
fn lost_body() -> String {
    let nerves = filled(texts::SUMMARY_NERVES, &["***"]);
    let back = filled(texts::SUMMARY_BACK_TO_CHECKPOINT, &["14"]);
    let tally =
        filled(texts::SUMMARY_TALLY, &["6", "6"]) + &filled(texts::SUMMARY_TALLY_LOST, &["6"]);
    format!("Day 14 of 14\n\n{nerves}\n{back}\n\n{tally}")
}

/// Every title a finished day can have, with a clock of ten minutes in it.
fn day_titles() -> Vec<String> {
    let clock = "10:00";
    let after_the_first_sentence = |reason: &str| match reason.split_once(". ") {
        Some((first, rest)) => filled(
            texts::SUMMARY_REASON_AFTER_REST,
            &[first, clock, &format!(" {rest}")],
        ),
        None => filled(texts::SUMMARY_REASON_AFTER, &[reason, clock]),
    };
    let then_the_clock = |reason: &str| filled(texts::SUMMARY_REASON_THEN_CLOCK, &[reason, clock]);
    let mut titles = vec![
        texts::DAY_LOST_DUSK.to_owned(),
        then_the_clock(texts::DAY_LOST_DEFAULT),
        after_the_first_sentence(texts::DAY_LOST_CRYING),
        filled(texts::SUMMARY_FELL_ASLEEP, &[clock]),
    ];
    let groups = texts::CRYING_BY_GROUP.iter();
    titles.extend(groups.map(|(_, reason)| after_the_first_sentence(reason)));
    let fails = texts::HARD_FAIL_TEXT.iter();
    titles.extend(fails.map(|(_, reason)| then_the_clock(reason)));
    titles
}

/// Every summary the game can put up, as far as its texts go, each with its name.
fn summaries() -> Vec<(String, Summary)> {
    let lost = |title: &String| Summary {
        title: title.clone(),
        is_the_title_a_sentence: true,
        body: lost_body(),
        brief: longest_brief().to_owned(),
        offers_to_continue: true,
        tells_of_a_loss: true,
        ..Summary::default()
    };
    let mut found: Vec<(String, Summary)> = day_titles()
        .iter()
        .map(|title| (title.clone(), lost(title)))
        .collect();
    for (day, brief) in texts::DAY_BRIEF {
        let morning = Summary {
            title: filled(texts::SUMMARY_DAY, &[&day.to_string(), "14"]),
            body: filled(texts::SUMMARY_NERVES, &["***"]),
            brief: (*brief).to_owned(),
            offers_to_continue: true,
            ..Summary::default()
        };
        let with_a_note = |note: String| Summary {
            note,
            ..morning.clone()
        };
        let opened = Summary {
            body_prose: (*brief).to_owned(),
            body: "\nTime left: 10:00".to_owned(),
            ..morning.clone()
        };
        for (what, one) in [
            (
                "last nerve",
                with_a_note(filled(texts::RESUMED_LAST_NERVE, &["14"])),
            ),
            ("resumed", with_a_note(texts::RESUMED_DAY_LOST.to_owned())),
            ("opened", opened),
            ("morning", morning.clone()),
        ] {
            found.push((format!("day {day}, {what}"), one));
        }
    }
    found.extend(last_screens());
    found
}

/// The endings and the escape's last screens, each with all it can say under its body.
fn last_screens() -> Vec<(String, Summary)> {
    let inaccurate = texts::TIME_PLAYED_INACCURATE;
    let last_day = filled(texts::ENDING_LAST_DAY, &["10:00"]);
    let reached = filled(texts::ENDING_DAY_REACHED, &["14"]);
    // Both shapes begin with the body, which a screen is handed apart from what follows it.
    let after_the_body = |shape: &str, with: &[&str]| {
        let rest = shape.strip_prefix("%s").expect("the body comes first");
        filled(rest, with)
    };
    let played = after_the_body(
        texts::ENDING_PLAYED,
        &["3:00:00", inaccurate, &last_day, &reached],
    );
    let out_in = after_the_body(texts::FINALE_OUT_IN, &["10:00", "3:00:00", inaccurate]);
    let headings = texts::ENDING_HEADING.iter().zip(texts::ENDING_TITLE);
    let mut found = Vec::new();
    for ((ending, body), ((_, heading), (_, title))) in texts::ENDING_BODY.iter().zip(headings) {
        let one = Summary {
            heading: (*heading).to_owned(),
            title: (*title).to_owned(),
            body_prose: (*body).to_owned(),
            body: played.clone(),
            ..Summary::default()
        };
        found.push((format!("ending {ending:?}"), one));
    }
    for (exit, body) in texts::FINALE_BODY {
        let one = Summary {
            heading: texts::FINALE_HEADING.to_owned(),
            title: texts::FINALE_TITLE.to_owned(),
            body_prose: (*body).to_owned(),
            body: out_in.clone(),
            ..Summary::default()
        };
        found.push((format!("finale {exit:?}"), one));
    }
    found
}

#[test]
fn every_summary_stands_on_the_screen_with_its_lines_in_the_column() {
    let desk = Desk::new();
    let all = summaries();
    let asked = day_titles().len() + texts::DAY_BRIEF.len() * 4;
    assert_eq!(
        all.len(),
        asked + texts::ENDING_BODY.len() + texts::FINALE_BODY.len()
    );
    for (what, model) in all {
        let heading = model.heading.clone();
        let mut screen = SummaryScreen::default();
        screen.show(model, 1);
        let mut list = DrawList::default();
        screen.draw(&desk.paper(), &mut list);
        for line in desk.hold(&list, &what) {
            if line.words != heading {
                hold_the_box(&line, COLUMN, &what);
            }
        }
    }
}

#[test]
fn the_title_and_the_pause_stand_on_the_screen_with_their_lines_in_their_boxes() {
    let desk = Desk::new();
    for (again, new_game, mode_decided, in_hard_mode) in [
        (false, true, false, false),
        (true, true, false, true),
        (false, false, true, false),
        (true, false, true, true),
    ] {
        let mut title = Title::new(true);
        title.open(TitleOpens {
            again,
            new_game,
            mode_decided,
            in_hard_mode,
            since_restart: None,
        });
        let mut list = DrawList::default();
        title.draw(&desk.paper(), &mut list);
        assert!(!desk.hold(&list, "the title").is_empty());
    }
    let standing = filled(texts::PAUSE_STANDING, &["Day 14 of 14", "Nerves left: ***"]);
    for is_joystick in [false, true] {
        let mut pause = Pause::new(true);
        pause.open(standing.clone(), false, is_joystick);
        let mut list = DrawList::default();
        pause.draw(&desk.paper(), &mut list);
        let all = desk.hold(&list, "the pause");
        assert!(!all.is_empty());
        for line in all {
            hold_the_box(&line, PAUSE_BODY, "the pause");
        }
    }
}

/// The three windows the game is looked at in: a phone held upright and flat, and a computer's.
fn windows() -> [ScreenFit; 3] {
    [
        ScreenFit::of(Vec2::new(1008.0, 1825.0), true),
        ScreenFit::of(Vec2::new(1825.0, 1008.0), true),
        ScreenFit::of(Vec2::new(1280.0, 720.0), false),
    ]
}

/// Holds what a HUD that has heard something lays in each window, and hands each line on.
fn hold_the_hud(desk: &Desk, hud: &mut Hud, what: &str, and: impl FnMut(&Line)) {
    hold_the_hud_of(desk, hud, &RunState::new(), what, and);
}

/// The same for a HUD of this run.
fn hold_the_hud_of(
    desk: &Desk,
    hud: &mut Hud,
    run: &RunState,
    what: &str,
    mut and: impl FnMut(&Line),
) {
    let her = HerNow::standing(Vec2::ZERO, Vec2::new(1.0, 0.0));
    let ground = base::GroundRule::shipped();
    let baby = BabyNow::awake();
    let now = HudNow {
        run,
        baby: Some(&baby),
        her: Some(&her),
        ground: &ground,
        is_stopped: false,
        time_left: 200.0,
        time_total: 210.0,
        home: None,
        task: None,
        camera: Camera {
            middle: Vec2::ZERO,
            zoom: 2.0,
        },
    };
    hud.step(0.25, &now);
    for fit in windows() {
        let mut list = DrawList::default();
        hud.draw(&now, fit, &desk.paper(), &mut list);
        desk.hold(&list, what).iter().for_each(&mut and);
    }
}

#[test]
fn every_lesson_and_message_stands_in_the_teaching_box() {
    let walking = |phrase: &str| filled(texts::WALKING_LESSON, &[phrase]);
    let mut said = vec![
        walking(texts::RUN_TAP),
        walking(texts::RUN_JOYSTICK),
        "Double tap to run".to_owned(),
        "Hold {run} or double tap to run".to_owned(),
        filled(texts::PAUSE_LESSON, &[texts::PAUSE_TOKEN]),
        texts::ESCAPE_BUILDING.to_owned(),
        texts::ESCAPE_CITY.to_owned(),
    ];
    let steps = resistance_steps::all();
    let marks = steps
        .iter()
        .filter(|step| step.is_pickup && !step.brief.is_empty());
    said.extend(marks.map(|step| step.brief.to_owned()));
    let desk = Desk::new();
    for words in said {
        let mut hud = Hud::new(HudSetup::default());
        hud.say_once(&words);
        let mut taught = 0;
        hold_the_hud(&desk, &mut hud, &words, |line| {
            if line.size == TEACH_SIZE {
                hold_the_box(line, TEACH, &words);
                taught += 1;
            }
        });
        assert!(taught >= 3, "{words:?} was not on the screen");
    }
}

/// Every way a hint can be put up, each line it says once.
fn thoughts() -> Vec<(String, Thought)> {
    let abouts = [
        "",
        SHUT_WAY,
        seen_case::id_of(Kind::Cross),
        seen_case::id_of(Kind::KeepAway),
    ];
    let mut names = vec!["", HUT];
    names.extend(texts::THING_NAMES.iter().map(|(key, _)| *key));
    let hints = [
        "use_zebra",
        "cross_street",
        "walk_wide",
        "turn_back",
        "turn_here",
        "way_to_park",
        "back_to_route",
        "walk_through_hut",
        "chalk_mark",
        "head_home",
    ];
    let arrows = [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)];
    let mut found: Vec<(String, Thought)> = Vec::new();
    for hint in hints {
        for (across, down) in arrows {
            for about in abouts {
                for &called in &names {
                    let arrow = Cell::new(across, down);
                    let words = screens::line_for(hint, arrow, about, called);
                    if words.is_empty() || found.iter().any(|(said, _)| *said == words) {
                        continue;
                    }
                    let thought = Thought {
                        hint,
                        arrow,
                        about,
                        thing: None,
                        called,
                    };
                    found.push((words, thought));
                }
            }
        }
    }
    found
}

#[test]
fn every_thought_stands_on_one_line_in_its_box() {
    let desk = Desk::new();
    let all = thoughts();
    assert_eq!(
        all.len(),
        screens::every_line().len(),
        "every line a thought can say"
    );
    for (words, thought) in all {
        let mut hud = Hud::new(HudSetup::default());
        hud.hear(&Told::ThoughtPutUp(thought), &RunState::new(), &|_| None);
        let mut on_the_screen = 0;
        hold_the_hud(&desk, &mut hud, &words, |line| {
            if line.size == THOUGHT_SIZE {
                assert_eq!(line.words, words, "on one line");
                hold_the_box(line, THOUGHT, &words);
                on_the_screen += 1;
            }
        });
        assert_eq!(on_the_screen, 3, "{words:?} in each window");
    }
}

/// The two lines under the meters a player meets: each task's, once a mark has been touched, and the word of the
/// loudspeakers. The developer's lines are laid with them.
#[test]
fn every_task_and_the_loudspeakers_word_stand_on_the_screen() {
    let desk = Desk::new();
    let steps = resistance_steps::all();
    let tasks = steps.iter().filter(|step| !step.is_pickup);
    let mut said = 0;
    for step in tasks {
        let mut run = RunState::new();
        run.resistance_mut().complete(1, true);
        let mut hud = Hud::new(HudSetup {
            is_debug: true,
            ..HudSetup::default()
        });
        let number = u32::try_from(step.index).expect("small");
        hud.hear(&Told::ResistanceContactAvailable(number), &run, &|_| None);
        let named = if step.header.is_empty() {
            step.title
        } else {
            step.header
        };
        let task = filled(texts::TASK_LINE, &[&named.to_lowercase()]);
        hud.hear(&Told::CityWentQuiet, &run, &|_| None);
        let mut lines = Vec::new();
        hold_the_hud_of(&desk, &mut hud, &run, &task, |line| {
            lines.push(line.words.clone());
        });
        assert!(lines.iter().any(|line| line.contains(&task)), "{task}");
        assert!(lines.iter().any(|line| line == texts::CITY_WENT_QUIET));
        said += 1;
    }
    assert!(said > 0);
}
