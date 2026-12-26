//! What stands at the city's edge and what is drawn of it, the water along the whole south edge and the fountain's
//! water, held to what the old game answered (`game/recordings/water-and-edge/ask.sh`), bit for bit.
//!
//! The harbor's water and the splash are laid by [`paint::Harbor`], not by this part; they are held here since the
//! south edge is this part's to prove.

use base::{Cell, CitySizes, Color, Rect, StreetLattice, Vec2};
use paint::{
    DrawList, Drawn, FakePictures, Harbor, HarborPicture, Look, PictureNow, Pictures, Shape,
};
use std::path::PathBuf;
use water_and_edge::{Edge, EdgeLook, FountainWater};

/// The seeds of the small set.
const SMALL: [i64; 1] = [4242];

/// An answers file of the set asked for: the small one beside the tests, or the folder `OLD_GAME_ANSWERS` names.
fn answers(name: &str) -> String {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let path = folder.join(name);
    std::fs::read_to_string(&path).unwrap_or_else(|fault| panic!("{}: {fault}", path.display()))
}

/// The seeds there are answers for.
fn seeds() -> Vec<i64> {
    let Some(folder) = std::env::var_os("OLD_GAME_ANSWERS") else {
        return SMALL.to_vec();
    };
    let mut seeds: Vec<i64> = std::fs::read_dir(folder)
        .expect("the folder of the answers")
        .filter_map(|entry| {
            let name = entry.expect("an entry").file_name();
            let name = name.to_str()?;
            name.strip_prefix("edge-")?
                .strip_suffix(".txt")?
                .parse()
                .ok()
        })
        .collect();
    seeds.sort_unstable();
    assert!(!seeds.is_empty(), "no answers in the folder");
    seeds
}

fn bytes(hex: &str) -> Vec<u8> {
    (0..hex.len() / 2)
        .map(|at| u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("hex"))
        .collect()
}

/// A float of 64 bits.
fn number(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex).try_into().expect("eight bytes"))
}

fn single(bytes: &[u8], at: usize) -> f32 {
    f32::from_le_bytes(bytes[at..at + 4].try_into().expect("four bytes"))
}

/// A place, by the bits of its two parts.
fn place(hex: &str) -> Vec2 {
    let bytes = bytes(hex);
    Vec2 {
        x: single(&bytes, 0),
        y: single(&bytes, 4),
    }
}

fn color(hex: &str) -> Color {
    let bytes = bytes(hex);
    Color {
        r: single(&bytes, 0),
        g: single(&bytes, 4),
        b: single(&bytes, 8),
        a: single(&bytes, 12),
    }
}

/// An area by the two places a line has for it.
fn area(at: &str, size: &str) -> Rect {
    Rect::at(place(at), place(size))
}

/// The lines of a file that begin with `what`, each split into its words after it.
fn lines<'a>(file: &'a str, what: &'a str) -> impl Iterator<Item = Vec<&'a str>> {
    file.lines().filter_map(move |line| {
        let mut words = line.split(' ');
        (words.next() == Some(what)).then(|| words.collect())
    })
}

/// The table of pictures with the sizes the old game has for them.
fn pictures(file: &str) -> FakePictures {
    FakePictures(
        lines(file, "size")
            .map(|words| (words[0].to_string(), place(words[1])))
            .collect(),
    )
}

/// What is told of one thing drawn: its layer, picture, part of it (none for the whole), where, its tint and the height
/// it stands at.
type Told = (u8, String, Rect, Rect, Color, f64);

fn told(drawn: &Drawn, pictures: &FakePictures) -> Told {
    let (picture, part, on) = match drawn.what {
        Shape::Picture { picture, on, turn } => {
            assert_eq!(turn.angle, 0.0);
            assert!(!turn.is_mirrored);
            (picture, Rect::new(0.0, 0.0, 0.0, 0.0), on)
        }
        Shape::Part { picture, part, on } => (picture, part, on),
        ref other => panic!("a picture: {other:?}"),
    };
    (
        drawn.layer as u8,
        pictures.name(picture).to_string(),
        part,
        on,
        drawn.tint,
        drawn.feet,
    )
}

/// The city's numbers: its streets, its main road and where its ground ends.
fn edge_of(file: &str) -> Edge {
    let city = lines(file, "city").next().expect("the city");
    let whole = |at: usize| city[at].parse::<i32>().expect("a number");
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let streets = lines(file, "lattice").next().expect("the lattice");
    assert_eq!(
        lattice.up().period_px(),
        number(streets[0]),
        "the streets' period"
    );
    assert_eq!(
        lattice.up().middle_px(0),
        number(streets[1]),
        "the first street"
    );
    let world = lattice.grid().start_of(Cell::new(whole(2), whole(3)));
    Edge::new(&lattice, i64::from(whole(1)), world)
}

#[test]
fn the_ways_out_stand_where_the_old_game_has_them() {
    for seed in seeds() {
        let file = answers(&format!("edge-{seed}.txt"));
        let edge = edge_of(&file);
        let ends = lines(&file, "ends").next().expect("the ends");
        assert_eq!(edge.tunnel(), place(ends[0]), "seed {seed}: the tunnel");
        assert_eq!(edge.bridge(), place(ends[1]), "seed {seed}: the bridge");
    }
}

/// Everything drawn in one state of the city, as it is told.
fn drawn_in(look: &EdgeLook, edge: &Edge, pictures: &FakePictures, now: PictureNow) -> Vec<Told> {
    let mut list = DrawList::default();
    list.begin(now);
    look.draw(edge, 1.0, pictures, &mut list);
    list.drawn().iter().map(|one| told(one, pictures)).collect()
}

/// Every picture of the two ways out, the rail and the lanterns, by day, at dusk and without power, in order.
#[test]
fn the_edge_is_drawn_as_the_old_game_draws_it() {
    for seed in seeds() {
        let file = answers(&format!("edge-{seed}.txt"));
        let edge = edge_of(&file);
        let pictures = pictures(&file);
        let look = EdgeLook::new(&pictures);
        assert_eq!(look.missing().next(), None);
        // Each state with what the old game drew in it.
        let mut states: Vec<(String, PictureNow, Vec<Told>)> = Vec::new();
        for line in file.lines() {
            let words: Vec<&str> = line.split(' ').collect();
            match words[0] {
                "state" => {
                    let now = PictureNow {
                        lamps: number(words[2]),
                        is_powered: words[3] == "1",
                        ..PictureNow::default()
                    };
                    states.push((words[1].to_string(), now, Vec::new()));
                }
                "draw" => states.last_mut().expect("a state").2.push((
                    words[1].parse().expect("a layer"),
                    words[2].to_string(),
                    area(words[3], words[4]),
                    area(words[5], words[6]),
                    color(words[7]),
                    f64::from(place(words[8]).y),
                )),
                _ => {}
            }
        }
        assert_eq!(states.len(), 3, "seed {seed}: the states asked");
        for (name, now, asked) in states {
            let drawn = drawn_in(&look, &edge, &pictures, now);
            for (at, (one, other)) in drawn.iter().zip(&asked).enumerate() {
                assert_eq!(one, other, "seed {seed}, {name}, thing {at}");
            }
            assert_eq!(drawn.len(), asked.len(), "seed {seed}, {name}: how many");
        }
    }
}

#[test]
fn what_hangs_over_the_street_is_what_the_old_game_says() {
    for seed in seeds() {
        let file = answers(&format!("edge-{seed}.txt"));
        let edge = edge_of(&file);
        let pictures = pictures(&file);
        let areas = EdgeLook::new(&pictures).overhangs(&edge, &pictures);
        let rects = |what: &'static str| {
            lines(&file, what)
                .map(|words| area(words[0], words[1]))
                .collect::<Vec<Rect>>()
        };
        let over: Vec<Rect> = areas.iter().map(|(over, _)| *over).collect();
        let dark: Vec<Rect> = areas
            .iter()
            .map(|(_, dark)| *dark)
            .filter(|dark| dark.has_area())
            .collect();
        assert!(!rects("over").is_empty());
        assert_eq!(over, rects("over"), "seed {seed}: over");
        assert_eq!(dark, rects("dark"), "seed {seed}: dark");
    }
}

/// What is laid on the list of the harbor: which picture, where, from where on it, and whether on its head.
fn harbor_laid(list: &DrawList) -> Vec<(HarborPicture, Rect, Rect, bool)> {
    list.drawn()
        .iter()
        .map(|drawn| match drawn.what {
            Shape::Harbor {
                picture,
                part,
                on,
                is_upside_down,
            } => (picture, on, part, is_upside_down),
            ref other => panic!("the harbor: {other:?}"),
        })
        .collect()
}

/// Every cell of the shore, from the wall's foot south to the end of what is painted, and every cell of the wall.
#[test]
fn the_water_along_the_whole_south_edge_is_laid_as_the_old_game_lays_it() {
    for seed in seeds() {
        let file = answers(&format!("water-{seed}.txt"));
        let foot = lines(&file, "foot").next().expect("the foot");
        let harbor = Harbor {
            foot: number(foot[0]),
        };
        // The old game had the wet stone and the water in one picture, the stone's rows below the water's.
        let stone_row: f64 = foot[1].parse().expect("a row");
        let cells = |what: &'static str| {
            lines(&file, what)
                .map(|words| area(words[0], words[1]))
                .collect::<Vec<Rect>>()
        };
        let (water, wall) = (cells("cell"), cells("wall"));
        assert!(
            water.len() > 1000 && wall.len() > 100,
            "seed {seed}: a shore"
        );

        let mut list = DrawList::default();
        for cell in &water {
            harbor.lay_water(*cell, &mut list);
        }
        let laid = harbor_laid(&list);
        let asked: Vec<(HarborPicture, Rect, Rect, bool)> = lines(&file, "lay")
            .map(|words| {
                let on = area(words[0], words[1]);
                let part = area(words[3], words[4]);
                (HarborPicture::Water, on, part, words[2] == "1")
            })
            .collect();
        assert!(asked.iter().any(|(.., upside_down)| *upside_down));
        for (at, (one, other)) in laid.iter().zip(&asked).enumerate() {
            assert_eq!(one, other, "seed {seed}: piece {at}");
        }
        assert_eq!(laid.len(), asked.len(), "seed {seed}: how many pieces");

        let mut list = DrawList::default();
        for cell in &wall {
            harbor.lay_on_the_wall(*cell, &mut list);
        }
        let splash: Vec<(Rect, Rect)> = harbor_laid(&list)
            .into_iter()
            .map(|(picture, on, mut part, _)| {
                if picture == HarborPicture::WetStone {
                    part.position += Vec2::new(0.0, stone_row);
                }
                (on, part)
            })
            .collect();
        let asked: Vec<(Rect, Rect)> = lines(&file, "splash")
            .map(|words| (area(words[0], words[1]), area(words[2], words[3])))
            .collect();
        for (at, (one, other)) in splash.iter().zip(&asked).enumerate() {
            assert_eq!(one, other, "seed {seed}: strip {at}");
        }
        assert_eq!(splash.len(), asked.len(), "seed {seed}: how many strips");
    }
}

/// The picture at five moments and at each of its boundaries, and where each of the six is laid.
#[test]
fn a_fountains_water_goes_round_as_the_old_games_does() {
    let file = answers("fountain.txt");
    let pictures = pictures(&file);
    let water = FountainWater::new("fountain", &pictures);
    let stands = place(lines(&file, "foot").next().expect("a place")[0]);
    let drawn = |seconds: f64| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            seconds,
            ..PictureNow::default()
        });
        water.draw(&stands, 1.0, &pictures, &mut list);
        let [one] = list.drawn() else {
            panic!("one picture at {seconds}");
        };
        match one.what {
            Shape::Picture { picture, on, .. } => (pictures.name(picture).to_string(), on),
            ref other => panic!("a picture: {other:?}"),
        }
    };
    let mut moments = 0;
    for words in lines(&file, "moment") {
        let seconds = number(words[0]);
        let (name, _) = drawn(seconds);
        assert!(
            name.ends_with(&format!("_water_{}", words[1])),
            "at {seconds} s: {name}, not frame {}",
            words[1]
        );
        moments += 1;
    }
    assert!(moments > 50);
    let mut laid = 0;
    for words in lines(&file, "water") {
        let frame: f64 = words[0].parse().expect("a frame");
        let (name, on) = drawn(frame * 0.11 + 0.05);
        assert!(name.ends_with(&format!("_water_{}", words[0])), "{name}");
        assert_eq!(on, area(words[1], words[2]), "frame {frame}");
        laid += 1;
    }
    assert_eq!(laid, 6);
}
