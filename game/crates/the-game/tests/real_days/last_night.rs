//! **The dark city of the last night on made cities**: both ways out stay open past everything that stands, and nothing of it
//! stands where it may not. Walked as ground: from her side door over every place her middle fits, so what is held is the
//! whole walk and not the few steps a scripted one would take.
//!
//! Carried from the old `tests/finale_rig.gd` (`test_finale_a` and `_b`). Without `OLD_SWEEPS=all` the recorded city's
//! number, two others and the player's own seed are asked with the game's bag, and one with the bag that draws twice a street.

use crate::rig;
use base::floats::{ceili, floori, roundi};
use base::{Cell, CellRect, CityExit, GroundShape, TileType, Vec2, tuning};
use escape_building::EscapeRoute;
use facts::{BodyStance, CityNow, EventPlan, WorldMap as _};
use the_game::Play;

/// How far apart, in px, the places are that her middle is asked about.
const PITCH: f64 = 8.0;

/// The rows the walk's bag holds.
const OF_THE_BAG: [&str; 4] = [
    "military_convoy",
    "abduction",
    "roadblock",
    "finale_explosion",
];

/// The city's numbers and the bags asked about.
fn nights() -> Vec<(i64, &'static str)> {
    if rig::is_the_large_set_asked_for() {
        let seeds = [
            4242, 1, 77, 9001, 5, 1234, 31337, 808, 23, 6, 27, 4216201080,
        ];
        ["E", "C", "D"]
            .into_iter()
            .flat_map(|bag| seeds.map(|seed| (seed, bag)))
            .collect()
    } else {
        vec![
            (4242, "E"),
            (1, "E"),
            (31337, "E"),
            (4216201080, "E"),
            (77, "C"),
        ]
    }
}

/// The last night's streets of a city and a run of that number, with her before her side door.
fn night(seed: i64, bag: &str) -> Play {
    rig::play(seed, seed, &format!("start-escape=city&escape-bag={bag}"))
}

fn plans(play: &Play) -> impl Iterator<Item = &EventPlan> {
    play.events().plans().plans().iter()
}

/// One solid piece of something that stands for the whole walk.
struct Held {
    center: Vec2,
    shape: GroundShape,
    axis: Vec2,
}

impl Held {
    fn rounding(&self) -> f64 {
        if self.shape.is_rect() {
            0.0
        } else {
            self.shape.rounding_radius()
        }
    }

    fn keeps_her_off(&self, at: Vec2) -> bool {
        let offset = at - self.center;
        let across = Vec2::new(-self.axis.y(), self.axis.x());
        let local = Vec2::new(offset.dot(self.axis), offset.dot(across));
        self.shape.distance_to_spine(local) < self.rounding() + tuning::PLAYER_BODY_RADIUS
    }

    /// The box round its ground; a piece lies along its street or down it.
    fn ground(&self) -> base::Rect {
        let along_x = self.axis.y().abs() < 0.001;
        let along_y = self.axis.x().abs() < 0.001;
        let half = if along_x || along_y {
            let own = if self.shape.is_rect() {
                self.shape.rect_half_extents()
            } else if self.shape.is_segment() {
                Vec2::new(self.shape.spine_half_length(), 0.0)
            } else {
                Vec2::ZERO
            };
            let turned = if along_x {
                own
            } else {
                Vec2::new(own.y(), own.x())
            };
            turned + Vec2::new(self.rounding(), self.rounding())
        } else {
            Vec2::new(self.shape.reach(), self.shape.reach())
        };
        base::Rect::at(self.center - half, half * 2.0)
    }
}

/// The body of each placed plan and of what it leaves behind; what moves is traffic and has none.
fn pieces_of(city: CityNow<'_>, plan: &EventPlan) -> Vec<Held> {
    if !plan.is_placed() {
        return Vec::new();
    }
    let row = plan.row();
    [Some(row.clone()), row.left_behind()]
        .into_iter()
        .flatten()
        .filter(|row| !row.moves() && row.obstructs_within() > 0.0)
        .flat_map(|row| BodyStance::of(&city, &row, plan.placed_at(), plan.faces()).pieces())
        .map(|piece| Held {
            center: piece.center(),
            shape: *piece.ground_shape(),
            axis: piece.axis().normalized(),
        })
        .collect()
}

/// Where she may stand, asked over a grid of places.
struct Ground {
    size: Cell,
    shut: Vec<bool>,
}

impl Ground {
    /// The city's open ground: the tile under her middle and the four her body reaches are walkable.
    fn of(city: CityNow<'_>) -> Self {
        let world = city.world_size();
        let size = Cell::new(
            ceili(world.x() / PITCH) as i32 + 1,
            ceili(world.y() / PITCH) as i32 + 1,
        );
        let tiles = city.map.size_in_tiles();
        let open: Vec<bool> = CellRect::at(Cell::ZERO, tiles)
            .cells()
            .map(|tile| city.is_walkable(tile) && !city.today.is_closed(tile))
            .collect();
        let is_open = |at: Vec2| {
            let tile = city.world_to_tile(at);
            city.in_bounds(tile) && open[(tile.y * tiles.x + tile.x) as usize]
        };
        let reach = tuning::PLAYER_BODY_RADIUS - 1.0;
        let (east, south) = (Vec2::new(reach, 0.0), Vec2::new(0.0, reach));
        let shut = CellRect::at(Cell::ZERO, size)
            .cells()
            .map(|place| {
                let at = place.to_vec2() * PITCH;
                ![at, at + east, at - east, at + south, at - south]
                    .into_iter()
                    .all(is_open)
            })
            .collect();
        Self { size, shut }
    }

    fn index(&self, place: Cell) -> Option<usize> {
        CellRect::at(Cell::ZERO, self.size)
            .has_cell(place)
            .then(|| (place.y * self.size.x + place.x) as usize)
    }

    /// Shuts every place within `reach` of `center` that `keeps_off` says she cannot take.
    fn shut_round(&mut self, center: Vec2, reach: f64, keeps_off: impl Fn(Vec2) -> bool) {
        let low = |at: f64| floori((at - reach) / PITCH) as i32;
        let high = |at: f64| ceili((at + reach) / PITCH) as i32;
        for y in low(center.y())..=high(center.y()) {
            for x in low(center.x())..=high(center.x()) {
                let place = Cell::new(x, y);
                if let Some(index) = self.index(place) {
                    self.shut[index] |= keeps_off(place.to_vec2() * PITCH);
                }
            }
        }
    }

    fn stand(&mut self, held: &Held) {
        let reach = held.shape.reach() + tuning::PLAYER_BODY_RADIUS;
        self.shut_round(held.center, reach, |at| held.keeps_her_off(at));
    }

    /// The ways out she cannot walk to from `from`, joined four ways.
    fn cut_off(&self, from: Vec2, ways_out: &[(CityExit, Vec2)]) -> Vec<CityExit> {
        let place = |at: Vec2| {
            Cell::new(
                roundi(at.x() / PITCH) as i32,
                roundi(at.y() / PITCH) as i32,
            )
        };
        let mut reached = vec![false; self.shut.len()];
        let mut open = vec![place(from)];
        while let Some(here) = open.pop() {
            for step in [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN] {
                let next = here + step;
                if let Some(index) = self.index(next)
                    && !reached[index]
                    && !self.shut[index]
                {
                    reached[index] = true;
                    open.push(next);
                }
            }
        }
        let is_reached = |at: Vec2| {
            let near = CellRect::new(place(at).x - 2, place(at).y - 2, 5, 5);
            near.cells()
                .any(|place| self.index(place).is_some_and(|index| reached[index]))
        };
        ways_out
            .iter()
            .filter(|(_, at)| !is_reached(*at))
            .map(|(exit, _)| *exit)
            .collect()
    }
}

fn ways_out(play: &Play) -> Vec<(CityExit, Vec2)> {
    let thresholds = EscapeRoute::thresholds(play.city().now().map);
    thresholds.iter().map(|(exit, at)| (*exit, *at)).collect()
}

/// From her side door both ways out are walked to past every body, and past the reach of everything that stands and ends
/// the day: a sidewalk kept open past a body but not past its guard's catch is a walk that ends the section.
#[test]
fn both_ways_out_are_walked_to_past_everything_that_stands() {
    let mut failed = Vec::new();
    for (seed, bag) in nights() {
        let play = night(seed, bag);
        let city = play.city().now();
        let ways = ways_out(&play);
        assert_eq!(ways.len(), 2, "city {seed}");
        let from = EscapeRoute::side_door(city.map);
        let mut ground = Ground::of(city);
        let mut bodies = 0;
        for held in plans(&play).flat_map(|plan| pieces_of(city, plan)) {
            ground.stand(&held);
            bodies += 1;
        }
        assert!(bodies > 20, "city {seed}: {bodies} bodies stand");
        for exit in ground.cut_off(from, &ways) {
            failed.push(format!("city {seed}, bag {bag}: a body cuts {exit:?}"));
        }
        let mut catches = 0;
        for plan in plans(&play).filter(|plan| plan.is_placed()) {
            let reach = plan.catch_shuts_within();
            if reach > 0.0 {
                catches += 1;
                let center = BodyStance::of_plan(&city, plan).center();
                ground.shut_round(center, reach, |at| at.distance_to(center) <= reach);
            }
        }
        assert!(catches > 0, "city {seed}: something stands that catches");
        for exit in ground.cut_off(from, &ways) {
            failed.push(format!("city {seed}, bag {bag}: a catch cuts {exit:?}"));
        }
    }
    assert!(failed.is_empty(), "{failed:#?}");
}

/// Nothing stands where she comes out: no body she would be inside, and no field that would put the mark over her head at
/// her first step.
#[test]
fn nothing_reaches_the_ground_she_comes_out_on() {
    let (mut lethal, mut failed) = (0, Vec::new());
    for (seed, bag) in nights() {
        let play = night(seed, bag);
        let her = play.day().her().now().place;
        assert_eq!(her, EscapeRoute::side_door(play.city().now().map));
        for plan in plans(&play).filter(|plan| plan.is_placed()) {
            let row = plan.row();
            let off = plan.placed_at().distance_to(her);
            let left = row.left_behind().map_or(0.0, |row| row.obstructs_within());
            let body = row.obstructs_within().max(left);
            if body > 0.0 && off <= body + tuning::PLAYER_BODY_RADIUS {
                failed.push(format!("city {seed}: {} stands on her", row.id()));
            }
            if row.ends_the_day() {
                lethal += 1;
                if off <= row.heard_within() {
                    let id = row.id();
                    failed.push(format!("city {seed}: {id} {off:.0} px off reaches her"));
                }
            }
        }
    }
    assert!(lethal > 0, "rows that end the day are placed");
    assert!(failed.is_empty(), "{failed:#?}");
}

/// No body of the night's, a seal's or an event's, stands on a house; nothing stands in a street tree, but for a seal that
/// could not step aside of one without shutting a way out, which is rare.
#[test]
fn nothing_stands_on_a_house_and_hardly_anything_in_a_tree() {
    let mut failed = Vec::new();
    for (seed, bag) in nights() {
        let play = night(seed, bag);
        let city = play.city().now();
        let trees = city.map.fixtures().refused_tiles();
        let (mut in_a_tree, mut placed) = (0, 0);
        for plan in plans(&play).filter(|plan| plan.is_placed()) {
            placed += 1;
            let tile = city.world_to_tile(plan.placed_at());
            if trees.has(&tile) {
                in_a_tree += 1;
                if !plan.is_a_fixed_part() {
                    let id = plan.row_id();
                    failed.push(format!("city {seed}: {id} stands in a tree at {tile:?}"));
                }
            }
            for held in pieces_of(city, plan) {
                let ground = held.ground().grow(-0.5);
                let low = city.world_to_tile(ground.position);
                let high = city.world_to_tile(ground.end());
                let under = CellRect::new(low.x, low.y, high.x - low.x + 1, high.y - low.y + 1);
                let is_a_house = |tile: Cell| {
                    city.in_bounds(tile) && city.tile_at(tile) == TileType::Building
                };
                if under.cells().any(is_a_house) {
                    let id = plan.row_id();
                    failed.push(format!("city {seed}: {id} at {tile:?} reaches over a house"));
                }
            }
        }
        assert!(
            in_a_tree * 20 < placed,
            "city {seed}: {in_a_tree} of {placed} in a tree"
        );
    }
    assert!(failed.is_empty(), "{failed:#?}");
}

/// The bag's rows stand on ground a day would offer them: none on her home block, in a house, or on a junction's corner.
#[test]
fn the_bags_rows_stand_on_a_days_ground() {
    let (mut asked, mut failed) = (0, Vec::new());
    for (seed, bag) in nights() {
        let play = night(seed, bag);
        let city = play.city().now();
        for plan in plans(&play).filter(|plan| plan.is_placed()) {
            if !OF_THE_BAG.contains(&plan.row_id().as_str()) {
                continue;
            }
            asked += 1;
            let tile = city.world_to_tile(plan.placed_at());
            let network = city.map.street_network();
            let is_on_a_corner =
                city.map.is_street(tile) && network.segment_containing(tile).is_none();
            if city.map.is_on_home_block(tile) || !city.is_walkable(tile) || is_on_a_corner {
                failed.push(format!("city {seed}: {} at {tile:?}", plan.row_id()));
            }
        }
    }
    assert!(asked > 20, "{asked} rows of the bag stand");
    assert!(failed.is_empty(), "{failed:#?}");
}

/// The whole walk draws from one bag, and a couple of full bags come out of it: the trucks and vans owed to what is sent
/// ahead of her and the roadblocks and explosions placed are marbles taken from it.
#[test]
fn a_night_draws_at_least_two_full_bags() {
    let marbles: i64 = rows::day_spec::ESCAPE_BAGS
        .iter()
        .find(|(name, _)| *name == rows::day_spec::DEFAULT_ESCAPE_BAG)
        .map(|(_, marbles)| marbles.iter().map(|(_, count)| count).sum())
        .expect("the game's bag");
    let (mut drawn, mut cities) = (0, 0);
    for (seed, bag) in nights() {
        if bag != rows::day_spec::DEFAULT_ESCAPE_BAG {
            continue;
        }
        let play = night(seed, bag);
        cities += 1;
        let of_the_bag = |plan: &&EventPlan| OF_THE_BAG.contains(&plan.row_id().as_str());
        drawn += plans(&play).filter(of_the_bag).count() as i64;
    }
    assert!(
        drawn >= 2 * marbles * cities,
        "{drawn} rows of a bag of {marbles} over {cities} cities"
    );
}
