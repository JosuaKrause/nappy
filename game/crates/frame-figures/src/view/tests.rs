use super::*;
use crate::walls::Walls;
use ports::{Burst, CarId, EventNow, FakeEvents, WalkerId};
use std::rc::Rc;

fn lines(list: &DrawList) -> Vec<(Vec<Vec2>, Color)> {
    list.drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            Shape::Line(points, _) => Some((points.clone(), drawn.tint)),
            _ => None,
        })
        .collect()
}

fn row() -> Rc<rows::EventDef> {
    let sizes = base::CitySizes::of_the_game();
    let lattice = Rc::new(base::StreetLattice::new(&sizes, None));
    let chargers = rows::EventCatalogue::shipped_charger_timing();
    Rc::clone(&rows::EventCatalogue::new(&chargers, &lattice).all()[0])
}

#[test]
fn only_a_thing_that_walks_has_its_way_drawn() {
    let mut events = FakeEvents::default();
    let mut walks = EventNow::standing(&row(), Vec2::ZERO);
    walks.ways = vec![Vec2::ZERO, Vec2::new(50.0, 0.0)];
    events.stand(walks);
    let mut stands = EventNow::standing(&row(), Vec2::ZERO);
    stands.ways = vec![Vec2::ZERO];
    events.stand(stands);
    let mut list = DrawList::default();
    event_ways(&mut list, &events);
    let way = vec![Vec2::ZERO, Vec2::new(50.0, 0.0)];
    assert_eq!(lines(&list), [(way, EVENT_WAY)]);
    // The start is marked by a dot and the end by a square, each about its own end of the way.
    let marks: Vec<&Vec<Vec2>> = list
        .drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            Shape::Outline(points) => Some(points),
            _ => None,
        })
        .collect();
    let [dot, square] = marks.as_slice() else {
        panic!("two marks: {}", marks.len());
    };
    assert!(dot.len() > 4);
    for point in *dot {
        assert!((point.length() - MARK).abs() < 1e-3, "{point:?}");
    }
    let corners = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)];
    let around_the_end = corners.map(|(x, y)| Vec2::new(50.0 + x * MARK, y * MARK));
    assert_eq!(square[..], around_the_end);
}

#[test]
fn a_route_runs_from_the_door_to_the_calm_ground() {
    let cells = [Cell::new(1, 0), Cell::new(2, 0)];
    let center = |cell: Cell| Vec2::new(f64::from(cell.x), 0.0);
    let points = route_points(&cells, center, |last| {
        assert_eq!(last, Cell::new(1, 0));
        Some(Vec2::new(9.0, 9.0))
    });
    let want = [(2.0, 0.0), (1.0, 0.0), (9.0, 9.0)].map(|(x, y)| Vec2::new(x, y));
    assert_eq!(points, want);
}

#[test]
fn every_solid_is_outlined_and_a_fast_cars_front_is_red() {
    let solid = Solid {
        at: Vec2::new(10.0, 20.0),
        axis: Vec2::RIGHT,
        shape: SolidShape::Rectangle(Vec2::new(4.0, 2.0)),
        of: ports::SolidOf::City,
    };
    let car = |speed: f64| {
        let mut body = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
        body.speed = speed;
        body
    };
    let (slow, fast) = (car(19.0), car(20.0));
    let mut list = DrawList::default();
    bodies(&mut list, &[solid], Vec2::ZERO, None, &[&slow, &fast]);
    let mut drawn = lines(&list);
    let hers = drawn.remove(1);
    assert_eq!(hers.0.len(), 40);
    assert_eq!(hers.0[0], Vec2::new(tuning::PLAYER_BODY_RADIUS, 0.0));
    assert_eq!(drawn.len(), 2);
    assert_eq!(drawn[0].0[0], Vec2::new(6.0, 18.0));
    assert_eq!(drawn[0].0.len(), 5);
    assert_eq!((drawn[0].1, drawn[1].1), (BODY, palette::MARK_LETHAL));
    assert_eq!(
        drawn[1].0.iter().map(|point| point.x()).fold(0.0, f64::min),
        0.0
    );
}

#[test]
fn an_outline_is_cut_where_the_wall_starts_and_stays_whole_without_one() {
    let square = [(0.0, 0.0), (16.0, 0.0), (16.0, 16.0), (0.0, 16.0)];
    let square = square.map(|(x, y)| Vec2::new(x, y));
    assert_eq!(open_runs(&square, &|_| false), None);
    assert_eq!(open_runs(&square, &|_| true), Some(Vec::new()));
    let runs = open_runs(&square, &|point| point.x() > 11.0).expect("cut");
    assert_eq!(runs.len(), 1);
    let ends = [runs[0][0], runs[0][runs[0].len() - 1]];
    assert_eq!(ends, [Vec2::new(11.0, 16.0), Vec2::new(11.0, 0.0)]);
    // Every piece between the two cuts is on the line.
    let between = [(8.0, 16.0), (0.0, 16.0), (0.0, 8.0), (0.0, 0.0), (8.0, 0.0)];
    let between = between.map(|(x, y)| Vec2::new(x, y));
    assert_eq!(runs[0][1..runs[0].len() - 1], between);
}

#[test]
fn a_shadow_is_traced_from_the_list_or_taken_as_it_is_handed() {
    let pictures = paint::FakePictures(vec![(SHADOW_OVAL_PICTURE.to_owned(), Vec2::new(1.0, 1.0))]);
    let oval = pictures.find(SHADOW_OVAL_PICTURE).expect("the oval");
    let on = Rect::new(10.0, 20.0, 30.0, 8.0);
    let other = paint::PictureId(oval.0 + 1);
    let mut list = DrawList::default();
    let cast = |what| Drawn::new(Layer::Shadows, 0.0, what);
    list.add(cast(Shape::picture(oval, on)));
    list.add(cast(Shape::picture(other, on)));
    list.add(Drawn::new(Layer::Screen, 0.0, Shape::picture(other, on)));
    let traced = list.drawn().len();
    // Outside the stretches handed: not traced.
    list.add(cast(Shape::picture(other, on)));
    let from = list.drawn().len();
    let handed = vec![Vec2::ZERO, Vec2::new(5.0, 0.0), Vec2::new(5.0, 5.0)];
    let mut her = HerNow::standing(Vec2::new(100.0, 0.0), Vec2::DOWN);
    her.body = GroundShape::point(10.0);
    her.stroller = Some(GroundShape::point(6.0));
    let pram = Vec2::new(100.0, 30.0);
    let stretch = 0..traced;
    let stretches = std::slice::from_ref(&stretch);
    shadows(&mut list, stretches, &[handed], &pictures, &her, pram);
    let ours = lines(&{
        let mut only = DrawList::default();
        for thing in &list.drawn()[from..] {
            only.add(thing.clone());
        }
        only
    });
    assert!(ours.iter().all(|(_, color)| *color == SHADOW));
    let outlines: Vec<Vec<Vec2>> = ours.into_iter().map(|(points, _)| points).collect();
    let [round, boxed, given, hers, prams] = outlines.as_slice() else {
        panic!("five: {outlines:?}");
    };
    assert_eq!(round[..round.len() - 1], GroundShape::oval_outline(on));
    assert_eq!(boxed.len(), 5);
    assert_eq!((boxed[0], boxed[2]), (on.position, on.end()));
    assert_eq!(given.len(), 4);
    assert_eq!(given[3], given[0]);
    assert_eq!(hers[0], her.body.shadow_outline(her.place, Vec2::RIGHT)[0]);
    assert_eq!(
        prams[0],
        her.stroller.expect("one").shadow_outline(pram, Vec2::RIGHT)[0]
    );
    // Carried, the stroller casts none of its own.
    her.is_carrying = true;
    let mut carried = DrawList::default();
    shadows(&mut carried, &[], &[], &pictures, &her, pram);
    assert_eq!(carried.drawn().len(), 1);
}

/// The first row the catalogue has of a kind.
fn a_row(is: impl Fn(&rows::EventDef) -> bool) -> Rc<rows::EventDef> {
    let sizes = base::CitySizes::of_the_game();
    let lattice = Rc::new(base::StreetLattice::new(&sizes, None));
    let chargers = rows::EventCatalogue::shipped_charger_timing();
    let catalogue = rows::EventCatalogue::new(&chargers, &lattice);
    let found = catalogue.all().iter().find(|row| is(row));
    Rc::clone(found.expect("such a row"))
}

fn costly() -> Rc<rows::EventDef> {
    a_row(|row| !row.ends_the_day() && !row.passes_walls() && row.flock().spread() == 0.0)
}

/// One event of `row` at `place`, with the birds given.
fn one_event(row: &Rc<rows::EventDef>, place: Vec2, birds: &[Vec2]) -> FakeEvents {
    let mut events = FakeEvents::default();
    let id = events.stand(EventNow::standing(row, place));
    let mut seen = ports::EventSeen::of(events.now(id).expect("it stands"));
    seen.flock = birds
        .iter()
        .map(|place| ports::BirdSeen {
            place: *place,
            ..ports::BirdSeen::default()
        })
        .collect();
    events.seen.push(seen);
    events
}

/// The fields' lines with the view around the origin, `reach` to each side.
fn fields_of(
    events: &FakeEvents,
    crowd: &[(&LaneBodyNow, Option<Burst>)],
    walls: &Walls,
    reach: f64,
) -> Vec<(Vec<Vec2>, Color)> {
    let mut list = DrawList::default();
    list.begin(paint::PictureNow {
        view: Rect::new(-reach, -reach, 2.0 * reach, 2.0 * reach),
        ..paint::PictureNow::default()
    });
    fields(&mut list, events, crowd, walls);
    lines(&list)
}

fn open() -> Walls {
    Walls::new(|_, _| false)
}

#[test]
fn every_emitter_has_two_levels_red_where_its_event_ends_the_day() {
    for (row, color) in [
        (costly(), palette::MARK_COSTLY),
        (a_row(|row| row.ends_the_day()), palette::MARK_LETHAL),
    ] {
        let drawn = fields_of(&one_event(&row, Vec2::ZERO, &[]), &[], &open(), 2000.0);
        assert_eq!(drawn.len(), 2, "{}", row.id());
        for (outline, tint) in &drawn {
            assert_eq!(*tint, color);
            assert_eq!(outline.first(), outline.last());
        }
    }
}

#[test]
fn a_flock_has_two_levels_for_each_of_its_birds() {
    let flock = a_row(|row| row.flock().spread() > 0.0);
    let birds = [Vec2::new(-10.0, 0.0), Vec2::new(10.0, 0.0), Vec2::ZERO];
    let drawn = fields_of(&one_event(&flock, Vec2::ZERO, &birds), &[], &open(), 2000.0);
    assert_eq!(drawn.len(), 6);
}

#[test]
fn a_body_of_the_crowd_has_two_levels_and_a_startled_one_four() {
    let walker = LaneBodyNow::standing(CrowdId::Walker(WalkerId(0)), Vec2::ZERO, Vec2::RIGHT);
    let car = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    let burst = Burst {
        intensity: 2.0,
        seconds: 1.0,
        inner: 50.0,
        outer: 110.0,
    };
    let none = FakeEvents::default();
    let calm = fields_of(&none, &[(&walker, None), (&car, None)], &open(), 2000.0);
    assert_eq!(calm.len(), 4);
    let widest = |drawn: &[(Vec<Vec2>, Color)], at: usize| drawn[at].0[0].length();
    assert!(widest(&calm, 3) > widest(&calm, 1));
    let startled = fields_of(&none, &[(&walker, Some(burst))], &open(), 2000.0);
    let radii: Vec<f64> = (0..startled.len())
        .map(|at| widest(&startled, at))
        .collect();
    assert_eq!(radii.len(), 4);
    assert_eq!(&radii[2..], [50.0, 110.0]);
}

#[test]
fn a_field_a_wall_keeps_whole_is_not_drawn_and_one_that_passes_walls_asks_none() {
    let shut = Walls::new(|_, _| true);
    let events = one_event(&costly(), Vec2::ZERO, &[]);
    assert_eq!(fields_of(&events, &[], &shut, 2000.0), []);
    let loud = {
        let mut draft = costly().redraft();
        draft.field = draft.field.through_walls();
        draft.build()
    };
    let never = Walls::new(|_, _| panic!("no wall is asked"));
    let drawn = fields_of(&one_event(&loud, Vec2::ZERO, &[]), &[], &never, 2000.0);
    assert_eq!(drawn.len(), 2);
}

#[test]
fn a_field_that_reaches_into_the_view_is_drawn_from_outside_it() {
    let row = costly();
    let out = row.heard_within() + 100.0;
    let near = one_event(&row, Vec2::new(out, 0.0), &[]);
    assert_eq!(fields_of(&near, &[], &open(), 110.0).len(), 1);
    let far = one_event(&row, Vec2::new(10.0 * out, 0.0), &[]);
    let never = Walls::new(|_, _| panic!("no wall is asked"));
    assert_eq!(fields_of(&far, &[], &never, 110.0), []);
}

#[test]
fn each_kind_of_solid_is_one_closed_line() {
    let solid = |shape| Solid {
        at: Vec2::new(100.0, 0.0),
        axis: Vec2::RIGHT,
        shape,
        of: ports::SolidOf::City,
    };
    let solids = [
        solid(SolidShape::Disc(5.0)),
        solid(SolidShape::Capsule(10.0, 3.0)),
        solid(SolidShape::Outline(vec![
            Vec2::ZERO,
            Vec2::new(4.0, 0.0),
            Vec2::new(0.0, 4.0),
        ])),
        solid(SolidShape::Ground(GroundShape::segment(10.0, 3.0))),
        solid(SolidShape::Ground(GroundShape::point(5.0))),
        solid(SolidShape::Ground(GroundShape::rect(Vec2::new(4.0, 2.0)))),
    ];
    let mut list = DrawList::default();
    bodies(&mut list, &solids, Vec2::ZERO, None, &[]);
    let drawn: Vec<Vec<Vec2>> = lines(&list).into_iter().map(|(points, _)| points).collect();
    // Hers is the last.
    let [disc, capsule, outline, segment, point, rect, _] = drawn.as_slice() else {
        panic!("{}", drawn.len());
    };
    for line in &drawn {
        assert!(
            line[0].distance_to(line[line.len() - 1]) < 0.001,
            "{line:?}"
        );
    }
    assert_eq!((disc.len(), point.len()), (40, 40));
    assert_eq!((disc[0].x(), point[0].x()), (105.0, 105.0));
    assert_eq!((outline.len(), rect.len()), (4, 5));
    assert_eq!(segment, capsule);
    assert_eq!(outline[1], Vec2::new(104.0, 0.0));
}

#[test]
fn the_stroller_beside_her_has_its_own_circle_and_a_walker_no_strike_box() {
    let mut walker = LaneBodyNow::standing(CrowdId::Walker(WalkerId(0)), Vec2::ZERO, Vec2::RIGHT);
    walker.speed = 100.0;
    let mut list = DrawList::default();
    let her = Vec2::new(50.0, 0.0);
    bodies(&mut list, &[], her, Some(Vec2::new(20.0, 0.0)), &[&walker]);
    let drawn = lines(&list);
    assert_eq!(drawn.len(), 2);
    let widest = |line: &[Vec2]| line[0].x();
    assert_eq!(widest(&drawn[0].0), 50.0 + tuning::PLAYER_BODY_RADIUS);
    assert_eq!(widest(&drawn[1].0), 70.0 + PRAM_BODY_RADIUS);
}

#[test]
fn a_bird_of_a_flock_is_heard_as_far_as_its_flock_less_the_spread_and_its_walls_are_asked_from_the_flock()
 {
    let of = |heard: f64, spread: f64| {
        let mut draft = a_row(|row| row.flock().spread() > 0.0).redraft();
        draft.field = rows::FieldSpec::of(1.0, 40.0, heard);
        draft.flock = rows::FlockSpec::of(1, spread);
        draft.build()
    };
    let (place, bird) = (Vec2::new(5.0, 0.0), Vec2::new(20.0, 0.0));
    let radii = |row: &Rc<rows::EventDef>, walls: &Walls| -> Vec<f64> {
        let drawn = fields_of(&one_event(row, place, &[bird]), &[], walls, 2000.0);
        drawn
            .iter()
            .map(|(points, _)| (points[0] - place - bird).length().round())
            .collect()
    };
    assert_eq!(radii(&of(200.0, 30.0), &open()), [40.0, 170.0]);
    // Never inside its own core.
    assert_eq!(radii(&of(60.0, 30.0), &open()), [40.0, 41.0]);
    let asked = Walls::new(move |from, _| {
        assert_eq!(from, place);
        false
    });
    assert_eq!(radii(&of(200.0, 30.0), &asked).len(), 2);
}
