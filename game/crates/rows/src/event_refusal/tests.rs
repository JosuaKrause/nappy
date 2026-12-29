//! Every refusal, each on a row made from a fair one by one change, carrying over the fairness contracts the old
//! `EventDef.validate()` holds a row to.
//!
//! Three refusals have no row here, since no way of making a row's parts gives what they refuse: a body solid
//! with no shape to be solid as, a hunt that both lets men out and pursues or does neither, and a man who runs
//! at a passer-by at a pace outside a pursuer's. `TakeSpec`, `HuntSpec` and `BodySpec` refuse to be made so.

use super::*;
use crate::event_def::{AmbientSource, Look, Pavement};
use crate::route_spec::Kind as Path;
use crate::{
    Aftermath, BodyPiece, BodySpec, EventDraft, FieldSpec, FlockSpec, HoldSpec, HuntSpec,
    LethalSpec, LookSpec, NoticeSpec, Pictogram, PursuitSpec, RouteSpec, SentAhead, TakeSpec,
    ThoughtSpec, VehicleSpec, WarningSpec, placement_ground,
};
use base::{CitySizes, GroundShape, StreetLattice, TileType};
use std::rc::Rc;

/// A change to a draft, and the words of the refusal it is to earn.
type Broken<'a> = (&'a str, &'a dyn Fn(&mut EventDraft));

/// Holds that `fair` is fair and that each change alone is refused in those words.
#[track_caller]
fn refuses(fair: &EventDraft, broken: &[Broken]) {
    assert_eq!(
        fair.build().refusal(),
        None,
        "the row the others are made from is fair"
    );
    for (words, change) in broken {
        let mut row = fair.clone();
        change(&mut row);
        let said = row.build().refusal().unwrap_or_default();
        assert!(said.contains(words), "{words:?}: {said:?}");
    }
}

/// Somebody who stands on the map and asks nothing of her.
fn somebody() -> EventDraft {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let mut row = EventDraft::new("x", &lattice);
    row.thought = ThoughtSpec::none();
    row.body = BodySpec::none().walked_through().going_on();
    row
}

/// A look that says what its badge shows, as whatever is warned of first owes.
fn shown_at_the_edge() -> LookSpec {
    LookSpec::none().announced_as(Pictogram::Van)
}

fn point(radius: f64) -> GroundShape {
    GroundShape::point(radius)
}

/// Somebody walking a route of their own.
fn walker() -> EventDraft {
    let mut row = somebody();
    row.route = RouteSpec::at(50.0, Path::AlongStreet);
    row
}

/// Something solid standing where the map puts it, which leaves her no way past on its sidewalk.
fn thing() -> EventDraft {
    let mut row = somebody();
    row.body = BodySpec::solid(point(30.0)).walked_round().parked();
    row
}

/// A man who comes after her as soon as somebody sets him on her.
fn pursuer() -> EventDraft {
    let mut row = somebody();
    row.scripted_on(0, 1);
    row.duration = tuning::PURSUIT_TIME;
    row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED));
    row.lethal = LethalSpec::at_its_core();
    row.field = FieldSpec::of(6.0, 30.0, 300.0);
    row
}

/// A man who stands where the map puts him until she comes near.
fn waiting_pursuer() -> EventDraft {
    let mut row = pursuer();
    row.notice = Some(NoticeSpec::at(200.0));
    row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED).warning_for(2.0));
    row
}

fn with_chase(row: &mut EventDraft, change: impl Fn(&PursuitSpec) -> PursuitSpec) {
    row.pursuit = row.pursuit.as_ref().map(change);
}

/// Somebody who holds her when she comes to them.
fn detainer() -> EventDraft {
    let mut row = somebody();
    row.hold = HoldSpec::for_seconds(2.0).from(48.0);
    row.field = FieldSpec::of(6.0, 60.0, 150.0);
    row
}

fn flock() -> EventDraft {
    let mut row = somebody();
    row.flock = FlockSpec::of(3, 20.0);
    row
}

/// A car driving a route.
fn driver() -> EventDraft {
    let mut row = walker();
    row.route = RouteSpec::at(150.0, Path::AlongStreet);
    row.vehicle = Some(VehicleSpec::driving());
    row.body = BodySpec::footprint(point(10.0)).walked_round().going_on();
    row
}

#[test]
fn what_a_row_says_of_itself() {
    refuses(
        &somebody(),
        &[
            ("does not declare its thought", &|row| {
                row.thought = ThoughtSpec::undeclared();
            }),
            ("repeats after a negative wait", &|row| {
                row.repeat_every = -1.0;
            }),
            ("does not say what it stands as", &|row| {
                row.body = BodySpec::none().going_on();
            }),
            ("does not say whether it parks", &|row| {
                row.body = BodySpec::none().walked_through();
            }),
            ("has a look but no shape", &|row| {
                row.look = LookSpec::of(Look::Cat);
            }),
        ],
    );
    let mut named = somebody();
    named.thought = ThoughtSpec::to_avoid().called("dog");
    refuses(
        &named,
        &[("does not say what she calls the thing", &|row| {
            row.thought = ThoughtSpec::to_avoid();
        })],
    );
    let mut door = detainer();
    door.hold = door.hold.clone().again();
    door.thought = ThoughtSpec::none().called("hut");
    refuses(
        &door,
        &[("is a door she may walk through", &|row| {
            row.thought = ThoughtSpec::none();
        })],
    );
    let mut again = somebody();
    again.repeat_every = 5.0;
    refuses(
        &again,
        &[("repeats but is not MAP-sited", &|row| {
            row.sited(SpawnMode::TowardPlayer);
        })],
    );
}

#[test]
fn how_a_row_on_foot_is_heard_across_its_street() {
    let mut row = walker();
    row.sent_ahead(&SentAhead::at_once());
    refuses(
        &row,
        &[("comes down a sidewalk on foot slower", &|row| {
            row.field = FieldSpec::of(30.0, 100.0, 600.0);
            row.warning = WarningSpec::lasting(60.0);
        })],
    );
}

#[test]
fn whether_a_row_parks() {
    let mut arrives = walker();
    arrives.route = arrives.route.parking_where_it_arrives();
    arrives.body = BodySpec::none().walked_through().parked();
    refuses(
        &arrives,
        &[("stops where it arrives and says it goes on", &|row| {
            row.body = BodySpec::none().walked_through().going_on();
        })],
    );
    refuses(
        &arrives,
        &[("stops where it arrives and spawns 'x'", &|row| {
            row.aftermath = Aftermath::none().then(&somebody().build());
        })],
    );
    refuses(
        &walker(),
        &[("parks and moves without stopping", &|row| {
            row.body = BodySpec::none().walked_through().parked();
        })],
    );
    let mut parked = somebody();
    parked.body = BodySpec::none().walked_through().parked();
    refuses(
        &parked,
        &[
            ("parks and chases her or wheels as a flock", &|row| {
                row.flock = FlockSpec::of(3, 20.0);
            }),
            ("parks and chases her or wheels as a flock", &|row| {
                row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED));
            }),
        ],
    );
}

#[test]
fn what_is_bumped_into() {
    let mut row = walker();
    row.body = BodySpec::footprint(point(8.0))
        .walked_into()
        .walked_through()
        .going_on();
    let is_something_else = "is bumped into as somebody who walks";
    refuses(
        &row,
        &[
            (is_something_else, &|row| {
                row.body = BodySpec::solid(point(8.0))
                    .walked_into()
                    .walked_through()
                    .going_on();
            }),
            (is_something_else, &|row| {
                row.lethal = LethalSpec::at_its_core();
            }),
            (is_something_else, &|row| {
                row.flock = FlockSpec::of(3, 20.0);
            }),
            (is_something_else, &|row| row.route = RouteSpec::none()),
        ],
    );
}

#[test]
fn the_pieces_of_a_body_stay_on_its_ground() {
    let mut row = thing();
    row.body = row.body.in_pieces(&[BodyPiece::whole(point(30.0))]);
    refuses(
        &row,
        &[("has a solid part reaching 40.0px", &|row| {
            row.body = row.body.in_pieces(&[BodyPiece::whole(point(40.0))]);
        })],
    );
}

#[test]
fn a_core_is_louder_than_its_field_and_inside_it() {
    let mut row = somebody();
    row.field = row.field.with_a_core(20.0, 100.0);
    refuses(
        &row,
        &[
            ("a core quieter than what it sits in", &|row| {
                row.field = row.field.with_a_core(6.0, 100.0);
            }),
            ("has a core falling to nothing at 40px", &|row| {
                row.field = row.field.with_a_core(20.0, 40.0);
            }),
            ("has a core falling to nothing at 200px", &|row| {
                row.field = row.field.with_a_core(20.0, 200.0);
            }),
        ],
    );
    refuses(
        &flock(),
        &[("3 bodies wheeling and has a core", &|row| {
            row.field = row.field.with_a_core(20.0, 100.0);
        })],
    );
    refuses(
        &flock(),
        &[("3 bodies wheeling and obstructs 10px", &|row| {
            row.body = BodySpec::solid(point(10.0)).walked_round().going_on();
        })],
    );
}

#[test]
fn a_body_on_a_sidewalk_shuts_it_or_leaves_a_lane() {
    let mut shuts = thing();
    shuts.ground(&[TileType::Sidewalk]);
    refuses(
        &shuts,
        &[
            ("does not say it leaves a lane", &|row| {
                row.body = BodySpec::solid(point(5.0)).walked_round().parked();
            }),
            ("says it leaves her a lane and leaves", &|row| {
                row.leaves_a_lane = true;
            }),
            ("does not stand as one", &|row| {
                row.body = row.body.parked_along_its_street();
            }),
        ],
    );
    let mut leaves = shuts.clone();
    leaves.body = BodySpec::solid(point(5.0)).walked_round().parked();
    leaves.pavement_side = Pavement::AtTheKerb;
    leaves.leaves_a_lane = true;
    refuses(&leaves, &[]);
}

#[test]
fn what_takes_ground_is_on_the_map() {
    let obstructs = "is director-sited and obstructs";
    refuses(
        &thing(),
        &[(obstructs, &|row| row.sited(SpawnMode::AheadOfPlayer))],
    );
    let mut switching = thing();
    switching.switching_after(3, SpawnMode::Map, None);
    refuses(
        &switching,
        &[("is director-sited from day 4 onward", &|row| {
            row.switching_after(3, SpawnMode::AheadOfPlayer, None);
        })],
    );
}

#[test]
fn what_her_walk_sites() {
    let mut set_piece = somebody();
    set_piece.one_shot();
    set_piece.sited_from_her_walk(false);
    refuses(
        &set_piece,
        &[
            ("is a one-shot not sited from her walk", &|row| {
                row.not_sited_from_her_walk();
            }),
            ("is director-sited besides", &|row| {
                row.sited(SpawnMode::AheadOfPlayer);
            }),
            ("is sited from her walk and moves", &|row| {
                row.route = RouteSpec::at(50.0, Path::AlongStreet);
            }),
        ],
    );
    let mut recurring = somebody();
    recurring.sited_from_her_walk(false);
    refuses(
        &recurring,
        &[("is neither a one-shot nor recurring", &|row| {
            row.scripted_on(0, 1);
        })],
    );
}

#[test]
fn a_weight_on_ground_needs_the_ground() {
    let mut row = somebody();
    row.ground(&[TileType::Sidewalk]);
    row.weighed_on(placement_ground::Kind::Street, 2.0);
    refuses(
        &row,
        &[("is weighed on a kind of ground", &|row| {
            row.weighed_on(placement_ground::Kind::Open, 2.0);
        })],
    );
}

#[test]
fn what_pursues_waits_on_the_map() {
    let pursues = "is placed on the map and pursues from the moment it exists";
    refuses(&pursuer(), &[(pursues, &|row| row.scripted_on(3, 1))]);
    let mut switching = waiting_pursuer();
    switching.scripted_on(3, 1);
    switching.switching_after(2, SpawnMode::Map, Some(NoticeSpec::at(200.0)));
    refuses(
        &switching,
        &[(pursues, &|row| {
            row.switching_after(2, SpawnMode::Map, None);
        })],
    );
}

#[test]
fn a_notice_needs_a_distance() {
    let mut row = somebody();
    row.notice = Some(NoticeSpec::at(100.0));
    let nowhere = "notices her at 0px: a notice needs a distance";
    refuses(
        &row,
        &[
            (nowhere, &|row| row.notice = Some(NoticeSpec::at(0.0))),
            (nowhere, &|row| {
                row.switching_after(2, SpawnMode::Map, Some(NoticeSpec::at(0.0)));
            }),
        ],
    );
}

#[test]
fn what_a_hunt_may_be() {
    let catches = LethalSpec::at_its_core();
    let chase = PursuitSpec::at(tuning::PURSUER_SPEED);
    let on_foot = HuntSpec::pursuing(&chase, &catches);
    let take = TakeSpec::a_passer_by();
    let mut row = somebody();
    row.hunts = Some(HuntSpec::letting_out(2));
    refuses(
        &row,
        &[
            (
                "warn by his raised hand alone but lets no man out",
                &|row| {
                    row.hunts = Some(on_foot.warning_by_his_raised_hand_alone());
                },
            ),
            ("keeps its men's least gap but lets no man out", &|row| {
                row.hunts = Some(on_foot.keeping_his_least_gap());
            }),
            ("takes a passer-by but lets no man out", &|row| {
                row.hunts = Some(on_foot.taking_a_passer_by(&take));
            }),
            ("takes a passer-by but lets no man out", &|row| {
                row.hunts = Some(HuntSpec::pressing().taking_a_passer_by(&take));
            }),
            ("shares its vehicles between two errands", &|row| {
                row.hunts = Some(on_foot.one_in(2));
            }),
            ("shares its vehicles between two errands", &|row| {
                row.hunts = Some(HuntSpec::letting_out(1).taking_a_passer_by(&take).one_in(2));
            }),
            ("presses but would end the day", &|row| {
                row.hunts = Some(HuntSpec::pressing());
                row.lethal = LethalSpec::at_its_core();
            }),
        ],
    );
}

#[test]
fn a_raised_hand_needs_a_man_beside_her_and_a_stand_needs_a_notice() {
    let mut beside = pursuer();
    with_chase(&mut beside, |chase| {
        chase.starting_by(Start::SetsOffBesideHer).standing()
    });
    beside.warning = beside.warning.clone().by_the_raised_hand_alone();
    let silenced = "warns by its raised hand alone but is not a man who sets off beside her";
    refuses(
        &beside,
        &[(silenced, &|row| {
            with_chase(row, |chase| chase.starting_by(Start::Notices));
        })],
    );
    refuses(
        &somebody(),
        &[(silenced, &|row| {
            row.warning = row.warning.clone().by_the_raised_hand_alone();
        })],
    );
    refuses(
        &pursuer(),
        &[("stands for a notice it never takes", &|row| {
            with_chase(row, PursuitSpec::standing);
        })],
    );
}

#[test]
fn a_walk_through_a_notice_waits_and_is_slower_than_the_chase() {
    let mut row = waiting_pursuer();
    with_chase(&mut row, |chase| chase.walking_at(50.0));
    let never = "through a notice it never walks";
    refuses(
        &row,
        &[
            (never, &|row| with_chase(row, PursuitSpec::standing)),
            (never, &|row| row.notice = None),
            (never, &|row| {
                with_chase(row, |chase| chase.walking_at(chase.speed()));
            }),
        ],
    );
}

#[test]
fn a_body_solid_once_it_starts() {
    let mut row = thing();
    row.body = row.body.once_it_starts();
    refuses(
        &row,
        &[("waits for a notice it does not have", &|row| {
            row.warning = WarningSpec::lasting(0.0);
        })],
    );
    refuses(
        &somebody(),
        &[("become solid and has no body", &|row| {
            row.body = row.body.once_it_starts();
        })],
    );
}

#[test]
fn what_comes_toward_her_starts_outside_its_reach() {
    let mut row = walker();
    row.route = RouteSpec::at(150.0, Path::AlongStreet);
    row.sited(SpawnMode::TowardPlayer);
    row.warning = row.warning.unannounced();
    refuses(
        &row,
        &[("comes toward the player with a 5000px field", &|row| {
            row.field = row.field.reaching(5000.0);
        })],
    );
}

#[test]
fn a_catch_can_be_reached_and_is_inside_the_core() {
    let mut row = thing();
    row.body = BodySpec::solid(point(10.0)).walked_round().parked();
    row.lethal = LethalSpec::at_its_core();
    row.warning = WarningSpec::lasting(10.0);
    refuses(
        &row,
        &[
            ("she is stopped before she can ever reach it", &|row| {
                row.lethal = LethalSpec::within(20.0);
            }),
            ("catches at 50px, outside the 40px core", &|row| {
                row.lethal = LethalSpec::within(50.0);
            }),
        ],
    );
}

#[test]
fn a_conversation_is_no_threat_and_holds_her_inside_its_field() {
    let mut row = detainer();
    row.scripted_on(0, 1);
    row.duration = tuning::PURSUIT_TIME;
    row.warning = WarningSpec::lasting(10.0);
    refuses(
        &row,
        &[
            ("also a place that ends the day", &|row| {
                row.lethal = LethalSpec::at_its_core();
            }),
            ("also a pursuer", &|row| {
                row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED));
            }),
            ("detains at 70px", &|row| {
                row.hold = row.hold.from(70.0);
            }),
            ("detains at 48px", &|row| {
                row.field = FieldSpec::of(6.0, 160.0, 150.0);
            }),
        ],
    );
}

#[test]
fn who_investigates_is_a_vehicle_that_stays_and_lets_men_out() {
    let mut row = somebody();
    row.body = BodySpec::footprint(point(10.0)).walked_round().going_on();
    row.hunting = Some(HuntSpec::letting_out(2));
    row.notice = Some(NoticeSpec::at(100.0));
    let not = "investigates but is not a vehicle";
    refuses(
        &row,
        &[
            (not, &|row| row.notice = None),
            (not, &|row| {
                row.body = BodySpec::none().walked_through().going_on();
            }),
            (not, &|row| {
                row.scripted_on(0, 1);
                row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED));
            }),
        ],
    );
}

#[test]
fn a_stop_is_a_pursuers_catch_and_under_the_whole_meter() {
    let mut row = pursuer();
    row.lethal = LethalSpec::none();
    with_chase(&mut row, |chase| chase.stopping_her_for(40.0));
    let stops = "is not a pursuer whose catch is only a cost";
    refuses(
        &row,
        &[
            (stops, &|row| row.lethal = LethalSpec::at_its_core()),
            (stops, &|row| {
                with_chase(row, |chase| chase.stopping_her_for(tuning::METER_MAX));
            }),
        ],
    );
}

#[test]
fn what_drives_has_a_route_and_closes_no_ground() {
    let cannot = "drives but has no route, speed";
    refuses(
        &driver(),
        &[
            (cannot, &|row| row.route = RouteSpec::none()),
            (cannot, &|row| {
                row.route = RouteSpec::at(10.0, Path::AlongStreet);
            }),
            (cannot, &|row| {
                row.body = BodySpec::none().walked_round().going_on();
            }),
            ("drives and is also an obstruction", &|row| {
                row.body = BodySpec::solid(point(10.0)).walked_round().going_on();
            }),
            ("drives and is also a place that ends the day", &|row| {
                row.lethal = LethalSpec::at_its_core();
                row.warning = WarningSpec::lasting(10.0);
            }),
        ],
    );
}

#[test]
fn a_warning_before_it_exists_is_short_and_long_enough() {
    let mut row = somebody();
    row.look = shown_at_the_edge();
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    refuses(
        &row,
        &[("longer than the 1.00s a badge may be up alone", &|row| {
            row.warning = WarningSpec::lasting(2.0).warned_first();
        })],
    );
    let mut fast = walker();
    fast.look = shown_at_the_edge();
    fast.route = RouteSpec::at(100_000.0, Path::AlongStreet);
    fast.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    refuses(
        &fast,
        &[("before it can reach her < required 1.00s", &|row| {
            row.warning = WarningSpec::lasting(0.5).warned_first();
        })],
    );
}

/// What is warned of first is known by its badge alone, so it says what that shows; what is there from the start, or is
/// never announced, has no badge and says nothing.
#[test]
fn what_is_warned_of_first_says_what_its_badge_shows() {
    let mut row = somebody();
    row.look = shown_at_the_edge();
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    refuses(
        &row,
        &[("does not say what its badge shows", &|row| {
            row.look = LookSpec::none();
        })],
    );
    row.look = LookSpec::none();
    let quiet = row.warning.clone().unannounced();
    row.warning = quiet;
    assert_eq!(row.build().refusal(), None);
}

#[test]
fn a_warning_leaves_time_to_walk_out_of_the_field() {
    refuses(
        &somebody(),
        &[("warned 0.00s before it can reach her", &|row| {
            row.warning = WarningSpec::lasting(0.0);
        })],
    );
}

#[test]
fn a_catch_is_no_wider_than_its_lunge() {
    let mut row = pursuer();
    with_chase(&mut row, |chase| chase.lunging_from(40.0));
    refuses(
        &row,
        &[("its lunge is measured from 10px", &|row| {
            with_chase(row, |chase| chase.lunging_from(10.0));
        })],
    );
}

#[test]
fn what_a_place_sets_off_is_warned_first_and_stands_on_the_map() {
    let mut row = somebody();
    row.look = shown_at_the_edge();
    row.set_off_within = 200.0;
    row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX).warned_first();
    let not = "is set off by a place but is not a MAP row";
    refuses(
        &row,
        &[
            (not, &|row| {
                row.warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX);
            }),
            (not, &|row| row.sited(SpawnMode::AheadOfPlayer)),
            (not, &|row| row.notice = Some(NoticeSpec::at(100.0))),
            (not, &|row| {
                row.scripted_on(0, 1);
                row.duration = tuning::PURSUIT_TIME;
                row.pursuit = Some(PursuitSpec::at(tuning::PURSUER_SPEED));
            }),
        ],
    );
}

#[test]
fn how_a_chase_starts() {
    let mut charges = pursuer();
    with_chase(&mut charges, |chase| {
        chase.starting_by(Start::ChargesAtOnce)
    });
    refuses(
        &charges,
        &[("charges at once but waits for her as well", &|row| {
            row.notice = Some(NoticeSpec::at(200.0));
        })],
    );
    let mut arrives = pursuer();
    with_chase(&mut arrives, |chase| {
        chase.starting_by(Start::ArrivesChasing)
    });
    arrives.warning = arrives.warning.clone().warned_first();
    arrives.look = shown_at_the_edge();
    refuses(
        &arrives,
        &[(
            "arrives chasing but is not a pursuer warned of first",
            &|row| {
                row.warning = WarningSpec::lasting(2.5);
            },
        )],
    );
    refuses(
        &waiting_pursuer(),
        &[("waits for her but warns for 0.5s", &|row| {
            with_chase(row, |chase| chase.warning_for(0.5));
        })],
    );
}

#[test]
fn a_pursuit_is_fair() {
    refuses(
        &pursuer(),
        &[
            ("is not enough faster than a walk", &|row| {
                with_chase(row, |chase| chase.at_speed(130.0));
            }),
            ("cannot be outrun", &|row| {
                with_chase(row, |chase| chase.at_speed(220.0));
            }),
            ("a 0.0s chase is not something a run can end", &|row| {
                row.duration = 0.0;
            }),
            ("a 61.0s chase is not something a run can end", &|row| {
                row.duration = 61.0;
            }),
            ("less than the 30px that ends the day", &|row| {
                row.duration = 0.5;
            }),
            ("1.0s of notice is not enough (1.5s)", &|row| {
                row.warning = WarningSpec::lasting(1.0);
            }),
            ("0.5s of notice is not enough (1.0s)", &|row| {
                with_chase(row, |chase| chase.starting_by(Start::SetsOffBesideHer));
                row.warning = WarningSpec::lasting(0.5);
            }),
            ("is shorter than the", &|row| {
                row.field = FieldSpec::of(6.0, 10.0, 300.0);
                row.duration = 0.3;
            }),
            ("its whole notice is spent outside its own field", &|row| {
                row.field = FieldSpec::of(6.0, 30.0, 60.0);
            }),
            ("leaves her room to answer his raised hand", &|row| {
                with_chase(row, |chase| chase.let_out_no_nearer_than(10.0));
            }),
            ("she needs to be running away", &|row| {
                with_chase(row, |chase| {
                    chase
                        .starting_by(Start::ChargesAtOnce)
                        .let_out_no_nearer_than(1000.0)
                });
                row.warning = WarningSpec::lasting(0.5);
            }),
        ],
    );
}

#[test]
fn a_chase_that_waits_notices_her_from_where_she_can_feel_it() {
    refuses(
        &waiting_pursuer(),
        &[
            ("so its whole notice is spent standing still", &|row| {
                row.notice = Some(NoticeSpec::at(50.0));
            }),
            ("decides about her before she can feel it at all", &|row| {
                row.notice = Some(NoticeSpec::at(5000.0));
            }),
        ],
    );
    let mut switching = waiting_pursuer();
    switching.switching_after(2, SpawnMode::Map, Some(NoticeSpec::at(200.0)));
    refuses(
        &switching,
        &[("notices her at 50px and stands off", &|row| {
            row.switching_after(2, SpawnMode::Map, Some(NoticeSpec::at(50.0)));
        })],
    );
}

#[test]
fn an_ambient_row_is_asked_nothing_of_how_it_hunts_or_warns() {
    let mut row = thing();
    row.ambient(AmbientSource::None);
    row.sited(SpawnMode::AheadOfPlayer);
    row.warning = WarningSpec::lasting(0.0);
    assert_eq!(row.build().refusal(), None);
}
