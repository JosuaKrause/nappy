//! The debug view over a real play, with every part in its place: that it changes nothing, that off it writes nothing, and
//! that each layer is handed what is the play's. What a layer makes of it is `frame-figures`' own suite's; which key turns it,
//! the page's.

use super::*;
use crate::play::tests::{play_with, plays, put, walk};
use base::Vec2;
use paint::Layer;
use ports::{FakePage, HerKeys};

/// Built with no channel, as the page tried out is.
const BUILD: BuildInfo = BuildInfo::handed_in(None, None, None);
const STEP: f64 = 1.0 / 30.0;

fn view_of(query: &str) -> DebugView {
    DebugView::new(&crate::run_config(query), &BUILD, true)
}

const NOW: At = At {
    now: 0.0,
    can_draw: true,
};

/// The picture of now with the debug view over it, the lines before it and all of them.
fn laid(debug: &mut DebugView, play: &mut Play) -> (Vec<Drawn>, Vec<Drawn>) {
    let before = play.draw(1.0).drawn().to_vec();
    debug.draw(play);
    let all = play.under_the_debug_view().0.drawn().to_vec();
    (before, all)
}

/// The lines one layer alone writes, `play` seen for as long as it was walked.
fn lines_of(layer: &str, play: &mut Play) -> Vec<Drawn> {
    let mut debug = view_of(&format!("layers={layer}"));
    debug.switches.start_without_the_readout();
    debug.a_walk_begins(play);
    let (before, all) = laid(&mut debug, play);
    all[before.len()..].to_vec()
}

fn everything(play: &mut Play) -> String {
    let day = play.day();
    let (her, baby) = (day.her().now().clone(), day.baby().now().clone());
    let left = day.seconds_left();
    let told = play.told().to_vec();
    let orders = play.carried_out().to_vec();
    let crowd = play.people().crowd().everybody();
    let crowd: Vec<_> = crowd.map(|body| body.now().clone()).collect();
    let living = play.events().living();
    let events = living.ids().iter().filter_map(|id| living.now(*id));
    let events: Vec<_> = events
        .map(|event| (event.id, event.place, event.phase))
        .collect();
    let list = play.draw(1.0);
    list.sort();
    let drawn = list.drawn().to_vec();
    format!("{her:?} {baby:?} {left} {told:?} {orders:?} {crowd:?} {events:?} {drawn:?}")
}

/// All seven layers, the map and the record, with a burst of pictures under way.
#[test]
fn a_day_with_everything_on_is_the_day_without() {
    let query = "day=6&meters=20,60";
    let (mut seen, mut plain) = (play_with(plays(), query), play_with(plays(), query));
    let mut debug = view_of("layers=1,2,3,5,6,7,map&framerecord=1");
    debug.a_walk_begins(&seen);
    let (mut page, mut figures) = (FakePage::default(), Figures::default());
    let clock = || 0.0;
    let b = ScreenInput::Key {
        key: Key::Sign('B'),
        is_down: true,
        is_repeat: false,
        has_modifier: false,
    };
    let fit = ScreenFit::of(base::screen::DESIGN_SIZE, false);
    let ways = [Vec2::DOWN, Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::ZERO];
    for step in 0..200 {
        let way = ways[step / 40];
        let keys = HerKeys { way, runs: false };
        debug.begin_the_picture(&clock, &mut figures);
        debug.hears((&b, true), (fit, NOW), &mut seen, &mut page);
        seen.step_timed(STEP, keys, &mut debug.timing(&clock));
        plain.step(STEP, keys);
        debug.a_step_was_taken((1.0, 0.0), &mut seen, &mut page);
        debug.follow_the_screens(Stands::Nothing, &seen);
        debug.see_the_picture(STEP, &seen, fit);
        debug.note_the_moment((Stands::Nothing, 0), 0, &seen);
        let (before, all) = laid(&mut debug, &mut seen);
        assert!(all.len() > before.len() + 1000, "all of it is on");
        assert_eq!(all[..before.len()], before, "and lies over the picture");
        let took = Took {
            now: 0.0,
            seconds: STEP,
            work_ms: 1.0,
            calls: 1,
            lines: 1,
            quads: 1,
        };
        debug.a_picture_is_drawn(took, &mut seen, &mut page);
        assert!(
            everything(&mut seen) == everything(&mut plain),
            "in step {step}"
        );
    }
}

/// The readout's figures of a second are those of its pictures: three calls to the card, five lines, seven pictures of two
/// triangles each.
#[test]
fn what_a_picture_took_is_what_the_readout_counts() {
    let mut play = play_with(plays(), "day=5");
    let mut debug = view_of("layers=4");
    debug.a_walk_begins(&play);
    let mut page = FakePage::default();
    let took = Took {
        now: 0.0,
        seconds: 1.0,
        work_ms: 2.0,
        calls: 3,
        lines: 5,
        quads: 7,
    };
    debug.a_step_was_taken((4.0, 0.0), &mut play, &mut page);
    debug.a_step_was_taken((3.0, 0.0), &mut play, &mut page);
    debug.a_picture_is_drawn(took, &mut play, &mut page);
    let costs = debug.watch.costs();
    assert_eq!((costs.draws, costs.objects, costs.primitives), (3, 5, 14));
    assert_eq!((costs.physics_ms, costs.process_ms), (4.0, 2.0));
}

/// Off, the picture is the game's and nothing is made for anybody.
#[test]
fn off_it_writes_and_keeps_nothing() {
    let mut play = play_with(plays(), "day=6");
    let mut debug = DebugView::new(&crate::run_config(""), &BUILD, false);
    debug.a_walk_begins(&play);
    let clock = || panic!("no clock is read for a record nobody keeps");
    for _ in 0..40 {
        play.step_timed(STEP, HerKeys::default(), &mut debug.timing(&clock));
        debug.follow_the_screens(Stands::Nothing, &play);
        debug.see_the_picture(STEP, &play, ScreenFit::of(Vec2::new(10.0, 10.0), false));
    }
    let (before, all) = laid(&mut debug, &mut play);
    assert_eq!(all, before);
    assert!(debug.says.is_empty() && debug.file(1, "now").is_none());
    assert!(!debug.timing(&clock).is_on());
}

#[test]
fn each_layer_of_the_city_is_handed_what_is_there() {
    let mut play = play_with(plays(), "day=9");
    walk(&mut play, Vec2::DOWN, 30);
    let (before, _) = laid(&mut view_of(""), &mut play);
    assert!(before.iter().all(|drawn| drawn.layer != Layer::Debug));

    let routes = play.day().streets.routes().expect("the day has some");
    let many: usize = routes
        .branches()
        .iter()
        .map(|branch| branch.routes.len())
        .sum();
    assert_eq!(lines_of("5", &mut play).len(), many);

    let living = play.events().living();
    let ways = living.ids().iter().filter_map(|id| living.now(*id));
    let ways = ways.filter(|now| now.ways.len() > 1).count();
    assert!(ways > 0);
    assert_eq!(lines_of("7", &mut play).len(), ways * 3);
}

/// Every owner of solid things has its own outlined, as her slide is handed them, and each shadow that is drawn has its line:
/// in every street she is put down in, and each owner has something in one of them.
#[test]
fn what_stops_her_and_what_casts_a_shadow_is_outlined_whoever_owns_it() {
    let mut play = play_with(plays(), "day=12");
    let everywhere = base::Rect::new(0.0, 0.0, 20_000.0, 20_000.0);
    let mut places: Vec<Vec2> = {
        let city = play.city();
        let living = play.events().living();
        let owners: [&dyn SolidThings; 5] = [
            &city.houses,
            &city.walls,
            &city.things,
            &city.dressing,
            living,
        ];
        let first = |owner: &dyn SolidThings| {
            let mut solid = Vec::new();
            owner.solid_within(everywhere, &mut solid);
            solid[0].at
        };
        owners.map(first).to_vec()
    };
    let somebody = play.people().crowd().everybody().next();
    places.push(somebody.expect("somebody is out").now().place);
    let (mut met, mut shaded) = ([false; 5], [false; 3]);
    for place in places {
        put(&mut play, place);
        walk(&mut play, Vec2::ZERO, 2);
        let view = play.draw(1.0).now().view;
        let city = play.city();
        let living = play.events().living();
        let owners: [&dyn SolidThings; 5] = [
            &city.houses,
            &city.walls,
            &city.things,
            &city.dressing,
            living,
        ];
        let mut solid = Vec::new();
        for (met, owner) in met.iter_mut().zip(owners) {
            let before = solid.len();
            owner.solid_within(view, &mut solid);
            *met |= solid.len() > before;
        }
        let strikes = play.people().crowd().everybody().map(|body| body.now());
        let strikes = strikes
            .filter(|car| matches!(car.id, ports::CrowdId::Car(_)))
            .filter(|car| car.speed >= base::tuning::CAR_STRIKE_MIN_SPEED)
            .count();
        // Hers and the stroller's beside them.
        let lines = lines_of("3", &mut play).len();
        assert_eq!(lines, solid.len() + strikes + 2);

        let cast = play.under_the_debug_view().2.clone();
        let drawn = play.draw(1.0).drawn();
        let mut all = 0;
        for (shaded, lines) in shaded.iter_mut().zip(cast) {
            let of_them = drawn[lines].iter();
            let many = of_them
                .filter(|drawn| drawn.layer == Layer::Shadows)
                .count();
            *shaded |= many > 0;
            all += many;
        }
        assert_eq!(lines_of("2", &mut play).len(), all + 2);
    }
    assert_eq!((met, shaded), ([true; 5], [true; 3]));
}

/// A walker she runs into gives out a burst, whose two levels are drawn beside the walker's own.
#[test]
fn a_startled_walker_has_two_levels_more() {
    let mut play = play_with(plays(), "day=5");
    walk(&mut play, Vec2::ZERO, 30);
    let startled = |play: &Play| {
        let mut bodies = play.people().crowd().everybody();
        bodies.any(|body| body.burst().is_some())
    };
    assert!(!startled(&play));
    let near = {
        let bodies = play.people().crowd().everybody();
        let mut walkers = bodies.filter(|body| matches!(body.now().id, ports::CrowdId::Walker(_)));
        walkers.next().expect("somebody is out").now().place
    };
    put(&mut play, near);
    for _ in 0..90 {
        walk(&mut play, Vec2::ZERO, 1);
        if startled(&play) {
            break;
        }
    }
    assert!(startled(&play), "somebody runs into her");
    let with = lines_of("1", &mut play).len();
    let (list, of, _) = play.under_the_debug_view();
    let crowd = of.people.crowd().everybody();
    let crowd: Vec<_> = crowd.map(|body| (body.now(), None)).collect();
    let before = list.drawn().len();
    view::fields(list, of.events.living(), &crowd, &of.now);
    let without = list.drawn().len() - before;
    assert!(with > without && without > 0, "{with} and {without}");
}

/// The escape's building has no map: one left on is not drawn there, takes no tap, and her way is not kept.
#[test]
fn in_the_building_the_map_is_neither_drawn_nor_tapped() {
    let mut play = play_with(plays(), "day=5");
    let mut debug = view_of("layers=map");
    debug.switches.start_without_the_readout();
    debug.a_walk_begins(&play);
    let (before, all) = laid(&mut debug, &mut play);
    assert!(all.len() > before.len() + 1000);
    debug.is_in_a_city = false;
    let (before, all) = laid(&mut debug, &mut play);
    assert_eq!(all, before);
    let fit = ScreenFit::of(base::screen::DESIGN_SIZE, false);
    let tap = ScreenInput::Down(ports::Pointer::Mouse, base::screen::DESIGN_SIZE * 0.5);
    let mut page = FakePage::default();
    let mut hears = |debug: &mut DebugView, play: &mut Play| {
        debug.hears((&tap, true), (fit, NOW), play, &mut page)
    };
    assert!(!hears(&mut debug, &mut play));
    debug.is_in_a_city = true;
    assert!(hears(&mut debug, &mut play), "in the city it does");
    assert!(!hears(&mut debug, &mut play), "and it is gone");
}

/// A name of the old game's folders is one a browser can save under, its kind of file added by the page.
#[test]
fn a_kept_pictures_name_has_no_folder_in_it() {
    assert_eq!(file_name("001-attempt1-asked.png"), "001-attempt1-asked");
    assert_eq!(
        file_name("asked/burst-7-001/frame-0001.png"),
        "burst-7-001-frame-0001"
    );
    assert_eq!(
        file_name("asked/burst-7-001/burst.json"),
        "burst-7-001-burst.json"
    );
}

/// **The building shows what the city shows, the debug view with it**, as in the old game: its fields are outlined and its
/// boxes traced there too.
#[test]
#[ignore = "a fault: the debug view lays none of its layers over the escape's building (start-escape=1, city 4242)"]
fn in_the_building_the_debug_view_lays_its_fields_and_boxes() {
    use crate::play::tests::escape as last_night;
    let mut play = last_night::escape("start-escape=1");
    last_night::continue_on(&mut play);
    walk(&mut play, Vec2::ZERO, 1);
    for layer in ["fields", "bodies"] {
        assert!(!lines_of(layer, &mut play).is_empty(), "no {layer}");
    }
}
