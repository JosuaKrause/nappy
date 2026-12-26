//! **The parts a house's front is put together from, one row a part** (`Part`): the picture each is drawn as,
//! where its ground point lies on it, how many bays it takes, which of its openings show light or fire, how
//! much of the wall beside it is bare, and where a sheet or a sign goes on it. The pictures are modelled, at
//! one scale for the whole city (`art/illustrated/house-fronts/`; `docs/GRAPHICS.md`, "The houses' fronts").
//!
//! **Data, with no scene and no choice**: the pictures are named and never loaded, and which part a house gets
//! is the house's. How bays and floors divide a front is `FrontGrid`'s, and the px here fit a bay and a floor
//! of `BAY` by `FLOOR`.
//!
//! **Every place on a part is measured from its ground point**: the west end of its first bay on the line of
//! its floor, or for the ledge the wall's head; x to the east and y down the screen, so what stands on the line
//! has a negative y. A sheet's and a sign's ground point is the sidewalk's line under its middle. The models'
//! own numbers lie beside the pictures (`places.json`), and the suite holds this table to them.
//!
//! **What the parts themselves settle about laying them is answered here**: what lies over the roof's ledge
//! (`Part::goes_over_the_ledge()`), where a thing at a house's side stands (`Part::at_the_end()`), what of a
//! picture a house shows (`Part::piece_on_a_house()`), and which windows stand behind a fire escape's landing
//! (`stands_behind_an_escape()`). **So is what shows a light**: with the power out a door and a shop are asked
//! for `dark`, and get the picture with their lamps off, or their own where there is no lamp in it; a window
//! has looks of its own for that (`WindowRooms`). In what order a house lays them is `HouseFront`'s, and what
//! it puts where `Building`'s.
//!
//! Replaces `src/city/city_kit.gd`.

use base::floats::{clampf, maxf, minf};
use base::palette::GRAFFITI_PAIRS;
use base::whole::posmod;
use base::{Rect, Vec2};

/// The doors of a house: three colors, the workshop's of steel and the burnt one.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Door {
    Green,
    Black,
    Blue,
    Steel,
    Burnt,
}

/// What a shop sells.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Goods {
    Bread,
    Grocer,
    Cafe,
    Pharmacy,
    Signs,
}

/// How a shop stands: open under its awning or under a board with lamps, shut behind its shutters, boarded up.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Trade {
    Awning,
    Board,
    Shut,
    Boarded,
}

/// What a window shows. **Which two are one room with its lamp on and off, and what kind of room it is, is
/// `WindowRooms`'**; a name says what of the room one sees, and `_MIRRORED` is the home across the stairs, the
/// same room the other way round, whose tenants have other curtains. The ones up to `BURNT_UNDER_THE_LEDGE`
/// have a second picture behind the bars of a ground floor but the boarded one, which is the same there
/// (`window()`); among them are the ones that stand so for what moves in them alone (`RoomMoves`): somebody
/// showering, curtains at an open sash, a television in the home with a floor lamp. The neighbor's sealed one
/// and the tall ones, which come last, from `TALL_LIT_LIVING_SHELVES` on, stand on upper floors alone. The two
/// under the ledge are for a burnt house's top floor, which on a house of one floor is the ground floor: their
/// soot is so low that it ends on the ledge, where the others' would stand on the roof behind it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum WindowLook {
    LitKitchenTable,
    DarkKitchenTable,
    LitKitchenTableMirrored,
    DarkKitchenTableMirrored,
    LitKitchenRefrigerator,
    DarkKitchenRefrigerator,
    LitKitchenRefrigeratorMirrored,
    DarkKitchenRefrigeratorMirrored,
    LitKitchenStove,
    DarkKitchenStove,
    LitKitchenStoveMirrored,
    DarkKitchenStoveMirrored,
    LitBathroomTowels,
    DarkBathroomTowels,
    LitBathroomTowelsMirrored,
    DarkBathroomTowelsMirrored,
    LitBathroomMirror,
    DarkBathroomMirror,
    LitBathroomMirrorMirrored,
    DarkBathroomMirrorMirrored,
    LitBathroomShower,
    DarkBathroomShower,
    LitBathroomShowerMirrored,
    DarkBathroomShowerMirrored,
    LitLivingShelves,
    DarkLivingShelves,
    LitLivingShelvesMirrored,
    DarkLivingShelvesMirrored,
    LitLivingDoorway,
    DarkLivingDoorway,
    LitLivingDoorwayMirrored,
    DarkLivingDoorwayMirrored,
    LitLivingLamp,
    DarkLivingLamp,
    LitLivingLampMirrored,
    DarkLivingLampMirrored,
    LitLivingBooks,
    DarkLivingBooks,
    LitLivingBooksMirrored,
    DarkLivingBooksMirrored,
    LitBedroomDrawers,
    DarkBedroomDrawers,
    LitBedroomDrawersMirrored,
    DarkBedroomDrawersMirrored,
    LitBedroomBed,
    DarkBedroomBed,
    LitBedroomBedMirrored,
    DarkBedroomBedMirrored,
    LitBlind,
    DarkBlind,
    LitCat,
    DarkCat,
    LitDrawn,
    DarkDrawn,
    LitFlowers,
    DarkFlowers,
    LitShutters,
    DarkShutters,
    LitCooler,
    DarkCooler,
    LitBathroomWashing,
    DarkBathroomWashing,
    LitBathroomWashingMirrored,
    DarkBathroomWashingMirrored,
    LitBedroomAiring,
    DarkBedroomAiring,
    LitBedroomAiringMirrored,
    DarkBedroomAiringMirrored,
    LitLivingShelvesFilm,
    DarkLivingShelvesFilm,
    LitLivingDoorwayFilm,
    DarkLivingDoorwayFilm,
    Boarded,
    Broken,
    Burnt,
    BurntUnderTheLedge,
    Sealed,
    TallLitLivingShelves,
    TallDarkLivingShelves,
    TallLitLivingDoorway,
    TallDarkLivingDoorway,
    TallLitBedroomDrawers,
    TallDarkBedroomDrawers,
    TallLitBedroomBed,
    TallDarkBedroomBed,
    TallBurnt,
    TallBurntUnderTheLedge,
}

/// The cage a ground floor's bars are round a cooling machine: a box of bars at the window's foot under flat
/// ones, a screen of mesh with a box of it at the foot in the west, and bars that belly out at the foot. The
/// box and the belly are in the iron of the house's other ground floor windows, the mesh in black. Each stands
/// out toward the street but not past the sides of the window's opening. Which a house has is
/// `CoolingMachines`'.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Cage {
    Box,
    Mesh,
    Belly,
}

/// A fire escape's pieces, over two bays: a landing with the flight down to the one below, and the lowest, with
/// its ladder drawn up, each bare or with a pot. Nothing goes on from the top landing to the roof (inbox
/// #2747).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Escape {
    Flight,
    FlightWithAPot,
    Lowest,
    LowestWithAPot,
}

/// What runs along a wall, a bay at a time: the stone at its foot, the band at a floor's line, the ledge at its
/// head, and the notched edge, a ledge with teeth on it that a public building has in the ledge's place. A
/// burnt house's band, ledge and notched edge are two pictures each, laid in turn.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Strip {
    Foot,
    Band,
    Ledge,
    Notched,
}

/// What is carved in the wall over a public building's portico: an ox's skull between garlands and wheels, an
/// eagle, a lion's head between two wreaths.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Relief {
    Ox,
    Eagle,
    Wreaths,
}

/// What of carved stone stands at a public building's ledge, over the line between two bays, and looks at the
/// street: a giant's head in a helmet, with its visor up or ribbed, which a pier goes up to; a lion's head. The
/// crouched eagle, which looks to a side, is `gargoyle()`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Ornament {
    HeadWithAVisor,
    HeadInRibs,
    Lion,
}

/// The notched edge along the rest of a roof: a tile of each side, a tile of the back, and the two tiles where
/// a side and the back meet.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum RoofEdge {
    West,
    East,
    Back,
    CornerWest,
    CornerEast,
}

/// The six sheets, in the order the run brings them; the last is the wanted notice with both faces crossed.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Sheet {
    Leader,
    Rules,
    Curfew,
    Uniform,
    Wanted,
    WantedCrossed,
}

/// What is sprayed on a wall: the three signs of the people who are against it.
///
/// Moved down from the old `GraffitiLook`, which chooses among them.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum GraffitiSign {
    Sprout,
    TwoBirds,
    ClosedEye,
}

/// What a sign is sprayed on: the bricks, a shut shop's shutter, a boarded up one's boards, or a sheet. A sign
/// over a sheet is two pictures, what it lies on beside the sheet and `PAPER` over it. No paint holds on
/// `GLASS`, an open shop's window, where a sheet hangs and only the small sprout goes on it (`small_sprout()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Ground {
    Wall,
    Shutter,
    Boards,
    Paper,
    Glass,
}

/// What runs along a wall of smooth stone, a bay at a time: the round course at its foot, and one of two lines
/// where the brick begins over it, a cornice or a balustrade.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum StoneStrip {
    RoundFoot,
    Cornice,
    Balustrade,
}

/// The ways into a public building that belong to the window over them: an arched door under a round gable that
/// is broken in its middle, a vase in the gap; a low portico that carries a frame round the window; an arch
/// under a woman's face, with a small balcony before the window.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Entrance {
    WithAVase,
    FramingTheWindow,
    UnderAFace,
}

/// The stone laid round a window: heavy blocks that reach into the wall, under a round or a pointed gable, or a
/// frame under a carved garland, which rises over its floor.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Surround {
    Round,
    Pointed,
    Garland,
}

/// What is carved in a bay without a window: two horns of plenty on a sunk panel, a winged figure in a ring.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BayRelief {
    HornsOfPlenty,
    WingedFigure,
}

/// The bay and the floor the parts are modelled for, in px.
pub const BAY: f64 = 64.0;

pub const FLOOR: f64 = 64.0;

/// The wall a house has beside its last whole bay where its width is odd: half a bay, blank. It is the first
/// half of the strips' pictures and of the bricks', and no part of its own.
pub const HALF_BAY: f64 = BAY * 0.5;

/// The wall a sheet needs: its own 20 px, and what keeps it off a sill on each side.
pub const WALL_FOR_A_SHEET: f64 = 22.0;

/// How far apart the middles of two sheets beside each other are at the least: as a crew pastes them, with a
/// little brick showing between.
pub const SHEETS_APART: f64 = 24.0;

/// The wall a sign needs: its own 30 px, as much as there is between two windows. Where there is more it may be
/// shifted along it (`GraffitiPlaces::MOST_SHIFT`).
pub const WALL_FOR_A_SIGN: f64 = 30.0;

/// The wall at a house's end that the rain pipe down it takes.
pub const BESIDE_A_PIPE: f64 = 9.0;

/// What the teeth at the back of a notched edge stand over the roof's last row. **A roof with that edge ends so
/// much earlier than another's over a sidewalk behind it**, so that its teeth end where the other roof would:
/// at 16 px, which is as far as a dog there stays recognizable (`tuning::ROOF_REACH_PX`). Over any other ground
/// it ends with its lot and the teeth alone stand past it, since between them one sees the ground, and none is
/// drawn under a building.
pub const NOTCHES_OVER_THE_ROOF: f64 = 8.0;

/// The atlas group its pictures are baked into.
pub const ATLAS_GROUP: &str = "house_fronts";

const FOLDER: &str = "illustrated/house-fronts/";

/// What the name of a picture with its lamps off ends with.
const DARK: &str = "_dark";

/// The ways a sheet is torn.
pub const TEARS: i64 = 3;

const DOORS: &[(Door, &str)] = &[
    (Door::Green, "green"),
    (Door::Black, "black"),
    (Door::Blue, "blue"),
    (Door::Steel, "steel"),
    (Door::Burnt, "burnt"),
];

const GOODS: &[(Goods, &str)] = &[
    (Goods::Bread, "bread"),
    (Goods::Grocer, "grocer"),
    (Goods::Cafe, "cafe"),
    (Goods::Pharmacy, "pharmacy"),
    (Goods::Signs, "signs"),
];

const TRADES: &[(Trade, &str)] = &[
    (Trade::Awning, ""),
    (Trade::Board, "_board"),
    (Trade::Shut, "_shut"),
    (Trade::Boarded, "_boarded"),
];

const WINDOWS: &[(WindowLook, &str)] = &[
    (WindowLook::LitKitchenTable, "lit_kitchen_table"),
    (WindowLook::DarkKitchenTable, "dark_kitchen_table"),
    (
        WindowLook::LitKitchenTableMirrored,
        "lit_kitchen_table_mirrored",
    ),
    (
        WindowLook::DarkKitchenTableMirrored,
        "dark_kitchen_table_mirrored",
    ),
    (
        WindowLook::LitKitchenRefrigerator,
        "lit_kitchen_refrigerator",
    ),
    (
        WindowLook::DarkKitchenRefrigerator,
        "dark_kitchen_refrigerator",
    ),
    (
        WindowLook::LitKitchenRefrigeratorMirrored,
        "lit_kitchen_refrigerator_mirrored",
    ),
    (
        WindowLook::DarkKitchenRefrigeratorMirrored,
        "dark_kitchen_refrigerator_mirrored",
    ),
    (WindowLook::LitKitchenStove, "lit_kitchen_stove"),
    (WindowLook::DarkKitchenStove, "dark_kitchen_stove"),
    (
        WindowLook::LitKitchenStoveMirrored,
        "lit_kitchen_stove_mirrored",
    ),
    (
        WindowLook::DarkKitchenStoveMirrored,
        "dark_kitchen_stove_mirrored",
    ),
    (WindowLook::LitBathroomTowels, "lit_bathroom_towels"),
    (WindowLook::DarkBathroomTowels, "dark_bathroom_towels"),
    (
        WindowLook::LitBathroomTowelsMirrored,
        "lit_bathroom_towels_mirrored",
    ),
    (
        WindowLook::DarkBathroomTowelsMirrored,
        "dark_bathroom_towels_mirrored",
    ),
    (WindowLook::LitBathroomMirror, "lit_bathroom_mirror"),
    (WindowLook::DarkBathroomMirror, "dark_bathroom_mirror"),
    (
        WindowLook::LitBathroomMirrorMirrored,
        "lit_bathroom_mirror_mirrored",
    ),
    (
        WindowLook::DarkBathroomMirrorMirrored,
        "dark_bathroom_mirror_mirrored",
    ),
    (WindowLook::LitBathroomShower, "lit_bathroom_shower"),
    (WindowLook::DarkBathroomShower, "dark_bathroom_shower"),
    (
        WindowLook::LitBathroomShowerMirrored,
        "lit_bathroom_shower_mirrored",
    ),
    (
        WindowLook::DarkBathroomShowerMirrored,
        "dark_bathroom_shower_mirrored",
    ),
    (WindowLook::LitLivingShelves, "lit_living_shelves"),
    (WindowLook::DarkLivingShelves, "dark_living_shelves"),
    (
        WindowLook::LitLivingShelvesMirrored,
        "lit_living_shelves_mirrored",
    ),
    (
        WindowLook::DarkLivingShelvesMirrored,
        "dark_living_shelves_mirrored",
    ),
    (WindowLook::LitLivingDoorway, "lit_living_doorway"),
    (WindowLook::DarkLivingDoorway, "dark_living_doorway"),
    (
        WindowLook::LitLivingDoorwayMirrored,
        "lit_living_doorway_mirrored",
    ),
    (
        WindowLook::DarkLivingDoorwayMirrored,
        "dark_living_doorway_mirrored",
    ),
    (WindowLook::LitLivingLamp, "lit_living_lamp"),
    (WindowLook::DarkLivingLamp, "dark_living_lamp"),
    (
        WindowLook::LitLivingLampMirrored,
        "lit_living_lamp_mirrored",
    ),
    (
        WindowLook::DarkLivingLampMirrored,
        "dark_living_lamp_mirrored",
    ),
    (WindowLook::LitLivingBooks, "lit_living_books"),
    (WindowLook::DarkLivingBooks, "dark_living_books"),
    (
        WindowLook::LitLivingBooksMirrored,
        "lit_living_books_mirrored",
    ),
    (
        WindowLook::DarkLivingBooksMirrored,
        "dark_living_books_mirrored",
    ),
    (WindowLook::LitBedroomDrawers, "lit_bedroom_drawers"),
    (WindowLook::DarkBedroomDrawers, "dark_bedroom_drawers"),
    (
        WindowLook::LitBedroomDrawersMirrored,
        "lit_bedroom_drawers_mirrored",
    ),
    (
        WindowLook::DarkBedroomDrawersMirrored,
        "dark_bedroom_drawers_mirrored",
    ),
    (WindowLook::LitBedroomBed, "lit_bedroom_bed"),
    (WindowLook::DarkBedroomBed, "dark_bedroom_bed"),
    (
        WindowLook::LitBedroomBedMirrored,
        "lit_bedroom_bed_mirrored",
    ),
    (
        WindowLook::DarkBedroomBedMirrored,
        "dark_bedroom_bed_mirrored",
    ),
    (WindowLook::LitBlind, "lit_blind"),
    (WindowLook::DarkBlind, "dark_blind"),
    (WindowLook::LitCat, "lit_cat"),
    (WindowLook::DarkCat, "dark_cat"),
    (WindowLook::LitDrawn, "lit_drawn"),
    (WindowLook::DarkDrawn, "dark_drawn"),
    (WindowLook::LitFlowers, "lit_flowers"),
    (WindowLook::DarkFlowers, "dark_flowers"),
    (WindowLook::LitShutters, "lit_shutters"),
    (WindowLook::DarkShutters, "dark_shutters"),
    (WindowLook::LitCooler, "lit_cooler"),
    (WindowLook::DarkCooler, "dark_cooler"),
    (WindowLook::Boarded, "boarded"),
    (WindowLook::Broken, "broken"),
    (WindowLook::Burnt, "burnt"),
    (WindowLook::BurntUnderTheLedge, "burnt_top"),
    (WindowLook::Sealed, "sealed"),
    (WindowLook::TallLitLivingShelves, "tall_lit_living_shelves"),
    (
        WindowLook::TallDarkLivingShelves,
        "tall_dark_living_shelves",
    ),
    (WindowLook::TallLitLivingDoorway, "tall_lit_living_doorway"),
    (
        WindowLook::TallDarkLivingDoorway,
        "tall_dark_living_doorway",
    ),
    (
        WindowLook::TallLitBedroomDrawers,
        "tall_lit_bedroom_drawers",
    ),
    (
        WindowLook::TallDarkBedroomDrawers,
        "tall_dark_bedroom_drawers",
    ),
    (WindowLook::TallLitBedroomBed, "tall_lit_bedroom_bed"),
    (WindowLook::TallDarkBedroomBed, "tall_dark_bedroom_bed"),
    (WindowLook::TallBurnt, "tall_burnt"),
    (WindowLook::TallBurntUnderTheLedge, "tall_burnt_top"),
    (WindowLook::LitBathroomWashing, "lit_bathroom_washing"),
    (WindowLook::DarkBathroomWashing, "dark_bathroom_washing"),
    (
        WindowLook::LitBathroomWashingMirrored,
        "lit_bathroom_washing_mirrored",
    ),
    (
        WindowLook::DarkBathroomWashingMirrored,
        "dark_bathroom_washing_mirrored",
    ),
    (WindowLook::LitBedroomAiring, "lit_bedroom_airing"),
    (WindowLook::DarkBedroomAiring, "dark_bedroom_airing"),
    (
        WindowLook::LitBedroomAiringMirrored,
        "lit_bedroom_airing_mirrored",
    ),
    (
        WindowLook::DarkBedroomAiringMirrored,
        "dark_bedroom_airing_mirrored",
    ),
    (WindowLook::LitLivingShelvesFilm, "lit_living_shelves_film"),
    (
        WindowLook::DarkLivingShelvesFilm,
        "dark_living_shelves_film",
    ),
    (WindowLook::LitLivingDoorwayFilm, "lit_living_doorway_film"),
    (
        WindowLook::DarkLivingDoorwayFilm,
        "dark_living_doorway_film",
    ),
];

/// The windows with a box of flowers on the sill outside.
const WITH_A_BOX: &[WindowLook] = &[
    WindowLook::LitKitchenTableMirrored,
    WindowLook::DarkKitchenTableMirrored,
    WindowLook::LitKitchenRefrigerator,
    WindowLook::DarkKitchenRefrigerator,
    WindowLook::LitKitchenStoveMirrored,
    WindowLook::DarkKitchenStoveMirrored,
    WindowLook::LitLivingLampMirrored,
    WindowLook::DarkLivingLampMirrored,
    WindowLook::LitLivingBooksMirrored,
    WindowLook::DarkLivingBooksMirrored,
    WindowLook::LitBedroomDrawersMirrored,
    WindowLook::DarkBedroomDrawersMirrored,
    WindowLook::LitFlowers,
    WindowLook::DarkFlowers,
    WindowLook::LitBedroomAiringMirrored,
    WindowLook::DarkBedroomAiringMirrored,
];

const CAGES: &[(Cage, &str)] = &[
    (Cage::Box, "box"),
    (Cage::Mesh, "mesh"),
    (Cage::Belly, "belly"),
];

const STRIPS: &[(Strip, &str)] = &[
    (Strip::Foot, "plinth"),
    (Strip::Band, "course"),
    (Strip::Ledge, "cornice"),
    (Strip::Notched, "notched"),
];

const STRIP_FEET: &[(Strip, f64)] = &[
    (Strip::Foot, 12.0),
    (Strip::Band, 68.0),
    (Strip::Ledge, 12.0),
    (Strip::Notched, 24.0),
];

const RELIEFS: &[(Relief, &str)] = &[
    (Relief::Ox, "ox"),
    (Relief::Eagle, "eagle"),
    (Relief::Wreaths, "wreaths"),
];

const ORNAMENTS: &[(Ornament, &str)] = &[
    (Ornament::HeadWithAVisor, "head_visor"),
    (Ornament::HeadInRibs, "head_ribbed"),
    (Ornament::Lion, "lion"),
];

const ROOF_EDGES: &[(RoofEdge, &str)] = &[
    (RoofEdge::West, "side_west"),
    (RoofEdge::East, "side_east"),
    (RoofEdge::Back, "back"),
    (RoofEdge::CornerWest, "corner_west"),
    (RoofEdge::CornerEast, "corner_east"),
];

const ROOF_EDGE_FEET: &[(RoofEdge, Vec2)] = &[
    (RoofEdge::West, Vec2::new(0.0, 32.0)),
    (RoofEdge::East, Vec2::new(0.0, 32.0)),
    (RoofEdge::Back, Vec2::new(0.0, 8.0)),
    (RoofEdge::CornerWest, Vec2::new(0.0, 8.0)),
    (RoofEdge::CornerEast, Vec2::new(0.0, 8.0)),
];

const ORNAMENT_FEET: &[(Ornament, Vec2)] = &[
    (Ornament::HeadWithAVisor, Vec2::new(16.0, 40.0)),
    (Ornament::HeadInRibs, Vec2::new(16.0, 40.0)),
    (Ornament::Lion, Vec2::new(12.0, 18.0)),
];

const SHEETS: &[(Sheet, &str)] = &[
    (Sheet::Leader, "leader"),
    (Sheet::Rules, "rules"),
    (Sheet::Curfew, "curfew"),
    (Sheet::Uniform, "uniform"),
    (Sheet::Wanted, "wanted"),
    (Sheet::WantedCrossed, "wanted_crossed"),
];

const SIGNS: &[(GraffitiSign, &str)] = &[
    (GraffitiSign::Sprout, "sprout"),
    (GraffitiSign::TwoBirds, "two_birds"),
    (GraffitiSign::ClosedEye, "closed_eye"),
];

const GROUNDS: &[(Ground, &str)] = &[
    (Ground::Wall, "wall"),
    (Ground::Shutter, "shutter"),
    (Ground::Boards, "boards"),
    (Ground::Paper, "paper"),
];

const STONE_STRIPS: &[(StoneStrip, &str)] = &[
    (StoneStrip::RoundFoot, "base"),
    (StoneStrip::Cornice, "stone_ledge"),
    (StoneStrip::Balustrade, "balustrade"),
];

const STONE_STRIP_FEET: &[(StoneStrip, f64)] = &[
    (StoneStrip::RoundFoot, 12.0),
    (StoneStrip::Cornice, 74.0),
    (StoneStrip::Balustrade, 80.0),
];

const ENTRANCES: &[(Entrance, &str)] = &[
    (Entrance::WithAVase, "vase"),
    (Entrance::FramingTheWindow, "framed"),
    (Entrance::UnderAFace, "face"),
];

const ENTRANCE_FEET: &[(Entrance, f64)] = &[
    (Entrance::WithAVase, 104.0),
    (Entrance::FramingTheWindow, 130.0),
    (Entrance::UnderAFace, 88.0),
];

const ENTRANCE_DOORS: &[(Entrance, Rect)] = &[
    (Entrance::WithAVase, Rect::new(48.0, -53.0, 32.0, 53.0)),
    (
        Entrance::FramingTheWindow,
        Rect::new(47.0, -51.0, 34.0, 51.0),
    ),
    (Entrance::UnderAFace, Rect::new(46.0, -46.0, 36.0, 46.0)),
];

const SURROUNDS: &[(Surround, &str)] = &[
    (Surround::Round, "round"),
    (Surround::Pointed, "pointed"),
    (Surround::Garland, "garland"),
];

const BAY_RELIEFS: &[(BayRelief, &str)] = &[
    (BayRelief::HornsOfPlenty, "horns"),
    (BayRelief::WingedFigure, "roundel"),
];

/// The opening of a house's door, hers too, and of a window, a tall one and a shop's door and window.
const DOORWAY: Rect = Rect::new(16.0, -54.0, 32.0, 54.0);

const SASHES: Rect = Rect::new(19.0, -53.0, 26.0, 33.0);

const TALL_SASHES: Rect = Rect::new(19.0, -55.0, 26.0, 44.0);

const SHOP_DOOR: Rect = Rect::new(7.0, -54.0, 32.0, 53.0);

const SHOP_WINDOW: Rect = Rect::new(47.0, -54.0, 74.0, 44.0);

/// What is open between a portico's two columns.
const PORCH: Rect = Rect::new(40.0, -55.0, 48.0, 35.0);

/// How high over the sidewalk the top of the ledge of a house of one floor is, in px, where the soot on its
/// face ends: over it lies the roof, which no soot of the wall reaches.
const LEDGE_TOP: f64 = FLOOR + 7.0;

/// A house's door, in a bay of its own, `dark` with the power out. The burnt one has no light, and the soot of
/// a floor above it, which on a house of one floor, `under_the_ledge`, ends on the ledge (`LEDGE_TOP`).
///
/// Where a caller has none of its own: `dark` is `false`, `under_the_ledge` is `false`.
pub fn door(which: Door, dark: bool, under_the_ledge: bool) -> Part {
    let foot = if which == Door::Burnt {
        Vec2::new(0.0, 90.0)
    } else {
        Vec2::new(0.0, 84.0)
    };
    let end = if dark && which != Door::Burnt {
        DARK
    } else {
        ""
    };
    let made = part(&format!("door_{}{end}", of(DOORS, which)), foot, 1)
        .with_openings(&[DOORWAY])
        .with_bare_wall(10.0, 3.0);
    if under_the_ledge && which == Door::Burnt {
        made.up_to(LEDGE_TOP)
    } else {
        made
    }
}

/// A house's door boarded up from its sill to right under the glass over it, where nobody lives any more: no
/// light, and a sheet hangs on its boards, as high as on the wall.
pub fn boarded_door(which: Door) -> Part {
    debug_assert!(which != Door::Burnt, "a burnt door has boards of its own");
    part(
        &format!("door_{}_boarded", of(DOORS, which)),
        Vec2::new(0.0, 84.0),
        1,
    )
    .with_bare_wall(10.0, 3.0)
    .with_places(&[Vec2::new(32.0, 0.0)], Vec2::INF)
}

/// The portico of a public building, over two bays. It rises 17 px over its floor, and the soot over the burnt
/// one 36, so on the floor above no window stands in its two bays. A public building of one floor has one too,
/// `under_the_ledge`: burnt it has no soot over it there, where the ledge and the roof are and no wall. There
/// is no light in any of them.
///
/// Where a caller has none of its own: `burnt` is `false`, `under_the_ledge` is `false`.
pub fn portico(burnt: bool, under_the_ledge: bool) -> Part {
    let sooty = burnt && !under_the_ledge;
    let end = if !burnt {
        ""
    } else if sooty {
        "_burnt"
    } else {
        "_burnt_top"
    };
    part(
        &format!("portico{end}"),
        Vec2::new(-8.0, if sooty { 120.0 } else { 92.0 }),
        2,
    )
    .with_openings(&[PORCH])
    .with_bare_wall(19.0, 19.0)
}

/// A shop, over two bays. Two sheets hang before an open one's window, 6 px lower, on its glass; a closed one
/// takes four, on its door and side by side over its window. A sign goes at the window's western place, over
/// the same tile of sidewalk whether the shop is open or closed. The shade at its wall's foot runs 8 px past
/// its bays on each side, over the next parts' wall, and is cut at the house's end
/// (`Part::piece_on_a_house()`). An open one is `dark` with the power out; a closed one has no light.
///
/// Where a caller has none of its own: `dark` is `false`.
pub fn shop(goods: Goods, trade: Trade, dark: bool) -> Part {
    let end = if dark && matches!(trade, Trade::Awning | Trade::Board) {
        DARK
    } else {
        ""
    };
    let made = part(
        &format!("shop_{}{}{end}", of(GOODS, goods), of(TRADES, trade)),
        Vec2::new(8.0, 80.0),
        2,
    );
    let on_the_shut_front = [
        Vec2::new(23.0, 0.0),
        Vec2::new(62.0, 0.0),
        Vec2::new(86.0, 0.0),
        Vec2::new(110.0, 0.0),
    ];
    match trade {
        Trade::Shut | Trade::Boarded => made.with_places(&on_the_shut_front, on_the_shut_front[1]),
        Trade::Awning | Trade::Board => made.with_openings(&[SHOP_DOOR, SHOP_WINDOW]).with_places(
            &[Vec2::new(58.0, 6.0), Vec2::new(110.0, 6.0)],
            Vec2::new(58.0, 6.0),
        ),
    }
}

/// A shop after a fire, one picture whatever it sold, with the soot of a floor above it, which on a house of
/// one floor, `under_the_ledge`, ends on the ledge (`LEDGE_TOP`).
///
/// Where a caller has none of its own: `under_the_ledge` is `false`.
pub fn burnt_shop(under_the_ledge: bool) -> Part {
    let made = part("shop_burnt", Vec2::new(8.0, 96.0), 2).with_openings(&[SHOP_DOOR, SHOP_WINDOW]);
    if under_the_ledge {
        made.up_to(LEDGE_TOP)
    } else {
        made
    }
}

/// A window, on a ground floor behind its bars (`has_bars()`), on any other without. One with a cooling machine
/// has its house's `cage` for bars there, and every other look is the same for each cage. **A boarded one is
/// the same on every floor**: its boards are nailed on from outside, before a ground floor's bars, so that a
/// sheet hangs on boards there and never on iron.
///
/// Where a caller has none of its own: `cage` is `Cage::Box`.
pub fn window(look: WindowLook, on_the_ground_floor: bool, cage: Cage) -> Part {
    debug_assert!(
        !on_the_ground_floor || has_bars(look) || look == WindowLook::Boarded,
        "no ground floor has such a window"
    );
    let bars = if has_a_machine(look) {
        format!("_{}", of(CAGES, cage))
    } else if has_bars(look) {
        "_bars".to_owned()
    } else {
        String::new()
    };
    let suffix = if on_the_ground_floor {
        bars
    } else {
        String::new()
    };
    let name = format!("window_{}{suffix}", of(WINDOWS, look));
    let burnt = matches!(
        look,
        WindowLook::Burnt
            | WindowLook::BurntUnderTheLedge
            | WindowLook::TallBurnt
            | WindowLook::TallBurntUnderTheLedge
    );
    let mut made = part(&name, Vec2::new(0.0, if burnt { 90.0 } else { 66.0 }), 1)
        .with_openings(&[if is_tall(look) { TALL_SASHES } else { SASHES }])
        .with_bare_wall(15.0, 15.0)
        .with_horns(Vec2::new(HALF_BAY, -33.0));
    if look == WindowLook::Boarded {
        made = made
            .with_bare_wall(14.0, 14.0)
            .with_places(&[Vec2::new(HALF_BAY, 0.0)], Vec2::INF);
    }
    if burnt { made } else { made.behind_the_ledge() }
}

/// Whether a window shows the bars of a ground floor: every one that stands there but a boarded one, whose
/// boards hide them.
pub fn has_bars(look: WindowLook) -> bool {
    look <= WindowLook::BurntUnderTheLedge && look != WindowLook::Boarded
}

/// Whether a cooling machine stands in a window.
pub fn has_a_machine(look: WindowLook) -> bool {
    matches!(look, WindowLook::DarkCooler | WindowLook::LitCooler)
}

/// Whether a window may stand in the two bays of a fire escape, on a floor with a landing. The landing hangs
/// right under the sill, so nothing stands out over it in the way of who steps out: no cooling machine and no
/// flowers; and no tall window, whose sill is 9 px lower.
pub fn stands_behind_an_escape(look: WindowLook) -> bool {
    !is_tall(look) && !has_a_machine(look) && !WITH_A_BOX.contains(&look)
}

/// A fire escape's piece. A flight is drawn after the landing it goes down to.
pub fn escape(which: Escape) -> Part {
    match which {
        Escape::Flight => part("escape_a", Vec2::new(-8.0, 44.0), 2),
        Escape::FlightWithAPot => part("escape_b", Vec2::new(-8.0, 44.0), 2),
        Escape::Lowest => part("escape_landing_a", Vec2::new(0.0, 68.0), 2),
        Escape::LowestWithAPot => part("escape_landing_b", Vec2::new(0.0, 68.0), 2),
    }
}

/// Whether a window of an upper floor leaves the wall under its sill free, down to the line of its floor. **A
/// tall one does not**: its balcony and sill come down to 4 px over that line, where a machine through the wall
/// (`wall_machine()`), the small horns of plenty (`small_relief()`) and the balustrade's rail (`stone_strip()`)
/// are. None of the three goes under one. A cornice is clear of it.
pub fn leaves_the_wall_under_it(look: WindowLook) -> bool {
    !is_tall(look)
}

/// A cooling machine that goes through the wall right under the window `window_over`, its ground point the
/// window's, or `None` where that window does not leave it the wall (`leaves_the_wall_under_it()`). It stands
/// on an upper floor alone, since on the ground floor the stone at the wall's foot is there, and in no bay of a
/// fire escape, whose landing is there. On the first floor over the ground one, `within_reach` of the street,
/// it has a grille. On a house that burns or is burnt it is the `burnt` one, blackened, its grille rusty.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn wall_machine(window_over: WindowLook, within_reach: bool, burnt: bool) -> Option<Part> {
    if !leaves_the_wall_under_it(window_over) {
        return None;
    }
    let caged = if within_reach { "_caged" } else { "" };
    let name = format!("wall_cooler{caged}{}", sooted(burnt));
    Some(part(&name, Vec2::new(-16.0, 16.0), 1).behind_the_ledge())
}

/// The bricks of a wall, near white, to be multiplied by a house's color: a pattern of four bays by three
/// floors that meets itself on every side.
pub fn bricks() -> Part {
    part("bricks", Vec2::new(0.0, 3.0 * FLOOR), 4).behind_the_ledge()
}

/// A strip of stone in the bay number `bay` of a house, which a burnt house's pictures take turns by.
///
/// Where a caller has none of its own: `burnt` is `false`, `bay` is `0`.
pub fn strip(which: Strip, burnt: bool, bay: i64) -> Part {
    let end = if !burnt {
        ""
    } else if which == Strip::Foot {
        "_burnt"
    } else if posmod(bay, 2) == 0 {
        "_burnt_a"
    } else {
        "_burnt_b"
    };
    part(
        &format!("{}{end}", of(STRIPS, which)),
        Vec2::new(0.0, of(STRIP_FEET, which)),
        1,
    )
    .behind_the_ledge()
}

/// A floor's length of the rain pipe down a house's side: the one that ends on the sidewalk, or one of an upper
/// floor. Its middle is 8 px east of its ground point, and 4 px inside the house at either end
/// (`Part::at_the_end()`).
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn pipe(on_the_ground_floor: bool, burnt: bool) -> Part {
    let name = if on_the_ground_floor {
        "pipe"
    } else {
        "pipe_on"
    };
    part(
        &format!("{name}{}", sooted(burnt)),
        Vec2::new(0.0, FLOOR),
        1,
    )
    .with_ends(-4.0, -12.0)
    .behind_the_ledge()
}

/// The dark line of 1 px down a house's side, a floor of it, the same at both ends (`Part::at_the_end()`) and
/// on a burnt house. Two houses side by side each have theirs.
pub fn edge() -> Part {
    part("edge", Vec2::new(0.0, FLOOR), 0)
        .with_ends(0.0, -1.0)
        .behind_the_ledge()
}

/// A floor of smooth stone in large blocks over four bays, laid on the bricks of the lowest floor, seldom of
/// the lowest two, and then only where there are three. Each floor and every four bays of it meet the next.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn smooth_stone(burnt: bool) -> Part {
    part(
        &format!("stone_wall{}", sooted(burnt)),
        Vec2::new(0.0, FLOOR),
        4,
    )
    .behind_the_ledge()
}

/// A strip of the smooth stone. **The two lines where the brick begins are laid at the stone's uppermost
/// floor**, in the place of the band there: they run over the line of the floor above, and end under its
/// windows' sills; the balustrade only where each `leaves_the_wall_under_it()`.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn stone_strip(which: StoneStrip, burnt: bool) -> Part {
    let name = format!("{}{}", of(STONE_STRIPS, which), sooted(burnt));
    part(&name, Vec2::new(0.0, of(STONE_STRIP_FEET, which)), 1).behind_the_ledge()
}

/// The stones of a house's corner, a floor of them at one end of it (`Part::at_the_end()`), over 15 px of the
/// wall. A house has them or a rain pipe at an end, not both.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn corner_stones(east: bool, burnt: bool) -> Part {
    let side = if east { "east" } else { "west" };
    part(
        &format!("quoins_{side}{}", sooted(burnt)),
        Vec2::new(0.0, FLOOR),
        0,
    )
    .with_ends(0.0, -16.0)
    .behind_the_ledge()
}

/// Whether a part leaves the wall that corner stones take, in a house's first bay or its last whole one.
pub fn stands_beside_corner_stones(part: &Part) -> bool {
    minf(part.bare_west(), part.bare_east()) >= 15.0
}

/// A way into a public building of two floors or more, over the portico's two bays and in its place. **The
/// window over it stands on its middle** (`Part::window_place()`), any that `stands_in_a_surround()`, so the
/// wall over it is not bare. The one under a face wants a `surround()` round that window too, laid between the
/// two. No lamp is in them.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn entrance(which: Entrance, burnt: bool) -> Part {
    let name = format!("entrance_{}{}", of(ENTRANCES, which), sooted(burnt));
    part(&name, Vec2::new(-8.0, of(ENTRANCE_FEET, which)), 2)
        .with_openings(&[of(ENTRANCE_DOORS, which)])
        .with_bare_wall(18.0, 18.0)
        .with_a_window(Vec2::new(HALF_BAY, -FLOOR))
}

/// The stone round a window, laid right after the window, whose own lintel and sill it covers. The heavy blocks
/// stand before brick or stone on any floor; **the garland rises 4 px over its floor's line**, so it is for a
/// floor with smooth stone over it, where no band runs. Beside one there is no wall for a sheet.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn surround(which: Surround, burnt: bool) -> Part {
    let bare = if which == Surround::Garland { 9.0 } else { 6.0 };
    let name = format!("surround_{}{}", of(SURROUNDS, which), sooted(burnt));
    let made = part(&name, Vec2::new(0.0, 80.0), 1).with_bare_wall(bare, bare);
    if burnt { made } else { made.behind_the_ledge() }
}

/// Whether a window may stand in a surround or over an entrance: nothing of it stands beside its opening or out
/// before its sill, no flowers, machine or planks, and it is no tall one and not the neighbor's. Closed
/// shutters lie in it.
pub fn stands_in_a_surround(look: WindowLook) -> bool {
    !is_tall(look)
        && !has_a_machine(look)
        && !WITH_A_BOX.contains(&look)
        && !matches!(look, WindowLook::Boarded | WindowLook::Sealed)
}

/// A relief in a window's place, on brick or on smooth stone. The winged figure stands on any floor, **the
/// horns of plenty only over a window**, with one in their bay on the floor under them, and so never over a way
/// in.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn bay_relief(which: BayRelief, burnt: bool) -> Part {
    let bare = if which == BayRelief::HornsOfPlenty {
        8.0
    } else {
        10.0
    };
    let name = format!("relief_{}{}", of(BAY_RELIEFS, which), sooted(burnt));
    part(&name, Vec2::new(0.0, 60.0), 1)
        .with_bare_wall(bare, bare)
        .behind_the_ledge()
}

/// The same relief at the size it has on a real house, 22 px wide, its ground point under its middle, as a
/// sheet's is. **The winged figure stands on the line between two windows**, as high up as they are, where
/// there is `WALL_FOR_A_SIGN` and in the place of a sheet, on brick or smooth stone and on any floor; never on
/// a line with a `pier()`. **The horns of plenty stand over a window** (`Part::horns_place()`) with one over it
/// that `leaves_the_wall_under_it()`, on smooth stone that runs on there or on the brick over the band; not
/// under the stone's uppermost line, whose cornice or balustrade is there, and with no surround round the
/// window and no `wall_machine()` there. A house has small ones or a big one, not both.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn small_relief(which: BayRelief, burnt: bool) -> Part {
    let foot = if which == BayRelief::HornsOfPlenty {
        50.0
    } else {
        54.0
    };
    let name = format!("relief_{}_small{}", of(BAY_RELIEFS, which), sooted(burnt));
    part(&name, Vec2::new(16.0, foot), 0).behind_the_ledge()
}

/// The relief that fills the wall over a portico, on the first floor over it and in its two bays, where no
/// window stands, straight on the bricks. It is laid before the portico, whose gable covers the middle of its
/// foot.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn over_the_portico(which: Relief, burnt: bool) -> Part {
    let name = format!("over_portico_{}{}", of(RELIEFS, which), sooted(burnt));
    part(&name, Vec2::new(-8.0, 62.0), 2).behind_the_ledge()
}

/// What stands at the ledge. **Its ground point is on the wall's head, on the line between two bays**, and it
/// stands out over the ledge and up before the roof. On a house of one floor it ends over the height a sheet
/// hangs at.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn on_the_ledge(which: Ornament, burnt: bool) -> Part {
    let name = format!("{}{}", of(ORNAMENTS, which), sooted(burnt));
    part(&name, of(ORNAMENT_FEET, which), 0)
}

/// The eagle crouched on its base at the ledge, `along` px from the west end of a building `building_width` px
/// wide, its ground point as `on_the_ledge()` has it. **It looks outward, away from the building's middle**: to
/// the west on the west half, to the east on the east half (inbox #2631: "consistently facing outward"), one
/// that stands alone too. Only right on the middle there is no outward, and it looks to the west, as the eagle
/// over the portico does.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn gargoyle(along: f64, building_width: f64, burnt: bool) -> Part {
    let way = if along > building_width * 0.5 {
        "east"
    } else {
        "west"
    };
    part(
        &format!("gargoyle_{way}{}", sooted(burnt)),
        Vec2::new(20.0, 42.0),
        0,
    )
}

/// A floor's length of the pier under a head, on the line between two bays: the lowest, which ends on a bracket
/// over the ground floor, so that a sheet has its wall there, or one of a floor over it. A house of one floor
/// has none.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn pier(is_the_lowest: bool, burnt: bool) -> Part {
    let name = if is_the_lowest { "pier_foot" } else { "pier" };
    part(
        &format!("{name}{}", sooted(burnt)),
        Vec2::new(16.0, FLOOR),
        0,
    )
    .behind_the_ledge()
}

/// The notched edge round a roof whose front has `Strip::Notched`, a tile at a time, laid before the front. **A
/// side's ground point is the south-west corner of its tile, that of the back and of a corner is on the roof's
/// last row** at the west end of its tile. The back's teeth stand `NOTCHES_OVER_THE_ROOF` over that row, and
/// between them one sees what is behind the house. A corner lies in the place of the back's first and last tile
/// and of a side's end: it reaches 24 px under the roof's last row, and a side is laid from the wall's head up
/// to there. The teeth stand every half tile, so half a side's tile, its south one, ends on a whole tooth. The
/// shade each throws on the roof falls to the south-west.
///
/// Where a caller has none of its own: `burnt` is `false`.
pub fn round_the_roof(which: RoofEdge, burnt: bool) -> Part {
    let name = format!("notched_{}{}", of(ROOF_EDGES, which), sooted(burnt));
    part(&name, of(ROOF_EDGE_FEET, which), 0)
}

/// The door of her house, in the light of her steps and gardens: shut or open, sealed after the raid or not,
/// and `dark` with the power out.
///
/// Where a caller has none of its own: `dark` is `false`.
pub fn her_door(open: bool, sealed: bool, dark: bool) -> Part {
    let state = if open && sealed {
        "sealed_open"
    } else if open {
        "open"
    } else if sealed {
        "sealed"
    } else {
        "shut"
    };
    let end = if dark { DARK } else { "" };
    part(&format!("her_door_{state}{end}"), Vec2::new(0.0, 84.0), 1)
        .with_openings(&[DOORWAY])
        .with_bare_wall(10.0, 3.0)
}

/// The front garden on one side of her steps, two bays wide, with the foot of the house behind it and its gate.
/// Its ground point is on the edge of the sidewalk, 64 px before the wall's foot. The steps between the two are
/// the ground's (`GroundPaving`).
pub fn her_garden(east: bool) -> Part {
    let side = if east { "east" } else { "west" };
    part(
        &format!("her_garden_{side}"),
        Vec2::new(if east { 0.0 } else { 4.0 }, 116.0),
        2,
    )
}

/// The shadow of both gardens on the sidewalk, white, to be tinted as every long shadow is. It is laid from the
/// western garden's ground point, under everything that stands there, and has a gap where her steps lie.
pub fn her_gardens_shadow() -> Part {
    part("her_gardens_shadow", Vec2::new(12.0, 44.0), 5)
}

/// A whole sheet. Its ground point is the sidewalk's line under its middle.
pub fn sheet(which: Sheet) -> Part {
    part(
        &format!("poster_{}", of(SHEETS, which)),
        Vec2::new(16.0, 54.0),
        0,
    )
}

/// The same sheet torn one of `TEARS` ways.
pub fn torn_sheet(which: Sheet, tear: i64) -> Part {
    let tear = ["a", "b", "c"][posmod(tear, TEARS) as usize];
    part(
        &format!("poster_{}_torn_{tear}", of(SHEETS, which)),
        Vec2::new(16.0, 54.0),
        0,
    )
}

/// A sign of the resistance in one of the pairs of `palette::GRAFFITI_PAIRS`, as paint on what it is sprayed
/// on.
pub fn sprayed(which: &GraffitiSign, pair: i64, on: Ground) -> Part {
    debug_assert!(on != Ground::Glass, "no paint holds on glass");
    let sign = SIGNS
        .iter()
        .find(|(of, _)| of == which)
        .expect("every sign has its word")
        .1;
    let name = format!("sign_{sign}_{}_{}", pair_of(pair), of(GROUNDS, on));
    part(&name, Vec2::new(16.0, 54.0), 0)
}

/// The small sprout, which stays on the sheet: the one sign over a sheet on an open shop's glass.
pub fn small_sprout(pair: i64) -> Part {
    let name = format!("sign_small_sprout_{}_paper", pair_of(pair));
    part(&name, Vec2::new(11.0, 45.0), 0)
}

/// One part's row: values set once and read through their methods.
#[derive(Clone, Debug)]
pub struct Part {
    /// Starts as `""`.
    picture: String,
    /// Starts as `Vec2::ZERO`.
    ground_point: Vec2,
    /// Starts as `1`.
    bays: i64,
    openings: Vec<Rect>,
    /// Starts as `0.0`.
    bare_west: f64,
    /// Starts as `0.0`.
    bare_east: f64,
    sheets: Vec<Vec2>,
    /// Starts as `Vec2::INF`.
    sign: Vec2,
    /// Starts as `Vec2::INF`.
    window: Vec2,
    /// Starts as `Vec2::INF`.
    horns: Vec2,
    /// Starts as `true`.
    over_the_ledge: bool,
    /// Starts as `0.0`.
    from_the_west_end: f64,
    /// Starts as `0.0`.
    from_the_east_end: f64,
    /// Starts as `INF`.
    shows_up_to: f64,
}

impl Part {
    /// Where a caller has none of its own: `bays_wide` is `1`.
    pub fn new(name: String, ground_at: Vec2, bays_wide: i64) -> Self {
        Self {
            picture: name,
            ground_point: ground_at,
            bays: bays_wide,
            openings: Vec::new(),
            bare_west: 0.0,
            bare_east: 0.0,
            sheets: Vec::new(),
            sign: Vec2::INF,
            window: Vec2::INF,
            horns: Vec2::INF,
            over_the_ledge: true,
            from_the_west_end: 0.0,
            from_the_east_end: 0.0,
            shows_up_to: f64::INFINITY,
        }
    }

    /// The part with the holes of the wall it fills.
    pub fn with_openings(self, openings_in_it: &[Rect]) -> Self {
        Self {
            openings: openings_in_it.to_vec(),
            ..self
        }
    }

    /// The part with the bare wall it leaves on each side of it.
    pub fn with_bare_wall(self, west: f64, east: f64) -> Self {
        Self {
            bare_west: west,
            bare_east: east,
            ..self
        }
    }

    /// The part with the places a sheet hangs on it and the one a sign is sprayed at.
    ///
    /// Where a caller has none of its own: `sign_at` is `Vec2::INF`.
    pub fn with_places(self, sheets: &[Vec2], sign_at: Vec2) -> Self {
        Self {
            sheets: sheets.to_vec(),
            sign: sign_at,
            ..self
        }
    }

    /// The part with the place of the window over it that belongs to it.
    pub fn with_a_window(self, window_at: Vec2) -> Self {
        Self {
            window: window_at,
            ..self
        }
    }

    /// The part with the place of the small horns of plenty over it.
    pub fn with_horns(self, horns_at: Vec2) -> Self {
        Self {
            horns: horns_at,
            ..self
        }
    }

    /// The part laid before the roof's ledge, which covers it or throws its shade on it.
    pub fn behind_the_ledge(self) -> Self {
        Self {
            over_the_ledge: false,
            ..self
        }
    }

    /// The part with its ground point's place at a house's two ends, each in px to the east of that end.
    pub fn with_ends(self, from_the_west_end: f64, from_the_east_end: f64) -> Self {
        Self {
            from_the_west_end,
            from_the_east_end,
            ..self
        }
    }

    /// The part with nothing of its picture shown over `height` px from its ground point.
    pub fn up_to(self, height: f64) -> Self {
        Self {
            shows_up_to: height,
            ..self
        }
    }

    /// The region it is drawn as.
    pub fn picture(&self) -> &str {
        &self.picture
    }

    /// Where its ground point lies on that picture, in px from the picture's top left corner.
    pub fn ground_point(&self) -> Vec2 {
        self.ground_point
    }

    /// How many bays of the wall it takes.
    pub fn bays(&self) -> i64 {
        self.bays
    }

    /// Where one sees into the house through it, where light comes out and a fire shows: a window's hole in the
    /// wall, a door's, a shop's door and its window, and what is open between a portico's two columns, under
    /// its beam and over its floor. None on what only lies on the wall.
    pub fn openings(&self) -> &[Rect] {
        &self.openings
    }

    /// The px of bare wall inside its bays to the west of it, at a sheet's height on the ground floor.
    pub fn bare_west(&self) -> f64 {
        self.bare_west
    }

    /// The same to the east of it.
    pub fn bare_east(&self) -> f64 {
        self.bare_east
    }

    /// Where on it a sheet may hang: each the ground point of the sheet's own picture. None on a house's window
    /// or door but a boarded one.
    pub fn sheet_places(&self) -> Vec<Vec2> {
        self.sheets.clone()
    }

    /// Where on it a sign is sprayed, one of its places for a sheet: the ground point of the sign's own
    /// picture, or `Vec2::INF` where none is.
    pub fn sign_place(&self) -> Vec2 {
        self.sign
    }

    /// Where the window that belongs to it stands, a part of its own laid before it: that window's ground
    /// point, on the floor over it and half a bay off the grid. `Vec2::INF` where none does.
    pub fn window_place(&self) -> Vec2 {
        self.window
    }

    /// Where the small horns of plenty stand over it, their ground point: on a window's middle, between its
    /// lintel, or the band over it, and the sill of the window over it, one that `leaves_the_wall_under_it()`.
    /// **`Vec2::INF` over every way in**, a portico and an entrance too, where the player wants none, and over
    /// all else that is no window.
    pub fn horns_place(&self) -> Vec2 {
        self.horns
    }

    /// Whether it is laid after the roof's ledge on the floor right under it: what stands out farther than the
    /// ledge, and a fire's soot, which runs out on it. A whole window, a pipe and the wall's stone go before.
    pub fn goes_over_the_ledge(&self) -> bool {
        self.over_the_ledge
    }

    /// Where its ground point lies on a house `house_width` px wide, from the house's west end, for what stands
    /// at a house's side: the rain pipe and the house's edge.
    pub fn at_the_end(&self, east: bool, house_width: f64) -> f64 {
        if east {
            house_width + self.from_the_east_end
        } else {
            self.from_the_west_end
        }
    }

    /// The piece of its picture, `size` px large, that shows on a house `house_width` px wide with its ground
    /// point `west` px from the house's west end. **A house cuts all it lays at its two ends**: the shade at
    /// the foot of a shop's wall runs 8 px past the shop's bays, a pipe's shade past the house, and a strip's
    /// last piece past the half bay of blank wall. Soot that would run past the ledge onto the roof is cut
    /// there.
    pub fn piece_on_a_house(&self, size: Vec2, west: f64, house_width: f64) -> Rect {
        let from = clampf(self.ground_point.x() - west, 0.0, size.x());
        let to = clampf(self.ground_point.x() - west + house_width, from, size.x());
        let top = maxf(0.0, self.ground_point.y() - self.shows_up_to);
        Rect::new(from, top, to - from, size.y() - top)
    }
}

/// A part of the family named `name`, under the family's folder, its ground point `ground_at`.
fn part(name: &str, ground_at: Vec2, bays_wide: i64) -> Part {
    Part::new(format!("{FOLDER}{name}"), ground_at, bays_wide)
}

/// The entry of `table` for `key`, which every table holds for every key it is asked for.
fn of<K: PartialEq + Copy, V: Copy>(table: &[(K, V)], key: K) -> V {
    table
        .iter()
        .find(|(of, _)| *of == key)
        .expect("a table of the kit holds every kind it is asked for")
        .1
}

/// The end of a burnt picture's name.
fn sooted(burnt: bool) -> &'static str {
    if burnt { "_burnt" } else { "" }
}

/// Whether a window is one of a tall window's looks, which stand last.
fn is_tall(look: WindowLook) -> bool {
    look >= WindowLook::TallLitLivingShelves
}

/// The pair of colors a sign is sprayed in, `pair` counted round the pairs.
fn pair_of(pair: i64) -> i64 {
    posmod(pair, GRAFFITI_PAIRS.len() as i64)
}

#[cfg(test)]
pub(crate) mod drawn_art;

#[cfg(test)]
mod tests;
