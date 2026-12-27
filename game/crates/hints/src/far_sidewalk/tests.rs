use super::*;
use crate::testing::{Ground, JUNCTION, frame};

fn street(ground: &Ground) -> FarSidewalk {
    FarSidewalk::new(ground.now(), ground.walk(0, 6), Vec2::RIGHT)
}

#[test]
fn from_the_upper_sidewalk_the_far_side_lies_down_and_from_the_lower_up() {
    let ground = Ground::new();
    let upper = street(&ground);
    assert!(upper.is_on_a_sidewalk() && upper.has_a_far_side());
    assert_eq!(upper.way_across(), Cell::DOWN);
    let lower = FarSidewalk::new(ground.now(), ground.walk(1, 6), Vec2::RIGHT);
    assert_eq!(lower.way_across(), Cell::UP);
}

#[test]
fn off_a_sidewalk_there_is_no_street_to_cross() {
    let ground = Ground::new();
    let off = FarSidewalk::new(
        ground.now(),
        ground.at(ground.lattice.block_rect(Cell::new(4, 4)).position),
        Vec2::RIGHT,
    );
    assert!(!off.is_on_a_sidewalk() && !off.has_a_far_side());
    assert_eq!(off.way_across(), Cell::ZERO);
    assert_eq!(off.room_beside(Rect::new(0.0, 0.0, 1.0, 1.0)), 0.0);
}

#[test]
fn a_body_as_wide_as_the_sidewalk_leaves_no_room_and_a_small_one_leaves_it() {
    let ground = Ground::new();
    let street = street(&ground);
    let middle = ground.walk(0, 6);
    let body = |high: f64, down: f64| {
        Rect::at(
            middle + Vec2::new(-8.0, down - high * 0.5),
            Vec2::new(16.0, high),
        )
    };
    let lanes = street.her_stretch(64.0).size.y();
    assert!(street.room_beside(body(lanes, 0.0)) < ROOM);
    assert!(
        street.room_beside(body(4.0, -lanes * 0.45)) > ROOM,
        "at the edge it leaves the rest"
    );
}

#[test]
fn a_far_side_is_a_way_only_with_a_crosswalk_open_tiles_and_nothing_loud() {
    let mut ground = Ground::new();
    let street = street(&ground);
    let asks = |ground: &mut Ground| {
        ground.look_from(ground.walk(0, 6));
        let mut crossings = NearestCrossing::default();
        street.is_a_way_across(&ground.around(), &mut crossings, 0.0, 128.0)
    };
    assert!(asks(&mut ground));
    let shut = [ground.tile(1, 7, 0)];
    ground.close(&shut);
    assert!(!asks(&mut ground), "a closed tile on the far sidewalk");
    let mut ground = Ground::without_crossings();
    assert!(!asks(&mut ground), "no crosswalk near");
    for (noise, way) in [(20.0, false), (1.0, true)] {
        let mut ground = Ground::new();
        let row = ground.row(|row| !row.thought().raises());
        let loud = ground.stand(&row, ground.walk(1, 8), 0.0);
        ground.noisy(loud, noise, 200.0);
        assert_eq!(asks(&mut ground), way, "noise {noise}");
    }
}

#[test]
fn a_far_side_with_a_body_that_shuts_it_or_a_door_or_a_boom_is_no_way() {
    for (size, way) in [(64.0, false), (6.0, true)] {
        let mut ground = Ground::new();
        let street = street(&ground);
        let row = ground.row(|row| !row.detains_again() && !row.is_a_boom());
        ground.stand(&row, ground.walk(1, 8), size);
        let mut crossings = NearestCrossing::default();
        assert_eq!(
            street.is_a_way_across(&ground.around(), &mut crossings, 0.0, 320.0),
            way,
            "a body {size} wide"
        );
    }
    let kinds: [fn(&rows::EventDef) -> bool; 2] =
        [|row| row.detains_again(), |row| row.is_a_boom()];
    for kind in kinds {
        let mut ground = Ground::new();
        let street = street(&ground);
        let row = ground.row(kind);
        ground.stand(&row, ground.walk(1, 8), 6.0);
        let mut crossings = NearestCrossing::default();
        assert!(!street.is_a_way_across(&ground.around(), &mut crossings, 0.0, 320.0));
    }
}

#[test]
fn what_a_walk_past_nets_counts_only_noise_above_the_walking_decay() {
    let mut ground = Ground::new();
    let street = street(&ground);
    let row = ground.row(|row| row.heard_within() > 64.0);
    let id = ground.stand(&row, ground.walk(1, 6), 0.0);
    ground.noisy(id, tuning::EXCITEMENT_DECAY_WALKING + 3.0, 100.0);
    let lane = Some(ground.walk(1, 6));
    let net =
        |ground: &Ground, lane| street.pass_net_beside(&ground.around(), id, lane, -400.0, 400.0);
    assert!(net(&ground, lane) > 0.0);
    assert_eq!(net(&ground, None), 0.0);
    let mut quiet = Ground::new();
    let same = quiet.stand(&row, quiet.walk(1, 6), 0.0);
    quiet.noisy(same, tuning::EXCITEMENT_DECAY_WALKING - 3.0, 100.0);
    assert!(net(&quiet, lane) < 0.0, "a calm pass lowers her meter");
}

#[test]
fn where_she_stands_is_her_side_crossing_it_or_across_it() {
    let ground = Ground::new();
    let street = street(&ground);
    let place = |at: Vec2, heading: Vec2| her_place(&street, ground.now(), &frame(1, at, heading));
    let road = (ground.walk(0, 6) + ground.walk(1, 6)) * 0.5;
    assert_eq!(place(ground.walk(0, 6), Vec2::DOWN), HerPlace::OnHerSide);
    assert_eq!(place(road, Vec2::DOWN), HerPlace::CrossingIt);
    assert_eq!(
        place(road, Vec2::RIGHT),
        HerPlace::OnHerSide,
        "along the road is no crossing"
    );
    assert_eq!(place(ground.walk(1, 6), Vec2::UP), HerPlace::AcrossIt);
    let next_box = ground.lattice.box_rect(Cell::new(5, 4));
    let stripes = Vec2::new(ground.at(next_box.position).x(), road.y());
    assert_eq!(
        place(stripes, Vec2::DOWN),
        HerPlace::CrossingIt,
        "on the stripes across her street"
    );
    assert!(
        street.is_headed_across(Vec2::new(0.6, 0.8))
            && !street.is_headed_across(Vec2::new(0.8, 0.6))
    );
    assert!(street.is_headed_from_the_far_side(Vec2::UP));
    assert!(!street.is_headed_from_the_far_side(Vec2::DOWN));
    assert_eq!(
        place(road, Vec2::UP),
        HerPlace::OnHerSide,
        "headed back to her own sidewalk is no crossing"
    );
    assert_eq!(
        place(ground.walk(0, 6), Vec2::new(0.6, 0.8)),
        HerPlace::OnHerSide,
        "a slant on her own sidewalk is no crossing"
    );
    // Turned onto a diagonal, her heading ends a float's noise short of it.
    assert!(street.is_headed_across(Vec2::new(0.7073, 0.7069)));
    assert!(street.is_headed_from_the_far_side(Vec2::new(0.7073, -0.7069)));
}

#[test]
fn a_pass_takes_the_lane_farthest_from_the_thing_and_her_stretch_runs_along() {
    let ground = Ground::new();
    let street = street(&ground);
    let upper = ground.at(ground.tile(0, 6, 0));
    let lower = ground.at(ground.tile(0, 6, 1));
    assert_eq!(street.farthest_lane_abreast_of(upper).y(), lower.y());
    assert_eq!(street.farthest_lane_abreast_of(lower).y(), upper.y());
    assert_eq!(
        street
            .farthest_lane_abreast_of(upper + Vec2::new(90.0, 0.0))
            .x(),
        upper.x() + 90.0
    );
    let far = street.farthest_far_lane_from(upper).expect("a far side");
    assert_eq!(far.y(), ground.at(ground.tile(1, 6, 1)).y());
    let stretch = street.her_stretch(100.0);
    assert_eq!(stretch.position.x(), ground.walk(0, 6).x());
    assert_eq!(stretch.size.x(), 100.0);
}

#[test]
fn a_point_stands_across_on_the_far_sidewalk_alone_and_on_her_side_short_of_it() {
    let ground = Ground::new();
    let street = street(&ground);
    let her = ground.walk(0, 6);
    let road = (ground.walk(0, 6) + ground.walk(1, 6)) * 0.5;
    let over = ground.walk(1, 6);
    let beyond = over + Vec2::new(0.0, 200.0);
    for (point, across, hers) in [
        (her, false, true),
        (road, false, true),
        (over, true, false),
        (beyond, false, false),
        (her - Vec2::new(0.0, 100.0), false, false),
    ] {
        assert_eq!(street.stands_across(point), across, "{point:?}");
        assert_eq!(street.is_on_her_side(point), hers, "{point:?}");
    }
}

#[test]
fn a_street_down_the_screen_is_crossed_to_the_side() {
    let ground = Ground::new();
    let down = ground.lattice.street_rect(Cell::new(4, 4), false);
    let middle = |x: i32| {
        (ground.at(down.position + Cell::new(x, 4))
            + ground.at(down.position + Cell::new(x + 1, 4)))
            * 0.5
    };
    let left = middle(0);
    let street = FarSidewalk::new(ground.now(), left, Vec2::DOWN);
    assert_eq!(street.way_across(), Cell::RIGHT);
    let right = middle(down.size.x - 2);
    let street = FarSidewalk::new(ground.now(), right, Vec2::DOWN);
    assert_eq!(street.way_across(), Cell::LEFT);
}

#[test]
fn walking_her_street_over_a_side_street_is_her_side_and_the_road_of_her_own_is_crossing() {
    let ground = Ground::new();
    let street = street(&ground);
    let box_at = ground.lattice.box_rect(Cell::new(5, 4));
    let through = ground.at(Cell::new(box_at.position.x + 3, ground.tile(0, 0, 0).y));
    assert_eq!(
        her_place(&street, ground.now(), &frame(1, through, Vec2::RIGHT)),
        HerPlace::OnHerSide
    );
    let off = FarSidewalk::new(
        ground.now(),
        ground.at(ground.lattice.block_rect(Cell::new(4, 4)).position),
        Vec2::RIGHT,
    );
    assert_eq!(
        her_place(&off, ground.now(), &frame(1, ground.walk(1, 6), Vec2::DOWN)),
        HerPlace::OnHerSide,
        "no far side"
    );
}

#[test]
fn the_lanes_lie_where_each_streets_own_tiles_do() {
    // The game's streets have tiles of their own width, and a street up the screen a road of three tiles to the
    // other's two. From the middle of her two lanes: her lanes either side, the far sidewalk's two lanes, and
    // the far sidewalk's two edges.
    let cases = [
        (true, 20.0, 188.0, 228.0, 168.0, 248.0),
        (false, 18.0, 150.0, 186.0, 132.0, 204.0),
    ];
    for (runs_up, lane, nearer, farther, near, far) in cases {
        let ground = Ground::new();
        let lattice = &ground.lattice;
        let rect = lattice.street_rect(JUNCTION, !runs_up);
        let band = lattice.sidewalk_bands(rect, !runs_up)[0];
        let along = if runs_up {
            Cell::new(0, 3)
        } else {
            Cell::new(3, 0)
        };
        let beside = if runs_up { Cell::RIGHT } else { Cell::DOWN };
        let her =
            (ground.at(band.position + along) + ground.at(band.position + along + beside)) * 0.5;
        let direction = if runs_up { Vec2::DOWN } else { Vec2::RIGHT };
        let across = beside.to_vec2();
        let street = FarSidewalk::new(ground.now(), her, direction);
        let out = |point: Vec2| (point - her).dot(across);
        assert_eq!(out(street.farthest_lane_abreast_of(her - across)), lane);
        assert_eq!(out(street.farthest_lane_abreast_of(her + across)), -lane);
        assert_eq!(street.room_beside(Rect::at(her, Vec2::ZERO)), lane * 2.0);
        let far_lane = |from: Vec2| out(street.farthest_far_lane_from(from).expect("a far side"));
        assert_eq!(far_lane(her), farther);
        assert_eq!(far_lane(her + across * 400.0), nearer);
        for (at, is_across) in [
            (near - 1.0, false),
            (near + 1.0, true),
            (far - 1.0, true),
            (far + 1.0, false),
        ] {
            assert_eq!(street.stands_across(her + across * at), is_across, "{at}");
        }
    }
}
