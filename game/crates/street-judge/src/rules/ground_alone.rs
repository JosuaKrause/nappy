//! The rules about the ground and the candidate alone. No plan placed beside it changes what they answer.

use super::{Asked, Rule};
use base::{Cell, Rect, TileType, Vec2};
use facts::{CityNow, EventPlan, FireStreets, ParkFurniture, WorldMap};
use ports::{StreetRule, is_clear_of_the_doors, stands_over_a_foot};

/// No field reaches the calm ground she has not used yet, so an area she has not settled in is one she still can. Replaces
/// `src/events/model/street_rules/unused_calm_rule.gd`.
pub(crate) struct UnusedCalm(pub(crate) Vec<Rect>);

impl Rule for UnusedCalm {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        !self
            .0
            .iter()
            .any(|ground| asked.candidate.plan.reaches(*ground))
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// Nothing's field or beat comes near a region door, so that she is let out onto ground she can read. Replaces
/// `src/events/model/street_rules/door_clearance_rule.gd`.
pub(crate) struct DoorClearance(pub(crate) Vec<Vec2>);

impl Rule for DoorClearance {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let plan = &asked.candidate.plan;
        is_clear_of_the_doors(plan.body_at(), plan.walks(), &self.0, plan.field_reach())
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// Nothing that closes ground stands on the main road's carriageway, whose traffic always runs from end to end. Replaces
/// `src/events/model/street_rules/main_road_open_rule.gd`.
pub(crate) struct MainRoadOpen;

impl Rule for MainRoadOpen {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (map, plan) = (asked.city.map, &asked.candidate.plan);
        !plan.obstructs()
            || !map.main_road_has_any_of(&plan.shut_ground().tiles_within(map.grid(), 0.0))
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// Nothing shuts the road of a street kept open for the fire's engine, its zebras included, which are road like the rest.
/// What stands on the sidewalk beside it is none of this rule's. Replaces
/// `src/events/model/street_rules/kept_road_rule.gd`.
pub(crate) struct KeptRoad(pub(crate) FireStreets);

impl Rule for KeptRoad {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (map, plan) = (asked.city.map, &asked.candidate.plan);
        let is_kept = |tile: &Cell| {
            map.is_carriageway(*tile)
                && map
                    .street_network()
                    .segment_containing(*tile)
                    .is_some_and(|street| self.0.keeps_open(street.key()))
        };
        !plan.obstructs()
            || !plan
                .shut_ground()
                .tiles_within(map.grid(), 0.0)
                .iter()
                .any(is_kept)
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// No body that stands still stands over the foot of a lamp or a light, nor one that keeps off them over a tree's pit.
/// Replaces `src/events/model/street_rules/fixture_ground_rule.gd`.
pub(crate) struct FixtureGround;

impl Rule for FixtureGround {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let plan = &asked.candidate.plan;
        !plan.stands_still()
            || !stands_over_a_foot(asked.city, plan.row(), plan.placed_at(), plan.faces())
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// No row that counts against her line is loud on the ground kept quiet. Under the rate at which walking calms the baby a
/// row may be heard there. Replaces `src/events/model/street_rules/quiet_ground_rule.gd`.
pub(crate) struct QuietGround(pub(crate) Vec<Rect>);

impl Rule for QuietGround {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let plan = &asked.candidate.plan;
        !plan.counts_against_the_line() || !self.0.iter().any(|ground| plan.is_loud_on(*ground))
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

/// What a day stands in a park leaves her way past the benches and trunks, and stands where no crown hides it. What is solid
/// never bends and a crown does: a park with no better place offers the tiles least hidden. Replaces
/// `src/events/model/street_rules/park_ground_rule.gd`.
pub(crate) struct ParkGround;

/// How wide and how high somebody is drawn, standing: what is looked for behind the trees.
const SOMEBODY: Vec2 = Vec2::new(16.0, 46.0);

/// How much of somebody may be hidden on the tiles offered first, and then where none of those will do.
const HIDDEN: [f64; 4] = [0.0, 0.25, 0.6, 1.0];

impl ParkGround {
    fn park_of<'a>(city: CityNow<'a>, tile: Cell) -> Option<&'a ParkFurniture> {
        matches!(city.tile_at(tile), TileType::Park | TileType::Playground)
            .then(|| city.map.lot_holding(city.tile_to_world(tile)))
            .and_then(|lot| city.map.park_furniture(lot))
    }

    fn offers(city: CityNow<'_>, tile: Cell, reach: f64, most_hidden: f64) -> bool {
        Self::park_of(city, tile).is_none_or(|park| {
            let at = city.tile_to_world(tile);
            park.leaves_her_way(at, reach) && park.share_hidden(at, SOMEBODY) <= most_hidden
        })
    }
}

impl Rule for ParkGround {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let reach = asked.candidate.plan.row().obstructs_within();
        Self::offers(asked.city, asked.tile, reach, HIDDEN[0])
    }
    fn reads_the_plans(&self) -> bool {
        false
    }
}

impl StreetRule for ParkGround {
    fn allows(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> bool {
        Self::offers(city, tile, candidate.row().obstructs_within(), HIDDEN[0])
    }

    fn lists_best_first(
        &self,
        city: CityNow<'_>,
        row: &rows::EventDef,
        tiles: &[Cell],
    ) -> Vec<Vec<Cell>> {
        if !tiles
            .iter()
            .any(|tile| Self::park_of(city, *tile).is_some())
        {
            return vec![tiles.to_vec()];
        }
        let offered = |most: f64| {
            let is_offered = |tile: &Cell| Self::offers(city, *tile, row.obstructs_within(), most);
            tiles.iter().copied().filter(is_offered).collect()
        };
        HIDDEN.map(offered).to_vec()
    }
}

#[cfg(test)]
mod tests;
