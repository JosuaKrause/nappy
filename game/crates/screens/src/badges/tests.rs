use super::*;
use crate::text::tests::{drawn, lines_of, texts_of};
use base::{CitySizes, StreetLattice};
use paint::{FakeLetters, FakePictures, Pictures};
use ports::{EventNow, FakeEvents, SeenGround, WarningId};
use rows::event_catalogue::EventCatalogue;

fn subject(row: &Rc<EventDef>, live: Option<u32>, is_shown: bool) -> Subject {
    Subject {
        live: live.map(|seat| EventId { seat, filling: 1 }),
        row: Rc::clone(row),
        logged_name: row.id().to_owned(),
        place: Vec2::new(900.0, 0.0),
        is_shown,
        seconds_left: 1.0,
    }
}

#[test]
fn a_warned_thing_keeps_its_badge_until_it_is_seen_and_then_has_none() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows
        .all()
        .iter()
        .find(|row| row.announces_its_coming(tuning::WALK_SPEED))
        .expect("a row that announces");
    let mut model = BadgeModel::default();
    let here = Vec2::ZERO;
    model.step(here, &[subject(row, None, false)]);
    assert_eq!(model.coming().len(), 1);
    model.step(here, &[subject(row, Some(3), false)]);
    assert_eq!(model.coming().len(), 1);
    model.step(here, &[subject(row, Some(3), true)]);
    assert!(model.coming().is_empty());
    model.step(here, &[subject(row, Some(3), false)]);
    assert!(model.coming().is_empty());
}

const FLAT: ScreenFit = ScreenFit {
    window: screen::DESIGN_SIZE,
    is_turned: false,
    has_touch: false,
};

fn rows() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// A row that is warned of and ends the day or not, as asked.
fn announcing(rows: &EventCatalogue, ends_the_day: bool) -> &Rc<EventDef> {
    let mut found = rows.all().iter().filter(|row| {
        row.announces_its_coming(tuning::WALK_SPEED) && row.ends_the_day() == ends_the_day
    });
    found.next().expect("a row of each kind")
}

#[test]
fn a_row_that_does_not_announce_has_no_badge_and_the_rest_are_listed_soonest_first() {
    let rows = rows();
    let silent = rows
        .all()
        .iter()
        .find(|row| !row.announces_its_coming(tuning::WALK_SPEED))
        .expect("a quiet row");
    let row = announcing(&rows, true);
    let later = Subject {
        seconds_left: 3.0,
        ..subject(row, None, false)
    };
    let sooner = Subject {
        seconds_left: -2.0,
        logged_name: "sooner".into(),
        ..subject(row, None, false)
    };
    // A live thing arrives at the edge of what it is heard in.
    let gap = row.approach_speed() * 1.5;
    let live = Subject {
        place: Vec2::new(row.heard_within() + gap, 0.0),
        logged_name: "live".into(),
        ..subject(row, Some(1), false)
    };
    let mut model = BadgeModel::default();
    model.step(
        Vec2::ZERO,
        &[later, live.clone(), subject(silent, None, false), sooner],
    );
    let names: Vec<&str> = model
        .coming()
        .iter()
        .map(|one| one.logged_name.as_str())
        .collect();
    assert_eq!(names, ["sooner", "live", row.id()]);
    assert_eq!(model.coming()[0].arrives_in, 0.0);
    assert!((model.coming()[1].arrives_in - 1.5).abs() < 1e-3);
    assert_eq!(model.coming()[2].arrives_in, 3.0);
    assert_eq!(
        model.coming()[1].distance,
        live.place.distance_to(Vec2::ZERO)
    );
    assert_eq!(model.coming()[1].approach, row.approach_speed());
    // One no longer handed over is forgotten: the same number afresh is badged.
    model.step(Vec2::ZERO, &[subject(row, Some(1), true)]);
    model.step(Vec2::ZERO, &[]);
    model.step(Vec2::ZERO, &[subject(row, Some(1), false)]);
    assert_eq!(model.coming().len(), 1);
}

#[test]
fn the_edge_measures_warned_things_alone_and_takes_a_badge_down_the_picture_its_thing_shows() {
    let rows = rows();
    let row = announcing(&rows, false);
    let mut events = FakeEvents::default();
    let far = Vec2::new(3000.0, 0.0);
    let warned = events.stand(EventNow::standing(row, far));
    let unwarned = events.stand(EventNow::standing(row, far));
    events.live.get_mut(warned).expect("it stands").is.warned_of = true;
    let badge = Badge {
        id: WarningId(1),
        row: Rc::clone(row),
        logged_name: "pending".into(),
        points_at: far,
        seconds_left: 1.0,
        shown_for: 0.0,
    };
    let nowhere = Badge {
        points_at: Vec2::new(f64::INFINITY, 0.0),
        ..badge.clone()
    };
    let view = SeenGround::around(Vec2::ZERO);
    let mut edge = DangerEdge::default();
    let mut up = |events: &FakeEvents| {
        edge.measure(
            0.1,
            Vec2::ZERO,
            events,
            &[badge.clone(), nowhere.clone()],
            &view,
        );
        edge.coming().len()
    };
    assert_eq!(
        up(&events),
        2,
        "the warned thing and the warning; not the other"
    );
    events.live.get_mut(warned).expect("it stands").phase = EventPhase::Gone;
    assert_eq!(up(&events), 1, "what is over has none");
    events.live.get_mut(warned).expect("it stands").phase = EventPhase::Running;
    // Any of what it draws is enough.
    events.live.get_mut(warned).expect("it stands").drawn =
        Rect::at(Vec2::ZERO, Vec2::new(10.0, 10.0));
    assert_eq!(up(&events), 1);
    assert!(events.live.get_mut(unwarned).is_some());
    edge.measure(0.0, Vec2::ZERO, &events, &[badge], &view);
    assert!(edge.coming().is_empty(), "no picture, no badge");
}

#[test]
fn a_badge_rides_the_edge_toward_its_thing_in_the_color_of_what_it_costs() {
    let rows = rows();
    let camera = Camera {
        middle: Vec2::ZERO,
        zoom: 2.0,
    };
    let fit = FLAT;
    for (ends_the_day, color) in [(true, palette::MARK_LETHAL), (false, palette::MARK_COSTLY)] {
        let row = announcing(&rows, ends_the_day);
        let mut edge = DangerEdge::default();
        let badge = Badge {
            id: WarningId(1),
            row: Rc::clone(row),
            logged_name: "one".into(),
            points_at: Vec2::new(6400.0, 0.0),
            seconds_left: 1.0,
            shown_for: 0.0,
        };
        let view = SeenGround::around(Vec2::ZERO);
        edge.measure(0.1, Vec2::ZERO, &FakeEvents::default(), &[badge], &view);
        let shown = drawn(|paper, list| edge.draw(camera, fit, paper, list));
        let chevron = shown.iter().find_map(|one| match &one.what {
            Shape::Outline(points) if points.len() == 4 => Some((points[0], one.tint)),
            _ => None,
        });
        // 104 px in from the right, and the chevron's point past the disc.
        let at = 1280.0 - 104.0;
        assert_eq!(
            chevron,
            Some((Vec2::new(at + 34.0 * 0.95 + 19.0, 360.0), color))
        );
        let words = texts_of(&shown);
        assert_eq!(words.last().expect("the distance").0, metres(6400.0));
        // The world is turned with the screen on a phone held upright, so the badge stays where it is.
        let upright = ScreenFit {
            is_turned: true,
            has_touch: true,
            ..fit
        };
        assert_eq!(
            drawn(|paper, list| edge.draw(camera, upright, paper, list)),
            shown
        );
    }
}

fn camera() -> Camera {
    Camera {
        middle: Vec2::ZERO,
        zoom: 2.0,
    }
}

fn warned(row: &Rc<EventDef>, number: u32, points_at: Vec2, seconds_left: f64) -> Badge {
    Badge {
        id: WarningId(number),
        row: Rc::clone(row),
        logged_name: "one".into(),
        points_at,
        seconds_left,
        shown_for: 0.0,
    }
}

fn measured(badges: &[Badge]) -> DangerEdge {
    let mut edge = DangerEdge::default();
    let view = SeenGround::around(Vec2::ZERO);
    edge.measure(0.1, Vec2::ZERO, &FakeEvents::default(), badges, &view);
    edge
}

/// The clock is at the top of the screen and the meters at its bottom left, so the badges ride in from the edges by
/// more there.
#[test]
fn a_badge_stays_clear_of_the_clock_and_of_the_meters() {
    let rows = rows();
    let row = announcing(&rows, false);
    let reach = 34.0 * 0.95 + 19.0;
    for (toward, at, way) in [
        ((-6400.0, 0.0), (104.0, 360.0), (-1.0, 0.0)),
        ((0.0, -6400.0), (640.0, 116.0), (0.0, -1.0)),
        ((0.0, 6400.0), (640.0, 720.0 - 148.0), (0.0, 1.0)),
    ] {
        let edge = measured(&[warned(row, 1, Vec2::new(toward.0, toward.1), 1.0)]);
        let shown = drawn(|paper, list| edge.draw(camera(), FLAT, paper, list));
        let tip = shown
            .iter()
            .find_map(|one| match &one.what {
                Shape::Outline(points) if points.len() == 4 => Some(points[0]),
                _ => None,
            })
            .expect("a chevron");
        let want = Vec2::new(at.0 + way.0 * reach, at.1 + way.1 * reach);
        assert!(tip.distance_to(want) < 1e-3, "{tip:?} {want:?}");
    }
}

/// It carries the thing's own picture in its disc, fitted with its shape kept, over its ground and under its
/// distance.
#[test]
fn a_badge_carries_the_picture_of_what_is_coming() {
    let rows = rows();
    let row = announcing(&rows, false);
    let names = event_pictures::silhouette_of(row.picture(), Force::Police);
    assert!(!names.is_empty());
    let pictures = FakePictures(
        names
            .iter()
            .map(|name| ((*name).to_owned(), Vec2::new(68.0, 34.0)))
            .collect(),
    );
    let letters = FakeLetters(paint::SheetId(0));
    let paper = Paper {
        pictures: &pictures,
        letters: &letters,
    };
    let edge = measured(&[warned(row, 1, Vec2::new(6400.0, 0.0), 1.0)]);
    let mut list = DrawList::default();
    edge.draw(camera(), FLAT, &paper, &mut list);
    let laid: Vec<(String, Rect)> = list
        .drawn()
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Picture { picture, on, .. } => Some((pictures.name(*picture).to_owned(), *on)),
            _ => None,
        })
        .collect();
    assert_eq!(laid.len(), names.len());
    for (laid, name) in laid.iter().zip(&names) {
        assert_eq!(laid.0, *name);
        assert_eq!(laid.1, Rect::new(1176.0 - 17.0, 360.0 - 8.5, 34.0, 17.0));
    }
}

/// The soonest to arrive lies on top, and each distance has its dark copy a px down and right under it.
#[test]
fn the_soonest_badge_lies_on_the_others() {
    let rows = rows();
    let row = announcing(&rows, false);
    let edge = measured(&[
        warned(row, 1, Vec2::new(6400.0, 0.0), 1.0),
        warned(row, 2, Vec2::new(-3200.0, 0.0), 5.0),
    ]);
    let shown = drawn(|paper, list| edge.draw(camera(), FLAT, paper, list));
    let lines = lines_of(&shown);
    let words: Vec<&str> = lines.iter().map(|line| line.words.as_str()).collect();
    let (far, soon) = (metres(3200.0), metres(6400.0));
    assert_eq!(words, [far.as_str(), &far, &soon, &soon]);
    for pair in lines.chunks(2) {
        assert_eq!(pair[0].at, pair[1].at + Vec2::new(1.0, 1.0));
        assert_eq!(pair[0].color, palette::OUTLINE);
        assert_eq!(pair[1].color, palette::MARK_COSTLY);
    }
}

/// The dark disc is ringed in the color of what it costs.
#[test]
fn a_badges_disc_is_ringed_in_its_color() {
    let rows = rows();
    for (ends_the_day, color) in [(true, palette::MARK_LETHAL), (false, palette::MARK_COSTLY)] {
        let row = announcing(&rows, ends_the_day);
        let edge = measured(&[warned(row, 1, Vec2::new(6400.0, 0.0), 1.0)]);
        let shown = drawn(|paper, list| edge.draw(camera(), FLAT, paper, list));
        let middle = Vec2::new(1280.0 - 104.0, 360.0);
        let ring = shown.iter().find_map(|one| match &one.what {
            Shape::Line(points, _) if points.len() == 28 => Some((points.clone(), one.tint)),
            _ => None,
        });
        let (points, tint) = ring.expect("a ring");
        assert_eq!(tint, color);
        assert_eq!(points[0], points[27]);
        for point in points {
            assert!((point.distance_to(middle) - 34.0 * 0.72).abs() < 1e-3);
        }
    }
}

/// His only warning once he runs is the badge (inbox #788 in minty-lemur), and a badge does not leave before its
/// thing is seen (minty-dolphin #852): the man on the escape's stairs has one from his warning on, for as long as he is
/// out of her sight.
#[test]
fn the_masked_man_on_the_stairs_is_badged_from_his_warning_until_she_sees_him() {
    let rows = rows();
    let man = rows.by_id("masked_pursuer").expect("the man on the stairs");
    let mut model = BadgeModel::default();
    let mut up = |live, is_shown| {
        model.step(Vec2::ZERO, &[subject(&man, live, is_shown)]);
        model.coming().len()
    };
    assert_eq!(up(None, false), 1, "his warning");
    assert_eq!(up(Some(1), false), 1, "he runs, out of her sight");
    assert_eq!(up(Some(1), false), 1);
    assert_eq!(up(Some(1), true), 0, "she sees him");
}
