use super::*;

#[test]
fn her_view_leads_further_up_the_screen_only_as_far_as_she_faces_up() {
    let up = Vec2::new(0.0, -1.0);
    let down = Vec2::new(0.0, 1.0);
    assert_eq!(lead_for(down, 50.0), lead_for(down, 0.0));
    assert!(lead_for(up, 50.0).y < lead_for(up, 0.0).y);
}

#[test]
fn a_shake_falls_in_a_straight_line_to_nothing() {
    assert_eq!(share_at(0.0, 100.0), 1.0);
    assert_eq!(share_at(25.0, 100.0), 0.75);
    assert_eq!(share_at(200.0, 100.0), 0.0);
    assert_eq!(share_at(0.0, 0.0), 0.0);
}
