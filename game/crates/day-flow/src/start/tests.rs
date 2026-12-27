use super::*;
use Start::*;
use rows::day_spec::DEFAULT_ESCAPE_BAG;

fn city() -> WalkStart {
    WalkStart {
        in_a_city: true,
        ..WalkStart::default()
    }
}

#[test]
fn a_day_starts_in_one_order() {
    let day = DaySpec::for_day(3, 100.0);
    assert_eq!(
        start_of_a_walk(&day, city()),
        [
            PhotographTheDawn,
            AnnounceTheDay,
            StandTheWorld,
            AnnounceTheWorld,
            TakeTheExits,
            DressTheCity,
            StartTheHints,
            PlanTheEvents,
            RefreshTheStreetTrees,
            PutOutTheGarbage,
            PeopleTheParks,
            StartTheResistance,
            BringInWhatIsNear,
            StartTheCrowd,
            PutHerDown,
            PrepareTheSceneryRoundHer,
            ResetTheBaby,
            StartTheDay,
            AnnounceThePlan,
        ]
    );
}

#[test]
fn the_flags_decide_the_first_walk_from_her_door_alone() {
    let first = WalkStart {
        is_the_first: true,
        ..city()
    };
    let steps = start_of_a_walk(&DaySpec::for_day(1, 100.0), first);
    let place = |step| steps.iter().position(|&s| s == step).expect("in the list");
    assert!(place(TakeTheStartFromTheFlags) < place(BringInWhatIsNear));
    assert!(place(StartTheDay) < place(TakeTheMetersFromTheFlags));
    let section = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let steps = start_of_a_walk(&section, first);
    assert!(!steps.contains(&TakeTheStartFromTheFlags));
}

#[test]
fn a_section_holds_no_dawn_and_puts_the_baby_to_sleep() {
    let section = DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG);
    let steps = start_of_a_walk(&section, WalkStart::default());
    assert_eq!(steps[0], AnnounceTheDay);
    assert!(steps.contains(&PutTheBabyToSleep));
    for missing in [
        PhotographTheDawn,
        DressTheCity,
        StartTheCrowd,
        StartTheResistance,
        PeopleTheParks,
    ] {
        assert!(!steps.contains(&missing), "{missing:?}");
    }
    let outside = start_of_a_walk(
        &DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG),
        city(),
    );
    assert!(outside.contains(&TintTheRoute) && !outside.contains(&PeopleTheParks));
}

#[test]
fn an_authored_scene_is_installed_over_a_running_clock_and_never_announced_planned() {
    let scene = WalkStart {
        is_authored: true,
        ..city()
    };
    let steps = start_of_a_walk(&DaySpec::for_day(1, 100.0), scene);
    assert_eq!(
        steps[steps.len() - 3..],
        [StartTheDay, InstallTheScene, PrepareTheSceneryRoundHer]
    );
    assert!(!steps.contains(&PlanTheEvents) && !steps.contains(&AnnounceThePlan));
}
