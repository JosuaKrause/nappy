//! The city's kits held to what the old game answered: the lines `game/recordings/rows/kits_body.gd` writes,
//! written again here in the same order, and the rules the recording cannot say. The checked-in form is
//! `kits.sums`; where the full `kits.txt` is there too, each differing line is named.

use std::fmt::Write as _;

use super::super::*;
use super::keys;
use crate::picture_sizes::PictureSize;
use crate::{
    Fixture, PictureSizes, PlacePerson, cooling_machines, fixture, fixture_kinds, ground_kit,
    ground_tiles, park_bin, park_seat, park_things, room_moves, tree_pictures, window_rooms,
};
use base::{
    Cell, CellRect, GroundShape, OrderedMap, Rect, StreetId, StreetLattice, StreetSide,
    city_sizes::CitySizes,
};

const RECORDED: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../../recordings/rows/");

struct Lines(Vec<(String, String)>);

impl Lines {
    fn put(&mut self, key: impl Into<String>, value: impl Into<String>) {
        self.0.push((key.into(), value.into()));
    }

    fn part(&mut self, key: String, part: &Part) {
        let mut sheets = String::new();
        for place in part.sheet_places() {
            write!(sheets, "{} ", v(place)).expect("writing to a text");
        }
        let mut openings = String::new();
        for &opening in part.openings() {
            write!(openings, "{} ", r(opening)).expect("writing to a text");
        }
        let fields = [
            part.picture().to_owned(),
            v(part.ground_point()),
            part.bays().to_string(),
            format!("o={openings}"),
            n(part.bare_west()),
            n(part.bare_east()),
            format!("s={sheets}"),
            v(part.sign_place()),
            v(part.window_place()),
            v(part.horns_place()),
            b(part.goes_over_the_ledge()),
            n(part.at_the_end(false, 192.0)),
            n(part.at_the_end(true, 192.0)),
            r(part.piece_on_a_house(Vec2::new(256.0, 192.0), -10.0, 192.0)),
            r(part.piece_on_a_house(Vec2::new(96.0, 64.0), 40.0, 64.0)),
            r(part.piece_on_a_house(Vec2::new(256.3, 192.7), -10.1, 192.3)),
            n(part.at_the_end(true, 160.7)),
            b(stands_beside_corner_stones(part)),
        ];
        self.put(key, fields.join(" "));
    }
}

fn hex(bytes: &[u8]) -> String {
    bytes.iter().fold(String::new(), |mut text, byte| {
        write!(text, "{byte:02x}").expect("writing to a text");
        text
    })
}

/// A number as its own bits, so that nothing is rounded on the way.
fn n(x: f64) -> String {
    hex(&x.to_le_bytes())
}

/// A place as the bits of its two parts, four bytes each.
fn v(p: Vec2) -> String {
    hex(&p.x.to_le_bytes()) + &hex(&p.y.to_le_bytes())
}

fn r(rect: Rect) -> String {
    format!("{};{}", v(rect.position), v(rect.size))
}

fn ri(rect: CellRect) -> String {
    let (at, size) = (rect.position, rect.size);
    format!("{},{},{},{}", at.x, at.y, size.x, size.y)
}

fn b(x: bool) -> String {
    u8::from(x).to_string()
}

fn c(cell: Cell) -> String {
    format!("({}, {})", cell.x, cell.y)
}

const KINDS: [fixture::Kind; 12] = [
    fixture::Kind::StreetTree,
    fixture::Kind::StreetLamp,
    fixture::Kind::SideLamp,
    fixture::Kind::TrafficLight,
    fixture::Kind::WalkLight,
    fixture::Kind::Hydrant,
    fixture::Kind::Mailbox,
    fixture::Kind::RelayBox,
    fixture::Kind::NewsBoxes,
    fixture::Kind::BikeStand,
    fixture::Kind::Bicycle,
    fixture::Kind::Bin,
];

fn joined(values: &[i64]) -> String {
    let words: Vec<String> = values.iter().map(ToString::to_string).collect();
    words.join(" ")
}

fn constants(out: &mut Lines) {
    use ground_tiles as tiles;
    let kit = [
        n(BAY),
        n(FLOOR),
        n(HALF_BAY),
        n(WALL_FOR_A_SHEET),
        n(SHEETS_APART),
        n(WALL_FOR_A_SIGN),
        n(BESIDE_A_PIPE),
        n(NOTCHES_OVER_THE_ROOF),
        ATLAS_GROUP.to_owned(),
        TEARS.to_string(),
    ];
    out.put("const city_kit", kit.join(" "));
    let ground = format!("{} {}", ground_kit::FOLDER, ground_kit::FIRST_SOURCE);
    out.put("const ground_kit", ground);
    let floors = [
        tiles::ROAD,
        tiles::SIDEWALK,
        tiles::SIDEWALK_KERB_N,
        tiles::SIDEWALK_KERB_S,
        tiles::SIDEWALK_KERB_E,
        tiles::SIDEWALK_KERB_W,
        tiles::GRASS,
        tiles::PLAY_POURED,
        tiles::PLAY_TILES,
        tiles::ALLEY,
        tiles::PLAZA,
        tiles::STOOP,
        tiles::FOREST,
        tiles::QUIET_SQUARE,
        tiles::COURTYARD,
        tiles::SPOILED,
        tiles::SIDEWALK_KERB_MAIN_N,
        tiles::SIDEWALK_KERB_MAIN_S,
        tiles::SIDEWALK_KERB_MAIN_E,
        tiles::SIDEWALK_KERB_MAIN_W,
        tiles::PRECINCT,
        tiles::WATER,
        tiles::BULKHEAD,
        tiles::FENCE,
        tiles::FENCE_EAST,
        tiles::MOUNTAIN,
        tiles::MOUNTAIN_FOOT,
    ];
    out.put("const ground_tiles", joined(&floors));
    let cracks = [
        tiles::ROAD_CRACKED_HAIRLINE_A,
        tiles::ROAD_CRACKED_HAIRLINE_B,
        tiles::ROAD_CRACKED_CRACKED_A,
        tiles::ROAD_CRACKED_CRACKED_B,
        tiles::ROAD_CRACKED_BROKEN_A,
        tiles::ROAD_CRACKED_BROKEN_B,
        tiles::SIDEWALK_CRACKED_HAIRLINE_A,
        tiles::SIDEWALK_CRACKED_HAIRLINE_B,
        tiles::SIDEWALK_CRACKED_CRACKED_A,
        tiles::SIDEWALK_CRACKED_CRACKED_B,
        tiles::SIDEWALK_CRACKED_BROKEN_A,
        tiles::SIDEWALK_CRACKED_BROKEN_B,
        tiles::ALLEY_CRACKED_HAIRLINE_A,
        tiles::ALLEY_CRACKED_HAIRLINE_B,
        tiles::ALLEY_CRACKED_CRACKED_A,
        tiles::ALLEY_CRACKED_CRACKED_B,
        tiles::ALLEY_CRACKED_BROKEN_A,
        tiles::ALLEY_CRACKED_BROKEN_B,
    ];
    out.put("const cracks", joined(&cracks));
    let kerbs: Vec<String> = tiles::ROUTE_KERB_SOURCES
        .iter()
        .map(|&source| format!("{source}>{}", tiles::route_twin_of(source)))
        .collect();
    out.put("const kerbs", kerbs.join(" "));
    let words: String = fixture_kinds::WORDS
        .iter()
        .map(|(way, word)| format!("{},{}={word} ", way.x, way.y))
        .collect();
    out.put("const words", words);
    let shares = format!(
        "{} {}",
        n(cooling_machines::COLUMNS),
        n(cooling_machines::FLOORS)
    );
    out.put("const cooling", shares);
    let moves = format!(
        "{} {} {} {} {}",
        room_moves::ATLAS_GROUP,
        room_moves::WINDOWS_TO_A_ROOM,
        n(room_moves::HOUSES_WITH_A_LIGHT),
        r(room_moves::THE_GLASS),
        n(room_moves::STEP)
    );
    out.put("const room_moves", moves);
    let park = format!(
        "{} {} {} {} {} {}{}{}{} {} {}",
        n(park_things::PICTURE_SECONDS),
        park_things::BREATH_EVERY,
        park_things::BREATH_STEP,
        park_things::WATER_FRAMES,
        park_things::RIPPLE_FRAMES,
        park_things::WEST,
        park_things::EAST,
        park_things::NORTH,
        park_things::SOUTH,
        park_things::BREATHS.join(","),
        park_things::TREES.join(",")
    );
    out.put("const park_things", park);
}

fn fixtures(out: &mut Lines) {
    let laid: String = fixture_kinds::laid()
        .iter()
        .map(|&kind| format!("{} ", kind as i64))
        .collect();
    out.put("laid", laid);
    for kind in KINDS {
        let k = kind as i64;
        let Some(row) = fixture_kinds::of(kind) else {
            out.put(format!("row {k}"), "none");
            continue;
        };
        for up in [false, true] {
            let value = format!("{} {}", v(row.foot(up)), n(row.behind_the_road(up)));
            out.put(format!("row {k} foot {}", b(up)), value);
        }
        let value = format!(
            "{} {} {} {}",
            b(row.has_a_body()),
            n(row.hides()),
            row.how_many(),
            b(row.has_a_light())
        );
        out.put(format!("row {k}"), value);
        if matches!(kind, fixture::Kind::StreetLamp | fixture::Kind::SideLamp) {
            for way in [Cell::DOWN, Cell::RIGHT, Cell::UP, Cell::LEFT] {
                let fields = [
                    row.picture(way, false),
                    row.picture(way, true),
                    row.glass(way),
                    v(row.light_on_ground(way)),
                    v(row.foot_on_picture(way)),
                    row.shadow(way),
                ];
                out.put(format!("row {k} way {},{}", way.x, way.y), fields.join(" "));
            }
            let value = format!("{} {}", row.ground_light(), v(row.foot_on_shadow()));
            out.put(format!("row {k} light"), value);
        }
        let made =
            Fixture::in_a_crossing(kind, Vec2::new(101.3, 40.7), Cell::new(3, 1), Cell::LEFT);
        let nowhere = StreetId {
            junction: Cell::ZERO,
            runs_up: false,
        };
        let fields = [
            (made.kind() as i64).to_string(),
            v(made.place()),
            c(made.tile()),
            b(made.is_on_a_street()),
            b(made.is_on(nowhere)),
            c(made.faces()),
            v(made.refused_extent()),
            r(made.foot()),
            r(made.hides()),
            v(made.lies_along()),
            b(made.body().is_none()),
            b(made.side().is_none()),
        ];
        out.put(format!("crossing {k}"), fields.join(" "));
    }
    let street = |runs_up| StreetId {
        junction: Cell::new(5, 6),
        runs_up,
    };
    let plain = Fixture::new(
        fixture::Kind::StreetTree,
        Vec2::new(3.0, 4.0),
        Cell::new(1, 2),
        street(true),
        Vec2::new(7.0, 8.0),
    );
    let fields = [
        v(plain.place()),
        format!(
            "({}, {}, {})",
            plain.street().junction.x,
            plain.street().junction.y,
            i32::from(plain.street().runs_up)
        ),
        b(plain.is_on(street(true))),
        b(plain.is_on(street(false))),
        v(plain.refused_extent()),
        v(plain.lies_along()),
        (plain.kind() as i64).to_string(),
        c(plain.tile()),
        b(plain.is_on_a_street()),
        c(plain.faces()),
        r(plain.foot()),
        r(plain.hides()),
        b(plain.body().is_none()),
        b(plain.side().is_none()),
    ];
    out.put("plain", fields.join(" "));
    fixtures_on_a_side(out);
    for i in 0..101 {
        let roll = f64::from(i) / 100.0;
        let cage = cooling_machines::cage(roll) as i64;
        let kind = cooling_machines::kind(roll) as i64;
        out.put(format!("cool {i}"), format!("{cage} {kind}"));
    }
}

/// A fixture of every placed kind on both sides of a street each way, turned each way.
fn fixtures_on_a_side(out: &mut Lines) {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for up in [false, true] {
        let section = if up { lattice.up() } else { lattice.across() };
        for &curb in section.curb_lanes() {
            let key = StreetId {
                junction: Cell::new(2, 3),
                runs_up: up,
            };
            let side = StreetSide::new(&lattice, key, curb);
            for kind in KINDS {
                let Some(row) = fixture_kinds::of(kind) else {
                    continue;
                };
                let start = side.ground().position;
                let along = if up { start.y() } else { start.x() } + 41.3;
                let foot = side.foot_at(along, row.foot(up), row.behind_the_road(up));
                for facing in [Cell::DOWN, Cell::LEFT] {
                    let made = Fixture::on_a_side(kind, foot, &side, facing);
                    let body = made.body().map_or("none".to_owned(), |body| {
                        format!(
                            "{} {} {}",
                            b(body.is_segment()),
                            n(body.spine_half_length()),
                            n(body.rounding_radius())
                        )
                    });
                    let street = made.street();
                    let fields = [
                        (made.kind() as i64).to_string(),
                        v(made.place()),
                        c(made.tile()),
                        format!(
                            "({}, {}, {})",
                            street.junction.x,
                            street.junction.y,
                            i32::from(street.runs_up)
                        ),
                        b(made.is_on_a_street()),
                        c(made.faces()),
                        v(made.refused_extent()),
                        r(made.foot()),
                        r(made.hides()),
                        v(made.lies_along()),
                        body,
                        b(made
                            .side()
                            .is_some_and(|of| of.identity() == side.identity())),
                    ];
                    let line = format!(
                        "on_a_side {} {} {curb} {},{}",
                        kind as i64,
                        b(up),
                        facing.x,
                        facing.y
                    );
                    out.put(line, fields.join(" "));
                }
            }
        }
    }
}

fn kits(out: &mut Lines) {
    for name in ground_kit::names() {
        let value = format!(
            "{} {} {}",
            ground_kit::source_of(name),
            ground_kit::tinted_source_of(name),
            v(ground_kit::size_of(name))
        );
        out.put(format!("ground {name}"), value);
    }
    out.put("ground none", ground_kit::source_of("nothing").to_string());
    for name in [
        "curb_n",
        "curb_s",
        "curb_w",
        "curb_e",
        "curb_main_w",
        "curb_main_e",
    ] {
        out.put(format!("tint {name}"), ri(ground_kit::tinted_part(name)));
    }
    for source in 0..70 {
        let twin = ground_tiles::route_twin_of(source);
        out.put(format!("twin {source}"), twin.to_string());
    }
    for &(way, direction) in park_seat::FACES {
        let value = format!(
            "{} {} {}",
            v(direction),
            r(park_seat::foot(way)),
            r(park_seat::drawn(way))
        );
        out.put(format!("seat {way}"), value);
    }
    let fields = [
        park_bin::PICTURE.to_owned(),
        park_bin::SHADOW.to_owned(),
        park_bin::ATLAS.to_owned(),
        v(park_bin::GROUND),
        v(park_bin::SHADOW_GROUND),
        r(park_bin::FOOT),
        r(park_bin::drawn()),
    ];
    out.put("bin", fields.join(" "));
}

fn rooms(out: &mut Lines) {
    use window_rooms::Kind;
    let mut tables = Vec::new();
    for kind in [
        Kind::Kitchen,
        Kind::Bathroom,
        Kind::LivingRoom,
        Kind::Bedroom,
        Kind::Covered,
        Kind::Cooled,
    ] {
        let k = kind as i64;
        out.put(
            format!("stays {k}"),
            n(window_rooms::stays_in_its_column(kind)),
        );
        for mirrored in [false, true] {
            let key = format!("rooms {k} {}", b(mirrored));
            tables.push((key, window_rooms::rooms(kind, mirrored)));
        }
    }
    tables.push(("tall".to_owned(), window_rooms::tall_rooms()));
    for (key, table) in tables {
        for (i, room) in table.iter().enumerate() {
            let looks = room.looks();
            let mut text = String::new();
            for look in looks {
                let stand = room_moves::stands_as(look.clone());
                let (lit, dark) = (look.lit() as i64, look.dark() as i64);
                let (other_lit, other_dark) = (stand.lit() as i64, stand.dark() as i64);
                write!(text, "{lit},{dark}>{other_lit},{other_dark} ").expect("writing to a text");
            }
            let mut of_the_kind = String::new();
            for other in window_rooms::of_the_kind_of(looks) {
                for look in other.looks() {
                    let (lit, dark) = (look.lit() as i64, look.dark() as i64);
                    write!(of_the_kind, "{lit},{dark};").expect("writing to a text");
                }
                of_the_kind.push('/');
            }
            write!(
                text,
                "loop={} light={} of_the_kind={of_the_kind}",
                room_moves::loop_in(looks),
                b(room_moves::has_a_light(looks))
            )
            .expect("writing to a text");
            out.put(format!("{key} {i}"), text);
        }
    }
    for look in keys(WINDOWS) {
        let l = look as i64;
        out.put(format!("turn {l}"), n(room_moves::turn_of(look)));
        for barred in [false, true] {
            let seen: Vec<String> = (-3..110)
                .map(|step| {
                    let at = f64::from(step) * 0.125 + 0.01;
                    room_moves::piece_at(look, barred, at).map_or("-".to_owned(), |piece| {
                        let file = piece.picture().rsplit('/').next().unwrap_or("");
                        format!("{file}@{}@{}", v(piece.corner()), r(piece.part()))
                    })
                })
                .collect();
            if room_moves::turn_of(look) > 0.0 {
                out.put(format!("pieces {l} {}", b(barred)), seen.join(" "));
            }
            if !barred || has_bars(look) || look == WindowLook::Boarded {
                let glass = room_moves::glass_of(look, barred);
                let value = format!(
                    "{} {} {}",
                    glass.picture(),
                    r(glass.part()),
                    v(glass.corner())
                );
                out.put(format!("glass {l} {}", b(barred)), value);
            }
        }
    }
}

fn shape(shape: GroundShape) -> String {
    format!(
        "{} {} {} {} {}",
        b(shape.is_rect()),
        b(shape.is_segment()),
        n(shape.spine_half_length()),
        n(shape.rounding_radius()),
        n(shape.reach())
    )
}

/// The trees' picture sizes as the old game's atlas has them, from the checked-in sums.
fn sizes(sums: &str) -> PictureSizes {
    let mut pictures = OrderedMap::new();
    for line in sums.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if let ["native", region, x, y] = words[..] {
            let native = Cell::new(x.parse().expect("a width"), y.parse().expect("a height"));
            let picture = PictureSize {
                native,
                drawn: CellRect::new(0, 0, native.x, native.y),
            };
            pictures.insert(region.to_owned(), picture);
        }
    }
    PictureSizes::new(pictures, OrderedMap::new())
}

fn trees_and_park(out: &mut Lines, sizes: &PictureSizes) {
    for region in tree_pictures::REGIONS {
        let native = sizes.picture(region).expect("a recorded size").native;
        out.put(format!("native {region}"), c(native));
    }
    for variant in -3..5 {
        let fields = [
            tree_pictures::region(variant).to_owned(),
            v(tree_pictures::drawn_size(sizes, variant, 1.37)),
            v(tree_pictures::street_tree_size(sizes, variant)),
            v(tree_pictures::trunk_size(variant, 0.83)),
            shape(tree_pictures::shape(sizes, variant, 1.37)),
            shape(tree_pictures::street_tree_shape(sizes, variant)),
        ];
        out.put(format!("tree {variant}"), fields.join(" "));
    }
    let widest = format!(
        "{} {}",
        n(tree_pictures::widest_canopy(sizes)),
        n(tree_pictures::widest_reach(sizes))
    );
    out.put("canopy", widest);
    for links in [1, 2, 4, 8, 3, 12, 10, 9, 6, 5] {
        for low in [false, true] {
            for long in [32, 30, 40] {
                let mut text: Vec<String> = (-4..4)
                    .map(|turn| park_things::hedge(links, low, long, turn))
                    .collect();
                text.push(park_things::hedge_shadow(links, low, long, false));
                text.push(park_things::hedge_shadow(links, low, long, true));
                let key = format!("hedge {links} {} {long}", b(low));
                out.put(key, text.join(" "));
            }
        }
        if [1, 2, 4, 8].contains(&links) {
            let value = format!(
                "{} {}",
                v(park_things::gatepost_at(links, 32)),
                v(park_things::gatepost_at(links, 41))
            );
            out.put(format!("post {links}"), value);
        }
    }
    for frame in 0..14 {
        let value = format!(
            "{} {} {}",
            park_things::water("fountain", frame),
            park_things::water("fountain_large", frame),
            park_things::ripple("c", frame)
        );
        out.put(format!("water {frame}"), value);
    }
    for side in ["n", "s", "w", "e"] {
        let value = format!(
            "{} {}",
            park_things::opening(side),
            park_things::way_in(side, "path")
        );
        out.put(format!("way {side}"), value);
    }
    for &(clump, at) in park_things::REEDS {
        let value = format!("{} {}", park_things::reeds(clump), v(at));
        out.put(format!("reeds {clump}"), value);
    }
    for thing in [
        "fountain",
        "statue",
        "round_bed",
        "long_bed",
        "park_lamp",
        "swing",
        "slide",
        "seesaw",
        "sandbox",
    ] {
        let value = format!(
            "{} {} {}",
            park_things::picture(thing),
            park_things::shadow(thing),
            r(park_things::drawn(thing))
        );
        out.put(format!("thing {thing}"), value);
    }
    for &(thing, foot) in park_things::FEET {
        out.put(format!("foot {thing}"), r(foot));
    }
    for &kind in park_things::TREES {
        let mut covers = String::new();
        for y in (-120..16).step_by(3) {
            for x in (-46..48).step_by(3) {
                let at = Vec2::new(f64::from(x) + 0.5, f64::from(y) + 0.25);
                covers += &b(park_things::tree_covers(kind, at));
            }
        }
        out.put(format!("covers {kind}"), covers);
        out.put(format!("drawn {kind}"), r(park_things::tree_drawn(kind)));
    }
    for &(row, _) in park_things::GROUND {
        for region in [
            format!("illustrated/park-things/{row}"),
            format!("illustrated/park-things/{row}_water_3"),
        ] {
            let value = v(park_things::ground(&region));
            out.put(format!("ground_of {region}"), value);
        }
    }
    for &(row, _) in park_things::SHADOW_GROUND {
        let region = format!("illustrated/long-shadows/in_park_{row}_low");
        let value = v(park_things::shadow_ground(&region));
        out.put(format!("shadow_of {region}"), value);
    }
    let value = format!(
        "{} {}",
        v(park_things::ground("park_oak")),
        v(park_things::shadow_ground("in_park_bush"))
    );
    out.put("ground_of tree", value);
}

fn people(out: &mut Lines) {
    let shown = [0, 2, 1, 2];
    for begins in [-3, 0, 3, 7] {
        let made = || {
            PlacePerson::new(
                "some/one".to_owned(),
                Vec2::new(12.0, 30.5),
                &shown,
                0.4,
                begins,
            )
        };
        let (plain, with) = (made(), made().with_shadows(Vec2::new(4.0, 5.0)));
        let text: Vec<String> = (-2..24)
            .map(|i| {
                let now = f64::from(i) * 0.21;
                let (step, picture) = (plain.step_at(now), plain.picture(now));
                format!("{step}:{picture}:{}", with.shadow(now))
            })
            .collect();
        out.put(format!("person {begins}"), text.join(" "));
        let fields = [
            b(plain.has_shadows()),
            b(with.has_shadows()),
            v(plain.middle()),
            v(plain.middle_of_the_shadow()),
            v(with.middle_of_the_shadow()),
            plain.pictures().join(","),
            n(plain.round_seconds()),
        ];
        out.put(format!("person of {begins}"), fields.join(" "));
    }
}

fn house(out: &mut Lines) {
    let flags = [false, true];
    for which in keys(DOORS) {
        let d = which as i64;
        for x in flags {
            for y in flags {
                let key = format!("door {d} {} {}", b(x), b(y));
                out.part(key, &door(which, x, y));
            }
        }
        if which != Door::Burnt {
            out.part(format!("boarded_door {d}"), &boarded_door(which));
        }
    }
    for x in flags {
        let s = b(x);
        for y in flags {
            out.part(format!("portico {s} {}", b(y)), &portico(x, y));
        }
        out.part(format!("burnt_shop {s}"), &burnt_shop(x));
        out.part(format!("pipe {s} f"), &pipe(x, false));
        out.part(format!("pipe {s} t"), &pipe(x, true));
        out.part(format!("smooth {s}"), &smooth_stone(x));
        out.part(format!("her_garden {s}"), &her_garden(x));
        out.part(format!("corner f {s}"), &corner_stones(false, x));
        out.part(format!("corner t {s}"), &corner_stones(true, x));
        for y in flags {
            out.part(format!("pier {s} {}", b(y)), &pier(x, y));
            for z in flags {
                let key = format!("her_door {s} {} {}", b(y), b(z));
                out.part(key, &her_door(x, y, z));
            }
        }
    }
    for goods in keys(GOODS) {
        for trade in keys(TRADES) {
            for x in flags {
                let key = format!("shop {} {} {}", goods as i64, trade as i64, b(x));
                out.part(key, &shop(goods, trade, x));
            }
        }
    }
    for look in keys(WINDOWS) {
        let l = look as i64;
        let fields = [
            b(has_bars(look)),
            b(has_a_machine(look)),
            b(stands_behind_an_escape(look)),
            b(leaves_the_wall_under_it(look)),
            b(stands_in_a_surround(look)),
        ];
        out.put(format!("look {l}"), fields.join(" "));
        for ground in flags {
            if ground && !(has_bars(look) || look == WindowLook::Boarded) {
                continue;
            }
            for cage in keys(CAGES) {
                let key = format!("window {l} {} {}", b(ground), cage as i64);
                out.part(key, &window(look, ground, cage));
            }
        }
        for x in flags {
            for y in flags {
                let key = format!("machine {l} {} {}", b(x), b(y));
                match wall_machine(look, x, y) {
                    Some(made) => out.part(key, &made),
                    None => out.put(key, "none"),
                }
            }
        }
    }
    for which in [
        Escape::Flight,
        Escape::FlightWithAPot,
        Escape::Lowest,
        Escape::LowestWithAPot,
    ] {
        out.part(format!("escape {}", which as i64), &escape(which));
    }
    out.part("bricks".to_owned(), &bricks());
    out.part("edge".to_owned(), &edge());
    out.part("shadow".to_owned(), &her_gardens_shadow());
    for x in flags {
        let s = b(x);
        for k in keys(STRIPS) {
            for bay in [-1, 0, 3] {
                out.part(format!("strip {} {s} {bay}", k as i64), &strip(k, x, bay));
            }
        }
        for k in keys(STONE_STRIPS) {
            out.part(format!("stone {} {s}", k as i64), &stone_strip(k, x));
        }
        for k in keys(ENTRANCES) {
            out.part(format!("entrance {} {s}", k as i64), &entrance(k, x));
        }
        for k in keys(SURROUNDS) {
            out.part(format!("surround {} {s}", k as i64), &surround(k, x));
        }
        for k in keys(BAY_RELIEFS) {
            out.part(format!("bay {} {s}", k as i64), &bay_relief(k, x));
            out.part(format!("small {} {s}", k as i64), &small_relief(k, x));
        }
        for k in keys(RELIEFS) {
            out.part(format!("over {} {s}", k as i64), &over_the_portico(k, x));
        }
        for k in keys(ORNAMENTS) {
            out.part(format!("ledge {} {s}", k as i64), &on_the_ledge(k, x));
        }
        for k in keys(ROOF_EDGES) {
            out.part(format!("roof {} {s}", k as i64), &round_the_roof(k, x));
        }
        for along in [10.0, 96.0, 180.0] {
            let key = format!("gargoyle {} {s}", n(along));
            out.part(key, &gargoyle(along, 192.0, x));
        }
    }
    for which in keys(SHEETS) {
        let k = which as i64;
        out.part(format!("sheet {k}"), &sheet(which));
        for tear in [-1, 0, 1, 2, 4] {
            out.part(format!("torn {k} {tear}"), &torn_sheet(which, tear));
        }
    }
    for which in keys(SIGNS) {
        let k = which as i64;
        for pair in [-1, 0, 2, 7] {
            for on in [Ground::Wall, Ground::Shutter, Ground::Boards, Ground::Paper] {
                let key = format!("sprayed {k} {pair} {}", on as i64);
                out.part(key, &sprayed(&which, pair, on));
            }
        }
    }
    for pair in [-1, 0, 2, 7] {
        out.part(format!("sprout {pair}"), &small_sprout(pair));
    }
}

/// One line for each first word of the keys: how many lines it has and their FNV-1a sum.
fn sums(lines: &Lines) -> OrderedMap<String, (usize, u64)> {
    let mut groups: OrderedMap<String, (usize, u64)> = OrderedMap::new();
    for (key, value) in &lines.0 {
        let group = key.split(' ').next().unwrap_or("").to_owned();
        let entry = groups.get_or_insert_with(group, || (0, 0xcbf2_9ce4_8422_2325));
        entry.0 += 1;
        for byte in format!("{key}|{value}\n").bytes() {
            entry.1 = (entry.1 ^ u64::from(byte)).wrapping_mul(0x0100_0000_01b3);
        }
    }
    groups
}

#[test]
fn the_kits_answer_as_the_old_game_did() {
    let recorded = std::fs::read_to_string(format!("{RECORDED}kits.sums")).expect("the sums");
    let mut out = Lines(Vec::new());
    constants(&mut out);
    fixtures(&mut out);
    kits(&mut out);
    rooms(&mut out);
    trees_and_park(&mut out, &sizes(&recorded));
    people(&mut out);
    house(&mut out);

    let mut differences = Vec::new();
    if let Ok(full) = std::fs::read_to_string(format!("{RECORDED}kits.txt")) {
        let ours: Vec<String> = out.0.iter().map(|(k, v)| format!("{k}|{v}")).collect();
        for line in full.lines() {
            if !ours.iter().any(|our| our == line) {
                differences.push(format!("only the old game: {line}"));
            }
        }
        for line in &ours {
            if !full.lines().any(|old| old == line) {
                differences.push(format!("only the port: {line}"));
            }
        }
    }
    let ours = sums(&out);
    let mut groups = 0;
    for line in recorded.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        // The other lines are the picture sizes `sizes()` reads.
        let [group, count, sum] = words[..] else {
            continue;
        };
        groups += 1;
        let theirs = (
            count.parse().expect("a count"),
            sum.parse::<i64>().expect("a sum").cast_unsigned(),
        );
        if ours.get(&group.to_owned()) != Some(&theirs) {
            differences.push(format!("the lines of `{group}` differ"));
        }
    }
    if groups != ours.len() {
        differences.push("the port writes other groups than the old game".to_owned());
    }
    differences.truncate(20);
    assert!(differences.is_empty(), "{}", differences.join("\n"));
}
