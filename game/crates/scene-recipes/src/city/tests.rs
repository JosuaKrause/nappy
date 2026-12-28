//! What a recipe's city is and what it is refused for. The maker of the city, its routes, its regions and its fixtures are
//! the real ones: a pin is right only where the city it is put in keeps its guarantees, which no fake would know.

use super::*;
use crate::tests::{AnyWalk, catalogue, shipped};
use base::{Random, TileType};
use facts::{LessonWalk, RouteTree, TutorialRoute};
use rows::fixture::Kind;
use rows::tutorial_lessons::layout_for;

pub(crate) struct Checks;

impl CityChecks for Checks {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        routes::routes_for_the_run(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        routes::lesson_route(city, walk, &layout_for(rows::day_spec::TutorialWalk::None))
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        closures_and_regions::assign_regions(city, draws);
    }
}

pub(crate) fn sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let file = std::fs::read_to_string(file).expect("the bake's own file");
    PictureSizes::read(&Json::parse(&file).expect("JSON")).expect("the pictures' sizes")
}

pub(crate) fn json(text: &str) -> Json {
    Json::parse(text).unwrap_or_else(|why| panic!("{text}: {why:?}"))
}

/// The recipe of this file, by its name.
pub(crate) fn recipe_of(name: &str) -> Json {
    let files = shipped();
    let found = files.iter().find(|(path, _)| path.ends_with(name));
    json(&found.expect("the recipe is in the repository").1)
}

/// `recipe` with `value` at `path`, the words of which have a point between them; a number is a place in a list.
pub(crate) fn with(recipe: &Json, path: &str, value: &str) -> Json {
    let mut recipe = recipe.clone();
    let mut at = &mut recipe;
    let words: Vec<&str> = path.split('.').collect();
    let (last, way) = words.split_last().expect("a path has a word");
    for word in way {
        at = match at {
            Json::List(list) => &mut list[word.parse::<usize>().expect("a place in a list")],
            Json::Record(record) => record.get_mut(&(*word).to_owned()).expect("a field"),
            _ => panic!("{path}: {word}"),
        };
    }
    match at {
        Json::List(list) => list[last.parse::<usize>().expect("a place in a list")] = json(value),
        Json::Record(record) => {
            record.insert((*last).to_owned(), json(value));
        }
        _ => panic!("{path}: {last}"),
    }
    recipe
}

pub(crate) fn built(recipe: &Json) -> Result<SceneCity, Vec<String>> {
    let (rows, sizes) = (catalogue(), sizes());
    let read = Recipe::read(&rows, &AnyWalk, "a", Some(&recipe.write("", false)), &[])?;
    let with = BuiltWith {
        rows: &rows,
        sizes: &sizes,
        checks: &Checks,
    };
    read.build(with, &mut RunTrace::new())
}

fn refused(recipe: &Json) -> String {
    let why = built(recipe).err();
    why.unwrap_or_else(|| vec!["nothing is refused".to_owned()])
        .join("; ")
}

/// A whole city with nothing pinned, whose power station may stand on the blocks (8, 1) and (9, 1).
pub(crate) fn plain() -> Json {
    json(
        r#"{"version": 1, "name": "small", "seed": 7, "extent": {"scope": "full"},
        "city": {"context_seed": 1917503}, "anchors": {"start": "doorstep"}, "setup": {"day": 1}, "playback": {}}"#,
    )
}

const STATION: &str = r#"{"blocks": [8, 1, 2, 1], "door_block": [9, 1]}"#;

#[test]
fn a_whole_city_shows_everything_and_walks_no_lesson() {
    let city = built(&plain()).expect("a plain scene");
    let map = city.map();
    assert_eq!(map.city_seed(), 1_917_503);
    assert!(!map.shows_a_part() && map.tutorial_ground().is_none());
    assert!(map.scene().is_some(), "a scene's city says that it is one");
    assert!(city.broken_guarantees().is_empty() && city.emptied_pits().is_empty());
    let start = city.anchors().get(&"start".to_owned());
    assert_eq!(start, Some(&map.doorstep_world_position()));
    assert!(!map.fixtures().of_kind(Kind::StreetTree).is_empty());
}

#[test]
fn a_pin_is_kept_or_the_scene_is_refused() {
    let station = with(&plain(), "city.power_station", STATION);
    let map = built(&station).expect("a station with its door on the second block");
    let door = map
        .map()
        .power_station_door_street()
        .expect("a station")
        .key();
    assert_eq!((door.junction, door.runs_up), (Cell::new(9, 2), false));
    let elsewhere = with(&station, "city.power_station.door_block", "[7, 1]");
    assert!(!refused(&elsewhere).is_empty());
    let absent = with(&plain(), "anchors.door", r#""power_station_door""#);
    if built(&plain()).is_ok_and(|city| !city.map().has_power_station()) {
        assert!(refused(&absent).contains("anchor.landmark: power station is absent"));
    }
    let home = with(
        &plain(),
        "city.dead_ends",
        r#"[{"segment": [5, 6, 0], "end": "a"}]"#,
    );
    assert!(!refused(&home).is_empty(), "her own street is no dead end");
    let far = with(&plain(), "anchors.far", r#"{"tile": [-1, 5]}"#);
    assert_eq!(
        refused(&far),
        "anchor.extent: far lies outside the authored bounds"
    );
}

#[test]
fn more_than_a_city_holds_is_refused_before_one_is_made() {
    let lots = |count: usize, purpose: &str| {
        let lot = |at| format!(r#"{{"blocks": [{at}, 1, 1, 1], "purpose": "{purpose}"}}"#);
        let lots: Vec<String> = (0..count).map(lot).collect();
        refused(&with(
            &plain(),
            "city.lots",
            &format!("[{}]", lots.join(", ")),
        ))
    };
    assert!(lots(3, "civic").contains("exceeds the ordinary purpose quota"));
    assert!(lots(10, "park").contains("exceeds an ordinary calm-lot quota"));
    let ends = |end: &str| {
        let ends: Vec<String> = (0..tuning::MAX_CUL_DE_SACS + 1)
            .map(|at| format!(r#"{{"segment": [{at}, {end}, 0], "end": "a"}}"#))
            .collect();
        refused(&with(
            &plain(),
            "city.dead_ends",
            &format!("[{}]", ends.join(", ")),
        ))
    };
    assert_eq!(
        ends("1"),
        "dead_end.count: more pins than the ordinary generator permits"
    );
    assert!(ends("99").contains("dead_end.segment: unknown lattice segment"));
    let spans = |shore: &str, inland: &str| {
        refused(&with(
            &plain(),
            "city.precincts",
            &format!("[{shore}, {inland}]"),
        ))
    };
    assert_eq!(
        spans("[0, 10, 1, 3]", "[1, 3, 1, 3]"),
        "precinct.shore: first span must be on the southern shore"
    );
    assert_eq!(
        spans("[0, 11, 1, 3]", "[1, 11, 1, 3]"),
        "precinct.inland: second span must be inland"
    );
    let layout = with(
        &plain(),
        "city.layouts",
        r#"[{"block": [11, 1], "seed": 1}]"#,
    );
    assert_eq!(
        refused(&layout),
        "layout.block: pin outside the block lattice"
    );
}

#[test]
fn no_precinct_lies_across_the_main_road_or_beside_it() {
    let base = with(&recipe_of("trailer-dog.json"), "city.main_road", "5");
    let across = |spans: &str| {
        let errors = built(&with(&base, "city.precincts", spans))
            .err()
            .unwrap_or_default();
        errors
            .iter()
            .filter(|why| why.starts_with("precinct.across: (0, "))
            .count()
    };
    assert_eq!(across("[[0, 11, 4, 6], [0, 3, 5, 7]]"), 1);
    assert_eq!(across("[[0, 11, 5, 7], [0, 3, 4, 6]]"), 1);
    assert_eq!(across("[[0, 11, 5, 7], [0, 3, 2, 4]]"), 0);
    let beside = with(&base, "city.precincts", "[[0, 11, 5, 7], [1, 4, 1, 3]]");
    assert!(refused(&beside).contains("precinct.spine: "));
}

#[test]
fn a_fixture_names_exactly_what_it_breaks() {
    let one = r#"[{"blocks": [1, 1, 2, 1], "purpose": "park"}, {"blocks": [8, 8, 2, 1], "purpose": "park"}]"#;
    let broken = with(
        &with(&plain(), "city.context_seed", "1917501"),
        "city.lots",
        one,
    );
    let why = "city.guarantee:no open calm zone is 2 blocks square";
    assert_eq!(refused(&broken), why);
    let fixture = with(&broken, "classification", r#""fixture""#);
    let named = with(&fixture, "expected_violations", &format!(r#"["{why}"]"#));
    assert_eq!(built(&named).expect("a fixture").broken_guarantees(), [why]);
    let more = with(
        &fixture,
        "expected_violations",
        &format!(r#"["{why}", "city.guarantee:x"]"#),
    );
    assert_eq!(refused(&more), "fixture.missing: city.guarantee:x");
}

#[test]
fn a_tree_moves_to_the_other_curb_and_nowhere_else() {
    let recipe = plain();
    let map = built(&recipe).expect("a plain scene");
    let map = map.map();
    let trees = map.fixtures().of_kind(Kind::StreetTree);
    let moved = |from: Cell, to: Cell| {
        let entry = format!(
            r#"[{{"from": [{}, {}], "to": [{}, {}]}}]"#,
            from.x, from.y, to.x, to.y
        );
        built(&with(&recipe, "city.tree_moves", &entry))
    };
    let over = |tree: &rows::fixture::Fixture| {
        let section = map.lattice().streets(tree.street().runs_up);
        let (tile, curbs) = (tree.tile(), section.curb_lanes());
        let along = if tree.street().runs_up {
            tile.x
        } else {
            tile.y
        };
        let width = (curbs[1] - curbs[0]) as i32;
        let step = if section.offset_at(along.into()) == curbs[0] {
            width
        } else {
            -width
        };
        if tree.street().runs_up {
            Cell::new(step, 0)
        } else {
            Cell::new(0, step)
        }
    };
    let (tree, city) = trees
        .iter()
        .find_map(|tree| Some((*tree, moved(tree.tile(), tree.tile() + over(tree)).ok()?)))
        .expect("a tree has room on the other side");
    let pits: Vec<Cell> = city
        .map()
        .fixtures()
        .of_kind(Kind::StreetTree)
        .iter()
        .map(|tree| tree.tile())
        .collect();
    let (from, to) = (tree.tile(), tree.tile() + over(tree));
    assert!(!pits.contains(&from) && pits.contains(&to) && pits.len() == trees.len());
    let beside = to + Cell::new(over(tree).y.signum(), over(tree).x.signum());
    for target in [
        from + over(tree) - Cell::new(over(tree).x.signum(), over(tree).y.signum()),
        beside,
    ] {
        let why = moved(from, target)
            .expect_err("not the curb over the road")
            .join("; ");
        assert!(
            why.contains("tree_moves.to: must be the clear opposite curb"),
            "{why}"
        );
    }
    let none = moved(Cell::new(0, 0), Cell::new(0, 1)).expect_err("no tree is there");
    assert_eq!(none, ["tree_moves.from: no existing street tree at (0, 0)"]);
}

#[test]
fn a_window_keeps_whole_houses_and_shows_nothing_round_it() {
    let hall = recipe_of("power-station-hall.json");
    let city = built(&hall).expect("the station's hall");
    let map = city.map();
    let window = map.scene().expect("a scene").window;
    assert_eq!(
        window,
        crate::schema::rect(hall.get("extent").and_then(|of| of.get("bounds")))
    );
    let outside = window.position - Cell::new(1, 1);
    assert_eq!(map.laid_tile(outside), TileType::Alley);
    assert_ne!(
        map.whole_city().laid_tile(Cell::new(70, 90)),
        TileType::Alley
    );
    let house = map
        .building_lots()
        .iter()
        .find(|lot| window.encloses(**lot))
        .expect("a house in it");
    let (at, size) = (window.position, window.size);
    let cut = house.end().x - 1 - at.x;
    let bounds = format!("[{}, {}, {cut}, {}]", at.x, at.y, size.y);
    assert!(refused(&with(&hall, "extent.bounds", &bounds)).contains("extent.cuts_building: "));
}

#[test]
fn a_stretch_is_its_own_lists_on_its_saved_city() {
    let recipe = recipe_of("task-07-package.json");
    let city = built(&recipe).expect("day 7's scene");
    let map = city.map();
    let whole = map.whole_city();
    let stretch = map.stretch().expect("a stretch");
    assert!(!stretch.tiles.is_empty());
    assert!(
        stretch
            .tiles
            .iter()
            .all(|(tile, kind)| map.laid_tile(*tile) == *kind)
    );
    assert!(map.is_void(Cell::new(0, 0)) && !whole.is_void(Cell::new(0, 0)));
    let lots: Vec<_> = stretch.buildings.iter().map(|(lot, _)| *lot).collect();
    assert!(!lots.is_empty() && lots.iter().all(|lot| map.building_lots().contains(lot)));
    let draft = with(&recipe, "city.context_seed", "1");
    let other = built(&draft).expect("the saved city is read and never made again");
    assert_eq!(other.map().laid_tiles(), map.laid_tiles());

    // The author's own edits stay through the dawn: one run of an alley, one of a road.
    let mut edited = recipe.clone();
    let mut cleared = Vec::new();
    for kind in ["road", "alley"] {
        let runs = |of: &Json, kind: &str| {
            let tiles = of.get("stretch").and_then(|of| of.get("tiles"));
            tiles
                .and_then(|of| of.get(kind))
                .and_then(Json::as_list)
                .expect("runs")
                .to_vec()
        };
        let mut from = runs(&edited, kind);
        let run = from.pop().expect("a run");
        let mut to = runs(&edited, "sidewalk");
        let whole_at = |part| crate::value::whole_at(Some(&run), part) as i32;
        cleared.push(Cell::new(whole_at(1), whole_at(0)));
        to.push(run);
        let path = format!("stretch.tiles.{kind}");
        edited = with(&edited, &path, &Json::List(from).write("", false));
        edited = with(
            &edited,
            "stretch.tiles.sidewalk",
            &Json::List(to).write("", false),
        );
    }
    let edited = built(&edited).expect("an edited scene");
    let map = edited.map();
    let mut today = Today::new(map);
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), 7, &mut RunTrace::new());
    today.repaint(map, &state, &DawnWishes::default(), &mut RunTrace::new());
    let now = CityNow { map, today: &today };
    for tile in cleared {
        assert_eq!(now.tile_at(tile), TileType::Sidewalk, "{tile:?}");
    }
}

#[test]
fn a_stretch_that_does_not_fit_its_city_is_refused() {
    let recipe = recipe_of("task-07-package.json");
    let edited = |path: &str, value: &str| refused(&with(&recipe, path, value));
    let listed = |of: &str| {
        recipe
            .get("stretch")
            .and_then(|all| all.get(of))
            .cloned()
            .expect("a list")
    };
    let twice = |of: &str, more: &str| {
        let list = listed("tiles").get(of).cloned().expect("runs");
        let text = list.write("", false);
        edited(
            &format!("stretch.tiles.{of}"),
            &format!("{}, {more}]", &text[..text.len() - 1]),
        )
    };
    let first = listed("tiles")
        .get("road")
        .and_then(Json::as_list)
        .expect("runs")[0]
        .write("", false);
    assert!(twice("road", &first).contains("listed twice"));
    assert!(twice("road", "[-1, 0, 0]").contains("stretch.tiles: (0, -1) outside the map"));
    let lot = rect_of(listed("buildings").as_list().expect("buildings")[0].get("lot"));
    let house = |x: i32, y: i32, wide: i32, high: i32| {
        edited(
            "stretch.buildings.0.lot",
            &format!("[{x}, {y}, {wide}, {high}]"),
        )
    };
    assert!(
        house(lot[0], lot[1] + lot[3] - 1, lot[2], 1)
            .contains("is 1 rows deep, a building needs 4")
    );
    assert!(
        house(lot[0], lot[1] + lot[3] - 3, lot[2], 3)
            .contains("is 3 rows deep, a building needs 4")
    );
    assert!(house(-1, 0, 4, 4).contains("lot outside the map or empty"));
    assert!(house(0, 0, 4, 4).contains("lot [P: (0, 0), S: (4, 4)] does not front the stretch"));
    let inside = format!("[{}, {}, {}]", lot[1] + 1, lot[0] + 1, lot[0] + 1);
    let there = format!(
        "lot overlaps authored ground at ({}, {})",
        lot[0] + 1,
        lot[1] + 1
    );
    assert!(twice("road", &inside).contains(&there));
    assert!(edited("stretch.trees", "[[0, 0]]").contains("no street ground at (0, 0)"));
    for (of, what) in [
        ("props", r#"[{"kind": "sack", "at": [1, 1]}]"#),
        ("litter", r#"[{"kind": "cup", "at": [1, 1]}]"#),
        ("cracks", "[[0, 0, 0, 0]]"),
    ] {
        let why = format!("stretch.{of}: placement outside the stretch");
        assert_eq!(edited(&format!("stretch.{of}"), what), why);
    }
    let far = edited("anchors", r#"{"mark": {"tile": [0, 0]}}"#);
    assert_eq!(far, "anchor.extent: mark outside the stretch");
}

/// A number past what a place holds is in tile 0 along its axis for a named place, as the old game cut it; a thing of
/// the stretch is on no such place, since the parts that stand it ask its tile.
#[test]
fn a_number_past_what_a_place_holds_is_cut_to_the_first_tile_along_its_axis() {
    let recipe = recipe_of("task-07-package.json");
    let runs = object(object(&recipe, "stretch"), "tiles");
    let road = runs.get("road").expect("runs").write("", false);
    let with_the_first_tile = format!("{}, [0, 0, 0]]", &road[..road.len() - 1]);
    let on_it = with(&recipe, "stretch.tiles.road", &with_the_first_tile);
    let mark = |recipe: &Json, place: &str| {
        let anchor = format!(r#"{{"mark": {{"world": {place}}}}}"#);
        built(&with(recipe, "anchors", &anchor))
    };
    let outside = ["anchor.extent: mark outside the stretch"];
    for place in ["[1e308, 1e308]", "[-1e308, 16]", "[16, 1e308]"] {
        assert!(mark(&on_it, place).is_ok(), "{place}");
        assert_eq!(mark(&recipe, place).expect_err(place), outside, "{place}");
    }
    // Only the axis that is past is cut.
    for place in ["[1e308, 3000]", "[3000, 1e308]"] {
        assert_eq!(mark(&on_it, place).expect_err(place), outside, "{place}");
    }
    for (of, kind) in [("props", "sack"), ("litter", "cup")] {
        for place in ["[1e308, 16]", "[16, -1e308]"] {
            let piece = format!(r#"[{{"kind": "{kind}", "at": {place}}}]"#);
            let why = refused(&with(&on_it, &format!("stretch.{of}"), &piece));
            assert_eq!(why, format!("stretch.{of}: placement outside the stretch"));
        }
    }
}

fn rect_of(value: Option<&Json>) -> [i32; 4] {
    [0, 1, 2, 3].map(|part| crate::value::whole_at(value, part) as i32)
}

#[test]
fn a_named_corner_of_a_junction_is_its_sidewalk_tile() {
    let mut recipe = plain();
    for side in ["northwest", "northeast", "southwest", "southeast"] {
        let anchor = format!(r#"{{"junction": [2, 3], "side": "{side}"}}"#);
        recipe = with(&recipe, &format!("anchors.{side}"), &anchor);
    }
    recipe = with(&recipe, "anchors.px", r#"{"world": [100.5, 200.25]}"#);
    let city = built(&recipe).expect("named corners");
    let map = city.map();
    let corner = map.lattice().box_rect(Cell::new(2, 3));
    let (first, last) = (corner.position, corner.end() - Cell::new(1, 1));
    let at = |name: &str| *city.anchors().get(&name.to_owned()).expect("an anchor");
    assert_eq!(at("northwest"), map.grid().middle_of(first));
    assert_eq!(
        at("northeast"),
        map.grid().middle_of(Cell::new(last.x, first.y))
    );
    assert_eq!(
        at("southwest"),
        map.grid().middle_of(Cell::new(first.x, last.y))
    );
    assert_eq!(at("southeast"), map.grid().middle_of(last));
    assert_eq!(at("px"), Vec2::new(100.5, 200.25));
}

#[test]
fn a_scene_closes_the_streets_the_day_could_close() {
    let plain_city = built(&plain()).expect("a plain scene");
    let map = plain_city.map();
    let closed = |street: StreetId, kind: &str| {
        let at = street.junction;
        let axis = i32::from(street.runs_up);
        let pin = format!(
            r#"[{{"segment": [{}, {}, {axis}], "kind": "{kind}"}}]"#,
            at.x, at.y
        );
        built(&with(&plain(), "city.closures", &pin))
    };
    let streets = map.street_segments();
    let (street, city) = streets
        .iter()
        .find_map(|street| Some((street, closed(street.key(), "roadworks").ok()?)))
        .expect("the day may close a street");
    let closures = &city.map().scene().expect("a scene").closures;
    assert_eq!(closures.len(), 1);
    assert_eq!(closures[0].street_key(), Some(street.key()));
    assert_eq!(closures[0].kind(), ClosureKind::Roadworks);
    let late = closed(street.key(), "rubble").expect_err("day 1 has no rubble");
    assert_eq!(
        late,
        ["closure.progression: rubble is not available on day 1"]
    );
    let trees = |street: &facts::Segment| closed(street.key(), "fallen_tree").ok();
    let fallen = streets.iter().find_map(trees).expect("a street with trees");
    let [pit] = fallen.emptied_pits() else {
        panic!("one tree fell");
    };
    let stood = map.fixtures().of_kind(Kind::StreetTree);
    assert!(stood.iter().any(|tree| tree.tile() == *pit));
    let home = StreetId {
        junction: Cell::new(5, 6),
        runs_up: false,
    };
    let why = closed(home, "roadworks").expect_err("her own street");
    assert_eq!(why, ["closure.ineligible: (5, 6, 0)"]);
    let nowhere = with(
        &plain(),
        "city.closures",
        r#"[{"segment": [5, 6, 4], "kind": "crash"}]"#,
    );
    assert_eq!(refused(&nowhere), "closure.ineligible: (5, 6, 4)");
}

fn pins_of(purpose: &str, blocks: &[&str]) -> Json {
    let lot = |at: &&str| format!(r#"{{"blocks": [{at}], "purpose": "{purpose}"}}"#);
    let lots: Vec<String> = blocks.iter().map(lot).collect();
    with(&plain(), "city.lots", &format!("[{}]", lots.join(", ")))
}

#[test]
fn each_kind_of_calm_ground_has_its_own_most() {
    let why = "lot.count: exceeds an ordinary calm-lot quota";
    let courts = ["1, 1, 1, 1", "3, 1, 1, 1", "5, 1, 1, 1", "7, 1, 1, 1"];
    assert_eq!(refused(&pins_of("courtyard", &courts)), why);
    assert_eq!(
        refused(&pins_of("courtyard", &["1, 1, 2, 2", "5, 1, 2, 2"])),
        why
    );
    assert_eq!(
        refused(&pins_of(
            "park",
            &["1, 1, 2, 1", "4, 1, 2, 1", "7, 1, 2, 1"]
        )),
        why
    );
}

#[test]
fn a_moved_tree_stands_on_no_other_and_moves_once() {
    let city = built(&plain()).expect("a plain scene");
    let map = city.map();
    let clear = rows::tree_pictures::widest_reach(&sizes()) * 2.0;
    let trees = map.fixtures().of_kind(Kind::StreetTree);
    let middle = |tile: Cell| map.grid().middle_of(tile);
    let (from, near) = trees
        .iter()
        .flat_map(|tree| trees.iter().map(move |other| (tree.tile(), other.tile())))
        .find(|(tree, other)| tree != other)
        .expect("two trees");
    assert!(middle(from).distance_to(middle(near)) >= clear);
    let entry = |to: Cell| {
        format!(
            r#"{{"from": [{}, {}], "to": [{}, {}]}}"#,
            from.x, from.y, to.x, to.y
        )
    };
    let moved = |entries: &[String]| {
        refused(&with(
            &plain(),
            "city.tree_moves",
            &format!("[{}]", entries.join(", ")),
        ))
    };
    assert!(moved(&[entry(near)]).contains("tree_moves.to: overlaps an existing street tree"));
    let twice = moved(&[entry(near), entry(near)]);
    assert!(twice.contains("tree_moves: duplicate source or destination"));
}

#[test]
fn what_a_scene_closes_and_moves_lies_in_its_window() {
    let hall = with(&recipe_of("power-station-hall.json"), "setup.day", "1");
    let city = built(&hall).expect("the station's hall");
    let map = city.map().whole_city();
    let refused_as =
        |path: &str, pin: String, why: &str| refused(&with(&hall, path, &pin)).contains(why);
    let streets = map.street_segments();
    assert!(streets.iter().any(|street| {
        let (at, axis) = (street.a(), i32::from(!street.is_horizontal()));
        let pin = format!(
            r#"[{{"segment": [{}, {}, {axis}], "kind": "roadworks"}}]"#,
            at.x, at.y
        );
        refused_as("city.closures", pin, "extent.closure: ")
    }));
    let trees = map.fixtures().of_kind(Kind::StreetTree);
    assert!(trees.iter().any(|tree| {
        let (tile, runs_up) = (tree.tile(), tree.street().runs_up);
        [-1, 1].into_iter().any(|side| {
            let curbs = map.lattice().streets(runs_up).curb_lanes();
            let over = side * (curbs[1] - curbs[0]) as i32;
            let to = tile
                + if runs_up {
                    Cell::new(over, 0)
                } else {
                    Cell::new(0, over)
                };
            let pin = format!(
                r#"[{{"from": [{}, {}], "to": [{}, {}]}}]"#,
                tile.x, tile.y, to.x, to.y
            );
            refused_as("city.tree_moves", pin, "extent.tree_moves: ")
        })
    }));
}

#[test]
fn a_layout_is_its_own_seeds_and_belongs_to_a_lot() {
    let lots = |context: &str, seed: &str| {
        let pinned = pins_of("residential", &["5, 5, 1, 1"]);
        let pinned = with(&pinned, "city.context_seed", context);
        let layout = format!(r#"[{{"block": [5, 5], "seed": {seed}}}]"#);
        let city = built(&with(&pinned, "city.layouts", &layout)).expect("a pinned lot");
        let block = city.map().lot_rect(Cell::new(5, 5));
        let lots = city.map().building_lots().iter().copied();
        lots.filter(|lot| block.encloses(*lot)).collect::<Vec<_>>()
    };
    let first = lots("1917503", "123");
    assert!(!first.is_empty());
    assert_eq!(first, lots("61400", "123"), "another city, the same block");
    // A block of shops has its open corner by a draw of the layout's own.
    let shops = |seed: i64| {
        let layout = format!(r#"[{{"block": [2, 2], "seed": {seed}}}]"#);
        let pinned = pins_of("commercial", &["2, 2, 1, 1"]);
        let city = built(&with(&pinned, "city.layouts", &layout)).expect("a block of shops");
        let block = city.map().layout_of(Cell::new(2, 2)).expect("its holes");
        block.square_rect()
    };
    let first = shops(1);
    assert!((2..12).any(|seed| shops(seed) != first));

    let city = built(&plain()).expect("a plain scene");
    let zone = city.map().zone_footprint(city.map().zone_anchors()[0]);
    let inside = zone.end() - Cell::new(1, 1);
    let layout = format!(r#"[{{"block": [{}, {}], "seed": 1}}]"#, inside.x, inside.y);
    let why = refused(&with(&plain(), "city.layouts", &layout));
    assert_eq!(
        why,
        "layout.unused: requested layout belongs to an absorbed or replaced lot"
    );
}

#[test]
fn a_dead_ends_wall_stands_at_the_named_end() {
    let hall = recipe_of("power-station-hall.json");
    let pin = &hall
        .get("city")
        .and_then(|city| city.get("dead_ends"))
        .and_then(Json::as_list)
        .expect("a pin")[0];
    let street = crate::context::street_id(pin.get("segment")).expect("a street");
    let city = built(&hall).expect("the station's hall");
    let ground = *city
        .map()
        .streets_built_over()
        .get(&street)
        .expect("its wall");
    let whole = city
        .map()
        .street_network()
        .by_key(street)
        .expect("a street")
        .tile_rect();
    let is_at_a = ground.position == whole.position;
    assert_eq!(is_at_a, pin.get("end").and_then(Json::as_str) == Some("a"));
}

#[test]
fn a_stretch_keeps_its_yards_its_trees_and_its_closures() {
    let recipe = recipe_of("task-07-package.json");
    let first = &list(object(&recipe, "stretch"), "buildings")[0];
    let lot = first.get("lot").expect("a lot").write("", false);
    let [x, y, ..] = rect_of(first.get("lot"));
    let yard = with(&recipe, "context.front_yard_rects", &format!("[{lot}]"));
    let open = with(
        &yard,
        &format!("context.tiles.{}", y + 1),
        r#"[["sidewalk", 194]]"#,
    );
    let city = built(&open).expect("a yard");
    let rect = crate::schema::rect(first.get("lot"));
    assert!(
        !city.map().building_lots().contains(&rect),
        "a yard is no house"
    );
    let whole = city.map().whole_city();
    assert_eq!(whole.laid_tile(Cell::new(x + 1, y + 1)), TileType::Building);

    let stretch = city.map().stretch().expect("a stretch");
    let network = city.map().street_network();
    let is_street = |tile: &&Cell| network.segment_containing(**tile).is_some();
    let tile = *stretch
        .tiles
        .keys()
        .find(is_street)
        .expect("a tile of a street");
    let tree = format!("[[{}, {}]]", tile.x, tile.y);
    let saved = with(&recipe, "context.trees", &tree);
    let trees = |recipe: &Json| {
        built(recipe)
            .expect("a scene")
            .map()
            .scene()
            .expect("one")
            .trees
            .clone()
    };
    assert!(
        trees(&saved).is_empty(),
        "the file's own list says what stands on the stretch"
    );
    assert_eq!(trees(&with(&saved, "stretch.trees", &tree)), [tile]);
    let twice = format!("[[{}, {}], [{}, {}]]", tile.x, tile.y, tile.x, tile.y);
    assert!(refused(&with(&recipe, "stretch.trees", &twice)).contains("duplicate tree"));

    let streets = city.map().street_segments();
    let closed = streets.iter().find_map(|street| {
        let (at, axis) = (street.a(), i32::from(!street.is_horizontal()));
        let pin = format!(
            r#"[{{"segment": [{}, {}, {axis}], "kind": "roadworks"}}]"#,
            at.x, at.y
        );
        built(&with(&recipe, "city.closures", &pin)).ok()
    });
    let closed = closed.expect("the day may close a street");
    assert_eq!(closed.map().scene().expect("a scene").closures.len(), 1);
}

#[test]
fn a_fallen_tree_across_a_stretchs_street_leaves_its_pit_empty() {
    let recipe = recipe_of("task-07-package.json");
    let city = built(&recipe).expect("the stretch");
    let pits = city.map().street_segments().iter().find_map(|street| {
        let (at, axis) = (street.a(), i32::from(!street.is_horizontal()));
        let pin = format!(
            r#"[{{"segment": [{}, {}, {axis}], "kind": "fallen_tree"}}]"#,
            at.x, at.y
        );
        let shut = built(&with(&recipe, "city.closures", &pin)).ok()?;
        Some(shut.emptied_pits().len())
    });
    assert_eq!(pits, Some(1));
}

/// A file written by hand may say any number: the old game's rects and cells are 32 bits and their sums wrap, and a
/// number no 64 bits hold cuts to 0 there. None of it stops the program.
#[test]
fn numbers_no_city_holds_are_answered_as_the_old_game_answered_them() {
    let bounded = |bounds: &str| {
        let extent = format!(r#"{{"scope": "bounded", "bounds": {bounds}}}"#);
        refused(&with(&plain(), "extent", &extent))
    };
    let outside = "anchor.extent: start lies outside the authored bounds";
    assert_eq!(bounded("[2147483640, 2147483640, 100, 100]"), outside);
    assert_eq!(bounded("[5, 5, 2147483647, 2147483647]"), outside);
    let lots = r#"[{"blocks": [2147483647, 1, 1, 1], "purpose": "park"}]"#;
    assert_eq!(
        refused(&with(&plain(), "city.lots", lots)),
        "lot.replaced: requested purpose or footprint did not survive construction"
    );
    for station in [
        r#"{"blocks": [2147483647, 1, 2, 1], "door_block": [3, 3]}"#,
        r#"{"blocks": [3, 3, 2, 1], "door_block": [2147483647, 2147483647]}"#,
    ] {
        let why = refused(&with(&plain(), "city.power_station", station));
        assert_eq!(why, "power_station.ineligible");
    }
    // A number that is written under 1 starts no station, though the cell it cuts to lies inside.
    let under = r#"{"blocks": [-4294967293, 3, 2, 1], "door_block": [3, 3]}"#;
    assert_eq!(
        refused(&with(&plain(), "city.power_station", under)),
        "city.power_station: requires two horizontal interior blocks"
    );
    let anchored = |anchor: &str| built(&with(&plain(), "anchors.a", anchor));
    for held in [
        r#"{"world": [1e308, 1e308]}"#,
        r#"{"tile": [1e300, 1e300]}"#,
        r#"{"junction": [1e300, 1], "side": "southeast"}"#,
    ] {
        assert!(anchored(held).is_ok(), "{held}");
    }
    for far in [
        r#"{"world": [1e12, 0]}"#,
        r#"{"tile": [2147483647, 2147483647]}"#,
        r#"{"junction": [134217728, 134217728], "side": "southeast"}"#,
    ] {
        let why = anchored(far).expect_err(far);
        assert_eq!(why, ["anchor.extent: a lies outside the authored bounds"]);
    }
    let spans = "[[0, 9, 9e18, -9e18], [1, 3, 0, 4]]";
    let why = refused(&with(&plain(), "city.precincts", spans));
    assert!(
        why.starts_with("city.precincts: invalid precinct span"),
        "{why}"
    );
    let package = recipe_of("task-07-package.json");
    let runs = r#"[["sidewalk", 9e18], ["sidewalk", 9e18]]"#;
    let why = refused(&with(&package, "context.tiles.0", runs));
    assert_eq!(why, "context.tiles: row does not cover the map");
    let house = with(&package, "stretch.buildings.0.lot", "[2147483647, 0, 2, 9]");
    assert!(refused(&house).contains("does not front the stretch"));
}

#[test]
fn a_closure_whose_axis_is_none_is_told_in_its_place() {
    let pins = r#"[{"segment": [1, 1, 2], "kind": "roadworks"}, {"segment": [99, 1, 0], "kind": "roadworks"}]"#;
    let scene = with(&with(&plain(), "setup.day", "9"), "city.closures", pins);
    assert_eq!(
        refused(&scene),
        "closure.ineligible: (1, 1, 2); closure.ineligible: (99, 1, 0)"
    );
    // The axis is a `Vector3i`'s, so a number that cuts to 0 is 0.
    let cut = r#"[{"segment": [99, 1, 4294967296], "kind": "roadworks"}]"#;
    let scene = with(&scene, "city.closures", cut);
    assert_eq!(refused(&scene), "closure.ineligible: (99, 1, 0)");
    let cut = r#"[{"segment": [1, 1, 4294967296], "kind": "roadworks"}]"#;
    let city = built(&with(&scene, "city.closures", cut)).expect("a street across the screen");
    assert_eq!(city.map().scene().expect("a scene").closures.len(), 1);
}

/// The old game goes through a block's ground tile by tile, so a ground of billions keeps it for ever, and it fills the
/// memory with a refusal for each tile of a run off the map. A ground no larger than the map is built.
#[test]
fn a_file_that_would_keep_the_program_is_refused() {
    let package = recipe_of("task-07-package.json");
    let ground = "[2147483647, 2147483647, 2147483647, 2147483647]";
    let open = with(&package, "context.blocks.0.layout.open_rect", ground);
    assert_eq!(
        refused(&open),
        "context.blocks.layout.open_rect: larger than the map"
    );
    let size = catalogue().lattice().map_tiles();
    // As wide as the map, with room left for the other blocks' ground.
    let wide = format!("[0, 0, {}, {}]", size.x, size.y - 10);
    built(&with(&package, "context.blocks.0.layout.open_rect", &wide)).expect("as wide as the map");
    let endless = r#"[[90, -2147483648, 2147483647]]"#;
    let why = built(&with(&package, "stretch.tiles.road", endless)).expect_err("off the map");
    let outside = why.iter().filter(|one| one.ends_with("outside the map"));
    assert_eq!(outside.count(), 100_000);
}
