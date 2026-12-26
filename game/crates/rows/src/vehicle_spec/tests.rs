//! Which car is on a call. Carries over `tests/test_vehicle_spec.gd`.

use super::*;

#[test]
fn a_car_is_on_a_call_as_it_was_called() {
    let answers = |car: VehicleSpec| [false, true].map(|for_her| car.answers_a_call(for_her));
    assert_eq!(answers(VehicleSpec::driving()), [false, false]);
    assert_eq!(
        answers(VehicleSpec::driving().called_by_her()),
        [false, true]
    );
    assert_eq!(
        answers(VehicleSpec::driving().called_to_a_scene()),
        [true, true]
    );
}
