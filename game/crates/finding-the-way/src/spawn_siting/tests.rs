//! A yard of sidewalk 60 tiles by 40 with her near its middle, far enough from every edge that the whole view and a
//! start just out of sight on every side are inside the map.

use super::*;
use crate::drawn_ground::{Ground, TILE, middle, tiles};
use base::{CellRect, CitySizes, Disc, StreetLattice};
use facts::{CityDraft, CityNow, HeldFor, Today};

/// What the thing sent at her draws about its feet: a figure, taller than it is wide.
const BOX: Rect = Rect::new(-10.0, -40.0, 20.0, 44.0);
const HER: Cell = Cell::new(40, 20);

fn her() -> Vec2 {
    middle(HER.x, HER.y)
}

fn yard(walls: &[CellRect]) -> Ground {
    Ground::yard(60, 40, walls)
}

fn view_about(at: Vec2) -> SeenGround {
    SeenGround::around(at)
}

fn walker() -> Mover {
    Mover::on_foot(9.0)
}

fn ask(mover: Option<Mover>) -> StartAsk {
    StartAsk {
        her: her(),
        drawing: BOX,
        mover,
        in_sight: false,
    }
}

/// What the resistance asks of a tile: ground alone, for somebody on foot.
fn of_ground(drawing: Rect) -> StartAsk {
    StartAsk {
        drawing,
        ..ask(None)
    }
}

fn region(walled: &[CellRect], discs: &[(Vec2, f64)]) -> SitingRegion {
    SitingRegion {
        walled_alleys: walled.to_vec(),
        discs: discs
            .iter()
            .map(|&(at, radius)| Disc::new(at, radius))
            .collect(),
    }
}

fn allows(
    siting: &SpawnSiting,
    ground: &Ground,
    view: &SeenGround,
    rule: StartRule,
    asked: &StartAsk,
    at: Vec2,
) -> bool {
    let world = ground.now();
    siting.allows(
        Sight {
            world: &world,
            view,
        },
        &[rule],
        asked,
        at,
    )
}

/// `rule` of `asked` at `at`, on `ground` seen from over her, with no region.
fn passes(ground: &Ground, rule: StartRule, asked: &StartAsk, at: Vec2) -> bool {
    let siting = SpawnSiting::default();
    allows(&siting, ground, &view_about(her()), rule, asked, at)
}

#[test]
fn legal_ground_leaves_out_walls_walled_alleys_held_streets_and_what_is_off_the_map() {
    let mut ground = yard(&[CellRect::new(31, 30, 1, 1)]);
    let walled = CellRect::new(10, 30, 2, 4);
    let siting = SpawnSiting::new(region(&[walled], &[]));
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let legal =
        |ground: &Ground, rule, x, y| allows(&siting, ground, &view, rule, &asked, middle(x, y));
    let (usual, held) = (StartRule::LegalGround, StartRule::GroundEvenIfHeld);
    assert!(legal(&ground, usual, 30, 30));
    assert!(!legal(&ground, usual, 31, 30), "a building");
    assert!(!legal(&ground, usual, 10, 30) && !legal(&ground, held, 10, 30));
    assert!(!legal(&ground, usual, -3, 5) && !legal(&ground, held, -3, 5));
    let street = ground
        .map
        .street_network()
        .segment_containing(Cell::new(30, 30))
        .map(|segment| segment.key())
        .or_else(|| {
            (0..60).find_map(|x| {
                let tile = Cell::new(x, 30);
                let segment = ground.map.street_network().segment_containing(tile)?;
                Some(segment.key())
            })
        })
        .expect("the yard has a street");
    let tile = (0..40)
        .flat_map(|y| (0..60).map(move |x| Cell::new(x, y)))
        .find(|&tile| {
            let segment = ground.map.street_network().segment_containing(tile);
            segment.is_some_and(|segment| segment.key() == street)
        })
        .expect("the street has a tile");
    assert!(legal(&ground, usual, tile.x, tile.y));
    ground.today.hold_segment(street, HeldFor::Closure);
    assert!(!legal(&ground, usual, tile.x, tile.y));
    assert!(legal(&ground, held, tile.x, tile.y));
}

/// The guard of a mark that has none stands nowhere (`Vec2::INF`), which has no tile: he is asked about her picture alone,
/// and nothing of him is in it. On the game's own lattice, whose tiles are not all as wide.
#[test]
fn a_place_that_is_nowhere_is_asked_about_her_picture_and_no_tile() {
    let lattice = std::rc::Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let line = ".".repeat(9);
    let map = CityDraft::drawn(&lattice, &[&line, &line, &line])
        .expect("letters it knows")
        .finish();
    let today = Today::new(&map);
    let world = CityNow {
        map: &map,
        today: &today,
    };
    let view = view_about(her());
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let asked = of_ground(BOX);
    let rules = [StartRule::DrawingOffTheView];
    assert!(SpawnSiting::default().allows(sight, &rules, &asked, Vec2::INF));
}

/// What the resistance asks of every tile it places on: legal ground she can walk onto today.
#[test]
fn a_soft_seal_and_a_body_leave_ground_legal_and_shut_it_to_her() {
    let mut ground = yard(&[]);
    let (open, sealed, body) = (Cell::new(30, 30), Cell::new(31, 30), Cell::new(32, 30));
    ground.today.seal_soft_tile(sealed);
    ground.body(&[body]);
    let asked = of_ground(BOX);
    for (tile, is_open) in [(open, true), (sealed, false), (body, false)] {
        let at = middle(tile.x, tile.y);
        assert!(passes(&ground, StartRule::LegalGround, &asked, at));
        assert_eq!(passes(&ground, StartRule::OpenToIt, &asked, at), is_open);
    }
}

#[test]
fn open_where_legal_answers_as_open_to_it_on_legal_ground() {
    // One tile of park: ground to walk on, and none of the street a car keeps to.
    let mut rows = vec![".".repeat(60); 40];
    rows[30].replace_range(33..34, ",");
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut ground = Ground::drawn(&rows);
    let (open, sealed, body) = (Cell::new(30, 30), Cell::new(31, 30), Cell::new(32, 30));
    let park = Cell::new(33, 30);
    ground.today.seal_soft_tile(sealed);
    ground.body(&[body]);
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let on_foot = of_ground(BOX);
    let car = ask(Some(Mover::vehicle(0.0)));
    for asked in [on_foot, car] {
        for tile in [open, sealed, body, park, Cell::new(-1, 3)] {
            let at = world.tile_to_world(tile);
            let whole = siting.allows(sight, &[StartRule::OpenToIt], &asked, at);
            let short = siting.is_open_where_legal(sight, &asked, tile);
            if world.in_bounds(tile) {
                assert_eq!(short, whole, "{tile:?}");
            }
        }
    }
    assert!(siting.is_open_where_legal(sight, &on_foot, open));
    assert!(!siting.is_open_where_legal(sight, &on_foot, sealed));
    assert!(!siting.is_open_where_legal(sight, &car, body));
    assert!(siting.is_open_where_legal(sight, &car, sealed));
    assert!(siting.is_open_where_legal(sight, &on_foot, park));
    assert!(!siting.is_open_where_legal(sight, &car, park));
    let bare = facts::OpenGround::new(base::GroundRule::shipped());
    let sight = Sight {
        world: &bare,
        view: &view,
    };
    assert!(siting.is_open_where_legal(sight, &on_foot, open));
}

#[test]
fn just_out_of_sight_is_out_of_it_and_a_step_nearer_shows() {
    let ground = yard(&[]);
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let above = siting.just_out_of_sight(sight, BOX, her(), Vec2::UP);
    assert!(above.y() + BOX.end().y() < view.picture.position.y() + 0.001);
    let asked = ask(None);
    assert!(passes(&ground, StartRule::OutOfSight, &asked, above));
    assert!(!passes(
        &ground,
        StartRule::OutOfSight,
        &asked,
        above + Vec2::DOWN * 6.0
    ));
}

/// A drawing small enough to be out of the view nearer her than the view's half height still counts as in sight
/// there.
#[test]
fn nothing_is_out_of_sight_nearer_her_than_the_views_half_height() {
    let off_to_one_side = view_about(her() + Vec2::RIGHT * 2000.0);
    let least = offscreen::min_boundary();
    let out = |distance: f64, drawing: Rect| {
        is_out_of_sight(
            &off_to_one_side,
            drawing,
            her(),
            her() + Vec2::UP * distance,
        )
    };
    for drawing in [BOX, Rect::default()] {
        assert!(!out(least - 1.0, drawing));
        assert!(out(least - 0.25, drawing) && out(least, drawing));
    }
}

/// What a thing is placed out of is the view grown by the margin the drawn camera can stand off the noted place; the
/// covered corners count as part of it, since what is there is drawn.
#[test]
fn a_thing_is_placed_out_of_the_view_grown_by_its_margin() {
    let ground = yard(&[]);
    let corner = Rect::at(her() + Vec2::new(250.0, 110.0), Vec2::new(70.0, 70.0));
    let view = SeenGround {
        margin: 6.0,
        covered: Some([corner, corner]),
        ..view_about(her())
    };
    let siting = SpawnSiting::default();
    let off = |rule, asked: &StartAsk, at| allows(&siting, &ground, &view, rule, asked, at);
    let asked = ask(None);
    let edge = view.picture.end().x();
    for (at, is_off) in [(edge + 5.0, false), (edge + 7.0, true)] {
        let at = Vec2::new(at, her().y());
        assert_eq!(off(StartRule::OffTheView, &asked, at), is_off);
    }
    let under_a_thumb = view.picture.end() - Vec2::ONE * 4.0;
    assert!(!view.sees(under_a_thumb));
    assert!(!off(StartRule::OffTheView, &asked, under_a_thumb));
    let blind = SeenGround {
        picture: Rect::default(),
        margin: 6.0,
        covered: None,
    };
    assert!(allows(
        &siting,
        &ground,
        &blind,
        StartRule::OffTheView,
        &asked,
        her()
    ));
    assert!(allows(
        &siting,
        &ground,
        &blind,
        StartRule::DrawingOffTheView,
        &asked,
        her()
    ));
}

#[test]
fn a_drawing_is_off_the_view_as_a_whole_and_one_that_draws_nothing_is_its_feet() {
    let ground = yard(&[]);
    let tall = of_ground(Rect::new(-14.0, -48.0, 28.0, 52.0));
    let point = of_ground(Rect::default());
    let edge = view_about(her()).picture.end().y();
    let feet = Vec2::new(her().x(), edge + 8.0);
    let off = |asked: &StartAsk, at| passes(&ground, StartRule::DrawingOffTheView, asked, at);
    assert!(passes(&ground, StartRule::OffTheView, &tall, feet));
    assert!(!off(&tall, feet), "drawn above his feet, he is on the view");
    assert!(off(&point, feet));
    assert!(off(&tall, Vec2::new(her().x(), edge + 60.0)));
    assert!(!off(&tall, her()));
}

/// The center and the four corners of its box, at every place round the view's edge, for boxes of several sizes.
#[test]
fn a_drawing_is_on_the_view_by_its_center_and_corners_wherever_it_stands() {
    let view = view_about(her());
    let whole = view.picture;
    let boxes = [
        BOX,
        Rect::new(-3.0, -3.0, 6.0, 6.0),
        Rect::new(-80.0, -120.0, 160.0, 130.0),
        Rect::new(5.0, 9.0, 31.0, 17.0),
    ];
    for drawing in boxes {
        let half = drawing.size * 0.5;
        let mut y = whole.position.y() - 200.0;
        while y <= whole.end().y() + 200.0 {
            let mut x = whole.position.x() - 200.0;
            while x <= whole.end().x() + 200.0 {
                let feet = Vec2::new(x, y);
                let center = feet + drawing.center();
                let is_on = [
                    center,
                    center + half,
                    center - half,
                    center + Vec2::new(half.x(), -half.y()),
                    center + Vec2::new(-half.x(), half.y()),
                ]
                .iter()
                .any(|&corner| whole.has_point(corner));
                assert_eq!(draws_on_the_view(&view, drawing, feet), is_on, "{feet:?}");
                x += 7.0;
            }
            y += 7.0;
        }
    }
}

#[test]
fn a_run_at_her_is_refused_through_a_body_of_the_wall_and_clear_only_over_open_ground() {
    let mut ground = yard(&[]);
    let siting = SpawnSiting::new(region(&[], &[(her() + Vec2::UP * 100.0, 20.0)]));
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let above = her() + Vec2::UP * 220.0;
    let beside = her() + Vec2::LEFT * 340.0;
    let boundary = |ground: &Ground, at| {
        allows(
            &siting,
            ground,
            &view,
            StartRule::ClearOfTheBoundary,
            &asked,
            at,
        )
    };
    assert!(!boundary(&ground, above));
    assert!(boundary(&ground, beside));
    assert!(passes(&ground, StartRule::ClearRun, &asked, beside));
    ground.body(&tiles(36, 20, 1, 1));
    assert!(
        !passes(&ground, StartRule::ClearRun, &asked, beside),
        "on the line"
    );
    assert!(
        !passes(&ground, StartRule::ClearRun, &asked, middle(36, 20)),
        "nor from in it"
    );
}

/// Only a body that could stand in a run at her is asked: one no further from her than the start beside her and its
/// own radius.
#[test]
fn a_body_of_the_wall_further_off_than_a_run_at_her_is_not_asked() {
    let view = view_about(her());
    let beside = beside_distance(&view, BOX, her());
    let runs = |middle: Vec2| {
        let siting = SpawnSiting::new(region(&[], &[(middle, 20.0)]));
        siting.runs_through(her() + Vec2::UP * 900.0, her(), her(), beside)
    };
    assert!(runs(her() + Vec2::UP * (beside + 20.0)));
    assert!(!runs(her() + Vec2::UP * (beside + 21.0)));
}

/// On open ground the nearest tile below her and out of sight is his start, straight below her.
#[test]
fn one_comes_out_of_the_block_across_the_street() {
    let mut ground = yard(&[]);
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let across = |ground: &Ground| {
        let world = ground.now();
        siting.across_the_street(
            Sight {
                world: &world,
                view: &view,
            },
            &asked,
        )
    };
    let found = across(&ground);
    assert!(found.y() > her().y() && found.x() == her().x(), "{found:?}");
    assert!(passes(&ground, StartRule::OutOfSight, &asked, found));
    assert!(passes(&ground, StartRule::ReachesHer, &asked, found));
    assert!(!passes(
        &ground,
        StartRule::OutOfSight,
        &asked,
        found + Vec2::UP * TILE
    ));
    ground.body(&tiles(0, HER.y + 1, 60, 1));
    assert_eq!(across(&ground), Vec2::INF);
}

/// The first bearing whose start has a clear run at her; walled above and below, the next beside her; and none where
/// no legal start has one.
#[test]
fn the_first_bearing_with_a_clear_run_is_taken() {
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let search = |ground: &Ground, bearings: &[Vec2], may_walk_round| {
        let world = ground.now();
        let sight = Sight {
            world: &world,
            view: &view,
        };
        siting.start_out_of_sight(sight, &asked, bearings, may_walk_round)
    };
    let bearings = [Vec2::UP, Vec2::DOWN, Vec2::RIGHT, Vec2::LEFT];
    let above_shut = yard(&[CellRect::new(37, 17, 7, 1)]);
    let found = search(&above_shut, &bearings, false).expect("below her");
    assert!(found.at.y() > her().y());
    assert!(found.clear && !found.beside && !found.across);
    let both_shut = yard(&[CellRect::new(37, 17, 7, 1), CellRect::new(37, 23, 7, 1)]);
    let found = search(&both_shut, &bearings, false).expect("beside her");
    assert!(found.clear && found.beside && !found.across);
    assert_eq!(found.at.y(), her().y());
    assert_eq!(search(&both_shut, &bearings[..2], false), None);
}

/// With no clear run from below her, one whose own chase comes round to her stands across the street; one from above
/// does not.
#[test]
fn one_below_her_may_walk_round_to_her() {
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let slant = Vec2::new(-0.5, 1.0).normalized();
    let ground = yard(&[CellRect::new(35, 23, 4, 1)]);
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let at = siting.just_out_of_sight(sight, BOX, her(), slant);
    assert!(!passes(&ground, StartRule::ClearRun, &asked, at));
    assert!(passes(&ground, StartRule::ReachesHer, &asked, at));
    assert_eq!(
        siting.start_out_of_sight(sight, &asked, &[slant], false),
        None
    );
    let found = siting.start_out_of_sight(sight, &asked, &[slant], true);
    let across = Start {
        at,
        clear: false,
        beside: false,
        across: true,
    };
    assert_eq!(found, Some(across));
    let ground = yard(&[CellRect::new(35, 17, 4, 1)]);
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let up = Vec2::new(-0.5, -1.0).normalized();
    let at = siting.just_out_of_sight(sight, BOX, her(), up);
    assert!(passes(&ground, StartRule::ReachesHer, &asked, at));
    assert_eq!(siting.start_out_of_sight(sight, &asked, &[up], true), None);
}

/// It comes only down a way that crosses her view and is open until it is level with her.
#[test]
fn a_thing_comes_to_her_only_down_an_open_way() {
    let mut ground = yard(&[]);
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let asked = ask(Some(walker()));
    let comes = |ground: &Ground, asked: &StartAsk, at: Vec2| {
        let world = ground.now();
        siting.comes_to_her(
            Sight {
                world: &world,
                view: &view,
            },
            asked,
            at,
            Vec2::DOWN,
        )
    };
    let above = {
        let world = ground.now();
        siting.just_out_of_sight(
            Sight {
                world: &world,
                view: &view,
            },
            BOX,
            her(),
            Vec2::UP,
        )
    };
    let further = above + Vec2::UP * (2.0 * TILE);
    assert!(comes(&ground, &asked, above) && comes(&ground, &asked, further));
    let beside = further + Vec2::RIGHT * (view.picture.size.x() * 0.5 + TILE);
    assert!(
        !comes(&ground, &asked, beside),
        "a line beside her view never does"
    );
    let below = ground.now().world_to_tile(above) + Cell::DOWN;
    for body in [below, below + Cell::DOWN * 2, HER + Cell::UP] {
        let owner = ground.body(&[body]);
        assert!(!comes(&ground, &asked, above), "a body at {body:?}");
        assert!(!comes(&ground, &asked, further));
        ground.today.release_obstruction(owner);
    }
    ground.body(&[HER + Cell::DOWN]);
    assert!(
        comes(&ground, &asked, above),
        "one behind her does not stop it"
    );
    let close = StartAsk {
        her: her() + Vec2::DOWN * (TILE * 0.5 - 1.0),
        ..asked
    };
    assert!(
        comes(&ground, &close, above),
        "nor with her back right against it"
    );
}

#[test]
fn over_open_ground_every_rule_about_the_ground_says_yes() {
    let siting = SpawnSiting::default();
    let view = view_about(her());
    let bare = facts::OpenGround::new(base::GroundRule::shipped());
    let sight = Sight {
        world: &bare,
        view: &view,
    };
    let rules = [
        StartRule::LegalGround,
        StartRule::GroundEvenIfHeld,
        StartRule::OpenToIt,
        StartRule::ClearRun,
        StartRule::ReachesHer,
    ];
    assert!(siting.allows(sight, &rules, &ask(None), her() + Vec2::UP * 100.0));
}

/// A search takes no start that is not legal ground, that is on the view, or that a body of the wall stands before.
#[test]
fn a_search_holds_every_start_to_its_rules() {
    let ground = yard(&[]);
    let view = view_about(her());
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    let asked = ask(Some(walker()));
    let above = SpawnSiting::default().just_out_of_sight(sight, BOX, her(), Vec2::UP);
    let search = |siting: &SpawnSiting, asked: &StartAsk| {
        siting.start_out_of_sight(sight, asked, &[Vec2::UP], false)
    };
    assert!(search(&SpawnSiting::default(), &asked).is_some());
    let tile = world.world_to_tile(above);
    let walled = SpawnSiting::new(region(&[CellRect::new(tile.x, tile.y, 1, 1)], &[]));
    assert_eq!(search(&walled, &asked), None);
    let behind_a_body = SpawnSiting::new(region(&[], &[(her() + Vec2::UP * 100.0, 20.0)]));
    assert_eq!(search(&behind_a_body, &asked), None);
    // One drawn wholly above its feet is out of sight above her with its feet still in the view.
    let high = StartAsk {
        drawing: Rect::new(-10.0, -60.0, 20.0, 40.0),
        ..asked
    };
    assert_eq!(search(&SpawnSiting::default(), &high), None);
}

/// The view is the one the camera looks through, wherever she stands in it, grown by its margin.
#[test]
fn a_start_is_sited_out_of_the_view_the_camera_looks_through() {
    let ground = yard(&[]);
    let world = ground.now();
    let led = SeenGround {
        margin: 0.5,
        ..view_about(her() + Vec2::new(100.0, 100.0))
    };
    let sight = Sight {
        world: &world,
        view: &led,
    };
    let siting = SpawnSiting::default();
    let out = |way| siting.just_out_of_sight(sight, BOX, her(), way);
    let right = out(Vec2::RIGHT);
    assert_eq!(right.x(), her().x() + 100.0 + 320.0 + 0.5 + 10.0 + 1.0);
    // Its view's near edge is 80 px above her, and nothing starts nearer than half a view's height.
    assert_eq!(out(Vec2::UP), her() + Vec2::UP * offscreen::min_boundary());
    let seen = seen_from(&led, her());
    assert_eq!(
        beside_distance(&seen, BOX, her()),
        432.0,
        "the further side, whole px"
    );
    let led_left = view_about(her() + Vec2::LEFT * 100.0);
    assert_eq!(
        beside_distance(&led_left, BOX, her()),
        431.0,
        "whichever side that is"
    );
    let nowhere = SeenGround {
        picture: Rect::default(),
        margin: 0.0,
        covered: None,
    };
    assert_eq!(seen_from(&nowhere, her()), view_about(her()));
    let edge = led.picture.end().x();
    let tall = of_ground(Rect::new(-1.0, -40.0, 2.0, 44.0));
    let at = Vec2::new(edge + 1.25, her().y() + 100.0);
    let off = siting.allows(sight, &[StartRule::DrawingOffTheView], &tall, at);
    assert!(!off, "its drawing reaches into the margin");
}

#[test]
fn a_view_shows_what_covers_it_and_a_point_in_it_and_no_more_than_is_drawn() {
    let view = view_about(her());
    let cover = Rect::new(-400.0, -250.0, 800.0, 500.0);
    assert!(
        draws_on_the_view(&view, cover, her()),
        "seen by its middle alone"
    );
    assert!(draws_on_the_view(&view, Rect::default(), her()));
    // Drawing nothing, just off the view's edge: out of sight as its feet, a px of them.
    let at = her() + Vec2::RIGHT * 330.0;
    assert!(is_out_of_sight(&view, Rect::default(), her(), at));
}

/// A body of the wall stops a run whose line comes within its radius, and a chase through it.
#[test]
fn a_run_and_a_chase_stop_within_a_bodys_radius() {
    let ground = yard(&[]);
    let view = view_about(her());
    let above = her() + Vec2::UP * 220.0;
    let asked = ask(Some(walker()));
    for (aside, is_free) in [(15.0, false), (21.0, true)] {
        let siting = SpawnSiting::new(region(&[], &[(her() + Vec2::new(aside, -100.0), 20.0)]));
        for rule in [StartRule::ClearOfTheBoundary, StartRule::ReachesHer] {
            let passes = allows(&siting, &ground, &view, rule, &asked, above);
            assert_eq!(passes, is_free, "{rule:?} {aside}");
        }
    }
}

/// Across the street the one nearer straight below her is taken of two as near.
#[test]
fn of_two_as_near_across_the_street_the_one_nearer_straight_below_is_taken() {
    let ground = yard(&[]);
    let view = view_about(her());
    let world = ground.now();
    let sight = Sight {
        world: &world,
        view: &view,
    };
    // Every tile below her walled off but two, 320 px from her both: ten down, and six aside and eight down.
    let below = CellRect::new(0, HER.y + 1, 60, 19);
    let kept = [
        Cell::new(HER.x, HER.y + 10),
        Cell::new(HER.x + 6, HER.y + 8),
    ];
    let walled: Vec<CellRect> = below
        .cells()
        .filter(|tile| !kept.contains(tile))
        .map(|tile| CellRect::new(tile.x, tile.y, 1, 1))
        .collect();
    let siting = SpawnSiting::new(region(&walled, &[]));
    let found = siting.across_the_street(sight, &ask(Some(walker())));
    assert_eq!(found, middle(HER.x, HER.y + 10));
}

#[test]
fn over_open_ground_a_line_that_never_comes_into_view_does_not_come_to_her() {
    let view = view_about(her());
    let bare = facts::OpenGround::new(base::GroundRule::shipped());
    let sight = Sight {
        world: &bare,
        view: &view,
    };
    let beside = her() + Vec2::new(500.0, -400.0);
    let siting = SpawnSiting::default();
    assert!(!siting.comes_to_her(sight, &ask(None), beside, Vec2::DOWN));
}
