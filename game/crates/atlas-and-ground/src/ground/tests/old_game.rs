//! The ground the old game laid, piece by piece, against the ground laid here: the recordings of
//! `game/recordings/atlas-and-ground/`, the small set beside the crate's tests, a larger one in the folder that
//! `OLD_GAME_ANSWERS` names.
//!
//! Each file is one city on one day. The city is the one `facts` recorded, its tiles changed as the day changed them;
//! the day's ground of every tile is handed to the ground as `ports::Dressing` answers it, since it is `city-dressing`'s
//! work, and the sheets are the composed sheet's pictures and their sizes. The day's walk marks the curbs of every third
//! diagonal, so that tinted and plain curbs lie beside each other.

use super::super::lay;
use crate::GroundAsk;
use crate::fakes::{Floors, Sheet};
use crate::paving::Paving;
use crate::source::source_of;
use base::{Cell, CitySizes, Json, OrderedMap, OrderedSet, Rect, StreetLattice, Vec2};
use facts::{CityDraft, DayWalk, EscapeWalk, Tile};
use paint::{PictureId, Pictures};
use rows::ground_kit;
use std::path::PathBuf;

/// What a city asks of its sizes whose streets have tiles of another size than its blocks: `UNEVEN` of the script
/// `city_file.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];
const UNEVEN_SEED: i64 = 4247;

struct Bytes {
    all: Vec<u8>,
    at: usize,
}

impl Bytes {
    fn take<const N: usize>(&mut self) -> [u8; N] {
        let taken = self.all[self.at..self.at + N]
            .try_into()
            .expect("the file goes on");
        self.at += N;
        taken
    }

    fn byte(&mut self) -> u8 {
        self.take::<1>()[0]
    }

    fn short(&mut self) -> u16 {
        u16::from_le_bytes(self.take())
    }

    fn count(&mut self) -> usize {
        u32::from_le_bytes(self.take()) as usize
    }

    fn whole(&mut self) -> i32 {
        i32::from_le_bytes(self.take())
    }

    /// Four `f32`, as the bits they are.
    fn rect(&mut self) -> [u32; 4] {
        std::array::from_fn(|_| u32::from_le_bytes(self.take()))
    }

    fn runs(&mut self) -> Vec<u8> {
        let mut bytes = Vec::new();
        for _ in 0..self.count() {
            let length = self.short();
            let value = self.byte();
            bytes.extend(std::iter::repeat_n(value, usize::from(length)));
        }
        bytes
    }
}

fn bits(rect: Rect) -> [u32; 4] {
    [rect.position.x, rect.position.y, rect.size.x, rect.size.y].map(f32::to_bits)
}

/// A source as the file writes it: `-1` is 255.
fn source_in(byte: u8) -> i64 {
    if byte == 255 { -1 } else { i64::from(byte) }
}

fn folder() -> PathBuf {
    std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

/// The city `facts` recorded for `seed`, not finished, so that its day's tiles can be written on it.
fn city(seed: i64) -> CityDraft {
    let asked: OrderedMap<String, String> = UNEVEN
        .iter()
        .filter(|_| seed == UNEVEN_SEED)
        .map(|(name, said)| (name.to_string(), said.to_string()))
        .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join(format!("../facts/tests/old_game/answers/city-{seed}.json"));
    let text = std::fs::read_to_string(&path).expect("facts recorded this city");
    let file = Json::parse(&text).expect("it is JSON");
    let value = file.get("value").expect("a file holds a value");
    CityDraft::of_a_file(value, &lattice, &lattice.ground_rule()).expect("the city reads")
}

/// One recording read as far as its regions, with what the ground is asked through.
struct Recorded {
    file: Bytes,
    city: CityDraft,
    sheet: Sheet,
    floors: Floors,
    walk: DayWalk,
    /// How far round the map `painted` reaches, and what the old city painted each tile there with.
    around: i32,
    painted: Vec<u8>,
}

fn read(seed: i64, day: u32) -> Recorded {
    let path = folder().join(format!("ground-{seed}-day-{day}.bin"));
    let all = std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
    let mut file = Bytes { all, at: 0 };

    let pictures: Vec<(i64, u32, Vec2)> = (0..file.count())
        .map(|_| {
            let source = i64::from(file.short());
            let which = u32::from(file.byte());
            let [wide, deep] = std::array::from_fn(|_| f32::from_le_bytes(file.take()));
            (source, which, Vec2::new(f64::from(wide), f64::from(deep)))
        })
        .collect();
    let mut city = city(seed);
    let size = city.laid().size_in_tiles();
    for _ in 0..file.count() {
        let index = file.count() as i32;
        let kind = Tile::from_byte(file.byte()).expect("a tile type");
        city.set_tile(Cell::new(index % size.x, index / size.x), kind);
    }
    let sources = file.runs();
    assert_eq!(sources.len(), (size.x * size.y) as usize);
    let floors = Floors::new(move |tile| source_in(sources[(tile.y * size.x + tile.x) as usize]));
    let around = file.whole();
    let painted = file.runs();
    let marked: OrderedSet<Cell> = (0..size.y)
        .flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)))
        .filter(|tile| (tile.x + tile.y).rem_euclid(3) == 0)
        .collect();
    let walk = DayWalk::Escape(Box::new(EscapeWalk {
        streets: Vec::new(),
        tiles: OrderedSet::new(),
        street_tiles: marked,
        end_tiles: OrderedSet::new(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    Recorded {
        file,
        city,
        sheet: Sheet::new(pictures),
        floors,
        walk,
        around,
        painted,
    }
}

impl Recorded {
    fn ask(&self) -> GroundAsk<'_> {
        GroundAsk {
            city: self.city.so_far(),
            dressing: &self.floors,
            route: Some(&self.walk),
            pictures: &self.sheet,
        }
    }
}

/// The recordings in the folder, by city and day.
fn recordings() -> Vec<(i64, u32)> {
    let mut found: Vec<(i64, u32)> = std::fs::read_dir(folder())
        .expect("the answers stand there")
        .filter_map(|entry| {
            let name = entry.expect("a file").file_name().into_string().ok()?;
            let (seed, day) = name
                .strip_prefix("ground-")?
                .strip_suffix(".bin")?
                .split_once("-day-")?;
            Some((seed.parse().ok()?, day.parse().ok()?))
        })
        .collect();
    found.sort_unstable();
    // The small set's: a smaller folder would hold the ground to less than it says it does.
    for needed in [
        (4242, 1),
        (4242, 5),
        (4242, 9),
        (4242, 14),
        (4245, 9),
        (4247, 14),
    ] {
        assert!(found.contains(&needed), "no recording of {needed:?}");
    }
    found
}

/// The list of pictures the bake has to put together, in the crate's `lib.rs`, held to the old game's composed sheet.
#[test]
fn the_old_sheet_holds_the_pictures_the_crate_lists_and_no_others() {
    for (seed, day) in recordings() {
        let sheet = read(seed, day).sheet;
        let mut listed: Vec<(i64, u32)> =
            [0, 7, 13, 14, 15, 18, 19, 20, 30, 32, 33, 34, 35, 36, 37]
                .map(|source| (source, 0))
                .to_vec();
        for grass in [12, 17] {
            listed.extend((0..8).map(|which| (grass, which)));
        }
        let size_of = |source: i64, which: u32| {
            let picture = sheet.of_the_ground(source, which);
            sheet
                .region(picture.unwrap_or_else(|| panic!("no picture {source}/{which}")))
                .size
        };
        for name in ground_kit::names() {
            for source in [
                ground_kit::source_of(name),
                ground_kit::tinted_source_of(name),
            ] {
                if !listed.contains(&(source, 0)) {
                    listed.push((source, 0));
                }
                assert_eq!(size_of(source, 0), ground_kit::size_of(name), "{name}");
            }
        }
        assert_eq!(size_of(34, 0), Vec2::new(640.0, 352.0));
        assert_eq!(size_of(35, 0), Vec2::new(640.0, 384.0));
        let mut held: Vec<(i64, u32)> = (0..sheet.count())
            .map(|line| sheet.what(PictureId(line)))
            .collect();
        listed.sort_unstable();
        held.sort_unstable();
        assert_eq!(held, listed, "city {seed} day {day}");
    }
}

#[test]
fn every_tile_of_the_map_and_round_it_is_painted_as_the_old_city_painted_it() {
    for (seed, day) in recordings() {
        let recorded = read(seed, day);
        let asked = recorded.ask();
        let size = asked.city.map.size_in_tiles();
        let around = recorded.around;
        let tiles = (-around..size.y + around)
            .flat_map(|y| (-around..size.x + around).map(move |x| Cell::new(x, y)));
        let mut differ = Vec::new();
        for (tile, &byte) in tiles.zip(&recorded.painted) {
            let ours = source_of(&asked, tile);
            if ours != source_in(byte) {
                differ.push((tile.x, tile.y, source_in(byte), ours));
            }
        }
        assert_eq!(
            recorded.painted.len(),
            ((size.x + 2 * around) * (size.y + 2 * around)) as usize
        );
        assert!(
            differ.is_empty(),
            "city {seed} day {day}: {} tiles, the first (x, y, old, new) {:?}",
            differ.len(),
            &differ[..differ.len().min(8)]
        );
    }
}

#[test]
fn every_square_is_laid_as_the_old_game_laid_it_piece_by_piece() {
    for (seed, day) in recordings() {
        let mut recorded = read(seed, day);
        let regions = recorded.file.count();
        assert!(regions > 8, "city {seed} day {day}: {regions} squares");
        let mut paving = Paving::new(recorded.city.so_far());
        for _ in 0..regions {
            let key = Cell::new(recorded.file.whole(), recorded.file.whole());
            let old: Vec<(i64, u32, [u32; 4], [u32; 4])> = (0..recorded.file.count())
                .map(|_| {
                    let file = &mut recorded.file;
                    (
                        i64::from(file.short()),
                        u32::from(file.byte()),
                        file.rect(),
                        file.rect(),
                    )
                })
                .collect();
            let old_water: Vec<[u32; 4]> = (0..recorded.file.count())
                .map(|_| recorded.file.rect())
                .collect();
            let old_wall: Vec<[u32; 4]> = (0..recorded.file.count())
                .map(|_| recorded.file.rect())
                .collect();

            let asked = recorded.ask();
            let region = lay(&mut paving, &asked, key);
            let ours: Vec<(i64, u32, [u32; 4], [u32; 4])> = region
                .pieces
                .iter()
                .map(|piece| {
                    let (source, which) = recorded.sheet.what(piece.picture);
                    (source, which, bits(piece.part), bits(piece.on))
                })
                .collect();
            let first = old.iter().zip(&ours).position(|(old, ours)| old != ours);
            let shown = |line: &(i64, u32, [u32; 4], [u32; 4])| {
                (
                    line.0,
                    line.1,
                    line.2.map(f32::from_bits),
                    line.3.map(f32::from_bits),
                )
            };
            let at = first.unwrap_or_else(|| old.len().min(ours.len()));
            assert!(
                first.is_none() && old.len() == ours.len(),
                "city {seed} day {day} square {key:?}: {} pieces then, {} now; the first that differs, {at} \
                 (source, variant, part, on), then {:?} now {:?}",
                old.len(),
                ours.len(),
                old.get(at).map(shown),
                ours.get(at).map(shown),
            );
            let water: Vec<[u32; 4]> = region.water.iter().copied().map(bits).collect();
            assert_eq!(water, old_water, "water, city {seed} day {day} {key:?}");
            let wall: Vec<[u32; 4]> = region.wall.iter().copied().map(bits).collect();
            assert_eq!(wall, old_wall, "wall, city {seed} day {day} {key:?}");
        }
        assert_eq!(recorded.file.at, recorded.file.all.len(), "the whole file");
    }
}
