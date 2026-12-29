//! A mark stands where a scene pins it, or nowhere, with the reason said; and nothing the day would draw comes into it.

use super::PinnedTask;
use crate::ResistanceTasks;
use crate::tasks::tests::with_an_alley;
use crate::testing::{Siting, Stage};
use base::{Cell, Vec2, words};
use facts::{ChalkMarks, CityNow, WorldMap};
use ports::{FakeConfirms, StartRule};

/// Day 6 of a scene begun with its mark pinned at `at`, and what was refused.
fn begun(stage: &mut Stage, at: Vec2, a_way_stands: bool) -> (ResistanceTasks, Vec<String>) {
    let mut tasks = ResistanceTasks::new();
    let pinned = PinnedTask {
        mark: Some(at),
        neighbor: None,
    };
    let confirms = &mut FakeConfirms(a_way_stands);
    let refused = stage.lend(|around, _| tasks.begin_in_a_scene(6, pinned, around, confirms));
    (tasks, refused)
}

/// The two tiles of the town's one alley a mark may stand on.
fn tiles(stage: &Stage) -> [Cell; 2] {
    let now = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = ChalkMarks::of(now);
    marks.tiles().try_into().expect("a tile at either end")
}

#[test]
fn a_pinned_mark_stands_where_it_is_pinned_unread_and_guarded() {
    for which in 0..2 {
        let mut stage = with_an_alley();
        let at = stage.city.tile_to_world(tiles(&stage)[which]);
        let (tasks, refused) = begun(&mut stage, at, true);
        assert_eq!(refused, [""; 0]);
        assert_eq!(tasks.mark_on_offer(), Some(at));
        assert_eq!(tasks.read_mark(), None);
        assert_eq!(tasks.arrow_points_at(&stage.events), None);
        assert!(tasks.guard_of_the_mark().is_some());
    }
}

#[test]
fn a_mark_is_refused_off_a_tiles_middle_off_an_alley_and_on_ground_that_is_shut() {
    let mut stage = with_an_alley();
    let tile = tiles(&stage)[0];
    let at = stage.city.tile_to_world(tile);
    let refusal = |stage: &mut Stage, at: Vec2, why: &str| {
        let (tasks, refused) = begun(stage, at, true);
        assert_eq!(
            refused,
            [format!("setup.task.mark {} {why}", words::vec2(at))]
        );
        assert_eq!(tasks.refusals(), refused);
        assert!(
            tasks.on_offer().is_none(),
            "nothing is moved to make it fit"
        );
    };
    refusal(&mut stage, at + Vec2::RIGHT, "is not a tile centre");
    let mouth = stage.city.tile_to_world(tile + Cell::UP);
    let no_alley = "is not one tile in from an alley mouth";
    refusal(&mut stage, mouth, no_alley);
    let shut = "is not open ground reachable from home today";
    for rule in [StartRule::LegalGround, StartRule::OpenToIt] {
        let mut siting = Siting::that_allows(StartRule::LegalGround);
        // Every other rule holds, so that this one alone refuses.
        siting.by_the_view = true;
        siting.refused = vec![(rule, at)];
        stage.siting = Some(siting);
        refusal(&mut stage, at, shut);
    }
    stage.siting = None;
    stage.reach.shut = vec![tile];
    refusal(&mut stage, at, shut);
}

#[test]
fn a_mark_no_way_leads_to_is_none_and_the_scene_is_told_so() {
    let mut stage = with_an_alley();
    let at = stage.city.tile_to_world(tiles(&stage)[0]);
    let (tasks, refused) = begun(&mut stage, at, false);
    assert!(tasks.on_offer().is_none());
    let why = "setup.task: day 6's task has nowhere to go in this scene";
    assert_eq!(refused, [why]);
}

#[test]
fn a_day_that_begins_after_a_scene_draws_its_own_mark() {
    let mut stage = with_an_alley();
    let at = stage.city.tile_to_world(tiles(&stage)[0]) + Vec2::RIGHT;
    let (mut tasks, _) = begun(&mut stage, at, true);
    stage.lend(|around, _| tasks.begin_day(6, around, &mut FakeConfirms(true)));
    assert!(tasks.mark_on_offer().is_some());
    assert_eq!(tasks.refusals(), [""; 0]);
}

/// A day's ground is drawn while a way is looked for, and may put something on the very tile.
#[test]
fn a_mark_that_something_stands_on_by_the_time_its_way_is_found_is_none() {
    let mut stage = with_an_alley();
    let at = stage.city.tile_to_world(tiles(&stage)[0]);
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    let at_first = vec![StartRule::LegalGround, StartRule::OpenToIt];
    siting.answers = vec![(at_first, at, true), (vec![StartRule::OpenToIt], at, false)];
    stage.siting = Some(siting);
    let (tasks, refused) = begun(&mut stage, at, true);
    assert!(tasks.on_offer().is_none());
    assert_eq!(refused.len(), 1);
}
