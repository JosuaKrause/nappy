//! What a day changes in the city, beside the old game's own answers, to the bit: the cities of
//! `game/recordings/facts/days.gd`, read here into a `CityMap`, and every question it asked, asked again.
//!
//! The file holds a city, then what the old game answered over it. Everything the old game chose (the seed, the day,
//! the calm areas she used, the streets asked about, the doors) stands in the file, so nothing is drawn here. A
//! number is compared by its bits. `OLD_GAME_ANSWERS` names another folder than the checked-in one.

mod holds;

use base::{
    BlockCause, BlockPurpose, Cell, CellRect, CitySizes, Rect, RunTrace, StreetId, StreetLattice,
    StreetSide, Vec2,
};
use facts::{
    BlockLayout, BlockPlan, CalmArea, CityDraft, CityFacts, CityMap, CityNow, CityState, Closed,
    ClosureKind, DawnWishes, Monument, PlanStep, PrecinctSpan, RoadClosure, RoadDugUp,
    StreetSpread, Today,
};
use rows::{EventCatalogue, Fixture, fixture::Kind};
use std::fmt::Debug;
use std::path::PathBuf;
use std::rc::Rc;

const PURPOSES: [BlockPurpose; 12] = [
    BlockPurpose::Park,
    BlockPurpose::Forest,
    BlockPurpose::QuietSquare,
    BlockPurpose::Courtyard,
    BlockPurpose::Residential,
    BlockPurpose::Commercial,
    BlockPurpose::Industrial,
    BlockPurpose::Civic,
    BlockPurpose::Requisitioned,
    BlockPurpose::BoardedUp,
    BlockPurpose::BurntOut,
    BlockPurpose::BigBuilding,
];
const CAUSES: [BlockCause; 4] = [
    BlockCause::Scheduled,
    BlockCause::Fire,
    BlockCause::Military,
    BlockCause::Taken,
];
const MONUMENTS: [Monument; 3] = [Monument::None, Monument::Statue, Monument::Fountain];
const KINDS: [Kind; 12] = [
    Kind::StreetTree,
    Kind::StreetLamp,
    Kind::SideLamp,
    Kind::TrafficLight,
    Kind::WalkLight,
    Kind::Hydrant,
    Kind::Mailbox,
    Kind::RelayBox,
    Kind::NewsBoxes,
    Kind::BikeStand,
    Kind::Bicycle,
    Kind::Bin,
];
const SIDES: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// The bytes of the old game's answers, read in the order they were written.
struct Old<'a> {
    rest: &'a [u8],
}

impl Old<'_> {
    fn take<const N: usize>(&mut self) -> [u8; N] {
        let (front, back) = self.rest.split_at(N);
        self.rest = back;
        front.try_into().expect("as long as asked")
    }

    fn whole(&mut self) -> i64 {
        i64::from_le_bytes(self.take())
    }

    fn count(&mut self) -> usize {
        usize::try_from(self.whole()).expect("a count")
    }

    fn yes(&mut self) -> bool {
        self.take::<1>() != [0]
    }

    fn number(&mut self) -> f64 {
        f64::from_le_bytes(self.take())
    }

    fn place(&mut self) -> Vec2 {
        let x = f32::from_le_bytes(self.take());
        let y = f32::from_le_bytes(self.take());
        Vec2 { x, y }
    }

    fn places(&mut self) -> Vec<Vec2> {
        let count = u32::from_le_bytes(self.take()) as usize;
        (0..count).map(|_| self.place()).collect()
    }

    fn cell(&mut self) -> Cell {
        let x = i32::from_le_bytes(self.take());
        let y = i32::from_le_bytes(self.take());
        Cell::new(x, y)
    }

    fn cells(&mut self) -> Vec<Cell> {
        let count = self.count();
        (0..count).map(|_| self.cell()).collect()
    }

    fn rect(&mut self) -> CellRect {
        let position = self.cell();
        CellRect::at(position, self.cell())
    }

    fn rects(&mut self) -> Vec<CellRect> {
        let count = self.count();
        (0..count).map(|_| self.rect()).collect()
    }

    fn key(&mut self) -> StreetId {
        let junction = self.cell();
        StreetId {
            junction,
            runs_up: self.whole() == 1,
        }
    }

    fn keys(&mut self) -> Vec<StreetId> {
        let count = self.count();
        (0..count).map(|_| self.key()).collect()
    }

    fn text(&mut self) -> String {
        let length = u32::from_le_bytes(self.take()) as usize;
        let (front, back) = self.rest.split_at(length);
        self.rest = back;
        String::from_utf8(front.to_vec()).expect("text")
    }

    /// The distinct rows of the grid, each a text of runs (a type and a length a run), then which row each is.
    fn tiles(&mut self) -> Vec<u8> {
        let rows: Vec<Vec<u8>> = (0..self.count())
            .map(|_| {
                let runs: Vec<char> = self.text().chars().collect();
                runs.chunks(2)
                    .flat_map(|run| {
                        let kind = run[0] as u8 - b'A';
                        std::iter::repeat_n(kind, run[1] as usize - 33)
                    })
                    .collect()
            })
            .collect();
        self.text()
            .chars()
            .flat_map(|row| rows[row as usize - 33].iter().copied())
            .collect()
    }
}

/// What differed, and how much was compared.
#[derive(Default)]
struct Faults {
    city: String,
    found: Vec<String>,
    compared: usize,
}

impl Faults {
    /// Notes a difference between the old answer and ours. Numbers are compared by their bits through `Debug`, which
    /// writes each number apart from every other one.
    fn same<T: Debug>(&mut self, what: &str, old: T, new: T) {
        self.compared += 1;
        let (old, new) = (format!("{old:?}"), format!("{new:?}"));
        if old != new && self.found.len() < 40 {
            let at = old
                .chars()
                .zip(new.chars())
                .take_while(|(one, other)| one == other)
                .count();
            let near = |text: &str| {
                text.chars()
                    .skip(at.saturating_sub(40))
                    .take(160)
                    .collect::<String>()
            };
            self.found.push(format!(
                "{}: {what}:\n  old {}\n  new {}",
                self.city,
                near(&old),
                near(&new)
            ));
        }
    }
}

fn rect_of_float(old: &mut Old<'_>) -> Rect {
    let position = old.place();
    Rect::at(position, old.place())
}

/// The city the old game generated, built from the facts it wrote.
fn city(old: &mut Old<'_>, lattice: &StreetLattice) -> (CityMap, Vec<Cell>) {
    let size = old.cell();
    let mut facts = CityFacts::nothing_laid(size);
    facts.tiles = old.tiles();
    facts.main_road = old.whole();
    facts.home_block = old.cell();
    facts.home_rect = old.rect();
    facts.seed = old.whole();
    for _ in 0..old.count() {
        let block = old.cell();
        let steps: Vec<(BlockPurpose, i64, BlockCause)> = (0..old.count())
            .map(|_| {
                let purpose = PURPOSES[old.count()];
                let day = old.whole();
                (purpose, day, CAUSES[old.count()])
            })
            .collect();
        let mut plan = BlockPlan::of(steps[0].0);
        for &(purpose, day, cause) in &steps[1..] {
            plan.append_step(&PlanStep::new(purpose, day, cause));
        }
        let forced = old.whole();
        if forced > 0 {
            plan.force_open_on(forced);
        }
        facts.block_plans.insert(block, plan);
    }
    for _ in 0..old.count() {
        let block = old.cell();
        let mut layout = BlockLayout::new();
        let open = old.rect();
        let playground = old.rect();
        let square = old.rect();
        let alley = old.rect();
        let passages = old.rects();
        let monument = old.rect();
        let kind = MONUMENTS[old.count()];
        if open.has_area() {
            layout.carve_open_ground(open);
        }
        if playground.has_area() {
            layout.carve_playground(playground);
        }
        if square.has_area() {
            layout.carve_square(square);
        }
        if alley.has_area() {
            layout.carve_alley(alley);
        }
        for passage in passages {
            layout.carve_passage(passage);
        }
        if monument.has_area() {
            layout.carve_monument(monument, kind);
        }
        facts.block_layouts.insert(block, layout);
    }
    for _ in 0..old.count() {
        let anchor = old.cell();
        facts.zones.insert(anchor, old.rect());
    }
    facts.precincts = (0..old.count())
        .map(|_| PrecinctSpan {
            runs_up: old.whole() == 1,
            corridor: old.whole(),
            from_block: old.whole(),
            to_block: old.whole(),
        })
        .collect();
    for key in old.keys() {
        facts.absent_streets.insert(key);
    }
    facts.building_lots = old.rects();
    facts.front_yards = old.rects();
    facts.alleys = old.rects();
    facts.squares = old.rects();
    facts.courtyards = old.rects();
    let nowhere = StreetId {
        junction: Cell::ZERO,
        runs_up: false,
    };
    let fixtures: Vec<Fixture> = (0..old.count())
        .map(|_| {
            let kind = KINDS[old.count()];
            if kind == Kind::StreetTree {
                let place = old.place();
                let tile = lattice.grid().tile_at(place);
                return Fixture::new(kind, place, tile, nowhere, Vec2::ZERO);
            }
            let foot = rect_of_float(old);
            Fixture::on_a_side(
                kind,
                foot,
                &StreetSide::new(lattice, nowhere, 0),
                Cell::ZERO,
            )
        })
        .collect();
    let posts = old.cells();
    let mut draft = CityDraft::of_facts(facts, lattice, lattice.ground_rule());
    draft.lay_fixtures(facts::CityFixtures::new(&fixtures, lattice.grid()));
    (draft.finish(), posts)
}

/// The two dawns the old game made, and what the second left of the ground.
fn dawn(
    old: &mut Old<'_>,
    faults: &mut Faults,
    map: &CityMap,
    state: &CityState,
    day: i64,
) -> Today {
    let spent = old.cells();
    let fenced = old.cell();
    let fenced_act = old.whole();
    let act = old.whole();
    let mut today = Today::new(map);
    let quiet = DawnWishes {
        day,
        ..DawnWishes::default()
    };
    today.repaint(map, state, &quiet, &mut RunTrace::new());
    let wishes = DawnWishes {
        spent_calm: spent,
        fenced: (fenced.x >= 0).then_some((fenced, fenced_act)),
        act,
        day,
    };
    let mut trace = RunTrace::new();
    today.repaint(map, state, &wishes, &mut trace);
    let lines: Vec<String> = (0..old.count()).map(|_| old.text()).collect();
    let told: Vec<String> = trace
        .take()
        .into_iter()
        .map(|line| format!("{} {}", line.kind, line.text))
        .collect();
    faults.same("the dawn's lines", lines, told);
    let mut tiles = map.laid_tiles().to_vec();
    for change in old.cells() {
        tiles[change.x as usize] = change.y as u8;
    }
    faults.same("tile types", tiles, today.tile_types());
    faults.same("calm blocks", old.cells(), today.calm_blocks_now().to_vec());
    faults.same(
        "playgrounds",
        old.rects(),
        today.playground_rects().to_vec(),
    );
    faults.same("shut calm", old.cells(), today.shut_calm().to_vec());
    faults.same(
        "fenced park",
        old.cell(),
        today.fenced_park_block().unwrap_or(Cell::new(-1, -1)),
    );
    faults.same("fenced park's act", old.whole(), today.fenced_park_act());
    faults.same(
        "closed by the fence",
        old.cells(),
        today.closed_tile_set().iter().copied().collect::<Vec<_>>(),
    );
    let now = CityNow { map, today: &today };
    faults.same("calm summary", old.text(), now.calm_summary(state));
    let calm_tiles = now.calm_tiles();
    faults.same("calm tiles", old.count(), calm_tiles.len());
    let sum = calm_tiles.iter().fold(Cell::ZERO, |sum, &tile| sum + tile);
    faults.same("sum of the calm tiles", old.cell(), sum);
    let home = map.grid().tile_at(map.doorstep_world_position());
    let field = now.walk_field(home, &Default::default());
    let size = map.size_in_tiles();
    let rows_of_the_walk: Vec<Cell> = field
        .chunks(size.x as usize)
        .map(|row| {
            let sum = row.iter().sum::<i32>();
            let reached = row.iter().filter(|&&distance| distance >= 0).count();
            Cell::new(sum, reached as i32)
        })
        .collect();
    let old_rows: Vec<Cell> = (0..size.y).map(|_| old.cell()).collect();
    faults.same("the walk from the doorstep", old_rows, rows_of_the_walk);
    let areas: Vec<(Cell, CellRect, Vec<StreetId>)> = (0..old.count())
        .map(|_| {
            let block = old.cell();
            let rect = old.rect();
            (block, rect, old.keys())
        })
        .collect();
    let ours: Vec<(Cell, CellRect, Vec<StreetId>)> = now
        .calm_areas()
        .into_iter()
        .map(
            |CalmArea {
                 block,
                 rect,
                 access,
             }| {
                (
                    block,
                    rect,
                    access.iter().map(|street| street.key()).collect(),
                )
            },
        )
        .collect();
    faults.same("calm areas", areas, ours);
    today
}

fn closure(old: &mut Old<'_>, faults: &mut Faults, map: &CityMap, ours: &RoadClosure) {
    faults.same("summary words", old.text(), ours.summary_words());
    faults.same("barrier runs across", old.yes(), ours.barrier_runs_across());
    faults.same("how many tiles", old.count(), ours.tiles(map).len());
    let mouths = vec![old.rect(), old.rect()];
    faults.same("mouths", mouths, ours.mouth_rects());
    faults.same("mouth centers", old.places(), ours.mouth_centers(map));
    faults.same("cause center", old.place(), ours.cause_center(map));
    faults.same(
        "barrier width",
        old.number().to_bits(),
        ours.barrier_width(map).to_bits(),
    );
    faults.same("posts", old.places(), ours.posts(map));
}

fn edges(old: &mut Old<'_>, faults: &mut Faults, map: &CityMap, today: &Today) {
    faults.same(
        "how many calm blocks",
        old.count(),
        today.calm_blocks_now().len(),
    );
    for &block in today.calm_blocks_now() {
        faults.same("edge's block", old.cell(), block);
        let edge = map.calm_edge(block).expect("a calm block has an edge");
        faults.same("edge cells", old.cells(), edge.cells().to_vec());
        faults.same("edge frontage", old.cells(), edge.frontage().to_vec());
        faults.same("edge streets", old.keys(), edge.streets().to_vec());
        faults.same("edge junctions", old.cells(), edge.junctions().to_vec());
        faults.same("ways in", old.count(), edge.ways_in().len());
        for way in edge.ways_in() {
            for side in SIDES {
                let theirs: Vec<(CellRect, bool, bool)> = (0..old.count())
                    .map(|_| (old.rect(), old.yes(), old.yes()))
                    .collect();
                let mine: Vec<(CellRect, bool, bool)> = way
                    .openings_on(side)
                    .iter()
                    .map(|opening| {
                        (
                            opening.strip(),
                            opening.start_turns_a_corner(),
                            opening.end_turns_a_corner(),
                        )
                    })
                    .collect();
                faults.same("openings", theirs, mine);
            }
        }
        let mut theirs = Vec::new();
        loop {
            let junction = old.cell();
            if junction == Cell::new(-1, -1) {
                break;
            }
            theirs.push((junction, old.cells()));
        }
        let mine: Vec<(Cell, Vec<Cell>)> = (0..12)
            .flat_map(|y| (0..12).map(move |x| Cell::new(x, y)))
            .map(|junction| (junction, edge.end_cells_at(junction)))
            .filter(|(_, ends)| !ends.is_empty())
            .collect();
        faults.same("end cells", theirs, mine);
        let theirs: Vec<Cell> = edge.cells().iter().map(|_| old.cell()).collect();
        let mine: Vec<Cell> = edge
            .cells()
            .iter()
            .map(|&cell| edge.tile_inside_from(cell))
            .collect();
        faults.same("tile inside from", theirs, mine);
        for fence in facts::ParkFence::fence(map, block) {
            faults.same("a fence more", old.yes(), true);
            closure(old, faults, map, &fence);
            let Closed::Park(run) = fence.closed() else {
                panic!("a fence shuts a park");
            };
            faults.same("rail ends", old.places(), run.rail_ends(map));
        }
        faults.same("no fence more", old.yes(), false);
    }
}

fn streets(
    old: &mut Old<'_>,
    faults: &mut Faults,
    map: &CityMap,
    today: &mut Today,
    rows: &EventCatalogue,
    lattice: &StreetLattice,
) {
    let count = old.count();
    let mut closures = Vec::new();
    let mut dug_up = Vec::new();
    for n in 0..count {
        let key = old.key();
        let segment = *map
            .street_network()
            .by_key(key)
            .expect("a street of the lattice");
        let ours = RoadClosure::of_a_street(ClosureKind::Roadworks, segment);
        closure(old, faults, map, &ours);
        faults.same(
            "takes a crane",
            old.yes(),
            RoadClosure::takes_a_crane(map, &segment),
        );
        let doors: Vec<f64> = (0..old.count()).map(|_| old.number()).collect();
        let road = RoadDugUp::in_the_street(&ours, map, &doors);
        faults.same("dug up", old.yes(), road.is_some());
        if let Some(road) = &road {
            faults.same("middle of the trench", old.place(), road.middle());
            faults.same("tiles of the trench", old.cells(), road.tiles().to_vec());
        }
        let world = map.grid().rect_of(segment.tile_rect());
        let across = segment.is_horizontal();
        faults.same(
            "bodies by bands",
            old.places(),
            StreetSpread::by_bands(world, across, segment.section(lattice)),
        );
        for _ in 0..3 {
            let id = old.text();
            let row = rows.by_id(&id).expect("a row of the old game");
            faults.same(
                &format!("bodies of a row of {id}"),
                old.places(),
                StreetSpread::of_a_row(world, across, row.body()),
            );
        }
        if n < 5 {
            closures.push(ours);
            if let Some(road) = road {
                dug_up.push(road);
            }
        }
    }
    today.close_streets(map, &closures, &dug_up);
    faults.same(
        "closed tiles",
        old.cells(),
        today.closed_tile_set().iter().copied().collect::<Vec<_>>(),
    );
    let shut: base::OrderedSet<StreetId> = closures
        .iter()
        .filter_map(RoadClosure::street_key)
        .collect();
    let now = CityNow { map, today };
    faults.same(
        "blocked streets",
        old.keys(),
        now.blocked_segments(&shut).iter().copied().collect(),
    );
}

#[test]
fn a_days_ground_edges_and_closed_streets_are_the_old_games() {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/days_of_the_old_game/answers"),
        PathBuf::from,
    );
    let path = folder.join("days.answers");
    let bytes = std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
    let mut old = Old { rest: &bytes };
    assert_eq!(old.text_of_a_name(), "days");
    let cities = old.short_count();
    let _length = old.short_count();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut faults = Faults::default();
    for n in 0..cities {
        let seed = old.whole();
        let day = old.whole();
        faults.city = format!("city {n} (seed {seed}, day {day})");
        let (map, posts) = city(&mut old, &lattice);
        let mut mine: Vec<Cell> = map.post_tiles().iter().copied().collect();
        let mut theirs = posts;
        mine.sort();
        theirs.sort();
        faults.same("posts of the city", theirs, mine);
        let mut state = CityState::new();
        state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        let mut today = dawn(&mut old, &mut faults, &map, &state, day);
        edges(&mut old, &mut faults, &map, &today);
        streets(&mut old, &mut faults, &map, &mut today, &rows, &lattice);
        holds::ask(&mut old, &mut faults, &map, &mut today, &rows);
    }
    assert!(old.rest.is_empty(), "the old game said more");
    assert!(faults.found.is_empty(), "\n{}", faults.found.join("\n"));
    println!("{cities} cities: {} answers are the same", faults.compared);
}

impl Old<'_> {
    /// The name a question's answers stand under (`asking.gd`).
    fn text_of_a_name(&mut self) -> String {
        self.text()
    }

    /// A count written in 4 bytes, as `asking.gd` writes a question's cases and length.
    fn short_count(&mut self) -> usize {
        u32::from_le_bytes(self.take()) as usize
    }
}
