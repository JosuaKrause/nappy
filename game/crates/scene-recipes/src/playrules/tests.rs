use super::*;
use crate::tests::{AnyWalk, catalogue};

/// What is said of a scene whose setup and playback are written as given.
fn said(setup: &str, playback: &str) -> Vec<String> {
    of(&format!(
        r#"{{"extent": {{"scope": "full"}}, "setup": {setup}, "playback": {playback}}}"#
    ))
}

fn of(recipe: &str) -> Vec<String> {
    let recipe = Json::parse(recipe).expect("the test writes good JSON");
    validate(&catalogue(), &AnyWalk, &recipe)
}

fn refused(setup: &str, expected: &str) {
    let errors = said(setup, "{}");
    assert!(
        errors.iter().any(|error| error == expected),
        "{expected}: {errors:?}"
    );
}

fn refused_in_playback(playback: &str, expected: &str) {
    let errors = said("{}", playback);
    assert!(
        errors.iter().any(|error| error == expected),
        "{expected}: {errors:?}"
    );
}

#[test]
fn an_empty_setup_and_playback_are_right() {
    assert!(said("{}", "{}").is_empty());
}

#[test]
fn her_day_and_her_start_are_held() {
    let cases = [
        (r#"{"x": 1}"#, "setup.x is unknown"),
        (
            r#"{"tutorial_complete": 1}"#,
            "setup.tutorial_complete must be boolean",
        ),
        (
            r#"{"day": 0}"#,
            "setup.day must be an integer between 1.0 and 14.0",
        ),
        (
            r#"{"day": 15}"#,
            "setup.day must be an integer between 1.0 and 14.0",
        ),
        (r#"{"day": "1"}"#, "setup.day must be numeric"),
        (
            r#"{"parent": "x"}"#,
            "setup.parent must be mother or father",
        ),
        (r#"{"player": 1}"#, "setup.player must be an object"),
        (r#"{"background": 1}"#, "setup.background must be an object"),
        (
            r#"{"progression": 1}"#,
            "setup.progression must be an object",
        ),
        (
            r#"{"player": {"facing": "up"}}"#,
            "setup.player.facing must name a cardinal direction",
        ),
        (
            r#"{"player": {"sleep": 101}}"#,
            "setup.player.sleep must be between 0.0 and 100.0",
        ),
        (
            r#"{"player": {"excitement": -1}}"#,
            "setup.player.excitement must be between 0.0 and 100.0",
        ),
        (
            r#"{"player": {"at": [1]}}"#,
            "setup.player.at must name an anchor or be [world_x, world_y]",
        ),
        (
            r#"{"signal_time": -1}"#,
            "setup.signal_time must be between 0.0 and 86400.0",
        ),
    ];
    for (setup, expected) in cases {
        refused(setup, expected);
    }
}

#[test]
fn the_street_s_background_is_held() {
    let cases = [
        (
            r#"{"events": true}"#,
            "setup.background.events: authored scenes require explicit event selections",
        ),
        (r#"{"crowd": 1}"#, "setup.background.crowd must be boolean"),
        (
            r#"{"walker_multiplier": 5, "crowd": true}"#,
            "setup.background.walker_multiplier must be between 1.0 and 4.0",
        ),
        (
            r#"{"uniform_walkers": true}"#,
            "setup.background: walker controls require crowd",
        ),
        (
            r#"{"crowd_scope": "x"}"#,
            "setup.background.crowd_scope must be player or city",
        ),
        (
            r#"{"crowd_scope": "city"}"#,
            "setup.background.crowd_scope city requires crowd and full extent",
        ),
    ];
    for (background, expected) in cases {
        refused(&format!(r#"{{"background": {background}}}"#), expected);
    }
    let cramped =
        of(r#"{"extent": {"scope": "bounded"}, "setup": {"background": {"crowd": true}}}"#);
    assert_eq!(
        cramped,
        [
            "bounded and stretch scenes require authored actors/events; random background activity needs full extent"
        ]
    );
}

#[test]
fn an_escape_is_the_last_day_s_and_takes_no_closed_streets() {
    let escape = of(r#"{"kind": "escape", "city": {"closures": [1]},
        "setup": {"day": 13, "progression": {"escape_part": "building"}, "seals": [1]}}"#);
    for expected in [
        "city.closures is unsupported for escape scenes; select explicit finale events",
        "setup.progression.escape_part: recipes currently support the real city escape",
        "setup.day: the escape requires the final day's progression",
        "setup.seals is unsupported for escape scenes; select explicit finale events",
    ] {
        assert!(
            escape.iter().any(|error| error == expected),
            "{expected}: {escape:?}"
        );
    }
    refused(
        r#"{"progression": {"escape_part": "city"}}"#,
        "setup.progression.escape_part requires kind escape",
    );
    refused(
        r#"{"progression": {"blackout": 1}}"#,
        "setup.progression.blackout must be boolean",
    );
}

#[test]
fn closed_streets_are_streets_of_the_lattice_each_once() {
    let cases = [
        (r#"{"seals": 1}"#, "setup.seals must be an array"),
        (r#"{"gates": [1]}"#, "setup.gates entries must be objects"),
        (
            r#"{"gates": [{"segment": [1, 1]}]}"#,
            "setup.gates requires segment [x,y,axis]",
        ),
        (
            r#"{"gates": [{"segment": [99, 1, 0]}]}"#,
            "setup.gates has an unknown or duplicate street",
        ),
        (
            r#"{"gates": [{"segment": [1, 1, 2]}]}"#,
            "setup.gates has an unknown or duplicate street",
        ),
        (
            r#"{"gates": [{"segment": [1, 1, 0]}, {"segment": [1, 1, 0]}]}"#,
            "setup.gates has an unknown or duplicate street",
        ),
        (
            r#"{"gates": [{"segment": [1, 1, 0]}], "barriers": [{"segment": [1, 1, 0], "end": "a"}]}"#,
            "setup structures select the same street in multiple collections",
        ),
        (
            r#"{"seals": [{"segment": [1, 1, 0], "candidate": "x"}]}"#,
            "setup.seals requires an existing production candidate",
        ),
        (
            r#"{"barriers": [{"segment": [1, 1, 0], "end": "c"}]}"#,
            "setup.barriers requires end a or b",
        ),
        (
            r#"{"roof_fixtures": 1}"#,
            "setup.roof_fixtures must be an array",
        ),
        (
            r#"{"roof_fixtures": [1]}"#,
            "setup.roof_fixtures entries must be objects",
        ),
        (
            r#"{"roof_fixtures": [{}]}"#,
            "setup.roof_fixtures requires a tile lot [x,y,w,h] and fixtures array",
        ),
        (
            r#"{"roof_fixtures": [{"lot": [1, 1, 4, 4], "fixtures": []}, {"lot": [1, 1, 4, 4], "fixtures": []}]}"#,
            "setup.roof_fixtures duplicates a lot",
        ),
        (
            r#"{"roof_fixtures": [{"lot": [1, 1, 4, 4], "fixtures": [1]}]}"#,
            "setup.roof_fixtures.fixtures entries must be objects",
        ),
        (
            r#"{"roof_fixtures": [{"lot": [1, 1, 4, 4], "fixtures": [{"cell": [0, 0], "kind": "x"}]}]}"#,
            "roof fixture requires integer cell [column,row] and an existing kind",
        ),
    ];
    for (setup, expected) in cases {
        refused(setup, expected);
    }
}

#[test]
fn a_poster_is_on_the_walls_from_its_kind_s_day() {
    refused(
        r#"{"posters": [{"at": "a", "kind": "x"}]}"#,
        "setup.posters.kind is unknown",
    );
    for (kind, day) in [
        ("leader", 4),
        ("rules", 4),
        ("curfew", 6),
        ("uniform", 8),
        ("wanted", 12),
    ] {
        let poster =
            |day: i64| format!(r#"{{"day": {day}, "posters": [{{"at": "a", "kind": "{kind}"}}]}}"#);
        assert!(said(&poster(day), "{}").is_empty(), "{kind}");
        refused(
            &poster(day - 1),
            "setup.posters.kind is not available on the authored day",
        );
    }
}

#[test]
fn a_task_names_what_it_stands() {
    refused(r#"{"task": 1}"#, "setup.task must be an object");
    refused(
        r#"{"task": {}}"#,
        "setup.task: day 1 offers no resistance task",
    );
    refused(
        r#"{"day": 6, "task": {}}"#,
        "setup.task.mark: day 6's task starts at a chalk mark",
    );
    refused(
        r#"{"day": 14, "task": {"mark": "a"}}"#,
        "setup.task.mark: day 14's task has no chalk mark",
    );
    refused(
        r#"{"day": 6, "task": {"mark": "a", "neighbor": "b"}}"#,
        "setup.task.neighbor: only day 10's neighbor has a start to pin",
    );
    // What an observation may name of each day's task: the neighbor rides a body, a door does not.
    let look = |day: i64, subject: &str, task: &str| {
        said(
            &format!(r#"{{"day": {day}, "task": {task}}}"#),
            &format!(
                r#"{{"observations": [{{"tick": 1, "subject": "{subject}", "condition": "visible"}}]}}"#
            ),
        )
    };
    let unnamed = "observation.subject is not a named actor or row:<catalogue id>";
    assert!(look(10, "rider", r#"{"mark": "a", "neighbor": "b"}"#).is_empty());
    assert!(look(6, "mark", r#"{"mark": "a"}"#).is_empty());
    assert!(look(6, "task", r#"{"mark": "a"}"#).is_empty());
    assert_eq!(look(9, "rider", r#"{"mark": "a"}"#), [unnamed]);
    assert_eq!(look(14, "mark", "{}"), [unnamed]);
}

#[test]
fn the_army_column_is_day_13_s_on_the_whole_city() {
    let cases = [
        (r#"{"column": 1}"#, "setup.column must be an object"),
        (
            r#"{"day": 13, "column": {"at": "a", "direction": "east"}}"#,
            "setup.column.direction must be north or south",
        ),
        (
            r#"{"day": 12, "column": {"at": "a", "direction": "north"}}"#,
            "setup.column requires day 13 and a full city scene",
        ),
        (
            r#"{"day": 13, "column": {"at": "a", "direction": "north"}, "events": [{"name": "e", "row": "dog_walker", "at": "a"}]}"#,
            "setup.column cannot accompany other pinned events",
        ),
    ];
    for (setup, expected) in cases {
        refused(setup, expected);
    }
    let trucks = said(
        r#"{"day": 13, "column": {"at": "a", "direction": "south"}}"#,
        r#"{"observations": [{"tick": 1, "subject": "truck_3", "condition": "moving"}]}"#,
    );
    assert!(trucks.is_empty(), "{trucks:?}");
}

#[test]
fn every_event_and_actor_has_a_name_of_its_own() {
    let event = |more: &str| {
        format!(r#"{{"events": [{{"name": "e", "row": "dog_walker", "at": "a"{more}}}]}}"#)
    };
    let cases = [
        (
            r#""age": 3601"#,
            "setup.events.age must be between 0.0 and 3600.0",
        ),
        (
            r#""route_seed": 1.5"#,
            "setup.events.route_seed must be an integer between 0.0 and 2147483647.0",
        ),
        (
            r#""heat": 6"#,
            "setup.events.heat must be an integer between 0.0 and 5.0",
        ),
        (r#""hold": 1"#, "setup.events.hold must be true or false"),
        (
            r#""charging": 1"#,
            "setup.events.charging must be true or false",
        ),
        (
            r#""relentless": 1"#,
            "setup.events.relentless must be true or false",
        ),
        (r#""path": 1"#, "setup.events.path must be an array"),
        (
            r#""path": [1]"#,
            "setup.events.path must name an anchor or be [world_x, world_y]",
        ),
        (
            r#""mast_id": "m""#,
            "setup.events.mast_id belongs to a loudspeaker row",
        ),
        (r#""odd": 1"#, "setup.events.odd is unknown"),
    ];
    for (more, expected) in cases {
        refused(&event(&format!(", {more}")), expected);
    }
    refused(r#"{"events": 1}"#, "setup.events must be an array");
    refused(r#"{"actors": [1]}"#, "setup.actors entries must be objects");
    refused(
        r#"{"events": [{"name": "e", "row": "x", "at": "a"}]}"#,
        "setup.events.row is an unknown catalogue identifier",
    );
    refused(
        r#"{"events": [{"name": "player", "row": "dog_walker", "at": "a"}]}"#,
        "setup.events.name must be a unique nonempty name",
    );
    refused(
        r#"{"events": [{"name": "a", "row": "loudspeaker", "at": "a", "mast_id": "m"}, {"name": "b", "row": "loudspeaker", "at": "a", "mast_id": "m"}]}"#,
        "setup.events.mast_id must be a unique nonempty string",
    );
    let actor = |more: &str| format!(r#"{{"actors": [{{"name": "w", "at": "a", {more}}}]}}"#);
    refused(
        &actor(r#""kind": "dog", "direction": "north""#),
        "setup.actors.kind must be walker or car",
    );
    refused(
        &actor(r#""kind": "car", "direction": "up""#),
        "setup.actors.direction must be cardinal",
    );
    refused(
        &actor(r#""kind": "car", "direction": "north", "speed": 1001"#),
        "setup.actors.speed must be between 0.0 and 1000.0",
    );
    refused(
        r#"{"background": {"crowd": true}, "actors": [{"name": "w", "at": "a", "kind": "walker", "direction": "north"}]}"#,
        "background crowd accepts only pinned walkers with uniform_walkers enabled",
    );
}

#[test]
fn the_play_and_its_camera_are_held() {
    let cases = [
        (r#"{"x": 1}"#, "playback.x is unknown"),
        (
            r#"{"duration": 241}"#,
            "playback.duration must be between 0.01666666666667 and 240.0",
        ),
        (
            r#"{"duration": 1, "capture_at": 1}"#,
            "playback.capture_at must be between 0.0 and 0.98333333333333",
        ),
        (
            r#"{"walk": "no walk"}"#,
            "playback.walk is not a valid timed movement script",
        ),
        (
            r#"{"walk": 1}"#,
            "playback.walk is not a valid timed movement script",
        ),
        (r#"{"smooth": 1}"#, "playback.smooth must be boolean"),
        (
            r#"{"settled_camera": 1}"#,
            "playback.settled_camera must be boolean",
        ),
        (r#"{"caption": 1}"#, "playback.caption must be text"),
        (r#"{"title": 1}"#, "playback.title must be text"),
        (r#"{"camera": 1}"#, "playback.camera must be an object"),
        (
            r#"{"camera": {"fixed": 1}}"#,
            "playback.camera.fixed must be boolean",
        ),
        (
            r#"{"camera": {"fixed_offset": [0, 0]}}"#,
            "playback.camera.fixed_offset requires fixed true and [x,y] numbers",
        ),
        (
            r#"{"camera": {"zoom": 0}}"#,
            "playback.camera.zoom must be between 0.001 and 240.0",
        ),
        (
            r#"{"camera": {"landscape_margin": 4097}}"#,
            "playback.camera.landscape_margin must be between 0.0 and 4096.0",
        ),
        (
            r#"{"observations": 1}"#,
            "playback.observations must be an array",
        ),
        (
            r#"{"observations": [1]}"#,
            "playback.observations entries must be objects",
        ),
    ];
    for (playback, expected) in cases {
        refused_in_playback(playback, expected);
    }
}

#[test]
fn each_observation_asks_what_its_condition_can_answer() {
    let asked = |check: &str| said("{}", &format!(r#"{{"observations": [{check}]}}"#));
    for condition in CONDITIONS {
        let more = match condition {
            "offered" | "done" | "arrowed" | "unarrowed" => continue,
            "crowd" => r#""walkers": 1"#,
            "clear_of_both_views" => r#""tick": 1, "half": [1, 1]"#,
            "near" | "beyond" => r#""tick": 150, "at": "a", "distance": 0"#,
            "near_player" => r#""tick": 0, "distance": 10000"#,
            _ => r#""tick": 1"#,
        };
        let errors = asked(&format!(
            r#"{{"subject": "player", "condition": "{condition}", {more}}}"#
        ));
        assert!(errors.is_empty(), "{condition}: {errors:?}");
    }
    let player = |more: &str| asked(&format!(r#"{{"subject": "player", {more}}}"#));
    assert_eq!(
        player(r#""tick": 151, "condition": "visible""#),
        ["observation.tick must be an integer between 0.0 and 150.0"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "x""#),
        ["observation.condition is unsupported"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "done""#),
        ["observation.condition done asks about the task's mark or target"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "clear_of_both_views", "half": [1, 0]"#),
        ["observation.half: clear_of_both_views needs [half width, half height] in px"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "visible", "half": [1, 1]"#),
        ["observation.half belongs to clear_of_both_views"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "near""#),
        [
            "observation.at must name an anchor or be [world_x, world_y]",
            "observation.distance must be numeric"
        ]
    );
    assert_eq!(
        player(r#""condition": "crowd""#),
        ["observation.walkers or cars: crowd asks for at least one of either"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "crowd", "cars": 1"#),
        ["observation.tick: crowd is watched over the whole play and takes no tick"]
    );
    assert_eq!(
        player(r#""tick": 1, "condition": "visible", "cars": 1"#),
        ["observation.walkers and cars belong to crowd"]
    );
    assert_eq!(
        asked(r#"{"subject": "row:dog_walker", "tick": 1, "condition": "visible"}"#),
        Vec::<String>::new()
    );
    let crowd_of_another =
        asked(r#"{"subject": "row:dog_walker", "condition": "crowd", "cars": 1}"#);
    assert_eq!(
        crowd_of_another,
        ["observation.condition crowd asks about the picture round the player"]
    );
}

#[test]
fn a_rigged_bag_holds_rows_the_director_sites() {
    let bag = |bag: &str| format!(r#"{{"route_bag": {bag}}}"#);
    let cases = [
        ("1", "setup.route_bag must be an object"),
        (r#"{"x": 1}"#, "setup.route_bag.x is unknown"),
        (
            r#"{"marbles": 1}"#,
            "setup.route_bag.marbles must be an array of catalogue ids",
        ),
        (
            r#"{"marbles": []}"#,
            "setup.route_bag.marbles: the ordinary bag needs a marble",
        ),
        (
            r#"{"pre_bag": ["x"]}"#,
            "setup.route_bag.pre_bag: x is not a row the director sites on day 1",
        ),
        (
            r#"{"pre_bag": ["cafe"]}"#,
            "setup.route_bag.pre_bag: cafe is not a row the director sites on day 1",
        ),
        (
            r#"{"owed": 1001}"#,
            "setup.route_bag.owed must be an integer between 0.0 and 1000.0",
        ),
        (
            r#"{"first_after": 601}"#,
            "setup.route_bag.first_after must be between 0.0 and 600.0",
        ),
    ];
    for (value, expected) in cases {
        refused(&bag(value), expected);
    }
}

/// The old game asks `crowd` and `fixed` only whether they count as yes, after it refused them as no flag.
#[test]
fn a_flag_written_as_something_else_still_counts_where_the_old_game_only_asked_it() {
    let crowd = r#"{"background": {"crowd": 1, "uniform_walkers": true}}"#;
    assert_eq!(
        said(crowd, "{}"),
        ["setup.background.crowd must be boolean"]
    );
    let none = r#"{"background": {"crowd": 0, "uniform_walkers": true}}"#;
    assert_eq!(
        said(none, "{}"),
        [
            "setup.background.crowd must be boolean",
            "setup.background: walker controls require crowd"
        ]
    );
    let fixed = r#"{"camera": {"fixed": 1, "fixed_offset": [1, 2]}}"#;
    assert_eq!(said("{}", fixed), ["playback.camera.fixed must be boolean"]);
}
