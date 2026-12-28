//! Day 13 with both of this part's warnings up at once: the column of trucks and the guard sent after her. The two are put
//! up by the tasks and the happenings together, so both are real here; all else is a fake.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Siting, Stage, town_with};
use crate::{BesideHer, COLUMN_DAY};
use base::Vec2;
use facts::WorldMap;
use ports::{Start, StartRule, WarnedBy};

const TRUCK: &str = "military_convoy";
const GUARD: &str = "robber_giving_chase";

struct Day {
    stage: Stage,
    tasks: ResistanceTasks,
    happenings: ResistanceHappenings,
}

/// She stands on the main road late in the day, with the column owed, and one is sent after her from `start`.
fn day(start: Option<Vec2>) -> Day {
    let mut stage = Stage::on(town_with(|draft, _| draft.lay_main_road(3)));
    stage.run.start_run(7);
    let middle = stage.city.map.lattice().up().middle_px(3);
    let deep = stage.city.world_size().y();
    stage.her.place = Vec2::new(middle, deep * 0.5);
    let mut siting = Siting::that_allows(StartRule::ClearRun);
    siting.start = start.map(|off| Start {
        at: stage.her.place + off,
        clear: true,
        beside: false,
        across: false,
    });
    stage.siting = Some(siting);
    let mut tasks = ResistanceTasks::new();
    let mut happenings = ResistanceHappenings::new();
    let mut bench = Bench::where_a_way(true);
    let row = stage.rows.by_id(GUARD).expect("a row");
    stage.lend(|around, beside| {
        happenings.begin_day(COLUMN_DAY, true, around, beside);
        tasks.begin_day(COLUMN_DAY, around, &mut bench.confirms);
        let chance = tasks.chance.as_mut().expect("the day has begun");
        tasks.pursuers.send(&row, false, "a guard", chance, around);
        happenings.step(100.0, around, beside);
    });
    Day {
        stage,
        tasks,
        happenings,
    }
}

impl Day {
    /// Lets the warnings run, with whoever answers for this part's lent as the root lends it.
    fn run(&mut self, seconds: u32) {
        let mut owner = ResistanceWarnings {
            tasks: &mut self.tasks,
            happenings: &mut self.happenings,
        };
        for _ in 0..seconds * 10 {
            self.stage.lend(|around, _| {
                ports::run_the_warnings(0.1, around, &mut |by, ask| {
                    assert_eq!(by, WarnedBy::Resistance);
                    ask(&mut owner);
                });
            });
        }
    }

    fn badges_of(&self, row: &str) -> usize {
        let badges = self.stage.warnings.badges();
        badges.iter().filter(|badge| badge.row.id() == row).count()
    }

    fn came(&self, row: &str) -> usize {
        let spawned = self.stage.events.spawned.iter();
        spawned.filter(|(_, one)| one.row.id() == row).count()
    }
}

#[test]
fn the_column_and_the_guard_warned_of_at_once_both_come() {
    let mut day = day(Some(Vec2::new(0.0, 700.0)));
    assert_eq!((day.badges_of(TRUCK), day.badges_of(GUARD)), (1, 1));
    day.run(20);
    assert_eq!((day.came(TRUCK), day.came(GUARD)), (3, 1));
    assert_eq!((day.badges_of(TRUCK), day.badges_of(GUARD)), (0, 0));
}

#[test]
fn a_guard_with_no_start_is_owed_and_looked_for_again_while_the_column_comes() {
    let mut day = day(None);
    assert_eq!((day.badges_of(TRUCK), day.badges_of(GUARD)), (1, 0));
    day.run(20);
    assert_eq!((day.came(TRUCK), day.came(GUARD)), (3, 0));
    let siting = day.stage.siting.as_mut().expect("set");
    siting.start = Some(Start {
        at: day.stage.her.place + Vec2::new(300.0, 700.0),
        clear: true,
        beside: false,
        across: false,
    });
    day.stage.her.place += Vec2::new(300.0, 0.0);
    day.run(20);
    assert_eq!((day.came(TRUCK), day.came(GUARD)), (3, 1));
}

/// Each is told of its own warning's end alone: the column puts its badge up again, and he is owed.
#[test]
fn one_withdrawn_is_owed_again_and_the_other_is_not() {
    for the_column in [true, false] {
        let mut day = day(Some(Vec2::new(0.0, 700.0)));
        let ids: Vec<WarningId> = day
            .stage
            .warnings
            .badges()
            .iter()
            .map(|one| one.id)
            .collect();
        let of = |stage: &Stage, columns: bool| {
            let mut ids = ids.iter().copied();
            ids.find(|&id| is_the_columns(stage.warnings.get(id).expect("up")) == columns)
        };
        let id = of(&day.stage, the_column).expect("both are up");
        let warning = day.stage.warnings.get(id).expect("up").clone();
        day.stage.said();
        let mut owner = ResistanceWarnings {
            tasks: &mut day.tasks,
            happenings: &mut day.happenings,
        };
        day.stage
            .lend(|around, _| owner.was_withdrawn(&warning, id, around));
        let he_is_owed = day
            .stage
            .said()
            .iter()
            .any(|line| line.contains("has no open way at her"));
        assert_eq!(he_is_owed, !the_column);
        let up = day.stage.warnings.badges().len();
        let happenings = &mut day.happenings;
        day.stage
            .lend(|around, beside: &mut BesideHer<'_>| happenings.step(1.0, around, beside));
        let put_up = day.stage.warnings.badges().len() - up;
        assert_eq!(put_up, usize::from(the_column));
    }
}
