//! The run held to what the old game answered: the same calls, in the same order, on a run here, and every answer
//! compared, a number with a point by its bits. `game/recordings/facts/run.gd` draws the calls and writes the
//! answers; `old_run/run.json` is its small set, and `OLD_GAME_RUN` names a large one (`run.sh`).

use base::{Cell, DayResult, Ending, Json, OrderedMap, RunTrace, Vec2};
use facts::{LossCause, RunNews, RunState};
use rows::DaySpec;

const SMALL: &str = include_str!("old_run/run.json");

fn text_of(value: &Json) -> &str {
    value.as_str().expect("a text")
}

fn number(value: &Json) -> i64 {
    value.as_i64().expect("a number")
}

fn yes(value: &Json) -> bool {
    value.as_bool().expect("a yes or no")
}

fn items(value: &Json) -> &[Json] {
    value.as_list().expect("a list")
}

fn field<'a>(value: &'a Json, name: &str) -> &'a Json {
    value.get(name).unwrap_or_else(|| panic!("no field {name}"))
}

fn bits(number: f64) -> Json {
    Json::Text(format!("{:016x}", number.to_bits()))
}

fn from_bits(value: &Json) -> f64 {
    f64::from_bits(u64::from_str_radix(text_of(value), 16).expect("sixteen digits"))
}

/// The value as the recorder writes it: a number with a point as `#` and its bits.
fn plain(value: &Json) -> Json {
    match value {
        Json::Number(number) => Json::Text(format!("#{:016x}", number.to_bits())),
        Json::Record(entries) => Json::Record(
            entries
                .iter()
                .map(|(key, one)| (key.clone(), plain(one)))
                .collect::<OrderedMap<_, _>>(),
        ),
        Json::List(values) => Json::List(values.iter().map(plain).collect()),
        Json::Null | Json::Bool(_) | Json::Whole(_) | Json::Text(_) => value.clone(),
    }
}

fn result_of(number: i64) -> DayResult {
    match number {
        0 => DayResult::Won,
        1 => DayResult::LostCrying,
        2 => DayResult::LostTimeout,
        3 => DayResult::LostHardFail,
        other => panic!("no result {other}"),
    }
}

fn ending_number(ending: Ending) -> i64 {
    match ending {
        Ending::None => 0,
        Ending::Bad => 1,
        Ending::Neutral => 2,
        Ending::Good => 3,
    }
}

fn told(news: &RunNews) -> Json {
    let one = |name: &str, numbers: &[i64]| {
        let mut list = vec![Json::Text(name.to_owned())];
        list.extend(numbers.iter().map(|&n| Json::Whole(n)));
        Json::List(list)
    };
    match *news {
        RunNews::NervesChanged(nerves) => one("nerves", &[nerves]),
        RunNews::ResistanceProgressChanged(progress) => one("progress", &[progress]),
        RunNews::WentBackToACheckpoint { to_day, lost_on } => one("went_back", &[to_day, lost_on]),
        RunNews::ResistanceStepCompleted(step) => one("completed", &[step]),
        RunNews::ResistanceStepFailed(step) => one("failed", &[step]),
        RunNews::RunEnded(ending) => one("ended", &[ending_number(ending)]),
    }
}

/// Makes the call `op` with `a` on the run, and says what the call itself answers.
fn call(
    run: &mut RunState,
    op: &str,
    a: &[Json],
    news: &mut Vec<RunNews>,
    trace: &mut RunTrace,
) -> Option<(&'static str, Json)> {
    let at = |n: usize| number(&a[n]);
    let cell = || Cell {
        x: at(0) as i32,
        y: at(1) as i32,
    };
    match op {
        "start_run" => run.start_run(at(0), news),
        "begin_day" => run.begin_day(news, trace),
        "finish_day" => {
            let spec = (at(1) != 0).then(|| {
                DaySpec::for_section(at(1), 180.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG)
            });
            let goes_on = run.finish_day(result_of(at(0)), spec.as_ref(), news, trace);
            return Some(("goes_on", Json::Bool(goes_on)));
        }
        "choose_mode" => run.choose_mode(yes(&a[0]), trace),
        "restore_mode" => run.restore_mode(yes(&a[0])),
        "settle" => run.remember_where_she_settled(cell(), trace),
        "complete" => run.complete_resistance_step(at(0), yes(&a[1]), news),
        "fail" => run.fail_resistance_step(at(0), news),
        "set_day" => run.header_mut().set_day(at(0)),
        "set_nerves" => run.header_mut().set_nerves(at(0)),
        "add_scar" => run.add_scar(
            text_of(&a[0]),
            Vec2 {
                x: from_bits(&a[1]) as f32,
                y: from_bits(&a[2]) as f32,
            },
        ),
        "one_shot" => run.attempt_spend_mut().consume_one_shot(text_of(&a[0])),
        "paste" => run.posters_mut().paste(cell(), at(2), yes(&a[3]), at(4)),
        "tear" => {
            let tore = run.posters_mut().tear(cell(), at(2));
            return Some(("tore", Json::Bool(tore)));
        }
        "count_tear" => run.posters_mut().count_a_tear(),
        "pasted_through" => run.posters_mut().mark_pasted_through(at(0)),
        "pelican" => run.pelican_mut().count_a_draw(),
        "hint" => {
            let shows = run.hints_mut().record_show(text_of(&a[0]), yes(&a[1]));
            return Some(("shows", Json::Whole(shows)));
        }
        "refund" => run.hints_mut().refund_show(text_of(&a[0])),
        "alley" => run.facts_mut().record_completed_alley_tile(cell()),
        "fenced" => run.facts_mut().remember_fenced_park(cell(), at(2)),
        "last_day" => run.facts_mut().set_last_day_seconds(from_bits(&a[0])),
        "reload_note" => run.facts_mut().note_a_reload_mid_day(),
        "section" => run.facts_mut().set_escape_section(at(0)),
        "ticks" => {
            run.header_mut().set_play_ticks(at(0));
            run.header_mut().count_a_play_tick();
        }
        "sabotage" => run.resistance_mut().record_the_sabotage(),
        "package" => run.resistance_mut().pick_up_package(),
        "put_down" => run.resistance_mut().put_down_package(),
        "progress" => run.resistance_mut().set_progress(at(0)),
        "arcs" => {
            let one = |value: i64| {
                let entry = [("x", at(0)), ("y", at(1)), ("v", value)]
                    .into_iter()
                    .map(|(key, n)| (key.to_owned(), Json::Whole(n)))
                    .collect();
                Json::List(vec![Json::Record(entry)])
            };
            let data = [("stage", one(at(2))), ("changed_on", one(at(3)))]
                .into_iter()
                .map(|(key, value)| (key.to_owned(), value))
                .collect();
            run.attempt_spend_mut()
                .block_arcs_mut()
                .restore(&Json::Record(data));
        }
        "reload" => {
            let data = Json::parse(text_of(&a[0])).expect("the old save's text is JSON");
            run.restore_run_data(&data);
        }
        other => panic!("no call {other}"),
    }
    None
}

/// What the run answers after a call, under the recorder's names; the save and the checkpoint only when changed.
fn questions(run: &RunState, last: &mut (String, String)) -> Vec<(&'static str, Json)> {
    let mut out: Vec<(&'static str, Json)> = Vec::new();
    let data = plain(&run.run_data()).write("", false);
    if data != last.0 {
        last.0.clone_from(&data);
        out.push(("data", Json::Text(data)));
    }
    let nothing = Json::Record(OrderedMap::new());
    let checkpoint = plain(run.checkpoint().unwrap_or(&nothing)).write("", false);
    if checkpoint != last.1 {
        last.1.clone_from(&checkpoint);
        out.push(("checkpoint", Json::Text(checkpoint)));
    }
    let header = run.header();
    let spend = run.attempt_spend();
    let walls = run.posters();
    let mut settled = Vec::new();
    for block in run.settled_this_act() {
        settled.push(Json::List(vec![
            Json::Whole(block.x.into()),
            Json::Whole(block.y.into()),
        ]));
    }
    let scars = ["fire", "barricade", "crash"].map(|id| {
        let at = spend.scar_position(id).unwrap_or(Vec2::INF);
        let every = spend
            .scar_positions(id)
            .iter()
            .map(|one| Json::List(vec![bits(one.x()), bits(one.y())]))
            .collect();
        Json::List(vec![
            Json::Bool(spend.has_scar(id)),
            bits(at.x()),
            bits(at.y()),
            Json::List(every),
        ])
    });
    let mut sheets = Vec::new();
    for x in 0..4 {
        for y in 0..3 {
            let tile = Cell { x, y };
            sheets.push(Json::List(vec![
                Json::Bool(walls.has_sheet(tile)),
                Json::Bool(walls.has_intact_sheet(tile)),
                Json::Bool(walls.is_torn(tile)),
            ]));
        }
    }
    let shows = [
        "way_to_park",
        "walk_wide",
        "seen/fire",
        "seen/dog",
        "head_home",
    ]
    .map(|hint| Json::Whole(run.hints().shows_left(hint, 3)));
    let under = run
        .hints()
        .shown_under("seen")
        .iter()
        .map(|(name, &count)| Json::List(vec![Json::Text(name.clone()), Json::Whole(count)]))
        .collect();
    out.extend([
        ("hard", Json::Bool(run.in_hard_mode())),
        ("settled", Json::List(settled)),
        ("act", Json::Whole(run.current_act())),
        ("final", Json::Bool(run.is_final_day())),
        ("good", Json::Bool(run.earned_good_ending())),
        ("sabotage", Json::Bool(run.sabotage_available())),
        ("joined", Json::Bool(run.has_joined_resistance())),
        ("taken", Json::Bool(run.neighbor_was_taken())),
        (
            "goes_back",
            Json::Bool(run.a_loss_goes_back_to_the_checkpoint()),
        ),
        ("day_draw", Json::Whole(run.day_rng(-1, "events").randi())),
        (
            "crowd_draw",
            bits(run.day_rng(header.day(), "crowd").randf()),
        ),
        ("run_draw", Json::Whole(run.run_rng("graffiti").randi())),
        ("ticks", Json::Whole(header.play_ticks())),
        ("seconds", bits(header.play_seconds())),
        ("short", Json::Bool(run.facts().total_time_is_short())),
        ("scars", Json::List(scars.to_vec())),
        ("walls", Json::List(sheets)),
        ("tears", Json::Whole(walls.tears_made())),
        ("draws", Json::Whole(run.pelican().draws())),
        ("shows_left", Json::List(shows.to_vec())),
        ("under", Json::List(under)),
    ]);
    out
}

/// Whether two values are the same, a whole number here matching the recorder's number without a point.
fn same(found: &Json, old: &Json) -> bool {
    match (found, old) {
        (Json::List(a), Json::List(b)) => {
            a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same(a, b))
        }
        (Json::Whole(a), Json::Number(b)) => *a as f64 == *b,
        _ => found == old,
    }
}

fn compare_run(index: usize, steps: &[Json], wrong: &mut Vec<String>) {
    let mut run = RunState::new();
    let mut last = (String::new(), String::new());
    for (nth, step) in steps.iter().enumerate() {
        let op = text_of(field(step, "op"));
        let a = items(field(step, "a"));
        let answers = field(step, "r").as_record().expect("answers");
        let mut news = Vec::new();
        let mut trace = RunTrace::new();
        let mut found: OrderedMap<String, Json> = OrderedMap::new();
        if let Some((name, value)) = call(&mut run, op, a, &mut news, &mut trace) {
            found.insert(name.to_owned(), value);
        }
        for (name, value) in questions(&run, &mut last) {
            found.insert(name.to_owned(), value);
        }
        found.insert(
            "news".to_owned(),
            Json::List(news.iter().map(told).collect()),
        );
        let lines = trace
            .take()
            .into_iter()
            .map(|note| {
                Json::List(vec![
                    Json::Text(note.kind.to_owned()),
                    Json::Text(note.text),
                ])
            })
            .collect();
        found.insert("lines".to_owned(), Json::List(lines));
        let names: Vec<&String> = answers
            .keys()
            .chain(found.keys().filter(|key| !answers.has(key)))
            .collect();
        for name in names {
            match (found.get(name), answers.get(name)) {
                (Some(here), Some(old)) if same(here, old) => {}
                (here, old) => wrong.push(format!(
                    "run {index} step {nth} {op} {a:?} {name}: here {here:?}, old {old:?}"
                )),
            }
        }
        // Everything after the first step that differs follows from it.
        if !wrong.is_empty() {
            return;
        }
    }
}

#[test]
fn the_run_answers_as_the_old_game_did() {
    let large = std::env::var("OLD_GAME_RUN")
        .ok()
        .map(|path| std::fs::read_to_string(path).expect("the named answers are there"));
    let answers = Json::parse(large.as_deref().unwrap_or(SMALL)).expect("the recorder writes JSON");

    for clock in items(field(&answers, "clocks")) {
        let clock = items(clock);
        let seconds = from_bits(&clock[0]);
        assert_eq!(RunState::format_clock(seconds), text_of(&clock[1]));
        assert_eq!(
            RunState::format_clock_hundredths(seconds),
            text_of(&clock[2])
        );
        assert_eq!(RunState::format_clock_seconds(seconds), text_of(&clock[3]));
    }

    for cause in items(field(&answers, "causes")) {
        let cause = items(cause);
        let landed: OrderedMap<String, f64> = items(&cause[3])
            .iter()
            .map(|pair| {
                (
                    text_of(&items(pair)[0]).to_owned(),
                    from_bits(&items(pair)[1]),
                )
            })
            .collect();
        let named = LossCause::of(
            result_of(number(&cause[0])),
            text_of(&cause[1]),
            text_of(&cause[2]),
            &landed,
        );
        assert_eq!(named, text_of(&cause[4]), "{cause:?}");
        assert_eq!(LossCause::names_one_thing(&named), yes(&cause[5]));
    }

    let runs = items(field(&answers, "runs"));
    let mut wrong = Vec::new();
    for (index, steps) in runs.iter().enumerate() {
        compare_run(index, items(steps), &mut wrong);
        if wrong.len() > 20 {
            break;
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}
