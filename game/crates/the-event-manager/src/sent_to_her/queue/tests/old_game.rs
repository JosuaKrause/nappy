//! The queue of every day held to the old game's, to the bit: what is handed out, in what order, and how long the wait after
//! each is. The answers are written by `game/recordings/sent-to-her/ask.sh`, whose `queue.gd` says what is asked;
//! `SENT_TO_HER_ANSWERS` names a larger set.

use super::*;

/// As in `queue.gd`.
const RIGGED_AT: usize = 4;
const HOME_AT: usize = 9;
const HANDED_OUT: usize = 40;

fn wait_of(queue: &Queue) -> String {
    let bits = queue.next_in.to_le_bytes();
    bits.iter().map(|byte| format!("{byte:02x}")).collect()
}

fn hand_out(queue: &mut Queue, day: i64, rows: &EventCatalogue) -> String {
    let Some(next) = queue.peek() else {
        return "nothing".to_owned();
    };
    let row = next.row.clone();
    if next.is_a_marble && row.spawn_mode_on(day) == SpawnMode::Map && !row.is_sent_ahead() {
        queue.hand_to_her_walk(&row, false);
        return format!("place\t{}\t{}", row.id(), wait_of(queue));
    }
    let how = if next.is_a_marble { "marble" } else { "row" };
    let handed = queue.hand_out(&next, rows);
    format!("{how}\t{}\t{}", handed.id(), wait_of(queue))
}

/// The lines this game answers the question `asked` with.
fn answers(asked: &str, rows: &EventCatalogue) -> Vec<String> {
    let words: Vec<&str> = asked.split('\t').collect();
    let whole = |line: usize| words[line].parse::<i64>().expect("a whole number");
    let (day, heat) = (whole(1), whole(3));
    let mut plans = FakePlans::default();
    for id in words[5].split(',') {
        plans.add(EventPlan::new(
            &rows.by_id(id).expect("a row of the catalogue"),
            Vec2::INF,
            &[],
        ));
    }
    let start = DayStart {
        day,
        heat,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: words[4] == "1",
        plans: &plans,
    };
    let mut queue = Queue::default();
    queue.start_day(start, Random::new(whole(2)), rows);
    let mut lines = vec![format!("begun\t{}\t{}", queue.owed(), wait_of(&queue))];
    for turn in 0..HANDED_OUT {
        if turn == RIGGED_AT {
            let rigged = queue.rig(&["dog_walker".to_owned()], 3, heat, rows);
            lines.push(format!("rigged\t{}", rigged.join(",")));
        }
        if turn == HOME_AT {
            queue.owe_the_return(heat, rows);
            lines.push(format!("home\t{}\t{}", queue.owed(), wait_of(&queue)));
        }
        if queue.owed() == 0 {
            break;
        }
        lines.push(hand_out(&mut queue, day, rows));
    }
    lines
}

#[test]
fn every_day_hands_out_what_the_old_game_does() {
    let larger = std::env::var("SENT_TO_HER_ANSWERS").ok();
    let text = larger.map_or_else(
        || include_str!("../old_game.answers").to_owned(),
        |path| std::fs::read_to_string(path).expect("the answers it names"),
    );
    let rows = catalogue();
    let mut lines = text.lines().peekable();
    let mut days = 0;
    while let Some(asked) = lines.next() {
        days += 1;
        let mut old = Vec::new();
        while let Some(line) = lines.next_if(|line| !line.starts_with("day\t")) {
            old.push(line.to_owned());
        }
        assert_eq!(answers(asked, &rows), old, "{asked}");
    }
    assert!(days >= 28, "only {days} days were asked");
}
