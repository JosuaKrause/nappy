//! The pass on made-up rows. A live event of `an-event` is under it, since a pass is a measurement of one: what is held
//! here is the walk past it (who is priced, where she goes, what is summed and from when), and the event's noise is
//! `an-event`'s own suites'.

use super::*;
use base::{CitySizes, OrderedMap};
use rows::event_def::SpawnMode;
use rows::route_spec::Kind;
use rows::{EventDraft, FieldSpec, NoticeSpec, RouteSpec, WarningSpec};

const PEAK: f64 = 30.0;
const OUTER: f64 = 150.0;
const DECAY: f64 = 6.0;

fn lattice() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None))
}

/// A row that stands and is heard out to [`OUTER`], with whatever more the test writes.
fn row(set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    let mut draft = EventDraft::new("a_row", &lattice());
    draft.warning = WarningSpec::lasting(2.0);
    draft.field = FieldSpec::of(PEAK, 40.0, OUTER);
    set(&mut draft);
    draft.build()
}

/// What `act` answers on the ground every pass is walked on.
fn on_the_ground<R>(act: impl FnOnce(&Ground<'_>) -> R) -> R {
    let lattice = lattice();
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    act(&Ground::of(&rows, &lattice))
}

fn pass(row: &Rc<EventDef>, offset: f64, decay: f64, sensitivity: f64) -> f64 {
    on_the_ground(|ground| net_averaged(ground, row, offset, decay, sensitivity))
}

#[test]
fn one_that_pursues_or_waits_for_her_has_no_pass_to_price() {
    assert!(is_priced(&row(|_| {})));
    let waits = row(|draft| draft.notice = Some(NoticeSpec::at(100.0)));
    assert!(!is_priced(&waits));
}

#[test]
fn a_street_of_another_width_moves_the_far_sidewalk() {
    let across = |said: &str| {
        let mut asked = OrderedMap::new();
        asked.insert("streets-across".to_owned(), said.to_owned());
        far_sidewalk_offset(&StreetLattice::new(&CitySizes::read(&asked), None))
    };
    let (narrow, wide) = (across("2,2"), across("2,6"));
    assert!(narrow > 0.0 && wide > narrow, "{narrow} {wide}");
}

#[test]
fn what_reaches_her_is_scaled_and_what_the_walk_takes_off_is_not() {
    let row = row(|_| {});
    let net = |sensitivity| pass(&row, 0.0, DECAY, sensitivity);
    let (none, half, all) = (net(0.0), net(0.5), net(1.0));
    assert!(
        none < 0.0,
        "with nothing landing the walk alone is left: {none}"
    );
    assert!(
        ((all - half) - (half - none)).abs() < 1e-9,
        "{none} {half} {all}"
    );
    let without_decay = pass(&row, 0.0, 0.0, 1.0);
    assert!((without_decay - all + none).abs() < 1e-9, "{without_decay}");
}

#[test]
fn a_line_that_stays_out_of_its_reach_lands_nothing_and_loses_nothing() {
    let row = row(|_| {});
    assert_eq!(pass(&row, OUTER + 1.0, DECAY, 1.0), 0.0);
    assert!(
        pass(&row, OUTER - 10.0, DECAY, 1.0) < 0.0,
        "inside, the walk takes off"
    );
    assert!(pass(&row, 0.0, DECAY, 1.0) > pass(&row, 80.0, DECAY, 1.0));
}

#[test]
fn a_row_walked_up_to_is_met_with_its_warning_long_over() {
    let warned_for = |seconds| {
        let row = row(|draft| draft.warning = WarningSpec::lasting(seconds));
        pass(&row, 0.0, DECAY, 1.0)
    };
    assert!((warned_for(0.5) - warned_for(20.0)).abs() < 1e-9);
}

#[test]
fn she_walks_against_one_that_moves_so_she_is_past_it_sooner() {
    let standing = row(|_| {});
    let moving = row(|draft| draft.route = RouteSpec::at(40.0, Kind::AlongStreet).pacing());
    assert!(pass(&moving, 0.0, 0.0, 1.0) < pass(&standing, 0.0, 0.0, 1.0));
}

#[test]
fn one_that_comes_at_her_is_measured_once_and_one_walked_up_to_over_its_beat() {
    let pulsing = |mode| {
        row(|draft| {
            draft.spawn_mode = mode;
            draft.field = FieldSpec::of(PEAK, 40.0, OUTER).pulsing_every(3.0);
            draft.route = RouteSpec::at(60.0, Kind::AlongStreet);
        })
    };
    let toward = pulsing(SpawnMode::TowardPlayer);
    let walked_up_to = pulsing(SpawnMode::Map);
    on_the_ground(|ground| {
        let once = |row| net(ground, row, 0.0, DECAY, 1.0, 0.0);
        let averaged = |row| net_averaged(ground, row, 0.0, DECAY, 1.0);
        assert_eq!(averaged(&toward).to_bits(), once(&toward).to_bits());
        let apart = (averaged(&walked_up_to) - once(&walked_up_to)).abs();
        assert!(apart > 1e-6, "averaged over the points of its beat");
    });
}

/// One that comes at her is created at the view's half height, far nearer than where one walked up to begins, and it
/// closes on her at both paces: the same row is past her sooner than one that stands and is walked up to.
#[test]
fn one_that_comes_at_her_closes_at_both_paces() {
    let standing = row(|_| {});
    let toward = row(|draft| {
        draft.spawn_mode = SpawnMode::TowardPlayer;
        draft.route = RouteSpec::at(60.0, Kind::AlongStreet);
    });
    let lands = |row| pass(row, 0.0, 0.0, 1.0);
    assert!(lands(&toward) > 0.0 && lands(&toward) < lands(&standing));
}
