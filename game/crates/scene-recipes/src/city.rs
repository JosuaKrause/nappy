//! The city a recipe is played in: a stretch laid by hand on its saved city, or a whole city with the file's choices
//! pinned, of which a bounded scene shows a window. **A recipe that asks for what the city cannot give is refused**, and
//! nothing it asks for is moved to where it would fit. Replaces `src/city/recipe_city_builder.gd`.

mod pinned;
mod stretch;

use crate::Recipe;
use crate::context::pair;
use crate::playrules::day_of;
use crate::value::{is_integer, list, number, object, text, whole_at};
use crate::words;
use base::{Cell, Json, OrderedMap, RunTrace, StreetId, Vec2, tuning};
use closures_and_regions::{DayToPlan, NotClosed, PinnedClosures, pin_closures};
use facts::{
    CityDraft, CityFixtures, CityMap, CityNow, CityState, ClosureKind, DawnWishes, RoadClosure,
    Today,
};
use ports::CityChecks;
use routes::{LaidWalks, routes_for_day};
use rows::{DaySpec, EventCatalogue, PictureSizes};

/// What a scene's city is built with.
#[derive(Clone, Copy)]
pub struct BuiltWith<'a> {
    /// Every row of the events, fitted to the lattice the scene is laid on.
    pub rows: &'a EventCatalogue,
    /// How large each picture is, for the trees and the lamps.
    pub sizes: &'a PictureSizes,
    /// What the maker of a city asks of the routes and the regions.
    pub checks: &'a dyn CityChecks,
}

/// A recipe's city, before a day of it begins.
#[derive(Clone, Debug)]
pub struct SceneCity {
    map: CityMap,
    anchors: OrderedMap<String, Vec2>,
    emptied: Vec<Cell>,
    broken: Vec<String>,
}

impl SceneCity {
    /// The city, with the scene on it (`CityMap::scene()`): the streets it closes stand in the scene.
    pub fn map(&self) -> &CityMap {
        &self.map
    }

    /// Where the places the file names lie, in the file's order.
    pub fn anchors(&self) -> &OrderedMap<String, Vec2> {
        &self.anchors
    }

    /// The tree pits its fallen trees leave empty, for the day's ground (`Today::set_closure_tree_pits()`).
    pub fn emptied_pits(&self) -> &[Cell] {
        &self.emptied
    }

    /// The guarantees of a city it breaks, all of them named by the file as expected; none in a normal scene.
    pub fn broken_guarantees(&self) -> &[String] {
        &self.broken
    }
}

impl Recipe {
    /// The city this recipe is played in, or everything it asks for that cannot be. `trace` is told what the maker of a
    /// city has to say.
    pub fn build(
        &self,
        with: BuiltWith<'_>,
        trace: &mut RunTrace,
    ) -> Result<SceneCity, Vec<String>> {
        let recipe = self.played();
        if text(object(recipe, "extent"), "scope") == "stretch" {
            stretch::build(recipe, with)
        } else {
            pinned::build(recipe, with, trace)
        }
    }
}

/// The street trees and the crossings' lamps on the city as it stands.
fn fixtures_on(city: &CityDraft, with: BuiltWith<'_>) -> CityFixtures {
    let walks = LaidWalks::on(city.so_far());
    city_dressing::fixtures_for(city.so_far(), &walks, with.sizes)
}

/// The streets the file closes, each held to what the day's own closures are held to.
fn closures(
    recipe: &Json,
    city: &CityDraft,
    with: BuiltWith<'_>,
    errors: &mut Vec<String>,
) -> (Vec<RoadClosure>, Vec<Cell>) {
    let pins = list(object(recipe, "city"), "closures");
    let nothing = (Vec::new(), Vec::new());
    if pins.is_empty() {
        return nothing;
    }
    let setup = object(recipe, "setup");
    let day = day_of(setup);
    if !is_integer(setup.get("day")) || !(1..=tuning::RUN_LENGTH_DAYS).contains(&day) {
        errors
            .push("closure.day: explicit setup.day is required for closure eligibility".to_owned());
        return nothing;
    }
    let map = city.laid();
    let mut trace = RunTrace::new();
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut trace);
    let mut today = Today::new(map);
    today.repaint(map, &state, &DawnWishes::default(), &mut trace);
    let now = CityNow { map, today: &today };
    let spec = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS);
    // A scene walks no tutorial, day 1's neither.
    let tree = routes_for_day(now, day, None);
    let asked = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let region = closures_and_regions::plan_walls_and_doors(asked, with.rows, now, None);
    // The schema held each pin to a word of a closure; an axis that is neither of the two names no street.
    let named: Vec<(Option<StreetId>, ClosureKind)> = pins
        .iter()
        .filter_map(|pin| {
            let street = crate::context::street_id(pin.get("segment"));
            Some((street, words::closure_word(text(pin, "kind"))?))
        })
        .collect();
    let PinnedClosures {
        closed,
        emptied,
        refused,
    } = pin_closures(asked, now, &region, &named);
    errors.extend(refused.iter().map(|why| not_closed(*why, pins, day)));
    (closed, emptied)
}

fn not_closed(why: NotClosed, pins: &[Json], day: i64) -> String {
    let street = |key: StreetId| base::words::street(key);
    match why {
        NotClosed::NoStreet(at) => {
            let segment = pins.get(at).and_then(|pin| pin.get("segment"));
            let [x, y, axis] = [0, 1, 2].map(|part| whole_at(segment, part) as i32);
            format!("closure.ineligible: ({x}, {y}, {axis})")
        }
        NotClosed::TooMany => "closure.count: exceeds the ordinary day's closure budget".to_owned(),
        NotClosed::NotOffered(key) => format!("closure.ineligible: {}", street(key)),
        NotClosed::NotYet(kind) => {
            let word = words::word_of_closure(kind);
            format!("closure.progression: {word} is not available on day {day}")
        }
        NotClosed::NoTree => "closure.tree: no standing tree supplies this fallen tree".to_owned(),
        NotClosed::NoRoomForACrane(key) => format!(
            "closure.crane: {} is not an east-west street with room for a crane and building lots behind it",
            street(key)
        ),
        NotClosed::CutsHerOff(key) => format!("closure.reachability: {}", street(key)),
    }
}

/// Where a named place of the file lies: a landmark, a place in px, a tile's middle or a corner of a junction's sidewalk.
fn anchor_at(map: &CityMap, anchor: &Json) -> Vec2 {
    if let Some(landmark) = anchor.as_str() {
        return if landmark == "doorstep" {
            map.doorstep_world_position()
        } else {
            map.power_station_door_position()
        };
    }
    if let Some(at) = anchor.get("world") {
        return place(at);
    }
    let tile = if anchor.get("tile").is_some() {
        pair(anchor.get("tile"))
    } else {
        let corner = map.lattice().box_rect(pair(anchor.get("junction")));
        let side = text(anchor, "side");
        let mut tile = corner.position;
        if side.ends_with("east") {
            tile.x = corner.end().x.wrapping_sub(1);
        }
        if side.starts_with("south") {
            tile.y = corner.end().y.wrapping_sub(1);
        }
        tile
    };
    map.grid().middle_of(tile)
}

/// The tile a place the file names is in. A number past what a place holds is in tile 0 along its axis, as the old
/// game cut it: this answers for it, since the grid is asked about finite places alone.
fn tile_of(map: &CityMap, at: Vec2) -> Cell {
    let held = |part: f64| if part.is_finite() { part } else { 0.0 };
    map.grid().tile_at(Vec2::new(held(at.x()), held(at.y())))
}

/// The place of a checked `[x, y]` in px.
pub(crate) fn place(at: &Json) -> Vec2 {
    let part = |index: usize| {
        let of = at.as_list().and_then(|list| list.get(index));
        of.and_then(number).unwrap_or(0.0)
    };
    Vec2::new(part(0), part(1))
}

#[cfg(test)]
pub(crate) mod tests;
