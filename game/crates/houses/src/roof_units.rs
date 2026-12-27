//! What stands on a roof: which units, where, rolled from the house's own stream. Replaces the roof furniture of
//! `src/city/building.gd`.
//!
//! One unit stands on an interior cell, never on the outer row or column, so nothing hangs over the outline the roof's lips
//! draw. A pure function of the house: asked twice it gives the same layout.

use base::{BlockPurpose, Cell, OrderedMap, OrderedSet, Random, sort, tuning};
use rows::{PictureSizes, event_pictures};

/// The side of a cell of a roof, in px.
pub(crate) const TILE: f64 = tuning::TILE_SIZE as f64;

pub(crate) const VENT_HOUSING: &str = "illustrated/roof-equipment/industrial_vent";
pub(crate) const STATION_STACK: &str = "buildings/power_station_stack";
const SERVICE_BULKHEAD: &str = "illustrated/roof-equipment/service_bulkhead";
const VENT_STACK: &str = "illustrated/roof-equipment/vent_stack";
const EXHAUST_FAN: &str = "illustrated/roof-equipment/exhaust_fan";
const PIPE_MANIFOLD: &str = "illustrated/roof-equipment/pipe_manifold";

/// Relative proportions: pipes and fans that stand alone are smaller than the cabinets, and the door of the room over the
/// stairs reads as high as a house's.
const ALONE: f64 = 2.0 / 3.0;
const ACCESS_ROOM: f64 = 4.0 / 3.0;

/// What a unit is. A duct is a run of joined sections; the other kinds are one picture each.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Furniture {
    Vent,
    HvacA,
    HvacB,
    DuctRun,
    SkylightA,
    SkylightB,
    VentStack,
    WaterTank,
    ServiceBulkhead,
    ExhaustFan,
    PipeManifold,
}

impl Furniture {
    /// Every kind, for the table of the outlines they throw.
    pub(crate) const ALL: [Self; 11] = [
        Self::Vent,
        Self::HvacA,
        Self::HvacB,
        Self::DuctRun,
        Self::SkylightA,
        Self::SkylightB,
        Self::VentStack,
        Self::WaterTank,
        Self::ServiceBulkhead,
        Self::ExhaustFan,
        Self::PipeManifold,
    ];

    pub(crate) const fn picture(self) -> &'static str {
        match self {
            Self::Vent => VENT_HOUSING,
            Self::HvacA => "illustrated/roof-equipment/hvac_large",
            Self::HvacB => "illustrated/roof-equipment/condenser",
            Self::DuctRun => "illustrated/roof-equipment/duct_run",
            Self::SkylightA => "illustrated/roof-equipment/skylight_long",
            Self::SkylightB => "illustrated/roof-equipment/skylight_pyramid",
            Self::VentStack => VENT_STACK,
            Self::WaterTank => "illustrated/roof-equipment/water_tank",
            Self::ServiceBulkhead => SERVICE_BULKHEAD,
            Self::ExhaustFan => EXHAUST_FAN,
            Self::PipeManifold => PIPE_MANIFOLD,
        }
    }

    /// How many times its picture's size it is drawn.
    pub(crate) const fn scale(self) -> f64 {
        match self {
            Self::VentStack | Self::Vent | Self::ExhaustFan | Self::PipeManifold => ALONE,
            Self::ServiceBulkhead => ACCESS_ROOM,
            Self::HvacA
            | Self::HvacB
            | Self::DuctRun
            | Self::SkylightA
            | Self::SkylightB
            | Self::WaterTank => 1.0,
        }
    }

    /// How many cells its foot takes: one for a foot up to a cell wide, else two. Its height has nothing to do with it.
    fn span(self, sizes: &PictureSizes) -> i32 {
        let wide = event_pictures::native_size(sizes, self.picture()).x();
        (wide * self.scale() / TILE).ceil() as i32
    }
}

/// Which units a district's roof may roll, which of them fits one cell where a broad one has no room, and the share of its
/// inner cells that have one. A district with none has a bare roof.
struct Rolled {
    kinds: &'static [Furniture],
    compact: &'static [Furniture],
    density: f64,
}

const LIVED_ON: &[Furniture] = &[
    Furniture::WaterTank,
    Furniture::WaterTank,
    Furniture::WaterTank,
    Furniture::Vent,
    Furniture::ServiceBulkhead,
    Furniture::ExhaustFan,
    Furniture::PipeManifold,
];

fn rolled_in(district: BlockPurpose) -> Option<Rolled> {
    match district {
        BlockPurpose::Industrial => Some(Rolled {
            kinds: &[
                Furniture::HvacA,
                Furniture::HvacB,
                Furniture::Vent,
                Furniture::VentStack,
                Furniture::ExhaustFan,
                Furniture::PipeManifold,
            ],
            compact: &[Furniture::HvacB, Furniture::ExhaustFan],
            density: 0.4,
        }),
        BlockPurpose::Civic => Some(Rolled {
            kinds: &[
                Furniture::SkylightA,
                Furniture::SkylightB,
                Furniture::ServiceBulkhead,
            ],
            compact: &[Furniture::SkylightB],
            density: 0.22,
        }),
        BlockPurpose::Residential | BlockPurpose::Commercial => Some(Rolled {
            kinds: LIVED_ON,
            compact: &[Furniture::ExhaustFan],
            density: 0.15,
        }),
        BlockPurpose::Park
        | BlockPurpose::Forest
        | BlockPurpose::QuietSquare
        | BlockPurpose::Courtyard
        | BlockPurpose::Requisitioned
        | BlockPurpose::BoardedUp
        | BlockPurpose::BurntOut
        | BlockPurpose::BigBuilding => None,
    }
}

/// One thing on a roof.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Unit {
    pub(crate) kind: Furniture,
    /// The west cell of its foot, by column and by row over the wall's head, and every cell the foot takes.
    pub(crate) cell: Cell,
    pub(crate) cells: Vec<Cell>,
    /// Of a duct's section, its neighbors to the west, east, south and north as bits 0 to 3.
    pub(crate) links: Option<u32>,
}

/// The four ways a duct goes on, in the order of their bits.
const WAYS: [Cell; 4] = [
    Cell::new(-1, 0),
    Cell::new(1, 0),
    Cell::new(0, -1),
    Cell::new(0, 1),
];

/// The units on a roof with these inner cells, the farthest first, so that they are drawn from back to front. `draws` is the
/// roof's own stream, and the order of `interior` decides with it.
pub(crate) fn rolled(
    district: BlockPurpose,
    mut interior: Vec<Cell>,
    draws: &mut Random,
    sizes: &PictureSizes,
) -> Vec<Unit> {
    let Some(rolled) = rolled_in(district).filter(|_| !interior.is_empty()) else {
        return Vec::new();
    };
    for last in (1..interior.len()).rev() {
        let other = draws.randi_range(0, last as i64);
        interior.swap(last, other as usize);
    }
    let count = interior.len() as i64;
    let mut wanted = ((count as f64 * rolled.density).round() as i64).clamp(1, count);
    let mut units = Vec::new();
    let mut used = OrderedSet::new();
    if district == BlockPurpose::Industrial {
        wanted -= place_a_duct(&mut units, &interior, wanted, &mut used, draws);
    }
    let one_of = |kinds: &[Furniture], draws: &mut Random| {
        kinds[(draws.randi() % kinds.len() as i64) as usize]
    };
    let mut placed = 0;
    for cell in &interior {
        if placed >= wanted {
            break;
        }
        if used.has(cell) {
            continue;
        }
        let mut kind = one_of(rolled.kinds, draws);
        let east = *cell + Cell::new(1, 0);
        let mut cells = vec![*cell];
        if kind.span(sizes) == 2 {
            if interior.contains(&east) && !used.has(&east) {
                used.insert(east);
                cells.push(east);
            } else {
                // Falling back changes only which unit fills this roll, and no broad one is dropped on a narrow row.
                kind = one_of(rolled.compact, draws);
            }
        }
        used.insert(*cell);
        units.push(Unit {
            kind,
            cell: *cell,
            cells,
            links: None,
        });
        placed += 1;
    }
    farthest_first(&mut units);
    units
}

pub(crate) fn farthest_first(units: &mut [Unit]) {
    sort::sort_custom(units, |one, other| one.cell.y > other.cell.y);
}

/// Grows one joined tree of duct sections inside the roof, and says how many it placed. A free cell joins only where it has
/// one neighbor, so that branches stay readable and fill no patch. At least one ordinary unit is left to roll; a tiny roof
/// keeps its small things and gets no duct.
fn place_a_duct(
    units: &mut Vec<Unit>,
    interior: &[Cell],
    budget: i64,
    used: &mut OrderedSet<Cell>,
    draws: &mut Random,
) -> i64 {
    if budget < 4 {
        return 0;
    }
    let target = draws.randi_range(3, budget - 1);
    let mut network = OrderedSet::new();
    network.insert(interior[0]);
    while (network.len() as i64) < target {
        let neighbors = |cell: Cell| {
            let ways = WAYS.iter();
            ways.filter(|way| network.has(&(cell + **way))).count()
        };
        let frontier: Vec<Cell> = interior
            .iter()
            .filter(|cell| !network.has(cell) && neighbors(**cell) == 1)
            .copied()
            .collect();
        if frontier.is_empty() {
            break;
        }
        let which = draws.randi_range(0, frontier.len() as i64 - 1);
        network.insert(frontier[which as usize]);
    }
    if network.len() < 3 {
        return 0;
    }
    for cell in network.iter() {
        let links = (0..4)
            .filter(|bit| network.has(&(*cell + WAYS[*bit as usize])))
            .fold(0, |links, bit| links | 1 << bit);
        used.insert(*cell);
        units.push(Unit {
            kind: Furniture::DuctRun,
            cell: *cell,
            cells: vec![*cell],
            links: Some(links),
        });
    }
    network.len() as i64
}

/// The things an authored roof has in place of its rolled ones, each by its public name and its cell, or what is wrong with
/// them. `interior` are the cells one may stand on.
pub(crate) fn authored(
    district: BlockPurpose,
    interior: &[Cell],
    entries: &[(String, Cell)],
    sizes: &PictureSizes,
) -> Result<Vec<Unit>, Vec<&'static str>> {
    let mut wrong = Vec::new();
    let mut placed = Vec::new();
    let mut used: OrderedMap<Cell, ()> = OrderedMap::new();
    let kinds = rolled_in(district).map_or(&[][..], |rolled| rolled.kinds);
    let has_ducts = district == BlockPurpose::Industrial;
    for (name, cell) in entries {
        // A straight duct joins west and east over two cells, a corner west and north on one.
        let (kind, duct) = match name.to_uppercase().as_str() {
            "VENT" => (Furniture::Vent, None),
            "HVAC_A" => (Furniture::HvacA, None),
            "HVAC_B" => (Furniture::HvacB, None),
            "DUCT_STRAIGHT" => (Furniture::DuctRun, Some((2, 3))),
            "DUCT_CORNER" => (Furniture::DuctRun, Some((1, 9))),
            "SKYLIGHT_A" => (Furniture::SkylightA, None),
            "SKYLIGHT_B" => (Furniture::SkylightB, None),
            "VENT_STACK" => (Furniture::VentStack, None),
            "WATER_TANK" => (Furniture::WaterTank, None),
            "SERVICE_BULKHEAD" => (Furniture::ServiceBulkhead, None),
            "EXHAUST_FAN" => (Furniture::ExhaustFan, None),
            "PIPE_MANIFOLD" => (Furniture::PipeManifold, None),
            _ => {
                wrong.push("roof_fixtures.kind: unknown fixture kind");
                continue;
            }
        };
        if !kinds.contains(&kind) && !(has_ducts && kind == Furniture::DuctRun) {
            wrong.push("roof_fixtures.kind: fixture is not available on this production roof");
            continue;
        }
        let span = duct.map_or_else(|| kind.span(sizes), |(span, _)| span);
        let cells: Vec<Cell> = (0..span).map(|by| *cell + Cell::new(by, 0)).collect();
        for occupied in &cells {
            if !interior.contains(occupied) || used.has(occupied) {
                wrong.push(
                    "roof_fixtures.cell: outside the roof interior or overlapping another fixture",
                );
            }
            used.insert(*occupied, ());
        }
        match duct {
            Some((_, links)) => placed.extend(cells.into_iter().map(|cell| Unit {
                kind,
                cell,
                cells: vec![cell],
                links: Some(links),
            })),
            None => placed.push(Unit {
                kind,
                cell: *cell,
                cells,
                links: None,
            }),
        }
    }
    if !wrong.is_empty() {
        return Err(wrong);
    }
    farthest_first(&mut placed);
    Ok(placed)
}

#[cfg(test)]
mod tests;
