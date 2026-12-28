//! How every live event is drawn: the look its row's family names, handed what a look asks of the others, which is why
//! they are joined here. Replaces the making of looks in `src/events/simulation/views/event_looks.gd`.

use dawn_phases::pieces_of_a_roadblock;
use event_looks::{
    BoomLook, ChargingDogLook, CheckpointLook, CrashLook, DogWalkerLook, FigureLook, FireLook,
    FlockLook, LeafBlowerLook, LooseDogLook, PartLayer, PieceLaid, PursuerLook, RankLook, RatLook,
    RoadblockLook, SidewalkFillingLook, SpreadLook, SteamLook, StreetLoopLook, VehicleLook,
};
use paint::{DrawList, Look, Pictures};
use picture_tables::{LookFamily, look_family, pursuer_pose, roadblock_man, scenery_layers};
use ports::{EventSeen, FigurePose};
use rows::barrier_kit::force_on;
use rows::{DaySpec, PictureSizes};

/// The looks of a day's events. Who holds the streets changes with the day, so they are made at each dawn.
pub(crate) struct EventLooks {
    figure: FigureLook,
    roadblock: RoadblockLook,
}

impl EventLooks {
    pub(crate) fn of(spec: &DaySpec, sizes: &PictureSizes) -> Self {
        let layers_of = |picture: &str| {
            let layers = scenery_layers(sizes, picture).into_iter();
            let layers = layers.map(|layer| PartLayer {
                picture: layer.picture,
                picture_b: layer.picture_b,
                rect: layer.rect,
            });
            layers.collect()
        };
        Self {
            figure: FigureLook::new(&layers_of),
            roadblock: RoadblockLook::new(
                force_on(spec.day_number()),
                roadblock_man(spec.guards_walk_the_city()),
                |stance| {
                    let laid = pieces_of_a_roadblock(stance).into_iter();
                    let laid = laid.map(|laid| PieceLaid {
                        piece: laid.piece,
                        along: laid.along,
                        length: laid.length,
                    });
                    laid.collect()
                },
                // His chase over he leaves at the pace he came at.
                |is, seen| pursuer_pose(is, seen, FigurePose::Jogging),
            ),
        }
    }

    /// Writes one event `between` its last two steps. What is out of the picture writes nothing.
    pub(crate) fn draw(
        &self,
        seen: &EventSeen,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let look: &dyn Look<EventSeen> = match look_family(seen.row.look().picture()) {
            LookFamily::Figure => &self.figure,
            LookFamily::Rat => &RatLook,
            LookFamily::Steam => &SteamLook,
            LookFamily::DogWalker => &DogWalkerLook,
            LookFamily::LooseDog => &LooseDogLook,
            LookFamily::ChargingDog => &ChargingDogLook,
            LookFamily::LeafBlower => &LeafBlowerLook,
            LookFamily::Vehicle => &VehicleLook,
            // His chase over he walks, off or back to his vehicle.
            LookFamily::Pursuer => {
                &PursuerLook::new(|is, seen| pursuer_pose(is, seen, FigurePose::Walking))
            }
            LookFamily::Flock => &FlockLook,
            LookFamily::Spread => &SpreadLook,
            LookFamily::Crash => &CrashLook,
            LookFamily::SidewalkFilling => &SidewalkFillingLook,
            LookFamily::StreetLoop => &StreetLoopLook,
            LookFamily::Rank => &RankLook,
            LookFamily::Roadblock => &self.roadblock,
            LookFamily::Fire => &FireLook,
            LookFamily::Checkpoint => &CheckpointLook,
            LookFamily::Boom => &BoomLook,
            LookFamily::Plain => return,
        };
        look.draw(seen, between, pictures, list);
    }
}

#[cfg(test)]
mod tests;
