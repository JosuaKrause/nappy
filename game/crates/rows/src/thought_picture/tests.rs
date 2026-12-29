use super::*;

fn names(picture: &ThoughtPicture) -> Vec<&str> {
    picture.names().collect()
}

#[test]
fn a_silhouette_lays_every_part_over_one_canvas() {
    let picture = ThoughtPicture::overlaid(
        &["body".to_owned(), "wheels".to_owned()],
        Vec2::new(40.0, 20.0),
    );
    assert_eq!(names(&picture), ["body", "wheels"]);
    assert_eq!(picture.rect(0), Rect::new(0.0, 0.0, 40.0, 20.0));
    assert_eq!(picture.rect(1), picture.rect(0));
    assert_eq!(picture.size(), Vec2::new(40.0, 20.0));
    assert!(!picture.is_empty());
}

#[test]
fn parts_side_by_side_stand_edge_to_edge_on_one_ground_line() {
    let mut picture = ThoughtPicture::default();
    picture.beside("small", Vec2::new(10.0, 12.0));
    picture.beside("tall", Vec2::new(14.0, 30.0));
    assert_eq!(picture.rect(0), Rect::new(0.0, 18.0, 10.0, 12.0));
    assert_eq!(picture.rect(1), Rect::new(10.0, 0.0, 14.0, 30.0));
    assert_eq!(picture.size(), Vec2::new(24.0, 30.0));
}

#[test]
fn a_part_before_the_middle_stands_at_the_middle_of_the_others() {
    let mut picture = ThoughtPicture::default();
    picture.beside("fence", Vec2::new(30.0, 10.0));
    picture.beside("fence", Vec2::new(30.0, 10.0));
    picture.before_the_middle("sign", Vec2::new(8.0, 16.0));
    // Its middle lies where the two panels meet, and it reaches above them, which makes the picture higher.
    assert_eq!(picture.rect(2), Rect::new(26.0, 0.0, 8.0, 16.0));
    assert_eq!(picture.rect(0), Rect::new(0.0, 6.0, 30.0, 10.0));
}

#[test]
fn a_picture_of_no_parts_is_empty() {
    let picture = ThoughtPicture::overlaid(&[], Vec2::new(5.0, 5.0));
    assert!(picture.is_empty());
    assert_eq!(picture.size(), Vec2::ZERO);
    assert_eq!(picture.rect(0), Rect::default());
}
