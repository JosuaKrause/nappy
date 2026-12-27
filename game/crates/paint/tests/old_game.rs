//! The shade, the caret and the halo held to what the old game answered (`game/recordings/paint/ask.sh`), bit for bit.

use base::{Color, Rect, Vec2, polygons};
use paint::{
    DrawList, FakePictures, HALO_MOST, HALO_PLACES, HaloNow, Shade, Shape, caret, trace_halo,
};
use paint::{Drawn, Layer, Pictures, shade};

const ANSWERS: &str = include_str!("old_game/paint.answers");

fn bytes(hex: &str) -> Vec<u8> {
    (0..hex.len() / 2)
        .map(|at| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("hex"))
        .collect()
}
fn places(hex: &str) -> Vec<Vec2> {
    bytes(hex)
        .as_chunks::<8>()
        .0
        .iter()
        .map(|[a, b, c, d, e, f, g, h]| Vec2 {
            x: f32::from_le_bytes([*a, *b, *c, *d]),
            y: f32::from_le_bytes([*e, *f, *g, *h]),
        })
        .collect()
}
fn number(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex).try_into().expect("eight bytes"))
}
fn outline(text: &str) -> Vec<Vec2> {
    let (count, hex) = text.split_once(':').expect("a count and its places");
    let places = places(hex);
    assert_eq!(places.len().to_string(), count);
    places
}
fn outlines(text: &str) -> Vec<Vec<Vec2>> {
    text.split('/')
        .filter(|one| !one.is_empty())
        .map(outline)
        .collect()
}
fn color(hex: &str) -> Color {
    let [r, g, b] = bytes(hex)
        .as_chunks::<4>()
        .0
        .iter()
        .map(|four| f32::from_le_bytes(*four))
        .collect::<Vec<f32>>()[..]
    else {
        panic!("three parts");
    };
    Color { r, g, b, a: 1.0 }
}
fn asked(what: &str) -> Vec<Vec<&'static str>> {
    let lines: Vec<Vec<&str>> = ANSWERS
        .lines()
        .map(|line| line.split(' ').collect::<Vec<_>>())
        .filter(|parts| parts[0] == what)
        .collect();
    assert!(!lines.is_empty(), "nothing was asked about {what}");
    lines
}

#[test]
fn shade_is_cut_as_the_old_game_cuts_it() {
    for line in asked("shade") {
        let mut area = Shade::default();
        for one in outlines(line[1]) {
            area.lay(one);
        }
        let beside = outlines(line[2]);
        assert_eq!(area.0, outlines(line[3]), "laid");
        let areas = [
            Rect::new(20.0, 20.0, 40.5, 60.0),
            Rect::new(60.5, 20.0, 50.0, 90.25),
        ];
        assert_eq!(area.within(&areas).0, outlines(line[4]), "within");
        assert_eq!(area.without(&beside).0, outlines(line[5]), "without");
        let around = places(line[6]);
        assert_eq!(area.bounds(), Rect::at(around[0], around[1]), "bounds");
        assert_eq!(shade::size_of(&beside[0]), number(line[7]), "size");
    }
}

#[test]
fn a_caret_is_the_old_games() {
    for line in asked("caret") {
        let mut list = DrawList::default();
        let at = places(line[1])[0];
        caret(at, number(line[2]), Color::WHITE, true, 0.0, &mut list);
        let shapes: Vec<&Shape> = list.drawn().iter().map(|drawn| &drawn.what).collect();
        let [
            Shape::Outline(whole),
            Shape::Outline(middle),
            Shape::Line(inner, _),
            Shape::Line(outer, _),
        ] = shapes[..]
        else {
            panic!("a band, its middle and the two lines: {shapes:?}");
        };
        assert_eq!(*whole, outline(line[3]));
        assert_eq!(*middle, outline(line[4]));
        assert_eq!((&inner[..3], inner[3]), (&middle[..], middle[0]));
        assert_eq!((&outer[..3], outer[3]), (&whole[..], whole[0]));
        assert!(polygons::is_inside(middle[0], whole));
    }
}

/// The old rim keeps its cover, three quarters at most, and the new one its share of that, so that number is held to
/// within the last digits; the color is to the bit.
#[test]
fn a_halo_eases_as_the_old_one_does() {
    for line in asked("halo") {
        let mut now = HaloNow {
            color: Color::WHITE,
            strength: 0.0,
        };
        for step in line[2].split('/') {
            let parts: Vec<&str> = step.split(':').collect();
            let wanted = HaloNow {
                color: color(parts[1]),
                strength: number(parts[0]),
            };
            now.ease_toward(wanted, number(parts[2]));
            assert!((now.strength * HALO_MOST - number(parts[3])).abs() < 1e-12);
            assert_eq!(now.color, color(parts[4]));
        }
    }
}

#[test]
fn a_halo_stands_at_the_old_twelve_places() {
    let pictures = FakePictures(vec![("man".to_owned(), Vec2::new(8.0, 16.0))]);
    let man = pictures.find("man").expect("in the table");
    let at = Rect::new(0.0, 0.0, 8.0, 16.0);
    let mut list = DrawList::default();
    list.add(Drawn::new(Layer::Entities, 16.0, Shape::picture(man, at)));
    let glow = HaloNow {
        color: Color::WHITE,
        strength: 1.0,
    };
    trace_halo(glow, 0, 0, &mut list);
    let ring: Vec<Vec2> = list.drawn()[..HALO_PLACES]
        .iter()
        .filter_map(|drawn| match drawn.what {
            Shape::Picture { on, .. } => Some(on.position),
            Shape::Part { .. }
            | Shape::Tiled { .. }
            | Shape::Filled(_)
            | Shape::Outline(_)
            | Shape::Line(..)
            | Shape::Slanted { .. }
            | Shape::Faded { .. }
            | Shape::Harbor { .. }
            | Shape::Text { .. } => None,
        })
        .collect();
    assert_eq!(ring.len(), HALO_PLACES);
    // The sine of the machine that answered may be a last digit off the page's.
    for (here, there) in ring.iter().zip(outline(asked("halo")[0][1])) {
        assert!(here.distance_to(there) < 1e-6, "{here:?} {there:?}");
    }
}
