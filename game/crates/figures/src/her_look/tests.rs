//! Her figure: which picture at which step, where it stands, and the marks over her. Carried from
//! `tests/test_pushing_figure.gd`, `tests/test_carrying_figure.gd`, the two checks of the baby's cue in
//! `tests/test_danger.gd` and what `tests/test_stroller.gd` asks of her drawing.
//!
//! `draw()` itself lays her shadows through `paint::cast`, so these ask the three steps of it one by one.
//!
//! With them what `tests/test_visuals.gd` asks of the figures' own pictures: they stand on their ground, the wheels
//! end on the shoes' row, and no dark bar stands over the hood.

use super::*;
use base::{GroundShape, sixteen_direction};
use paint::FakePictures;
use rows::city_kit::drawn_art::{self, SOLID};

/// A table with every picture her look asks for, each 20 by 40.
fn table() -> FakePictures {
    let asked = HerLook::new(&FakePictures::default());
    let size = Vec2::new(20.0, 40.0);
    FakePictures(
        asked
            .missing()
            .iter()
            .map(|name| (name.clone(), size))
            .collect(),
    )
}

/// The mother at a walk, facing east at the origin, at the start of a step.
fn her() -> HerSeen {
    HerSeen {
        place_before: Vec2::ZERO,
        place: Vec2::ZERO,
        way: 0,
        facing: Vec2::new(1.0, 0.0),
        gait: 1.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: BabyCue::None,
        alert: Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

struct Rig {
    pictures: FakePictures,
    look: HerLook,
}

impl Rig {
    fn new() -> Self {
        let pictures = table();
        let look = HerLook::new(&pictures);
        assert!(look.missing().is_empty());
        Self { pictures, look }
    }

    fn name(&self, picture: Option<Picture>) -> &str {
        self.pictures.name(picture.expect("a picture").id)
    }

    /// The names of the parent's picture and of the stroller's.
    fn names(&self, her: &HerSeen) -> (&str, Option<&str>) {
        let posed = self.look.posed(her, 1.0);
        let stroller = posed.stroller.map(|(picture, _)| self.name(picture));
        (self.name(posed.parent), stroller)
    }

    fn parent(&self, her: &HerSeen) -> &str {
        self.names(her).0
    }

    fn figures(&self, her: &HerSeen) -> Vec<Drawn> {
        let posed = self.look.posed(her, 1.0);
        let mut list = DrawList::default();
        self.look
            .draw_figures(her, &posed, &self.pictures, &mut list);
        list.drawn().to_vec()
    }

    /// Each mark's picture, the middle of its lower edge and its tint.
    fn marks(&self, her: &HerSeen) -> Vec<(String, Vec2, Color)> {
        let mut list = DrawList::default();
        self.look
            .draw_marks(her, her.place, &self.pictures, &mut list);
        list.drawn()
            .iter()
            .map(|drawn| {
                let paint::Shape::Picture { picture, on, .. } = drawn.what else {
                    panic!("a mark is a picture");
                };
                assert_eq!(drawn.layer, Layer::Warning);
                let foot = on.position + Vec2::new(on.size.x() / 2.0, on.size.y());
                (self.pictures.name(picture).to_owned(), foot, drawn.tint)
            })
            .collect()
    }
}

#[test]
fn every_way_and_step_of_the_four_figures_has_a_picture_of_its_own() {
    let asked = HerLook::new(&FakePictures::default());
    let mut names = asked.missing().to_vec();
    let pushing = 16 * (1 + 32 + 8);
    let carrying = 8 * (1 + 32 + 32);
    let stroller = 14 * 3 + 2;
    let marks = 5;
    assert_eq!(names.len(), 2 * (pushing + carrying) + stroller + marks);
    names.sort_unstable();
    names.dedup();
    assert_eq!(names.len(), 2 * (pushing + carrying) + stroller + marks);
}

#[test]
fn standing_walking_and_running_are_three_sets_of_each_parent() {
    let rig = Rig::new();
    for (is_the_father, is_carrying, folder) in [
        (false, false, "mother"),
        (true, false, "father"),
        (false, true, "mother-carrying"),
        (true, true, "father-carrying"),
    ] {
        let mut her = her();
        (her.is_the_father, her.is_carrying) = (is_the_father, is_carrying);
        let named = |kind: &str| format!("illustrated/{folder}/{kind}");
        her.gait = 0.05;
        assert_eq!(rig.parent(&her), named("stand_east"));
        her.gait = 0.06;
        assert_eq!(rig.parent(&her), named("walk_east_0"));
        (her.gait, her.is_running) = (1.8, true);
        assert_eq!(rig.parent(&her), named("run_east_0"));
        assert_eq!(rig.names(&her).1.is_none(), is_carrying);
    }
}

#[test]
fn a_cycle_shows_every_picture_of_its_gait_in_order() {
    let rig = Rig::new();
    for (is_carrying, is_running, pictures) in [
        (false, false, 32),
        (false, true, 8),
        (true, false, 32),
        (true, true, 32),
    ] {
        let mut her = her();
        (her.is_carrying, her.is_running) = (is_carrying, is_running);
        let kind = if is_running { "run" } else { "walk" };
        for frame in 0..2 * pictures {
            // Less than half a picture past its own place, it still shows.
            her.stride = (f64::from(frame) + 0.4) / f64::from(pictures);
            let end = format!("/{kind}_east_{}", frame % pictures);
            assert!(rig.parent(&her).ends_with(&end), "{end}");
        }
    }
}

#[test]
fn going_over_to_a_run_keeps_the_step() {
    let rig = Rig::new();
    let mut her = her();
    (her.way, her.stride) = (4, 3.0 / 8.0);
    assert_eq!(rig.parent(&her), "illustrated/mother/walk_south_12");
    her.is_running = true;
    assert_eq!(rig.parent(&her), "illustrated/mother/run_south_3");
}

#[test]
fn planted_she_is_drawn_where_the_picture_that_shows_belongs() {
    let rig = Rig::new();
    let mut her = her();
    her.goes_in_a_cycle = Vec2::new(48.0, 0.0);
    // 0.3 of a cycle is 9.6 pictures: the tenth shows, whose place is 0.4 of a picture ahead.
    her.stride = 0.3;
    let posed = rig.look.posed(&her, 1.0);
    assert!((posed.off.x() - 0.6).abs() < 1e-5);
    assert_eq!(posed.parent_foot, posed.off + Vec2::new(0.0, 6.0));
    let (_, stroller_foot) = posed.stroller.expect("she pushes");
    assert_eq!(stroller_foot, posed.off + Vec2::new(27.0, 5.0));
    // Standing nothing of it, and the run pushing is not planted.
    her.gait = 0.0;
    assert_eq!(rig.look.posed(&her, 1.0).off, Vec2::ZERO);
    (her.gait, her.is_running) = (1.8, true);
    assert_eq!(rig.look.posed(&her, 1.0).off, Vec2::ZERO);
    // Carrying, the run is planted too.
    her.is_carrying = true;
    let posed = rig.look.posed(&her, 1.0);
    assert!((posed.off.x() - 0.6).abs() < 1e-5);
    assert_eq!(posed.parent_foot, posed.off + Vec2::new(0.0, 7.0));
}

#[test]
fn between_two_steps_a_planted_gait_is_between_them_and_the_run_pushing_is_not() {
    let rig = Rig::new();
    let mut her = her();
    (her.stride, her.covered_last_step) = (0.5, 0.5);
    (her.place_before, her.place) = (Vec2::new(10.0, 20.0), Vec2::new(14.0, 28.0));
    let posed = rig.look.posed(&her, 0.5);
    assert_eq!(posed.at, Vec2::new(12.0, 24.0));
    assert_eq!(rig.name(posed.parent), "illustrated/mother/walk_east_8");
    her.is_running = true;
    let posed = rig.look.posed(&her, 0.5);
    assert_eq!(posed.at, Vec2::new(12.0, 24.0));
    assert_eq!(rig.name(posed.parent), "illustrated/mother/run_east_4");
    her.is_carrying = true;
    let posed = rig.look.posed(&her, 0.5);
    assert_eq!(
        rig.name(posed.parent),
        "illustrated/mother-carrying/run_east_8"
    );
}

#[test]
fn the_wheels_take_the_next_picture_every_eight_px_and_none_from_an_end() {
    let rig = Rig::new();
    let mut her = her();
    let wheels = ["east", "east", "east_1", "east_2", "east"];
    for (rolled, named) in [0.0, 7.9, 8.0, 16.0, 24.0].into_iter().zip(wheels) {
        her.rolled = rolled;
        let name = format!("illustrated/stroller/{named}");
        assert_eq!(rig.names(&her).1, Some(name.as_str()));
    }
    for (way, named) in [(4, "south"), (12, "north")] {
        (her.way, her.rolled) = (way, 8.0);
        let name = format!("illustrated/stroller/{named}");
        assert_eq!(rig.names(&her).1, Some(name.as_str()));
    }
}

#[test]
fn the_stroller_is_drawn_first_only_going_up_the_screen() {
    let rig = Rig::new();
    let mut her = her();
    her.place = Vec2::new(5.0, 30.0);
    her.place_before = her.place;
    for way in 0..16 {
        her.way = way;
        let drawn = rig.figures(&her);
        let names: Vec<&str> = drawn
            .iter()
            .map(|drawn| match drawn.what {
                paint::Shape::Picture { picture, .. } => rig.pictures.name(picture),
                _ => panic!("a picture"),
            })
            .collect();
        assert_eq!(names.len(), 2);
        assert_eq!(names[0].contains("stroller"), way > 8, "way {way}");
        for drawn in drawn {
            // Both sort at her own place, whatever their lower edges are.
            assert_eq!((drawn.layer, drawn.feet), (Layer::Entities, 30.0));
            assert_eq!((drawn.tint, drawn.shine), (Color::WHITE, Shine::Plain));
        }
    }
    her.is_carrying = true;
    her.way = 6;
    assert_eq!(rig.figures(&her).len(), 1);
}

#[test]
fn the_stroller_stands_ahead_the_way_she_faces_the_same_to_both_sides() {
    let level = STROLLER_PLACES[0].y();
    let sign = |value: f64| (value * 100.0).round().partial_cmp(&0.0);
    for way in 0..16_usize {
        let place = STROLLER_PLACES[way];
        let angle = way as f64 * std::f64::consts::PI / 8.0;
        assert_eq!(sign(place.x()), sign(angles::cos(angle)), "way {way}");
        assert_eq!(
            sign(place.y() - level),
            sign(angles::sin(angle)),
            "way {way}"
        );
        let mirrored = STROLLER_PLACES[(24 - way) % 16];
        assert_eq!((mirrored.x(), mirrored.y()), (-place.x(), place.y()));
    }
}

#[test]
fn her_shadow_is_under_her_and_the_strollers_under_the_stroller() {
    let rig = Rig::new();
    let mut her = her();
    her.place = Vec2::new(100.0, 200.0);
    her.place_before = her.place;
    let ovals = |her: &HerSeen| -> Vec<Vec2> {
        let posed = rig.look.posed(her, 1.0);
        let (shadows, count) = rig.look.shadows(her, &posed);
        shadows[..count]
            .iter()
            .map(|shadow| match shadow {
                Shadow::Oval(on) => on.center(),
                Shadow::Rendered(..) => panic!("an oval"),
            })
            .collect()
    };
    assert_eq!(ovals(&her), [her.place, her.place + Vec2::new(27.0, -2.0)]);
    her.way = 4;
    assert_eq!(ovals(&her), [her.place, her.place + Vec2::new(0.0, 10.0)]);
    her.is_carrying = true;
    assert_eq!(ovals(&her), [her.place]);
}

#[test]
fn inside_a_house_nothing_of_her_is_drawn() {
    let rig = Rig::new();
    let mut her = her();
    (her.is_shown, her.alert) = (false, Alert::Now);
    let mut list = DrawList::default();
    rig.look.draw(&her, 1.0, &rig.pictures, &mut list);
    assert!(list.drawn().is_empty());
}

#[test]
fn coming_through_a_door_she_is_over_the_house_lit_as_she_comes_and_has_no_mark() {
    let rig = Rig::new();
    let mut her = her();
    let doorway = Rect::new(90.0, 150.0, 20.0, 50.0);
    (her.doorway, her.alert) = (Some(doorway), Alert::Now);
    let lit_at = |her: &mut HerSeen, y: f64| {
        her.place = Vec2::new(100.0, y);
        her.place_before = her.place;
        let drawn = rig.figures(her);
        for thing in &drawn {
            assert_eq!(thing.layer, Layer::Warning);
            assert_eq!(thing.shine, Shine::Doorway(doorway));
        }
        drawn[0].tint
    };
    assert_eq!(lit_at(&mut her, 120.0), INDOORS);
    assert_eq!(lit_at(&mut her, 175.0), INDOORS.lerp(Color::WHITE, 0.5));
    assert_eq!(lit_at(&mut her, 230.0), Color::WHITE);
    assert!(rig.marks(&her).is_empty());
}

#[test]
fn what_hangs_over_her_goes_dark_with_her_and_she_does_not() {
    let rig = Rig::new();
    let mut her = her();
    (her.in_the_dark, her.alert, her.cue) = (0.5, Alert::Soon, BabyCue::Asleep);
    let half = Color {
        r: 0.5,
        g: 0.5,
        b: 0.5,
        a: 0.5,
    };
    let marks = rig.marks(&her);
    assert_eq!(marks.len(), 2);
    assert!(marks.iter().all(|mark| mark.2 == half));
    assert!(
        rig.figures(&her)
            .iter()
            .all(|drawn| drawn.tint == Color::WHITE)
    );
}

#[test]
fn the_mark_over_her_flashes_and_faster_where_it_means_now() {
    let rig = Rig::new();
    let mut her = her();
    her.place = Vec2::new(10.0, 100.0);
    let shown = |her: &mut HerSeen, alert, phase| {
        (her.alert, her.alert_phase) = (alert, phase);
        rig.marks(her)
            .into_iter()
            .map(|mark| (mark.0, mark.1))
            .collect::<Vec<_>>()
    };
    let over_her = Vec2::new(10.0, 46.0);
    let soon = [("props/alert".to_owned(), over_her)];
    let now = [("props/alert_close".to_owned(), over_her)];
    assert_eq!(shown(&mut her, Alert::Soon, 0.1), soon);
    // 0.15 is 0.6 of a flash at four a second, and 1.05 flashes at seven.
    assert_eq!(shown(&mut her, Alert::Soon, 0.15), []);
    assert_eq!(shown(&mut her, Alert::Now, 0.15), now);
    assert_eq!(shown(&mut her, Alert::Now, 0.1), []);
    assert_eq!(shown(&mut her, Alert::None, 0.1), []);
}

#[test]
fn the_urgent_cues_flash_and_the_calm_ones_breathe() {
    let rig = Rig::new();
    let mut her = her();
    let at = Vec2::new(27.0, -2.0 - 36.0);
    for (cue, picture, padding, flashes) in [
        (BabyCue::Unsettled, "props/baby_fuss", 3.0, false),
        (BabyCue::NearlyCrying, "props/baby_cry", 7.0, true),
        (BabyCue::Asleep, "props/baby_zzz", 2.0, false),
        (BabyCue::Stirring, "props/baby_zzz", 2.0, true),
    ] {
        (her.cue, her.alert_phase) = (cue, 0.0);
        let marks = rig.marks(&her);
        assert_eq!(marks[0].0, picture);
        assert_eq!(marks[0].1, at + Vec2::new(0.0, padding));
        // A quarter of a second on: a breath is at its furthest.
        her.alert_phase = 0.25;
        let breath = if flashes { 0.0 } else { 2.0 };
        assert_eq!(rig.marks(&her)[0].1.y(), at.y() + padding + breath);
        // 0.56 of a flash at two a second still shows, 0.7 does not.
        her.alert_phase = 0.28;
        assert_eq!(rig.marks(&her).len(), 1);
        her.alert_phase = 0.35;
        assert_eq!(rig.marks(&her).is_empty(), flashes);
    }
    her.cue = BabyCue::None;
    assert!(rig.marks(&her).is_empty());
}

/// Her facing in the middle of one of the sixteen ways, with a mark up or not.
fn facing_way(way: u8, alert: Alert) -> HerSeen {
    let angle = f64::from(way) * std::f64::consts::TAU / 16.0;
    let mut her = her();
    her.way = way;
    her.facing = Vec2::new(angles::cos(angle), angles::sin(angle));
    her.alert = alert;
    her
}

#[test]
fn the_cue_steps_aside_only_for_a_mark_and_only_out_of_her_column() {
    let mut across = Vec::new();
    for way in 0..16 {
        let calm = facing_way(way, Alert::None);
        // Straight up or down the screen and the way to either side: the stroller is before or beyond her.
        let in_her_column = [3, 4, 5].contains(&(way % 8));
        assert_eq!(cue_aside(&calm), 0.0, "way {way}");
        // Over her head only where the stroller is below her on the screen.
        let lifted = in_her_column && calm.facing.y() > 0.0;
        assert_eq!(cue_lift(&calm) > BABY_CUE_LIFT, lifted, "way {way}");
        if lifted {
            let over_her = stroller_offset(&calm).y() - cue_lift(&calm);
            assert_eq!(over_her, -52.0);
        } else {
            assert_eq!(cue_lift(&calm), BABY_CUE_LIFT);
        }
        let marked = facing_way(way, Alert::Soon);
        assert_eq!(cue_aside(&marked) != 0.0, in_her_column, "way {way}");
        across.push((stroller_offset(&marked).x() + cue_aside(&marked)).abs());
    }
    // From straight down or up to a diagonal the cue comes in evenly and never goes out again on the way.
    for straight in [4_usize, 12] {
        assert_eq!(across[straight], BABY_CUE_ASIDE);
        for side in [1_usize, 15] {
            let beside = across[(straight + side) % 16];
            let diagonal = across[(straight + 2 * side) % 16];
            assert!(beside < across[straight] && beside > diagonal);
            assert!((beside - (across[straight] + diagonal) * 0.5).abs() < 1.0);
        }
    }
}

#[test]
fn carrying_the_cue_is_over_her_head_and_steps_to_one_shoulder() {
    for way in 0..8 {
        let mut her = facing_way(2 * way, Alert::None);
        (her.way, her.is_carrying) = (way, true);
        assert_eq!(cue_lift(&her), 52.0);
        assert_eq!(cue_aside(&her), 0.0);
        her.alert = Alert::Soon;
        assert_eq!(cue_aside(&her), BABY_CUE_ASIDE);
    }
}

#[test]
fn a_place_is_covered_by_her_picture_or_the_strollers() {
    let rig = Rig::new();
    let mut her = her();
    her.place = Vec2::new(100.0, 200.0);
    her.place_before = her.place;
    // Her picture stands 20 wide and 40 high on (100, 206), the stroller's on (127, 205).
    let area = |x, y| Rect::new(x, y, 4.0, 4.0);
    assert!(rig.look.covers(&her, 1.0, area(98.0, 166.5)));
    assert!(!rig.look.covers(&her, 1.0, area(98.0, 161.0)));
    assert!(rig.look.covers(&her, 1.0, area(134.0, 170.0)));
    assert!(!rig.look.covers(&her, 1.0, area(140.0, 170.0)));
    her.is_carrying = true;
    assert!(!rig.look.covers(&her, 1.0, area(134.0, 170.0)));
    // Between two steps she is where she is drawn.
    her.place_before = Vec2::new(100.0, 100.0);
    assert!(rig.look.covers(&her, 0.0, area(98.0, 90.0)));
    assert!(!rig.look.covers(&her, 1.0, area(98.0, 90.0)));
}

#[test]
fn drawn_she_lays_her_shadows_under_her_figures_and_her_marks_over_them() {
    let mut rig = Rig::new();
    // The oval is found where the shadows are cast, not where her figures are.
    let oval = (paint::SHADOW_OVAL_PICTURE.to_owned(), Vec2::new(32.0, 32.0));
    rig.pictures.0.push(oval);
    rig.look = HerLook::new(&rig.pictures);
    let mut seen = her();
    seen.alert = Alert::Soon;
    let mut list = DrawList::default();
    rig.look.draw(&seen, 1.0, &rig.pictures, &mut list);
    let layers: Vec<Layer> = list.drawn().iter().map(|drawn| drawn.layer).collect();
    let count = |layer| layers.iter().filter(|&&one| one == layer).count();
    assert_eq!(count(Layer::Shadows), 2, "{layers:?}");
    let figures = rig.figures(&seen).len();
    let marks = rig.marks(&seen).len();
    assert!(marks > 0);
    assert_eq!(layers.len(), 2 + figures + marks, "{layers:?}");
    seen.is_shown = false;
    let mut hidden = DrawList::default();
    rig.look.draw(&seen, 1.0, &rig.pictures, &mut hidden);
    assert!(hidden.drawn().is_empty());
}

/// What the whole of `draw()` lays over her house or her head, a share `between` of the way from one step to the next.
fn hung(rig: &Rig, her: &HerSeen, between: f64) -> Vec<(String, Vec2, Color)> {
    let mut list = DrawList::default();
    rig.look.draw(her, between, &rig.pictures, &mut list);
    list.drawn()
        .iter()
        .filter(|drawn| drawn.layer == Layer::Warning)
        .map(|drawn| {
            let paint::Shape::Picture { picture, on, .. } = drawn.what else {
                panic!("a picture");
            };
            let foot = on.position + Vec2::new(on.size.x() / 2.0, on.size.y());
            (rig.pictures.name(picture).to_owned(), foot, drawn.tint)
        })
        .collect()
}

#[test]
fn between_two_steps_the_mark_and_the_babys_cue_are_over_where_she_is_drawn() {
    let rig = Rig::new();
    let mut her = her();
    (her.alert, her.cue) = (Alert::Soon, BabyCue::Asleep);
    (her.place_before, her.place) = (Vec2::new(0.0, 100.0), Vec2::new(10.0, 120.0));
    // Halfway she is at (5, 110): the cue 27 px ahead over the stroller, the mark 54 px over her.
    let feet: Vec<(String, Vec2)> = hung(&rig, &her, 0.5)
        .into_iter()
        .map(|mark| (mark.0, mark.1))
        .collect();
    assert_eq!(
        feet,
        [
            ("props/baby_zzz".to_owned(), Vec2::new(32.0, 74.0)),
            ("props/alert".to_owned(), Vec2::new(5.0, 56.0)),
        ]
    );
}

#[test]
fn between_two_steps_a_door_lights_her_as_of_the_step() {
    let rig = Rig::new();
    let mut her = her();
    her.doorway = Some(Rect::new(90.0, 150.0, 20.0, 50.0));
    // The step has her at the door's lower edge, in full daylight, and halfway she is drawn halfway up it.
    (her.place_before, her.place) = (Vec2::new(100.0, 150.0), Vec2::new(100.0, 200.0));
    let drawn = hung(&rig, &her, 0.5);
    assert!(!drawn.is_empty());
    assert!(drawn.iter().all(|one| one.2 == Color::WHITE), "{drawn:?}");
}

#[test]
fn facing_straight_down_or_up_the_screen_the_cue_steps_to_one_and_the_same_side() {
    // She is put down facing exactly (0, 1), with nothing across at all to tell a side by.
    for (way, facing) in [(4, Vec2::DOWN), (12, Vec2::UP)] {
        let mut her = her();
        (her.way, her.facing, her.alert) = (way, facing, Alert::Soon);
        assert_eq!(cue_aside(&her), BABY_CUE_ASIDE, "way {way}");
    }
}

fn drawn_at_the_step(rig: &Rig, her: &HerSeen) -> Vec<Drawn> {
    let mut list = DrawList::default();
    rig.look.draw(her, 1.0, &rig.pictures, &mut list);
    list.drawn().to_vec()
}

fn with_an_oval() -> Rig {
    let mut rig = Rig::new();
    let oval = (paint::SHADOW_OVAL_PICTURE.to_owned(), Vec2::new(32.0, 32.0));
    rig.pictures.0.push(oval);
    rig.look = HerLook::new(&rig.pictures);
    rig
}

/// The ground of each shadow she lays.
fn shadow_grounds(rig: &Rig, her: &HerSeen) -> Vec<Rect> {
    drawn_at_the_step(rig, her)
        .iter()
        .filter(|drawn| drawn.layer == Layer::Shadows)
        .map(|drawn| match drawn.what {
            paint::Shape::Picture { on, .. } => on,
            _ => panic!("a picture"),
        })
        .collect()
}

#[test]
fn her_shadow_is_of_a_9_px_round_and_the_strollers_of_a_12_px_one_and_both_go_with_her_feet() {
    let rig = with_an_oval();
    let mut her = her();
    let round = |radius| GroundShape::point(radius).shadow_ovals(Vec2::ZERO)[0].size;
    let still = shadow_grounds(&rig, &her);
    assert_eq!(still.len(), 2);
    assert_eq!((still[0].size, still[1].size), (round(9.0), round(12.0)));
    // Planted, both lie where the picture that shows stands.
    (her.goes_in_a_cycle, her.stride) = (Vec2::new(48.0, 0.0), 0.3);
    let moved = shadow_grounds(&rig, &her);
    for (one, other) in still.iter().zip(&moved) {
        assert!((other.position.x() - one.position.x() - 0.6).abs() < 1e-4);
    }
    her.is_carrying = true;
    assert_eq!(shadow_grounds(&rig, &her).len(), 1);
}

#[test]
fn deep_in_a_house_she_is_dim_and_bluish() {
    let rig = Rig::new();
    let mut her = her();
    her.doorway = Some(Rect::new(-10.0, 0.0, 20.0, 50.0));
    let tint = rig.figures(&her)[0].tint;
    assert_eq!(tint, Color::new(0.3, 0.3, 0.38));
}

#[test]
fn a_doorway_of_no_ground_is_none() {
    let rig = Rig::new();
    let mut her = her();
    (her.doorway, her.alert) = (Some(Rect::default()), Alert::Soon);
    let drawn = rig.figures(&her);
    assert!(drawn.iter().all(|one| one.layer == Layer::Entities));
    assert!(drawn.iter().all(|one| one.shine == Shine::Plain));
    assert_eq!(rig.marks(&her).len(), 1);
}

#[test]
fn past_full_dark_what_hangs_over_her_is_gone_and_no_darker() {
    let rig = Rig::new();
    let mut her = her();
    (her.in_the_dark, her.alert) = (1.5, Alert::Soon);
    assert_eq!(
        rig.marks(&her)[0].2,
        Color::new(0.0, 0.0, 0.0).faded_to(0.0)
    );
}

#[test]
fn the_marks_sort_where_she_stands_however_high_they_hang() {
    let rig = Rig::new();
    let mut her = her();
    (her.place, her.place_before) = (Vec2::new(0.0, 90.0), Vec2::new(0.0, 90.0));
    (her.alert, her.cue) = (Alert::Soon, BabyCue::Asleep);
    let mut list = DrawList::default();
    rig.look
        .draw_marks(&her, her.place, &rig.pictures, &mut list);
    assert_eq!(list.drawn().len(), 2);
    assert!(list.drawn().iter().all(|drawn| drawn.feet == 90.0));
}

#[test]
fn a_flash_shows_for_a_little_over_half_of_its_time_four_times_a_second() {
    let rig = Rig::new();
    let mut her = her();
    her.alert = Alert::Soon;
    for (phase, is_shown) in [(0.135, true), (0.14, false), (0.245, false), (0.26, true)] {
        her.alert_phase = phase;
        assert_eq!(!rig.marks(&her).is_empty(), is_shown, "{phase}");
    }
}

#[test]
fn carrying_the_cue_hangs_over_her_own_place_34_px_to_the_side_of_a_mark() {
    let rig = Rig::new();
    let mut her = her();
    (her.is_carrying, her.cue) = (true, BabyCue::Asleep);
    assert_eq!(rig.marks(&her)[0].1, Vec2::new(0.0, -50.0));
    her.alert = Alert::Soon;
    assert_eq!(rig.marks(&her)[0].1, Vec2::new(34.0, -50.0));
}

/// The names of the pictures of the parents and the stroller: what her look asks of a table that has none.
fn figure_pictures() -> Vec<String> {
    let mut asked: Vec<String> = HerLook::new(&FakePictures::default())
        .missing()
        .iter()
        .filter(|name| name.starts_with("illustrated/"))
        .cloned()
        .collect();
    asked.sort();
    asked.dedup();
    asked
}

/// A parent, pushing the stroller or carrying the baby, and the stroller are drawn by the point of the ground they
/// stand on, which is the same few rows over the lower edge of every picture of a figure: a standing parent's shoes
/// and the stroller's wheels reach down to it.
#[test]
fn the_parents_and_the_stroller_stand_on_their_ground() {
    let names = figure_pictures();
    assert!(names.len() >= 1000, "only {} pictures", names.len());
    for named in names {
        let art = drawn_art::picture(&named);
        let shown = art
            .rect_within((0, 0, art.width(), art.height()), 3)
            .unwrap_or_else(|| panic!("{named} has nothing on it"));
        let is_stroller = named.starts_with("illustrated/stroller/");
        if !is_stroller && !named.contains("/stand_") {
            continue;
        }
        let below = if is_stroller {
            STROLLER_BELOW_THE_GROUND
        } else if named.contains("-carrying/") {
            CARRYING_BELOW_THE_GROUND
        } else {
            PUSHING_BELOW_THE_GROUND
        };
        assert!(
            shown.end().y() > (art.height() - below as i64) as f64,
            "{named} does not reach the ground it stands on: row {} of {}",
            shown.end().y(),
            art.height()
        );
    }
}

/// How far the lowest row of the picture `named` that is more than half covered ends from the picture's lower edge,
/// in px, up being negative.
fn solid_bottom(named: &str) -> f64 {
    let art = drawn_art::picture(named);
    let solid = art
        .rect_within((0, 0, art.width(), art.height()), SOLID)
        .expect("something solid");
    solid.end().y() - art.height() as f64
}

/// From the side the stroller's near wheels end on the row the parent's shoes end on, put down as the look puts the
/// two down (PLAYTEST-65).
#[test]
fn the_strollers_wheels_end_level_with_the_shoes() {
    for way in [0, 8] {
        let stroller = solid_bottom(&rows::picture_names::stroller_region(way as i64))
            + STROLLER_BELOW_THE_GROUND
            + STROLLER_PLACES[way].y();
        for parent in ["mother", "father"] {
            let named = format!(
                "illustrated/{parent}/stand_{}",
                sixteen_direction::WAYS[way]
            );
            let shoes = solid_bottom(&named) + PUSHING_BELOW_THE_GROUND;
            assert_eq!(
                stroller, shoes,
                "the wheels and the shoes of {named} end on two rows under the ground"
            );
        }
    }
}

/// Going south the stroller is drawn without its bar, which stood as a black edge over the hood (minty-hedgehog
/// #442): nothing in the hood's upper half is as dark as the bar is.
#[test]
fn no_dark_bar_stands_over_the_hood_going_south() {
    let art = drawn_art::picture(&rows::picture_names::stroller_region(4));
    let shown = art
        .rect_within((0, 0, art.width(), art.height()), 3)
        .expect("a stroller");
    let top = shown.position.y() as i64;
    let mut darkest = u8::MAX;
    for y in top..top + 8 {
        for x in 0..art.width() {
            if art.shows(x, y, SOLID) {
                let [r, g, b, _] = art.pixel(x, y);
                darkest = darkest.min(r.max(g).max(b));
            }
        }
    }
    assert!(
        f64::from(darkest) / 255.0 > 0.3,
        "something over the hood is as dark as the bar ({darkest} of 255)"
    );
}
