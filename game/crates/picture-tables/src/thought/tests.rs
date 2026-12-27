use super::*;
use base::{Cell, CellRect, Rect, Vec2};
use rows::picture_sizes::PictureSize;

/// A table where every picture asked for has a canvas of its own width, so a mistaken canvas shows.
fn sizes(names: &[(&str, i32, i32)]) -> PictureSizes {
    let pictures = names
        .iter()
        .map(|&(name, wide, high)| {
            let size = PictureSize {
                native: Cell::new(wide, high),
                drawn: CellRect::new(0, 0, wide, high),
            };
            (name.to_owned(), size)
        })
        .collect();
    PictureSizes::new(pictures, Default::default())
}

fn of(sizes: &PictureSizes, look: Look) -> ThoughtPicture {
    thought_picture_of(sizes, look, barrier_kit::Force::Police)
}

fn names(picture: &ThoughtPicture) -> Vec<&str> {
    picture.names().collect()
}

#[test]
fn a_thought_about_the_dog_walker_shows_the_dog_alone() {
    let table = sizes(&[(WALKED_DOG, 30, 20)]);
    let picture = of(&table, Look::DogWalker);
    assert_eq!(names(&picture), [WALKED_DOG]);
    // The dog he walks, and neither the walker nor the dog that runs loose.
    assert!(WALKED_DOG.starts_with("illustrated/walked-dog/"));
    assert_eq!(picture.size(), Vec2::new(30.0, 20.0));
}

#[test]
fn a_thought_about_the_schoolchildren_shows_three_side_by_side() {
    let table = sizes(&[
        ("events/schoolchild_a", 14, 30),
        ("events/schoolchild_b", 12, 28),
    ]);
    let picture = of(&table, Look::Schoolchildren);
    assert_eq!(
        names(&picture),
        [
            "events/schoolchild_a",
            "events/schoolchild_b",
            "events/schoolchild_a"
        ]
    );
    assert_eq!(picture.rect(0), Rect::new(0.0, 0.0, 14.0, 30.0));
    assert_eq!(picture.rect(1), Rect::new(14.0, 2.0, 12.0, 28.0));
    assert_eq!(picture.rect(2), Rect::new(26.0, 0.0, 14.0, 30.0));
}

#[test]
fn every_other_look_is_thought_of_as_its_badge_shows_it() {
    for force in [barrier_kit::Force::Police, barrier_kit::Force::Army] {
        for look in [Look::Cat, Look::ArmyTruck, Look::Roadblock] {
            let badge = event_pictures::silhouette_of(look, force);
            let table = sizes(
                &badge
                    .iter()
                    .enumerate()
                    .map(|(at, name)| (name.as_str(), 20 + at as i32 * 7, 10))
                    .collect::<Vec<_>>(),
            );
            let picture = thought_picture_of(&table, look, force);
            assert_eq!(names(&picture), badge);
            // Every part lies over the canvas of the first.
            assert_eq!(picture.size(), Vec2::new(20.0, 10.0));
        }
    }
}

#[test]
fn a_look_with_no_badge_has_no_picture_of_its_own() {
    assert!(of(&PictureSizes::default(), Look::None).is_empty());
}
