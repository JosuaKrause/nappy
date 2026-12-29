//! **What stands and lies in a park, as pictures**: the hedge and its gatepost, the lamp, the beds, the two
//! fountains, the statue, the playground, the trees, the pond, and the gravel of a wide round and of a way in.
//! The pictures are `art/illustrated/park-things/` (`docs/GRAPHICS.md`, "The things of a park"), and the long
//! shadows are beside everybody else's. The bench is `ParkKit`'s.
//!
//! **Data, with no scene and no choice**: the pictures are named and never loaded here. A park's trees, its
//! small fountain, its statue, its beds, its lamps and its playground's pieces are drawn from this table
//! (`ParkThing`), where `ParkFurniture` stands them; nothing draws the rest yet.
//!
//! **Each picture has one point that lies on its place on the ground** (`ground()`), and so has each shadow
//! (`shadow_ground()`): the middle of a thing's foot, of the hedge's tile, of the pond, of a round of gravel,
//! and for the parts of a way in a point on the sidewalk's edge (`way_in()`). The numbers are the render's
//! (`places.json` beside the pictures), and the suite holds this table to them.
//!
//! **Water moves in pictures laid over a still one**, on the same ground point, each standing for
//! `PICTURE_SECONDS`. A fountain's go round (`WATER_FRAMES`). A breath of wind on the pond is `RIPPLE_FRAMES`
//! pictures that begin and end with the still water, at one of the places `BREATHS`: it comes again there every
//! `BREATH_EVERY` pictures, and each place has its own `BREATH_STEP` pictures after the one before. The reeds
//! stand up out of the pond at `REEDS`.
//!
//! Replaces `src/city/park_things.gd`.

use base::floats::floori;
use base::{Rect, Vec2, tuning};

pub const PICTURE_SECONDS: f64 = 0.11;

pub const BREATH_EVERY: i64 = 34;

pub const BREATH_STEP: i64 = 11;

pub const WATER_FRAMES: i64 = 6;

pub const RIPPLE_FRAMES: i64 = 8;

pub const BREATHS: &[&str] = &["a", "b", "c", "d", "e", "f", "g"];

/// The swings while somebody has the western seat, whose own figure moves it: the frame and the other seat, on the canvas of
/// the whole, and their shadow. The old `ParkSwing.taken()` and `taken_shadow()`.
pub const SWINGS_TAKEN: &str = "illustrated/park-swings/swings_taken";

pub const SWINGS_TAKEN_SHADOW: &str = "illustrated/long-shadows/swings_taken";

/// The sides on which a hedge goes on from a tile, added up.
pub const WEST: i64 = 1;

pub const EAST: i64 = 2;

pub const NORTH: i64 = 4;

pub const SOUTH: i64 = 8;

/// How far from the way in the middle of a gatepost stands, in px.
const POST_FROM_THE_GAP_ACROSS: f64 = 8.0;

const POST_FROM_THE_GAP_UP: f64 = 5.0;

const PICTURES: &str = "illustrated/park-things/%s";

const SHADOWS: &str = "illustrated/long-shadows/in_park_%s";

const HEDGES: &[(i64, &str)] = &[
    (WEST | EAST, "across"),
    (NORTH | SOUTH, "up"),
    (EAST, "end_west"),
    (WEST, "end_east"),
    (SOUTH, "end_north"),
    (NORTH, "end_south"),
    (EAST | SOUTH, "corner_north_west"),
    (WEST | SOUTH, "corner_north_east"),
    (EAST | NORTH, "corner_south_west"),
    (WEST | NORTH, "corner_south_east"),
];

pub const TREES: &[&str] = &[
    "park_oak",
    "park_maple",
    "park_birch",
    "wood_pine",
    "wood_beech",
    "bush",
];

/// **The ground the foot of a thing covers**, from its ground point: what stops her, and for a lamp what
/// nothing else stands on. The render's (`covers` in `places.json`), but for the seesaw all that its plank
/// hangs over at the height of her knees, and for the slide its chute to the end. A tree's is its trunk where
/// it comes out of the ground, its roots with it, and nothing of its crown.
pub const FEET: &[(&str, Rect)] = &[
    ("fountain", Rect::new(-32.0, -20.6, 64.0, 41.2)),
    ("statue", Rect::new(-26.9, -17.3, 53.8, 34.6)),
    ("round_bed", Rect::new(-29.1, -18.6, 58.2, 37.2)),
    ("long_bed", Rect::new(-32.9, -9.8, 65.8, 19.6)),
    ("park_lamp", Rect::new(-6.2, -4.0, 12.4, 8.0)),
    ("swing", Rect::new(-40.0, -12.8, 80.0, 25.6)),
    ("slide", Rect::new(-34.0, -4.9, 70.4, 9.8)),
    ("seesaw", Rect::new(-36.0, -3.9, 72.0, 7.8)),
    ("sandbox", Rect::new(-40.0, -32.1, 80.0, 64.2)),
    ("park_oak", Rect::new(-10.9, -7.2, 22.7, 14.4)),
    ("park_maple", Rect::new(-9.3, -6.2, 19.3, 12.3)),
    ("park_birch", Rect::new(-4.2, -2.7, 8.7, 5.5)),
    ("wood_pine", Rect::new(-7.1, -4.7, 14.8, 9.4)),
    ("wood_beech", Rect::new(-9.7, -6.4, 20.1, 12.8)),
    ("bush", Rect::new(-8.4, -2.2, 19.2, 7.2)),
];

/// The size of the canvas of each of those, a fountain's with its water.
const CANVASES: &[(&str, Vec2)] = &[
    ("fountain", Vec2::new(66.0, 60.0)),
    ("statue", Vec2::new(56.0, 97.0)),
    ("round_bed", Vec2::new(60.0, 41.0)),
    ("long_bed", Vec2::new(67.0, 25.0)),
    ("park_lamp", Vec2::new(17.0, 82.0)),
    ("swing", Vec2::new(82.0, 59.0)),
    ("slide", Vec2::new(72.0, 48.0)),
    ("seesaw", Vec2::new(72.0, 29.0)),
    ("sandbox", Vec2::new(82.0, 72.0)),
];

/// The ground point of each canvas, by the name its pictures begin with; `tree` is that of `TREES`.
pub const GROUND: &[(&str, Vec2)] = &[
    ("hedge", Vec2::new(24.0, 49.0)),
    ("tree", Vec2::new(44.0, 106.0)),
    ("gatepost", Vec2::new(8.0, 36.0)),
    ("round_bed", Vec2::new(30.0, 22.0)),
    ("long_bed", Vec2::new(34.0, 15.0)),
    ("statue", Vec2::new(28.0, 79.0)),
    ("swing", Vec2::new(41.0, 46.0)),
    ("slide", Vec2::new(35.0, 43.0)),
    ("seesaw", Vec2::new(36.0, 25.0)),
    ("sandbox", Vec2::new(41.0, 40.0)),
    ("pit", Vec2::new(15.0, 12.0)),
    ("pond", Vec2::new(148.0, 84.0)),
    ("pond_reeds_a", Vec2::new(20.0, 44.0)),
    ("pond_reeds_b", Vec2::new(16.0, 37.0)),
    ("park_lamp", Vec2::new(9.0, 77.0)),
    ("fountain", Vec2::new(33.0, 39.0)),
    ("fountain_water", Vec2::new(25.0, 41.0)),
    ("fountain_large", Vec2::new(61.0, 67.0)),
    ("fountain_large_water", Vec2::new(49.0, 73.0)),
    ("pond_ripple_a", Vec2::new(97.0, 31.0)),
    ("pond_ripple_b", Vec2::new(14.0, 50.0)),
    ("pond_ripple_c", Vec2::new(-40.0, 37.0)),
    ("pond_ripple_d", Vec2::new(43.0, 14.0)),
    ("pond_ripple_e", Vec2::new(-19.0, 3.0)),
    ("pond_ripple_f", Vec2::new(33.0, -24.0)),
    ("pond_ripple_g", Vec2::new(-27.0, -31.0)),
    ("round_wide", Vec2::new(132.0, 92.0)),
    ("round_wide_n", Vec2::new(32.0, 104.0)),
    ("round_wide_s", Vec2::new(32.0, -79.0)),
    ("round_wide_w", Vec2::new(144.0, 33.0)),
    ("round_wide_e", Vec2::new(-112.0, 33.0)),
    ("way_in_n_first", Vec2::new(0.0, 0.0)),
    ("way_in_n_middle", Vec2::new(0.0, 0.0)),
    ("way_in_n_last", Vec2::new(16.0, 0.0)),
    ("way_in_n_path", Vec2::new(30.0, -26.0)),
    ("way_in_s_first", Vec2::new(0.0, 42.0)),
    ("way_in_s_middle", Vec2::new(0.0, 42.0)),
    ("way_in_s_last", Vec2::new(16.0, 42.0)),
    ("way_in_s_path", Vec2::new(30.0, 76.0)),
    ("way_in_w_first", Vec2::new(0.0, 0.0)),
    ("way_in_w_middle", Vec2::new(0.0, 0.0)),
    ("way_in_w_last", Vec2::new(0.0, 16.0)),
    ("way_in_w_path", Vec2::new(-26.0, 30.0)),
    ("way_in_e_first", Vec2::new(42.0, 0.0)),
    ("way_in_e_middle", Vec2::new(42.0, 0.0)),
    ("way_in_e_last", Vec2::new(42.0, 16.0)),
    ("way_in_e_path", Vec2::new(76.0, 30.0)),
];

/// What each tree of `TREES` is drawn over, from its ground point.
const TREES_DRAWN: &[(&str, Rect)] = &[
    ("park_oak", Rect::new(-44.0, -100.0, 89.0, 108.0)),
    ("park_maple", Rect::new(-28.0, -88.0, 56.0, 95.0)),
    ("park_birch", Rect::new(-27.0, -89.0, 54.0, 92.0)),
    ("wood_pine", Rect::new(-28.0, -95.0, 57.0, 104.0)),
    ("wood_beech", Rect::new(-32.0, -106.0, 63.0, 113.0)),
    ("bush", Rect::new(-21.0, -20.0, 42.0, 24.0)),
];

/// Each tree's outline from the top of that box down: how far its picture reaches to the left and to the right
/// of its ground point in every strip `STRIP` px high.
const STRIP: f64 = 8.0;

const OUTLINES: &[(&str, &[Vec2])] = &[
    (
        "park_oak",
        &[
            Vec2::new(-14.0, 18.0),
            Vec2::new(-32.0, 31.0),
            Vec2::new(-41.0, 41.0),
            Vec2::new(-43.0, 42.0),
            Vec2::new(-42.0, 43.0),
            Vec2::new(-40.0, 41.0),
            Vec2::new(-34.0, 34.0),
            Vec2::new(-15.0, 13.0),
            Vec2::new(-5.0, 5.0),
            Vec2::new(-6.0, 6.0),
            Vec2::new(-6.0, 6.0),
            Vec2::new(-7.0, 7.0),
            Vec2::new(-10.0, 10.0),
            Vec2::new(-4.0, 5.0),
        ],
    ),
    (
        "park_maple",
        &[
            Vec2::new(-12.0, 16.0),
            Vec2::new(-18.0, 19.0),
            Vec2::new(-26.0, 27.0),
            Vec2::new(-26.0, 24.0),
            Vec2::new(-27.0, 26.0),
            Vec2::new(-25.0, 17.0),
            Vec2::new(-8.0, 6.0),
            Vec2::new(-4.0, 4.0),
            Vec2::new(-5.0, 5.0),
            Vec2::new(-5.0, 5.0),
            Vec2::new(-7.0, 7.0),
            Vec2::new(-6.0, 6.0),
        ],
    ),
    (
        "park_birch",
        &[
            Vec2::new(-6.0, 8.0),
            Vec2::new(-15.0, 16.0),
            Vec2::new(-24.0, 22.0),
            Vec2::new(-25.0, 24.0),
            Vec2::new(-26.0, 26.0),
            Vec2::new(-24.0, 18.0),
            Vec2::new(-14.0, 14.0),
            Vec2::new(-6.0, 5.0),
            Vec2::new(-4.0, 4.0),
            Vec2::new(-3.0, 3.0),
            Vec2::new(-4.0, 4.0),
            Vec2::new(-3.0, 4.0),
        ],
    ),
    (
        "wood_pine",
        &[
            Vec2::new(-3.0, 3.0),
            Vec2::new(-7.0, 7.0),
            Vec2::new(-10.0, 9.0),
            Vec2::new(-12.0, 11.0),
            Vec2::new(-14.0, 15.0),
            Vec2::new(-16.0, 17.0),
            Vec2::new(-21.0, 20.0),
            Vec2::new(-24.0, 21.0),
            Vec2::new(-24.0, 24.0),
            Vec2::new(-25.0, 25.0),
            Vec2::new(-26.0, 27.0),
            Vec2::new(-24.0, 23.0),
            Vec2::new(-6.0, 20.0),
        ],
    ),
    (
        "wood_beech",
        &[
            Vec2::new(-13.0, 9.0),
            Vec2::new(-18.0, 24.0),
            Vec2::new(-24.0, 24.0),
            Vec2::new(-28.0, 26.0),
            Vec2::new(-30.0, 30.0),
            Vec2::new(-22.0, 18.0),
            Vec2::new(-12.0, 12.0),
            Vec2::new(-6.0, 3.0),
            Vec2::new(-5.0, 3.0),
            Vec2::new(-5.0, 4.0),
            Vec2::new(-5.0, 4.0),
            Vec2::new(-5.0, 5.0),
            Vec2::new(-7.0, 7.0),
            Vec2::new(-7.0, 8.0),
        ],
    ),
    (
        "bush",
        &[
            Vec2::new(-11.0, 17.0),
            Vec2::new(-20.0, 19.0),
            Vec2::new(-12.0, 12.0),
        ],
    ),
];

/// The same for the shadows.
pub const SHADOW_GROUND: &[(&str, Vec2)] = &[
    ("tree", Vec2::new(91.0, 12.0)),
    ("fountain", Vec2::new(39.0, 21.0)),
    ("fountain_large", Vec2::new(68.0, 39.0)),
    ("hedge", Vec2::new(42.0, 24.0)),
    ("long_bed", Vec2::new(35.0, 10.0)),
    ("park_lamp", Vec2::new(51.0, 4.0)),
    ("pond", Vec2::new(149.0, 81.0)),
    ("pond_reeds", Vec2::new(36.0, 5.0)),
    ("round_bed", Vec2::new(31.0, 19.0)),
    ("sandbox", Vec2::new(45.0, 32.0)),
    ("seesaw", Vec2::new(41.0, 4.0)),
    ("slide", Vec2::new(39.0, 5.0)),
    ("statue", Vec2::new(50.0, 17.0)),
    ("swing", Vec2::new(66.0, 13.0)),
];

/// Where each clump of reeds stands, from the pond's ground point, in px.
pub const REEDS: &[(&str, Vec2)] = &[
    ("a", Vec2::new(-55.0, -56.0)),
    ("b", Vec2::new(113.0, -26.0)),
];

/// The picture of the thing called `thing`, one of `GROUND`'s names that is a picture's own: `statue`,
/// `park_lamp`, `park_lamp_lit`, `park_lamp_glass` (the lit glass alone, to lay over the lit lamp in its own
/// color), `pond`, `round_wide`.
pub fn picture(thing: &str) -> String {
    PICTURES.replace("%s", thing)
}

/// The hedge on a tile it leaves on the sides `links`; `low` is the one round a square. `long` is how long the
/// tile is along the hedge, in px (its width for a hedge running across, its height for one running up):
/// `tuning::TILE_SIZE` in a block and at every corner, and in the street a larger park has taken in what that
/// street's tiles are (`StreetSection`), for each of which there is a piece. A straight piece has three
/// pictures, `turn` 0 to 2. An end of the high one leaves room for a gatepost (`gatepost_at()`).
///
/// Where a caller has none of its own: `long` is `tuning::TILE_SIZE`, `turn` is `0`.
pub fn hedge(links: i64, low: bool, long: i64, turn: i64) -> String {
    let straight = links == WEST | EAST || links == NORTH | SOUTH;
    let mut name = hedge_name(links, low, long);
    if straight {
        let letter = ["a", "b", "c"][turn.rem_euclid(3) as usize];
        name = format!("{name}_{letter}");
    }
    picture(&name)
}

/// Where the gatepost stands beside the high hedge's end on such a tile, from the tile's middle: toward the way
/// in, on the side the hedge does not go on.
///
/// Where a caller has none of its own: `long` is `tuning::TILE_SIZE`.
pub fn gatepost_at(links: i64, long: i64) -> Vec2 {
    let toward = match links {
        WEST => Vec2::RIGHT,
        EAST => Vec2::LEFT,
        NORTH => Vec2::DOWN,
        SOUTH => Vec2::UP,
        _ => panic!("a gatepost ends a hedge that runs on one side"),
    };
    let from_the_gap = if links & (NORTH | SOUTH) != 0 {
        POST_FROM_THE_GAP_UP
    } else {
        POST_FROM_THE_GAP_ACROSS
    };
    toward * (long as f64 * 0.5 - from_the_gap)
}

/// What the hedge on that tile throws on its own tile and on those beside it. No two pieces' lie over each
/// other, but for the first piece south of a northeast corner, which is `under_a_corner`. An end's has its
/// gatepost's in it.
///
/// Where a caller has none of its own: `long` is `tuning::TILE_SIZE`, `under_a_corner` is `false`.
pub fn hedge_shadow(links: i64, low: bool, long: i64, under_a_corner: bool) -> String {
    let mut name = hedge_name(links, low, long);
    if under_a_corner {
        name.push_str("_inner");
    }
    shadow(&name)
}

/// The moving water of `fountain` or `fountain_large`, laid over it.
pub fn water(fountain: &str, frame: i64) -> String {
    picture(&format!("{fountain}_water_{}", frame % WATER_FRAMES))
}

/// One picture of the breath of wind `breath`, laid over the pond.
pub fn ripple(breath: &str, frame: i64) -> String {
    picture(&format!("pond_ripple_{breath}_{frame}"))
}

/// The opening of the wide round toward `side` (`n`, `s`, `w`, `e`), laid over it where a path meets it.
pub fn opening(side: &str) -> String {
    picture(&format!("round_wide_{side}"))
}

/// The gravel of a way in on `side` of a park, with its row of setts, in the parts that fill a gap of any
/// length from post to post: `first` with its ground point at the western or northern end of the gap and `last`
/// with its own at the other end; between them `middle`, laid by its western or northern end as often as it
/// fits and then cut; and over them `path`, where the path leaves it, at the path's middle.
pub fn way_in(side: &str, part: &str) -> String {
    picture(&format!("way_in_{side}_{part}"))
}

/// The clump of reeds `clump`, a thing of its own that stands before whoever is north of it.
pub fn reeds(clump: &str) -> String {
    picture(&format!("pond_reeds_{clump}"))
}

/// What the thing `thing` of `FEET` is drawn over, from its ground point; a tree's is `tree_drawn()`.
pub fn drawn(thing: &str) -> Rect {
    let canvas = CANVASES
        .iter()
        .find(|(of, _)| *of == thing)
        .expect("a thing of a park with a canvas")
        .1;
    Rect::at(-ground_of(thing, GROUND), canvas)
}

/// What the tree `kind` of `TREES` is drawn over, from its ground point.
pub fn tree_drawn(kind: &str) -> Rect {
    TREES_DRAWN
        .iter()
        .find(|(of, _)| *of == kind)
        .expect("one of the trees")
        .1
}

/// Whether the picture of the tree `kind` lies over the point `at` from its ground point, crown and trunk
/// alike.
pub fn tree_covers(kind: &str, at: Vec2) -> bool {
    let outline = OUTLINES
        .iter()
        .find(|(of, _)| *of == kind)
        .expect("one of the trees")
        .1;
    let strip = floori((at.y() - tree_drawn(kind).position.y()) / STRIP);
    if strip < 0 || strip >= outline.len() as i64 {
        return false;
    }
    let sides = outline[strip as usize];
    at.x >= sides.x && at.x < sides.y
}

pub fn shadow(thing: &str) -> String {
    SHADOWS.replace("%s", thing)
}

/// The ground point on the picture `region`, in px from its top left corner.
pub fn ground(region: &str) -> Vec2 {
    point(region, GROUND)
}

/// The ground point on the shadow `region`.
pub fn shadow_ground(region: &str) -> Vec2 {
    point(region, SHADOW_GROUND)
}

/// The picture's name of a hedge without its letter: `long` is the length of its tile, which only the old
/// length of a tile leaves out of the name.
fn hedge_name(links: i64, low: bool, long: i64) -> String {
    let (_, shape) = HEDGES
        .iter()
        .find(|(of, _)| *of == links)
        .expect("a hedge runs in one of the ten ways");
    let mut name = if low {
        format!("hedge_low_{shape}")
    } else {
        format!("hedge_{shape}")
    };
    if long != tuning::TILE_SIZE {
        name = format!("{name}_{long}");
    }
    name
}

/// The point of `table` for the thing `thing`, a row of it.
fn ground_of(thing: &str, table: &[(&str, Vec2)]) -> Vec2 {
    table
        .iter()
        .find(|(of, _)| *of == thing)
        .expect("a row of the table")
        .1
}

/// The point of `table` for a region: a tree's is one for all of them, and any other is the longest row whose
/// name its file's begins with.
fn point(region: &str, table: &[(&str, Vec2)]) -> Vec2 {
    let file = region.rsplit('/').next().unwrap_or(region);
    let thing = file.strip_prefix("in_park_").unwrap_or(file);
    if TREES.contains(&thing) {
        return ground_of("tree", table);
    }
    let mut found = "";
    for (row, _) in table {
        if thing.starts_with(row) && row.starts_with(found) {
            found = row;
        }
    }
    ground_of(found, table)
}

#[cfg(test)]
mod tests;
