//! What a scene's setup and playback may say, held before anything is built. Replaces the reading half of
//! `src/dev/scene_recipe_runtime.gd`.

use crate::context::{is_a_street, street_id};
use crate::value::*;
use crate::walk::WalkWords;
use crate::words::{self, ROOF_FIXTURES};
use base::tuning::{self, STEPS_PER_SECOND};
use base::{Json, StreetId};
use facts::StreetNetwork;
use rows::EventCatalogue;
use rows::event_def::SpawnMode;
use rows::resistance_steps::{self, TargetKind};

/// The observation conditions, in the order `docs/SCENE_RECIPES.md` names them.
const CONDITIONS: [&str; 18] = [
    "visible",
    "moving",
    "running",
    "carrying",
    "asleep",
    "awake",
    "pursuing",
    "near",
    "beyond",
    "near_player",
    "off_screen",
    "clear_of_both_views",
    "offered",
    "done",
    "arrowed",
    "unarrowed",
    "appeared",
    "crowd",
];
/// An observation subject naming no actor but the first live event of a row.
pub(crate) const ROW_SUBJECT: &str = "row:";
/// The day the army column comes (`ResistanceHappenings`, the part `resistance`).
const COLUMN_DAY: i64 = 13;
const CARDINALS: [&str; 4] = ["north", "south", "east", "west"];
/// The farthest off a number of the setup may be that has no other bound.
const LONGEST_AGE: f64 = 3600.0;
/// The least a scene lasts, and how long before its end its picture is taken at the latest, in seconds: a frame of the
/// screen, shorter than a step.
const A_FRAME: f64 = 1.0 / 60.0;

/// Which day the setup is on: 1 where it says none.
pub(crate) fn day_of(setup: &Json) -> i64 {
    setup.get("day").and_then(number).unwrap_or(1.0) as i64
}

fn extent_scope(recipe: &Json) -> &str {
    text(object(recipe, "extent"), "scope")
}

fn is_escape(recipe: &Json) -> bool {
    recipe.get("kind").and_then(Json::as_str) == Some("escape")
}

/// What is wrong with the setup and the playback of `recipe`.
pub(crate) fn validate(rows: &EventCatalogue, walks: &dyn WalkWords, recipe: &Json) -> Vec<String> {
    let mut errors = Vec::new();
    let setup = object(recipe, "setup");
    let playback = object(recipe, "playback");
    let fields = [
        "day",
        "parent",
        "player",
        "background",
        "progression",
        "events",
        "actors",
        "signal_time",
        "column",
        "tutorial_complete",
        "posters",
        "roof_fixtures",
        "seals",
        "gates",
        "barriers",
        "task",
        "route_bag",
    ];
    unknown(setup, &fields, "setup", &mut errors);
    if is_no_flag(setup, "tutorial_complete") {
        errors.push("setup.tutorial_complete must be boolean".to_owned());
    }
    let one = Json::Number(1.0);
    let day = setup.get("day").unwrap_or(&one);
    within(Some(day), "setup.day", (1.0, 14.0), true, &mut errors);
    let parent = setup.get("parent");
    if parent.is_some_and(|parent| !["mother", "father"].contains(&parent.as_str().unwrap_or(""))) {
        errors.push("setup.parent must be mother or father".to_owned());
    }
    for key in ["player", "background", "progression"] {
        if is_no_object(setup, key) {
            errors.push(format!("setup.{key} must be an object"));
        }
    }
    if !errors.is_empty() {
        return errors;
    }
    player(object(setup, "player"), &mut errors);
    background(recipe, object(setup, "background"), &mut errors);
    route_bag(rows, recipe, &mut errors);
    progression(recipe, setup, &mut errors);
    let zero = Json::Number(0.0);
    let signal = setup.get("signal_time").unwrap_or(&zero);
    within(
        Some(signal),
        "setup.signal_time",
        (0.0, 86400.0),
        false,
        &mut errors,
    );
    structures(rows, recipe, &mut errors);
    roof_fixtures(setup, &mut errors);
    posters(setup, &mut errors);
    let mut names = vec!["player".to_owned()];
    task(recipe, &mut names, &mut errors);
    column(recipe, setup, &mut names, &mut errors);
    cast(rows, setup, &mut names, &mut errors);
    if !errors.is_empty() {
        return errors;
    }
    together(setup, &mut errors);
    playback_rules(playback, &mut errors);
    if !errors.is_empty() {
        return errors;
    }
    let duration = duration_of(playback);
    let half = Json::Number(0.5);
    let capture = playback.get("capture_at").unwrap_or(&half);
    within(
        Some(capture),
        "playback.capture_at",
        (0.0, duration - A_FRAME),
        false,
        &mut errors,
    );
    walk_and_camera(walks, playback, &mut errors);
    observations(rows, playback, &names, &mut errors);
    errors
}

/// How long the scene plays, in seconds.
pub(crate) fn duration_of(playback: &Json) -> f64 {
    playback.get("duration").and_then(number).unwrap_or(5.0)
}

fn player(player: &Json, errors: &mut Vec<String>) {
    unknown(
        player,
        &["at", "facing", "excitement", "sleep"],
        "setup.player",
        errors,
    );
    let doorstep = Json::Text("doorstep".to_owned());
    a_position(
        Some(player.get("at").unwrap_or(&doorstep)),
        "setup.player.at",
        errors,
    );
    let facing = player.get("facing");
    if facing.is_some_and(|facing| !CARDINALS.contains(&facing.as_str().unwrap_or(""))) {
        errors.push("setup.player.facing must name a cardinal direction".to_owned());
    }
    let zero = Json::Number(0.0);
    for key in ["excitement", "sleep"] {
        let value = player.get(key).unwrap_or(&zero);
        let at = format!("setup.player.{key}");
        within(Some(value), &at, (0.0, 100.0), false, errors);
    }
}

fn background(recipe: &Json, background: &Json, errors: &mut Vec<String>) {
    let fields = [
        "events",
        "crowd",
        "crowd_scope",
        "uniform_walkers",
        "walker_multiplier",
    ];
    unknown(background, &fields, "setup.background", errors);
    if background
        .get("events")
        .is_some_and(|events| events.as_bool() != Some(false))
    {
        errors.push(
            "setup.background.events: authored scenes require explicit event selections".to_owned(),
        );
    }
    for key in ["crowd", "uniform_walkers"] {
        if is_no_flag(background, key) {
            errors.push(format!("setup.background.{key} must be boolean"));
        }
    }
    let one = Json::Number(1.0);
    let many = background.get("walker_multiplier").unwrap_or(&one);
    within(
        Some(many),
        "setup.background.walker_multiplier",
        (1.0, 4.0),
        false,
        errors,
    );
    let crowd = flag(background, "crowd");
    if (background.get("walker_multiplier").is_some()
        || background.get("uniform_walkers").is_some())
        && !crowd
    {
        errors.push("setup.background: walker controls require crowd".to_owned());
    }
    let scope = background
        .get("crowd_scope")
        .map_or("player", |scope| scope.as_str().unwrap_or(""));
    if !["player", "city"].contains(&scope) {
        errors.push("setup.background.crowd_scope must be player or city".to_owned());
    }
    if scope == "city" && (!crowd || extent_scope(recipe) != "full") {
        errors.push("setup.background.crowd_scope city requires crowd and full extent".to_owned());
    }
    if ["bounded", "stretch"].contains(&extent_scope(recipe)) && crowd {
        errors.push("bounded and stretch scenes require authored actors/events; random background activity needs full extent".to_owned());
    }
}

fn progression(recipe: &Json, setup: &Json, errors: &mut Vec<String>) {
    let progression = object(setup, "progression");
    unknown(
        progression,
        &["blackout", "escape_part"],
        "setup.progression",
        errors,
    );
    if is_no_flag(progression, "blackout") {
        errors.push("setup.progression.blackout must be boolean".to_owned());
    }
    if is_escape(recipe) {
        if !list(object(recipe, "city"), "closures").is_empty() {
            errors.push(
                "city.closures is unsupported for escape scenes; select explicit finale events"
                    .to_owned(),
            );
        }
        let part = progression
            .get("escape_part")
            .map_or("city", |part| part.as_str().unwrap_or(""));
        if part != "city" {
            errors.push(
                "setup.progression.escape_part: recipes currently support the real city escape"
                    .to_owned(),
            );
        }
        if day_of(setup) != tuning::RUN_LENGTH_DAYS {
            errors.push("setup.day: the escape requires the final day's progression".to_owned());
        }
    } else if progression.get("escape_part").is_some() {
        errors.push("setup.progression.escape_part requires kind escape".to_owned());
    }
}

/// The closed streets a scene picks: each a street of the lattice, in one collection, once.
fn structures(rows: &EventCatalogue, recipe: &Json, errors: &mut Vec<String>) {
    let setup = object(recipe, "setup");
    let network = StreetNetwork::new(rows.lattice());
    let mut picked: Vec<StreetId> = Vec::new();
    for collection in ["seals", "gates", "barriers"] {
        if is_no_list(setup, collection) {
            errors.push(format!("setup.{collection} must be an array"));
            continue;
        }
        if is_escape(recipe) && !list(setup, collection).is_empty() {
            errors.push(format!(
                "setup.{collection} is unsupported for escape scenes; select explicit finale events"
            ));
        }
        let mut seen: Vec<StreetId> = Vec::new();
        for entry in list(setup, collection) {
            if entry.as_record().is_none() {
                errors.push(format!("setup.{collection} entries must be objects"));
                continue;
            }
            let fields: &[&str] = match collection {
                "seals" => &["segment", "candidate"],
                "barriers" => &["segment", "end"],
                _ => &["segment"],
            };
            unknown(entry, fields, collection, errors);
            if !is_tuple(entry.get("segment"), 3, true) {
                errors.push(format!("setup.{collection} requires segment [x,y,axis]"));
                continue;
            }
            let street = street_id(entry.get("segment"));
            let is_known = is_a_street(&network, entry.get("segment"));
            if !is_known || street.is_some_and(|street| seen.contains(&street)) {
                errors.push(format!(
                    "setup.{collection} has an unknown or duplicate street"
                ));
            }
            if let Some(street) = street {
                seen.push(street);
                if picked.contains(&street) {
                    errors.push(
                        "setup structures select the same street in multiple collections"
                            .to_owned(),
                    );
                }
                picked.push(street);
            }
            if collection == "seals" {
                if seals::candidate_named(&written(entry.get("candidate"))).is_none() {
                    errors.push("setup.seals requires an existing production candidate".to_owned());
                }
            } else if collection == "barriers" && !["a", "b"].contains(&text(entry, "end")) {
                errors.push("setup.barriers requires end a or b".to_owned());
            }
        }
    }
}

fn roof_fixtures(setup: &Json, errors: &mut Vec<String>) {
    if is_no_list(setup, "roof_fixtures") {
        errors.push("setup.roof_fixtures must be an array".to_owned());
        return;
    }
    let mut lots = Vec::new();
    for roof in list(setup, "roof_fixtures") {
        if roof.as_record().is_none() {
            errors.push("setup.roof_fixtures entries must be objects".to_owned());
            continue;
        }
        unknown(roof, &["lot", "fixtures"], "setup.roof_fixtures", errors);
        let fixtures = roof.get("fixtures").and_then(Json::as_list);
        let (true, Some(fixtures)) = (is_tuple(roof.get("lot"), 4, true), fixtures) else {
            errors.push(
                "setup.roof_fixtures requires a tile lot [x,y,w,h] and fixtures array".to_owned(),
            );
            continue;
        };
        let lot = crate::schema::rect(roof.get("lot"));
        if lots.contains(&lot) {
            errors.push("setup.roof_fixtures duplicates a lot".to_owned());
        }
        lots.push(lot);
        for fixture in fixtures {
            if fixture.as_record().is_none() {
                errors.push("setup.roof_fixtures.fixtures entries must be objects".to_owned());
                continue;
            }
            unknown(fixture, &["cell", "kind"], "roof fixture", errors);
            let kind = written(fixture.get("kind")).to_uppercase();
            if !is_tuple(fixture.get("cell"), 2, true) || !ROOF_FIXTURES.contains(&kind.as_str()) {
                errors.push(
                    "roof fixture requires integer cell [column,row] and an existing kind"
                        .to_owned(),
                );
            }
        }
    }
}

fn posters(setup: &Json, errors: &mut Vec<String>) {
    if is_no_list(setup, "posters") {
        errors.push("setup.posters must be an array".to_owned());
        return;
    }
    for entry in list(setup, "posters") {
        if entry.as_record().is_none() {
            errors.push("setup.posters entries must be objects".to_owned());
            continue;
        }
        unknown(entry, &["at", "kind"], "setup.posters", errors);
        a_position(entry.get("at"), "setup.posters.at", errors);
        match words::poster(&written(entry.get("kind"))) {
            None => errors.push("setup.posters.kind is unknown".to_owned()),
            Some((_, first_day)) if day_of(setup) < first_day => {
                errors.push("setup.posters.kind is not available on the authored day".to_owned())
            }
            Some(_) => {}
        }
    }
}

/// `setup.task`: the day's own step of the resistance. Names `mark`, `task` and, for a task that rides a body, `rider`.
fn task(recipe: &Json, names: &mut Vec<String>, errors: &mut Vec<String>) {
    let setup = object(recipe, "setup");
    let Some(task) = setup.get("task") else {
        return;
    };
    if task.as_record().is_none() {
        errors.push("setup.task must be an object".to_owned());
        return;
    }
    unknown(task, &["mark", "neighbor"], "setup.task", errors);
    if recipe
        .get("kind")
        .is_some_and(|kind| kind.as_str() != Some("city"))
    {
        errors.push("setup.task requires a city scene".to_owned());
    }
    let day = day_of(setup);
    let Some(step) = resistance_steps::for_day(day, &[], &[], true, &[]) else {
        errors.push(format!("setup.task: day {day} offers no resistance task"));
        return;
    };
    if step.is_pickup {
        match task.get("mark") {
            None => errors.push(format!(
                "setup.task.mark: day {day}'s task starts at a chalk mark"
            )),
            Some(mark) => a_position(Some(mark), "setup.task.mark", errors),
        }
        names.push("mark".to_owned());
    } else if task.get("mark").is_some() {
        errors.push(format!(
            "setup.task.mark: day {day}'s task has no chalk mark"
        ));
    }
    let perform = if step.is_pickup {
        resistance_steps::by_index(step.index + 1, &[])
    } else {
        Some(step)
    };
    let target = perform.map(|step| step.target_kind());
    if let Some(neighbor) = task.get("neighbor") {
        if target == Some(TargetKind::Neighbor) {
            a_position(Some(neighbor), "setup.task.neighbor", errors);
        } else {
            errors.push(format!(
                "setup.task.neighbor: only day {}'s neighbor has a start to pin",
                resistance_steps::NEIGHBOR_DAY
            ));
        }
    }
    names.push("task".to_owned());
    if matches!(
        target,
        Some(TargetKind::Event | TargetKind::Scar | TargetKind::Neighbor)
    ) {
        names.push("rider".to_owned());
    }
}

fn column(recipe: &Json, setup: &Json, names: &mut Vec<String>, errors: &mut Vec<String>) {
    let Some(column) = setup.get("column") else {
        return;
    };
    if column.as_record().is_none() {
        errors.push("setup.column must be an object".to_owned());
    } else {
        unknown(column, &["at", "direction"], "setup.column", errors);
        a_position(column.get("at"), "setup.column.at", errors);
        if !["north", "south"].contains(&text(column, "direction")) {
            errors.push("setup.column.direction must be north or south".to_owned());
        }
        if day_of(setup) != COLUMN_DAY
            || recipe
                .get("kind")
                .is_some_and(|kind| kind.as_str() != Some("city"))
            || extent_scope(recipe) != "full"
        {
            errors.push("setup.column requires day 13 and a full city scene".to_owned());
        }
    }
    for truck in 1..=tuning::COLUMN_TRUCKS {
        names.push(format!("truck_{truck}"));
    }
}

/// The events and the actors the scene stands, each under a name of its own.
fn cast(rows: &EventCatalogue, setup: &Json, names: &mut Vec<String>, errors: &mut Vec<String>) {
    let mut masts: Vec<String> = Vec::new();
    for collection in ["events", "actors"] {
        if is_no_list(setup, collection) {
            errors.push(format!("setup.{collection} must be an array"));
            continue;
        }
        let at = format!("setup.{collection}");
        for entry in list(setup, collection) {
            if entry.as_record().is_none() {
                errors.push(format!("{at} entries must be objects"));
                continue;
            }
            let fields: &[&str] = if collection == "events" {
                &[
                    "name",
                    "row",
                    "at",
                    "path",
                    "age",
                    "route_seed",
                    "mast_id",
                    "heat",
                    "hold",
                    "charging",
                    "relentless",
                ]
            } else {
                &["name", "kind", "at", "direction", "speed"]
            };
            unknown(entry, fields, &at, errors);
            let name = text(entry, "name");
            if name.is_empty() || names.iter().any(|known| known == name) {
                errors.push(format!("{at}.name must be a unique nonempty name"));
            } else {
                names.push(name.to_owned());
            }
            a_position(entry.get("at"), &format!("{at}.at"), errors);
            if collection == "events" {
                event(rows, entry, &at, &mut masts, errors);
            } else {
                actor(entry, &at, errors);
            }
        }
    }
}

fn event(
    rows: &EventCatalogue,
    entry: &Json,
    at: &str,
    masts: &mut Vec<String>,
    errors: &mut Vec<String>,
) {
    let row = entry.get("row").and_then(Json::as_str);
    if row.is_none_or(|row| rows.by_id(row).is_none()) {
        errors.push(format!("{at}.row is an unknown catalogue identifier"));
    }
    if entry.get("mast_id").is_some() {
        // A mast's id is what the day's task and its arrow answer to, so two masts need two, and only a loudspeaker
        // is a mast.
        let id = text(entry, "mast_id");
        if row != Some("loudspeaker") {
            errors.push(format!("{at}.mast_id belongs to a loudspeaker row"));
        } else if id.is_empty() || masts.iter().any(|known| known == id) {
            errors.push(format!("{at}.mast_id must be a unique nonempty string"));
        } else {
            masts.push(id.to_owned());
        }
    }
    let numbers = [
        ("age", 0.0, (0.0, LONGEST_AGE), false),
        ("route_seed", 1.0, (0.0, 2_147_483_647.0), true),
        ("heat", 0.0, (0.0, tuning::RESISTANCE_GOAL as f64), true),
    ];
    for (key, otherwise, bounds, integral) in numbers {
        let otherwise = Json::Number(otherwise);
        let value = entry.get(key).unwrap_or(&otherwise);
        within(
            Some(value),
            &format!("{at}.{key}"),
            bounds,
            integral,
            errors,
        );
    }
    for key in ["hold", "charging", "relentless"] {
        if is_no_flag(entry, key) {
            errors.push(format!("{at}.{key} must be true or false"));
        }
    }
    if is_no_list(entry, "path") {
        errors.push(format!("{at}.path must be an array"));
    } else {
        for point in list(entry, "path") {
            a_position(Some(point), &format!("{at}.path"), errors);
        }
    }
}

fn actor(entry: &Json, at: &str, errors: &mut Vec<String>) {
    if !["walker", "car"].contains(&text(entry, "kind")) {
        errors.push(format!("{at}.kind must be walker or car"));
    }
    if !CARDINALS.contains(&text(entry, "direction")) {
        errors.push(format!("{at}.direction must be cardinal"));
    }
    if let Some(speed) = entry.get("speed") {
        within(
            Some(speed),
            &format!("{at}.speed"),
            (0.0, 1000.0),
            false,
            errors,
        );
    }
}

fn together(setup: &Json, errors: &mut Vec<String>) {
    if setup.get("column").is_some() && !list(setup, "events").is_empty() {
        errors.push("setup.column cannot accompany other pinned events".to_owned());
    }
    let background = object(setup, "background");
    if flag(background, "crowd") {
        for actor in list(setup, "actors") {
            if !flag(background, "uniform_walkers") || text(actor, "kind") != "walker" {
                errors.push(
                    "background crowd accepts only pinned walkers with uniform_walkers enabled"
                        .to_owned(),
                );
            }
        }
    }
}

fn playback_rules(playback: &Json, errors: &mut Vec<String>) {
    let fields = [
        "walk",
        "smooth",
        "duration",
        "capture_at",
        "camera",
        "caption",
        "title",
        "observations",
        "settled_camera",
    ];
    unknown(playback, &fields, "playback", errors);
    let five = Json::Number(5.0);
    let duration = playback.get("duration").unwrap_or(&five);
    within(
        Some(duration),
        "playback.duration",
        (A_FRAME, 240.0),
        false,
        errors,
    );
}

fn walk_and_camera(walks: &dyn WalkWords, playback: &Json, errors: &mut Vec<String>) {
    let walk = playback.get("walk");
    let is_walk = walk.is_none_or(|walk| {
        walk.as_str()
            .is_some_and(|script| script.is_empty() || walks.reads(script))
    });
    if !is_walk {
        errors.push("playback.walk is not a valid timed movement script".to_owned());
    }
    for key in ["smooth", "settled_camera"] {
        if is_no_flag(playback, key) {
            errors.push(format!("playback.{key} must be boolean"));
        }
    }
    for key in ["caption", "title"] {
        if playback
            .get(key)
            .is_some_and(|value| value.as_str().is_none())
        {
            errors.push(format!("playback.{key} must be text"));
        }
    }
    if is_no_object(playback, "camera") {
        errors.push("playback.camera must be an object".to_owned());
        return;
    }
    let camera = object(playback, "camera");
    let fields = [
        "zoom",
        "zoom_out",
        "zoom_delay",
        "landscape_margin",
        "fixed",
        "fixed_offset",
    ];
    unknown(camera, &fields, "playback.camera", errors);
    if is_no_flag(camera, "fixed") {
        errors.push("playback.camera.fixed must be boolean".to_owned());
    }
    if camera.get("fixed_offset").is_some()
        && (!flag(camera, "fixed") || !is_tuple(camera.get("fixed_offset"), 2, false))
    {
        errors
            .push("playback.camera.fixed_offset requires fixed true and [x,y] numbers".to_owned());
    }
    for (key, value) in camera
        .as_record()
        .into_iter()
        .flat_map(|record| record.iter())
    {
        let low = match key.as_str() {
            "fixed" | "fixed_offset" => continue,
            "zoom_delay" | "landscape_margin" => 0.0,
            _ => 0.001,
        };
        let high = if key == "landscape_margin" {
            4096.0
        } else {
            240.0
        };
        let at = format!("playback.camera.{key}");
        within(Some(value), &at, (low, high), false, errors);
    }
}

fn observations(
    rows: &EventCatalogue,
    playback: &Json,
    names: &[String],
    errors: &mut Vec<String>,
) {
    if is_no_list(playback, "observations") {
        errors.push("playback.observations must be an array".to_owned());
        return;
    }
    for check in list(playback, "observations") {
        if check.as_record().is_none() {
            errors.push("playback.observations entries must be objects".to_owned());
            continue;
        }
        observation(rows, playback, names, check, errors);
    }
}

fn observation(
    rows: &EventCatalogue,
    playback: &Json,
    names: &[String],
    check: &Json,
    errors: &mut Vec<String>,
) {
    let fields = [
        "tick",
        "subject",
        "condition",
        "at",
        "distance",
        "half",
        "walkers",
        "cars",
    ];
    unknown(check, &fields, "observation", errors);
    let condition = text(check, "condition");
    // A crowd is met at some time in the play, not on a tick the recipe names.
    if condition != "crowd" {
        let last = duration_of(playback) * STEPS_PER_SECOND as f64;
        within(
            check.get("tick"),
            "observation.tick",
            (0.0, last),
            true,
            errors,
        );
    } else if check.get("tick").is_some() {
        errors.push(
            "observation.tick: crowd is watched over the whole play and takes no tick".to_owned(),
        );
    }
    let subject = text(check, "subject");
    let is_a_row = subject
        .strip_prefix(ROW_SUBJECT)
        .is_some_and(|row| rows.by_id(row).is_some());
    if !names.iter().any(|name| name == subject) && !is_a_row {
        errors.push("observation.subject is not a named actor or row:<catalogue id>".to_owned());
    }
    if !CONDITIONS.contains(&condition) {
        errors.push("observation.condition is unsupported".to_owned());
    }
    if ["offered", "done", "arrowed", "unarrowed"].contains(&condition)
        && !["mark", "task"].contains(&subject)
    {
        errors.push(format!(
            "observation.condition {condition} asks about the task's mark or target"
        ));
    }
    if condition == "clear_of_both_views" {
        let half = check.get("half");
        let is_above_nothing = |index: usize| {
            half.and_then(Json::as_list)
                .and_then(|half| half.get(index))
                .and_then(number)
                .is_some_and(|value| value > 0.0)
        };
        if !is_tuple(half, 2, false) || !is_above_nothing(0) || !is_above_nothing(1) {
            errors.push(
                "observation.half: clear_of_both_views needs [half width, half height] in px"
                    .to_owned(),
            );
        }
    } else if check.get("half").is_some() {
        errors.push("observation.half belongs to clear_of_both_views".to_owned());
    }
    if ["near", "beyond"].contains(&condition) {
        a_position(check.get("at"), "observation.at", errors);
    }
    if ["near", "beyond", "near_player"].contains(&condition) {
        within(
            check.get("distance"),
            "observation.distance",
            (0.0, 10000.0),
            false,
            errors,
        );
    }
    if condition == "crowd" {
        if subject != "player" {
            errors.push(
                "observation.condition crowd asks about the picture round the player".to_owned(),
            );
        }
        let refused = errors.len();
        let zero = Json::Number(0.0);
        for key in ["walkers", "cars"] {
            let value = check.get(key).unwrap_or(&zero);
            let at = format!("observation.{key}");
            within(Some(value), &at, (0.0, 1000.0), true, errors);
        }
        let asked = |key| check.get(key).and_then(number).unwrap_or(0.0);
        // Asked only of two numbers: a count of another kind cannot be compared with one.
        if errors.len() == refused && asked("walkers") == 0.0 && asked("cars") == 0.0 {
            errors.push(
                "observation.walkers or cars: crowd asks for at least one of either".to_owned(),
            );
        }
    } else if check.get("walkers").is_some() || check.get("cars").is_some() {
        errors.push("observation.walkers and cars belong to crowd".to_owned());
    }
}

/// `setup.route_bag`: what she meets on her route, drawn from a bag the recipe rigs.
fn route_bag(rows: &EventCatalogue, recipe: &Json, errors: &mut Vec<String>) {
    let setup = object(recipe, "setup");
    let Some(bag) = setup.get("route_bag") else {
        return;
    };
    if bag.as_record().is_none() {
        errors.push("setup.route_bag must be an object".to_owned());
        return;
    }
    let fields = ["marbles", "pre_bag", "owed", "first_after"];
    unknown(bag, &fields, "setup.route_bag", errors);
    let day = day_of(setup);
    for field in ["marbles", "pre_bag"] {
        if is_no_list(bag, field) {
            errors.push(format!(
                "setup.route_bag.{field} must be an array of catalogue ids"
            ));
            continue;
        }
        for id in list(bag, field) {
            let is_sited = id
                .as_str()
                .and_then(|id| rows.by_id(id))
                .is_some_and(|row| {
                    let mode = row.spawn_mode_on(day);
                    row.available_on(day)
                        && (row.is_sent_ahead()
                            || matches!(mode, SpawnMode::AheadOfPlayer | SpawnMode::TowardPlayer))
                });
            if !is_sited {
                errors.push(format!(
                    "setup.route_bag.{field}: {} is not a row the director sites on day {day}",
                    written(Some(id))
                ));
            }
        }
    }
    // A bag that names no marbles at all has none.
    if !is_no_list(bag, "marbles") && list(bag, "marbles").is_empty() {
        errors.push("setup.route_bag.marbles: the ordinary bag needs a marble".to_owned());
    }
    if let Some(owed) = bag.get("owed") {
        within(
            Some(owed),
            "setup.route_bag.owed",
            (0.0, 1000.0),
            true,
            errors,
        );
    }
    if let Some(after) = bag.get("first_after") {
        within(
            Some(after),
            "setup.route_bag.first_after",
            (0.0, 600.0),
            false,
            errors,
        );
    }
}

#[cfg(test)]
mod tests;
