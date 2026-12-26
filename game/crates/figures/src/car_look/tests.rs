//! The crowd's cars: the view of each way, wheels that roll on the road under a body that bobs, a taxi's own pictures,
//! the shadow and the caret. Carried from `tests/test_car_views.gd`.

use super::*;
use base::{Color, Rect};
use paint::{FakePictures, Layer, Overhangs, Shape};
use ports::{BurstLeft, CarId, Caret, CrowdId, StandsNow};

fn table() -> FakePictures {
    let none = FakePictures::default();
    let mut finder = Finder::new(&none);
    CarLook::new(&mut finder);
    let size = Vec2::new(100.0, 57.0);
    FakePictures(
        finder
            .missing()
            .into_iter()
            .map(|name| (name, size))
            .collect(),
    )
}

/// A car at (400, 300) heading east at full pace, in its first paint.
fn car() -> CrowdSeen {
    let at = Vec2::new(400.0, 300.0);
    CrowdSeen {
        id: CrowdId::Car(CarId(0)),
        place: at,
        place_before: at,
        heading: Vec2::RIGHT,
        velocity: Vec2::new(150.0, 0.0),
        way: 0,
        is_shown: true,
        dress: dress(false),
        coat: Color::new(0.3, 0.4, 0.5),
        travelled: 0.0,
        covered_last_step: 0.0,
        is_standing: false,
        stands: StandsNow::default(),
        burst: BurstLeft::default(),
        caret: None,
    }
}

fn dress(taxi: bool) -> i64 {
    (0..)
        .map(|roll| roll << 20)
        .find(|&roll| is_taxi(roll) == taxi)
        .expect("a roll of each")
}

struct Rig {
    pictures: FakePictures,
    look: CarLook,
}

impl Rig {
    fn new() -> Self {
        let pictures = table();
        let mut finder = Finder::new(&pictures);
        let look = CarLook::new(&mut finder);
        assert!(finder.missing().is_empty());
        Self { pictures, look }
    }

    fn list(&self, seen: &CrowdSeen, between: f64, over: &Overhangs) -> DrawList {
        let mut list = DrawList::default();
        list.lie_under(over);
        self.look
            .draw(seen, seen.place, between, &self.pictures, &mut list);
        list
    }

    /// Shadow, body, trim and wheels, each by name, ground, tint and whether it is mirrored.
    fn pictures(&self, seen: &CrowdSeen) -> Vec<(String, Rect, Color, bool)> {
        self.list(seen, 1.0, &Overhangs::default())
            .drawn()
            .iter()
            .filter_map(|drawn| match drawn.what {
                Shape::Picture { picture, on, turn } => Some((
                    self.pictures.name(picture).to_owned(),
                    on,
                    drawn.tint,
                    turn.is_mirrored,
                )),
                _ => None,
            })
            .collect()
    }

    fn names(&self, seen: &CrowdSeen) -> Vec<String> {
        self.pictures(seen)[1..]
            .iter()
            .map(|picture| picture.0.clone())
            .collect()
    }

    /// The corners of each caret, its fill alone.
    fn carets(&self, seen: &CrowdSeen, between: f64) -> Vec<(Vec<Vec2>, Color, Layer)> {
        self.list(seen, between, &Overhangs::default())
            .drawn()
            .iter()
            .filter_map(|drawn| match &drawn.what {
                Shape::Outline(points) => Some((points.clone(), drawn.tint, drawn.layer)),
                _ => None,
            })
            .collect()
    }
}

#[test]
fn each_way_draws_its_view_with_the_west_mirrored() {
    let rig = Rig::new();
    let mut seen = car();
    for (way, view) in VIEW_BY_WAY.iter().enumerate() {
        seen.way = way as u8;
        let drawn = rig.pictures(&seen);
        assert_eq!(drawn[1].0, format!("illustrated/crowd-car/car_{view}_body"));
        assert_eq!(drawn[2].0, format!("illustrated/crowd-car/car_{view}_trim"));
        assert_eq!(
            drawn[3].0,
            format!("illustrated/crowd-car/car_{view}_wheels")
        );
        for layer in &drawn[1..] {
            assert_eq!(layer.3, (3..=5).contains(&way), "way {way}");
        }
    }
}

#[test]
fn only_the_body_takes_the_paint() {
    let rig = Rig::new();
    let seen = car();
    let tints: Vec<Color> = rig.pictures(&seen)[1..].iter().map(|one| one.2).collect();
    assert_eq!(tints, [seen.coat, Color::WHITE, Color::WHITE]);
}

#[test]
fn a_taxi_draws_its_own_body_and_trim_on_the_crowds_wheels_and_about_one_in_ten_is_one() {
    let rig = Rig::new();
    let mut seen = car();
    seen.dress = dress(true);
    assert_eq!(
        rig.names(&seen),
        [
            "illustrated/crowd-taxi/taxi_side_body",
            "illustrated/crowd-taxi/taxi_side_trim",
            "illustrated/crowd-car/car_side_wheels"
        ]
    );
    // A congruential generator's states: the low bits repeat, so the share is read off states of one row.
    let mut row = base::Random::new(4242);
    let taxis = (0..4000)
        .filter(|_| {
            row.randi();
            is_taxi(row.state())
        })
        .count();
    assert!((370..430).contains(&taxis), "{taxis}");
}

#[test]
fn the_wheels_roll_to_the_next_picture_with_every_step_of_road_and_none_from_an_end() {
    let rig = Rig::new();
    let mut seen = car();
    let mut shown = Vec::new();
    for px in 0..160 {
        seen.travelled = f64::from(px);
        let name = rig.names(&seen)[2].clone();
        if shown.last() != Some(&name) {
            shown.push(name);
        }
    }
    let base = "illustrated/crowd-car/car_side_wheels";
    let one = [base.to_owned(), format!("{base}_1"), format!("{base}_2")];
    let expected: Vec<String> = one.iter().cycle().take(20).cloned().collect();
    assert_eq!(shown, expected);
    for way in [2, 6] {
        seen.way = way;
        seen.travelled = 13.0;
        assert!(rig.names(&seen)[2].ends_with("_wheels"), "way {way}");
    }
}

#[test]
fn a_driving_cars_body_bobs_by_the_ground_covered_over_wheels_that_stay_on_the_road() {
    let rig = Rig::new();
    let mut seen = car();
    let top = |seen: &CrowdSeen| {
        let drawn = rig.pictures(seen);
        (drawn[1].1.position.y(), drawn[3].1.position.y())
    };
    let (still, road) = top(&seen);
    let mut highest = 0.0_f64;
    for px in 0..200 {
        seen.travelled = f64::from(px);
        let (body, wheels) = top(&seen);
        assert_eq!(wheels, road);
        assert!(body <= still + 0.001 && body >= still - 1.001, "{px}");
        highest = highest.max(still - body);
    }
    assert!(highest > 0.99, "{highest}");
    // Stopped at the top of a rise it sits on its wheels.
    seen.travelled = 32.0;
    seen.velocity = Vec2::ZERO;
    assert_eq!(top(&seen).0, still);
}

#[test]
fn the_road_covered_counts_the_same_in_all_as_started_over() {
    let rig = Rig::new();
    let mut seen = car();
    seen.travelled = 41.0;
    let near = rig.pictures(&seen);
    seen.travelled = 41.0 + 9.0 * rolling_wheels::CYCLE;
    assert_eq!(rig.pictures(&seen), near);
}

#[test]
fn the_ground_line_stays_by_the_southernmost_of_the_cars_ground_and_does_not_jump_as_it_turns() {
    let footprint = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    let mut last = ground_line(&footprint, Vec2::RIGHT);
    for tenth in 0..=3600 {
        let angle = f64::from(tenth).to_radians_by_hand();
        let heading = Vec2::from_angle(angle);
        let line = ground_line(&footprint, heading);
        let south = footprint.southern_reach(heading);
        assert!(
            line <= south && line > south - 16.0,
            "{tenth}: {line} of {south}"
        );
        assert!((line - last).abs() < 0.05, "{tenth}");
        last = line;
    }
}

/// Tenths of a degree as radians.
trait Tenths {
    fn to_radians_by_hand(self) -> f64;
}

impl Tenths for f64 {
    fn to_radians_by_hand(self) -> f64 {
        floats::deg_to_rad(self / 10.0)
    }
}

#[test]
fn the_picture_stands_its_empty_margin_below_the_ground_line_and_the_shadow_under_it() {
    let rig = Rig::new();
    let mut seen = car();
    seen.velocity = Vec2::ZERO;
    for way in 0..8_u8 {
        seen.way = way;
        seen.heading = base::eight_direction::way(i64::from(way));
        let line = ground_line(&rig.look.footprint, seen.heading);
        let drawn = rig.pictures(&seen);
        let bottom = drawn[1].1.end().y() - seen.place.y();
        assert!((bottom - line - CANVAS_BOTTOM_MARGIN[usize::from(way)]).abs() < 0.001);
        // Every way casts a shadow of its own, never a mirrored one, its registered point on the ground line.
        let (name, on, _, is_mirrored) = drawn[0].clone();
        let word = SHADOW_WAYS[usize::from(way)];
        assert_eq!(name, format!("illustrated/long-shadows/car_{word}"));
        assert!(!is_mirrored);
        let held = on.position + GROUND_LINE_ON_THE_SHADOW - seen.place;
        assert!(
            held.x().abs() < 0.001 && (held.y() - line).abs() < 0.001,
            "{held:?}"
        );
    }
}

#[test]
fn a_car_whose_way_reaches_her_wears_two_red_carets_and_a_costly_one_one_amber_caret_over_its_roof()
{
    let rig = Rig::new();
    let mut seen = car();
    assert!(rig.carets(&seen, 1.0).is_empty());
    seen.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let one = rig.carets(&seen, 1.0);
    assert_eq!(one.len(), 1);
    assert_eq!(one[0].1, palette::MARK_COSTLY);
    // At rest the mark is at its full width, its tip 24 px over how high the car is seen and half of how far south
    // its ground reaches, and its point half a width under the tip.
    let tip = one[0].0[2].y() - 0.5 * MARK_WIDTH;
    let roof = rig.look.footprint.high_as_seen();
    let south = rig.look.footprint.southern_reach(seen.heading);
    let expected = seen.place.y() - (roof + 0.5 * south + 24.0);
    assert!((tip - expected).abs() < 0.001, "{tip} for {expected}");
    seen.caret = Some(Caret {
        is_lethal: true,
        is_hollow: false,
        strength: 1.0,
    });
    let two = rig.carets(&seen, 1.0);
    assert_eq!(two.len(), 2);
    assert!(two.iter().all(|caret| caret.1 == palette::MARK_LETHAL));
}

#[test]
fn the_caret_swells_with_a_burst_and_shrinks_evenly_between_two_steps() {
    let rig = Rig::new();
    let mut seen = car();
    seen.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let wide = |seen: &CrowdSeen, between| {
        let points = rig.carets(seen, between)[0].0.clone();
        (points[1].x() - points[0].x()) / 2.0
    };
    assert!((wide(&seen, 1.0) - MARK_WIDTH).abs() < 0.001);
    seen.burst = BurstLeft {
        left: 0.5,
        lasts: 1.0,
    };
    assert!(wide(&seen, 0.0) < MARK_WIDTH);
    assert!(wide(&seen, 1.0) < wide(&seen, 0.0));
    let at_the_step = MARK_WIDTH * (0.55 + 0.45 * ports::startle_left(0.5 - 1.0 / 30.0, 1.0));
    assert!((wide(&seen, 1.0) - at_the_step).abs() < 0.001);
}

#[test]
fn a_car_still_whole_in_the_dark_of_a_tunnel_has_no_caret() {
    let rig = Rig::new();
    let mut seen = car();
    seen.caret = Some(Caret {
        is_lethal: true,
        is_hollow: false,
        strength: 1.0,
    });
    let dark_to = |south: f64| {
        let area = Rect::new(0.0, 0.0, 1000.0, south);
        Overhangs {
            areas: vec![(area, area)],
        }
    };
    let outlines = |over: &Overhangs| {
        rig.list(&seen, 1.0, over)
            .drawn()
            .iter()
            .filter(|drawn| matches!(drawn.what, Shape::Outline(_)))
            .count()
    };
    // Its southmost ground is some 15 px below its middle.
    assert_eq!(outlines(&dark_to(seen.place.y() + 30.0)), 0);
    assert_eq!(outlines(&dark_to(seen.place.y() + 10.0)), 2);
}

#[test]
fn the_ground_line_is_the_tires_foot_of_each_view_the_render_shows() {
    let footprint = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    // Across the screen, up it, and halfway between on the ground, where the slanted view is rendered from.
    assert!((ground_line(&footprint, Vec2::RIGHT) - 13.93).abs() < 1e-9);
    assert!((ground_line(&footprint, Vec2::UP) - 22.54).abs() < 1e-9);
    let halfway = (1..900)
        .map(|tenth| Vec2::from_angle(f64::from(tenth).to_radians_by_hand()))
        .min_by(|&one, &other| {
            let off = |heading| (footprint.heading_up(heading) - 0.5).abs();
            off(one).total_cmp(&off(other))
        })
        .expect("a heading");
    let line = ground_line(&footprint, halfway);
    assert!((line - 22.67).abs() < 0.02, "{line}");
}

#[test]
fn each_way_has_its_view_and_its_empty_rows_and_its_shadow_is_registered_at_one_point() {
    let rig = Rig::new();
    let mut seen = car();
    seen.velocity = Vec2::ZERO;
    let views = [
        ("side", 0.0),
        ("front_diagonal", 2.0),
        ("front", 2.0),
        ("front_diagonal", 2.0),
        ("side", 0.0),
        ("back_diagonal", 2.0),
        ("back", 2.0),
        ("back_diagonal", 2.0),
    ];
    for (way, (view, margin)) in views.into_iter().enumerate() {
        seen.way = way as u8;
        seen.heading = base::eight_direction::way(way as i64);
        let line = ground_line(&rig.look.footprint, seen.heading);
        let drawn = rig.pictures(&seen);
        assert_eq!(drawn[1].0, format!("illustrated/crowd-car/car_{view}_body"));
        let bottom = drawn[1].1.end().y() - seen.place.y();
        assert!((bottom - line - margin).abs() < 0.001, "way {way}");
        let corner = drawn[0].1.position - seen.place;
        assert!((corner.x() + 53.0).abs() < 0.001, "way {way}");
        assert!((corner.y() - (line - 48.0)).abs() < 0.001, "way {way}");
    }
}

#[test]
fn slower_than_a_turn_the_body_rises_less() {
    let rig = Rig::new();
    let mut seen = car();
    let highest = |seen: &mut CrowdSeen, speed: f64| {
        seen.velocity = Vec2::new(speed, 0.0);
        let tops: Vec<f64> = (0..200)
            .map(|px| {
                seen.travelled = f64::from(px);
                rig.pictures(seen)[1].1.position.y()
            })
            .collect();
        let least = tops.iter().copied().fold(f64::INFINITY, f64::min);
        tops.iter().copied().fold(0.0, f64::max) - least
    };
    let at_a_turn = highest(&mut seen, tuning::CAR_TURN_SPEED);
    let at_half = highest(&mut seen, tuning::CAR_TURN_SPEED * 0.5);
    assert!(at_a_turn > 0.99, "{at_a_turn}");
    assert!((at_half - at_a_turn * 0.5).abs() < 0.01, "{at_half}");
}

#[test]
fn whether_a_car_is_a_taxi_is_read_off_its_roll_mixed_and_not_as_it_stands() {
    // Rolls whose high bits are all tens: read as they stand, every one of them would be a taxi.
    let taxis = (0..4000).filter(|tens| is_taxi((tens * 10) << 16)).count();
    assert!((300..500).contains(&taxis), "{taxis}");
}

#[test]
fn the_whole_car_and_its_caret_sort_at_where_it_stands() {
    let rig = Rig::new();
    let mut seen = car();
    seen.caret = Some(Caret {
        is_lethal: true,
        is_hollow: false,
        strength: 1.0,
    });
    for drawn in rig.list(&seen, 1.0, &Overhangs::default()).drawn() {
        assert_eq!(drawn.feet, seen.place.y(), "{drawn:?}");
    }
}

#[test]
fn a_hollow_caret_is_a_band_round_a_pale_middle() {
    let rig = Rig::new();
    let mut seen = car();
    let tints = |seen: &CrowdSeen| {
        rig.carets(seen, 1.0)
            .into_iter()
            .map(|caret| caret.1)
            .collect::<Vec<_>>()
    };
    seen.caret = Some(Caret {
        is_lethal: false,
        is_hollow: true,
        strength: 1.0,
    });
    assert_eq!(
        tints(&seen),
        [palette::MARK_COSTLY, palette::MARK_HOLLOW_MIDDLE]
    );
}

#[test]
fn what_comes_out_of_the_dark_first_is_the_southmost_of_the_car_however_it_heads() {
    let rig = Rig::new();
    let mut seen = car();
    seen.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    for heading in [Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::DOWN] {
        seen.heading = heading;
        let south = seen.place.y() + rig.look.footprint.southern_reach(heading);
        let shown = |dark_to: f64| {
            let area = Rect::new(0.0, 0.0, 1000.0, dark_to);
            let over = Overhangs {
                areas: vec![(area, area)],
            };
            rig.list(&seen, 1.0, &over)
                .drawn()
                .iter()
                .any(|drawn| matches!(drawn.what, Shape::Outline(_)))
        };
        assert!(!shown(south + 1.0), "{heading:?}");
        assert!(shown(south - 1.0), "{heading:?}");
    }
}

#[test]
fn a_taxis_body_is_yellow_whatever_paint_it_rolled() {
    let rig = Rig::new();
    let mut seen = car();
    seen.dress = dress(true);
    let tints: Vec<Color> = rig.pictures(&seen)[1..].iter().map(|one| one.2).collect();
    assert_eq!(tints, [palette::TAXI_PAINT, Color::WHITE, Color::WHITE]);
}
