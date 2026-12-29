//! How big the pictures are: the one table of every size that comes from a picture.
//!
//! A row's box, a tree's trunk and the ground a van's work takes are worked out from the pictures of them. **The table is
//! made when the sheets are baked** and is loaded as data, so a day is planned with no sheet loaded, and nobody asks a
//! part or `paint` for a size. The bake writes the pictures' sizes, the part picture-tables the figures' boxes.
//!
//! Replaces `AtlasTable.native_size()`, `region_rect()` and `part_at()` of `src/visuals/atlas_table.gd`, and `box()` and
//! `shadow_box()` of `src/world/modelled_figure.gd`.

use crate::event_def;
use base::{Cell, CellRect, Json, OrderedMap, Rect};

/// How far the halo's rim reaches past what it is drawn round, in px. A box that has to hold a picture with its rim adds
/// it, and `paint` draws the rim by it.
pub const HALO_MARGIN: f64 = 4.0;

/// The sizes of all pictures and the boxes of the modelled figures. Read only, one for the whole game, handed to
/// whoever works out a box.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct PictureSizes {
    pictures: OrderedMap<String, PictureSize>,
    figures: OrderedMap<event_def::Look, Vec<FigureBoxes>>,
}

/// One picture: the size it was drawn at, and the part of that which is on the sheet, its empty edges cut off.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PictureSize {
    /// The whole canvas in px, from which a place on the picture is counted.
    pub native: Cell,
    /// Where on the canvas something is drawn: what the sheet holds.
    pub drawn: CellRect,
}

/// How much one modelled figure covers about its feet in px, over every step of its gaits and every way it faces.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FigureBoxes {
    /// The figure itself: the old `ModelledFigure.box()`.
    pub body: Rect,
    /// The shadow under it: the old `ModelledFigure.shadow_box()`.
    pub shadow: Rect,
}

impl PictureSizes {
    /// From what the bake and picture-tables work out.
    pub fn new(
        pictures: OrderedMap<String, PictureSize>,
        figures: OrderedMap<event_def::Look, Vec<FigureBoxes>>,
    ) -> Self {
        Self { pictures, figures }
    }

    /// Reads the data file, a record of three, of which it reads the first two:
    ///
    /// - `pictures`: under each picture's name `[wide, high, x, y, drawn wide, drawn high]`, whole numbers;
    /// - `figures`: under each look's name ([`Look::name`]) a list with `[x, y, wide, high]` of the body and the same
    ///   four of the shadow for each of its figures, eight numbers in one list, in the order they are drawn;
    /// - `roof_outlines`: under the name of each picture whose shadow on a roof follows its outline, its outlines,
    ///   each a list `x, y, x, y, ...` in px from the picture's upper left corner. No size comes of them, so whoever
    ///   draws those shadows reads them from the file.
    ///
    /// Answers what is wrong with the file, as a sentence, where it is not that.
    pub fn read(file: &Json) -> Result<Self, String> {
        let pictures = record(file, "pictures")?
            .iter()
            .map(|(name, entry)| {
                let [wide, high, x, y, drawn_wide, drawn_high] = whole_numbers(entry)
                    .ok_or_else(|| format!("the picture {name} is not six whole numbers"))?;
                let size = PictureSize {
                    native: Cell::new(wide, high),
                    drawn: CellRect::new(x, y, drawn_wide, drawn_high),
                };
                Ok((name.clone(), size))
            })
            .collect::<Result<_, String>>()?;
        let figures = record(file, "figures")?
            .iter()
            .map(|(name, entry)| {
                let look = event_def::Look::named(name)
                    .ok_or_else(|| format!("no look is called {name}"))?;
                let boxes = entry
                    .as_list()
                    .and_then(|all| all.iter().map(figure_boxes).collect::<Option<Vec<_>>>())
                    .ok_or_else(|| format!("a figure of {name} is not eight numbers"))?;
                Ok((look, boxes))
            })
            .collect::<Result<_, String>>()?;
        Ok(Self { pictures, figures })
    }

    /// The same figures with these pictures, for a page that has the sizes from its table of the sheets.
    pub fn with_pictures(self, pictures: OrderedMap<String, PictureSize>) -> Self {
        Self { pictures, ..self }
    }

    /// The same record [`PictureSizes::read`] reads: what the bake writes.
    pub fn to_json(&self) -> Json {
        let pictures = self
            .pictures
            .iter()
            .map(|(name, size)| {
                let (native, drawn) = (size.native, size.drawn);
                let numbers = [
                    native.x,
                    native.y,
                    drawn.position.x,
                    drawn.position.y,
                    drawn.size.x,
                    drawn.size.y,
                ];
                let numbers = numbers.map(|number| Json::Whole(i64::from(number)));
                (name.clone(), Json::List(numbers.to_vec()))
            })
            .collect();
        let figures = self
            .figures
            .iter()
            .map(|(look, all)| {
                let all = all.iter().map(|one| {
                    let numbers = [one.body, one.shadow].map(|its| {
                        [its.position, its.size]
                            .map(|part| [part.x(), part.y()])
                            .concat()
                    });
                    Json::List(numbers.concat().into_iter().map(Json::Number).collect())
                });
                (look.name().to_owned(), Json::List(all.collect()))
            })
            .collect();
        Json::Record(
            [
                ("pictures".to_owned(), Json::Record(pictures)),
                ("figures".to_owned(), Json::Record(figures)),
            ]
            .into_iter()
            .collect(),
        )
    }

    /// The size of `picture`, or `None` for a name no sheet has.
    pub fn picture(&self, picture: &str) -> Option<PictureSize> {
        self.pictures.get(&picture.to_owned()).copied()
    }

    /// The boxes of the modelled figures `look` is drawn with, in the order they are drawn; empty for one drawn from
    /// flat pictures.
    pub fn figures(&self, look: event_def::Look) -> &[FigureBoxes] {
        self.figures.get(&look).map_or(&[], Vec::as_slice)
    }
}

impl event_def::Look {
    /// The look's name in the data file: the old enum's in small letters, `unmarked_van`.
    pub fn name(self) -> &'static str {
        match self {
            Self::None => "NONE",
            Self::Cat => "CAT",
            Self::Mouse => "MOUSE",
            Self::Yeller => "YELLER",
            Self::DogWalker => "DOG_WALKER",
            Self::Cafe => "CAFE",
            Self::DeliveryVan => "DELIVERY_VAN",
            Self::Busker => "BUSKER",
            Self::Roadworks => "ROADWORKS",
            Self::FireEngine => "FIRE_ENGINE",
            Self::BurningBuilding => "BURNING_BUILDING",
            Self::BurntShell => "BURNT_SHELL",
            Self::LooseDog => "LOOSE_DOG",
            Self::Stall => "STALL",
            Self::LeafBlower => "LEAF_BLOWER",
            Self::Birds => "BIRDS",
            Self::Cyclist => "CYCLIST",
            Self::IceCreamVan => "ICE_CREAM_VAN",
            Self::Lorry => "LORRY",
            Self::ChargingDog => "CHARGING_DOG",
            Self::ChattingMother => "CHATTING_MOTHER",
            Self::PoliceCar => "POLICE_CAR",
            Self::PosterCrew => "POSTER_CREW",
            Self::PosterCrewSquare => "POSTER_CREW_SQUARE",
            Self::Roadblock => "ROADBLOCK",
            Self::UnmarkedVan => "UNMARKED_VAN",
            Self::Robber => "ROBBER",
            Self::RiotVan => "RIOT_VAN",
            Self::ArmyTruck => "ARMY_TRUCK",
            Self::Barricade => "BARRICADE",
            Self::Protest => "PROTEST",
            Self::Firefight => "FIREFIGHT",
            Self::FallenTree => "FALLEN_TREE",
            Self::CarAccident => "CAR_ACCIDENT",
            Self::Skip => "SKIP",
            Self::Scaffolding => "SCAFFOLDING",
            Self::BurstMain => "BURST_MAIN",
            Self::MovingVan => "MOVING_VAN",
            Self::BurntOutCar => "BURNT_OUT_CAR",
            Self::CollapsedFrontage => "COLLAPSED_FRONTAGE",
            Self::WorksFence => "WORKS_FENCE",
            Self::CheckpointHut => "CHECKPOINT_HUT",
            Self::CheckpointGate => "CHECKPOINT_GATE",
            Self::ImpactCrater => "IMPACT_CRATER",
            Self::MaskedPursuer => "MASKED_PURSUER",
            Self::Steam => "STEAM",
            Self::LoudspeakerMast => "LOUDSPEAKER_MAST",
            Self::Neighbor => "NEIGHBOR",
            Self::DoorGuard => "DOOR_GUARD",
            Self::RobberGivingChase => "ROBBER_GIVING_CHASE",
            Self::VanGuardGivingChase => "VAN_GUARD_GIVING_CHASE",
            Self::PolicemanGivingChase => "POLICEMAN_GIVING_CHASE",
            Self::GuardsmanGivingChase => "GUARDSMAN_GIVING_CHASE",
            Self::Explosion => "EXPLOSION",
            Self::ClosingRoadblock => "CLOSING_ROADBLOCK",
            Self::LaneCrater => "LANE_CRATER",
            Self::Squirrels => "SQUIRRELS",
            Self::Schoolchildren => "SCHOOLCHILDREN",
            Self::StreetChase => "STREET_CHASE",
            Self::FoodCart => "FOOD_CART",
            Self::RepairVan => "REPAIR_VAN",
            Self::Rat => "RAT",
        }
    }

    /// The look `name` names, or `None`.
    pub fn named(name: &str) -> Option<Self> {
        LOOKS.iter().copied().find(|look| look.name() == name)
    }
}

/// Every look, in the order of the enum: what a name is looked up in.
pub const LOOKS: [event_def::Look; 62] = [
    event_def::Look::None,
    event_def::Look::Cat,
    event_def::Look::Mouse,
    event_def::Look::Yeller,
    event_def::Look::DogWalker,
    event_def::Look::Cafe,
    event_def::Look::DeliveryVan,
    event_def::Look::Busker,
    event_def::Look::Roadworks,
    event_def::Look::FireEngine,
    event_def::Look::BurningBuilding,
    event_def::Look::BurntShell,
    event_def::Look::LooseDog,
    event_def::Look::Stall,
    event_def::Look::LeafBlower,
    event_def::Look::Birds,
    event_def::Look::Cyclist,
    event_def::Look::IceCreamVan,
    event_def::Look::Lorry,
    event_def::Look::ChargingDog,
    event_def::Look::ChattingMother,
    event_def::Look::PoliceCar,
    event_def::Look::PosterCrew,
    event_def::Look::PosterCrewSquare,
    event_def::Look::Roadblock,
    event_def::Look::UnmarkedVan,
    event_def::Look::Robber,
    event_def::Look::RiotVan,
    event_def::Look::ArmyTruck,
    event_def::Look::Barricade,
    event_def::Look::Protest,
    event_def::Look::Firefight,
    event_def::Look::FallenTree,
    event_def::Look::CarAccident,
    event_def::Look::Skip,
    event_def::Look::Scaffolding,
    event_def::Look::BurstMain,
    event_def::Look::MovingVan,
    event_def::Look::BurntOutCar,
    event_def::Look::CollapsedFrontage,
    event_def::Look::WorksFence,
    event_def::Look::CheckpointHut,
    event_def::Look::CheckpointGate,
    event_def::Look::ImpactCrater,
    event_def::Look::MaskedPursuer,
    event_def::Look::Steam,
    event_def::Look::LoudspeakerMast,
    event_def::Look::Neighbor,
    event_def::Look::DoorGuard,
    event_def::Look::RobberGivingChase,
    event_def::Look::VanGuardGivingChase,
    event_def::Look::PolicemanGivingChase,
    event_def::Look::GuardsmanGivingChase,
    event_def::Look::Explosion,
    event_def::Look::ClosingRoadblock,
    event_def::Look::LaneCrater,
    event_def::Look::Squirrels,
    event_def::Look::Schoolchildren,
    event_def::Look::StreetChase,
    event_def::Look::FoodCart,
    event_def::Look::RepairVan,
    event_def::Look::Rat,
];

/// The record under `key`, or what is wrong.
fn record<'a>(file: &'a Json, key: &str) -> Result<&'a OrderedMap<String, Json>, String> {
    file.get(key)
        .and_then(Json::as_record)
        .ok_or_else(|| format!("the table of the pictures' sizes has no record called {key}"))
}

/// The six numbers of a picture, `None` where they are not six whole ones.
fn whole_numbers(entry: &Json) -> Option<[i32; 6]> {
    entry
        .as_list()?
        .iter()
        .map(|number| i32::try_from(number.as_i64()?).ok())
        .collect::<Option<Vec<_>>>()?
        .try_into()
        .ok()
}

/// The two boxes of a figure, `None` where they are not eight numbers.
fn figure_boxes(entry: &Json) -> Option<FigureBoxes> {
    let numbers: Vec<f64> = entry
        .as_list()?
        .iter()
        .map(Json::as_f64)
        .collect::<Option<_>>()?;
    let [x, y, wide, high, dark_x, dark_y, dark_wide, dark_high] = numbers.try_into().ok()?;
    Some(FigureBoxes {
        body: Rect::new(x, y, wide, high),
        shadow: Rect::new(dark_x, dark_y, dark_wide, dark_high),
    })
}

#[cfg(test)]
mod tests;
