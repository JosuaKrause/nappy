//! The blocks, the parks, the tutorial's ground and the fixtures, held to what the old game answered.
//!
//! `game/recordings/facts/ask_blocks.sh` writes the answers. A file is a row of cases: the lines that start `> `
//! say what is asked, the others what the old game answered. Each case is answered here the same way, in the
//! same order, and the first line that differs is named. `OLD_GAME_ANSWERS` names a folder of a larger set.

use base::{
    BlockCause, BlockPurpose, Cell, CellRect, CitySizes, GroundShape, Rect, RunTrace, StreetId,
    StreetLattice, StreetSide, StreetSizes, TileGrid, Vec2,
};
use facts::{
    BlockPlan, BlockPlans, CityFixtures, CityState, ParkFurniture, ParkLayout, ParkStanding,
    PathStyle, PlanStep, Playground, StandingPiece, TutorialGround, WayIn,
};
use rows::{Fixture, fixture::Kind, park_things};
use std::fmt::Write as _;
use std::path::PathBuf;

fn answers(file: &str) -> String {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game_blocks/answers"),
        PathBuf::from,
    );
    std::fs::read_to_string(folder.join(file)).expect("the old game's answers")
}

/// One case: what is asked, and what was answered.
#[derive(Default)]
struct Case<'a> {
    asked: Vec<Vec<&'a str>>,
    answered: Vec<&'a str>,
}

fn cases(text: &str) -> Vec<Case<'_>> {
    let mut found: Vec<Case<'_>> = Vec::new();
    for line in text.lines() {
        if line.starts_with("= ") {
            found.push(Case::default());
        } else if let Some(asked) = line.strip_prefix("> ") {
            let words = asked.split_whitespace().collect();
            found.last_mut().expect("a case").asked.push(words);
        } else {
            found.last_mut().expect("a case").answered.push(line);
        }
    }
    found
}

fn hold(number: usize, expected: &[&str], got: &[String]) {
    for (line, (old, new)) in expected.iter().zip(got).enumerate() {
        assert!(
            old == new,
            "case {number}, answer {line}\n old: {old}\n new: {new}"
        );
    }
    assert_eq!(
        expected.len(),
        got.len(),
        "case {number}: as many answers as the old game"
    );
}

// --------------------------------------------------------------------------------- numbers and places ---

fn bytes<const N: usize>(hex: &str) -> [u8; N] {
    let mut found = [0; N];
    for (at, byte) in found.iter_mut().enumerate() {
        *byte = u8::from_str_radix(&hex[2 * at..2 * at + 2], 16).expect("hex");
    }
    found
}

fn number(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex))
}

fn place(hex: &str) -> Vec2 {
    Vec2 {
        x: f32::from_le_bytes(bytes(&hex[..8])),
        y: f32::from_le_bytes(bytes(&hex[8..])),
    }
}

fn rect(position: &str, size: &str) -> Rect {
    Rect::at(place(position), place(size))
}

fn whole(text: &str) -> i64 {
    text.parse().expect("a whole number")
}

fn parts(text: &str) -> Vec<i32> {
    text.split(',').map(|part| whole(part) as i32).collect()
}

fn cell(text: &str) -> Cell {
    let found = parts(text);
    Cell::new(found[0], found[1])
}

fn cells(text: &str) -> CellRect {
    let found = parts(text);
    CellRect::new(found[0], found[1], found[2], found[3])
}

fn street(text: &str) -> StreetId {
    let found = parts(text);
    StreetId {
        junction: Cell::new(found[0], found[1]),
        runs_up: found[2] == 1,
    }
}

fn h(value: f64) -> String {
    value.to_le_bytes().iter().fold(String::new(), |mut s, b| {
        write!(s, "{b:02x}").expect("a string takes text");
        s
    })
}

fn h32(value: f32) -> String {
    value.to_le_bytes().iter().fold(String::new(), |mut s, b| {
        write!(s, "{b:02x}").expect("a string takes text");
        s
    })
}

fn v(at: Vec2) -> String {
    format!("{}{}", h32(at.x), h32(at.y))
}

fn r(ground: Rect) -> String {
    format!("{} {}", v(ground.position), v(ground.size))
}

fn joined_r(ground: Rect) -> String {
    format!("{}{}", v(ground.position), v(ground.size))
}

fn c(at: Cell) -> String {
    format!("{},{}", at.x, at.y)
}

fn c3(key: StreetId) -> String {
    format!(
        "{},{},{}",
        key.junction.x,
        key.junction.y,
        i32::from(key.runs_up)
    )
}

fn cr(tiles: CellRect) -> String {
    format!("{},{}", c(tiles.position), c(tiles.size))
}

fn dash(text: &str) -> &str {
    if text.is_empty() { "-" } else { text }
}

fn list<I: IntoIterator<Item = String>>(items: I) -> String {
    let found: Vec<String> = items.into_iter().collect();
    if found.is_empty() {
        "-".to_string()
    } else {
        found.join(" ")
    }
}

fn flag(value: bool) -> String {
    i32::from(value).to_string()
}

fn lattice(words: &[&str]) -> StreetLattice {
    let n: Vec<i64> = words[1..].iter().map(|w| whole(w)).collect();
    let block = Cell::new(n[0] as i32, n[1] as i32);
    let tile = Cell::new(n[2] as i32, n[3] as i32);
    let up = StreetSizes::new(n[4], n[5], n[6], n[7]);
    let across = StreetSizes::new(n[8], n[9], n[10], n[11]);
    let sizes = CitySizes::new(block, tile, &up, &across, n[12], n[13], n[14]);
    StreetLattice::new(&sizes, None)
}

// ------------------------------------------------------------------------------------------- blocks ---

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

fn purpose(number: i64) -> BlockPurpose {
    PURPOSES[number as usize]
}

fn cause(number: i64) -> BlockCause {
    [
        BlockCause::Scheduled,
        BlockCause::Fire,
        BlockCause::Military,
        BlockCause::Taken,
    ][number as usize]
}

fn tell(out: &mut Vec<String>, state: &CityState, plans: &BlockPlans, trace: &mut RunTrace) {
    for note in trace.take() {
        out.push(format!("trace {} {}", note.kind, note.text));
    }
    out.push(format!(
        "purposes {}",
        list(plans.keys().map(|&block| format!(
            "{}.{}.{}",
            state.purpose_of(plans, block) as i64,
            state
                .next_purpose(plans, block)
                .map_or(-1, |purpose| purpose as i64),
            i32::from(state.is_forced_open(block))
        )))
    ));
    out.push(format!(
        "calm {}",
        list(state.calm_blocks(plans).into_iter().map(c))
    ));
}

#[test]
fn the_blocks_come_as_far_as_the_old_games_do() {
    let text = answers("blocks.answers");
    for (at, case) in cases(&text).iter().enumerate() {
        let mut plans = BlockPlans::new();
        let mut state = CityState::new();
        let mut back = CityState::new();
        let mut trace = RunTrace::new();
        let mut out = Vec::new();
        let mut restored = false;
        for words in &case.asked {
            match words[0] {
                "plan" => {
                    let steps: Vec<PlanStep> = words[3..]
                        .iter()
                        .map(|step| {
                            let n: Vec<i64> = step.split(':').map(whole).collect();
                            PlanStep::new(purpose(n[0]), n[1], cause(n[2]))
                        })
                        .collect();
                    let mut plan = BlockPlan::of(steps[0].becomes());
                    for step in &steps[1..] {
                        plan.append_step(step);
                    }
                    let forced = whole(words[2]);
                    if forced != 0 {
                        plan.force_open_on(forced);
                    }
                    plans.insert(cell(words[1]), plan);
                }
                "begin" => {
                    state.begin_day(&plans, whole(words[1]), &mut trace);
                    tell(&mut out, &state, &plans, &mut trace);
                }
                "cause" => {
                    let moved = state.apply_cause(
                        &plans,
                        cell(words[1]),
                        cause(whole(words[2])),
                        whole(words[3]),
                        &mut trace,
                    );
                    out.push(format!("told {}", flag(moved)));
                    tell(&mut out, &state, &plans, &mut trace);
                }
                "advance" => {
                    let moved = state.advance_now(
                        &plans,
                        cell(words[1]),
                        whole(words[4]),
                        purpose(whole(words[2])),
                        cause(whole(words[3])),
                        &mut trace,
                    );
                    out.push(format!("told {}", flag(moved)));
                    tell(&mut out, &state, &plans, &mut trace);
                }
                "take" => {
                    let moved = state.take(&plans, cell(words[1]), whole(words[2]), &mut trace);
                    out.push(format!("told {}", flag(moved)));
                    tell(&mut out, &state, &plans, &mut trace);
                }
                "restore" => {
                    let data = state.to_data().write("", true);
                    out.push(format!("data {data}"));
                    let saved = base::Json::parse(words[1]).expect("the old game's save");
                    back.restore(&saved);
                    restored = true;
                    tell(&mut out, &back, &plans, &mut RunTrace::new());
                }
                "reset" => {
                    assert!(restored, "the reset follows the restore");
                    back.reset();
                    tell(&mut out, &back, &plans, &mut RunTrace::new());
                }
                other => panic!("nothing asks {other}"),
            }
        }
        hold(at, &case.answered, &out);
    }
}

// ----------------------------------------------------------------------------------------- tutorial ---

#[test]
fn the_tutorials_ground_is_the_old_games() {
    let text = answers("tutorial.answers");
    for (at, case) in cases(&text).iter().enumerate() {
        let lattice = lattice(&case.asked[0]);
        let words = &case.asked[1];
        let ground =
            TutorialGround::for_city(whole(words[1]), whole(words[2]), cell(words[3]), &lattice);
        let mut out = Vec::new();
        for walk in ground.walks() {
            out.push(format!(
                "junctions {}",
                list(walk.junctions().into_iter().map(c))
            ));
            out.push(format!(
                "lessons {}",
                list(walk.lesson_street_keys().into_iter().map(c3))
            ));
            out.push(format!(
                "park {} {} {} {}",
                c(walk.park_block()),
                c3(walk.park_street_key()),
                c(walk.park_street_far_junction()),
                flag(walk.walked_before().is_some())
            ));
        }
        out.push(format!(
            "parks {}",
            list(ground.park_blocks().into_iter().map(c))
        ));
        out.push(format!(
            "plain {}",
            list(ground.plain_blocks().into_iter().map(c))
        ));
        out.push(format!(
            "marked {}",
            list(ground.marked_streets().into_iter().map(c3))
        ));
        out.push(format!(
            "paving {}",
            list(ground.paving_kept_off().into_iter().map(cr))
        ));
        let mut claims = String::new();
        let mut marks = String::new();
        for y in -1..12 {
            for x in -1..12 {
                claims.push_str(&flag(ground.claims(Cell::new(x, y))));
                for runs_up in [false, true] {
                    marks.push_str(&flag(ground.marks(StreetId {
                        junction: Cell::new(x, y),
                        runs_up,
                    })));
                }
            }
        }
        out.push(format!("claims {claims}"));
        out.push(format!("marks {marks}"));
        hold(at, &case.answered, &out);
    }
}

// -------------------------------------------------------------------------------------------- parks ---

/// What is asked of one park.
#[derive(Default)]
struct Probes {
    rects: Vec<Rect>,
    points: Vec<Vec2>,
    walks: Vec<(Vec2, Vec2)>,
    figures: Vec<(Vec2, Vec2)>,
    reaches: Vec<(Vec2, f64)>,
    from_a_bench: Vec<(Vec2, Vec2)>,
}

fn standing(out: &mut Vec<String>, grid: &TileGrid, name: &str, things: &[ParkStanding]) {
    for thing in things {
        out.push(format!(
            "{name} {} {} {} {} {} {} {} {}",
            thing.thing(),
            v(thing.at()),
            thing.way().map_or("-", dash),
            r(thing.foot()),
            r(thing.walked_round()),
            r(thing.drawn()),
            flag(thing.stops_a_chaser()),
            list(thing.tiles_under(grid).into_iter().map(c))
        ));
    }
}

fn playground(out: &mut Vec<String>, ground: Option<&Playground>) {
    let Some(ground) = ground else {
        out.push("playground none".to_string());
        return;
    };
    out.push(format!(
        "playground {}",
        list(ground.pieces().iter().map(|piece| format!(
            "{}:{}:{}",
            piece.thing(),
            v(piece.at()),
            joined_r(piece.foot())
        )))
    ));
    out.push(format!(
        "places {} {} {} {} {} {}",
        v(ground.place_of("swing")),
        v(ground.place_of("slide")),
        v(ground.place_of("seesaw")),
        v(ground.place_of("sandbox")),
        v(ground.mat()),
        v(Playground::swing_reach())
    ));
    out.push(format!(
        "opens {}",
        list([Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN].map(|side| h(ground.open_at(side))))
    ));
    out.push(format!(
        "children {}",
        list(ground.children().iter().map(|spot| format!(
            "{}:{}:{}:{}",
            v(spot.at()),
            spot.way(),
            i32::from(spot.is_on_foot()),
            joined_r(spot.room())
        )))
    ));
}

#[test]
fn a_park_is_laid_and_furnished_as_the_old_game_does() {
    let text = answers("parks.answers");
    for (at, case) in cases(&text).iter().enumerate() {
        let lattice = lattice(&case.asked[0]);
        let grid = lattice.grid();
        let ground = &case.asked[1];
        let tiles = cells(ground[1]);
        let number_of_park = whole(ground[2]);
        let style = if whole(ground[3]) == 0 {
            PathStyle::Swinging
        } else {
            PathStyle::Straight
        };
        let lies = cells(ground[4]);
        let middle = if ground[5] == "-" { "" } else { ground[5] };
        let mut ways_in = Vec::new();
        let mut furniture_words: &[&str] = &[];
        let mut probes = Probes::default();
        for words in &case.asked[2..] {
            match words[0] {
                "way_in" => ways_in.push(WayIn::new(cell(words[1]), number(words[2]))),
                "furniture" => furniture_words = words,
                "rect" => probes.rects.push(rect(words[1], words[2])),
                "point" => probes.points.push(place(words[1])),
                "walk" => probes.walks.push((place(words[1]), place(words[2]))),
                "figure" => probes.figures.push((place(words[1]), place(words[2]))),
                "reach" => probes.reaches.push((place(words[1]), number(words[2]))),
                "walk_from" => probes.from_a_bench.push((place(words[1]), place(words[2]))),
                other => panic!("nothing asks {other}"),
            }
        }
        let park = ParkLayout::new(grid, tiles, number_of_park, &ways_in, style, lies, middle);
        let mut out = Vec::new();
        let paths = park.paths();
        out.push(format!(
            "paths {} {} {} {}",
            dash(paths.place()),
            v(paths.meets()),
            paths.runs().len(),
            list(paths.openings().into_iter().map(c))
        ));
        for way in paths.runs() {
            out.push(format!(
                "points {}",
                list(way.points().iter().map(|&p| v(p)))
            ));
            out.push(format!("toward {}", c(way.toward())));
            out.push(format!(
                "straights {}",
                list(way.straights().into_iter().map(r))
            ));
            out.push(format!(
                "way_ground {}",
                list(way.ground().into_iter().map(r))
            ));
        }
        out.push(format!(
            "path_ground {}",
            list(paths.ground().iter().map(|&g| r(g)))
        ));
        out.push(format!(
            "layout {} {} {} {} {} {}",
            cr(park.playground()),
            r(park.way_in()),
            c(park.path_side()),
            dash(park.middle()),
            r(park.lawn()),
            r(park.play_ground())
        ));
        playground(&mut out, park.laid_out());
        out.push(format!(
            "spots {}",
            list(park.bench_spots().iter().map(|spot| format!(
                "{}:{}:{}:{}",
                v(spot.at()),
                spot.way(),
                i32::from(spot.is_by_the_place()),
                i32::from(spot.looks_at_the_playground())
            )))
        ));
        for way in paths.runs() {
            for thing in ["park_lamp", "round_bed", "long_bed"] {
                let foot = park_things::FEET
                    .iter()
                    .find(|(name, _)| *name == thing)
                    .expect("a thing of a park")
                    .1;
                out.push(format!(
                    "beside {}",
                    list(park.beside(way, foot, 6.0).into_iter().map(v))
                ));
            }
        }
        if park.way_in().has_area() {
            let foot = park_things::FEET
                .iter()
                .find(|(name, _)| *name == "park_lamp")
                .expect("a thing of a park")
                .1;
            out.push(format!(
                "beside_way_in {}",
                list(park.beside_the_way_in(foot).into_iter().map(v))
            ));
        }
        out.push(format!(
            "clear {}",
            list(probes.rects.iter().map(|&g| flag(park.is_clear(g))))
        ));
        out.push(format!(
            "round {}",
            list(probes.points.iter().map(|&p| h(park.clear_round(p))))
        ));

        let with_playground = furniture_words[3] == "1";
        let furniture = ParkFurniture::new(
            &park,
            whole(furniture_words[1]),
            number(furniture_words[2]),
            park.laid_out().filter(|_| with_playground),
        );
        standing(&mut out, grid, "bench", furniture.benches());
        standing(&mut out, grid, "tree", furniture.trees());
        standing(&mut out, grid, "piece", furniture.pieces());
        standing(&mut out, grid, "other", &furniture.others());
        standing(&mut out, grid, "solid", furniture.solids());
        out.push(format!(
            "pictures {}",
            list(furniture.pictures().into_iter().map(r))
        ));
        for depth in [0.0, 12.0, 30.0] {
            out.push(format!(
                "fenced {}",
                list(
                    furniture
                        .trees_within_a_fence(depth)
                        .iter()
                        .map(|t| v(t.at()))
                )
            ));
        }
        out.push(format!(
            "free {}",
            list(probes.rects.iter().map(|&g| flag(furniture.is_free(g))))
        ));
        out.push(format!(
            "open_lawn {}",
            list(
                probes
                    .rects
                    .iter()
                    .map(|&g| flag(furniture.is_on_the_open_lawn(g)))
            )
        ));
        out.push(format!(
            "her_way {}",
            list(
                probes
                    .reaches
                    .iter()
                    .map(|&(p, reach)| flag(furniture.leaves_her_way(p, reach)))
            )
        ));
        out.push(format!(
            "hidden {}",
            list(
                probes
                    .figures
                    .iter()
                    .map(|&(p, figure)| h(furniture.share_hidden(p, figure)))
            )
        ));
        for &(from, to) in probes.walks.iter().chain(&probes.from_a_bench) {
            out.push(format!(
                "walked {}",
                list(furniture.way_round_what_stands(from, to).into_iter().map(v))
            ));
        }
        hold(at, &case.answered, &out);
    }
}

// ----------------------------------------------------------------------------------------- fixtures ---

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

/// The fixture of the two lines that told it.
fn fixture(lattice: &StreetLattice, told: &[&str], ground: &[&str]) -> Fixture {
    let kind = KINDS[whole(told[1]) as usize];
    let at = place(told[2]);
    let tile = cell(told[3]);
    let refused = place(told[5]);
    let foot = rect(ground[1], ground[2]);
    let faces = cell(ground[5]);
    let made = if told[6] != "-" {
        let n = parts(told[6]);
        let key = StreetId {
            junction: Cell::new(n[0], n[1]),
            runs_up: n[2] == 1,
        };
        let side = StreetSide::new(lattice, key, i64::from(n[3]));
        Fixture::on_a_side(kind, foot, &side, faces)
    } else if told[4] == "-" {
        Fixture::in_a_crossing(kind, at, tile, faces)
    } else {
        Fixture::new(kind, at, tile, street(told[4]), refused)
    };
    assert_eq!(
        (
            v(made.place()),
            made.tile(),
            v(made.refused_extent()),
            r(made.foot()),
            r(made.hides())
        ),
        (
            v(at),
            tile,
            v(refused),
            r(foot),
            r(rect(ground[3], ground[4]))
        ),
        "a fixture of kind {kind:?} is made as the old one was"
    );
    made
}

fn piece(told: &str) -> StandingPiece {
    let words: Vec<&str> = told.split(':').collect();
    let (a, b) = (number(words[3]), number(words[4]));
    let shape = if words[2] == "1" {
        GroundShape::rect(Vec2::new(a, b))
    } else {
        GroundShape::segment(a, b)
    };
    StandingPiece::new(place(words[0]), &shape, place(words[1]))
}

#[test]
fn the_fixtures_answer_as_the_old_games_do() {
    let text = answers("fixtures.answers");
    for (at, case) in cases(&text).iter().enumerate() {
        let lattice = lattice(&case.asked[0]);
        let grid = lattice.grid();
        let mut standing: Vec<Fixture> = Vec::new();
        let mut bodies: Vec<Vec<StandingPiece>> = Vec::new();
        let mut rects = Vec::new();
        let mut points = Vec::new();
        let mut streets = Vec::new();
        let mut rest = case.asked[1..].iter();
        while let Some(words) = rest.next() {
            match words[0] {
                "fixture" => {
                    let ground = rest.next().expect("the ground of a fixture");
                    standing.push(fixture(&lattice, words, ground));
                }
                "body" => bodies.push(words[1..].iter().map(|told| piece(told)).collect()),
                "rect" => rects.push(rect(words[1], words[2])),
                "point" => points.push(place(words[1])),
                "street" => streets.push((KINDS[whole(words[1]) as usize], street(words[2]))),
                other => panic!("nothing asks {other}"),
            }
        }
        let fixtures = CityFixtures::new(&standing, grid);
        let index_of = |found: &Fixture| {
            standing
                .iter()
                .position(|one| one.kind() == found.kind() && v(one.place()) == v(found.place()))
                .expect("one of the standing")
                .to_string()
        };
        let mut out = Vec::new();
        for (&(kind, key), &to) in streets.iter().zip(&points) {
            out.push(format!(
                "near {}",
                list(
                    fixtures
                        .nearest_first(kind, key, to)
                        .iter()
                        .map(|f| v(f.place()))
                )
            ));
            out.push(format!(
                "nearest {}",
                fixtures
                    .nearest(kind, key, to)
                    .map_or("-".to_string(), |f| v(f.place()))
            ));
        }
        out.push(format!(
            "refused {}",
            list(fixtures.refused_tiles().iter().map(|&t| c(t)))
        ));
        out.push(format!(
            "walked_round {}",
            list(fixtures.tiles_walked_round().iter().map(|&t| c(t)))
        ));
        for (number, &kind) in KINDS.iter().enumerate() {
            out.push(format!(
                "kind {number} {}",
                list(fixtures.of_kind(kind).into_iter().map(index_of))
            ));
            out.push(format!(
                "streets {number} {}",
                list(fixtures.streets_with(kind).iter().map(|&k| c3(k)))
            ));
        }
        for body in &bodies {
            let under = KINDS
                .iter()
                .flat_map(|&kind| fixtures.under(kind, body))
                .map(index_of);
            let under = list(under);
            out.push(format!(
                "feet {} {} {} {under}",
                flag(fixtures.has_a_foot_under(body)),
                flag(fixtures.may_stand(body, false)),
                flag(fixtures.may_stand(body, true))
            ));
        }
        out.push(format!(
            "pits {}",
            list(rects.iter().map(|&g| flag(fixtures.has_a_pit_under(g))))
        ));
        out.push(format!(
            "stand_on {}",
            list(rects.iter().map(|&g| flag(fixtures.stand_on(g, grid))))
        ));
        out.push(format!(
            "hides {}",
            list(points.iter().map(|&p| flag(fixtures.hides(p))))
        ));
        for radius in [0.0, 8.0, 14.0] {
            out.push(format!(
                "aside {}",
                list(points.iter().map(|&p| v(fixtures.step_aside(p, radius))))
            ));
        }
        hold(at, &case.answered, &out);
    }
}
