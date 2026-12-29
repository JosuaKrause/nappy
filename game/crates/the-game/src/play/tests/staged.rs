//! A scene stood by hand on the recorded city: what the root makes of each thing whoever reads a file says stands. The files
//! themselves are played in `scene-recipes`.

use super::whole_days::among;
use super::*;
use crate::play::staged::{CrowdOfAScene, SceneBegins, SceneDawn, Staged, StagedEvent, Stages};
use base::{Cell, CellRect};
use facts::map::marks_and_lights::TrafficSignals;
use facts::ways::road_closure::ClosureKind;
use facts::{
    AuthoredScene, CityDraft, CrowdLanes, EventPlan, PlanId, RegionPlan, RoadClosure, Stretch,
    Today,
};
use ports::{EventsAtHand as _, RouteBag};

/// What stands, the same whatever it is asked over.
struct ByHand {
    staged: Staged,
    pits: Vec<Cell>,
}

impl Stages for ByHand {
    fn emptied_pits(&self) -> &[Cell] {
        &self.pits
    }
    fn roofs(&self) -> Vec<(CellRect, Vec<(String, Cell)>)> {
        Vec::new()
    }
    fn stand(&self, _: &mut Today, _: SceneDawn<'_>) -> Result<Staged, Vec<String>> {
        Ok(self.staged.clone())
    }
}

/// She stands at `at` with nobody and nothing round her.
fn nothing_at(at: Vec2) -> ByHand {
    let staged = Staged {
        starts_at: at,
        facing: Vec2::DOWN,
        region: RegionPlan::new(),
        plans: Vec::new(),
        events: Vec::new(),
        posters: Vec::new(),
        column: None,
        crowd: CrowdOfAScene {
            is_out: false,
            is_the_citys: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
        },
        actors: Vec::new(),
        signal_time: 0.0,
        is_dark: false,
        sleep: 0.0,
        excitement: 0.0,
        route_bag: None,
        task: None,
    };
    ByHand {
        staged,
        pits: Vec::new(),
    }
}

/// The scene `says` makes, on the day of `query`, in the recorded city as `lays` leaves it.
fn stood(query: &str, lays: impl Fn(&mut CityDraft), says: impl Fn(&City, &mut ByHand)) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config(query);
    let mut draft = City::laid(4242, &config, &made, &mut RunTrace::new());
    lays(&mut draft);
    let city = City::on(draft.finish(), &made).expect("a city");
    let mut scene = nothing_at(city.map.stepping_out_position());
    says(&city, &mut scene);
    let run = run_of(4242, &config);
    let begins = Play::of_a_scene(plays(), config, made, run, city, &scene);
    let begins = begins.map(SceneBegins::into_parts);
    begins.unwrap_or_else(|why| panic!("{why:?}")).0
}

fn as_it_is(_: &mut CityDraft) {}

#[test]
fn nobody_is_in_the_parks_of_a_scene() {
    let day = play("day=1");
    assert!(
        day.city.park_people.places().next().is_some(),
        "as on a day"
    );
    let scene = stood("day=1", as_it_is, |_, _| {});
    assert!(scene.city.park_people.places().next().is_none());
}

#[test]
fn the_lights_stand_where_the_scene_says_and_are_out_in_the_dark() {
    let scene = stood("day=1", as_it_is, |_, scene| scene.staged.signal_time = 9.0);
    let mut lights = TrafficSignals::new(&scene.city.map);
    let head = lights.heads()[0].junction();
    let waits = |lights: &TrafficSignals| {
        [true, false].map(|vertical| lights.seconds_until_green(head, vertical))
    };
    assert_ne!(waits(&scene.city.signals), waits(&lights));
    lights.advance(9.0);
    assert_eq!(waits(&scene.city.signals), waits(&lights));
    assert!(scene.city.signals.is_powered());
    let dark = stood("day=1", as_it_is, |_, scene| scene.staged.is_dark = true);
    assert!(!dark.city.signals.is_powered());
}

#[test]
fn a_sheet_of_a_scene_is_whole_and_of_its_own_kind_on_its_tile() {
    let tile = Cell::new(40, 41);
    let scene = stood("day=9", as_it_is, |_, scene| {
        scene.staged.posters = vec![(tile, 2)];
    });
    let sheet = scene.run.posters().sheet_at(tile).expect("a sheet");
    assert_eq!(sheet.kind, 2);
    assert!(scene.run.posters().has_intact_sheet(tile));
}

#[test]
fn only_what_a_scene_closes_is_shut_and_its_fallen_trees_leave_their_pits() {
    let street = |city: &City| {
        *city
            .map
            .street_network()
            .segments()
            .first()
            .expect("a street")
    };
    let pit = Cell::new(12, 13);
    let open = stood("day=5", as_it_is, |_, _| {});
    assert!(open.day.streets.closures().is_empty());
    assert!(!open.city.today.is_tree_pit_emptied(pit));
    let closed = street(&open.city);
    let closes = |draft: &mut CityDraft| {
        draft.lay_a_scene(AuthoredScene {
            window: CellRect::at(Cell::ZERO, draft.laid().size_in_tiles()),
            closures: vec![RoadClosure::of_a_street(ClosureKind::Roadworks, closed)],
            ..AuthoredScene::default()
        });
    };
    let shut = stood("day=5", closes, |_, scene| scene.pits = vec![pit]);
    assert_eq!(shut.day.streets.closures().len(), 1);
    assert!(shut.city.today.is_tree_pit_emptied(pit));
    let blocks = |play: &Play| play.city.today.closed_tile_set().iter().count();
    assert!(blocks(&open) < blocks(&shut));
}

/// A piece of the city round her door, and nothing past it.
fn a_stretch(draft: &mut CityDraft) {
    let map = draft.laid();
    let home = map.home_tile();
    let shown = CellRect::at(home - Cell::ONE * 12, Cell::ONE * 24);
    let tiles = shown.cells().map(|tile| (tile, map.laid_tile(tile)));
    let stretch = Stretch {
        tiles: tiles.collect(),
        ..Stretch::default()
    };
    let window = CellRect::at(Cell::ZERO, map.size_in_tiles());
    draft.lay_a_scene(AuthoredScene {
        window,
        stretch: Some(stretch),
        ..AuthoredScene::default()
    });
}

#[test]
fn a_stretch_ends_in_walls() {
    let scene = stood("day=9", a_stretch, |_, _| {});
    let corner = scene.city.map.home_tile() - Cell::ONE * 12;
    let past = scene.city.map.grid().middle_of(corner + Cell::LEFT);
    let near = |at: Vec2| {
        let mut solid = Vec::new();
        let round = Rect::at(at, Vec2::ZERO).grow(4.0);
        scene.city.walls.solid_within(round, &mut solid);
        solid.len()
    };
    assert_eq!(near(past), 1);
    assert_eq!(near(scene.city.map.grid().middle_of(corner)), 0);
}

#[test]
fn a_crowd_of_the_whole_city_is_out_everywhere_and_a_days_only_round_her() {
    let farthest = |is_the_citys: bool| {
        let scene = stood("day=1", as_it_is, |_, scene| {
            scene.staged.crowd.is_out = true;
            scene.staged.crowd.is_the_citys = is_the_citys;
        });
        let her = scene.day.her.now().place;
        let bodies = scene.people.crowd().bodies();
        let bodies = bodies.iter();
        let all: Vec<f64> = bodies.map(|body| body.place.distance_to(her)).collect();
        assert!(!all.is_empty());
        all.into_iter().fold(0.0, f64::max)
    };
    let round_her = farthest(false);
    assert!(farthest(true) > round_her * 1.5, "{round_her}");
}

/// Who leaves a stretch comes in again at one of its own ends, not at the edge of a picture that has no street there.
#[test]
fn the_crowd_of_a_stretch_goes_round_in_the_stretch() {
    let mut scene = stood("day=1", a_stretch, |_, scene| {
        scene.staged.crowd.is_out = true;
    });
    let home = scene.city.map.home_tile();
    let shown = CellRect::at(home - Cell::ONE * 12, Cell::ONE * 24);
    let reach = tuning::TILE_SIZE as f64 * 17.0;
    let shown = scene.city.map.grid().rect_of(shown).grow(reach);
    for _ in 0..600 {
        scene.step(STEP, HerKeys::default());
    }
    let bodies = scene.people.crowd().bodies();
    assert!(!bodies.is_empty());
    let away: Vec<Vec2> = bodies.iter().map(|body| body.place).collect();
    let away: Vec<_> = away.iter().filter(|at| !shown.has_point(**at)).collect();
    assert!(away.is_empty(), "{away:?} of {}", bodies.len());
}

/// How many walls stand just past the west edge of the city.
fn walls_past_the_edge(scene: &Play) -> usize {
    let map = &scene.city.map;
    let end = map.grid().start_of(map.size_in_tiles());
    let mut solid = Vec::new();
    let past = Rect::at(Vec2::new(-4.0, end.y() * 0.5), Vec2::ZERO).grow(2.0);
    scene.city.walls.solid_within(past, &mut solid);
    solid.len()
}

#[test]
fn a_scene_of_the_whole_city_ends_in_the_worlds_walls_and_one_of_a_window_in_none() {
    let walls = |has_exterior: bool| {
        let shows = move |draft: &mut CityDraft| {
            draft.lay_a_scene(AuthoredScene {
                window: CellRect::at(Cell::ZERO, draft.laid().size_in_tiles()),
                has_exterior,
                ..AuthoredScene::default()
            });
        };
        walls_past_the_edge(&stood("day=1", shows, |_, _| {}))
    };
    assert_eq!(walls(false), 1);
    assert_eq!(walls(true), 0);
}

#[test]
fn an_event_a_scene_holds_stays_however_far_she_goes_and_any_other_is_streamed_out() {
    let is_there_once_she_is_far = |is_held: bool| {
        let mut scene = stood("day=1", as_it_is, |city, scene| {
            let row = city.rows.by_id("market_stall").expect("a row of the table");
            let at = scene.staged.starts_at + Vec2::new(100.0, 0.0);
            scene.staged.plans = vec![EventPlan::new(&row, at, &[])];
            scene.staged.events = vec![StagedEvent {
                name: "stall".to_owned(),
                at: 0,
                is_held,
                charges: false,
            }];
        });
        let far = scene.day.her.now().place + Vec2::new(2500.0, 0.0);
        scene.put_her(far);
        walk(&mut scene, Vec2::ZERO, 60);
        scene.events().living().of_plan(PlanId(0)).is_some()
    };
    assert!(is_there_once_she_is_far(true));
    assert!(!is_there_once_she_is_far(false));
}

/// A scene on the day of `query` whose file owes her route one thing, or nothing at all. She starts on the arterial's
/// sidewalk, which has room for something to come at her as she walks down it.
fn owing(query: &str, has_a_bag: bool) -> Play {
    stood(query, as_it_is, |city, scene| {
        scene.staged.starts_at = CrowdLanes::arterial_sidewalk(&city.map);
        let row = city.rows.by_id("cyclist").expect("a row of the table");
        scene.staged.route_bag = has_a_bag.then(|| RouteBag {
            marbles: vec![row],
            before: Vec::new(),
            owed: 1,
            first_after: Some(1000.0),
        });
    })
}

#[test]
fn a_scene_without_a_bag_is_sent_nothing_on_her_walk() {
    let is_sent = |has_a_bag: bool| {
        let mut scene = owing("day=1", has_a_bag);
        let row = scene
            .city
            .rows
            .by_id("cyclist")
            .expect("a row of the table");
        among(&mut scene, |events, among| {
            events.send_once(&row, 0.5, among)
        });
        walk(&mut scene, Vec2::DOWN, 90);
        let living = scene.events().living();
        let mut there = living.ids().iter().filter_map(|id| living.now(*id));
        there.any(|now| now.row.id() == "cyclist")
    };
    assert!(is_sent(true));
    assert!(!is_sent(false));
}

#[test]
fn a_scene_without_a_bag_is_owed_no_patrols_on_the_way_home() {
    let patrols = |has_a_bag: bool| {
        let mut scene = owing("day=8", has_a_bag);
        let before = scene.events().owed();
        among(&mut scene, |events, among| events.owe_the_return(among));
        scene.events().owed() - before
    };
    assert!(patrols(true) > 0);
    assert_eq!(patrols(false), 0);
}
