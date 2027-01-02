//! What every row of the catalogue promises her, whatever its numbers are: a warning she can walk away from, a price for
//! walking through it, a body where it stands still, and an end of the day she can reach and run from.
//!
//! The promises are the whole catalogue's, built on the game's own streets, so the rows are not mocked. Carries over
//! `tests/test_acts.gd`, `test_events_costs.gd`, `test_events_emission.gd`, `test_events_solid.gd` and
//! `test_take_spec.gd`.

use base::floats::{is_equal_approx, maxf};
use base::{
    CitySizes, EventKind, StreetLattice, TileType, VehicleFootprint, crowd_numbers, tuning,
};
use rows::event_def::{Pavement, SpawnMode};
use rows::{BodySpec, DaySpec, EventCatalogue, EventDef, Pictogram, SidewalkStance, TakeSpec};
use std::rc::Rc;

/// What the baby's meter loses a second while she runs, and gains by it: numbers of the part `her`.
const DECAY_RUNNING: f64 = 0.5;
const FROM_RUNNING: f64 = 14.0;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// Every row a day of the run may hold.
fn every(rows: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let mut found: Vec<Rc<EventDef>> = Vec::new();
    for day in 0..=tuning::RUN_LENGTH_DAYS {
        for row in rows.available_on(day, 0) {
            if !found.iter().any(|other| Rc::ptr_eq(other, &row)) {
                found.push(row);
            }
        }
    }
    assert!(found.len() > 30, "the sweep has rows to ask");
    found
}

fn row(rows: &EventCatalogue, id: &str) -> Rc<EventDef> {
    rows.by_id(id)
        .unwrap_or_else(|| panic!("the catalogue has {id}"))
}

fn cost_to_run_through(row: &EventDef) -> f64 {
    let across = row.heard_within() * 2.0;
    let mean =
        row.walk_through_cost() / (across / tuning::WALK_SPEED) + tuning::EXCITEMENT_DECAY_WALKING;
    (mean - DECAY_RUNNING + FROM_RUNNING) * across / tuning::RUN_SPEED
}

/// Every contract a row owes, the warning she can walk away from above all, at every heat and on every day.
#[test]
fn every_row_keeps_its_contracts() {
    let rows = catalogue();
    let timing = rows.charger_timing();
    for row in every(&rows) {
        for level in 0..=EventCatalogue::heat_levels() {
            for day in 1..=tuning::RUN_LENGTH_DAYS {
                let faults = row.for_day(day).at_heat(level, &timing).validate();
                assert!(
                    faults.is_empty(),
                    "{} on day {day} at heat {level}: {faults:?}",
                    row.id()
                );
            }
        }
    }
}

/// An event is put in the world as she comes within the streaming's radius of it, so a field wider than that radius
/// would be dropped on her from inside its own edge.
#[test]
fn the_streaming_puts_a_row_in_the_world_before_she_is_inside_its_field() {
    let rows = catalogue();
    let timing = rows.charger_timing();
    let mut widest = 0.0;
    for row in every(&rows).iter().chain(rows.all()) {
        for level in 0..=EventCatalogue::heat_levels() {
            for day in 1..=tuning::RUN_LENGTH_DAYS {
                let as_it_stands = row.for_day(day).at_heat(level, &timing);
                let heard = as_it_stands.heard_within();
                assert!(
                    heard < tuning::EVENT_STREAM_RADIUS,
                    "{} on day {day} at heat {level} is heard {heard} px off",
                    row.id()
                );
                if heard > widest {
                    widest = heard;
                }
            }
        }
    }
    assert!(widest > 0.0, "there were fields to ask");
}

#[test]
fn a_scripted_row_comes_no_earlier_than_its_act() {
    let rows = catalogue();
    let mut asked = 0;
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        for row in rows.of_kind(EventKind::Scripted, day, 0) {
            asked += 1;
            let from = tuning::act_for_day(row.own_first_day());
            assert!(
                from <= tuning::act_for_day(day),
                "{} on day {day}",
                row.id()
            );
        }
    }
    assert!(asked > 0, "the days have scripted rows");
}

#[test]
fn a_protest_is_worse_later_than_when_she_saw_it() {
    let rows = catalogue();
    let protest = row(&rows, "protest");
    let ceiling = protest.peak_through(0.0, protest.lasts_for(), 1.0);
    let beat = protest.pulses_every();
    assert!(ceiling > protest.peak() && beat > 0.0);
    let highest = |from: f64| {
        let steps = (beat * 60.0).round() as i64;
        (1..=steps).fold(0.0, |peak, step| {
            let age = from + step as f64 / 60.0;
            let into = age - protest.telegraphs_for();
            maxf(peak, protest.peak_through(age, into, -1.0))
        })
    };
    let from = protest.telegraphs_for() + 0.05;
    let late = highest(from + beat + protest.lasts_for() * 0.75);
    assert!(late > highest(from) * 1.3);
    assert!(late <= ceiling + 0.01);
}

#[test]
fn running_is_the_answer_to_a_pursuer_and_to_nothing_else() {
    let rows = catalogue();
    let mut pursuers = 0;
    for row in every(&rows) {
        let named = row.id();
        // The one row that is cheaper run past, a design decision.
        if named == "car_accident" {
            assert!(
                cost_to_run_through(&row) < row.walk_through_cost(),
                "{named} needs no excuse"
            );
        } else if row.pursues() {
            pursuers += 1;
            assert!(
                row.chase_speed() > tuning::WALK_SPEED,
                "{named} catches whoever walks"
            );
            assert!(
                row.chase_speed() < tuning::RUN_SPEED,
                "{named} catches nobody who runs"
            );
            assert!(row.ends_the_day(), "{named} is worth running from");
            let gained = (tuning::RUN_SPEED - row.chase_speed()) * row.lasts_for();
            assert!(
                gained >= row.core_within(),
                "{named} is outrun by more than its reach"
            );
            assert!(
                row.lasts_for() <= tuning::PURSUIT_TIME,
                "{named} gives up in time"
            );
        } else {
            assert!(
                cost_to_run_through(&row) > row.walk_through_cost(),
                "running through {named}"
            );
        }
    }
    assert!(pursuers > 0);
}

#[test]
fn nothing_chases_her_before_the_run_is_taught() {
    let rows = catalogue();
    for day in 1..tuning::RUN_TAUGHT_DAY {
        assert!(
            rows.available_on(day, 0).iter().all(|row| !row.pursues()),
            "day {day}"
        );
    }
    let taught = rows.available_on(tuning::RUN_TAUGHT_DAY, 0);
    assert!(taught.iter().any(|row| row.pursues()));
}

#[test]
fn walking_through_a_field_costs_more_than_walking_round_it() {
    let rows = catalogue();
    for row in every(&rows) {
        let named = row.id();
        // Scenery, which is allowed to be free.
        if row.peak() <= 0.0
            || ["burnt_shell", "poster_crew", "poster_crew_square"].contains(&named)
        {
            continue;
        }
        if ["chatting_mother", "checkpoint_hut"].contains(&named) {
            assert!(row.detains_her(), "{named} charges by holding her");
        } else {
            assert!(row.walk_through_cost() > 0.0, "{named}");
        }
    }
    let dog = row(&rows, "dog_walker").walk_through_cost();
    assert!(
        dog > tuning::EXCITEMENT_CALM_THRESHOLD * 0.4,
        "she has a reason to cross the street"
    );
}

/// Held so that a change to his warning or to her pace does not make him cheaper unseen.
#[test]
fn a_full_pass_of_the_cyclist_stays_as_dear() {
    let cost = row(&catalogue(), "cyclist").walk_through_cost();
    assert!((cost - 16.0).abs() <= 0.1, "{cost}");
}

#[test]
fn a_sidewalk_can_be_blocked_on_day_one_and_its_street_cannot() {
    let rows = catalogue();
    let sidewalk = (rows.lattice().sidewalk() * tuning::TILE_SIZE) as f64;
    let mut blockers = 0;
    for row in rows.available_on(1, 0) {
        if row.obstructs_within() <= 0.0 || !row.stands_on(TileType::Sidewalk) {
            continue;
        }
        blockers += 1;
        let [across, up] = [false, true].map(|up| row.body().half_across_its_street(up));
        assert!(maxf(across, up) < sidewalk, "{} seals the street", row.id());
        assert!(!row.moves(), "{} would pin her on her sidewalk", row.id());
    }
    assert!(blockers > 0);
}

#[test]
fn a_body_leaves_her_a_lane_or_says_that_it_does_not() {
    for row in every(&catalogue()) {
        assert_eq!(SidewalkStance::refusal_of(&row), "", "{}", row.id());
    }
}

#[test]
fn everything_that_stands_still_is_solid() {
    let mut asked = 0;
    for row in every(&catalogue()) {
        if row.moves()
            || row.pursues()
            || row.spawn_mode_on(1) == SpawnMode::AheadOfPlayer
            || !row.look().is_drawn_in_the_world()
            || row.is_a_flock()
            || ["burning_building", "burnt_shell"].contains(&row.id())
        {
            continue;
        }
        asked += 1;
        assert!(row.obstructs_within() > 0.0, "{} stands still", row.id());
    }
    assert!(asked >= 15);
}

#[test]
fn whoever_walks_is_bumped_into() {
    let mut asked = 0;
    for row in every(&catalogue()) {
        if !row.moves()
            || row.drives()
            || row.ends_the_day()
            || row.is_a_flock()
            || row.body().is_walked_round()
            || ["cat_dash", "alley_mouse", "loose_dog"].contains(&row.id())
        {
            continue;
        }
        asked += 1;
        assert!(row.is_bumped_into(), "{} walks", row.id());
    }
    assert!(asked > 0);
}

/// "Nothing vanishes while you are looking at it" (`docs/EVENTS.md`, "Going away"): one with no pace to leave at is gone in
/// the step it ends, where it stands.
#[test]
fn whoever_walks_or_comes_after_her_has_a_pace_to_leave_at() {
    let rows = catalogue();
    for row in every(&rows).into_iter().chain([rows.door_guard()]) {
        if row.moves() || row.pursues() {
            assert!(row.departure_speed() > 0.0, "{} just vanishes", row.id());
        }
    }
}

#[test]
fn a_solid_thing_that_ends_the_day_can_still_be_reached() {
    let mut asked = 0;
    for row in every(&catalogue()) {
        if !row.ends_the_day() || row.obstructs_within() <= 0.0 {
            continue;
        }
        asked += 1;
        let nearest = row.body().nearest_side() + tuning::PLAYER_BODY_RADIUS;
        assert!(nearest < row.core_within(), "{} never fires", row.id());
    }
    assert!(asked > 0);
    let truck = VehicleFootprint::of("backing_truck").half_width(false);
    let nearest = BodySpec::vehicle(&["backing_truck"]).nearest_side();
    assert!(is_equal_approx(nearest, truck), "beside it she is nearest");
}

#[test]
fn a_shouting_man_swells_and_never_falls_silent() {
    let rows = catalogue();
    let man = row(&rows, "homeless_yeller");
    let beat = man.pulses_every();
    assert!(beat > 0.0);
    let from = man.telegraphs_for() + 0.05;
    let (mut lowest, mut highest) = (f64::INFINITY, 0.0);
    for step in 1..=(beat * 60.0) as i64 {
        let into = step as f64 / 60.0;
        let peak = man.peak_through(from + into, into, -1.0);
        lowest = if peak < lowest { peak } else { lowest };
        highest = maxf(highest, peak);
    }
    assert!(lowest > 0.0 && highest > lowest * 2.0);
    assert!(highest <= man.peak() + 0.001);
}

#[test]
fn a_leaf_blower_is_a_busker_with_a_louder_core() {
    let rows = catalogue();
    let (blower, busker) = (row(&rows, "leaf_blower"), row(&rows, "busker"));
    assert!(blower.field().core_reach() > 32.0 && blower.field().core_reach() < 100.0);
    assert_eq!(busker.field().core_rate(), 0.0);
    let near = blower.emission_at_distance(32.0, blower.peak());
    assert_eq!(near, blower.field().core_rate());
    assert!(near > busker.emission_at_distance(32.0, busker.peak()) + 1.0);
    let past = blower.emission_at_distance(100.0, blower.peak());
    assert_eq!(past, busker.emission_at_distance(100.0, busker.peak()));
}

#[test]
fn the_man_who_takes_a_passer_by_can_catch_one() {
    let take = TakeSpec::a_passer_by();
    let walks = tuning::PEDESTRIAN_SPEED.y();
    let hurries = walks * crowd_numbers::YIELD_HURRY;
    assert!(take.runs_at() > hurries);
    assert!(take.runs_at() >= tuning::pursuit_speed_floor());
    assert!(take.runs_at() <= tuning::pursuit_speed_ceiling());
    let makes_way = tuning::CROWD_YIELD_DISTANCE;
    let needs = (take.grabs_within() - makes_way) / (take.runs_at() - walks)
        + (makes_way - take.contact()) / (take.runs_at() - hurries);
    assert!(
        take.gives_up_after() >= needs,
        "he tries long enough to cover his reach"
    );
    assert!(take.grabs_within() >= take.stops_within() + walks * tuning::WARNING_ALONE_MAX);
    // His own body and a walker's, 9 and 7 px, and 4 between them.
    assert!(take.contact() < take.grabs_within() && take.contact() >= 9.0 + 7.0 + 4.0);
}

/// Whoever holds an explosion's crater holds the catalogue's own, so the two are told apart by nobody.
#[test]
fn an_explosion_leaves_the_catalogues_own_crater() {
    let rows = catalogue();
    let left = row(&rows, "finale_explosion").left_behind();
    assert!(Rc::ptr_eq(
        &left.expect("it leaves one"),
        &row(&rows, "lane_crater")
    ));
}

/// Two vans of a day let out the same row, as two of any other kind are the same row.
#[test]
fn every_vehicle_of_a_kind_lets_out_the_same_man() {
    let rows = catalogue();
    let spec = DaySpec::for_day(10, tuning::DAY_LENGTH_SECONDS);
    let mut asked = 0;
    for vehicle in rows.all() {
        let sent = rows.heated(vehicle, EventCatalogue::heat_levels());
        if sent.investigates() {
            asked += 1;
            let (one, other) = (rows.man_out_of(&sent, &spec), rows.man_out_of(&sent, &spec));
            assert!(Rc::ptr_eq(&one, &other), "{}", vehicle.id());
        }
    }
    assert!(asked > 0);
}

/// The old `EventSpawner.as_warned()` and `age_when_warned()`, for whatever is made only once its warning has run.
#[test]
fn whatever_is_made_after_its_warning_comes_in_with_its_telegraph_spent_and_loud_as_it_reaches_her()
{
    for row in every(&catalogue()) {
        let warned = row.as_warned();
        assert!(warned.warns_before_it_exists(), "{}", row.id());
        assert_eq!(
            Rc::ptr_eq(&warned, &row),
            row.warns_before_it_exists(),
            "{}",
            row.id()
        );
        let spent = row.telegraphs_for();
        let age = row.age_when_warned();
        let beat = row.pulses_every();
        if beat <= 0.0 || !row.moves() || row.speed() <= 0.0 {
            assert_eq!(age, spent, "{}", row.id());
            continue;
        }
        assert!(
            age > spent - beat * 0.001 && age < spent + beat,
            "{}: {age}",
            row.id()
        );
        // As old as puts the middle of a beat on the moment it reaches her from just out of sight.
        let flight = base::offscreen::min_boundary() / (row.speed() + tuning::WALK_SPEED);
        let into = (age + flight).rem_euclid(beat);
        assert!(
            is_equal_approx(into, beat * 0.5),
            "{}: {into} of {beat}",
            row.id()
        );
    }
}

/// What the badge at the screen's edge shows, as the player chose it for each (inbox #3062 in amber-hedgehog, and #3105): a
/// pictogram and never the game's own picture, told by its drawing's name, so that a row that names another's pictogram
/// and a pictogram that points at another's drawing are both caught. Everything that is warned of before it is there has
/// its line here.
#[test]
fn whatever_comes_from_beyond_the_edge_is_announced_by_its_pictogram() {
    let rows = catalogue();
    let chosen = [
        ("fire_truck", "ui/edge_fire_truck"),
        ("robber_giving_chase", "ui/edge_robber"),
        ("cyclist", "ui/edge_bicycle"),
        ("charging_dog", "ui/edge_dog"),
        ("policeman_giving_chase", "ui/edge_policeman"),
        ("guardsman_giving_chase", "ui/edge_soldier"),
        ("van_guard_giving_chase", "ui/edge_soldier"),
        ("masked_pursuer", "ui/edge_soldier"),
        ("military_convoy", "ui/edge_army_truck"),
        ("abduction", "ui/edge_van"),
        ("finale_explosion", "ui/edge_explosion"),
    ];
    let sent = Rc::clone(rows.task_guard_sent());
    let of_the_table = chosen.map(|(id, drawing)| (row(&rows, id), drawing));
    for (row, drawing) in of_the_table.into_iter().chain([(sent, "ui/edge_robber")]) {
        let (id, warned) = (row.id(), row.as_warned());
        let shown = warned.look().pictogram().map(Pictogram::picture);
        assert_eq!(shown, Some(drawing), "{id}");
        assert!(warned.announces_its_coming(tuning::WALK_SPEED), "{id}");
        assert_eq!(warned.validate(), Vec::<String>::new(), "{id}");
    }
    for row in rows.all() {
        let is_warned_of = row.as_sent_ahead().warns_before_it_exists();
        let has_a_line = chosen.iter().any(|(id, _)| *id == row.id());
        assert!(!is_warned_of || has_a_line, "{}", row.id());
    }
}

/// How far from where she steps out a row is refused (`clearance_around_her()`, after the old
/// `tests/test_events_start_clearance.gd`): one that ends the day further than it reaches her with its field, so that
/// she never steps out under its mark; one that does not only as far as its body asks, however far it is heard; and
/// one with neither not at all.
#[test]
fn what_ends_the_day_is_kept_off_her_door_by_its_field_and_anything_else_by_its_body() {
    let rows = catalogue();
    let (mut deadly_past_its_body, mut heard_past_the_clearance, mut neither) = (0, 0, 0);
    for row in every(&rows) {
        let clear = rows::event_rules::clearance_around_her(&row);
        let body = row.obstructs_within();
        if row.ends_the_day() {
            assert!(clear > row.heard_within(), "{}: {clear}", row.id());
            deadly_past_its_body += i32::from(row.heard_within() > body + tuning::TILE_SIZE as f64);
        } else if body > 0.0 {
            assert!(
                clear > body + tuning::PLAYER_BODY_RADIUS,
                "{}: {clear}",
                row.id()
            );
            heard_past_the_clearance += i32::from(row.heard_within() > clear);
        } else {
            assert_eq!(clear, 0.0, "{}", row.id());
            neither += 1;
        }
    }
    // The cases are real: a deadly field wider than its body, a harmless one heard past the clearance, and a row with
    // nothing to stand inside.
    assert!(
        deadly_past_its_body > 0 && heard_past_the_clearance > 0 && neither > 0,
        "{deadly_past_its_body} {heard_past_the_clearance} {neither}"
    );
}

/// Carried from `tests/test_events_placement.gd`: a row pinned to one side of a sidewalk lists no ground that has no
/// sides, a square say, since none of that ground would ever be offered to it and the row would quietly be gone from
/// it.
#[test]
fn a_pinned_row_lists_only_ground_that_has_sides() {
    let catalogue = catalogue();
    let mut asked = 0;
    for row in every(&catalogue) {
        if row.sidewalk_lane() == Pavement::Any {
            continue;
        }
        for ground in row.ground_kinds() {
            assert_eq!(ground, TileType::Sidewalk, "{}", row.id());
            asked += 1;
        }
    }
    assert!(asked >= 4, "{asked}");
}
