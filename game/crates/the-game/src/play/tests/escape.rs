//! The last night joined: the building with everything that lives in it, the way out into the city, and what each end of the
//! two sections makes of the run. The parts' own answers are their suites'.

use super::*;
use crate::front::{Front, Laid, Over, lay_the_picture};
use base::screen::DESIGN_SIZE;
use base::{BabyState, CityExit, DayResult, Ending, NoFrameTiming, OrderedSet};
use controls::Controls;
use escape_building::{Building, EscapeRoute};
use her::press_for;
use ports::ScreenFit;
use saves_and_counts::Walk;

/// A section the address asks for, behind its brief.
pub(crate) fn escape(query: &str) -> Play {
    let run = run_of(4242, &words::run_config(query));
    play_that(Opens::AtItsBrief, run, query)
}

/// A run that has earned the escape and stands in `section` of it, behind the brief.
fn run_in(section: Section, prepare: impl FnOnce(&mut RunState)) -> Play {
    let mut run = of_the_last_day(tuning::RESISTANCE_GOAL);
    run.facts_mut().set_escape_section(section as i64);
    prepare(&mut run);
    play_that(Opens::AtItsBrief, run, "")
}

fn of_the_last_day(tasks: i64) -> RunState {
    let mut run = run_of(4242, &words::run_config(""));
    run.header_mut().set_day(tuning::RUN_LENGTH_DAYS);
    run.resistance_mut().set_progress(tasks);
    if tasks == tuning::RESISTANCE_GOAL {
        run.resistance_mut().record_the_sabotage();
    }
    run
}

pub(crate) fn continue_on(play: &mut Play) -> day_flow::Step {
    let mode = play.flow().mode().number();
    play.go_on_from(mode)
}

pub(super) fn section(play: &Play) -> Section {
    play.day.spec.section_kind()
}

pub(super) fn at(play: &Play) -> Vec2 {
    play.day.her.now().place
}

pub(super) fn building(play: &Play) -> &Building {
    let indoors = play.indoors.as_ref().and_then(Indoors::walked);
    indoors.expect("she is in the building")
}

/// A step and its picture, as the page takes them.
pub(super) fn go(play: &mut Play, way: Vec2, runs: bool) {
    play.step(STEP, HerKeys { way, runs });
    play.go_through_the_doors(STEP);
    play.see_what_lands();
}

/// Every change of the save since this was asked last, by what it says of the walk.
fn written(play: &mut Play) -> Vec<Option<(Walk, i64)>> {
    let of = |due: Due| match due {
        Due::Write(walk, run) => Some((walk, run.facts().escape_section())),
        Due::Clear => None,
    };
    play.take_what_is_due().into_iter().map(of).collect()
}

/// She takes the building's way out from where she stands up to the city's brief, running where `runs`. Answers how many
/// seconds it took, or how she was lost.
pub(super) fn walk_out(play: &mut Play, runs: bool) -> Result<f64, String> {
    walk_the_legs(play, runs, usize::MAX)
}

/// The first `legs` of it, each up to the picture in which its door puts her down.
pub(super) fn walk_the_legs(play: &mut Play, runs: bool, legs: usize) -> Result<f64, String> {
    let here = building(play).clone();
    let fire = play.city().rows.building_fire().id();
    let plans = play.events().plans().plans();
    let fire = plans.iter().find(|plan| plan.row_id() == fire);
    let mut shut = OrderedSet::new();
    shut.insert(here.world_to_tile(fire.expect("the stairs burn").placed_at()));
    let mut took = 0.0;
    for leg in here
        .way_out(here.world_to_tile(at(play)), &shut)
        .into_iter()
        .take(legs)
    {
        let mut next = 1;
        for step in 0.. {
            assert!(
                step < 900,
                "she stands at {:?} for {:?}",
                at(play),
                leg.get(next)
            );
            let from = at(play);
            let way = if let Some(tile) = leg.get(next) {
                let off = here.tile_to_world(*tile) - from;
                if off.length() < 12.0 {
                    next += 1;
                }
                // On a flight a press goes along the slope, so what matters there is its side.
                let heading = if here.slope_dir_at(from) != 0 && off.x().abs() > 2.0 {
                    Vec2::new(off.x().signum(), 0.0)
                } else {
                    off.normalized()
                };
                press_for(&here, heading)
            } else {
                Vec2::ZERO
            };
            go(play, way, runs);
            took += STEP;
            if let Some(end) = play.end() {
                return Err(format!("{} at {:?}", end.loss_reason(), at(play)));
            }
            if at(play).distance_to(from) > 64.0 || section(play) == Section::City {
                break;
            }
        }
    }
    Ok(took)
}

/// The black of a door is the first thing on the glass of a picture as the page lays it: the meters' words and the pause
/// button lie over it, and so does whatever else is on the glass, the edge's badges among it.
fn the_black_lies_under_what_is_on_the_glass(play: &mut Play) {
    let made = play.made();
    let mut front = Front::new(play.config());
    front.hear(play);
    front.step(STEP, play, &mut NoFrameTiming);
    let mut controls = Controls::new(false, made.pictures());
    controls.match_the_pause(false);
    let laid = Laid {
        between: 1.0,
        share: 1.0,
        fit: ScreenFit::of(DESIGN_SIZE, false),
        over: Over::TheScreens,
    };
    let mut over = DrawList::default();
    let screens = (&mut front, &controls, None);
    let list = lay_the_picture(play, screens, laid, &made, &mut over).clone();
    let glass: Vec<&paint::Drawn> = list
        .drawn()
        .iter()
        .filter(|one| one.layer == Layer::Screen)
        .collect();
    let (black, over_it) = glass.split_first().expect("something is on the glass");
    let tint = black.tint;
    assert!(
        matches!(black.what, Shape::Filled(_)) && (tint.r, tint.g, tint.b) == (0.0, 0.0, 0.0),
        "the first on the glass is {black:?}"
    );
    assert!(tint.a > 0.0);
    let is_a_word = |one: &&paint::Drawn| matches!(one.what, Shape::Text { .. });
    assert!(over_it.iter().any(is_a_word), "the meters lie over it");
    let mut buttons = DrawList::default();
    let (her, rule) = (play.day.her.now(), play.config().ground_rule());
    controls.draw(Some(her), rule, laid.share, &mut buttons);
    assert!(!buttons.drawn().is_empty());
    let lies_over = |button| over_it.contains(&button);
    assert!(buttons.drawn().iter().all(lies_over), "so does the button");
}

#[test]
fn a_doors_black_in_the_building_lies_under_the_meters_and_the_controls() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    walk_the_legs(&mut play, false, 1).expect("the first door can be reached");
    the_black_lies_under_what_is_on_the_glass(&mut play);
}

/// Out of the building the black is still lifting as she is the player's again, in the dark city.
#[test]
fn the_black_of_the_way_out_lies_under_the_meters_and_the_controls() {
    let mut play = run_in(Section::Building, |_| {});
    continue_on(&mut play);
    walk_out(&mut play, false).expect("the way out can be walked");
    continue_on(&mut play);
    go(&mut play, Vec2::ZERO, false);
    assert_eq!(section(&play), Section::City);
    the_black_lies_under_what_is_on_the_glass(&mut play);
}

/// Nothing goes on behind a section's brief; she is the player's in the moment it is put down, the baby asleep on her arm.
#[test]
fn a_section_waits_behind_its_brief() {
    let mut play = escape("start-escape=1");
    assert_eq!(play.flow().mode(), Mode::Brief);
    let said = play.evening().expect("its brief stands").clone();
    assert_eq!(said.title, rows::texts::ESCAPE_BUILDING);
    assert!(play.is_the_evening_due() && said.offers_to_continue);
    let whole = play.day.seconds_left();
    for _ in 0..10 {
        go(&mut play, Vec2::LEFT, false);
    }
    let start = building(&play).start();
    assert_eq!((at(&play), play.day.seconds_left()), (start, whole));
    assert_eq!(continue_on(&mut play), day_flow::Step::Engage);
    assert!(play.is_she_walked());
    assert_eq!(play.day.baby.now().state, BabyState::Asleep);
    go(&mut play, Vec2::LEFT, false);
    assert!(at(&play).x() < start.x() && play.day.seconds_left() < whole);
}

/// Her own door is behind her in the building and the side door in the city, and no way home begins with the baby asleep. The
/// word `meters` is for the first walk from her door, and no section has it.
#[test]
fn a_section_begins_with_a_baby_that_sleeps_and_her_way_into_it() {
    for (section, facing) in [("1", Vec2::UP), ("city", Vec2::DOWN)] {
        let mut play = escape(&format!("start-escape={section}&meters=0,99"));
        continue_on(&mut play);
        let baby = play.day.baby.now();
        assert_eq!((baby.state, baby.excitement), (BabyState::Asleep, 0.0));
        assert_eq!(play.day.her.now().facing, facing, "{section}");
        assert_eq!(play.day().phase(), base::DayPhase::Walking);
    }
}

/// Every word of the address puts her down in its part, and the camera stays inside the building's bounds.
#[test]
fn the_address_begins_anywhere_in_the_escape() {
    let words = [
        "1",
        "stairwell:left",
        "stairwell:right",
        "floor:1",
        "lobby",
        "basement",
    ];
    let mut places = Vec::new();
    for word in words {
        let play = escape(&format!("start-escape={word}"));
        let here = building(&play);
        assert_eq!(Some(at(&play)), here.start_in(word), "{word}");
        assert!(
            here.camera_bounds().encloses(play.day.view().picture()),
            "{word}"
        );
        assert!(!places.contains(&at(&play)), "{word}");
        places.push(at(&play));
    }
    let play = escape("start-escape=city");
    assert_eq!(section(&play), Section::City);
    assert_eq!(at(&play), EscapeRoute::side_door(&play.city().map));
}

/// The city is lent nothing while she walks in the building, and draws nothing.
#[test]
fn the_building_is_drawn_and_no_street() {
    let mut play = escape("start-escape=lobby");
    continue_on(&mut play);
    go(&mut play, Vec2::ZERO, false);
    let list = picture(&mut play, 1.0);
    let all = names(&play, &list, "");
    assert!(names(&play, &list, "street").is_empty(), "{all:?}");
    assert!(list.now().light.r < 1.0, "it is gloomy");
}

/// From her own door through the smoke, down the stairs before the man and past the steam, running, and out: the exit's black
/// covers how the city is made, and its brief stands on it.
#[test]
fn she_gets_out_of_the_building_and_stands_in_the_dark_city() {
    let mut play = run_in(Section::Building, |_| {});
    assert_eq!(written(&mut play), [Some((Walk::Nothing, 1))]);
    continue_on(&mut play);
    assert_eq!(written(&mut play), [Some((Walk::Section, 1))]);
    let took = walk_out(&mut play, false).expect("the way out can be walked");
    assert!(took < play.day.spec.seconds_on_the_clock() / 2.0, "{took}");
    assert_eq!(
        (section(&play), play.flow().mode()),
        (Section::City, Mode::Brief)
    );
    assert_eq!(
        play.evening().expect("its brief").title,
        rows::texts::ESCAPE_CITY
    );
    assert_eq!(written(&mut play), [Some((Walk::Nothing, 2))]);
    assert!(play.told().contains(&Told::EscapeCityEntered));
    assert_eq!(at(&play), EscapeRoute::side_door(&play.city().map));
    assert!(!play.city.has_power() && play.counted()[0].walkers == 0);
    assert!(
        play.events().plans().plans().len() > 20,
        "the streets are not empty"
    );
    continue_on(&mut play);
    // Nothing burns by a lamp as drawn: no street lamp has any strength and nothing powered is drawn lit.
    let now = picture(&mut play, 1.0).now();
    assert!(!now.is_powered && now.lamps == 0.0, "{now:?}");
    let before = at(&play);
    walk(&mut play, Vec2::DOWN, 10);
    walk(&mut play, Vec2::UP, 10);
    walk(&mut play, Vec2::LEFT, 10);
    walk(&mut play, Vec2::RIGHT, 10);
    assert!(
        before != at(&play),
        "no wall of the building stands across the street"
    );
}

/// Won at a way out she goes on by herself, nothing reaches her there, and the last screen says which way lies behind her;
/// the run is over and well, and its save is gone.
#[test]
fn each_way_out_ends_the_run_well() {
    for exit in [CityExit::Tunnel, CityExit::Bridge] {
        let mut play = run_in(Section::City, |_| {});
        continue_on(&mut play);
        written(&mut play);
        let threshold = EscapeRoute::thresholds(&play.city().map)[&exit];
        put(&mut play, threshold);
        walk(&mut play, Vec2::ZERO, 1);
        assert_eq!(play.end().and_then(|end| end.exit), Some(exit));
        assert_eq!(play.run().header().ending(), Ending::Good);
        assert_eq!(written(&mut play), [None]);
        assert!(play.told().contains(&Told::EscapeOut(exit)));
        assert!(!play.is_the_evening_due(), "she is on her way");
        let ticks = play.run().header().play_seconds();
        for step in 0.. {
            assert!(step < 600, "she never gets in");
            if play.is_the_evening_due() {
                break;
            }
            go(&mut play, Vec2::ZERO, false);
        }
        let on = (at(&play) - threshold).y();
        assert!(
            if exit == CityExit::Tunnel {
                on < -32.0
            } else {
                on > 32.0
            },
            "{on}"
        );
        assert_eq!(play.run().header().play_seconds(), ticks);
        assert_eq!(play.day.baby.now().state, BabyState::Asleep);
        let said = play.evening().expect("the last screen");
        let behind = rows::texts::FINALE_BODY.iter().find(|(of, _)| *of == exit);
        assert_eq!(
            Some(said.body_prose.as_str()),
            behind.map(|(_, words)| *words)
        );
        assert_eq!(continue_on(&mut play), day_flow::Step::RestartRun);
    }
}

/// A lost section costs nothing in a run with nerves to spare and is tried again from its own start, behind its brief, with
/// the same night and the same events.
#[test]
fn a_lost_section_is_tried_again() {
    for kind in [Section::Building, Section::City] {
        let mut play = run_in(kind, |_| {});
        continue_on(&mut play);
        let (start, nerves) = (at(&play), play.run().header().nerves());
        let plans = play.events().plans().plans().len();
        walk(&mut play, Vec2::DOWN, 12);
        written(&mut play);
        lose_to_crying(&mut play);
        assert_eq!(play.flow().mode(), Mode::SectionLost);
        assert_eq!(play.run().header().nerves(), nerves);
        assert_eq!(written(&mut play), [Some((Walk::Nothing, kind as i64))]);
        let said = play.evening().expect("it is said why");
        assert!(said.tells_of_a_loss && said.body.starts_with(play.day.spec.title()));
        for _ in 0..300 {
            go(&mut play, Vec2::ZERO, false);
        }
        assert!(play.is_the_evening_due(), "the beat is over");
        assert_eq!(continue_on(&mut play), day_flow::Step::RetrySection);
        assert_eq!((play.flow().mode(), section(&play)), (Mode::Brief, kind));
        assert_eq!((at(&play), play.end()), (start, None));
        assert_eq!(play.events().plans().plans().len(), plans);
        assert_eq!(play.day.baby.now().state, BabyState::Asleep);
    }
}

/// The baby cries, as it does in a step where something upsets it to the last.
pub(crate) fn lose_to_crying(play: &mut Play) {
    let told = [Told::BabyStateChanged(BabyState::Crying)];
    let city = play.city.now();
    play.day.hear(&told, city, &mut play.run, &mut play.trace);
    play.settle_the_day();
    play.hold_the_loss();
}

/// A hard run pays for each and ends badly on its last.
#[test]
fn a_hard_run_loses_its_last_nerve_in_the_escape() {
    let mut play = run_in(Section::Building, |run| {
        run.choose_mode(true, &mut RunTrace::new());
        run.header_mut().set_nerves(1);
    });
    continue_on(&mut play);
    written(&mut play);
    lose_to_crying(&mut play);
    assert_eq!(play.flow().mode(), Mode::RunOver);
    assert_eq!(play.run().header().ending(), Ending::Bad);
    assert_eq!(written(&mut play), [None], "nothing is left to go on with");
    assert_eq!(continue_on(&mut play), day_flow::Step::ShowEnding);
    let said = play.evening().expect("the ending");
    assert!(said.tells_of_a_loss && !said.offers_to_continue);
}

/// The last day leads into the escape with every task done, and to an ending of its own with one too few.
#[test]
fn the_last_day_won_leads_where_the_tasks_lead() {
    let mut play = play_of(of_the_last_day(tuning::RESISTANCE_GOAL), "");
    written(&mut play);
    win(&mut play);
    assert_eq!(play.end().map(|end| end.result), Some(DayResult::Won));
    assert_eq!(play.flow().mode(), Mode::IntoEscape);
    assert_eq!(play.run().header().ending(), Ending::None);
    let building = Section::Building as i64;
    assert_eq!(
        written(&mut play),
        [Some((Walk::Nothing, building))],
        "the section stands in it already"
    );
    assert_eq!(continue_on(&mut play), day_flow::Step::ReloadScene);

    let mut play = play_of(of_the_last_day(tuning::RESISTANCE_GOAL - 1), "");
    written(&mut play);
    win(&mut play);
    assert_eq!(play.flow().mode(), Mode::RunOver);
    assert_eq!(play.run().header().ending(), Ending::Neutral);
    assert_eq!(written(&mut play), [None]);
}

/// Behind the title over a run that was closed in the escape nothing moves either, and the title leads to the brief.
#[test]
fn a_run_saved_in_the_escape_waits_behind_the_title() {
    let mut run = of_the_last_day(tuning::RESISTANCE_GOAL);
    run.facts_mut().set_escape_section(Section::City as i64);
    let mut play = play_that(Opens::AtTheTitle, run, "");
    let before = picture(&mut play, 1.0).drawn().len();
    walk(&mut play, Vec2::ZERO, 30);
    assert_eq!(picture(&mut play, 1.0).drawn().len(), before);
    assert!(play.day.seconds_left() >= play.day.spec.seconds_on_the_clock());
    let at_no_cost = saves_and_counts::TakenUp {
        cost_a_nerve: false,
        went_back_to_the_checkpoint: false,
        writes_the_dawn: false,
    };
    play.open_the_brief(at_no_cost);
    assert_eq!(
        (play.flow().mode(), section(&play)),
        (Mode::Brief, Section::City)
    );
}

/// The view is held to the building's own bounds, whatever she does at its rim.
#[test]
fn the_view_stays_inside_the_building() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let bounds = building(&play).camera_bounds();
    for corner in [bounds.position, bounds.end()] {
        put(&mut play, corner);
        go(&mut play, Vec2::ZERO, false);
        assert!(bounds.grow(0.5).encloses(play.day.view().picture()));
    }
}

/// An explosion in the streets lights the night over them and shakes her view, and the light runs down again.
#[test]
fn a_bomb_in_the_streets_lights_the_night() {
    let mut play = run_in(Section::City, |_| {});
    continue_on(&mut play);
    let dark = picture(&mut play, 1.0).now().light;
    let bomb = |play: &Play| {
        play.told().iter().find_map(|told| match told {
            Told::EventActivated(id, "finale_explosion") => Some(*id),
            _ => None,
        })
    };
    for step in 0.. {
        assert!(step < 1800, "no bomb in a minute");
        walk(&mut play, Vec2::ZERO, 1);
        if bomb(&play).is_some() {
            break;
        }
    }
    let (mut brightest, mut shaken) = (dark, false);
    for _ in 0..30 {
        let before = play.her_view(1.0);
        walk(&mut play, Vec2::ZERO, 1);
        let light = picture(&mut play, 1.0).now().light;
        brightest = if light.r > brightest.r {
            light
        } else {
            brightest
        };
        shaken |= play.her_view(1.0) != before;
    }
    assert!(brightest.r > dark.r + 0.05, "{brightest:?} over {dark:?}");
    assert!(shaken, "she feels it");
    let mut night = play.blast.clone();
    let is_dark_again = (0..90).any(|_| {
        night.step(STEP);
        night.light() <= 0.0
    });
    assert!(is_dark_again);
}

/// The same bombs' light on every try: far flashes come by the run's own draws.
#[test]
fn the_far_flashes_of_the_streets_are_the_runs_own() {
    let lights = || {
        let mut play = run_in(Section::City, |_| {});
        continue_on(&mut play);
        let mut lights = Vec::new();
        for _ in 0..900 {
            play.blast.step(STEP);
            lights.push(play.blast.light());
        }
        lights
    };
    let first = lights();
    assert!(
        first.iter().any(|light| *light > 0.0),
        "the night has far flashes"
    );
    assert_eq!(lights(), first);
}

/// A bang outside is seen in the building's windows in the step it is told in.
#[test]
fn a_bang_outside_is_seen_in_the_windows() {
    let mut play = escape("start-escape=lobby");
    continue_on(&mut play);
    go(&mut play, Vec2::ZERO, false);
    let dark = picture(&mut play, 1.0).now().light;
    play.told.clear();
    play.told.push(Told::BangOutside);
    play.light_what_went_off(0);
    assert_ne!(picture(&mut play, 1.0).now().light, dark);
}

/// Everything in the building is there from the first step on, wherever in it she is: the rat of the basement runs while she
/// stands at her door.
#[test]
fn what_is_in_the_basement_lives_while_she_is_at_her_door() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let living = play.events.living();
    let is_rat = |id: &facts::EventId| {
        living
            .now(*id)
            .is_some_and(|event| event.row.id() == "alley_mouse")
    };
    assert!(living.ids().iter().any(is_rat));
}

/// The basement gives nothing back and the lobby does.
#[test]
fn the_baby_feels_the_floor_of_the_building() {
    let after = |part: &str| {
        let mut play = escape(&format!("start-escape={part}"));
        continue_on(&mut play);
        play.day.baby.set_meters(tuning::METER_MAX, 40.0);
        for _ in 0..15 {
            go(&mut play, Vec2::LEFT, false);
        }
        play.day.baby.now().excitement
    };
    assert!(after("basement") >= 40.0);
    assert!(after("lobby") < 39.0, "{}", after("lobby"));
}

/// Near the fire its light lies on her, and nowhere else.
#[test]
fn the_fire_shines_on_her() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let row = play.city().rows.building_fire().id();
    let plans = play.events().plans().plans();
    let fire = plans.iter().find(|plan| plan.row_id() == row);
    let fire = fire.expect("the stairs burn").placed_at();
    let tint = |play: &mut Play| {
        let list = picture(play, 1.0);
        let pictures = &play.made.pictures;
        let mut hers = list.drawn().iter().filter(|drawn| match drawn.what {
            Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
                pictures.name(picture).contains("carrying")
            }
            _ => false,
        });
        hers.next().expect("she is drawn").tint
    };
    let far = tint(&mut play);
    put(&mut play, fire + Vec2::new(0.0, 40.0));
    let near = tint(&mut play);
    assert_ne!((near.r, near.g, near.b), (far.r, far.g, far.b));
}

/// The room's light lies over everything in it but a rim, which keeps its glow's color; what hangs over her keeps its own
/// color beside the fire, whose light is on her alone.
#[test]
fn a_rim_and_what_hangs_over_her_are_not_colored_by_the_fire() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let row = play.city().rows.building_fire().id();
    let plans = play.events().plans().plans();
    let fire = plans.iter().find(|plan| plan.row_id() == row);
    let fire = fire.expect("the stairs burn").placed_at();
    put(&mut play, fire + Vec2::new(0.0, 40.0));
    for _ in 0..30 {
        go(&mut play, Vec2::ZERO, false);
        play.light_the_rims(STEP);
    }
    let glow = play.rims_now().first().expect("the fire costs her").1.color;
    let list = picture(&mut play, 1.0);
    let light = list.now().light;
    let rim = list.drawn().iter();
    let mut rim = rim.filter(|one| matches!(one.shine, paint::Shine::Halo(_)));
    let rim = rim.next().expect("a rim").tint;
    for (rim, light, glow) in [
        (rim.r, light.r, glow.r),
        (rim.g, light.g, glow.g),
        (rim.b, light.b, glow.b),
    ] {
        assert!((rim * light - glow).abs() < 1.0e-5, "{rim} {light} {glow}");
    }
    let pictures = &play.made.pictures;
    let mut sleeps = list.drawn().iter().filter(|one| match one.what {
        Shape::Picture { picture, .. } => pictures.name(picture) == "props/baby_zzz",
        _ => false,
    });
    let over_her = sleeps.next().expect("the baby sleeps").tint;
    assert_eq!((over_her.r, over_her.b), (1.0, 1.0));
}

/// The basement's steam thins out over its grate once it has blown its time.
#[test]
fn a_vent_that_stops_leaves_its_last_puffs_in_the_picture() {
    let mut play = escape("start-escape=basement");
    continue_on(&mut play);
    let plans = play.events().plans().plans().iter();
    let mut vents = plans.filter(|plan| plan.row_id() == "basement_steam");
    let vent = vents.next().expect("it steams").placed_at();
    put(&mut play, vent + Vec2::new(0.0, 60.0));
    let mut seen = Vec::new();
    for _ in 0..300 {
        go(&mut play, Vec2::ZERO, false);
        let list = picture(&mut play, 1.0);
        seen.extend(names(
            &play,
            &list,
            "illustrated/escape-basement/steam_end_",
        ));
    }
    seen.dedup();
    assert!(
        seen.len() >= 15,
        "all of them, one after the other: {seen:?}"
    );
}

/// The last night has begun where the last day hands over to it, and not where a page comes back to it.
#[test]
fn the_escape_is_told_to_have_begun_once() {
    let begun = |opens| {
        let mut run = of_the_last_day(tuning::RESISTANCE_GOAL);
        run.facts_mut().set_escape_section(Section::Building as i64);
        let mut play = play_that(opens, run, "");
        let told = play.take_what_was_told();
        told.iter()
            .filter(|told| **told == Told::EscapeBegun)
            .count()
    };
    assert_eq!((begun(Opens::AtItsBrief), begun(Opens::AtTheTitle)), (1, 0));
}

/// What the controls cover of the picture is told to a section that begins in the game that runs.
#[test]
fn the_city_knows_what_the_controls_cover() {
    let mut play = run_in(Section::City, |_| {});
    let corners = [
        Rect::new(0.0, 500.0, 200.0, 220.0),
        Rect::new(1080.0, 500.0, 200.0, 220.0),
    ];
    play.cover(&corners);
    play.begin_the_section(Section::City);
    assert_eq!(play.day.covered, Some(corners));
}

/// A door puts her down behind it at once and holds her there while the black goes, and with the man after her it takes her
/// back as soon as she turns to it.
#[test]
fn a_door_holds_her_and_takes_her_back_from_the_man() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    walk_the_legs(&mut play, false, 3).expect("nobody has caught her yet");
    let behind = at(&play);
    assert!(play.day.her.now().hold.detained_for > 0.0);
    assert_eq!(
        play.her_view(0.0),
        play.her_view(1.0),
        "a cut, and no slide"
    );
    assert!(play.events.living().is_chased(play.day.her.now()));
    while play.day.her.now().hold.detained_for > 0.0 {
        go(&mut play, Vec2::ZERO, false);
    }
    for _ in 0..30 {
        go(&mut play, Vec2::UP, true);
        if at(&play).distance_to(behind) > 64.0 {
            return;
        }
    }
    panic!("the door lets her stand before him at {:?}", at(&play));
}

/// A baby that wakes in the escape and sleeps again owes her no way home, and what it walks over is no street of a day.
#[test]
fn nothing_of_a_walk_home_is_owed_in_the_streets() {
    let mut play = run_in(Section::City, |_| {});
    continue_on(&mut play);
    let owed = play.events().owed();
    let nearly_asleep = tuning::METER_MAX - 0.5;
    let too_loud = tuning::EXCITEMENT_WAKE_THRESHOLD + 5.0;
    play.day.baby.set_meters(nearly_asleep, too_loud);
    walk(&mut play, Vec2::LEFT, 1);
    assert_eq!(play.day.baby.now().state, BabyState::Awake);
    play.day.baby.set_meters(nearly_asleep, 0.0);
    let mut slept = false;
    for _ in 0..90 {
        walk(&mut play, Vec2::LEFT, 1);
        slept |= play.told().contains(&Told::ReturnBegan);
        assert!(!play.told().contains(&Told::RoadEntered));
    }
    assert!(slept, "it goes to sleep again");
    assert!(
        play.events().owed() <= owed,
        "no patrol is owed on a way home"
    );
}

/// Each section stands in the log under its own words.
#[test]
fn the_log_names_each_section() {
    for (section, title, start) in [
        (
            Section::Building,
            rows::texts::ESCAPE_BUILDING,
            "entered the building",
        ),
        (Section::City, rows::texts::ESCAPE_CITY, "entered the city"),
    ] {
        let lines = run_in(section, |_| {}).take_lines();
        assert!(lines.iter().any(|line| line.contains(title)), "{lines:?}");
        assert!(lines.iter().any(|line| line.contains(start)), "{lines:?}");
        assert!(
            !lines.iter().any(|line| line.contains("city seed")),
            "{lines:?}"
        );
    }
}

/// What comes again by its own clock does so in the building: the bombs fall outside while she stands at her door.
#[test]
fn the_bombs_fall_by_their_own_clock() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let mut bombs = 0;
    for _ in 0..1800 {
        go(&mut play, Vec2::ZERO, false);
        let is_bomb = |told: &&Told| matches!(told, Told::EventActivated(_, "finale_explosion"));
        bombs += play.told().iter().filter(is_bomb).count();
    }
    assert!(bombs > 1, "{bombs} in a minute");
}

/// The sheets of the days before still hang in the escape's streets, and she tears none of them down, so nobody comes for one.
#[test]
fn no_sheet_is_torn_in_the_escape() {
    let mut run = super::play("day=14").run().clone();
    run.facts_mut().set_escape_section(Section::City as i64);
    let mut play = play_that(Opens::AtItsBrief, run, "");
    continue_on(&mut play);
    let walls = play.city().papered.tiles().into_iter();
    let hung = walls.filter(|tile| play.run().posters().sheet_at(*tile).is_some());
    let hung: Vec<_> = hung.take(4).collect();
    assert_eq!(hung.len(), 4);
    for tile in hung {
        let before_it = play.city().map.grid().middle_of(tile);
        put(&mut play, before_it);
        for _ in 0..90 {
            walk(&mut play, Vec2::UP, 1);
            assert!(!play.told().contains(&Told::PosterTorn));
        }
    }
    assert!(play.end().is_none());
}

/// The wall that lies in the street is gone from its house.
#[test]
fn a_fallen_wall_is_seen_in_its_house() {
    let mut play = run_in(Section::City, |_| {});
    let plans = play.events().plans().plans().iter();
    let walls = plans.filter(|plan| plan.row_id() == "collapsed_frontage");
    let places: Vec<Vec2> = walls.map(facts::EventPlan::placed_at).collect();
    let shows_a_gap = |place: Vec2| {
        put(&mut play, place);
        let list = picture(&mut play, 1.0);
        !names(&play, &list, "illustrated/house-falls/gap").is_empty()
    };
    assert!(places.into_iter().any(shows_a_gap));
}

/// How long the word `daylight` makes a day says nothing of the escape, which is no share of one.
#[test]
fn the_escapes_clock_is_no_share_of_a_day() {
    for section in ["1", "city"] {
        let left = |word: &str| {
            escape(&format!("start-escape={section}{word}"))
                .day
                .seconds_left()
        };
        assert_eq!(left("&daylight=0.1"), left(""), "{section}");
    }
}

/// What shone on the last try is out as the next one begins: behind its brief nothing costs her anything.
#[test]
fn no_rim_is_left_of_a_lost_try() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let row = play.city().rows.building_fire().id();
    let plans = play.events().plans().plans();
    let fire = plans.iter().find(|plan| plan.row_id() == row);
    let fire = fire.expect("the stairs burn").placed_at();
    put(&mut play, fire + Vec2::new(0.0, 40.0));
    for _ in 0..30 {
        go(&mut play, Vec2::ZERO, false);
        play.light_the_rims(STEP);
    }
    assert!(!play.rims_now().is_empty(), "the fire costs her");
    lose_to_crying(&mut play);
    for _ in 0..300 {
        go(&mut play, Vec2::ZERO, false);
    }
    assert_eq!(continue_on(&mut play), day_flow::Step::RetrySection);
    assert!(play.rims_now().is_empty());
}

/// Getting out of the escape the address asked for ends no run: it was none's. A lost section costs there what it costs.
#[test]
fn the_escape_on_demand_ends_no_run() {
    let mut play = escape("start-escape=city");
    continue_on(&mut play);
    let threshold = EscapeRoute::thresholds(&play.city().map)[&CityExit::Bridge];
    put(&mut play, threshold);
    walk(&mut play, Vec2::ZERO, 1);
    assert_eq!(play.flow().mode(), Mode::Epilogue);
    let header = play.run().header();
    assert_eq!((header.ending(), header.day()), (Ending::None, 1));
}

/// The log knows no street while she is in the building, though it lies on the same places as the city's.
#[test]
fn the_log_says_the_buildings_floor_and_no_street() {
    let mut play = escape("start-escape=lobby");
    continue_on(&mut play);
    let mut lines = Vec::new();
    for step in 0..240 {
        let way = if step % 200 < 150 {
            Vec2::ZERO
        } else {
            Vec2::LEFT
        };
        go(&mut play, way, false);
        lines.append(&mut play.take_lines());
    }
    let stood = lines.iter().find(|line| line.contains("stood still"));
    let stood = stood.unwrap_or_else(|| panic!("{lines:?}"));
    assert!(stood.contains("the building's floor"), "{stood}");
}

/// What is planned for the streets round her stands there before she sets out, behind the brief, and no street near her waits
/// for its draw.
#[test]
fn what_is_round_her_stands_there_behind_the_brief() {
    let play = run_in(Section::City, |_| {});
    let (her, living) = (at(&play), play.events().living());
    let reach = living.stream_radius();
    let plans = play.events().plans().plans().iter();
    let near = plans.filter(|plan| plan.placed_at().distance_to(her) < reach / 2.0);
    let near = near.count();
    assert!(near > 3, "{near} round her");
    assert!(living.ids().len() >= near, "{near} are planned there");
    assert_eq!(play.events().undrawn_within(her, reach), 0);
}

/// The log tells a try from the one before it.
#[test]
fn the_log_says_that_a_lost_section_begins_again() {
    let mut play = escape("start-escape=city");
    continue_on(&mut play);
    let begins = |play: &mut Play, how: &str| {
        let lines = play.take_lines();
        lines
            .iter()
            .any(|line| line.contains(&format!("{how} the city at")))
    };
    assert!(begins(&mut play, "entered"));
    lose_to_crying(&mut play);
    continue_on(&mut play);
    assert!(begins(&mut play, "restarted"));
}

/// **The curbs of the walk's streets are yellow**, so the way out is read from the ground, and again on the section's next
/// try.
#[test]
fn the_curbs_of_the_way_out_are_yellow_on_every_try() {
    let mut play = run_in(Section::City, |_| {});
    for tried in 0..2 {
        continue_on(&mut play);
        let list = picture(&mut play, 1.0);
        let curbs = names(&play, &list, "illustrated/ground/curb");
        let marked = curbs.iter().any(|name| name.ends_with("_on_the_route"));
        assert!(marked, "try {tried}: {curbs:?}");
        lose_to_crying(&mut play);
        for _ in 0..600 {
            if play.flow().mode() != Mode::Walking {
                break;
            }
            walk(&mut play, Vec2::ZERO, 1);
        }
        play.begin_the_section(Section::City);
    }
}

/// **The roadblocks of the dark city are the army's and their men guardsmen, whichever way the escape begins**: from the
/// address on a run of day 1, and from the run that earned it on its last day.
#[test]
fn the_armys_roadblocks_and_guardsmen_stand_whichever_way_the_escape_begins() {
    let by_address = escape("start-escape=city");
    let by_the_run = run_in(Section::City, |_| {});
    assert!(by_address.run().header().day() < by_the_run.run().header().day());
    for mut play in [by_address, by_the_run] {
        continue_on(&mut play);
        let mut plans = play.events().plans().plans().iter();
        let band = plans.find(|plan| plan.row_id() == "roadblock");
        let band = band.expect("the night stands a roadblock").placed_at();
        put(&mut play, band + Vec2::new(0.0, 100.0));
        walk(&mut play, Vec2::ZERO, 3);
        let list = picture(&mut play, 1.0);
        let pieces = names(&play, &list, "illustrated/barrier-kit/");
        let is_the_armys = |name: &String| name.contains("/army_");
        assert!(
            !pieces.is_empty() && pieces.iter().all(is_the_armys),
            "{pieces:?}"
        );
        assert!(!names(&play, &list, "illustrated/guard/").is_empty());
        assert!(names(&play, &list, "illustrated/policeman/").is_empty());
    }
}
