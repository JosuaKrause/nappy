//! What a fixture holds by the way it is placed: in a spot of a street's side, in a crossing, or as a street tree
//! is. The kinds' own numbers are `FixtureKinds`' and are asked of it here, not written again.

use base::{StreetLattice, StreetSide, city_sizes::CitySizes};

use super::*;

const PLACE: Vec2 = Vec2::new(3.0, 4.0);
const TILE: Cell = Cell::new(1, 2);

fn a_street() -> StreetId {
    StreetId {
        junction: Cell::new(5, 6),
        runs_up: true,
    }
}

/// A side of a street running up or across, the first of its curbs.
fn a_side(runs_up: bool) -> StreetSide {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let section = if runs_up {
        lattice.up()
    } else {
        lattice.across()
    };
    let key = StreetId {
        junction: Cell::new(2, 3),
        runs_up,
    };
    StreetSide::new(&lattice, key, section.curb_lanes()[0])
}

fn placed(kind: Kind, side: &StreetSide, runs_up: bool) -> Fixture {
    let row = row_of(kind);
    let start = side.ground().position;
    let along = if runs_up { start.y() } else { start.x() } + 41.3;
    let foot = side.foot_at(along, row.foot(runs_up), row.behind_the_road(runs_up));
    Fixture::on_a_side(kind, foot, side, Cell::LEFT)
}

#[test]
fn a_plain_fixture_has_no_front_foot_body_or_side() {
    let tree = Fixture::new(
        Kind::StreetTree,
        PLACE,
        TILE,
        a_street(),
        Vec2::new(7.0, 8.0),
    );
    assert_eq!(tree.kind(), Kind::StreetTree);
    assert_eq!(tree.place(), PLACE);
    assert_eq!(tree.tile(), TILE);
    assert_eq!(tree.refused_extent(), Vec2::new(7.0, 8.0));
    assert_eq!(tree.faces(), Cell::ZERO, "a tree has no front");
    assert_eq!(
        tree.foot(),
        Rect::default(),
        "its ground is refused by tiles"
    );
    assert_eq!(tree.hides(), Rect::default());
    assert!(tree.body().is_none() && tree.side().is_none());
    assert!(tree.is_on_a_street() && tree.is_on(a_street()));
    assert_eq!(tree.street(), a_street());
}

#[test]
fn a_thing_in_a_crossing_is_on_no_street() {
    let made = Fixture::in_a_crossing(Kind::TrafficLight, PLACE, TILE, Cell::LEFT);
    assert!(!made.is_on_a_street());
    assert!(!made.is_on(a_street()));
    assert!(
        !made.is_on(StreetId {
            junction: Cell::ZERO,
            runs_up: false
        }),
        "not even on the key it is filed with"
    );
    assert_eq!(made.faces(), Cell::LEFT);
    assert_eq!(made.tile(), TILE);
    assert_eq!(made.refused_extent(), Vec2::ZERO, "it refuses its tile");
    assert_eq!(made.foot().center(), PLACE);
    assert_eq!(made.foot().size, row_of(Kind::TrafficLight).foot(false));
    assert!(made.body().is_none() && made.side().is_none());
    assert_eq!(made.hides(), Rect::default());
}

#[test]
#[should_panic(expected = "stands on no street")]
fn a_thing_in_a_crossing_has_no_street_to_give() {
    Fixture::in_a_crossing(Kind::TrafficLight, PLACE, TILE, Cell::LEFT).street();
}

#[test]
#[should_panic(expected = "never placed by a foot")]
fn a_street_tree_is_not_placed_by_a_foot() {
    Fixture::in_a_crossing(Kind::StreetTree, PLACE, TILE, Cell::LEFT);
}

/// One with a body refuses the whole of its foot and has a side and a middle on it; one without refuses the tile
/// it stands on.
#[test]
fn a_body_refuses_its_foot_and_lies_along_its_longer_way() {
    for runs_up in [false, true] {
        let side = a_side(runs_up);
        for kind in [Kind::Mailbox, Kind::Bicycle, Kind::StreetLamp] {
            let made = placed(kind, &side, runs_up);
            let foot = made.foot();
            let has_a_body = row_of(kind).has_a_body();
            assert_eq!(made.place(), foot.center());
            assert_eq!(made.tile(), side.tile_at(foot.center()));
            assert_eq!(made.street(), side.street());
            assert_eq!(made.faces(), Cell::LEFT);
            assert_eq!(
                made.side().map(StreetSide::identity),
                Some(side.identity()),
                "it keeps its side"
            );
            let refused = if has_a_body {
                foot.size * 0.5
            } else {
                Vec2::ZERO
            };
            assert_eq!(made.refused_extent(), refused, "{kind:?}");
            let longer = if foot.size.x() >= foot.size.y() {
                Vec2::RIGHT
            } else {
                Vec2::DOWN
            };
            assert_eq!(made.lies_along(), longer);
            assert_eq!(made.body().is_some(), has_a_body);
            if let Some(body) = made.body() {
                let longest = foot.size.x().max(foot.size.y()) * 0.5;
                assert_eq!(body.spine_half_length() + body.rounding_radius(), longest);
                let shortest = foot.size.x().min(foot.size.y()) * 0.5;
                assert_eq!(body.rounding_radius(), shortest, "round at its ends");
            }
        }
    }
}

/// What a mailbox hides is the ground behind it, up the screen from its foot, as wide as the foot.
#[test]
fn what_a_mailbox_hides_lies_behind_it() {
    for runs_up in [false, true] {
        let side = a_side(runs_up);
        let made = placed(Kind::Mailbox, &side, runs_up);
        let (hides, foot) = (made.hides(), made.foot());
        let tall = row_of(Kind::Mailbox).hides();
        assert!(tall > 0.0);
        assert_eq!(hides.size, Vec2::new(foot.size.x(), tall));
        assert_eq!(hides.position, foot.position - Vec2::new(0.0, tall));
        assert_eq!(
            placed(Kind::Bicycle, &side, runs_up).hides(),
            Rect::default(),
            "a thing that hides nobody"
        );
    }
}
