//! The vents that have stopped. How the puffs lift and thin is `event-looks`' own suite's.

use super::*;
use base::Rect;
use paint::{FakePictures, PictureNow, Shape};

const STEP: f64 = 1.0 / 30.0;

fn vent(x: f64) -> Blowing {
    Blowing {
        at: Vec2::new(x, 0.0),
        rests_for: 2.0,
    }
}

/// The number of each picture over the vents, with the vent's place.
fn drawn(puffs: &LastPuffs) -> Vec<(String, f64)> {
    let pictures = FakePictures(
        (0..15)
            .map(|one| {
                let name = format!("illustrated/escape-basement/steam_end_{one}");
                (name, Vec2::new(48.0, 84.0))
            })
            .collect(),
    );
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-500.0, -500.0, 2000.0, 1000.0),
        ..PictureNow::default()
    });
    puffs.draw(&pictures, &mut list);
    let said = list.drawn().iter().map(|one| match one.what {
        Shape::Picture { picture, on, .. } => {
            let name = pictures.name(picture).rsplit('_').next().expect("a number");
            (name.to_owned(), on.center().x())
        }
        _ => panic!("{one:?}"),
    });
    said.collect()
}

#[test]
fn a_vent_that_has_stopped_leaves_its_last_puffs_and_one_that_blows_none() {
    let mut puffs = LastPuffs::default();
    puffs.step(STEP, vec![vent(100.0), vent(400.0)]);
    assert_eq!(drawn(&puffs), []);
    puffs.step(STEP, vec![vent(400.0)]);
    assert_eq!(drawn(&puffs), [("0".to_owned(), 100.0)]);
    puffs.step(STEP, vec![vent(400.0)]);
    assert_eq!(drawn(&puffs), [("1".to_owned(), 100.0)]);
    for _ in 0..30 {
        puffs.step(STEP, vec![vent(400.0)]);
    }
    assert_eq!(drawn(&puffs), [], "gone within half of its rest");
}

/// She sets out again in the same building.
#[test]
fn a_try_that_begins_finds_clear_air() {
    let mut puffs = LastPuffs::default();
    puffs.step(STEP, vec![vent(100.0)]);
    puffs.step(STEP, vec![]);
    puffs.clear();
    puffs.step(STEP, vec![]);
    assert_eq!(drawn(&puffs), []);
}
