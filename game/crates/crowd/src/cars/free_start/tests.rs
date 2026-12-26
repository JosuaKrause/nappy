use super::*;

fn start() -> CarFreeStart {
    CarFreeStart::on(
        vec![Rect::new(0.0, 0.0, 100.0, 50.0)],
        vec![Rect::new(100.0, 0.0, 10.0, 50.0)],
        80.0,
    )
}

#[test]
fn it_holds_once_and_lets_in_once() {
    let mut start = start();
    assert_eq!(start.hold_now(), SaysOfCars::Hold);
    assert_eq!(start.watch_her(Vec2::new(50.0, 20.0)), SaysOfCars::Nothing);
    assert_eq!(start.watch_her(Vec2::new(105.0, 20.0)), SaysOfCars::LetIn);
    assert!(start.is_over());
    assert_eq!(start.watch_her(Vec2::new(50.0, 20.0)), SaysOfCars::Nothing);
    assert_eq!(start.hold_now(), SaysOfCars::Nothing);
}

#[test]
fn a_block_off_the_route_ends_it_and_a_hair_less_does_not() {
    let mut start = start();
    start.hold_now();
    assert_eq!(start.watch_her(Vec2::new(50.0, 129.5)), SaysOfCars::Nothing);
    assert_eq!(start.watch_her(Vec2::new(50.0, 130.0)), SaysOfCars::LetIn);
}
