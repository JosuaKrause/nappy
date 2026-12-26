//! One city with all that stands in it, made once from its map.

use crate::{EdgeWalls, Made};
use atlas_and_ground::Ground;
use base::{Cell, Json, StreetLattice};
use city_dressing::{Dressing, WindowDeals};
use facts::{CityMap, CityNow, Today, TrafficSignals};
use houses::Houses;
use paint::Overhangs;
use rows::RunConfig;
use shadows::HousesShade;
use std::rc::Rc;
use street_things::StreetThings;
use water_and_edge::Edge;

/// The city of a run. What of it changes by the day is changed by [`crate::Day`]; the map never does.
pub struct City {
    pub(crate) map: Rc<CityMap>,
    /// The ground of today: it lives as long as the city and is dawned again each day.
    pub(crate) today: Today,
    pub(crate) signals: TrafficSignals,
    pub(crate) houses: Houses,
    pub(crate) windows: WindowDeals,
    pub(crate) shades: HousesShade,
    pub(crate) things: StreetThings,
    pub(crate) dressing: Dressing,
    pub(crate) ground: Ground,
    pub(crate) edge: Edge,
    pub(crate) walls: EdgeWalls,
    /// What of the city's edge hangs over the street.
    pub(crate) overhangs: Overhangs,
}

impl City {
    /// A city the old game made, from the file it wrote of it.
    pub fn of_a_file(text: &str, config: &RunConfig, made: &Made) -> Result<Self, String> {
        let file = Json::parse(text).map_err(|_| "the city is no JSON")?;
        let value = file.get("value").ok_or("the city's file holds none")?;
        let lattice = StreetLattice::new(config.city_sizes(), Some(config.ground_rule()));
        let map = CityMap::of_a_file(value, &lattice, config.ground_rule())
            .map_err(|not| format!("the city: {} {}", not.at, not.why))?;
        Ok(Self::on(map, made))
    }

    /// Everything that stands on a finished map.
    pub fn on(map: CityMap, made: &Made) -> Self {
        let map = Rc::new(map);
        let mut windows = WindowDeals::new();
        let whole = map.whole_city();
        let houses = Houses::put_up(&map, &whole, Rc::clone(&made.sizes), &mut windows);
        let has_ground = |tile: Cell| !map.is_void(tile);
        let shades = HousesShade::of(
            &houses.lots_in_the_light(),
            &houses.roofs(),
            &made.outlines,
            map.grid(),
            has_ground,
        );
        let signals = TrafficSignals::new(&map);
        let today = Today::new(&map);
        let edge = Edge::of(&map);
        let ground = Ground::new(CityNow {
            map: &map,
            today: &today,
        });
        Self {
            things: StreetThings::new(&map, &signals, &made.sizes, &made.pictures),
            overhangs: Overhangs {
                areas: made.edge.overhangs(&edge, &made.pictures),
            },
            dressing: Dressing::new(Rc::clone(&map)),
            walls: EdgeWalls::round(&map),
            today,
            signals,
            houses,
            windows,
            shades,
            ground,
            edge,
            map,
        }
    }

    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}
