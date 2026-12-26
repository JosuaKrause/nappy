use super::{BUILDING_STEP, CITY_STEP, Pause, StepPart};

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
fn a_stopped_game_steps_nothing_and_no_scene_over_it_moves_a_meter_or_the_day() {
    for part in CITY_STEP.into_iter().chain(BUILDING_STEP) {
        assert!(!part.steps_under(Pause::Still));
    }
    for part in [StepPart::Day, StepPart::Baby, StepPart::Resistance] {
        assert!(!part.steps_under(Pause::CityAlone) && !part.steps_under(Pause::HerAndTheCity));
    }
}
