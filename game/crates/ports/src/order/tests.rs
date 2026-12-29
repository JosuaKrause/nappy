use super::{BUILDING_STEP, CITY_STEP, EVENTS_STEP, EventsPart, Pause, StepPart};

fn place(list: &[StepPart], part: StepPart) -> usize {
    list.iter()
        .position(|here| *here == part)
        .expect("the part is in the list")
}

#[test]
fn the_crowd_reads_her_only_after_the_events_orders_were_carried_out() {
    assert!(place(&CITY_STEP, StepPart::Events) < place(&CITY_STEP, StepPart::HerOrders));
    assert!(place(&CITY_STEP, StepPart::HerOrders) < place(&CITY_STEP, StepPart::Crowd));
}

#[test]
fn what_reads_her_picture_of_now_steps_after_the_camera_was_noted() {
    for list in [&CITY_STEP[..], &BUILDING_STEP[..]] {
        assert!(place(list, StepPart::Her) < place(list, StepPart::CameraPlace));
        assert!(place(list, StepPart::CameraPlace) < place(list, StepPart::Events));
    }
}

#[test]
fn the_picture_is_drawn_toward_where_every_order_has_left_her() {
    for list in [&CITY_STEP[..], &BUILDING_STEP[..]] {
        let drawn_to = place(list, StepPart::CameraDrawnTo);
        assert!(place(list, StepPart::CameraPlace) < drawn_to);
        for (at, part) in list.iter().enumerate() {
            let is_an_order = matches!(part, StepPart::HerOrders | StepPart::CrowdsOrders);
            assert!(!is_an_order || at < drawn_to, "{part:?}");
        }
    }
    // Wherever she steps, so does what she is drawn by.
    for pause in [Pause::CityAlone, Pause::HerAndTheCity, Pause::SheAlone] {
        let with_her = StepPart::Her.steps_under(pause);
        assert_eq!(StepPart::CameraDrawnTo.steps_under(pause), with_her);
    }
}

#[test]
fn the_cars_are_off_new_ground_before_her_picture_moves_and_before_the_crowd_steps() {
    let lays = [StepPart::Resistance, StepPart::TaskDone, StepPart::Events];
    for part in lays {
        let next = CITY_STEP[place(&CITY_STEP, part) + 1];
        assert_eq!(next, StepPart::CarsMakeWay);
        assert!(place(&CITY_STEP, part) < place(&CITY_STEP, StepPart::Crowd));
    }
}

#[test]
fn what_she_completes_is_done_before_the_events_of_the_same_step() {
    assert!(place(&CITY_STEP, StepPart::Contact) < place(&CITY_STEP, StepPart::TaskDone));
    assert!(place(&CITY_STEP, StepPart::TaskDone) < place(&CITY_STEP, StepPart::Posters));
    assert!(place(&CITY_STEP, StepPart::TaskDone) < place(&CITY_STEP, StepPart::Events));
}

#[test]
fn the_first_days_cars_are_held_or_let_in_from_her_place_of_now_and_before_the_crowd_steps() {
    let start = place(&CITY_STEP, StepPart::CarFreeStart);
    assert_eq!(start, place(&CITY_STEP, StepPart::HerOrders) + 1);
    assert_eq!(start + 1, place(&CITY_STEP, StepPart::Crowd));
    assert!(!StepPart::CarFreeStart.steps_under(Pause::CityAlone));
}

#[test]
fn a_mark_the_crowd_raises_stands_in_the_steps_own_picture() {
    assert!(place(&CITY_STEP, StepPart::Crowd) < place(&CITY_STEP, StepPart::CrowdsOrders));
    assert!(place(&CITY_STEP, StepPart::CrowdsOrders) < place(&CITY_STEP, StepPart::Observers));
}

#[test]
fn a_stopped_game_steps_only_the_scenes_over_it_and_none_of_them_moves_a_meter_or_the_day() {
    for part in CITY_STEP.into_iter().chain(BUILDING_STEP) {
        assert_eq!(part.steps_under(Pause::Still), part == StepPart::Scenes);
    }
    for part in [StepPart::Day, StepPart::Baby, StepPart::Resistance] {
        for pause in [Pause::CityAlone, Pause::HerAndTheCity, Pause::SheAlone] {
            assert!(!part.steps_under(pause));
        }
    }
}

/// The baby's meter goes by what the events were told of her a step ago.
#[test]
fn the_events_hear_where_she_is_once_a_step_after_she_and_the_baby_have_stepped() {
    let hears = |part: &&EventsPart| **part == EventsPart::TellWhereSheIs;
    assert_eq!(EVENTS_STEP.iter().filter(hears).count(), 1);
    let place_of = |part| EVENTS_STEP.iter().position(|here| *here == part);
    let told = place_of(EventsPart::TellWhereSheIs).expect("they are told");
    assert_eq!(place_of(EventsPart::EveryEvent), Some(told + 1));
    assert!(place_of(EventsPart::Stream) < Some(told));
    for list in [&CITY_STEP[..], &BUILDING_STEP[..]] {
        assert!(place(list, StepPart::Her) < place(list, StepPart::Baby));
        assert!(place(list, StepPart::Baby) < place(list, StepPart::Events));
    }
}

/// What still runs behind `ended_in`, orders aside: they are carried out in any case, and are none where nobody gave any.
fn after(ended_in: StepPart, then: Pause) -> Vec<StepPart> {
    assert!(ended_in.may_end_the_day());
    let behind = &CITY_STEP[place(&CITY_STEP, ended_in) + 1..];
    let orders = [
        StepPart::CarsMakeWay,
        StepPart::FrontOrders,
        StepPart::HerOrders,
        StepPart::CrowdsOrders,
    ];
    for part in behind.iter().filter(|part| orders.contains(part)) {
        assert!(part.still_runs_once_the_day_is_over(then));
    }
    let runs = |part: &StepPart| part.still_runs_once_the_day_is_over(then);
    let rest = behind.iter().copied().filter(runs);
    rest.filter(|part| !orders.contains(part)).collect()
}

#[test]
fn a_loss_ends_the_step_behind_the_part_it_happens_in() {
    let loss = [StepPart::Scenes, StepPart::ToldIsRead];
    for part in CITY_STEP.into_iter().filter(|part| part.may_end_the_day()) {
        assert_eq!(after(part, Pause::Still), loss, "after {part:?}");
    }
}

#[test]
fn the_day_ends_by_the_cordon_the_clock_the_baby_a_catch_and_a_car() {
    let ends: Vec<StepPart> = CITY_STEP
        .into_iter()
        .filter(|part| part.may_end_the_day())
        .collect();
    let five = [
        StepPart::Resistance,
        StepPart::Day,
        StepPart::Baby,
        StepPart::Events,
        StepPart::Crowd,
    ];
    assert_eq!(ends, five);
}

#[test]
fn she_is_led_out_of_the_city_in_the_step_that_wins_the_escape_and_nothing_else_moves() {
    let hers = [
        StepPart::LedByAScene,
        StepPart::SolidNearHer,
        StepPart::Her,
        StepPart::CameraPlace,
        StepPart::CameraDrawnTo,
        StepPart::Scenes,
        StepPart::ToldIsRead,
    ];
    assert_eq!(after(StepPart::Day, Pause::SheAlone), hers);
}
