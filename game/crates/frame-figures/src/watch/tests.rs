use super::*;

fn picture(seconds: f64) -> Pictured {
    Pictured {
        seconds,
        ..Pictured::default()
    }
}

fn lines(trace: &mut RunTrace) -> Vec<(&'static str, String)> {
    trace
        .take()
        .into_iter()
        .map(|note| (note.kind, note.text))
        .collect()
}

#[test]
fn a_line_a_second_has_the_worst_picture_and_the_worst_work() {
    let mut watch = FrameWatch::default();
    let mut trace = RunTrace::new();
    let first = Pictured {
        seconds: 0.5,
        steps_ms: 3.0,
        work_ms: 9.0,
        ..Pictured::default()
    };
    watch.picture(first, None, &mut trace);
    assert!(lines(&mut trace).is_empty());
    let second = Pictured {
        seconds: 0.5,
        steps_ms: 1.0,
        work_ms: 2.0,
        draws: 7,
        objects: 8,
        primitives: 9,
    };
    watch.picture(second, None, &mut trace);
    let line = "fps 2, worst frame 500.0ms, draws 7, objects 8, primitives 9, process 9.00ms, physics 3.00ms";
    assert_eq!(lines(&mut trace), [("frame", line.to_owned())]);
    assert_eq!(watch.costs().fps, 2);
    watch.picture(picture(1.0), None, &mut trace);
    assert_eq!(watch.costs().process_ms, 0.0);
}

#[test]
fn a_spike_is_past_twice_the_mean_before_it_and_the_worst_of_its_second() {
    let mut watch = FrameWatch::default();
    let mut trace = RunTrace::new();
    let at = |x: i64, events: usize| move || (Cell::new(x as i32, 2), events);
    for (seconds, x, events) in [
        (0.1, 1, 0),
        (0.2, 1, 0),
        (0.4, 3, 1),
        (0.3, 3, 1),
        (0.1, 3, 1),
    ] {
        watch.picture(picture(seconds), Some(&at(x, events)), &mut trace);
    }
    let spike = "400.0ms, mean 150.0ms — her tile changed to (3,2), live events 0 -> 1";
    assert_eq!(lines(&mut trace)[0], ("spike", spike.to_owned()));
}

#[test]
fn a_new_day_starts_the_second_over() {
    let mut watch = FrameWatch::default();
    let mut trace = RunTrace::new();
    watch.picture(picture(0.9), None, &mut trace);
    watch.restart();
    watch.picture(picture(0.5), None, &mut trace);
    assert!(lines(&mut trace).is_empty());
}
