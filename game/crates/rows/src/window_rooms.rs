//! **The rooms behind the houses' windows**: the kinds there are, the rooms of each kind, and how strongly a
//! kind stands in its column of windows. Each kind is one modelled room, seen from other places of its walls: a
//! room here is that one with its windows where they are, one or, two bays wide, two beside each other. Each
//! window's look is two pictures of `CityKit`'s: the same room with its lamp on and with it off, so a window
//! keeps its room as the light goes, with the power out too.
//!
//! **Data, with no choice in it**: which window gets which room is `WindowDeal`'s, since the deal reads the
//! house's rolls, what stands beside a window and what its fire escape lets stand there.
//!
//! Replaces `src/city/window_rooms.gd`.

use crate::{city_kit, cooling_machines};
use std::sync::LazyLock;

/// What kind of room a window shows. `COVERED` is a window whose room does not tell, behind a blind, curtains
/// or shutters, and `COOLED` one with a cooling machine in it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    Kitchen,
    Bathroom,
    LivingRoom,
    Bedroom,
    Covered,
    Cooled,
}

/// Each kind's rooms: a room's windows from the west, each lit and dark.
const ROOMS: &[(Kind, &[&[&[city_kit::WindowLook]]])] = &[
    (
        Kind::Kitchen,
        &[
            &[&[
                city_kit::WindowLook::LitKitchenTable,
                city_kit::WindowLook::DarkKitchenTable,
            ]],
            &[&[
                city_kit::WindowLook::LitKitchenRefrigerator,
                city_kit::WindowLook::DarkKitchenRefrigerator,
            ]],
            &[&[
                city_kit::WindowLook::LitKitchenStove,
                city_kit::WindowLook::DarkKitchenStove,
            ]],
        ],
    ),
    (
        Kind::Bathroom,
        &[
            &[&[
                city_kit::WindowLook::LitBathroomTowels,
                city_kit::WindowLook::DarkBathroomTowels,
            ]],
            &[&[
                city_kit::WindowLook::LitBathroomMirror,
                city_kit::WindowLook::DarkBathroomMirror,
            ]],
            &[&[
                city_kit::WindowLook::LitBathroomShower,
                city_kit::WindowLook::DarkBathroomShower,
            ]],
        ],
    ),
    (
        Kind::LivingRoom,
        &[
            &[
                &[
                    city_kit::WindowLook::LitLivingShelves,
                    city_kit::WindowLook::DarkLivingShelves,
                ],
                &[
                    city_kit::WindowLook::LitLivingDoorway,
                    city_kit::WindowLook::DarkLivingDoorway,
                ],
            ],
            &[
                &[
                    city_kit::WindowLook::LitLivingLamp,
                    city_kit::WindowLook::DarkLivingLamp,
                ],
                &[
                    city_kit::WindowLook::LitLivingBooks,
                    city_kit::WindowLook::DarkLivingBooks,
                ],
            ],
        ],
    ),
    (
        Kind::Bedroom,
        &[&[
            &[
                city_kit::WindowLook::LitBedroomDrawers,
                city_kit::WindowLook::DarkBedroomDrawers,
            ],
            &[
                city_kit::WindowLook::LitBedroomBed,
                city_kit::WindowLook::DarkBedroomBed,
            ],
        ]],
    ),
    (
        Kind::Covered,
        &[
            &[&[
                city_kit::WindowLook::LitBlind,
                city_kit::WindowLook::DarkBlind,
            ]],
            &[&[city_kit::WindowLook::LitCat, city_kit::WindowLook::DarkCat]],
            &[&[
                city_kit::WindowLook::LitDrawn,
                city_kit::WindowLook::DarkDrawn,
            ]],
            &[&[
                city_kit::WindowLook::LitFlowers,
                city_kit::WindowLook::DarkFlowers,
            ]],
            &[&[
                city_kit::WindowLook::LitShutters,
                city_kit::WindowLook::DarkShutters,
            ]],
        ],
    ),
    (
        Kind::Cooled,
        &[&[&[
            city_kit::WindowLook::LitCooler,
            city_kit::WindowLook::DarkCooler,
        ]]],
    ),
];

/// The same rooms in the same order, each the other way round, in the home of other tenants.
const MIRRORED: &[(Kind, &[&[&[city_kit::WindowLook]]])] = &[
    (
        Kind::Kitchen,
        &[
            &[&[
                city_kit::WindowLook::LitKitchenTableMirrored,
                city_kit::WindowLook::DarkKitchenTableMirrored,
            ]],
            &[&[
                city_kit::WindowLook::LitKitchenRefrigeratorMirrored,
                city_kit::WindowLook::DarkKitchenRefrigeratorMirrored,
            ]],
            &[&[
                city_kit::WindowLook::LitKitchenStoveMirrored,
                city_kit::WindowLook::DarkKitchenStoveMirrored,
            ]],
        ],
    ),
    (
        Kind::Bathroom,
        &[
            &[&[
                city_kit::WindowLook::LitBathroomTowelsMirrored,
                city_kit::WindowLook::DarkBathroomTowelsMirrored,
            ]],
            &[&[
                city_kit::WindowLook::LitBathroomMirrorMirrored,
                city_kit::WindowLook::DarkBathroomMirrorMirrored,
            ]],
            &[&[
                city_kit::WindowLook::LitBathroomShowerMirrored,
                city_kit::WindowLook::DarkBathroomShowerMirrored,
            ]],
        ],
    ),
    (
        Kind::LivingRoom,
        &[
            &[
                &[
                    city_kit::WindowLook::LitLivingDoorwayMirrored,
                    city_kit::WindowLook::DarkLivingDoorwayMirrored,
                ],
                &[
                    city_kit::WindowLook::LitLivingShelvesMirrored,
                    city_kit::WindowLook::DarkLivingShelvesMirrored,
                ],
            ],
            &[
                &[
                    city_kit::WindowLook::LitLivingBooksMirrored,
                    city_kit::WindowLook::DarkLivingBooksMirrored,
                ],
                &[
                    city_kit::WindowLook::LitLivingLampMirrored,
                    city_kit::WindowLook::DarkLivingLampMirrored,
                ],
            ],
        ],
    ),
    (
        Kind::Bedroom,
        &[&[
            &[
                city_kit::WindowLook::LitBedroomBedMirrored,
                city_kit::WindowLook::DarkBedroomBedMirrored,
            ],
            &[
                city_kit::WindowLook::LitBedroomDrawersMirrored,
                city_kit::WindowLook::DarkBedroomDrawersMirrored,
            ],
        ]],
    ),
];

/// The rooms with tall windows: a living room and a bedroom.
const TALL_ROOMS: &[&[&[city_kit::WindowLook]]] = &[
    &[
        &[
            city_kit::WindowLook::TallLitLivingShelves,
            city_kit::WindowLook::TallDarkLivingShelves,
        ],
        &[
            city_kit::WindowLook::TallLitLivingDoorway,
            city_kit::WindowLook::TallDarkLivingDoorway,
        ],
    ],
    &[
        &[
            city_kit::WindowLook::TallLitBedroomDrawers,
            city_kit::WindowLook::TallDarkBedroomDrawers,
        ],
        &[
            city_kit::WindowLook::TallLitBedroomBed,
            city_kit::WindowLook::TallDarkBedroomBed,
        ],
    ],
];

/// How likely a window shows its column's kind of room, by that kind. **The homes over each other are laid out
/// alike**, and the water pipes hold a kitchen and a bathroom over the one below; a living room and a bedroom
/// go by the tenant (inbox #2619 in merry-alpaca). What a tenant hangs before a window goes by the window
/// alone, and a machine by its column, as `CoolingMachines` deals them.
const STAYS: &[(Kind, f64)] = &[
    (Kind::Kitchen, 0.8),
    (Kind::Bathroom, 0.8),
    (Kind::LivingRoom, 0.5),
    (Kind::Bedroom, 0.5),
    (Kind::Covered, 0.0),
    (Kind::Cooled, cooling_machines::FLOORS),
];

/// A table of rooms made up, by kind.
type Table = Vec<(Kind, Vec<Room>)>;

/// The three tables, each made once: a city deals thousands of windows from them.
static PLAIN_ROOMS: LazyLock<Table> = LazyLock::new(|| table_of(ROOMS));
static MIRRORED_ROOMS: LazyLock<Table> = LazyLock::new(|| table_of(MIRRORED));
static TALL: LazyLock<Vec<Room>> = LazyLock::new(|| made(TALL_ROOMS));

/// Every room of a kind. **`mirrored` are the same rooms in the same order the other way round**, for the homes
/// on the other side of a house's stairs; a covered window and one with a machine have no side.
pub fn rooms(kind: Kind, mirrored: bool) -> &'static [Room] {
    let of_the_side = |table: &'static Table| {
        table
            .iter()
            .find(|(of, _)| *of == kind)
            .map(|(_, rooms)| rooms.as_slice())
    };
    mirrored
        .then(|| of_the_side(&MIRRORED_ROOMS))
        .flatten()
        .or_else(|| of_the_side(&PLAIN_ROOMS))
        .expect("every kind has its rooms")
}

/// The rooms of the same kind and the same way round as the one whose windows show `looks`, that one among
/// them; none where no room shows them.
pub fn of_the_kind_of(looks: &[Look]) -> &'static [Room] {
    PLAIN_ROOMS
        .iter()
        .chain(MIRRORED_ROOMS.iter())
        .map(|(_, rooms)| rooms.as_slice())
        .find(|rooms| {
            rooms.iter().any(|room| {
                room.looks().len() == looks.len() && room.looks()[0].dark() == looks[0].dark()
            })
        })
        .unwrap_or(&[])
}

/// The rooms with tall windows, which stand on upper floors alone.
pub fn tall_rooms() -> &'static [Room] {
    &TALL
}

/// The share of a column's windows, over each other, that show the column's kind of room, 0 to 1.
pub fn stays_in_its_column(kind: Kind) -> f64 {
    STAYS
        .iter()
        .find(|(of, _)| *of == kind)
        .expect("every kind says how strongly it stands in its column")
        .1
}

/// What a window shows: the picture with its lamp on, and the one with it off.
#[derive(Clone, Debug)]
pub struct Look {
    lit: city_kit::WindowLook,
    dark: city_kit::WindowLook,
}

impl Look {
    pub fn new(lit_look: city_kit::WindowLook, dark_look: city_kit::WindowLook) -> Self {
        Self {
            lit: lit_look,
            dark: dark_look,
        }
    }

    pub fn lit(&self) -> city_kit::WindowLook {
        self.lit
    }

    pub fn dark(&self) -> city_kit::WindowLook {
        self.dark
    }
}

/// One room, by its windows.
#[derive(Clone, Debug)]
pub struct Room {
    looks: Vec<Look>,
}

impl Room {
    pub fn new(looks_of_it: &[Look]) -> Self {
        Self {
            looks: looks_of_it.to_vec(),
        }
    }

    /// Its windows from the west, one a bay. Two of them show one room, so they stand beside each other in this
    /// order, and their light goes on and off together.
    pub fn looks(&self) -> &[Look] {
        &self.looks
    }
}

fn table_of(rows_by_kind: &[(Kind, &[&[&[city_kit::WindowLook]]])]) -> Table {
    rows_by_kind
        .iter()
        .map(|&(kind, rows)| (kind, made(rows)))
        .collect()
}

/// The rooms of a table's rows.
fn made(rows: &[&[&[city_kit::WindowLook]]]) -> Vec<Room> {
    rows.iter()
        .map(|row| {
            let looks: Vec<Look> = row.iter().map(|pair| Look::new(pair[0], pair[1])).collect();
            Room::new(&looks)
        })
        .collect()
}

#[cfg(test)]
mod tests;
