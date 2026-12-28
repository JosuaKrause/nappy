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
        longest_step_ms: 3.0,
        work_ms: 9.0,
        ..Pictured::default()
    };
    watch.picture(first, None, &mut trace);
    assert!(lines(&mut trace).is_empty());
    let second = Pictured {
        seconds: 0.5,
        longest_step_ms: 1.0,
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

/// The lines of the second that ends with the last of these pictures, each `(seconds, her tile's x, events)`.
fn second(watch: &mut FrameWatch, pictures: &[(f64, i32, usize)]) -> Vec<(&'static str, String)> {
    let mut trace = RunTrace::new();
    for (seconds, x, events) in pictures.iter().copied() {
        let scene = move || (Cell::new(x, 0), events);
        let picture = Pictured {
            seconds,
            longest_step_ms: 4.0,
            work_ms: 5.0,
            ..Pictured::default()
        };
        watch.picture(picture, Some(&scene), &mut trace);
    }
    lines(&mut trace)
}

#[test]
fn the_worst_picture_is_named_wherever_in_the_second_it_stood() {
    let mut watch = FrameWatch::default();
    let said = second(&mut watch, &[(0.6, 0, 0), (0.4, 0, 0)]);
    let line = &said.last().expect("a line").1;
    assert!(line.contains("fps 2, worst frame 600.0ms"), "{line}");
}

#[test]
fn only_the_worst_spike_of_a_second_is_said_and_it_says_what_changed_from_the_picture_before() {
    let mut watch = FrameWatch::default();
    // The first of a second has no mean to be past; the second long one is past twice the mean too, and is less.
    let mut pictures = vec![(0.02, 0, 0), (0.02, 1, 2), (0.02, 1, 2), (0.3, 1, 2)];
    pictures.extend([(0.02, 1, 2); 6]);
    pictures.push((0.2, 1, 2));
    pictures.extend([(0.02, 1, 2); 17]);
    let said = second(&mut watch, &pictures);
    let spike = "300.0ms, mean 20.0ms — nothing else changed that frame";
    assert_eq!(said[0], ("spike", spike.to_owned()));
}

#[test]
fn a_new_day_forgets_the_second_that_ran_its_long_picture_and_its_spike() {
    let mut watch = FrameWatch::default();
    // A second half over, with a spike and a picture longer than any that follows.
    second(&mut watch, &[(0.05, 7, 3), (0.6, 7, 3)]);
    watch.restart();
    let said = second(&mut watch, &[(0.1, 0, 0), (0.4, 0, 0), (0.5, 0, 0)]);
    let spike = "400.0ms, mean 100.0ms — nothing else changed that frame";
    assert_eq!(said[0], ("spike", spike.to_owned()));
    let line = "fps 3, worst frame 500.0ms, draws 0, objects 0, primitives 0, process 5.00ms, physics 4.00ms";
    assert_eq!(said[1], ("frame", line.to_owned()));
    // What the second before cost, its work and its steps among it, is not carried into the next.
    let mut trace = RunTrace::new();
    watch.picture(picture(1.0), None, &mut trace);
    assert_eq!(
        (watch.costs().process_ms, watch.costs().physics_ms),
        (0.0, 0.0)
    );
    assert_eq!(lines(&mut trace).len(), 1);
}
