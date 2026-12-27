use super::*;
use base::{CitySizes, StreetLattice};
use rows::event_catalogue::EventCatalogue;
use std::rc::Rc;

const TICK: f64 = 1.0 / 60.0;

#[test]
fn no_second_holds_more_than_three_flashes_and_a_bang_waits_only_for_the_gap() {
    let mut rhythm = FlashRhythm::default();
    rhythm.start_the_night(7);
    let (mut starts, mut clock, mut was, mut rising) = (Vec::new(), 0.0, 0.0, false);
    for tick in 0..36_000 {
        if tick % 97 == 0 {
            rhythm.flash_for_a_bang();
        }
        rhythm.step(TICK);
        clock += TICK;
        let now = rhythm.light();
        let rises = now > was + 0.0001;
        if rises && !rising {
            starts.push(clock);
        }
        (rising, was) = (rises, now);
    }
    assert!(starts.len() > 300);
    assert!(starts.windows(4).all(|four| four[3] - four[0] >= 1.0));
    let mut rhythm = FlashRhythm::default();
    rhythm.flash_for_a_bang();
    rhythm.step(TICK);
    assert!(rhythm.light() > 0.0, "at once");
    rhythm.step(0.2);
    rhythm.flash_for_a_bang();
    let dim = rhythm.light();
    rhythm.step(TICK);
    assert!(rhythm.light() < dim, "not yet");
    rhythm.step(0.2);
    rhythm.step(RISE_SECONDS);
    assert!(rhythm.light() > dim, "once the gap has run");
}

#[test]
fn a_bang_is_brighter_than_a_far_bomb_and_a_seed_replays_its_night() {
    let night = |seed| {
        let mut rhythm = FlashRhythm::default();
        rhythm.start_the_night(seed);
        (0..1200)
            .map(|_| {
                rhythm.step(TICK);
                rhythm.light()
            })
            .collect::<Vec<f64>>()
    };
    let brightest = |lights: &[f64]| lights.iter().fold(0.0, |most, one| maxf(most, *one));
    assert_eq!(night(5), night(5));
    assert_ne!(night(5), night(6));
    let far = brightest(&night(3));
    assert!(far > 0.0 && far <= DISTANT_PEAK + 1e-6);
    let mut near = FlashRhythm::default();
    near.flash_for_a_bang();
    near.step(RISE_SECONDS);
    assert!((near.light() - NEAR_PEAK).abs() < 1e-6, "{}", near.light());
    near.step(FALL_SECONDS);
    assert_eq!(near.light(), 0.0);
    let mut still = FlashRhythm::default();
    still.start_the_night(3);
    still.stop_the_night();
    still.step(10.0);
    assert_eq!(still.light(), 0.0);
}

#[test]
fn an_explosion_lights_the_sky_and_shakes_her_by_how_near_it_is() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let flashes = |yes: bool| {
        let found = rows.all().iter();
        let mut found = found.filter(|row| row.look().flashes_as_it_goes_off() == yes);
        found.next().expect("a row of each kind")
    };
    let felt = event_catalogue::FINALE_EXPLOSION_FELT_WITHIN;
    let her = Some(Vec2::ZERO);
    let mut light = BlastLight::default();
    assert_eq!(light.see_it_go_off(flashes(false), Vec2::ZERO, her), None);
    light.step(RISE_SECONDS);
    assert_eq!(light.light(), 0.0);
    let bang = flashes(true);
    let mut shake = |distance| light.see_it_go_off(bang, Vec2::new(distance, 0.0), her);
    assert_eq!(shake(0.0), Some(1.0));
    let half = shake(felt / 2.0).expect("felt");
    assert!(half > 0.0 && half < 1.0);
    assert_eq!(shake(felt + 1.0), Some(0.0));
    assert_eq!(light.see_it_go_off(bang, Vec2::ZERO, None), None);
    light.step(RISE_SECONDS);
    assert!(light.light() > 0.0);
}
