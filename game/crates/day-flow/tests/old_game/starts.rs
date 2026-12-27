//! The order a walk starts in, beside the old director's (`starts.gd`), which noted what it asked of fakes in the old
//! game's own suite. A step the fakes do not see (the dawn's photograph, the ways out, the plan's announcement) is
//! none of these: they are held by `start`'s own tests.

use day_flow::{Start, WalkStart, start_of_a_walk};
use rows::{DaySpec, day_spec::DEFAULT_ESCAPE_BAG};

use crate::answers;

/// The old game's name for the step, `None` where its fakes are asked nothing by it.
fn name(step: Start) -> Option<&'static str> {
    match step {
        Start::AnnounceTheDay => Some("started"),
        Start::StandTheWorld => Some("stand"),
        Start::AnnounceTheWorld => Some("stood"),
        Start::DressTheCity => Some("dress"),
        Start::StartTheHints => Some("hints"),
        Start::PlanTheEvents => Some("plan"),
        Start::RefreshTheStreetTrees => Some("refresh_street_trees"),
        Start::PutOutTheGarbage => Some("put_out_the_garbage"),
        Start::PeopleTheParks => Some("people_the_parks"),
        Start::TintTheRoute => Some("tint"),
        Start::StartTheResistance => Some("resistance"),
        Start::TakeTheStartFromTheFlags => Some("flags start"),
        Start::BringInWhatIsNear => Some("draw"),
        Start::StartTheCrowd => Some("crowd"),
        Start::PutHerDown => Some("reset_at"),
        Start::ResetTheBaby => Some("baby reset"),
        Start::PutTheBabyToSleep => Some("baby force_sleep"),
        Start::TakeTheMetersFromTheFlags => Some("flags meters"),
        Start::InstallTheScene => Some("install running"),
        // The fakes stand outside the tree, so the old one prepares no scenery.
        Start::PhotographTheDawn
        | Start::TakeTheExits
        | Start::PrepareTheSceneryRoundHer
        | Start::StartTheDay
        | Start::AnnounceThePlan => None,
    }
}

/// What the old fakes noted, each step once: the dressing's several asks are one step, and so are the draw round her
/// start with the stream, and the crowd's.
fn steps_of(noted: &str) -> Vec<&str> {
    let mut steps: Vec<&str> = Vec::new();
    for one in noted.split('|') {
        let one = match one.split(' ').next().unwrap_or(one) {
            "dress" | "set_act" | "daylight" => "dress",
            "draw" | "stream" => "draw",
            "crowd" => "crowd",
            _ => one,
        };
        if steps.last() != Some(&one) {
            steps.push(one);
        }
    }
    steps
}

#[test]
fn a_walk_starts_in_the_old_order() {
    let mut walks = 0;
    for line in answers("starts.answers").lines() {
        let (walk, noted) = line.split_once('\t').expect("a walk and what was noted");
        let of: Vec<i64> = walk
            .split(' ')
            .map(|word| word.parse().expect("a number"))
            .collect();
        let [day, section, in_a_city, is_authored, is_the_first] = of[..] else {
            panic!("{walk}");
        };
        let spec = if section == 0 {
            DaySpec::for_day(day, 100.0)
        } else {
            DaySpec::for_section(section, 100.0, "", DEFAULT_ESCAPE_BAG)
        };
        let start = WalkStart {
            in_a_city: in_a_city != 0,
            is_authored: is_authored != 0,
            is_the_first: is_the_first != 0,
        };
        let ours: Vec<&str> = start_of_a_walk(&spec, start)
            .into_iter()
            .filter_map(name)
            .collect();
        assert_eq!(ours, steps_of(noted), "{walk}");
        walks += 1;
    }
    assert!(walks > 0, "nothing was asked");
}
