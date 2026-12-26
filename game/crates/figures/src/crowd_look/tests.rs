//! What everybody of the crowd shares: who is not drawn, where a body is between two steps, and that each kind is drawn
//! by its own look.

use super::*;
use base::Color;
use paint::{FakePictures, PictureNow, Shape};
use ports::{BurstLeft, CarId, Caret, StandsNow, WalkerId};

fn table() -> FakePictures {
    let asked = CrowdLook::new(&FakePictures::default());
    FakePictures(
        asked
            .missing()
            .iter()
            .map(|name| (name.clone(), Vec2::new(40.0, 40.0)))
            .collect(),
    )
}

fn walker() -> CrowdSeen {
    let at = Vec2::new(500.0, 500.0);
    CrowdSeen {
        id: CrowdId::Walker(WalkerId(0)),
        place: at,
        place_before: at,
        heading: Vec2::RIGHT,
        velocity: Vec2::ZERO,
        way: 0,
        is_shown: true,
        dress: 0,
        coat: Color::WHITE,
        travelled: 0.0,
        covered_last_step: 0.0,
        is_standing: true,
        stands: StandsNow::default(),
        burst: BurstLeft::default(),
        caret: None,
    }
}

fn names(seen: &CrowdSeen, between: f64, view: Rect) -> Vec<(String, Vec2)> {
    let pictures = table();
    let look = CrowdLook::new(&pictures);
    assert!(look.missing().is_empty());
    let mut list = DrawList::default();
    let now = PictureNow {
        view,
        ..PictureNow::default()
    };
    list.begin(now);
    look.draw(seen, between, &pictures, &mut list);
    list.drawn()
        .iter()
        .filter_map(|drawn| match drawn.what {
            Shape::Picture { picture, on, .. } => {
                Some((pictures.name(picture).to_owned(), on.position))
            }
            _ => None,
        })
        .collect()
}

fn everything() -> Rect {
    PictureNow::default().view
}

#[test]
fn who_is_not_shown_and_who_is_out_of_the_picture_are_not_drawn() {
    let mut seen = walker();
    assert_eq!(names(&seen, 1.0, everything()).len(), 3);
    let beside = Rect::new(700.0, 400.0, 200.0, 200.0);
    assert_eq!(names(&seen, 1.0, beside), []);
    // Whose shadow or mark may reach into the picture is drawn.
    let near = Rect::new(550.0, 400.0, 200.0, 200.0);
    assert_eq!(names(&seen, 1.0, near).len(), 3);
    seen.is_shown = false;
    assert_eq!(names(&seen, 1.0, everything()), []);
}

#[test]
fn between_two_steps_a_body_is_between_them() {
    let mut seen = walker();
    seen.place_before = seen.place - Vec2::new(10.0, 0.0);
    let at = |between| names(&seen, between, everything())[1].1;
    assert_eq!(at(1.0) - at(0.0), Vec2::new(10.0, 0.0));
    assert_eq!(at(0.5) - at(0.0), Vec2::new(5.0, 0.0));
}

#[test]
fn each_kind_is_drawn_by_its_own_look() {
    let mut seen = walker();
    assert!(names(&seen, 1.0, everything())[1].0.contains("/walker_"));
    seen.id = CrowdId::Car(CarId(0));
    let car = names(&seen, 1.0, everything());
    assert_eq!(car.len(), 4);
    assert!(car[1].0.contains("car_") || car[1].0.contains("taxi_"));
}

#[test]
fn a_table_without_the_pictures_is_said_by_name_and_draws_nothing() {
    let pictures = FakePictures::default();
    let look = CrowdLook::new(&pictures);
    assert!(!look.missing().is_empty());
    let mut list = DrawList::default();
    look.draw(&walker(), 1.0, &pictures, &mut list);
    assert!(list.drawn().is_empty());
}

#[test]
fn a_body_is_left_out_by_where_it_is_drawn_and_not_by_where_the_step_has_it() {
    let beside = Rect::new(700.0, 400.0, 200.0, 200.0);
    let mut seen = walker();
    // The step has it out of the picture, and at its beginning it is in it.
    seen.place = Vec2::new(500.0, 500.0);
    seen.place_before = Vec2::new(800.0, 500.0);
    assert_eq!(names(&seen, 0.0, beside).len(), 3);
    assert_eq!(names(&seen, 1.0, beside), []);
}

#[test]
fn a_body_is_drawn_until_two_tiles_beside_or_below_the_picture_it_is_out_of() {
    let seen = walker();
    let room = 2.0 * tuning::TILE_SIZE as f64;
    let at = seen.place;
    // A view beside the walker on each of three sides, its near edge `gap` px from the walker's place.
    let right = |gap: f64| Rect::new(at.x() + gap, at.y() - 50.0, 100.0, 100.0);
    let left = |gap: f64| Rect::new(at.x() - gap - 100.0, at.y() - 50.0, 100.0, 100.0);
    let below = |gap: f64| Rect::new(at.x() - 50.0, at.y() + gap, 100.0, 100.0);
    for view in [&right as &dyn Fn(f64) -> Rect, &left, &below] {
        assert_eq!(names(&seen, 1.0, view(room - 1.0)).len(), 3);
        assert_eq!(names(&seen, 1.0, view(room + 1.0)), []);
    }
}

/// The upper edge of the highest thing drawn as an outline, which is a caret.
fn carets_of(
    look: &CrowdLook,
    pictures: &FakePictures,
    seen: &CrowdSeen,
    view: Rect,
) -> (usize, f64) {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        ..PictureNow::default()
    });
    look.draw(seen, 0.0, pictures, &mut list);
    let mut count = 0;
    let mut top = f64::INFINITY;
    for drawn in list.drawn() {
        if let Shape::Outline(points) = &drawn.what {
            count += 1;
            for point in points {
                top = top.min(point.y());
            }
        }
    }
    (count, top)
}

#[test]
fn a_car_under_the_picture_keeps_the_caret_that_reaches_into_it() {
    let mut seen = walker();
    seen.id = CrowdId::Car(CarId(0));
    seen.caret = Some(Caret {
        is_lethal: true,
        is_hollow: false,
        strength: 1.0,
    });
    // Swollen to the full, the highest a caret stands.
    seen.burst = BurstLeft {
        left: 1.0,
        lasts: 1.0,
    };
    let pictures = table();
    let look = CrowdLook::new(&pictures);
    for degrees in 0..360 {
        let angle = f64::from(degrees) * std::f64::consts::TAU / 360.0;
        seen.heading = Vec2::from_angle(angle);
        let (count, top) = carets_of(&look, &pictures, &seen, everything());
        assert_eq!(count, 2);
        // A picture above the car that only the caret's upper edge reaches into.
        let above = Rect::new(400.0, top - 99.0, 200.0, 100.0);
        assert_eq!(
            carets_of(&look, &pictures, &seen, above).0,
            2,
            "heading {degrees}"
        );
    }
}
