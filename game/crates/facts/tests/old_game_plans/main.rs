//! Holds a plan of an event, the ground of its body and the rules of placing to what the old game answered, to the bit.
//!
//! `game/recordings/facts/plans.gd` asked it and wrote `answers.txt`; the README there says how a larger set is asked.
//! `PLAN_ANSWERS` names a file of answers to be held to in place of the small one. A line is a plan: here it is made
//! again from its first words, answered by the new game, and compared answer by answer in the old one's order.
//!
//! `rules.rs` holds what a plan asks of the city's map to what the old game answered on cities it made.

mod rules;

use std::rc::Rc;

use base::{
    Cell, CellRect, CitySizes, GroundRule, Rect, StreetKind, StreetLattice, TileGrid, Vec2,
};
use facts::*;
use rows::{EventCatalogue, EventDef};

/// What the old map said of the tiles a stance asks of.
struct AskedMap {
    lattice: Rc<StreetLattice>,
    rule: GroundRule,
    tiles: Vec<AskedTile>,
}

struct AskedTile {
    tile: Cell,
    offsets: Cell,
    inward: Cell,
    is_carriageway: bool,
    alley: CellRect,
    paved_up: bool,
    paved_across: bool,
}

impl AskedTile {
    fn read(word: &str) -> Self {
        let n: Vec<i32> = word.split(',').map(|n| n.parse().unwrap()).collect();
        Self {
            tile: Cell::new(n[0], n[1]),
            offsets: Cell::new(n[2], n[3]),
            inward: Cell::new(n[4], n[5]),
            is_carriageway: n[6] == 1,
            alley: CellRect::new(n[7], n[8], n[9], n[10]),
            paved_up: n[11] == 1,
            paved_across: n[12] == 1,
        }
    }
}

impl AskedMap {
    fn at(&self, tile: Cell) -> &AskedTile {
        self.tiles
            .iter()
            .find(|asked| asked.tile == tile)
            .unwrap_or_else(|| panic!("the old stance never asked of {tile:?}"))
    }
}

impl WorldMap for AskedMap {
    fn blocked(&self) -> &BlockedLayer {
        unreachable!("no stance asks who is in the way")
    }
    fn fixtures(&self) -> &CityFixtures {
        unreachable!("no stance asks of fixtures")
    }
    fn grid(&self) -> &TileGrid {
        self.lattice.grid()
    }
    fn ground_rule(&self) -> &GroundRule {
        &self.rule
    }
    fn size_in_tiles(&self) -> Cell {
        self.lattice.map_tiles()
    }
    fn is_walkable(&self, _: Cell) -> bool {
        unreachable!("no stance asks where she walks")
    }
    fn walk_tiles(&self) -> &[u8] {
        unreachable!("no stance asks where she walks")
    }
    fn walkable_lut(&self) -> &[u8] {
        unreachable!("no stance asks where she walks")
    }
    fn ground_lets(&self, _: Cell, _: i64) -> bool {
        unreachable!("no stance asks where she walks")
    }
    fn is_open_to_sight(&self, _: i64, _: i64) -> bool {
        unreachable!("no stance looks for a wall")
    }
    fn world_to_tile(&self, at: Vec2) -> Cell {
        self.grid().tile_at(at)
    }
    fn lattice(&self) -> Option<&StreetLattice> {
        Some(&self.lattice)
    }
    fn is_carriageway(&self, tile: Cell) -> bool {
        self.at(tile).is_carriageway
    }
    fn sidewalk_inward(&self, tile: Cell) -> Cell {
        self.at(tile).inward
    }
    fn corridor_offsets(&self, tile: Cell) -> Cell {
        self.at(tile).offsets
    }
    fn street_kind_at(&self, vertical: bool, tile: Cell) -> StreetKind {
        let asked = self.at(tile);
        if if vertical {
            asked.paved_up
        } else {
            asked.paved_across
        } {
            StreetKind::Pedestrian
        } else {
            StreetKind::Ordinary
        }
    }
    fn alley_at(&self, tile: Cell) -> CellRect {
        self.at(tile).alley
    }
}

fn yes(value: bool) -> &'static str {
    if value { "1" } else { "0" }
}

fn bits(value: f64) -> String {
    format!("{:016x}", value.to_bits())
}

fn place(value: Vec2) -> String {
    format!("{:08x}{:08x}", value.x.to_bits(), value.y.to_bits())
}

fn read_place(word: &str) -> Vec2 {
    let part = |at: usize| f32::from_bits(u32::from_str_radix(&word[at..at + 8], 16).unwrap());
    Vec2 {
        x: part(0),
        y: part(8),
    }
}

fn area(value: Rect) -> String {
    place(value.position) + &place(value.size)
}

/// A ground as Rust writes it, whose numbers come out different where one bit of them does. Its rectangles are handed out to
/// nobody, so the old one's words are made a ground too and both are compared this way.
fn ground(value: &ShutGround) -> String {
    format!("{value:?}").replace(' ', "")
}

/// An old answer as this side says it: a ground's words made a ground, everything else as it stands.
fn as_said(old: &str) -> String {
    const GROUNDS: [&str; 5] = [
        "shut_ground",
        "body_ground",
        "standing_ground",
        "covers",
        "ground_of",
    ];
    let (name, mut words) = old.split_once('=').expect("an answer has a name");
    if !GROUNDS.contains(&name) {
        return old.to_string();
    }
    let (mut discs, mut rects) = (Vec::new(), Vec::new());
    while !words.is_empty() {
        let (first, second) = (read_place(&words[1..]), read_place(&words[17..]));
        if words.starts_with('d') {
            discs.push(base::Disc::new(first, second.x()));
        } else {
            rects.push(Rect::at(first, second));
        }
        words = &words[33..];
    }
    format!("{name}={}", ground(&ShutGround::new(&discs, &rects)))
}

/// The answers of one plan, each `name=value`.
struct Said(Vec<String>);

impl Said {
    fn say(&mut self, name: &str, value: impl AsRef<str>) {
        self.0.push(format!("{name}={}", value.as_ref()));
    }
}

/// The row a line names, at its level of heat.
fn a_row(rows: &EventCatalogue, id: &str, level: &str) -> Rc<EventDef> {
    let row = rows.by_id(id).expect("a row of the catalogue");
    match level.parse().expect("a level is a number") {
        0 => row,
        level => rows.heated(&row, level),
    }
}

/// The plan of `row` that five words make: where, its route, the way it faces, its role and the part it stands in.
fn a_plan(row: &Rc<EventDef>, words: &[&str]) -> EventPlan {
    let path: Vec<Vec2> = (0..(words[1].len() - 1) / 16)
        .map(|at| read_place(&words[1][1 + at * 16..]))
        .collect();
    let mut plan = EventPlan::new(row, read_place(words[0]), &path);
    plan.face(read_place(words[2]));
    let roles = [
        base::BlockerRole::None,
        base::BlockerRole::Wall,
        base::BlockerRole::Friction,
        base::BlockerRole::SetPiece,
    ];
    plan.give_role(roles[words[3].parse::<usize>().unwrap()]);
    match words[4] {
        "1" => plan.stand_as_a_door(),
        "2" => plan.stand_in_the_wall(),
        "3" => plan.stand_as_a_seal(),
        "4" => plan.stand_as_a_mast("mast_1"),
        "5" => plan.make_permanent(),
        _ => {}
    }
    plan
}

fn say_the_plan(said: &mut Said, plan: &EventPlan) {
    said.say("body_at", place(plan.body_at()));
    said.say("version", plan.version().to_string());
    said.say("obstructs", yes(plan.obstructs()));
    said.say("stands_on_its_ground", yes(plan.stands_on_its_ground()));
    said.say("shuts_a_rectangle", yes(plan.shuts_a_rectangle()));
    said.say("fixed_part", yes(plan.is_a_fixed_part()));
    said.say(
        "counts_against_the_line",
        yes(plan.counts_against_the_line()),
    );
    said.say("walks_a_beat", yes(plan.walks_a_beat()));
    said.say("keeps_its_field_clear", yes(plan.keeps_its_field_clear()));
    said.say("keeps_ground_clear", yes(plan.keeps_ground_clear_of_it()));
    said.say("clearance", bits(plan.clearance(10.0)));
    said.say("blocking_radius", bits(plan.blocking_radius()));
    said.say("rests_for", bits(plan.rests_for()));
    said.say("bounds", area(plan.bounds()));
    said.say("reach_box", area(plan.reach_box(40.0)));
    said.say(
        "flock_ground",
        area(plan.flock_ground(EventPlan::AMBIENT_ROOM)),
    );
    said.say("shut_ground", ground(plan.shut_ground()));
    said.say("body_ground", ground(plan.body_ground()));
    said.say("standing_ground", ground(&plan.standing_ground()));
}

fn say_round_it(said: &mut Said, plan: &EventPlan, asked: &str) {
    let word = asked.strip_prefix("round=").unwrap();
    let rect = Rect::at(read_place(word), read_place(&word[16..]));
    let at = rect.position;
    said.0.push(asked.to_string());
    said.say("distance_from", bits(plan.distance_from(at)));
    said.say(
        "streaming_distance",
        bits(PlanToday::of(plan).streaming_distance_from(plan, at)),
    );
    let says = [
        plan.keeps_her_off(at),
        plan.denies(at, 60.0),
        plan.reaches(rect),
        plan.spoils(rect),
        plan.reach_touches(rect, 30.0),
        plan.goes_over(rect),
        plan.is_loud_on(rect),
    ];
    said.say("says", says.map(yes).concat());
}

fn say_the_stance(said: &mut Said, map: &dyn WorldMap, plan: &EventPlan) {
    let stance = BodyStance::of_plan(map, plan);
    said.say("center", place(stance.center()));
    said.say(
        "lies",
        yes(stance.lies_vertically()).to_string() + yes(stance.runs_up()),
    );
    said.say(
        "sidewalk_place",
        (stance.sidewalk_place() as i64).to_string(),
    );
    said.say("parked_ground", area(stance.parked_ground()));
    said.say("footprint", area(stance.footprint()));
    said.say("backs_in_over", area(stance.backs_in_over()));
    said.say("row_on_the_road", area(stance.row_on_the_road()));
    said.say("covers", ground(&stance.ground_it_covers()));
    said.say("spine", place(stance.spine_along(plan.faces())));
    let none = || "-".to_string();
    said.say(
        "filling",
        stance
            .filling_picture()
            .map_or_else(none, |one| one.picture()),
    );
    said.say(
        "loop",
        stance
            .street_loop()
            .map_or_else(none, |one| one.shadow().to_string()),
    );
    for piece in stance.pieces() {
        let shape = piece.ground_shape();
        let stands = place(piece.center()) + &place(piece.axis());
        said.say(
            "piece",
            stands + yes(shape.is_rect()) + &bits(shape.reach()),
        );
    }
    for piece in stance.round_the_origin() {
        said.say(
            "round_the_origin",
            place(piece.center()) + &place(piece.axis()),
        );
    }
    let lanes = stance.lanes_beside_it_she_cannot_pass(map);
    let lanes: String = lanes
        .iter()
        .map(|lane| format!("{},{};", lane.x, lane.y))
        .collect();
    said.say("lanes", lanes);
    let shut = ground_of(map, plan, plan.body_at(), plan.blocking_radius());
    said.say("ground_of", ground(&shut));
    said.say(
        "unplanned_heading",
        place(unplanned_heading(map, plan.row(), plan.placed_at())),
    );
}

#[test]
fn a_plan_answers_as_the_old_game_did() {
    let small = include_str!("answers.txt").to_string();
    let answers =
        std::env::var("PLAN_ANSWERS").map_or(small, |path| std::fs::read_to_string(path).unwrap());
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut before: Vec<EventPlan> = Vec::new();
    let mut plans = 0;
    let mut differ: Vec<String> = Vec::new();
    for (number, line) in answers.lines().enumerate() {
        let words: Vec<&str> = line.split(' ').collect();
        let mut said = Said(Vec::new());
        let asked = match words[0] {
            "city" => {
                before.clear();
                continue;
            }
            "marks" => {
                said.say("near", bits(mark_reach(&lattice)));
                for ring in mark_rings(&lattice) {
                    said.say("ring", bits(ring));
                }
                &words[1..]
            }
            "row" => {
                let row = rows.by_id(words[1]).expect("a row of the catalogue");
                said.say("grown", bits(reach_with_the_growth(&row)));
                &words[2..]
            }
            _ => {
                let plan = a_plan(&a_row(&rows, words[1], words[2]), &words[3..8]);
                let map = AskedMap {
                    lattice: Rc::clone(&lattice),
                    rule: lattice.ground_rule(),
                    tiles: words[8..10]
                        .iter()
                        .map(|word| AskedTile::read(word))
                        .collect(),
                };
                say_the_plan(&mut said, &plan);
                for round in words.iter().filter(|word| word.starts_with("round=")) {
                    say_round_it(&mut said, &plan, round);
                }
                say_the_stance(&mut said, &map, &plan);
                let near = &before[before.len().saturating_sub(8)..];
                for other in near.iter().rev() {
                    said.say("gap", bits(plan.gap_to(other)));
                    said.say("shares", yes(plan.shares_ground_with(other)));
                }
                said.say("room", bits(room_around(&plan, near)));
                before.push(plan);
                plans += 1;
                &words[10..]
            }
        };
        // Whether it ends at its house's corners is asked of the whole map, whose own proof asks it.
        let asked: Vec<&&str> = asked
            .iter()
            .filter(|word| !word.starts_with("corners="))
            .collect();
        assert_eq!(
            asked.len(),
            said.0.len(),
            "line {}: how much is answered",
            number + 1
        );
        for (old, new) in asked.iter().zip(&said.0) {
            let old = &as_said(old);
            if old != new {
                differ.push(format!(
                    "line {} {} {}: the old game {old}, here {new}",
                    number + 1,
                    words[1],
                    words[2]
                ));
            }
        }
    }
    assert!(plans >= 40, "only {plans} plans were asked");
    assert!(
        differ.is_empty(),
        "{} answers of {plans} plans differ, the first:\n{}",
        differ.len(),
        differ[..differ.len().min(30)].join("\n")
    );
}
