//! A city's file: every refusal by its own fault, and every name the file holds.

use super::*;
use base::StreetSide;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// What is read of `written`.
fn read(written: &Json) -> Result<CityMap, NotRead> {
    let lattice = lattice();
    CityMap::of_a_file(written, &lattice, &lattice.ground_rule())
}

/// A city with a power station and one planned and carved block.
fn a_city() -> CityDraft {
    let lattice = lattice();
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.record_power_station(
        CellRect::new(1, 1, 2, 1),
        Segment::new(&lattice, Cell::ONE, true).key(),
        CellRect::new(9, 9, 2, 1),
    );
    city.plan_block(Cell::ONE, BlockPlan::of(BlockPurpose::Park));
    city.carve_block(Cell::ONE, BlockLayout::new());
    city
}

/// `written` with `value` at `path`: a name of a record, or a number of a list.
fn with(written: &Json, path: &[&str], value: &Json) -> Json {
    let Some((first, rest)) = path.split_first() else {
        return value.clone();
    };
    if let Some(record) = written.as_record() {
        let change = |(name, old): (&String, &Json)| {
            let new = if name == first {
                with(old, rest, value)
            } else {
                old.clone()
            };
            (name.clone(), new)
        };
        return Json::Record(record.iter().map(change).collect());
    }
    let mut list = written.as_list().expect("a list").to_vec();
    let at: usize = first.parse().expect("a number");
    list[at] = with(&list[at], rest, value);
    Json::List(list)
}

fn text(of: &str) -> Json {
    Json::Text(of.to_owned())
}

fn wholes(of: &[i64]) -> Json {
    Json::List(of.iter().map(|number| Json::Whole(*number)).collect())
}

#[test]
fn a_fault_in_a_file_is_refused_where_it_is() {
    let written = a_city().finish().to_json();
    assert!(read(&written).is_ok());
    let tiles = written.get("tiles").and_then(Json::as_str).expect("tiles");
    let cases: Vec<(&[&str], Json, &str, &str)> = vec![
        (&["seed"], text("7"), "value.seed", "no whole number"),
        (&["size"], wholes(&[4]), "value.size", "not 2 numbers"),
        (
            &["size"],
            wholes(&[4, 4]),
            "value.size",
            "a city of another size",
        ),
        (
            &["home_rect"],
            wholes(&[1, 2, 3]),
            "value.home_rect",
            "not 4 numbers",
        ),
        (&["zones"], Json::Whole(1), "value.zones", "no list"),
        (
            &["zones"],
            Json::List(vec![wholes(&[1])]),
            "value.zones[0]",
            "no pair",
        ),
        (
            &["tiles"],
            text(&tiles[2..]),
            "value.tiles",
            "not two digits",
        ),
        (
            &["tiles"],
            text(&format!("{tiles}00")),
            "value.tiles",
            "not two digits",
        ),
        (
            &["tiles"],
            text(&format!("0d{}", &tiles[2..])),
            "value.tiles",
            "a number no type of tile has",
        ),
        (
            &["region_has_calm"],
            wholes(&[1]),
            "value.region_has_calm[0]",
            "neither true nor false",
        ),
        (
            &["diagnostics"],
            wholes(&[1]),
            "value.diagnostics[0]",
            "no text",
        ),
        (
            &["block_plans", "0", "1", "steps"],
            Json::List(Vec::new()),
            "value.block_plans[0]",
            "a plan without a first step",
        ),
        (
            &["block_plans", "0", "1", "steps", "0", "purpose"],
            text("PALACE"),
            "value.block_plans[0][1].steps[0].purpose",
            "no such name",
        ),
    ];
    for (path, value, at, why) in cases {
        let refused = read(&with(&written, path, &value)).expect_err(why);
        assert!(refused.why.contains(why), "{why}: {}", refused.why);
        assert!(refused.at.starts_with(at), "{why}: {}", refused.at);
    }
    let record = written.as_record().expect("a record");
    let without_a_seed = record.iter().filter(|(name, _)| *name != "seed");
    let without_a_seed = Json::Record(
        without_a_seed
            .map(|(name, value)| (name.clone(), value.clone()))
            .collect(),
    );
    let refused = read(&without_a_seed).expect_err("no seed");
    assert_eq!(refused.why, "it has no seed");
}

/// A street is written as its junction and 1 where it runs up the screen; any other third number runs across.
#[test]
fn a_street_runs_up_only_where_its_file_says_one() {
    let written = a_city().finish().to_json();
    for (said, runs_up) in [(1, true), (0, false), (2, false)] {
        let changed = with(
            &written,
            &["power_station_door_street", "2"],
            &Json::Whole(said),
        );
        let map = read(&changed).expect("it is read");
        let station = map.facts().power_station.expect("a station");
        assert_eq!(station.door_street.runs_up, runs_up, "{said}");
    }
}

#[test]
fn a_city_without_a_station_says_so_in_its_file() {
    let lattice = lattice();
    let city = CityDraft::new(&lattice, lattice.ground_rule()).finish();
    let written = city.to_json();
    assert_eq!(written.get("power_station_door_street"), Some(&Json::Null));
    assert!(!read(&written).expect("it is read").has_power_station());
}

/// The old game writes an enum's value by its name, so each comes back by it and is written the same.
#[test]
fn every_purpose_cause_and_monument_goes_through_a_file() {
    use BlockPurpose as P;
    let purposes = [
        (P::Park, "PARK"),
        (P::Forest, "FOREST"),
        (P::QuietSquare, "QUIET_SQUARE"),
        (P::Courtyard, "COURTYARD"),
        (P::Residential, "RESIDENTIAL"),
        (P::Commercial, "COMMERCIAL"),
        (P::Industrial, "INDUSTRIAL"),
        (P::Civic, "CIVIC"),
        (P::Requisitioned, "REQUISITIONED"),
        (P::BoardedUp, "BOARDED_UP"),
        (P::BurntOut, "BURNT_OUT"),
        (P::BigBuilding, "BIG_BUILDING"),
    ];
    let causes = [
        (BlockCause::Scheduled, "SCHEDULED"),
        (BlockCause::Fire, "FIRE"),
        (BlockCause::Military, "MILITARY"),
        (BlockCause::Taken, "TAKEN"),
    ];
    let monuments = [
        (Monument::None, "NONE"),
        (Monument::Statue, "STATUE"),
        (Monument::Fountain, "FOUNTAIN"),
    ];
    for (number, (purpose, name)) in purposes.into_iter().enumerate() {
        let (cause, cause_name) = causes[number % causes.len()];
        let (monument, monument_name) = monuments[number % monuments.len()];
        let mut city = a_city();
        let plan = BlockPlan::of(purpose).then(purpose, 3, cause);
        city.plan_block(Cell::ONE, plan.clone());
        let mut layout = BlockLayout::new();
        layout.carve_monument(CellRect::default(), monument);
        city.carve_block(Cell::ONE, layout);
        let written = city.finish().to_json();
        let said = written.write("", false);
        for name in [name, cause_name, monument_name] {
            assert!(said.contains(&format!("\"{name}\"")), "{name}");
        }
        let map = read(&written).expect("it reads what it wrote");
        assert_eq!(map.plan_of(Cell::ONE), Some(&plan), "{purpose:?}");
        let read_back = map.layout_of(Cell::ONE).expect("carved").monument();
        assert_eq!(read_back, monument);
    }
}

/// A thing in a crossing has no street; a tree has its own; every other thing stands on one side of a street.
#[test]
fn a_fixture_of_every_kind_and_of_either_side_goes_through_a_file() {
    let lattice = lattice();
    let key = Segment::new(&lattice, Cell::ONE, true).key();
    let mut standing: Vec<Fixture> = FIXTURES
        .into_iter()
        .filter(|kind| *kind != FixtureKind::StreetTree)
        .zip(0..)
        .map(|(kind, x)| {
            let at = Vec2::new(32.0 * f64::from(x) + 16.0, 16.0);
            Fixture::in_a_crossing(kind, at, Cell::new(x, 0), Cell::DOWN)
        })
        .collect();
    let at = Vec2::new(400.0, 400.0);
    let tree = FixtureKind::StreetTree;
    standing.push(Fixture::new(
        tree,
        at,
        Cell::new(12, 12),
        key,
        Vec2::new(5.0, 6.0),
    ));
    for curb in lattice.streets(key.runs_up).curb_lanes() {
        let side = StreetSide::new(&lattice, key, *curb);
        let foot = Rect::new(600.0, 300.0, 20.0, 10.0);
        standing.push(Fixture::on_a_side(
            FixtureKind::Hydrant,
            foot,
            &side,
            Cell::UP,
        ));
    }
    let mut city = a_city();
    city.lay_fixtures(CityFixtures::new(&standing, lattice.grid()));
    let written = city.finish().to_json();
    let map = read(&written).expect("it reads what it wrote");
    assert_eq!(map.to_json(), written);
    for kind in FIXTURES {
        let many = match kind {
            FixtureKind::Hydrant => 3,
            _ => 1,
        };
        assert_eq!(map.fixtures().of_kind(kind).len(), many, "{kind:?}");
    }
}

/// The lessons of day 1 are laid round her home and by the main road, which a file holds, and are no part of it themselves.
#[test]
fn the_tutorials_ground_is_made_again_from_what_the_file_holds() {
    let lattice = lattice();
    let (home, main_road, seed) = (Cell::new(4, 5), 6, 31);
    let mut city = a_city();
    city.generated_from(seed);
    city.record_home_block(home);
    city.lay_main_road(main_road);
    let map = read(&city.finish().to_json()).expect("it is well written");
    let streets = |ground: &TutorialGround| ground.marked_streets();
    let read = streets(map.tutorial_ground().expect("a run's city has one"));
    let made = |home: Cell| streets(&TutorialGround::for_city(main_road, seed, home, &lattice));
    assert_eq!(read, made(home));
    assert_ne!(read, made(Cell::ZERO));
}
