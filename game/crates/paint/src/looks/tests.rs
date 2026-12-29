use super::{
    HALO_MOST, HALO_PLACES, HaloNow, Overhangs, SHADOW_OVAL_PICTURE, SHADOW_WAYS, Shadow, caret,
    carets, carets_rect, cast, lay_over_the_grey, slice_feet, trace_halo,
};
use crate::{DrawList, Drawn, FakePictures, Layer, PartOf, Pictures, Shape, Shine};
use base::{Color, Rect, Vec2, palette};
use rows::picture_sizes::HALO_MARGIN;

#[test]
fn a_thing_in_a_tunnel_has_its_mark_as_soon_as_its_foremost_edge_is_out_of_the_dark() {
    let rect = |y, height| Rect::at(Vec2::new(0.0, y), Vec2::new(100.0, height));
    let mut list = crate::DrawList::default();
    list.lie_under(&Overhangs {
        areas: vec![(rect(0.0, 60.0), rect(0.0, 40.0))],
    });
    assert!(list.overhangs().hides(Vec2::new(50.0, 39.0)));
    assert!(!list.overhangs().hides(Vec2::new(50.0, 41.0)));
    list.clear();
    assert!(list.overhangs().covers(rect(50.0, 9.0)), "it stays there");
}

#[test]
fn slices_come_from_far_to_near_whichever_end_is_named_first() {
    let [top, foot] = [Vec2::new(10.0, 0.0), Vec2::new(10.0, 90.0)];
    let feet = slice_feet(foot, top, 3);
    assert_eq!(feet, slice_feet(top, foot, 3));
    assert!(feet.windows(2).all(|pair| pair[0].y() < pair[1].y()));
    assert_eq!(feet[2], foot);
}

fn pictures() -> FakePictures {
    let size = Vec2::new(16.0, 32.0);
    FakePictures(
        ["man", SHADOW_OVAL_PICTURE]
            .map(|name| (name.to_owned(), size))
            .into(),
    )
}

#[test]
fn shadows_lie_on_their_own_layer_in_the_one_dark_the_rendered_ones_first() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let oval = Rect::new(1.0, 2.0, 30.0, 10.0);
    let mut list = DrawList::default();
    let shadows = [Shadow::Oval(oval), Shadow::Rendered(man, Vec2::ONE)];
    cast(&shadows, Vec2::new(5.0, 90.0), &table, &mut list);
    let circle = table.find(SHADOW_OVAL_PICTURE).expect("in the table");
    let laid = Rect::new(1.0, 1.0, 16.0, 32.0);
    let shapes = [Shape::picture(man, laid), Shape::picture(circle, oval)];
    let expected =
        shapes.map(|what| Drawn::new(Layer::Shadows, 90.0, what).tinted(palette::SHADOW));
    assert_eq!(list.drawn(), expected);
}

#[test]
fn only_the_pictures_of_the_thing_itself_have_a_rim() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let mut list = DrawList::default();
    let on = Rect::new(0.0, 0.0, 16.0, 32.0);
    list.add(Drawn::new(Layer::Entities, 1.0, Shape::picture(man, on)));
    let from = list.drawn().len();
    cast(&[Shadow::Oval(on)], Vec2::ZERO, &table, &mut list);
    list.stand(man, Vec2::new(8.0, 32.0), &table);
    list.add(list.drawn()[0].clone().shining(Shine::Light));
    caret(Vec2::ZERO, 10.0, Color::WHITE, false, 0.0, &mut list);
    let before = list.drawn().len();
    let mut glow = HaloNow {
        color: palette::HALO_STRONG,
        strength: 0.0,
    };
    trace_halo(glow, 3, from, &mut list);
    assert_eq!(
        list.drawn().len(),
        before,
        "a halo that is out draws nothing"
    );
    glow.strength = 1.0;
    trace_halo(glow, 3, from, &mut list);
    assert_eq!(list.drawn().len(), before + HALO_PLACES);
    for drawn in &list.drawn()[from..from + HALO_PLACES] {
        assert_eq!(drawn.layer, Layer::Entities);
        assert_eq!(drawn.shine, Shine::Halo(3));
        assert_eq!(drawn.tint, palette::HALO_STRONG.faded_to(HALO_MOST));
        assert_eq!(drawn.feet, 32.0);
    }
}

/// The noise is the thing's own: the air it blows and whoever stands about it have no rim and are grey after a loss, and who
/// comes with it has no rim but his colors.
#[test]
fn what_is_only_with_a_thing_or_round_it_has_no_rim() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let glow = HaloNow {
        color: palette::HALO_STRONG,
        strength: 1.0,
    };
    for (of, rims, in_color) in [
        (PartOf::TheThing, 2, 2),
        (PartOf::ItsCompany, 1, 2),
        (PartOf::ItsSurroundings, 1, 1),
    ] {
        let mut thing = DrawList::default();
        thing.stand(man, Vec2::new(8.0, 32.0), &table);
        thing.stand(man, Vec2::new(8.0, 20.0), &table);
        thing.all_are(1, of);
        let mut over = DrawList::default();
        lay_over_the_grey(&thing, &mut over);
        assert_eq!(over.drawn().len(), in_color, "{of:?}");
        trace_halo(glow, 0, 0, &mut thing);
        let traced = thing.drawn().iter();
        let traced: Vec<_> = traced.filter(|one| one.shine == Shine::Halo(0)).collect();
        assert_eq!(traced.len(), rims * HALO_PLACES, "{of:?}");
        // It stands behind what it traces, whoever stands farther off beside it.
        let feet = if rims == 2 { 20.0 } else { 32.0 };
        assert!(traced.iter().all(|one| one.feet == feet), "{of:?}");
    }
}

/// It lies over who stands farther off and under the thing itself, its farthest slice too, and whoever stands nearer.
#[test]
fn a_rim_is_right_behind_its_thing() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let mut list = DrawList::default();
    list.stand(man, Vec2::new(0.0, 50.0), &table);
    list.stand(man, Vec2::new(0.0, 10.0), &table);
    let from = list.drawn().len();
    list.stand(man, Vec2::new(4.0, 30.0), &table);
    list.stand(man, Vec2::new(4.0, 20.0), &table);
    let glow = HaloNow {
        color: Color::WHITE,
        strength: 1.0,
    };
    trace_halo(glow, 0, from, &mut list);
    list.sort();
    let order: Vec<(bool, f64)> = list
        .drawn()
        .iter()
        .map(|drawn| (drawn.shine == Shine::Halo(0), drawn.feet))
        .collect();
    let rim = vec![(true, 20.0); 2 * HALO_PLACES];
    let behind = [(false, 10.0)];
    let before = [(false, 20.0), (false, 30.0), (false, 50.0)];
    assert_eq!(order, [&behind[..], &rim, &before].concat());
}

/// The rim is the thing's own drawing moved: a cordon's tape, a slanted picture, would else have its twelve places on
/// one spot, under itself.
#[test]
fn every_kind_of_picture_has_its_rim_at_the_places_round_it() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let on = Rect::new(0.0, 0.0, 16.0, 32.0);
    let part = Rect::new(2.0, 4.0, 8.0, 8.0);
    let whole = Shape::picture(man, on);
    let piece = Shape::Part {
        picture: man,
        part,
        on,
    };
    let repeated = Shape::Tiled {
        picture: man,
        on,
        anchor: Vec2::new(3.0, 5.0),
    };
    let slanted = Shape::Slanted {
        picture: man,
        part,
        at: Vec2::new(1.0, 2.0),
        right: Vec2::new(16.0, 4.0),
        down: Vec2::new(0.0, 32.0),
    };
    // Where it is laid, and the rest of it, which the rim keeps.
    let apart = |mut what: Shape| {
        let mut places = Vec::new();
        match &mut what {
            Shape::Picture { on, .. } | Shape::Part { on, .. } => {
                places.push(std::mem::take(&mut on.position));
            }
            Shape::Tiled { on, anchor, .. } => {
                places.push(std::mem::take(&mut on.position));
                places.push(std::mem::take(anchor));
            }
            Shape::Slanted { at, .. } => places.push(std::mem::take(at)),
            _ => panic!("no picture"),
        }
        (places, what)
    };
    let glow = HaloNow {
        color: Color::WHITE,
        strength: 1.0,
    };
    for what in [whole, piece, repeated, slanted] {
        let mut list = DrawList::default();
        list.add(Drawn::new(Layer::Entities, 1.0, what.clone()));
        trace_halo(glow, 0, 0, &mut list);
        let (own, rest) = apart(what);
        let mut moves: Vec<Vec2> = Vec::new();
        for rim in &list.drawn()[..HALO_PLACES] {
            let (places, traced) = apart(rim.what.clone());
            assert_eq!(traced, rest);
            let by = places[0] - own[0];
            assert!(
                (by.length() - HALO_MARGIN).abs() < 1e-4,
                "{by:?} of {rest:?}"
            );
            for (place, own) in places.iter().zip(&own) {
                assert!((*place - *own).distance_to(by) < 1e-4, "{rest:?}");
            }
            assert!(moves.iter().all(|other| other.distance_to(by) > 0.5));
            moves.push(by);
        }
        assert_eq!(moves.len(), HALO_PLACES, "{rest:?}");
    }
}

#[test]
fn two_carets_cover_both_and_rise_over_the_bridge_together() {
    let at = Vec2::new(100.0, 100.0);
    let single = carets_rect(at, 10.0, false);
    assert_eq!(single, Rect::new(89.0, 91.0, 22.0, 15.0));
    let both = carets_rect(at, 10.0, true);
    assert_eq!(both, Rect::new(89.0, 82.5, 22.0, 23.5));
    let mut list = DrawList::default();
    // Over the upper one alone.
    list.lie_under(&Overhangs {
        areas: vec![(Rect::new(0.0, 0.0, 200.0, 85.0), Rect::default())],
    });
    carets(at, 10.0, Color::WHITE, false, true, 0.0, &mut list);
    assert!(
        list.drawn()
            .iter()
            .all(|drawn| drawn.layer == Layer::Warning)
    );
    list.clear();
    caret(at, 10.0, Color::WHITE, false, 0.0, &mut list);
    assert!(
        list.drawn()
            .iter()
            .all(|drawn| drawn.layer == Layer::Entities)
    );
    let filled: Vec<&Shape> = list.drawn().iter().map(|drawn| &drawn.what).collect();
    assert!(matches!(
        filled[..],
        [Shape::Outline(_), Shape::Line(_, 2.0)]
    ));
}

#[test]
fn a_halo_that_is_nearly_out_goes_out() {
    let mut now = HaloNow {
        color: Color::WHITE,
        strength: 1e-7,
    };
    let out = HaloNow {
        strength: 0.0,
        ..now
    };
    now.ease_toward(out, 0.0);
    assert_eq!(now.strength, 0.0);
}

/// Hollow, the lower lies over the upper, whose point would stand in its middle; filled, the upper over the lower.
#[test]
fn which_of_two_carets_lies_over_the_other_hangs_on_their_middle() {
    let tips = |is_hollow| {
        let mut list = DrawList::default();
        carets(
            Vec2::ZERO,
            10.0,
            Color::WHITE,
            is_hollow,
            true,
            0.0,
            &mut list,
        );
        let lines = list.drawn().iter().filter_map(|drawn| {
            if let Shape::Line(points, 2.0) = &drawn.what {
                Some(points[2].y())
            } else {
                None
            }
        });
        lines.collect::<Vec<f64>>()
    };
    assert_eq!(tips(true), [-3.5, 5.0]);
    assert_eq!(tips(false), [5.0, -3.5]);
}

#[test]
fn the_rim_of_a_thing_drawn_smooth_is_smooth_too() {
    let table = pictures();
    let man = table.find("man").expect("in the table");
    let on = Rect::new(0.0, 0.0, 16.0, 32.0);
    let mut list = DrawList::default();
    list.add(Drawn::new(Layer::Entities, 1.0, Shape::picture(man, on)));
    list.add(Drawn::new(Layer::Entities, 1.0, Shape::picture(man, on)).smooth());
    let glow = HaloNow {
        color: Color::WHITE,
        strength: 1.0,
    };
    trace_halo(glow, 0, 0, &mut list);
    let smooth: Vec<bool> = list.drawn().iter().map(|drawn| drawn.is_smooth).collect();
    assert_eq!(smooth[..2], [false, true]);
    assert_eq!(smooth.len(), 2 + 2 * HALO_PLACES);
    assert!(smooth[2..].chunks(2).all(|pair| pair == [false, true]));
}

/// The table of pictures, which says when it is asked for one by name.
struct Asked(FakePictures, std::cell::Cell<u32>);
impl Pictures for Asked {
    fn find(&self, name: &str) -> Option<crate::PictureId> {
        self.1.set(self.1.get() + 1);
        self.0.find(name)
    }
    fn region(&self, picture: crate::PictureId) -> crate::Region {
        self.0.region(picture)
    }
    fn name(&self, picture: crate::PictureId) -> &str {
        self.0.name(picture)
    }
    fn of_the_ground(&self, source: i64, which: u32) -> Option<crate::PictureId> {
        self.0.of_the_ground(source, which)
    }
}

/// A walker casts a rendered shadow alone, many times a picture: nothing is looked up by name for it.
#[test]
fn a_thing_with_no_oval_asks_for_no_picture_by_name() {
    let asked = Asked(pictures(), 0.into());
    let man = asked.0.find("man").expect("in the table");
    let mut list = DrawList::default();
    let rendered = Shadow::Rendered(man, Vec2::ZERO);
    cast(&[rendered], Vec2::ZERO, &asked, &mut list);
    assert_eq!((asked.1.get(), list.drawn().len()), (0, 1));
    let oval = Shadow::Oval(Rect::new(0.0, 0.0, 30.0, 10.0));
    cast(&[oval, rendered, oval], Vec2::ZERO, &asked, &mut list);
    assert_eq!((asked.1.get(), list.drawn().len()), (1, 4));
}

#[test]
fn a_slice_stands_at_the_middle_of_its_share_and_end_on_at_the_near_end() {
    let at = Vec2::new;
    let across = slice_feet(at(-30.0, 5.0), at(30.0, 5.0), 3);
    assert_eq!(across, [at(-20.0, 5.0), at(0.0, 5.0), at(20.0, 5.0)]);
    let down = slice_feet(at(4.0, 30.0), at(4.0, -30.0), 3);
    assert_eq!(down, [at(4.0, -10.0), at(4.0, 10.0), at(4.0, 30.0)]);
    // A length whose shares do not come back to it: the last feet are the end itself.
    let near = at(0.0, 0.1 + 0.2 + 1234.567);
    assert_eq!(slice_feet(at(0.0, 0.3), near, 7)[6], near);
}

#[test]
fn where_something_hangs_with_no_dark_under_it_nothing_is_hidden() {
    let beams = Overhangs {
        areas: vec![(Rect::new(-320.0, -384.0, 640.0, 384.0), Rect::default())],
    };
    assert!(!beams.hides(Vec2::new(0.0, -200.0)));
}

/// Two words swapped would give somebody walking east the shadow of one walking west.
#[test]
fn each_way_of_a_shadow_is_named_as_it_faces() {
    for (sector, word) in (0..).zip(SHADOW_WAYS) {
        let way = base::eight_direction::way(sector);
        assert_eq!(base::eight_direction::nearest(way), sector);
        let side = |at: f64| {
            if at.abs() < 0.5 {
                0
            } else {
                at.signum() as i32
            }
        };
        let named = |plus, minus| i32::from(word.contains(plus)) - i32::from(word.contains(minus));
        assert_eq!(
            (side(way.x()), side(way.y())),
            (named("east", "west"), named("south", "north")),
            "{word}"
        );
    }
}

/// `FADE_IN_SECONDS`, `FADE_OUT_SECONDS` and `MAX_ALPHA` of the old `entity_halo.gd`.
#[test]
fn a_halo_takes_three_tenths_to_come_and_eight_tenths_to_go_and_is_never_solid() {
    let at = |strength| HaloNow {
        color: Color::WHITE,
        strength,
    };
    let mut halo = at(0.0);
    halo.ease_toward(at(1.0), 0.15);
    assert!((halo.strength - 0.5).abs() < 1e-9, "{}", halo.strength);
    halo = at(1.0);
    halo.ease_toward(at(0.0), 0.4);
    assert!((halo.strength - 0.5).abs() < 1e-9, "{}", halo.strength);
    assert_eq!(HALO_MOST, 0.75);
}

/// `LossCauseCopy`: the thing alone keeps its colors over the grey, in its own coat, and nothing that is not its picture.
#[test]
fn what_ended_the_day_lies_over_the_grey_in_its_own_colors() {
    let pictures = pictures();
    let man = pictures.find("man").expect("it has it");
    let stands = |layer, shine| Drawn {
        layer,
        shine,
        ..Drawn::standing(man, Vec2::ZERO, None, false, &pictures)
    };
    let mut thing = DrawList::default();
    thing.add(stands(Layer::Shadows, Shine::Plain));
    thing.add(stands(Layer::Entities, Shine::Plain));
    thing.add(stands(Layer::Entities, Shine::ByNumber(3)));
    thing.add(stands(Layer::GroundLight, Shine::Light));
    let mut list = DrawList::default();
    let grey = Drawn::new(Layer::Overhead, 0.0, Shape::Filled(Rect::default()));
    list.add(grey.clone());
    lay_over_the_grey(&thing, &mut list);
    list.sort();
    let shines: Vec<Shine> = list.drawn().iter().map(|drawn| drawn.shine).collect();
    assert_eq!(list.drawn()[0], grey);
    assert_eq!(shines[1..], [Shine::InItsOwnColor, Shine::ByNumber(3)]);
    assert!(
        list.drawn()
            .iter()
            .all(|drawn| drawn.layer == Layer::Overhead)
    );
}

/// `LossFocus`: a list that shows no carets takes none, the doubled one neither, and the next picture has them again.
#[test]
fn no_caret_is_drawn_where_the_picture_shows_none() {
    let mut list = DrawList::default();
    let mut drawn = |shows| {
        list.clear();
        list.show_carets(shows);
        caret(Vec2::ZERO, 8.0, Color::WHITE, false, 0.0, &mut list);
        carets(Vec2::ZERO, 8.0, Color::WHITE, false, true, 0.0, &mut list);
        list.drawn().len()
    };
    assert_eq!(drawn(false), 0);
    assert!(drawn(true) > 0);
}
