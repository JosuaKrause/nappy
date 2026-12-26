//! Every row of the catalogue and every row made out of one, asked every question its parts are asked.

use crate::said::{Said, Say, Tables, all};
use base::{Cell, EventKind, Rect, StreetLattice, TileType, Vec2, tuning};
use rows::event_def::SpawnMode;
use rows::placement_ground::Kind;
use rows::pursuit_spec::Start;
use rows::{
    DaySpec, EventCatalogue, EventDef, PictureSizes, SidewalkStance, event_boxes, event_rules,
};
use std::rc::Rc;

const DAYS: i64 = 14;
const AWAY: &[f64] = &[
    0.0, 10.0, 31.5, 47.0, 64.0, 90.25, 128.0, 200.0, 333.3, 500.0,
];
const AGES: &[f64] = &[0.0, 0.4, 1.0, 1.7, 2.5, 6.0, 13.0, 40.0];
const RATES: &[f64] = &[0.5, 3.0, 9.0, 24.0];
const CELLS: &[Cell] = &[
    Cell::new(3, 7),
    Cell::new(41, 12),
    Cell::new(90, 77),
    Cell::new(8, 101),
];
const EITHER: &[bool] = &[false, true];
const EVENT_KINDS: &[EventKind] = &[
    EventKind::Ambient,
    EventKind::Recurring,
    EventKind::OneShot,
    EventKind::Scripted,
];
const GROUNDS: &[Kind] = &[Kind::Street, Kind::Junction, Kind::Alley, Kind::Open];
pub const TILES: &[TileType] = &[
    TileType::Building,
    TileType::Sidewalk,
    TileType::Road,
    TileType::Crossing,
    TileType::Park,
    TileType::Square,
    TileType::Alley,
    TileType::Playground,
    TileType::Home,
    TileType::Forest,
    TileType::QuietSquare,
    TileType::Courtyard,
    TileType::Spoiled,
];
pub const PLACES: &[Vec2] = &[
    Vec2::new(20.0, 0.0),
    Vec2::new(-48.0, 33.0),
    Vec2::new(7.5, 120.0),
    Vec2::new(-150.0, -90.0),
];

/// The rows of one table, each under the name of its column.
type Named = Vec<(String, Rc<EventDef>)>;

/// A row's answers, each under its question.
type Answers = Vec<(String, String)>;

/// Asks every question named of a part, or writes `none` for each where the row has no such part.
macro_rules! answers {
    ($answers:ident, $part:literal, if $asked:ident, [$($question:ident),* $(,)?]) => {
        $($answers.push((
            concat!($part, ".", stringify!($question)).to_owned(),
            $asked.map(|part| part.$question()).say(),
        ));)*
    };
    ($answers:ident, $part:literal, $asked:ident, [$($question:ident),* $(,)?]) => {
        $($answers.push((
            concat!($part, ".", stringify!($question)).to_owned(),
            $asked.$question().say(),
        ));)*
    };
}

pub fn ask_all(tables: &mut Tables, sizes: &PictureSizes, lattice: &Rc<StreetLattice>) {
    let timing = EventCatalogue::shipped_charger_timing();
    let rows = EventCatalogue::new(&timing, lattice);
    let mut made: Named = rows
        .all()
        .iter()
        .map(|row| (row.id().to_owned(), Rc::clone(row)))
        .collect();
    for row in [
        Rc::clone(rows.escape_van()),
        Rc::clone(rows.building_fire()),
        Rc::clone(rows.explosion_outside()),
        Rc::clone(rows.building_rat()),
        Rc::clone(rows.task_guard()),
        Rc::clone(rows.task_guard_sent()),
        rows.escape_roadblock(),
        rows.mark_guard(),
        rows.door_guard(),
        rows.neighbor_heading_home(),
        rows.mast().expect("the catalogue has the mast"),
    ] {
        made.push((format!("made:{}", row.id()), row));
    }
    for row in rows.all() {
        if let Some(left) = row.left_behind() {
            made.push((format!("left:{}", row.id()), left));
        }
        let lesson = rows.lesson_of(row);
        if !Rc::ptr_eq(&lesson, row) {
            made.push((format!("lesson:{}", row.id()), lesson));
        }
    }
    for day in [8, 10] {
        let spec = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS);
        made.push((format!("on foot on {day}"), rows.on_foot_on(&spec)));
        for vehicle in rows.all() {
            for level in [0, EventCatalogue::heat_levels()] {
                let sent = rows.heated(vehicle, level);
                if sent.investigates() || sent.takes_a_passer_by_by().is_some() {
                    let named = format!("out of {} at {level} on {day}", vehicle.id());
                    made.push((named, rows.man_out_of(&sent, &spec)));
                }
            }
        }
    }
    let first: Vec<Answers> = made.iter().map(|(_, row)| ask(sizes, row)).collect();
    write(tables, "the rows", &made, &first);
    let mut other = |named: &str, as_what: &dyn Fn(&Rc<EventDef>) -> Rc<EventDef>| {
        let mut changed = Named::new();
        let mut said = Vec::new();
        for ((name, row), before) in made.iter().zip(&first) {
            let another = as_what(row);
            if Rc::ptr_eq(&another, row) {
                continue;
            }
            let mut answers = ask(sizes, &another);
            for (answer, (_, written)) in answers.iter_mut().zip(before) {
                if answer.1 == *written {
                    "=".clone_into(&mut answer.1);
                }
            }
            said.push(answers);
            changed.push((name.clone(), another));
        }
        if !changed.is_empty() {
            write(tables, named, &changed, &said);
        }
    };
    for level in 1..=EventCatalogue::heat_levels() {
        other(&format!("at heat {level}"), &|row| {
            row.at_heat(level, &timing)
        });
    }
    for day in 1..=DAYS {
        other(&format!("for day {day}"), &|row| row.for_day(day));
    }
    other("as sent ahead", &|row| {
        if row.is_sent_ahead() {
            row.as_sent_ahead()
        } else {
            Rc::clone(row)
        }
    });
    other("as warned first", &|row| {
        if row.warns_before_it_exists() {
            row.as_warned_first()
        } else {
            Rc::clone(row)
        }
    });
    other("coming quietly", &|row| {
        if row.pursues() {
            row.as_coming_quietly(1.5, 90.0, "quiet")
        } else {
            Rc::clone(row)
        }
    });
    let (up, across) = (lattice.up(), lattice.across());
    let on_up = Vec2::new(up.middle_px(1), across.px_of(across.block_middle(1)));
    let on_across = Vec2::new(up.px_of(up.block_middle(1)), across.middle_px(1));
    other("on a street up", &|row| row.on_the_street_at(on_up));
    other("on a street across", &|row| row.on_the_street_at(on_across));
    for place in 0..3 {
        other(&format!("in a row {place}"), &|row| {
            row.in_a_row_from(on_up, place)
        });
    }
    other(
        "without its aftermath",
        &EventCatalogue::without_its_aftermath,
    );
    ask_the_catalogue(tables, &rows);
}

fn write(tables: &mut Tables, named: &str, rows: &Named, said: &[Answers]) {
    let columns: Vec<&str> = rows.iter().map(|(name, _)| name.as_str()).collect();
    tables.begin(named, &columns);
    for (at, (question, _)) in said[0].iter().enumerate() {
        tables.line(
            question,
            said.iter().map(|answers| answers[at].1.clone()).collect(),
        );
    }
}

fn ask(sizes: &PictureSizes, row: &Rc<EventDef>) -> Answers {
    let mut answers = Answers::new();
    let part = &**row;
    answers!(
        answers,
        "row",
        part,
        [
            id,
            ambient_source,
            ground_shape,
            has_a_body,
            takes_its_ground,
            solid_reach,
            is_solid_in_parts,
            shuts_a_street_by_its_noise,
            moves,
            speed,
            drawn_as_often,
            is_weighed_on_ground_it_cannot_stand_on,
            most_in_a_day,
            lasts_for,
            is_sent_ahead,
            is_set_off_by_a_place,
            sets_off_within,
            is_warned_in_its_lane,
            keeps_to_the_carriageway,
            departure_speed,
            investigates,
            presses_by_its_men,
            keeps_its_mens_least_gap,
            its_man_warns_by_his_raised_hand_alone,
            names_its_mens_catch,
            counts_its_men_as,
            lets_out,
            is_bumped_into,
            obstructs_within,
            is_a_one_shot_off_her_way,
            is_handed_to_her_walk,
            is_sited_from_her_walk,
            stands_at_a_front,
            is_a_set_piece_on_her_way,
            is_a_mast,
            is_scenery,
            is_a_one_shot,
            ground_kinds,
            sidewalk_lane,
            leaves_a_lane,
            shuts_its_sidewalk,
            stands_off_its_tile_by,
            takes_no_corner,
            stands_in_ranks,
            is_parked_along_its_street,
            burns_its_front,
            calls_in,
            own_first_day,
            notice_within,
            chase_speed,
            leaves_its_body,
            walks_round_buildings,
            answers_to_heat,
            detain_distance,
            is_drawn_to_sack_piles,
            spans_the_street,
            takes_of_a_street,
            lethal_reach,
            catch_shuts_within,
            standoff_reach,
            gets_out_no_nearer_than,
            lunge_is_inside_the_catch,
            runs_at_a_passer_by_outside_the_band,
            takes_a_passer_by_by,
            comes_for_her_one_in,
            charges_counted_as,
            loss_named_as,
            minimum_telegraph,
            ahead_of_player_lead,
            nearest_crouch,
            warning_time,
            warned_for,
            holds_still,
            waits_for_her,
            warns_quietly,
            warns_before_it_exists,
            nearest_it_is_created,
            comes_down_her_line,
            comes_toward_her,
            is_placed_on_the_map,
            field_reach,
            walk_through_cost,
            stands_on_its_band_middle,
            stands_by_its_lane,
            stands_at_its_kerb,
            stands_mid_street,
            stands_off_the_route,
            stands_only_in_alleys,
            has_a_field,
            pulses_every,
            peak,
            core_rate,
            core_reach,
            datum,
            passes_walls,
            silent_beyond,
            has_a_line_to_avoid,
            reaches_the_far_lane,
            is_heard_at_the_far_column,
            line_reach,
            loud_within,
            comes_all_at_once,
            approach_speed,
            heard_within,
            core_within,
            ends_the_day,
            is_ambient,
            drives,
            vehicle_ground,
            drives_at_its_real_size,
            turns_on,
            pursues,
            is_after_a_passer_by,
            parks_where_it_arrives,
            was_sent_at_her,
            paces_a_beat,
            leaves_behind,
            left_behind,
            scar_id,
            picture,
            out_of_sight_beyond,
            is_a_flock,
            detains_her,
            detains_for,
            detains_again,
            is_a_boom,
            stands_as_a_fixed_body,
            counts_as_one_barrier,
            telegraphs_for,
            telegraphs_its_coming,
            warns_by_the_raised_hand_alone,
            comes_again_every
        ]
    );
    let part = row.body();
    answers!(
        answers,
        "body",
        part,
        [
            spans_a_street,
            spans,
            spans_the_road,
            has_a_body,
            ground_shape,
            stands_on_its_ground,
            fills_as,
            keeps_to_its_house,
            loops_as,
            vehicles,
            row_on_the_road,
            obstructs_within,
            solid_reach,
            nearest_side,
            is_one_of_a_row,
            is_somebody,
            is_solid_with_no_shape,
            pieces,
            declared_pieces,
            people_beside,
            solid_from,
            is_a_boom,
            is_walked_round,
            keeps_off_tree_pits,
            is_bumped_into,
            says_what_it_stands_as,
            parks,
            says_whether_it_parks,
            lies,
            drawn_width
        ]
    );
    let part = row.field();
    answers!(
        answers,
        "field",
        part,
        [
            has_a_field,
            peak,
            core_within,
            heard_within,
            core_rate,
            core_reach,
            pulses_every,
            passes_walls,
            counts_as_one_barrier,
            is_priced_from_its_centre,
            silent_beyond
        ]
    );
    let part = row.lethal();
    answers!(answers, "lethal", part, [ends_the_day]);
    let part = row.route();
    answers!(
        answers,
        "route",
        part,
        [moves, speed, kind, paces_a_beat, parks_where_it_arrives]
    );
    let part = row.flock();
    answers!(
        answers,
        "flock",
        part,
        [keeps_to_the_ground, is_a_flock, count, spread]
    );
    let part = row.look();
    answers!(
        answers,
        "look",
        part,
        [
            picture,
            is_drawn_in_the_world,
            warning_picture,
            casts_a_shadow,
            trails_behind,
            may_be_drawn_as_a_pelican,
            flashes_as_it_goes_off,
            faces_along_its_street,
            guard_sides
        ]
    );
    let part = row.hold();
    answers!(
        answers,
        "hold",
        part,
        [detains_her, detains_for, past_its_edge, detains_again]
    );
    let part = row.thought();
    answers!(
        answers,
        "thought",
        part,
        [is_declared, raises, called_as, may_be_crossed_for]
    );
    let part = row.warning();
    answers!(
        answers,
        "warning",
        part,
        [
            telegraphs_for,
            holds_still,
            begins_when_she_sees_it,
            over_within,
            telegraphs_its_coming,
            is_warned_first,
            warns_by_the_raised_hand_alone,
            badge_notice
        ]
    );
    let part = row.pursuit();
    answers!(answers, "pursuit", if part, [speed, start, warns_for, stands_for_its_notice, walk_speed, lunge_reach, least_gap, is_after_a_passer_by, stop_excitement, leaves_its_body_standing, is_drawn_over_the_street, walks_round_buildings]);
    let part = row.notice();
    answers!(answers, "notice", if part, [within, is_quiet]);
    let mut say = |question: &str, answer: String| answers.push((question.to_owned(), answer));
    say(
        "pursuit.take",
        row.pursuit().and_then(|part| part.take()).say(),
    );
    // The old game answers yes or no and reports what is wrong, ours answers what is wrong.
    say("row.validate", row.validate().is_empty().say());
    say(
        "row.is_of_kind",
        all(EVENT_KINDS, |kind| row.is_of_kind(kind)),
    );
    say("row.noun_for", all(&[1, 2], |count| row.noun_for(count)));
    say("row.weight_on", all(GROUNDS, |kind| row.weight_on(kind)));
    let days: Vec<i64> = (1..=DAYS).collect();
    say(
        "row.spawn_mode_on",
        all::<_, SpawnMode>(&days, |day| row.spawn_mode_on(day)),
    );
    say(
        "row.is_past_its_switch_on",
        all(&days, |day| row.is_past_its_switch_on(day)),
    );
    say("row.available_on", all(&days, |day| row.available_on(day)));
    say(
        "row.is_drawn_by_units",
        all(&days, |day| row.is_drawn_by_units(day, "")),
    );
    say(
        "row.is_drawn_by_units.besides",
        all(&days, |day| row.is_drawn_by_units(day, row.id())),
    );
    say("row.stands_on", all(TILES, |tile| row.stands_on(tile)));
    let starts = [
        Start::Notices,
        Start::SetsOffBesideHer,
        Start::ChargesAtOnce,
    ];
    say("row.starts_by", all(&starts, |start| row.starts_by(start)));
    say(
        "row.crouch_for_a_run",
        all(AWAY, |run| row.crouch_for_a_run(run)),
    );
    say(
        "row.age_at_a_point_of_its_beat",
        all(&[0.0, 0.2, 0.5, 0.75, 1.0], |point| {
            row.age_at_a_point_of_its_beat(point)
        }),
    );
    say("row.emission_at", all(PLACES, |at| row.emission_at(at)));
    say(
        "row.emission_at_distance",
        all(AWAY, |px| row.emission_at_distance(px, row.peak())),
    );
    say(
        "row.peak_through",
        all(AGES, |age| row.peak_through(age, age - 1.0, 0.0)),
    );
    say(
        "row.peak_through.beat",
        all(AGES, |age| row.peak_through(age, -1.0, 0.3)),
    );
    say(
        "row.bird_emission_at",
        all(AWAY, |px| row.bird_emission_at(px, 0.25, 90.0)),
    );
    say("row.reach_above", all(RATES, |rate| row.reach_above(rate)));
    say(
        "row.announces_its_coming",
        all(&[60.0, tuning::WALK_SPEED, 400.0], |pace| {
            row.announces_its_coming(pace)
        }),
    );
    say(
        "row.ground_shape_along",
        all(PLACES, |way| row.ground_shape_along(way.normalized())),
    );
    say(
        "row.answers_a_call",
        all(EITHER, |for_her| row.answers_a_call(for_her)),
    );
    let body = row.body();
    say(
        "body.reach_from_a_corner",
        all(EITHER, |up| body.reach_from_a_corner(up)),
    );
    say(
        "body.half_along_its_street",
        all(EITHER, |up| body.half_along_its_street(up)),
    );
    say(
        "body.half_across_its_street",
        all(EITHER, |up| body.half_across_its_street(up)),
    );
    say("body.shape_on", all(EITHER, |up| body.shape_on(up)));
    say(
        "body.half_of_a_place_in_a_row",
        if body.is_one_of_a_row() {
            all(EITHER, |up| body.half_of_a_place_in_a_row(up))
        } else {
            "none".to_owned()
        },
    );
    say(
        "lethal.reach_from",
        all(&[0.0, 17.5], |core| row.lethal().reach_from(core)),
    );
    say(
        "look.variant_at",
        all(CELLS, |tile| row.look().variant_at(tile)),
    );
    say(
        "field.into_a_beat",
        all(AGES, |age| row.field().into_a_beat(age)),
    );
    say(
        "scheduler.clearance_around_her",
        event_rules::clearance_around_her(row).say(),
    );
    let days_and_none: Vec<i64> = (0..=DAYS).collect();
    say(
        "scheduler.role_for",
        all(&days_and_none, |day| event_rules::role_for(row, day)),
    );
    say(
        "scheduler.leaves_no_line_along_a_sidewalk",
        event_rules::leaves_no_line_along_a_sidewalk(row).say(),
    );
    let stances: Vec<Said> = SidewalkStance::every_one_of(row)
        .iter()
        .map(|at| {
            Said(
                [
                    at.middle_px().say(),
                    at.free_low().say(),
                    at.free_high().say(),
                    at.widest_free().say(),
                    at.shuts_the_sidewalk().say(),
                    at.lanes_she_cannot_pass().say(),
                    at.hidden_behind().say(),
                    at.moved_px().say(),
                ]
                .map(Said)
                .say(),
            )
        })
        .collect();
    say("stance.every_one_of", stances.say());
    say("stance.refusal_of", SidewalkStance::refusal_of(row).say());
    say("boxes.box_of", event_boxes::box_of(sizes, row).say());
    say(
        "boxes.drawn_box_of",
        all(EITHER, |up| event_boxes::drawn_box_of(sizes, row, up)),
    );
    say(
        "boxes.footprint_of",
        event_boxes::footprint_of(sizes, row).say(),
    );
    say(
        "boxes.arriving_footprint_of",
        event_boxes::arriving_footprint_of(sizes, row).say(),
    );
    say(
        "boxes.wherever_he_stands",
        event_boxes::wherever_he_stands(row, Rect::new(-9.0, -40.0, 18.0, 44.0)).say(),
    );
    say(
        "boxes.warning_picture_size",
        event_boxes::warning_picture_size(row.look()).say(),
    );
    answers
}

fn ask_the_catalogue(tables: &mut Tables, rows: &EventCatalogue) {
    tables.begin("the catalogue", &["answer"]);
    for heat in 0..=EventCatalogue::heat_levels() {
        for day in 1..=DAYS {
            tables.answer(
                &format!("available_on({day}, {heat})"),
                rows.available_on(day, heat),
            );
            for &kind in EVENT_KINDS {
                let question = format!("of_kind({}, {day}, {heat})", kind as i64);
                tables.answer(&question, rows.of_kind(kind, day, heat));
            }
        }
    }
    for id in [
        "cat",
        "silenced_mast",
        "nobody",
        "",
        "abduction",
        "building_fire",
    ] {
        tables.answer(&format!("by_id({id})"), rows.by_id(id));
    }
    let timing = rows.charger_timing();
    tables.answer("notice", [timing.notice(2.0), timing.notice(3.7)]);
    tables.answer(
        "field_reach",
        [
            timing.field_reach(200.0, 2.0),
            timing.field_reach(120.0, 3.7),
        ],
    );
    tables.answer(
        "same_as",
        timing.same_as(&EventCatalogue::shipped_charger_timing()),
    );
}
