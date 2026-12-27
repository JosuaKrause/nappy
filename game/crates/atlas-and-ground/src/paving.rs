//! What lies on the ground's floors, and where: curbs and gutters, a road's line, crossings with the bars before
//! them, a block's rounded corners, covers and patches, cracks, an alley's gutter and stones, her steps, and a park's
//! paths.
//!
//! Each of them is a [`Lying`]: a picture of the family ([`rows::ground_kit`]), the px of the city it fills, where
//! its repeats start, and the floor it lies on. They are worked out for a whole junction, a whole street beside a
//! block, a whole park or alley, from the px the street's section gives, never from a tile's own size, so a street of
//! any width is laid by the same rules; a tile then draws the part of each that is over it
//! ([`Paving::lay_on`]), which keeps a square of the ground independent of the next one. A thing shows only on tiles
//! paved with its floor, so where the map has a precinct, a park or a sidewalk instead of the street, nothing of the
//! street is laid on it.
//!
//! One is made for each day's city and keeps what it worked out. It reads the map and changes nothing.
//!
//! Replaces `src/city/ground_paving.gd`.

use crate::GroundAsk;
use crate::pieces::row_of;
use crate::region::Region;
use base::floats::{ceili, floori, fposmod};
use base::hash::hash_text;
use base::{
    Cell, CellRect, Random, Rect, StreetKind, StreetLattice, StreetSection, TileType, Vec2,
};
use facts::{BlockLayout, CityNow, ParkWay, Playground};
use rows::city_edge_sizes::MOUNTAIN_HIGH_PX;
use rows::ground_kit::{size_of, source_of, tinted_source_of};
use rows::ground_tiles as tiles;
use std::borrow::Cow;
use std::collections::BTreeMap;

/// A block's corner as the model has it, in px.
const CORNER: Vec2 = Vec2::new(80.0, 72.0);
/// How far apart the bars of a crossing are: over a street running up, over one running across, and the dots of the
/// main road's.
const BARS_UP: f64 = 24.0;
const BARS_ACROSS: f64 = 16.0;
const DOTS: f64 = 16.0;
/// How deep a strip along a curb is, a road's line and an alley's gutter, and the stones at an alley's mouth.
const STRIP: f64 = 8.0;
const LINE: f64 = 12.0;
const MOUTH: f64 = 10.0;
/// How much shorter than its place a bar before a crossing may be, in px, before a second picture is laid.
const SLACK: f64 = 2.0;
const PATH: Vec2 = Vec2::new(40.0, 42.0);
/// How far past the round place's rim the picture of an opening reaches.
const WIDENS: f64 = 12.0;
const LAWN_STONE: f64 = 6.0;
/// How wide the concrete round a playground is, a rubber tile's size, and how many of those there are to a lighter
/// one.
const PLAY_EDGE: f64 = 5.0;
const RUBBER: Vec2 = Vec2::new(16.0, 32.0 / 3.0);
const TILES_TO_A_LIGHT_ONE: f64 = 18.0;
const SIDES: [Cell; 4] = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT];
/// The step what lies along a street here and there is placed by.
const STEP: f64 = 32.0;
/// The joints the sidewalk's slabs repeat by: a slab's width, and two courses of them.
const SLABS: Vec2 = Vec2::new(32.0, 40.0);
/// Half of the width the picture of the mountainside comes round in, counted from the tunnel's middle.
const MOUNTAIN_HALF_PX: f64 = 320.0;
const LETTERS: [&str; 6] = ["a", "b", "c", "d", "e", "f"];

/// GDScript's `floorf()`.
fn floor(value: f64) -> f64 {
    value.floor()
}

/// GDScript's `roundf()`: a half goes away from zero.
fn round(value: f64) -> f64 {
    value.round()
}

/// One thing that lies on a floor: the picture's number and the one with the route's yellow, the px it fills, where
/// its repeats start and the floor.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Lying {
    source: i64,
    tinted: i64,
    rect: Rect,
    anchor: Vec2,
    floor: i64,
}

impl Lying {
    fn new(picture: &str, rect: Rect, anchor: Vec2, floor: i64) -> Self {
        Self {
            source: source_of(picture),
            tinted: tinted_source_of(picture),
            rect,
            anchor,
            floor,
        }
    }

    /// Picture `picture` once, its north-west corner at `at`.
    fn whole(picture: &str, at: Vec2, floor: i64) -> Self {
        Self::new(picture, Rect::at(at, size_of(picture)), at, floor)
    }

    /// Picture `picture` repeated over `rect` from its corner.
    fn strip(picture: &str, rect: Rect, floor: i64) -> Self {
        Self::new(picture, rect, rect.position, floor)
    }
}

/// What the harm of a cracked source is called, none for a source with none.
fn harm_of(source: i64) -> Option<&'static str> {
    use tiles::*;
    Some(match source {
        ROAD_CRACKED_HAIRLINE_A
        | ROAD_CRACKED_HAIRLINE_B
        | SIDEWALK_CRACKED_HAIRLINE_A
        | SIDEWALK_CRACKED_HAIRLINE_B
        | ALLEY_CRACKED_HAIRLINE_A
        | ALLEY_CRACKED_HAIRLINE_B => "hairline",
        ROAD_CRACKED_CRACKED_A
        | ROAD_CRACKED_CRACKED_B
        | SIDEWALK_CRACKED_CRACKED_A
        | SIDEWALK_CRACKED_CRACKED_B
        | ALLEY_CRACKED_CRACKED_A
        | ALLEY_CRACKED_CRACKED_B => "cracked",
        ROAD_CRACKED_BROKEN_A
        | ROAD_CRACKED_BROKEN_B
        | SIDEWALK_CRACKED_BROKEN_A
        | SIDEWALK_CRACKED_BROKEN_B
        | ALLEY_CRACKED_BROKEN_A
        | ALLEY_CRACKED_BROKEN_B => "broken",
        _ => return None,
    })
}

/// The side's letter: `n`, `s`, `w` or `e` for the unit step outward.
fn name_of(side: Cell) -> &'static str {
    if side.x == 0 {
        if side.y < 0 { "n" } else { "s" }
    } else if side.x < 0 {
        "w"
    } else {
        "e"
    }
}

/// The strip `deep` px deep along the `side` of `ground`, inside it.
fn along(ground: Rect, side: Cell, deep: f64) -> Rect {
    match side {
        Cell::UP => Rect::at(ground.position, Vec2::new(ground.size.x(), deep)),
        Cell::DOWN => Rect::new(
            ground.position.x(),
            ground.end().y() - deep,
            ground.size.x(),
            deep,
        ),
        Cell::LEFT => Rect::at(ground.position, Vec2::new(deep, ground.size.y())),
        _ => Rect::new(
            ground.end().x() - deep,
            ground.position.y(),
            deep,
            ground.size.y(),
        ),
    }
}

/// The middle of road tile `at` of `street`, in px from the street's low edge.
fn middle_of(street: &StreetSection, at: i64) -> f64 {
    let offset = street.road_start() + at;
    floor((street.px_of(offset) + street.px_of(offset + 1)) * 0.5)
}

/// The ground of a junction's box between its road and the edge of the box on `side`.
fn arm(around: Rect, road: Rect, side: Cell) -> Rect {
    if side.x == 0 {
        let top = if side.y < 0 {
            around.position.y()
        } else {
            road.end().y()
        };
        return Rect::new(
            road.position.x(),
            top,
            road.size.x(),
            road.position.y() - around.position.y(),
        );
    }
    let low = if side.x < 0 {
        around.position.x()
    } else {
        road.end().x()
    };
    Rect::new(
        low,
        road.position.y(),
        road.position.x() - around.position.x(),
        road.size.y(),
    )
}

/// The crossing over the road in `arm`: as many whole bars as the road has room for, on its middle, and as long as
/// the picture has them, on the sidewalk's middle. The main road's is two dotted lines, each at its edge of the
/// sidewalk.
fn add_crossing(found: &mut Vec<Lying>, arm: Rect, side: Cell, main: bool, worn: &str) {
    let up = side.x == 0;
    let wide = if up { arm.size.x() } else { arm.size.y() };
    let every = if main {
        DOTS
    } else if up {
        BARS_UP
    } else {
        BARS_ACROSS
    };
    let long = floor(wide / every) * every;
    let start = floor((wide - long) * 0.5);
    if main {
        if up {
            let from = arm.position.x() + start;
            let north = Rect::new(from, arm.position.y(), long, STRIP);
            found.push(Lying::strip("crossing_main_n", north, tiles::ROAD));
            let south = Rect::new(from, arm.end().y() - STRIP, long, STRIP);
            found.push(Lying::strip("crossing_main_s", south, tiles::ROAD));
        } else {
            let from = arm.position.y() + start;
            let west = Rect::new(arm.position.x(), from, STRIP, long);
            found.push(Lying::strip("crossing_main_w", west, tiles::ROAD));
            let east = Rect::new(arm.end().x() - STRIP, from, STRIP, long);
            found.push(Lying::strip("crossing_main_e", east, tiles::ROAD));
        }
        return;
    }
    let way = if up { "up" } else { "across" };
    let picture = format!("crossing_{way}_{worn}");
    let size = size_of(&picture);
    let deep = if up { size.y() } else { size.x() };
    let (at, bars) = if up {
        let shift = Vec2::new(start, floor((arm.size.y() - deep) * 0.5));
        (arm.position + shift, Vec2::new(long, deep))
    } else {
        let shift = Vec2::new(floor((arm.size.x() - deep) * 0.5), start);
        (arm.position + shift, Vec2::new(deep, long))
    };
    found.push(Lying::new(
        &picture,
        Rect::at(at, bars).intersection(arm),
        at,
        tiles::ROAD,
    ));
}

/// The curb along the `side` of `ground`, a sidewalk whose road is there.
fn add_curb(found: &mut Vec<Lying>, ground: Rect, side: Cell, main: bool) {
    let main = if main && side.x != 0 { "main_" } else { "" };
    let picture = format!("curb_{main}{}", name_of(side));
    found.push(Lying::strip(
        &picture,
        along(ground, side, STRIP),
        tiles::SIDEWALK,
    ));
}

/// The line on the middle of `road`: the main road's double one all along it, and on every other as many whole dashes
/// as the block has room for, so none is cut short before a crossing.
fn add_line(found: &mut Vec<Lying>, road: Rect, runs_up: bool, main: bool) {
    let picture = if main {
        "line_main"
    } else if runs_up {
        "line_up"
    } else {
        "line_across"
    };
    let way = if runs_up { Vec2::DOWN } else { Vec2::RIGHT };
    let over = Vec2::ONE - way;
    let long = road.size.dot(way);
    let dash = size_of(picture).dot(way);
    let shown = if main {
        long
    } else {
        floor(long / dash) * dash
    };
    let at = road.position
        + way * floor((long - shown) * 0.5)
        + over * floor((road.size.dot(over) - LINE) * 0.5);
    found.push(Lying::strip(
        picture,
        Rect::at(at, way * shown + over * LINE),
        tiles::ROAD,
    ));
}

/// The bar before a crossing, on the half of the road `half`, on its `side`.
fn add_stop(found: &mut Vec<Lying>, half: Rect, side: Cell, picture: &str) {
    let bar = along(half, side, STRIP);
    // The bar as long as its picture at the game's roads, and as far from the curb and the line on every other.
    let clear = if side.x == 0 {
        Vec2::new(5.0, 0.0)
    } else {
        Vec2::new(0.0, 3.0)
    };
    let bar = bar.grow_individual(-clear.x(), -clear.y(), -clear.x(), -clear.y());
    // On a wider road several pictures lie over each other's ends, so the paint has no gap where one ends.
    let way = if side.x == 0 { Vec2::RIGHT } else { Vec2::DOWN };
    let long = size_of(picture).dot(way);
    let room = bar.size.dot(way) - long;
    let more = if room > SLACK { ceili(room / long) } else { 0 };
    for piece in 0..=more {
        let shift = if more > 0 {
            floor(room * piece as f64 / more as f64)
        } else {
            0.0
        };
        let at = bar.position + way * shift;
        found.push(if room > 0.0 {
            Lying::whole(picture, at, tiles::ROAD)
        } else {
            Lying::strip(picture, bar, tiles::ROAD)
        });
    }
}

/// The ground of the length of `way` that comes to its point `index`, as wide as the path beside it.
fn length_of(way: &ParkWay, index: usize) -> Rect {
    let over = if way.toward().x == 0 {
        Vec2::new(PATH.x() * 0.5, 0.0)
    } else {
        Vec2::new(0.0, PATH.y() * 0.5)
    };
    let points = way.points();
    Rect::at(points[index - 1], Vec2::ZERO)
        .expand(points[index])
        .grow_individual(over.x(), over.y(), over.x(), over.y())
}

/// A row of setts where `way` comes to the lawn's edge.
fn mouth_of(way: &ParkWay) -> Lying {
    let last = length_of(way, way.points().len() - 1);
    let picture = format!("mouth_{}", name_of(way.toward()));
    Lying::strip(&picture, along(last, way.toward(), STRIP), tiles::GRASS)
}

/// The straight lengths of `way`, and a curve's picture between two of them.
fn add_way(found: &mut Vec<Lying>, way: &ParkWay) {
    let points = way.points();
    let up = way.toward().x == 0;
    for index in 1..points.len() {
        let gone = points[index] - points[index - 1];
        let run = length_of(way, index);
        if gone.x != 0.0 && gone.y != 0.0 {
            // Named for the way its lower or its eastern end lies aside.
            let lies = gone.x() * gone.y() > 0.0;
            let end = if up {
                if lies { "e" } else { "w" }
            } else if lies {
                "s"
            } else {
                "n"
            };
            let (turn, far) = if up {
                ("up", gone.x())
            } else {
                ("across", gone.y())
            };
            let picture = format!("path_{turn}_{}_{end}", far.abs() as i64);
            found.push(Lying::whole(&picture, run.position, tiles::GRASS));
            continue;
        }
        let picture = if up { "path_up" } else { "path_across" };
        found.push(Lying::strip(picture, run, tiles::GRASS));
    }
}

/// What lies on each floor of one day's city.
#[derive(Debug)]
pub(crate) struct Paving {
    lattice: StreetLattice,
    /// What lies in each park of today's city, by the block its lot is anchored at. Worked out when this is made, at
    /// dawn, since a square of the ground is laid in play.
    parks: BTreeMap<Cell, Vec<Lying>>,
    /// What lies on each playground's floor, by the same block, and where that floor begins.
    playgrounds: BTreeMap<Cell, Vec<Lying>>,
    play_corners: BTreeMap<Cell, Vec2>,
    /// What was worked out so far, by junction, and by the street running up and the street running across beside a
    /// block.
    junctions: BTreeMap<Cell, Vec<Lying>>,
    streets_up: BTreeMap<Cell, Vec<Lying>>,
    streets_across: BTreeMap<Cell, Vec<Lying>>,
}

impl Paving {
    pub(crate) fn new(city: CityNow<'_>) -> Self {
        let map = city.map;
        let mut paving = Self {
            lattice: map.lattice().clone(),
            parks: BTreeMap::new(),
            playgrounds: BTreeMap::new(),
            play_corners: BTreeMap::new(),
            junctions: BTreeMap::new(),
            streets_up: BTreeMap::new(),
            streets_across: BTreeMap::new(),
        };
        for block in map.blocks_with_plans() {
            let Some(layout) = map.layout_of(block) else {
                continue;
            };
            if layout.has_open_ground() && has_grass(city, layout.open_ground()) {
                paving.parks.insert(block, park(city, block, layout));
            }
            if layout.has_playground() {
                let ground = map.grid().rect_of(layout.playground_rect());
                let laid = map.park_layout(block).and_then(|park| park.laid_out());
                paving
                    .playgrounds
                    .insert(block, playground(city, block, ground, laid));
                paving.play_corners.insert(block, ground.position);
            }
        }
        paving
    }

    fn up(&self) -> &StreetSection {
        self.lattice.up()
    }

    fn across(&self) -> &StreetSection {
        self.lattice.across()
    }

    /// The junction or the street beside a block whose number `tile` belongs to.
    fn number_of(&self, tile: Cell) -> Cell {
        Cell::new(
            self.up().index_at(tile.x.into()) as i32,
            self.across().index_at(tile.y.into()) as i32,
        )
    }

    /// Where the repeats of the floor under `source` start on `tile`: the city's corner for a road and a precinct,
    /// whose floors run on through every street; the street's own joints for a sidewalk, so a course of slabs starts
    /// at the houses' walls whatever a block measures; its own corner for a playground's; and the corner of its block
    /// for what else is paved inside one.
    pub(crate) fn floor_from(&self, city: CityNow<'_>, tile: Cell, source: i64) -> Vec2 {
        let Some(paved) = row_of(source).map(|row| row.floor) else {
            return Vec2::ZERO;
        };
        let number = self.number_of(tile);
        let (up, across) = (self.up(), self.across());
        match paved {
            tiles::SIDEWALK => Vec2::new(
                fposmod(up.start_px(number.x.into()), SLABS.x()),
                fposmod(across.start_px(number.y.into()), SLABS.y()),
            ),
            tiles::ALLEY | tiles::PLAZA | tiles::QUIET_SQUARE | tiles::COURTYARD => {
                Vec2::new(up.end_px(number.x.into()), across.end_px(number.y.into()))
            }
            tiles::MOUNTAIN | tiles::MOUNTAIN_FOOT => Vec2::new(
                up.middle_px(city.map.main_road_corridor()) - MOUNTAIN_HALF_PX,
                -MOUNTAIN_HIGH_PX,
            ),
            tiles::PLAY_POURED | tiles::PLAY_TILES => self
                .play_corners
                .get(&city.map.anchor_of(number))
                .copied()
                .unwrap_or(Vec2::ZERO),
            _ => Vec2::ZERO,
        }
    }

    /// Lays on `region` the part of everything that is over `tile`, whose source is `source` and whose rectangle is
    /// `rect`: first what the days did to it, then what lies there, in the order it is painted.
    pub(crate) fn lay_on(
        &mut self,
        region: &mut Region,
        asked: &GroundAsk<'_>,
        tile: Cell,
        rect: Rect,
        source: i64,
    ) {
        let Some(paved) = row_of(source).map(|row| row.floor) else {
            return;
        };
        let pictures = asked.pictures;
        if let Some(harm) = harm_of(source) {
            let seed = asked.city.map.city_seed();
            let text = format!("damage:{seed}:{}:{}", tile.x, tile.y);
            let letter = LETTERS[base::whole::posmod(hash_text(&text), 6) as usize];
            let picture = format!("{harm}_{letter}");
            let at = (rect.center() - Vec2::ONE * 16.0).floor();
            lay_part(
                region,
                &Lying::whole(&picture, at, paved),
                rect,
                false,
                pictures,
            );
        }
        let tinted = tiles::ROUTE_KERB_TWIN
            .iter()
            .any(|&(_, twin)| twin == source);
        for lying in self.lying_round(asked.city, tile, rect, paved).iter() {
            if lying.floor == paved {
                lay_part(region, lying, rect, tinted, pictures);
            }
        }
    }

    /// Everything that may lie on `tile`, in the order it is painted.
    fn lying_round(
        &mut self,
        city: CityNow<'_>,
        tile: Cell,
        rect: Rect,
        paved: i64,
    ) -> Cow<'_, [Lying]> {
        let size = city.map.size_in_tiles();
        if !CellRect::at(Cell::ZERO, size).has_cell(tile) {
            return Cow::Owned(vec![self.on_the_way_out(city, rect)]);
        }
        let number = self.number_of(tile);
        let anchor = city.map.anchor_of(number);
        match paved {
            tiles::GRASS => return borrowed(self.parks.get(&anchor)),
            tiles::PLAY_POURED | tiles::PLAY_TILES => {
                return borrowed(self.playgrounds.get(&anchor));
            }
            tiles::ALLEY => return Cow::Owned(alley(city, tile)),
            _ => {}
        }
        if city.tile_at(tile) == TileType::Home {
            return Cow::Owned(vec![her_steps(city)]);
        }
        let in_up = self.up().offset_at(tile.x.into()) >= 0;
        let in_across = self.across().offset_at(tile.y.into()) >= 0;
        if in_up && in_across {
            if !self.junctions.contains_key(&number) {
                let made = self.junction(city, number);
                self.junctions.insert(number, made);
            }
            return borrowed(self.junctions.get(&number));
        }
        if in_up {
            if !self.streets_up.contains_key(&number) {
                let made = self.street(city, number, true);
                self.streets_up.insert(number, made);
            }
            return borrowed(self.streets_up.get(&number));
        }
        if in_across {
            if !self.streets_across.contains_key(&number) {
                let made = self.street(city, number, false);
                self.streets_across.insert(number, made);
            }
            return borrowed(self.streets_across.get(&number));
        }
        borrowed(None)
    }

    /// The main road's line over a tile past the city's edge, where the road goes on over the bridge and into the
    /// tunnel.
    fn on_the_way_out(&self, city: CityNow<'_>, rect: Rect) -> Lying {
        let line = Rect::new(
            self.up().middle_px(city.map.main_road_corridor()) - LINE * 0.5,
            rect.position.y(),
            LINE,
            rect.size.y(),
        );
        Lying::strip("line_main", line, tiles::ROAD)
    }

    fn is_main(&self, city: CityNow<'_>, number: Cell) -> bool {
        city.map
            .street_kind_at(true, self.lattice.box_origin(number))
            == StreetKind::Main
    }

    /// Whether the arm of junction `number` on `side` (a unit step outward) has a crossing.
    fn has_crossing(&self, city: CityNow<'_>, number: Cell, side: Cell) -> bool {
        let origin = self.lattice.box_origin(number);
        let (up, across) = (self.up(), self.across());
        let (x, y) = if side.x == 0 {
            let y = if side.y < 0 { 0 } else { across.width() - 1 };
            (up.road_start(), y)
        } else {
            let x = if side.x < 0 { 0 } else { up.width() - 1 };
            (x, across.road_start())
        };
        let tile = origin + Cell::new(x as i32, y as i32);
        city.tile_at(tile) == TileType::Crossing
    }

    /// The seeded lot of one place: the same every day of a run.
    fn lot(city: CityNow<'_>, what: &str, number: Cell) -> Random {
        let seed = city.map.city_seed();
        let text = format!("{what}:{seed}:{}:{}", number.x, number.y);
        Random::new(hash_text(&text))
    }

    /// A junction: its crossings, its four corners, and the curb going on where a street would leave it and none
    /// does.
    fn junction(&self, city: CityNow<'_>, number: Cell) -> Vec<Lying> {
        let mut found = Vec::new();
        let (up, across) = (self.up(), self.across());
        let around = Rect::new(
            up.start_px(number.x.into()),
            across.start_px(number.y.into()),
            up.width_px(),
            across.width_px(),
        );
        let road = Rect::at(
            around.position + Vec2::new(up.sidewalk_px(), across.sidewalk_px()),
            Vec2::new(up.road_px(), across.road_px()),
        );
        let main = self.is_main(city, number);
        let mut rng = Self::lot(city, "junction", number);
        if rng.randf() < 0.5 {
            // On any tile of the box, so covers do not stand in a row down the city.
            let x = middle_of(up, rng.randi_range(0, up.road() - 1));
            let y = middle_of(across, rng.randi_range(0, across.road() - 1));
            let over = Vec2::new(x, y);
            found.push(Lying::whole(
                "lid",
                around.position + over - Vec2::ONE * 16.0,
                tiles::ROAD,
            ));
        }
        for side in SIDES {
            let arm = arm(around, road, side);
            if self.has_crossing(city, number, side) {
                if main && side == Cell::UP && number.y == 0 {
                    // The last tiles before the tunnel are the road it swallows, with no paint of a crossing on them.
                    let line = Rect::new(
                        road.center().x() - LINE * 0.5,
                        arm.position.y(),
                        LINE,
                        arm.size.y(),
                    );
                    found.push(Lying::strip("line_main", line, tiles::ROAD));
                } else {
                    let worn = if rng.randf() < 0.5 { "a" } else { "b" };
                    add_crossing(&mut found, arm, side, main, worn);
                }
            } else {
                add_curb(&mut found, arm, -side, main);
            }
        }
        for east in 0..2 {
            for south in 0..2 {
                self.add_corner(
                    &mut found,
                    city,
                    number,
                    (around, road),
                    Cell::new(east, south),
                    main,
                );
            }
        }
        found
    }

    /// A block's corner at a junction: the rounded curb with a lowered one on each side that has a crossing, or a
    /// lowered curb on the one side that has. The picture lies at the road's corner; where the sidewalks are wider
    /// than it, plain curb goes on to the houses.
    fn add_corner(
        &self,
        found: &mut Vec<Lying>,
        city: CityNow<'_>,
        number: Cell,
        (around, road): (Rect, Rect),
        corner: Cell,
        main: bool,
    ) {
        let to_road = Cell::ONE - corner * 2;
        let beside = Cell::new(-to_road.x, 0);
        let over = Cell::new(0, -to_road.y);
        // The crossing over the street running across starts at this corner's side toward it, and the other way
        // round.
        let mut open = Vec::new();
        if self.has_crossing(city, number, beside) {
            open.push(Cell::new(0, to_road.y));
        }
        if self.has_crossing(city, number, over) {
            open.push(Cell::new(to_road.x, 0));
        }
        if open.is_empty() {
            return;
        }
        let ground = Rect::new(
            if corner.x == 0 {
                around.position.x()
            } else {
                road.end().x()
            },
            if corner.y == 0 {
                around.position.y()
            } else {
                road.end().y()
            },
            road.position.x() - around.position.x(),
            road.position.y() - around.position.y(),
        );
        let at = Vec2::new(
            if corner.x == 0 {
                ground.end().x() - CORNER.x()
            } else {
                ground.position.x()
            },
            if corner.y == 0 {
                ground.end().y() - CORNER.y()
            } else {
                ground.position.y()
            },
        );
        let covered = Rect::at(at, CORNER);
        for &side in &open {
            let mut rest = ground;
            if side.x == 0 && ground.size.x > CORNER.x {
                rest.size = Vec2::new(ground.size.x() - CORNER.x(), rest.size.y());
                rest.position.x = if corner.x == 0 {
                    ground.position.x
                } else {
                    covered.end().x
                };
                add_curb(found, rest, side, main);
            } else if side.x != 0 && ground.size.y > CORNER.y {
                rest.size = Vec2::new(rest.size.x(), ground.size.y() - CORNER.y());
                rest.position.y = if corner.y == 0 {
                    ground.position.y
                } else {
                    covered.end().y
                };
                add_curb(found, rest, side, main);
            }
        }
        let prefix = if main { "main_" } else { "" };
        let mut picture = format!(
            "corner_{prefix}{}{}",
            name_of(Cell::new(0, to_road.y)),
            name_of(Cell::new(to_road.x, 0))
        );
        if let [only] = open[..] {
            let prefix = if main && only.x != 0 { "main_" } else { "" };
            picture = format!("ramp_{prefix}{}", name_of(only));
        }
        found.push(Lying::new(
            &picture,
            covered.intersection(ground),
            at,
            tiles::SIDEWALK,
        ));
    }

    /// The street beside block `number`: the one running up the screen at its west where `runs_up`, or the one running
    /// across at its north. Its curbs, the dirt along them, what lies on the road here and there, its line, and the
    /// bars where a car waits before a crossing.
    fn street(&self, city: CityNow<'_>, number: Cell, runs_up: bool) -> Vec<Lying> {
        let (street, blocks) = if runs_up {
            (self.up(), self.across())
        } else {
            (self.across(), self.up())
        };
        let (at_street, at_blocks) = if runs_up {
            (i64::from(number.x), i64::from(number.y))
        } else {
            (i64::from(number.y), i64::from(number.x))
        };
        let low = street.start_px(at_street);
        let from = blocks.end_px(at_blocks);
        let long = blocks.start_px(at_blocks + 1) - from;
        let (ground, road) = if runs_up {
            (
                Rect::new(low, from, street.width_px(), long),
                Rect::new(low + street.sidewalk_px(), from, street.road_px(), long),
            )
        } else {
            (
                Rect::new(from, low, long, street.width_px()),
                Rect::new(from, low + street.sidewalk_px(), long, street.road_px()),
            )
        };
        let before = if runs_up { Cell::LEFT } else { Cell::UP };
        let main = runs_up && self.is_main(city, number);
        let mut found = Vec::new();
        for side in [before, -before] {
            let mut walk = ground;
            if runs_up {
                walk.size = Vec2::new(street.sidewalk_px(), walk.size.y());
                walk.position.x = if side == before {
                    ground.position.x
                } else {
                    road.end().x
                };
            } else {
                walk.size = Vec2::new(walk.size.x(), street.sidewalk_px());
                walk.position.y = if side == before {
                    ground.position.y
                } else {
                    road.end().y
                };
            }
            add_curb(&mut found, walk, -side, main);
            let gutter = format!("gutter_{}", name_of(side));
            found.push(Lying::strip(&gutter, along(road, side, STRIP), tiles::ROAD));
        }
        add_here_and_there(&mut found, city, number, street, (ground, road), runs_up);
        add_line(&mut found, road, runs_up, main);
        self.add_stops(&mut found, city, number, road, runs_up);
        found
    }

    /// The bar before each crossing the street's cars come to, on the half of the road they come on: they keep to the
    /// right.
    fn add_stops(
        &self,
        found: &mut Vec<Lying>,
        city: CityNow<'_>,
        number: Cell,
        road: Rect,
        runs_up: bool,
    ) {
        let mut half = road;
        if runs_up {
            half.size = Vec2::new(road.size.x() * 0.5, half.size.y());
            if self.has_crossing(city, number + Cell::DOWN, Cell::UP) {
                add_stop(found, half, Cell::DOWN, "stop_south");
            }
            half.position.x += half.size.x;
            if self.has_crossing(city, number, Cell::DOWN) {
                add_stop(found, half, Cell::UP, "stop_north");
            }
        } else {
            half.size = Vec2::new(half.size.x(), road.size.y() * 0.5);
            if self.has_crossing(city, number, Cell::RIGHT) {
                add_stop(found, half, Cell::LEFT, "stop_west");
            }
            half.position.y += half.size.y;
            if self.has_crossing(city, number + Cell::RIGHT, Cell::LEFT) {
                add_stop(found, half, Cell::RIGHT, "stop_east");
            }
        }
    }
}

fn borrowed(lying: Option<&Vec<Lying>>) -> Cow<'_, [Lying]> {
    Cow::Borrowed(lying.map_or(&[][..], Vec::as_slice))
}

/// Puts the part of `lying` that is over `rect` on the region, in the yellow where `tinted`.
fn lay_part(
    region: &mut Region,
    lying: &Lying,
    rect: Rect,
    tinted: bool,
    pictures: &dyn paint::Pictures,
) {
    let shown = lying.rect.intersection(rect);
    if shown.has_area() {
        let source = if tinted { lying.tinted } else { lying.source };
        region.put(source, shown, lying.anchor, pictures);
    }
}

/// Covers, patches, seams, drains and a steel plate: one thing or two to a block, each in a place of its own along
/// it, by lot.
fn add_here_and_there(
    found: &mut Vec<Lying>,
    city: CityNow<'_>,
    number: Cell,
    street: &StreetSection,
    (ground, road): (Rect, Rect),
    runs_up: bool,
) {
    let what = if runs_up {
        "street_up"
    } else {
        "street_across"
    };
    let mut rng = Paving::lot(city, what, number);
    let long = if runs_up {
        ground.size.y()
    } else {
        ground.size.x()
    };
    // Two steps to a thing, and the last two of the block for the drains.
    let count = ((long / (2.0 * STEP)) as i64 - 1).max(1);
    let mut places: Vec<f64> = (0..count).map(|place| 2.0 * STEP * place as f64).collect();
    let lanes = [middle_of(street, 0), middle_of(street, street.road() - 1)];
    let spot = |over: f64, alongside: f64| {
        ground.position
            + if runs_up {
                Vec2::new(over, alongside)
            } else {
                Vec2::new(alongside, over)
            }
    };
    let patch: &[&str] = if runs_up {
        &["patch_c"]
    } else {
        &["patch_a", "patch_b"]
    };
    let mut lots: Vec<(f64, &[&str])> = vec![(0.6, patch), (0.5, &["lid"]), (0.5, &["valve"])];
    if runs_up {
        lots.push((0.5, &["seam_a", "seam_b"]));
    }
    for (chance, pictures) in lots {
        if rng.randf() >= chance || places.is_empty() {
            continue;
        }
        let alongside = places.remove(rng.randi_range(0, places.len() as i64 - 1) as usize);
        let picture = pictures[rng.randi_range(0, pictures.len() as i64 - 1) as usize];
        let over = lanes[rng.randi_range(0, 1) as usize] - 16.0;
        found.push(Lying::whole(picture, spot(over, alongside), tiles::ROAD));
    }
    // The water runs to a street's lower end, so a drain is at the same end of every block.
    let sides = if runs_up {
        [Cell::LEFT, Cell::RIGHT]
    } else {
        [Cell::UP, Cell::DOWN]
    };
    for side in sides {
        if rng.randf() < 0.6 {
            let place = along(road, side, 2.0 * STRIP);
            let at = place.position
                + if runs_up {
                    Vec2::new(0.0, long - 2.0 * STEP)
                } else {
                    Vec2::new(long - 2.0 * STEP, 0.0)
                };
            let picture = format!("drain_{}", name_of(side));
            found.push(Lying::whole(&picture, at, tiles::ROAD));
        }
    }
    if rng.randf() < 0.35 {
        let wall = floor(street.px_of(1) * 0.5);
        let over = if rng.randf() < 0.5 {
            wall
        } else {
            street.width_px() - wall
        } - 16.0;
        let alongside = rng.randi_range(3, ((long / STEP) as i64 - 4).max(3)) as f64 * STEP;
        found.push(Lying::whole(
            "plate",
            spot(over, alongside),
            tiles::SIDEWALK,
        ));
    }
}

/// Whether any of `tiles_of` is a park's grass today.
fn has_grass(city: CityNow<'_>, tiles_of: CellRect) -> bool {
    tiles_of
        .cells()
        .any(|tile| city.tile_at(tile) == TileType::Park)
}

/// The park of the lot anchored at block `anchor`, carved as `layout`: a low stone round the lawn, and its paths with
/// the gravel that leads to the playground, the round place where they meet drawn over them and opened where one
/// leaves it, and at last the stones where a path comes out.
fn park(city: CityNow<'_>, anchor: Cell, layout: &BlockLayout) -> Vec<Lying> {
    let mut found = Vec::new();
    let lawn = city.map.grid().rect_of(layout.open_ground());
    for side in SIDES {
        let picture = format!("lawn_edge_{}", name_of(side));
        found.push(Lying::strip(
            &picture,
            along(lawn, side, LAWN_STONE),
            tiles::GRASS,
        ));
    }
    let Some(park) = city.map.park_layout(anchor) else {
        return found;
    };
    let paths = park.paths();
    if paths.place().is_empty() {
        return found;
    }
    for way in paths.runs() {
        add_way(&mut found, way);
    }
    if park.way_in().has_area() {
        let picture = if park.path_side().y != 0 {
            "path_up"
        } else {
            "path_across"
        };
        found.push(Lying::strip(picture, park.way_in(), tiles::GRASS));
    }
    let picture = format!("round_{}", paths.place());
    let at = paths.meets();
    found.push(Lying::whole(
        &picture,
        at - size_of(&picture) * 0.5,
        tiles::GRASS,
    ));
    for side in paths.openings() {
        let opening = format!("{picture}_{}", name_of(side));
        let size = size_of(&opening);
        // Farther out than the place's own rim, since the place widens softly into the path.
        let out = ((size_of(&picture) - size) * 0.5 + Vec2::ONE * WIDENS) * side.to_vec2();
        found.push(Lying::whole(&opening, at + out - size * 0.5, tiles::GRASS));
    }
    // Over all the gravel, since an opening reaches past the place's rim.
    for way in paths.runs() {
        found.push(mouth_of(way));
    }
    found
}

/// What lies on the floor of the playground on `ground`, in the lot at `block`, laid out as `laid`: here and there a
/// lighter tile where it is of tiles, a light mat at a slide's end, and round it all a band of concrete, level with
/// the floor. A block whose park has no playground laid has nothing on its floor.
fn playground(
    city: CityNow<'_>,
    block: Cell,
    ground: Rect,
    laid: Option<&Playground>,
) -> Vec<Lying> {
    let Some(laid) = laid else {
        return Vec::new();
    };
    let mut found = Vec::new();
    let paved = tiles::play_floor_of(city.map.city_seed(), block);
    if paved == tiles::PLAY_TILES {
        add_light_tiles(&mut found, city, ground);
    }
    let mat = laid.mat();
    if mat.is_finite() {
        found.push(Lying::whole(
            "play_mat",
            mat - size_of("play_mat") * 0.5,
            paved,
        ));
    }
    for side in SIDES {
        let picture = format!("play_edge_{}", name_of(side));
        found.push(Lying::strip(
            &picture,
            along(ground, side, PLAY_EDGE),
            paved,
        ));
    }
    found
}

/// One rubber tile in `TILES_TO_A_LIGHT_ONE` is of the lighter color, drawn by lot, none of them under the concrete.
fn add_light_tiles(found: &mut Vec<Lying>, city: CityNow<'_>, ground: Rect) {
    let mut rng = Paving::lot(city, "playground", ground.position.to_cell());
    let count = (ground.size / RUBBER).floor().to_cell();
    let high = size_of("play_tile_light").y();
    let lit = floori(f64::from(count.x * count.y) / TILES_TO_A_LIGHT_ONE);
    for _ in 0..lit {
        let x = rng.randi_range(1, i64::from(count.x) - 2) as f64;
        let y = rng.randi_range(1, i64::from(count.y) - 2) as f64;
        // The seam is a tile's lowest row.
        let at = Vec2::new(x * RUBBER.x(), round((y + 1.0) * RUBBER.y()) - high);
        found.push(Lying::whole(
            "play_tile_light",
            ground.position + at,
            tiles::PLAY_TILES,
        ));
    }
}

/// Whether `tile` is an alley's, on the map.
fn is_alley(city: CityNow<'_>, tile: Cell) -> bool {
    CellRect::at(Cell::ZERO, city.map.size_in_tiles()).has_cell(tile)
        && city.tile_at(tile) == TileType::Alley
}

/// The tiles of the alley round `tile`: as far as it goes each way from there.
fn run_of(city: CityNow<'_>, tile: Cell) -> CellRect {
    let mut low = tile;
    let mut high = tile;
    for step in [Cell::RIGHT, Cell::DOWN] {
        while is_alley(city, low - step) {
            low -= step;
        }
        while is_alley(city, high + step) {
            high += step;
        }
    }
    CellRect::at(low, high - low + Cell::ONE)
}

/// What lies in the alley `tile` is in: the dirt at the houses' feet, the gutter down its middle with a drain near its
/// lower or eastern end, and a row of broad stones at each end that meets a sidewalk.
fn alley(city: CityNow<'_>, tile: Cell) -> Vec<Lying> {
    let run = run_of(city, tile);
    let ground = city.map.grid().rect_of(run);
    let up = ground.size.y >= ground.size.x;
    let mut found = Vec::new();
    let beside = if up {
        [Cell::LEFT, Cell::RIGHT]
    } else {
        [Cell::UP, Cell::DOWN]
    };
    for side in beside {
        let picture = format!("gutter_{}", name_of(side));
        found.push(Lying::strip(
            &picture,
            along(ground, side, STRIP),
            tiles::ALLEY,
        ));
    }
    let gutter = if up {
        Rect::new(
            floor(ground.center().x() - LINE * 0.5),
            ground.position.y(),
            LINE,
            ground.size.y(),
        )
    } else {
        Rect::new(
            ground.position.x(),
            floor(ground.center().y() - LINE * 0.5),
            ground.size.x(),
            LINE,
        )
    };
    let picture = if up {
        "alley_gutter_up"
    } else {
        "alley_gutter_across"
    };
    found.push(Lying::strip(picture, gutter, tiles::ALLEY));
    let long = if up { ground.size.y() } else { ground.size.x() };
    if long >= 4.0 * STEP {
        let at = if up {
            Vec2::new(gutter.center().x() - 16.0, ground.end().y() - 3.0 * STEP)
        } else {
            Vec2::new(ground.end().x() - 3.0 * STEP, gutter.center().y() - 16.0)
        };
        found.push(Lying::whole("alley_drain", at, tiles::ALLEY));
    }
    let ends = if up {
        [Cell::UP, Cell::DOWN]
    } else {
        [Cell::LEFT, Cell::RIGHT]
    };
    for side in ends {
        let end = if side.x + side.y < 0 {
            run.position
        } else {
            run.end() - Cell::ONE
        };
        if city.tile_at(end + side) == TileType::Sidewalk {
            let picture = format!("alley_mouth_{}", name_of(side));
            found.push(Lying::strip(
                &picture,
                along(ground, side, MOUTH),
                tiles::ALLEY,
            ));
        }
    }
    found
}

/// Her steps: one picture on the lot before her door, its lowest step at the sidewalk.
fn her_steps(city: CityNow<'_>) -> Lying {
    let ground = city.map.grid().rect_of(city.map.home_tile_rect());
    let size = size_of("her_steps");
    let at = Vec2::new(
        floor(ground.center().x() - size.x() * 0.5),
        ground.end().y() - size.y(),
    );
    Lying::whole("her_steps", at, tiles::SIDEWALK)
}

#[cfg(test)]
mod tests;
