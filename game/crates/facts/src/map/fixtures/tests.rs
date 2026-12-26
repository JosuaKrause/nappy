//! The city's fixtures, on fixtures stood by hand on a tile grid or on one side of a street of the game's lattice.
//! Which fixtures a generated city holds is the placers' part.

use super::*;
use base::{CitySizes, GroundShape, StreetLattice, StreetSide, TileAxis};
use rows::fixture_kinds;

const TREE: FixtureKind = FixtureKind::StreetTree;
const LAMP: FixtureKind = FixtureKind::StreetLamp;

fn here() -> StreetId {
    StreetId {
        junction: Cell::new(2, 3),
        runs_up: false,
    }
}

fn there() -> StreetId {
    StreetId {
        junction: Cell::new(4, 1),
        runs_up: true,
    }
}

fn tree(at: Vec2, street: StreetId) -> Fixture {
    let tile = (at / 32.0).floor().to_cell();
    Fixture::new(TREE, at, tile, street, Vec2::ZERO)
}

fn places(fixtures: &[&Fixture]) -> Vec<Vec2> {
    fixtures.iter().map(|fixture| fixture.place()).collect()
}

fn keys(set: &StreetSet) -> Vec<StreetId> {
    set.iter().copied().collect()
}

fn lamp_in_a_crossing(at: Vec2, tile: Cell) -> Fixture {
    Fixture::in_a_crossing(LAMP, at, tile, Cell::LEFT)
}

#[test]
fn a_fixture_is_found_by_its_kind_and_its_street() {
    let standing = [
        tree(Vec2::new(48.0, 48.0), here()),
        tree(Vec2::new(400.0, 48.0), there()),
        tree(Vec2::new(144.0, 48.0), here()),
    ];
    let owner = CityFixtures::new(&standing, &TileGrid::even());
    assert_eq!(
        places(&owner.of_kind(TREE)),
        [
            standing[0].place(),
            standing[1].place(),
            standing[2].place()
        ],
        "in their order"
    );
    assert_eq!(keys(owner.streets_with(TREE)), [here(), there()]);
}

#[test]
fn the_nearest_on_a_street_comes_first() {
    let near = tree(Vec2::new(144.0, 48.0), here());
    let far = tree(Vec2::new(48.0, 48.0), here());
    let elsewhere = tree(Vec2::new(176.0, 48.0), there());
    let owner = CityFixtures::new(&[far.clone(), elsewhere, near.clone()], &TileGrid::even());
    let to = Vec2::new(176.0, 48.0);
    assert_eq!(
        places(&owner.nearest_first(TREE, here(), to)),
        [near.place(), far.place()]
    );
    assert_eq!(
        owner.nearest(TREE, here(), to).map(Fixture::place),
        Some(near.place())
    );
    let empty = StreetId {
        junction: Cell::new(9, 9),
        runs_up: false,
    };
    assert!(owner.nearest(TREE, empty, to).is_none());
    assert!(owner.nearest_first(TREE, empty, to).is_empty());
}

#[test]
fn a_thing_in_a_crossing_is_on_no_street() {
    let lamp = lamp_in_a_crossing(Vec2::new(80.0, 48.0), Cell::new(2, 1));
    assert!(!lamp.is_on_a_street() && lamp.faces() == Cell::LEFT);
    let owner = CityFixtures::new(
        &[tree(Vec2::new(400.0, 48.0), here()), lamp.clone()],
        &TileGrid::even(),
    );
    assert_eq!(places(&owner.of_kind(LAMP)), [lamp.place()]);
    assert!(owner.streets_with(LAMP).is_empty());
    let zero = StreetId {
        junction: Cell::ZERO,
        runs_up: false,
    };
    for street in [here(), zero] {
        assert!(owner.nearest(LAMP, street, Vec2::ZERO).is_none());
    }
    let refused = owner.refused_tiles();
    assert!(refused.has(&Cell::new(2, 1)));
    assert!(!refused.has(&Cell::new(3, 1)) && !refused.has(&Cell::new(1, 1)));
}

#[test]
fn the_day_is_refused_every_tile_a_fixture_reaches() {
    let grid = TileGrid::new(&TileAxis::new(&[40, 24]), &TileAxis::new(&[48, 16]));
    let pole = Fixture::new(
        TREE,
        Vec2::new(20.0, 136.0),
        Cell::new(0, 4),
        here(),
        Vec2::ZERO,
    );
    // From (54, 44) to (114, 68), past its own tile on all four sides: columns 1 (40 to 64), 2 and 3 (104 to
    // 128), rows 0 (0 to 48), 1 and 2 (64 to 112).
    let wide = Fixture::new(
        TREE,
        Vec2::new(84.0, 56.0),
        Cell::new(2, 1),
        here(),
        Vec2::new(30.0, 12.0),
    );
    let owner = CityFixtures::new(&[pole, wide], &grid);
    let refused: Vec<Cell> = owner.refused_tiles().iter().copied().collect();
    let expected: Vec<Cell> = [
        (0, 4),
        (1, 0),
        (2, 0),
        (3, 0),
        (1, 1),
        (2, 1),
        (3, 1),
        (1, 2),
        (2, 2),
        (3, 2),
    ]
    .into_iter()
    .map(|(x, y)| Cell::new(x, y))
    .collect();
    assert_eq!(refused, expected);
}

fn piece_at(at: Vec2, radius: f64) -> StandingPiece {
    StandingPiece::new(at, &GroundShape::point(radius), Vec2::RIGHT)
}

#[test]
fn a_body_over_a_foot_is_found() {
    let owner = CityFixtures::new(
        &[
            lamp_in_a_crossing(Vec2::new(80.0, 48.0), Cell::new(2, 1)),
            lamp_in_a_crossing(Vec2::new(1480.0, 48.0), Cell::new(46, 1)),
            tree(Vec2::new(700.0, 48.0), here()),
        ],
        &TileGrid::even(),
    );
    for (x, over) in [
        (80.0, true),
        (105.0, true),
        (106.0, false),
        (1460.0, true),
        (700.0, false),
    ] {
        let body = [
            piece_at(Vec2::new(400.0, 400.0), 20.0),
            piece_at(Vec2::new(x, 48.0), 20.0),
        ];
        assert_eq!(owner.has_a_foot_under(&body), over, "at {x}");
    }
    assert!(
        !owner.has_a_foot_under(&[]),
        "a row with no body is over none"
    );
}

#[test]
fn ground_over_a_trees_pit_is_found() {
    let owner = CityFixtures::new(
        &[
            tree(Vec2::new(700.0, 48.0), here()),
            lamp_in_a_crossing(Vec2::new(80.0, 48.0), Cell::new(2, 1)),
        ],
        &TileGrid::even(),
    );
    for (ground, over) in [
        (Rect::new(540.0, 30.0, 145.0, 30.0), true),
        (Rect::new(539.0, 30.0, 145.0, 30.0), false),
        (Rect::new(620.0, 64.0, 145.0, 30.0), false),
        (Rect::new(20.0, 30.0, 145.0, 30.0), false),
    ] {
        assert_eq!(owner.has_a_pit_under(ground), over, "{ground:?}");
    }
    assert!(!CityFixtures::none().has_a_pit_under(Rect::new(540.0, 30.0, 145.0, 30.0)));
}

// ------------------------------------------------------------------------------------------ beside a body ---

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

fn side_of(lattice: &StreetLattice, runs_up: bool, low: bool) -> StreetSide {
    let key = StreetId {
        junction: Cell::new(4, 3),
        runs_up,
    };
    let lane = lattice.streets(runs_up).curb_lanes()[usize::from(!low)];
    StreetSide::new(lattice, key, lane)
}

fn on(side: &StreetSide, kind: FixtureKind, along: f64) -> Fixture {
    let row = fixture_kinds::of(kind).expect("a kind the game lays");
    let ground = side.ground();
    let start = if side.runs_up() {
        ground.position.y()
    } else {
        ground.position.x()
    };
    let foot = side.foot_at(
        start + along,
        row.foot(side.runs_up()),
        row.behind_the_road(side.runs_up()),
    );
    Fixture::on_a_side(kind, foot, side, side.toward_the_road())
}

fn at_of(side: &StreetSide, from: &Fixture, along: f64, behind: f64) -> Vec2 {
    let toward = side.toward_the_road().to_vec2();
    let edge = if toward.x() + toward.y() > 0.0 {
        side.ground().end()
    } else {
        side.ground().position
    };
    if side.runs_up() {
        Vec2::new(edge.x() - toward.x() * behind, from.place().y() + along)
    } else {
        Vec2::new(from.place().x() + along, edge.y() - toward.y() * behind)
    }
}

fn length_of(fixture: &Fixture, runs_up: bool) -> f64 {
    if runs_up {
        fixture.foot().size.y()
    } else {
        fixture.foot().size.x()
    }
}

#[test]
fn what_may_stand_beside_a_body() {
    let lattice = lattice();
    for (runs_up, low) in [(false, true), (false, false), (true, true), (true, false)] {
        let side = side_of(&lattice, runs_up, low);
        let mailbox = on(&side, FixtureKind::Mailbox, 80.0);
        let lamp = on(&side, FixtureKind::SideLamp, 220.0);
        let owner = CityFixtures::new(&[mailbox.clone(), lamp.clone()], lattice.grid());
        let half = length_of(&mailbox, runs_up) * 0.5;
        let lamps_half = length_of(&lamp, runs_up) * 0.5;
        let may =
            |at: Vec2, radius: f64, body: bool| owner.may_stand(&[piece_at(at, radius)], body);
        for body in [false, true] {
            assert!(
                !may(at_of(&side, &mailbox, half + 13.0, 12.0), 6.0, body),
                "nothing comes to 7 px of the foot"
            );
            assert!(
                may(at_of(&side, &lamp, lamps_half + 15.0, 10.0), 6.0, body),
                "a lamp's foot is kept 8 px from and no more"
            );
            assert!(
                may(at_of(&side, &lamp, lamps_half + 14.5, 10.0), 6.0, body),
                "8 px and a half is far enough"
            );
            assert_eq!(
                may(at_of(&side, &mailbox, 0.0, 50.0), 6.0, body),
                !body,
                "ground across the sidewalk may, a body in the cross-section may not"
            );
            assert_eq!(
                may(at_of(&side, &mailbox, half + 40.0, 50.0), 6.0, body),
                !body,
                "a body by the houses a tile along leaves no room to step back"
            );
        }
        assert!(
            may(at_of(&side, &mailbox, half + 71.0, 50.0), 6.0, true),
            "two clear tiles along one may stand"
        );
        assert!(
            may(at_of(&side, &mailbox, half + 35.0, 30.0), 20.0, true),
            "one that shuts the curb lane too may stand past the cross-section"
        );
    }
}

#[test]
fn a_figure_steps_aside_at_a_body() {
    let lattice = lattice();
    for (runs_up, low) in [(false, true), (false, false), (true, true), (true, false)] {
        let side = side_of(&lattice, runs_up, low);
        let mailbox = on(&side, FixtureKind::Mailbox, 80.0);
        let owner = CityFixtures::new(
            &[mailbox.clone(), on(&side, FixtureKind::SideLamp, 200.0)],
            lattice.grid(),
        );
        let half = length_of(&mailbox, runs_up) * 0.5;
        let toward = side.toward_the_road().to_vec2();
        let radius = 10.0;
        let beside = owner.step_aside(at_of(&side, &mailbox, 0.0, 16.0), radius);
        assert!(
            beside.dot(toward) < 0.0 && beside.cross(toward).abs() < 1e-5,
            "toward the houses"
        );
        let there = at_of(&side, &mailbox, 0.0, 16.0) + beside;
        assert!(
            !Rect::at(there, Vec2::ZERO)
                .grow(radius - 0.1)
                .intersects(mailbox.foot()),
            "which clears the foot"
        );
        for way in [-1.0, 1.0] {
            let middle = owner.step_aside(
                at_of(&side, &mailbox, way * (half + radius + 12.0), 16.0),
                radius,
            );
            assert!(
                middle.is_equal_approx(beside * 0.5),
                "half 12 px before and after"
            );
            let far = at_of(&side, &mailbox, way * (half + radius + 24.0), 16.0);
            assert_eq!(owner.step_aside(far, radius), Vec2::ZERO, "none 24 px off");
        }
        for (along, behind) in [(0.0, 50.0), (0.0, -10.0), (120.0, 16.0)] {
            assert_eq!(
                owner.step_aside(at_of(&side, &mailbox, along, behind), radius),
                Vec2::ZERO,
                "none by the houses, on the road or beside a lamp"
            );
        }
    }
}

#[test]
fn the_walkers_go_round_every_tile_a_body_takes() {
    let lattice = lattice();
    for (runs_up, low) in [(false, true), (false, false), (true, true), (true, false)] {
        let side = side_of(&lattice, runs_up, low);
        let long = fixture_kinds::of(FixtureKind::Hydrant)
            .expect("a hydrant")
            .foot(runs_up);
        let size = if runs_up { long.y() } else { long.x() };
        for over in [3.0, 4.0, 5.0] {
            let hydrant = on(&side, FixtureKind::Hydrant, 128.0 - size + over);
            let owner = CityFixtures::new(&[hydrant], lattice.grid());
            let step = if runs_up {
                Vec2::new(1.0, 129.0)
            } else {
                Vec2::new(129.0, 1.0)
            };
            let last = side.tile_at(side.curb_lane().position + step);
            let tiles = owner.tiles_walked_round();
            assert_eq!(tiles.has(&last), over >= 4.0, "{over} px of a tile");
            assert!(
                !tiles.is_empty()
                    && tiles
                        .iter()
                        .all(|&tile| side.curb_lane().has_point(lattice.grid().middle_of(tile))),
                "in the curb lane alone"
            );
        }
    }
}

#[test]
fn a_box_hides_the_ground_behind_it() {
    let lattice = lattice();
    let mailbox = on(&side_of(&lattice, false, true), FixtureKind::Mailbox, 80.0);
    let hydrant = on(&side_of(&lattice, false, false), FixtureKind::Hydrant, 80.0);
    let owner = CityFixtures::new(&[mailbox.clone(), hydrant], lattice.grid());
    let top = Vec2::new(mailbox.place().x(), mailbox.foot().position.y());
    assert!(
        owner.hides(top + Vec2::new(0.0, -19.0)),
        "a mailbox hides 20 px up from its foot"
    );
    assert!(!owner.hides(top + Vec2::new(0.0, -21.0)));
    assert!(
        !owner.hides(top + Vec2::new(12.0, -10.0)),
        "as wide as it is"
    );
    assert!(
        !owner.hides(Vec2::new(top.x(), mailbox.foot().end().y() + 2.0)),
        "and nothing before it"
    );
}

#[test]
fn what_has_no_foot_is_never_under_anything() {
    let owner = CityFixtures::new(&[tree(Vec2::new(700.0, 48.0), here())], &TileGrid::even());
    assert!(!owner.has_a_foot_under(&[piece_at(Vec2::ZERO, 20.0)]));
}

#[test]
fn the_fixtures_of_one_kind_under_a_body_are_listed_in_their_order() {
    let first = lamp_in_a_crossing(Vec2::new(80.0, 48.0), Cell::new(2, 1));
    let far = lamp_in_a_crossing(Vec2::new(380.0, 48.0), Cell::new(11, 1));
    let second = lamp_in_a_crossing(Vec2::new(100.0, 48.0), Cell::new(3, 1));
    let owner = CityFixtures::new(&[first.clone(), far, second.clone()], &TileGrid::even());
    let body = [piece_at(Vec2::new(90.0, 48.0), 20.0)];
    assert_eq!(
        places(&owner.under(LAMP, &body)),
        [first.place(), second.place()]
    );
    assert!(owner.under(TREE, &body).is_empty(), "of that kind alone");
}

#[test]
fn ground_stands_on_a_pit_or_on_a_foot() {
    let grid = TileGrid::even();
    // A lamp's foot is 12 by 8 px: from 74 to 86 across, 44 to 52 down.
    let owner = CityFixtures::new(
        &[
            tree(Vec2::new(700.0, 48.0), here()),
            lamp_in_a_crossing(Vec2::new(80.0, 48.0), Cell::new(2, 1)),
        ],
        &grid,
    );
    assert!(
        owner.stand_on(Rect::new(710.0, 30.0, 40.0, 30.0), &grid),
        "a pit"
    );
    assert!(
        owner.stand_on(Rect::new(40.0, 30.0, 35.0, 30.0), &grid),
        "a foot by 1 px"
    );
    assert!(
        !owner.stand_on(Rect::new(40.0, 30.0, 33.0, 30.0), &grid),
        "1 px short"
    );
}

#[test]
fn what_hides_and_is_not_first_still_hides() {
    let lattice = lattice();
    let side = side_of(&lattice, false, true);
    let hydrant = on(&side, FixtureKind::Hydrant, 40.0);
    let mailbox = on(&side, FixtureKind::Mailbox, 80.0);
    let owner = CityFixtures::new(&[hydrant, mailbox.clone()], lattice.grid());
    let top = Vec2::new(mailbox.place().x(), mailbox.foot().position.y());
    assert!(owner.hides(top + Vec2::new(0.0, -19.0)));
}

#[test]
fn of_two_bodies_a_figure_steps_round_the_one_that_needs_more() {
    let lattice = lattice();
    let side = side_of(&lattice, false, true);
    let mailbox = on(&side, FixtureKind::Mailbox, 80.0);
    let radius = 10.0;
    let at = at_of(&side, &mailbox, 0.0, 16.0);
    let alone = CityFixtures::new(std::slice::from_ref(&mailbox), lattice.grid());
    // A second box whose foot begins 12 px past her: half as much aside, and listed after.
    let along = 80.0 + length_of(&mailbox, false) * 0.5 + radius + 12.0;
    let next = on(&side, FixtureKind::Mailbox, along);
    let both = CityFixtures::new(&[mailbox, next], lattice.grid());
    assert_eq!(both.step_aside(at, radius), alone.step_aside(at, radius));
}

#[test]
fn a_foot_just_past_the_ground_asked_of_is_still_found() {
    // A lamp whose foot starts 4 px past a line of the grid that keeps the fixtures apart (every 512 px).
    let lamp = lamp_in_a_crossing(Vec2::new(522.0, 100.0), Cell::new(16, 3));
    let owner = CityFixtures::new(&[lamp], &TileGrid::even());
    assert!(!owner.may_stand(&[piece_at(Vec2::new(503.0, 100.0), 6.0)], false));
}

#[test]
fn a_bodys_cross_section_is_found_past_its_foot() {
    let lattice = lattice();
    let side = side_of(&lattice, false, true);
    let start = side.ground().position.x();
    let row = fixture_kinds::of(FixtureKind::Mailbox).expect("a mailbox");
    let half = row.foot(false).x() * 0.5;
    // The foot starts 2 px past a line of the grid that keeps the fixtures apart (every 512 px).
    let mailbox = on(&side, FixtureKind::Mailbox, 1024.0 + 2.0 + half - start);
    let owner = CityFixtures::new(std::slice::from_ref(&mailbox), lattice.grid());
    let at = at_of(&side, &mailbox, -half - 40.0, 50.0);
    assert!(at.x() + 14.0 < 1024.0);
    assert!(!owner.may_stand(&[piece_at(at, 6.0)], true));
}

/// A mailbox on a foot of the case's own, whose refused ground is that foot.
fn mailbox_on(foot: Rect) -> Fixture {
    let side = side_of(&lattice(), false, true);
    Fixture::on_a_side(FixtureKind::Mailbox, foot, &side, side.toward_the_road())
}

fn refused(fixture: Fixture) -> Vec<Cell> {
    let owner = CityFixtures::new(&[fixture], &TileGrid::even());
    owner.refused_tiles().iter().copied().collect()
}

#[test]
fn a_bodys_refused_ground_does_not_take_the_tile_that_starts_where_it_ends() {
    let tile = |x, y| Cell::new(x, y);
    assert_eq!(
        refused(mailbox_on(Rect::new(64.0, 64.0, 32.0, 32.0))),
        [tile(2, 2)]
    );
    assert_eq!(
        refused(mailbox_on(Rect::new(64.0, 64.0, 40.0, 40.0))),
        [tile(2, 2), tile(3, 2), tile(2, 3), tile(3, 3)]
    );
    // What has no body takes it: this one reaches from 64 to 96.
    let pole = Fixture::new(
        TREE,
        Vec2::new(80.0, 80.0),
        tile(2, 2),
        here(),
        Vec2::new(16.0, 16.0),
    );
    assert_eq!(
        refused(pole),
        [tile(2, 2), tile(3, 2), tile(2, 3), tile(3, 3)]
    );
}

/// A body of two pieces, one by the houses a tile past a mailbox and one far along the curb lane: the whole body
/// shuts that lane, so no tiles stay clear along past the foot's cross-section, whichever piece is near the box.
#[test]
fn whether_the_curb_lane_stays_open_is_asked_of_the_whole_body() {
    let lattice = lattice();
    let side = side_of(&lattice, false, true);
    let mailbox = on(&side, FixtureKind::Mailbox, 200.0);
    let owner = CityFixtures::new(std::slice::from_ref(&mailbox), lattice.grid());
    let half = length_of(&mailbox, false) * 0.5;
    let by_the_houses = piece_at(at_of(&side, &mailbox, half + 40.0, 50.0), 6.0);
    let in_the_curb_lane = piece_at(at_of(&side, &mailbox, -150.0, 10.0), 6.0);
    assert!(!owner.may_stand(std::slice::from_ref(&by_the_houses), true));
    for body in [
        [by_the_houses.clone(), in_the_curb_lane.clone()],
        [in_the_curb_lane, by_the_houses],
    ] {
        assert!(owner.may_stand(&body, true));
    }
}

#[test]
fn a_map_that_is_no_city_holds_nothing() {
    let none = CityFixtures::none();
    for kind in KINDS {
        assert!(none.of_kind(kind).is_empty(), "{kind:?}");
        assert!(none.streets_with(kind).is_empty(), "{kind:?}");
    }
    assert!(none.refused_tiles().is_empty() && none.tiles_walked_round().is_empty());
}
