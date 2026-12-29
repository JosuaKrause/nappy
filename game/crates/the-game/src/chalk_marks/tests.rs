use super::*;
use base::Vec2;
use paint::{FakePictures, PictureNow};

fn drawn(now: MarksNow) -> Vec<Drawn> {
    let size = Vec2::new(32.0, 20.0);
    let pictures = FakePictures(
        [ON_OFFER, READ]
            .map(|name| (name.to_owned(), size))
            .to_vec(),
    );
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(0.0, 0.0, 500.0, 500.0),
        ..list.now()
    });
    ChalkMarks::new(&pictures).draw(now, &pictures, &mut list);
    list.drawn().to_vec()
}

/// She learns that she has read it by the line under it, which does not fade whatever the mark did at that moment.
#[test]
fn a_mark_breathes_until_it_is_read_and_stands_whole_from_then_on() {
    let at = Vec2::new(200.0, 100.0);
    let on_offer = |pulsed: f64| {
        let drawn = drawn(MarksNow {
            on_offer: Some(at),
            pulsed,
            read: None,
        });
        assert_eq!(drawn.len(), 1);
        assert_eq!(drawn[0].layer, Layer::GroundMarks);
        f64::from(drawn[0].tint.a)
    };
    let (up, down) = (
        on_offer(std::f64::consts::FRAC_PI_4),
        on_offer(std::f64::consts::PI * 0.75),
    );
    assert!(up > 0.99 && (down - 0.5).abs() < 0.01, "{up} {down}");
    let read = drawn(MarksNow {
        on_offer: None,
        pulsed: std::f64::consts::PI * 0.75,
        read: Some(at),
    });
    assert_eq!(read.len(), 1);
    assert_eq!(read[0].tint.a, 1.0);
    let middle = Rect::at(at - Vec2::new(16.0, 10.0), Vec2::new(32.0, 20.0));
    assert!(
        matches!(read[0].what, Shape::Picture { picture: PictureId(1), on, .. } if on == middle)
    );
}

#[test]
fn a_day_with_no_mark_draws_none_and_a_sheet_without_it_is_named() {
    assert!(drawn(MarksNow::default()).is_empty());
    let missing: Vec<_> = ChalkMarks::new(&FakePictures(Vec::new()))
        .missing()
        .collect();
    assert_eq!(missing, [ON_OFFER, READ]);
}
