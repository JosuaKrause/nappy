use super::*;
use base::ground_rule::GroundRule;
use facts::OpenGround;
use ports::FakeSources;

fn source(number: u32, gives: f64) -> (SourceId, f64, f64, bool) {
    (SourceId::Bump(number), gives, 0.0, false)
}

fn after(halo: &mut ExcitementHalo, sources: &FakeSources, delta: f64) -> Vec<u32> {
    let ground = OpenGround::new(GroundRule::shipped());
    halo.step(delta, &[sources], &ground, Vec2::ZERO, &BabyNow::awake());
    let number = |rim: &(SourceId, HaloNow)| match rim.0 {
        SourceId::Bump(number) => number,
        other => panic!("{other:?}"),
    };
    halo.rims().iter().map(number).collect()
}

#[test]
fn the_loudest_eight_above_the_floor_get_a_rim_strongest_first() {
    let mut halo = ExcitementHalo::default();
    let quiet = FakeSources(vec![source(0, 1.0), source(1, 0.0)]);
    assert!(after(&mut halo, &quiet, 0.1).is_empty());
    let loud = FakeSources((0..10).map(|at| source(at, 2.0 + f64::from(at))).collect());
    assert_eq!(after(&mut halo, &loud, 0.1), [9, 8, 7, 6, 5, 4, 3, 2]);
}

#[test]
fn no_more_than_fifteen_rims_stand_and_a_place_comes_free_only_when_one_has_faded_out() {
    let eight = |from| {
        FakeSources(
            (0..24)
                .map(move |at| {
                    source(
                        at,
                        if (from..from + 8).contains(&at) {
                            5.0
                        } else {
                            0.0
                        },
                    )
                })
                .collect(),
        )
    };
    let mut halo = ExcitementHalo::default();
    assert_eq!(after(&mut halo, &eight(0), 1.0).len(), 8);
    let both = after(&mut halo, &eight(8), 0.1);
    assert_eq!(both.len(), 15, "seven of the eight new ones find a place");
    assert_eq!(both[8..], [8, 9, 10, 11, 12, 13, 14]);
    // All fifteen fade to nothing in this second and keep their places through it; the next picture gives them away.
    assert_eq!(
        after(&mut halo, &eight(16), 1.0).len(),
        15,
        "gone, not yet given out"
    );
    assert_eq!(
        after(&mut halo, &eight(16), 0.1),
        [16, 17, 18, 19, 20, 21, 22, 23]
    );
}

#[test]
fn a_rim_comes_up_from_white_into_the_color_of_what_it_has_cost_her() {
    let mut halo = ExcitementHalo::default();
    let loud = FakeSources(vec![source(0, 5.0)]);
    after(&mut halo, &loud, 0.03);
    let early = halo.rims()[0].1;
    assert!(early.strength > 0.0 && early.strength < LEAST_STRENGTH + 1e-9);
    assert!(early.color.b > palette::HALO_WEAK.b, "still near white");
    after(&mut halo, &loud, 1.0);
    let whole = halo.rims()[0].1;
    // Nothing has landed yet: the palest color at the least strength.
    assert_eq!(whole.strength, LEAST_STRENGTH);
    assert_eq!(whole.color, palette::HALO_WEAK);
}

#[test]
fn a_source_that_is_gone_or_outranked_has_no_rim() {
    let mut halo = ExcitementHalo::default();
    after(
        &mut halo,
        &FakeSources(vec![source(0, 5.0), source(1, 5.0)]),
        1.0,
    );
    assert_eq!(
        after(&mut halo, &FakeSources(vec![source(1, 0.0)]), 0.1),
        [1]
    );
    assert!(halo.rims()[0].1.strength < LEAST_STRENGTH, "fading");
}

#[test]
fn the_color_runs_to_the_points_of_an_amber_caret_and_the_strength_is_full_long_before() {
    let most = tuning::EXPECTED_IMPACT_POINTS;
    assert_eq!(color_for(-1.0), palette::HALO_WEAK);
    assert_eq!(color_for(most / 2.0), palette::HALO_MID);
    assert_eq!(color_for(most), palette::HALO_STRONG);
    assert_eq!(color_for(2.0 * most), palette::HALO_STRONG);
    assert_eq!(strength_for(0.0), 0.2);
    assert_eq!(strength_for(15.0 / 4.0), 0.5);
    assert_eq!(strength_for(15.0), 1.0);
    assert_eq!(strength_for(most), 1.0);
}
