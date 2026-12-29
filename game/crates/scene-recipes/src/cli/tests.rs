//! What the command says and ends with, over plays that are made up.

use super::{SceneFile, run};
use crate::{Observed, SeenToJump, Verdict, WaitsInTheVoid};
use base::{Cell, Vec2};
use ports::{CrowdId, WalkerId};

fn whole() -> Verdict {
    Verdict {
        is_whole: true,
        tick: 30,
        observed: Vec::new(),
        stopped_by: None,
        in_the_void: Vec::new(),
        seen_to_jump: Vec::new(),
    }
}

/// How the command ends, what it writes to each side, and which scenes it played, of the three `a`, `b` and `c`.
fn answered(
    args: &[&str],
    answer: impl Fn(&str) -> Result<Verdict, Vec<String>>,
) -> (u8, String, String, Vec<String>) {
    let known = ["a", "b", "c"].map(|name| -> SceneFile { (name.to_owned(), None) });
    let args: Vec<String> = args.iter().map(|arg| (*arg).to_owned()).collect();
    let (mut out, mut err, mut played) = (Vec::new(), Vec::new(), Vec::new());
    let mut play = |(name, _): &SceneFile| {
        played.push(name.clone());
        answer(name)
    };
    let code = run(&args, &known, &mut play, (&mut out, &mut err)).expect("a text takes lines");
    let text = |bytes| String::from_utf8(bytes).expect("words");
    (code, text(out), text(err), played)
}

#[test]
fn it_plays_every_scene_or_those_that_are_named() {
    let (code, out, err, played) = answered(&[], |_| Ok(whole()));
    assert_eq!((code, err.as_str()), (0, ""));
    assert_eq!(out, "PASS a\nPASS b\nPASS c\n");
    assert_eq!(played, ["a", "b", "c"]);
    let (_, _, _, played) = answered(&["c", "a"], |_| Ok(whole()));
    assert_eq!(played, ["c", "a"]);
}

#[test]
fn help_and_a_word_it_does_not_know_play_nothing() {
    for args in [&["--help"][..], &["-h"], &["a", "--help"]] {
        let (code, out, err, played) = answered(args, |_| Ok(whole()));
        assert_eq!((code, err.as_str()), (0, ""));
        assert!(out.starts_with("usage: tools/game.sh scenes"));
        assert!(played.is_empty());
    }
    for (word, said) in [
        ("--bogus", "unknown flag"),
        ("d", "no scene is named 'd'"),
        ("", "''"),
    ] {
        let (code, out, err, played) = answered(&["a", word], |_| Ok(whole()));
        assert_eq!((code, out.as_str()), (2, ""));
        assert!(err.contains(said) && err.contains("usage:"), "{err}");
        assert!(played.is_empty());
    }
}

#[test]
fn one_that_fails_does_not_stop_the_rest_and_is_named_at_the_end() {
    let (code, out, err, played) = answered(&[], |name| match name {
        "b" => Ok(whole()),
        _ => Err(vec!["the reason".to_owned()]),
    });
    assert_eq!(code, 1);
    assert_eq!(out, "PASS b\n");
    assert_eq!(played.len(), 3);
    let lines: Vec<&str> = err.lines().collect();
    let one = ["a: the reason", "scene failed: scene-recipes/a.json"];
    assert_eq!(lines[..2], one);
    assert_eq!(lines.last(), Some(&"2 of 3 scenes failed: a c"));
}

#[test]
fn whatever_is_wrong_with_a_play_fails_it_and_is_said() {
    let missed = Observed {
        tick: 12,
        subject: "task".to_owned(),
        condition: "done".to_owned(),
        is_met: false,
        her_at: Vec2::new(1.0, 2.0),
        at: Some(Vec2::new(3.0, 4.0)),
        said: Some("more".to_owned()),
    };
    let unmet =
        "a: unmet observation on tick 12: task done, she at (1.0, 2.0), it at (3.0, 4.0) (more)";
    let waits = WaitsInTheVoid {
        tile: Cell::new(5, 6),
        row: "alley_robbery",
        tick: 7,
    };
    let jump = SeenToJump {
        who: CrowdId::Walker(WalkerId(3)),
        from: Vec2::ZERO,
        to: Vec2::new(90.0, 0.0),
        tick: 8,
    };
    let of = |change: &dyn Fn(&mut Verdict)| {
        let mut verdict = whole();
        change(&mut verdict);
        verdict
    };
    let cases = [
        (
            of(&|play| {
                play.is_whole = false;
                play.observed = vec![missed.clone()];
            }),
            unmet,
        ),
        (
            of(&|play| {
                play.is_whole = false;
                play.stopped_by = Some("why".to_owned());
            }),
            "a: stopped on tick 30: why",
        ),
        (
            of(&|play| play.in_the_void = vec![waits.clone()]),
            "a: in the void on tick 7: alley_robbery waits on tile (5, 6), which the scene leaves out",
        ),
        (
            of(&|play| play.seen_to_jump = vec![jump]),
            "a: seen to jump on tick 8: Walker(WalkerId(3)) from (0.0, 0.0) to (90.0, 0.0)",
        ),
    ];
    for (verdict, said) in cases {
        let (code, out, err, _) = answered(&["a"], |_| Ok(verdict.clone()));
        assert_eq!((code, out.as_str()), (1, ""));
        assert_eq!(err.lines().next(), Some(said));
        assert!(err.ends_with("1 of 1 scenes failed: a\n"));
    }
}
