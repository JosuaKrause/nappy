//! The opening shot, the beat on a loss and the morning fade beside the old game's, to the bit: what
//! `game/recordings/day-flow/ask.sh` wrote, read and asked again. `OLD_GAME_ANSWERS` names the folder of a larger set.

use base::{Color, Rect, Vec2};
use day_flow::{LossFraming, LossHold, LossView, MorningFadeClock, OpeningShot, ShotWay};
use ports::CameraWay;
use std::path::PathBuf;

/// The room the old script gave the shot's picture, centered on where the view ends.
const PICTURE: Vec2 = Vec2::new(640.0, 360.0);

fn numbers(hex: &str) -> Vec<f64> {
    (0..hex.len() / 16)
        .map(|i| {
            let word = u64::from_str_radix(&hex[i * 16..i * 16 + 16], 16).expect("hex");
            // The bytes stand in the order of memory, the least first.
            f64::from_bits(word.swap_bytes())
        })
        .collect()
}

fn place(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn bits(of: &[f64]) -> Vec<u64> {
    of.iter().map(|one| one.to_bits()).collect()
}

fn yes(said: bool) -> f64 {
    f64::from(u8::from(said))
}

fn shot(of: &[f64]) -> ShotWay {
    let line: Vec<Vec2> = of[4..].chunks(2).map(|at| place(at[0], at[1])).collect();
    assert_eq!(line.len() as f64, of[3]);
    let her_view = place(of[1], of[2]);
    let picture = Rect::at(her_view - PICTURE * 0.5, PICTURE);
    // Her door takes its open beat alone: the walk asked had none.
    OpeningShot::begin(&line, her_view, of[0], picture).way(0.5)
}

fn framing(of: &[f64]) -> LossFraming {
    LossFraming {
        drawn: LossView {
            center: place(of[0], of[1]),
            zoom: of[2],
        },
        turned: of[3],
        view_size: place(of[4], of[5]),
        her: place(of[6], of[7]),
        cause: (of[8] != 0.0).then(|| place(of[9], of[10])),
        words_end: of[11],
    }
}

fn color(of: Color) -> [f64; 4] {
    [of.r, of.g, of.b, of.a].map(f64::from)
}

#[test]
fn the_shot_the_beat_and_the_fade_answer_as_the_old_game_does() {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let answers = std::fs::read_to_string(folder.join("day-flow.answers")).expect("the answers");
    let (mut way, mut hold, mut fade) = (None, None, MorningFadeClock::default());
    let mut orders = Vec::new();
    let mut asked = 0;
    for (at, line) in answers.lines().enumerate() {
        let (kind, hex) = line.split_once(' ').expect("a kind and numbers");
        let of = numbers(hex);
        let (ours, old): (Vec<f64>, &[f64]) = match kind {
            "shot" => {
                way = Some(shot(&of));
                continue;
            }
            "arrives" => (vec![way.as_ref().expect("a shot").ends_at()], &of),
            "point" => {
                let point = way.as_ref().expect("a shot").point_at(of[0]);
                (vec![point.x(), point.y()], &of[1..])
            }
            "car" => {
                let way = way.as_ref().expect("a shot");
                let (from, velocity) = (place(of[0], of[1]), place(of[2], of[3]));
                let lets = way.lets_a_car_drive(from, velocity, of[4], of[5]);
                (vec![yes(lets)], &of[6..])
            }
            "loss" => {
                hold = Some(LossHold::begin(framing(&of), &mut orders));
                continue;
            }
            "turn" => {
                let hold = hold.as_mut().expect("a beat");
                hold.turn(of[0], place(of[1], of[2]));
                continue;
            }
            "beat" => {
                let hold = hold.as_mut().expect("a beat");
                hold.step(1.0 / 30.0, &mut orders);
                let view = hold.view();
                let ours = vec![
                    view.center.x(),
                    view.center.y(),
                    view.zoom,
                    hold.flash(),
                    hold.vignette(),
                    yes(hold.is_running()),
                ];
                (ours, &of)
            }
            "fade" => {
                fade = MorningFadeClock::default();
                continue;
            }
            "skip" => {
                fade.skip();
                continue;
            }
            "frame" => {
                let black = fade.advance(of[0]);
                let mut ours = vec![yes(black)];
                ours.extend(color(fade.cover()));
                ours.push(yes(fade.is_done()));
                (ours, &of[1..])
            }
            other => panic!("no kind {other}"),
        };
        assert_eq!(
            bits(&ours),
            bits(old),
            "line {}, {kind}: ours {ours:?}, the old game's {old:?}",
            at + 1
        );
        asked += 1;
    }
    assert!(asked > 0, "nothing was asked");
}
