//! What stands in a recipe's city as its day begins: the walls, doors and seals its file picks, its events and its posters.
//! Each is held to the rule of the part that stands the same thing on a played day, and one that would not stand there is
//! refused: nothing is moved to make it fit. Replaces `_select_structures()`, `_authored_seals()`, `_event_plans()` and
//! `_install_posters()` of `src/dev/scene_recipe_runtime.gd`.
//!
//! The roofs, the crowd's actors, her own place and the baby are handed to `houses`, `crowd` and `her` by whoever begins
//! the play, and so are the army column's trucks, whose place is checked here. **The day's task is not stood here**: the
//! old game starts it as the play begins, when her own camera is the one on screen.

//! **A scene of the escape** is stood on the escape's own ways through the city: its seals are drawn along them as the
//! last night's are, and what they place is not the scene's, only what they leave on the day's ground.

mod escape;
mod events;
mod refusals;

pub use refusals::{charging_refusal, hold_refusal, relentless_refusal};

use crate::city::{SceneCity, place};
use crate::context::street_id;
use crate::value::{list, object, text, written};
use crate::words;
use crate::{BuiltWith, Recipe};
use base::{Cell, CellRect, Json, OrderedSet, Rect, StreetId, Vec2};
use facts::map::held_streets::HeldFor;
use facts::plan::barriers::place_hard_on;
use facts::{
    CityMap, CityNow, DayStreets, EventPlan, RegionPlan, RunState, Segment, Today, WorldMap,
};
use resistance::ResistanceHappenings;
use rows::fixture::Kind;
use rows::{DaySpec, poster_art};
use seals::SealGround;

/// The day a scene is set up on.
#[derive(Clone, Copy)]
pub struct SceneDay<'a> {
    /// The day's spec, the city section's of the escape for a scene of the escape.
    pub spec: &'a DaySpec,
    /// The run, on the recipe's seed and day: a scene of the escape draws its seals from the day's stream `finale`.
    pub run: &'a RunState,
    /// The streets of the day, planned over the whole city: which of them have doors and which carry a route.
    pub streets: &'a DayStreets,
    /// The calm ground she has not used, which no event stands on.
    pub leave_alone: &'a [Rect],
    /// The tiles before a wall that takes a poster.
    pub poster_walls: &'a [Cell],
}

/// An event the file names, by its place among the plans.
#[derive(Clone, Debug, PartialEq)]
pub struct NamedEvent {
    pub name: String,
    pub at: usize,
    /// It is there for the whole scene: it is never streamed out, and once it leaves it is walked on.
    pub is_held: bool,
    /// It comes for her from the first step, with no warning.
    pub charges: bool,
    /// It goes on after her for as long as the scene lasts.
    pub is_relentless: bool,
}

/// What stands as the scene begins, for the play to bring to life.
#[derive(Clone, Debug)]
pub struct SceneSetUp {
    /// Where she starts.
    pub starts_at: Vec2,
    /// The walls and doors the file picks, in place of the day's own (`DayStreets::replace_region_plan()`).
    pub region: RegionPlan,
    /// The bodies of the walls and doors that the scene shows, the seals', then the events, in the file's order.
    pub plans: Vec<EventPlan>,
    pub events: Vec<NamedEvent>,
    /// The sheets on the walls, each by its tile.
    pub posters: Vec<(Cell, poster_art::Kind)>,
    /// Where the army column's front truck stands and which way it goes (1 south, -1 north), for the play to bring it
    /// (`ResistanceHappenings::bring_the_column_at()`), after the day's happenings have begun.
    pub column: Option<(Vec2, f64)>,
}

/// What each step of the setting up reads.
#[derive(Clone, Copy)]
struct Asked<'a> {
    setup: &'a Json,
    city: &'a SceneCity,
    with: BuiltWith<'a>,
    day: SceneDay<'a>,
}

/// Where the places a file names lie, and which of them its scene shows.
#[derive(Clone, Copy)]
pub(crate) struct Placed<'a> {
    city: &'a SceneCity,
}

impl Placed<'_> {
    pub fn of(city: &SceneCity) -> Placed<'_> {
        Placed { city }
    }

    /// Where `value` says, by its name or in px.
    pub fn position(&self, value: Option<&Json>, errors: &mut Vec<String>) -> Option<Vec2> {
        let value = value.unwrap_or(&Json::Null);
        let Some(name) = value.as_str() else {
            return Some(place(value));
        };
        if let Some(at) = self.city.anchors().get(&name.to_owned()) {
            // The city holds such an anchor as the old game did, and nothing is stood on it.
            if !at.is_finite() {
                errors.push(format!(
                    "anchor {name} names no place: its number is past what a place holds"
                ));
                return None;
            }
            return Some(*at);
        }
        if name == "doorstep" {
            return Some(self.city.map().doorstep_world_position());
        }
        errors.push(format!("unresolved anchor: {name}"));
        None
    }

    /// Whether the scene shows this place.
    pub fn holds(&self, at: Vec2) -> bool {
        let map = self.city.map();
        shows_tile(map, map.grid().tile_at(at))
    }
}

impl Asked<'_> {
    fn position(&self, value: Option<&Json>, errors: &mut Vec<String>) -> Option<Vec2> {
        Placed::of(self.city).position(value, errors)
    }

    fn holds(&self, at: Vec2) -> bool {
        Placed::of(self.city).holds(at)
    }

    /// Whether the scene shows the street from end to end.
    fn holds_street(&self, segment: &Segment) -> bool {
        let map = self.city.map();
        let ground: CellRect = segment.tile_rect();
        ground.cells().all(|tile| shows_tile(map, tile))
    }
}

/// Whether `tile` is of what the scene shows: its stretch, its window or the whole city.
fn shows_tile(map: &CityMap, tile: Cell) -> bool {
    if map.has_stretch() {
        return map.in_stretch(tile);
    }
    let window = map.scene().filter(|scene| scene.has_exterior);
    window.is_none_or(|scene| scene.window.has_cell(tile))
}

impl Recipe {
    /// Stands what the file asks for on `today`, the ground painted for the scene's day with its closures shut, and writes
    /// there what the seals hold and which pits they empty; or everything that may not stand as it is asked for.
    ///
    /// **It is asked before anything moves, and once a day.**
    pub fn stand(
        &self,
        city: &SceneCity,
        today: &mut Today,
        with: BuiltWith<'_>,
        day: SceneDay<'_>,
    ) -> Result<SceneSetUp, Vec<String>> {
        let recipe = self.played();
        let setup = object(recipe, "setup");
        let asked = Asked {
            setup,
            city,
            with,
            day,
        };
        let whole = city.map().whole_city();
        let mut errors = Vec::new();
        let doorstep = Json::Text("doorstep".to_owned());
        let at = object(setup, "player").get("at").unwrap_or(&doorstep);
        let Some(starts_at) = asked.position(Some(at), &mut errors) else {
            return Err(errors);
        };
        let now = CityNow { map: &whole, today };
        if !now.is_open(now.world_to_tile(starts_at)) || !asked.holds(starts_at) {
            errors
                .push("setup.player.at must be open ground inside the authored extent".to_owned());
        }
        let region = structures(&asked, now, &mut errors);
        // The escape's ways are those of the city as it is before anything is stood on them.
        let escape = (text(recipe, "kind") == "escape")
            .then(|| escape::Escape::through(&asked, &whole, today, &mut errors));
        let bodies = region.wall_plans().iter().chain(region.door_plans());
        let mut plans: Vec<EventPlan> = bodies
            .filter(|body| asked.holds(body.placed_at()))
            .cloned()
            .collect();
        if escape.is_none() {
            plans.extend(authored_seals(&asked, &whole, today, &region, &mut errors));
        }
        let home = CellRect::at(whole.home_block_coordinate(), Cell::new(1, 1));
        for segment in whole.street_network().around_blocks(home) {
            today.hold_segment(segment.key(), HeldFor::Home);
        }
        let now = CityNow { map: &whole, today };
        let ways = escape.as_ref();
        let stood = (starts_at, &region);
        let events = events::stand(&asked, now, stood, ways, &mut plans, &mut errors);
        if !errors.is_empty() {
            return Err(errors);
        }
        let column = column(&asked, now, &mut errors);
        let posters = posters(&asked, &mut errors);
        if !errors.is_empty() {
            return Err(errors);
        }
        Ok(SceneSetUp {
            starts_at,
            region,
            plans,
            events,
            posters,
            column,
        })
    }
}

fn key(entry: &Json) -> Option<StreetId> {
    street_id(entry.get("segment"))
}

/// The walls and doors the file picks. The day's own plan says where a door may be, and never stands one the file left out.
fn structures(asked: &Asked<'_>, now: CityNow<'_>, errors: &mut Vec<String>) -> RegionPlan {
    let mut picked = RegionPlan::new();
    let (rows, day) = (asked.with.rows, asked.day);
    let doors: Vec<StreetId> = day
        .streets
        .region_plan()
        .door_segments()
        .iter()
        .map(Segment::key)
        .collect();
    let network = now.map.street_network();
    let segments = |of: &str| -> Vec<(&Json, Segment)> {
        let listed = list(asked.setup, of).iter();
        listed
            .filter_map(|entry| Some((entry, *network.by_key(key(entry)?)?)))
            .collect()
    };
    for (_, segment) in segments("gates") {
        if !asked.holds_street(&segment) {
            errors.push("setup.gates: selected street leaves the authored extent".to_owned());
        } else if !day.spec.region_wall_stands() {
            errors.push("setup.gates: checkpoints are not available on this day".to_owned());
        } else if !doors.contains(&segment.key()) {
            let eligible: Vec<String> = doors.iter().map(|key| base::words::street(*key)).collect();
            errors.push(format!(
                "setup.gates: the selected street is not an eligible production checkpoint; eligible streets: [{}]",
                eligible.join(", ")
            ));
        } else {
            closures_and_regions::stand_a_door(rows, now, &segment, &mut picked);
        }
    }
    for (entry, segment) in segments("barriers") {
        let is_on_a_route = day.streets.walk().walks_the_street(&segment, None);
        if !asked.holds_street(&segment) {
            errors.push("setup.barriers: selected street leaves the authored extent".to_owned());
        } else if !now.map.has_street(segment.key())
            || is_on_a_route
            || !day.spec.region_wall_stands()
        {
            errors.push(
                "setup.barriers: production barriers require an off-route street on an eligible day"
                    .to_owned(),
            );
        } else {
            picked.add_wall(segment);
            let at_a = text(entry, "end") == "a";
            let mut bodies = place_hard_on(rows, now, &segment, "roadblock", at_a, None);
            bodies.iter_mut().for_each(EventPlan::stand_in_the_wall);
            picked.add_wall_plans(bodies);
        }
    }
    picked
}

fn authored_seals(
    asked: &Asked<'_>,
    whole: &CityMap,
    today: &mut Today,
    region: &RegionPlan,
    errors: &mut Vec<String>,
) -> Vec<EventPlan> {
    let mut bodies = Vec::new();
    let mut emptied = Vec::new();
    let trees: OrderedSet<Cell> = whole.fixtures().refused_tiles().iter().copied().collect();
    let lined = whole.fixtures().streets_with(Kind::StreetTree);
    let (rows, day) = (asked.with.rows, asked.day);
    for entry in list(asked.setup, "seals") {
        let segment = key(entry).and_then(|key| whole.street_network().by_key(key));
        let Some(segment) = segment else {
            continue;
        };
        if !asked.holds_street(segment) {
            errors.push("setup.seals: selected street leaves the authored extent".to_owned());
            continue;
        }
        if !seals::may_seal(whole, day.spec, day.streets.walk(), segment) {
            errors.push(
                "setup.seals: requires a production off-route, non-home, non-spine street"
                    .to_owned(),
            );
            continue;
        }
        let Some(candidate) = seals::candidate_named(&written(entry.get("candidate"))) else {
            continue;
        };
        let has_trees = lined.has(&segment.key());
        let number = day.spec.day_number();
        if !seals::offers(
            rows,
            &candidate,
            number,
            has_trees,
            whole.is_a_precinct(segment),
        ) {
            errors.push("setup.seals: candidate is unavailable on this day or street".to_owned());
            continue;
        }
        let ground = SealGround {
            rows,
            city: CityNow { map: whole, today },
            walk: day.streets.walk(),
            trees: &trees,
        };
        let keeps_open = !day.spec.seals_off_the_main_road();
        let (sited, pit) =
            seals::seal_street(ground, segment, &candidate, keeps_open, region.wall_plans());
        bodies.extend(sited.bodies().iter().cloned());
        emptied.extend(pit);
        sited.stand_whole(whole, today);
    }
    today.set_seal_tree_pits(&emptied);
    bodies
}

/// The army column the file asks for, where the whole formation stands in the main road's lane.
fn column(asked: &Asked<'_>, now: CityNow<'_>, errors: &mut Vec<String>) -> Option<(Vec2, f64)> {
    let column = asked.setup.get("column")?;
    let at = asked.position(column.get("at"), errors)?;
    let going = if text(column, "direction") == "north" {
        -1.0
    } else {
        1.0
    };
    if !ResistanceHappenings::column_fits_at(now, at, going) {
        errors.push(
            "setup.column.at must fit the actual main-road lane and whole formation".to_owned(),
        );
        return None;
    }
    Some((at, going))
}

fn posters(asked: &Asked<'_>, errors: &mut Vec<String>) -> Vec<(Cell, poster_art::Kind)> {
    let mut hung: Vec<(Cell, poster_art::Kind)> = Vec::new();
    let grid = asked.city.map().grid();
    for entry in list(asked.setup, "posters") {
        // Anything refused, a sheet before this one or the column, ends the posters.
        let at = asked.position(entry.get("at"), errors);
        let (Some(at), true) = (at, errors.is_empty()) else {
            return hung;
        };
        let tile = grid.tile_at(at);
        let is_free =
            asked.day.poster_walls.contains(&tile) && !hung.iter().any(|(taken, _)| *taken == tile);
        let is_there = asked.holds(at) && grid.middle_of(tile).is_equal_approx(at);
        match words::poster(&written(entry.get("kind"))) {
            Some((kind, _)) if is_free && is_there => hung.push((tile, kind)),
            _ => errors.push(
                "poster must name a distinct production wall cell inside the scene".to_owned(),
            ),
        }
    }
    hung
}

#[cfg(test)]
mod tests;
