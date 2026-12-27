use super::*;

#[test]
fn nothing_is_heard_for_half_a_second_after_a_return() {
    let mut window = ReturnWindow::new(false);
    window.leave();
    assert!(window.hears(100.0), "leaving closes no ear");
    window.come_back(1000.0);
    assert!(!window.hears(1000.0));
    assert!(!window.hears(1499.9));
    assert!(window.hears(1500.0));
}

#[test]
fn the_pages_own_first_focus_is_no_return() {
    let mut window = ReturnWindow::new(false);
    window.come_back(10.0);
    assert!(window.hears(11.0));
}

#[test]
fn the_second_sign_of_one_return_does_not_lengthen_it() {
    let mut window = ReturnWindow::new(false);
    window.leave();
    window.come_back(1000.0);
    window.come_back(1400.0);
    assert!(window.hears(1500.0));
}

#[test]
fn a_rig_is_never_slowed() {
    let mut window = ReturnWindow::new(true);
    window.leave();
    window.come_back(1000.0);
    assert!(window.hears(1000.0));
}
