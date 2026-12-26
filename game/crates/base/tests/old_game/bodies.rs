//! The questions of `game/recordings/base/bodies.gd`, put to `base` in the same order.

use crate::asking::{Answers, Asking, Inputs};
use base::{
    BlockPurpose, CitySizes, Color, GroundShape, HerGround, MarbleBag, OrderedMap, Rect,
    StreetLattice, TileGrid, TileType, Vec2, VehicleFootprint, VehicleTouch, marble_bag,
    seeded_order,
};
use base::{
    compass, crowd_numbers, her_numbers, offscreen, palette, pursuit, run_trace, scenery_regions,
    screen, sixteen_direction, tuning,
};

const VEHICLES: [&str; 21] = [
    "crowd_car",
    "unmarked_van",
    "army_truck",
    "riot_van",
    "delivery_van",
    "boxy_truck",
    "mail_truck",
    "moving_van",
    "ice_cream_truck",
    "repair_van",
    "repair_van_cable",
    "repair_van_power",
    "repair_van_cones",
    "backing_truck",
    "fire_truck",
    "police_car",
    "burnt_out_car_shut",
    "burnt_out_car_hood",
    "burnt_out_car_trunk",
    "burnt_out_car_rusted",
    "events_vehicle_turning",
];

pub fn ask_all(a: &mut Asking) {
    a.ask("derived values", derived);
    a.ask("fair warnings", warnings);
    a.ask("fair pursuits", pursuits);
    a.ask("vehicles", vehicles);
    a.ask("vehicles' headings", headed);
    a.ask_by_angles("vehicles and her", 1, there);
    a.ask_by_angles("vehicles and her walking", 1, walking);
    a.ask("her ground", her_ground);
    a.ask("her seconds", her_seconds);
    a.ask("her numbers", her_numbers_asked);
    a.ask("the crowd's numbers", crowd);
    a.ask("colors", colors);
    a.ask("the screen", screen_asked);
    a.ask("the screen turned", turned);
    a.ask("off screen", off_screen);
    a.ask("the trace's words", trace);
    a.ask("ways and squares", ways);
    a.ask("the bag", bag);
    a.ask("kinds in proportion, and the order drawn", proportion);
}

fn span(i: &mut Inputs, least: f64, most: f64) -> f64 {
    match i.whole(0, 11) {
        0 => least,
        1 => most,
        2 => 0.0,
        _ => i.between(least, most),
    }
}

fn heading(i: &mut Inputs) -> Vec2 {
    let ways = [
        Vec2::new(1.0, 0.0),
        Vec2::new(0.0, 1.0),
        Vec2::new(-1.0, 0.0),
        Vec2::new(0.0, -1.0),
        Vec2::new(1.0, 1.0),
        Vec2::ZERO,
        Vec2::new(-1.0, 1.0),
    ];
    let way = i.whole(0, 11);
    if way < 7 {
        return ways[way as usize];
    }
    let x = i.between(-1.0, 1.0);
    let heading = Vec2::new(x, i.between(-1.0, 1.0));
    if way < 10 {
        heading.normalized()
    } else {
        heading * 3.0
    }
}

fn going(i: &mut Inputs, most: f64) -> Vec2 {
    let way = heading(i);
    way * span(i, 0.0, most)
}

fn finite_place(i: &mut Inputs) -> Vec2 {
    let x = i.finite();
    Vec2::new(x, i.finite())
}

fn near(i: &mut Inputs, at: Vec2, by: f64) -> Vec2 {
    let x = i.between(-by, by);
    at + Vec2::new(x, i.between(-by, by))
}

fn spot(i: &mut Inputs) -> Vec2 {
    let x = i.between(0.0, 6000.0);
    Vec2::new(x, i.between(0.0, 6000.0))
}

fn her(i: &mut Inputs, at: Vec2) -> HerGround {
    let middle = near(i, at, 220.0);
    if i.whole(0, 3) == 0 {
        return HerGround::new(middle);
    }
    let way = heading(i);
    let out = span(i, 0.0, 30.0);
    let radius = if i.yes() { 8.0 } else { span(i, 0.0, 30.0) };
    HerGround::with_stroller(middle, middle + way * out, radius)
}

fn vehicle(i: &mut Inputs) -> VehicleFootprint {
    if i.whole(0, 7) == 0 {
        let (long, wide) = (i.between(0.0, 90.0), i.between(0.0, 40.0));
        let shape = if i.yes() {
            GroundShape::segment(long, wide)
        } else {
            GroundShape::rect(Vec2::new(long, wide))
        };
        return VehicleFootprint::drawn_at(&shape);
    }
    VehicleFootprint::of(i.one_of(&VEHICLES))
}

fn shape_told(o: &mut Answers, shape: &GroundShape) {
    o.yes(shape.is_rect());
    o.yes(shape.is_segment());
    o.number(shape.spine_half_length());
    o.number(shape.rounding_radius());
    o.place(shape.rect_half_extents());
    o.number(shape.reach());
}

fn derived(i: &mut Inputs, o: &mut Answers) {
    let (walks, steered) = (going(i, 240.0), going(i, 240.0));
    o.number(tuning::quickness(walks, steered));
    let blocks = i.whole(-3, 40);
    o.number(tuning::sleepiness_calm_multiplier(blocks));
    o.number(tuning::sleepiness_gain_calm(blocks as f64));
    let zone = tuning::CALM_ZONE_BLOCKS * tuning::CALM_ZONE_BLOCKS;
    o.number(tuning::sleepiness_gain_calm(zone as f64));
    let day = i.whole(-5, 30);
    o.whole(tuning::closures_for_day(day));
    o.whole(tuning::act_for_day(day));
    o.number(tuning::day_length(day));
    o.number(tuning::degradation_for(day));
    let act = i.whole(-3, 9);
    o.cell(tuning::act_days(act));
    o.whole(tuning::crowd_pedestrians(act));
    o.whole(tuning::crowd_cars(act));
    o.whole(tuning::longest_act_days());
    o.whole(tuning::calm_areas_needed());
    o.number(tuning::pursuit_speed_floor());
    o.number(tuning::pursuit_speed_ceiling());
    let (apart, inside) = (span(i, 0.0, 3000.0), span(i, 0.0, 600.0));
    o.number(tuning::signal_travel_seconds(apart));
    o.number(tuning::signal_cycle_seconds(apart));
    o.number(tuning::signal_main_green_seconds(apart, inside));
    o.number(tuning::signal_amber_seconds(inside));
    let road = span(i, 0.0, 600.0);
    o.number(tuning::car_horn_time(road));
    o.number(tuning::required_horn_time(road));
    o.number(tuning::car_horn_watch(road));
}

fn warnings(i: &mut Inputs, o: &mut Answers) {
    let (inner, outer) = (span(i, 0.0, 200.0), span(i, 0.0, 700.0));
    let hard = i.yes();
    let speed = span(i, 0.0, 300.0);
    let required = tuning::required_telegraph_time(inner, outer, hard, speed);
    o.number(required);
    o.number(tuning::required_telegraph_time(inner, outer, hard, 0.0));
    let warning = if i.yes() {
        required + i.between(-0.002, 0.001)
    } else {
        span(i, 0.0, 6.0)
    };
    let said = tuning::unfair_warning_for("row", warning, inner, outer, hard, speed);
    o.yes(said.is_none());
    o.text(&said.unwrap_or_default());
    let minimum = span(i, 0.0, 3.0);
    let warning = if i.yes() {
        minimum + i.between(-0.002, 0.001)
    } else {
        span(i, 0.0, 4.0)
    };
    let said = tuning::unfair_warning_before_it_is_there("row", warning, minimum);
    o.yes(said.is_none());
    o.text(&said.unwrap_or_default());
}

fn pursuits(i: &mut Inputs, o: &mut Answers) {
    let speed = if i.whole(0, 4) != 0 {
        span(i, 134.0, 217.0)
    } else if i.yes() {
        144.2
    } else {
        206.8
    };
    let chase_time = if i.whole(0, 5) != 0 {
        span(i, 3.0, 64.0)
    } else {
        span(i, -1.0, 0.5)
    };
    let inner = if i.whole(0, 9) != 0 {
        span(i, 0.0, 80.0)
    } else {
        span(i, 0.0, 3000.0)
    };
    let telegraph = if i.whole(0, 3) != 0 {
        span(i, 0.8, 4.0)
    } else {
        span(i, 0.0, 2.0)
    };
    let notice_within = if i.yes() { 0.0 } else { span(i, 0.0, 600.0) };
    let outer = if i.whole(0, 3) == 0 {
        0.0
    } else {
        span(i, 0.0, 600.0)
    };
    let standoff_from = if i.yes() { 0.0 } else { span(i, -10.0, 90.0) };
    let arrives_chasing = i.whole(0, 3) == 0;
    let sets_off_beside_her = i.whole(0, 3) == 0;
    let least_gap = if i.yes() { 0.0 } else { span(i, 100.0, 400.0) };
    let said = tuning::unfair_in_pursuit(&tuning::Chase {
        id: "man",
        speed,
        chase_time,
        inner,
        telegraph,
        notice_within,
        outer,
        standoff_from,
        arrives_chasing,
        sets_off_beside_her,
        least_gap,
    });
    o.yes(said.is_empty());
    o.text(&said.concat());
    o.number(pursuit::standoff(speed, inner));
    o.number(pursuit::least_gap_beside_her(standoff_from));
    o.yes(pursuit::leaves_her_room_to_answer(least_gap, standoff_from));
    o.yes(pursuit::lasts_until_she_can_run(telegraph));
    o.number(pursuit::time_to_run_from_a_walk());
}

fn vehicles(i: &mut Inputs, o: &mut Answers) {
    let vehicle = vehicle(i);
    let vertical = i.yes();
    o.place(vehicle.on_the_ground());
    o.number(vehicle.high());
    o.number(vehicle.high_as_seen());
    o.place(VehicleFootprint::seen_from_the_side(i.one_of(&VEHICLES)));
    for value in [
        vehicle.rounding(),
        vehicle.half_length(vertical),
        vehicle.half_width(vertical),
        vehicle.reach(),
        vehicle.least_gap(vertical),
        vehicle.stop_line_setback(vertical),
    ] {
        o.number(value);
    }
    shape_told(o, &vehicle.shape(vertical));
    let speed = if i.yes() {
        span(i, -2.0, 2.0)
    } else {
        1.0 + i.between(-0.000001, 0.000001)
    };
    o.yes(VehicleTouch::moves(speed));
    o.number(VehicleTouch::new(&vehicle).reach());
}

fn headed(i: &mut Inputs, o: &mut Answers) {
    let vehicle = vehicle(i);
    let way = heading(i);
    let at = spot(i);
    let here = near(i, at, 140.0);
    o.number(vehicle.heading_up(way));
    o.place(vehicle.half_extents(way));
    o.place(vehicle.core_extents(way));
    o.number(vehicle.southern_reach(way));
    shape_told(o, &vehicle.shape_along(way));
    let x = i.between(-1.0, 1.0);
    o.place(vehicle.place_in_it(way, Vec2::new(x, i.between(-1.0, 1.0))));
    o.number(vehicle.distance_to(at, way, here));
    let widths = span(i, 0.0, 3.0);
    o.yes(vehicle.front_covers(at, way, here, widths));
    o.yes(vehicle.front_comes_over(at, way, here, span(i, 0.0, 200.0)));
}

fn there(i: &mut Inputs, o: &mut Answers) {
    let vehicle = vehicle(i);
    let way = heading(i);
    let at = spot(i);
    let her = her(i, at);
    let touch = VehicleTouch::new(&vehicle);
    let there = touch.there(at, way);
    o.place(there.half_extents());
    o.number(there.gap(&her));
    o.whole(there.side_touched(&her, her.middle(), her.stroller()) as i64);
    let walks = going(i, 240.0);
    o.yes(there.stays_clear_of_its_band(&her, walks));
    o.number(there.straight_on_until(&her, her.middle(), her.stroller()));
    let on = if i.yes() { 0.0 } else { span(i, -50.0, 300.0) };
    o.yes(there.is_past(&her, on));
    o.number(there.clear_beside(&her));
    let (way_on, within) = (span(i, 0.0, 300.0), span(i, 0.0, 60.0));
    o.yes(there.is_out_of_reach(&her, way_on, within));
    o.number(touch.gap_in_a_turn(at, way, &her));
    o.yes(touch.is_out_of_reach(at, &her, way_on, within));
    let from = near(i, at, 300.0);
    let x = span(i, 0.0, 400.0);
    let ground = Rect::at(from, Vec2::new(x, span(i, 0.0, 400.0)));
    o.place(there.over(ground, span(i, 0.0, 600.0)));
}

fn walking(i: &mut Inputs, o: &mut Answers) {
    let vehicle = vehicle(i);
    let way = heading(i);
    let at = spot(i);
    let her = her(i, at);
    let there = VehicleTouch::new(&vehicle).there(at, way);
    let walks = going(i, 240.0);
    o.places(&there.where_she_walks(&her, walks));
    let on = if i.yes() { 0.0 } else { span(i, -50.0, 300.0) };
    o.number(there.seconds_until_touched(&her, walks, on));
    o.number(there.seconds_until_in_front(&her, walks, on));
}

fn her_ground(i: &mut Inputs, o: &mut Answers) {
    let at = spot(i);
    let her = her(i, at);
    let circles = her.circles();
    o.whole(circles.len() as i64);
    for circle in circles {
        o.place(circle.middle);
        o.place(Vec2::new(circle.radius(), 0.0));
    }
    o.place(her.middle());
    o.yes(her.has_stroller());
    o.place(her.stroller());
    o.number(her.stroller_radius());
    o.number(her.reach());
    let of = near(i, at, 300.0);
    let px = span(i, 0.0, 200.0);
    o.yes(her.is_within(px, of, span(i, 0.0, 60.0)));
    let turned = her.turned_every_way();
    o.place(turned.stroller());
    o.number(turned.stroller_radius());
    o.number(turned.reach());
    let moved = her.moved_to(of);
    o.place(moved.middle());
    o.place(moved.stroller());
    o.number(moved.reach());
}

fn her_seconds(i: &mut Inputs, o: &mut Answers) {
    let at = spot(i);
    let her = her(i, at);
    let way = span(i, -20.0, 300.0);
    let toward = heading(i).normalized();
    let walks = going(i, 260.0);
    o.number(her.seconds_to_reach(way, toward, walks));
    o.number(her.seconds_to_reach(way, toward, Vec2::ZERO));
}

fn her_numbers_asked(i: &mut Inputs, o: &mut Answers) {
    let way = heading(i);
    let up = span(i, -50.0, 200.0);
    o.place(her_numbers::lead_for(way, up));
    o.place(her_numbers::lead_for(way, tuning::CAMERA_LOOK_AHEAD_UP));
    o.place(her_numbers::longest_lead_for(way));
    o.place(her_numbers::furthest_for(way));
    let distance = span(i, 0.0, 900.0);
    o.number(her_numbers::share_at(distance, span(i, -10.0, 800.0)));
}

fn crowd(i: &mut Inputs, o: &mut Answers) {
    let lattice = StreetLattice::new(&sizes(i), None);
    let vertical = i.yes();
    let crossing = lattice.streets(vertical);
    let along = span(i, -200.0, 8000.0);
    let direction = if i.yes() { 1.0 } else { -1.0 };
    let index = i.whole(-1, 12);
    o.whole(crowd_numbers::box_index(crossing, along, direction));
    o.number(crowd_numbers::box_near_edge(crossing, index, direction));
    let nose = span(i, 0.0, 60.0);
    o.number(crowd_numbers::distance_to_box(
        crossing, along, direction, nose,
    ));
    let corridor = i.whole(-1, 12);
    o.cell(crowd_numbers::junction_at(index, corridor, vertical));
    let distance = span(i, -50.0, 500.0);
    o.number(crowd_numbers::stop_line(distance, span(i, 0.0, 30.0)));
    o.number(crowd_numbers::braking_distance(span(i, 0.0, 200.0)));
    let far = span(i, 0.0, 300.0);
    let gap = if i.whole(0, 5) == 0 {
        f64::INFINITY
    } else {
        span(i, 0.0, 500.0)
    };
    let pace = span(i, 0.0, 200.0);
    o.yes(crowd_numbers::has_room_past_a_box(vertical, far, gap, pace));
    o.yes(crowd_numbers::has_room_past_a_box(vertical, far, gap, 0.0));
    o.yes(crowd_numbers::is_for(&vehicle(i)));
    let x = span(i, -500.0, 500.0);
    o.place(crowd_numbers::world(vertical, x, span(i, -500.0, 500.0)));
    let at = spot(i);
    let way = heading(i);
    let speed = span(i, 0.0, 200.0);
    o.yes(crowd_numbers::hits(at, way, speed, near(i, at, 80.0)));
}

fn sizes(i: &mut Inputs) -> CitySizes {
    let mut asked = OrderedMap::new();
    if i.yes() {
        let tile = i.one_of(&["32x32", "28x48", "48x30", "40x44"]);
        asked.insert("tile".to_owned(), tile.to_owned());
    }
    for way in ["up", "across"] {
        if i.yes() {
            let streets = i.one_of(&["64,64", "72,96", "80,128", "96,208", "64,144"]);
            asked.insert(format!("streets-{way}"), streets.to_owned());
        }
    }
    CitySizes::read(&asked)
}

fn a_color(i: &mut Inputs) -> Color {
    let (r, g, b) = (i.share(), i.share(), i.share());
    Color::with_alpha(r, g, b, i.share())
}

fn colors(i: &mut Inputs, o: &mut Answers) {
    let n = i.whole(-40, 40);
    o.color(palette::act_tint(n));
    o.color(palette::building_roof(n));
    o.color(palette::building_wall(n));
    o.whole(palette::color_of_brick(n));
    o.whole(palette::colors_of_brick());
    o.color(palette::her_wall(n));
    let color = a_color(i);
    o.color(palette::burnt(color));
    o.color(palette::burnt_wall(color));
    let other = a_color(i);
    let share = span(i, -1.0, 2.0);
    o.color(color.lerp(other, share));
    o.color(color.darkened(share));
}

fn screen_asked(i: &mut Inputs, o: &mut Answers) {
    let size = i.place();
    o.yes(screen::wants_rotation(size, i.yes()));
    let drawn = i.rect();
    o.rect(screen::margin_rect(drawn));
    let center = spot(i);
    let radius = span(i, 0.0, 120.0);
    let way = heading(i).normalized();
    let out = if i.yes() {
        radius * 1.05 + i.between(-0.001, 0.001)
    } else {
        span(i, 0.0, 150.0)
    };
    o.yes(screen::contains(center + way * out, center, radius));
}

fn turned(i: &mut Inputs, o: &mut Answers) {
    let position = i.place();
    o.place(screen::to_design_space(position, true));
    o.place(screen::to_design_space(position, false));
    let x = i.between(0.0, 720.0);
    let pressed = Vec2::new(x, i.between(0.0, 1280.0));
    o.place(screen::to_design_space(pressed, true));
}

fn off_screen(i: &mut Inputs, o: &mut Answers) {
    let way = if i.yes() { heading(i) } else { i.place() };
    let speed = span(i, 0.0, 400.0);
    let notice = span(i, 0.0, 3.0);
    o.number(offscreen::boundary(way));
    o.number(offscreen::min_boundary());
    o.number(offscreen::lead(way, speed, notice));
    o.number(offscreen::lead(way, speed, tuning::OFFSCREEN_NOTICE));
    o.number(offscreen::min_lead(speed, notice));
    o.number(offscreen::min_lead(speed, tuning::OFFSCREEN_NOTICE));
}

fn trace(i: &mut Inputs, o: &mut Answers) {
    o.text(&run_trace::tile(i.cell(-300, 300)));
    // Finite, since what a whole number of no number is is the machine's own.
    let mut way = if i.yes() { heading(i) } else { finite_place(i) };
    if i.whole(0, 9) == 0 {
        way *= 0.01;
    }
    o.text(&run_trace::compass(way));
    let purposes = [
        BlockPurpose::Park,
        BlockPurpose::Forest,
        BlockPurpose::QuietSquare,
        BlockPurpose::Courtyard,
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Industrial,
        BlockPurpose::Civic,
        BlockPurpose::Requisitioned,
        BlockPurpose::BoardedUp,
        BlockPurpose::BurntOut,
        BlockPurpose::BigBuilding,
    ];
    o.text(run_trace::purpose(i.one_of(&purposes)));
    let tiles = [
        TileType::Building,
        TileType::Sidewalk,
        TileType::Road,
        TileType::Crossing,
        TileType::Park,
        TileType::Square,
        TileType::Alley,
        TileType::Playground,
        TileType::Home,
        TileType::Forest,
        TileType::QuietSquare,
        TileType::Courtyard,
        TileType::Spoiled,
    ];
    o.text(run_trace::tile_type(i.one_of(&tiles)));
}

fn ways(i: &mut Inputs, o: &mut Answers) {
    let way = if i.yes() { heading(i) } else { i.place() };
    o.text(&compass::heading_name(way));
    let sector = i.whole(0, 15);
    let facing = heading(i);
    o.whole(sixteen_direction::nearest(facing));
    o.whole(sixteen_direction::update(sector, facing));
    let tile = i.cell(-300, 300);
    o.cell(scenery_regions::key_for(tile));
    o.rect(scenery_regions::bounds(i.cell(-20, 40), &TileGrid::even()));
}

fn marble(o: &mut Answers, marble: Option<i64>) {
    o.yes(marble.is_some());
    if let Some(marble) = marble {
        o.whole(marble);
    }
}

fn some(i: &mut Inputs, most: i64) -> Vec<i64> {
    (0..i.whole(0, most)).map(|_| i.whole(0, 9)).collect()
}

fn bag(i: &mut Inputs, o: &mut Answers) {
    let before = some(i, 4);
    let ordinary = some(i, 9);
    let mut bag = MarbleBag::new(&before, &ordinary, i.whole(-1_000_000, 1_000_000));
    for _step in 0..30 {
        match i.whole(0, 5) {
            0 => marble(o, bag.peek()),
            1 | 5 => marble(o, bag.draw()),
            2 => {
                let ensured = some(i, 3);
                bag.rig(&ensured, i.whole(0, 14) as usize);
            }
            3 => bag.skip(i.whole(0, 7)),
            _ => {}
        }
        o.whole(bag.draws_made());
        o.yes(bag.ran_empty());
        o.whole(bag.left() as i64);
        for held in bag.bag_in_front() {
            o.whole(*held);
        }
    }
}

fn proportion(i: &mut Inputs, o: &mut Answers) {
    let mut weights = OrderedMap::new();
    let mut counts = OrderedMap::new();
    for _ in 0..i.whole(0, 6) {
        let kind = i.whole(0, 9);
        let weight = if i.yes() {
            i.between(0.0, 3.0)
        } else {
            i.whole(0, 24) as f64 / 8.0
        };
        weights.insert(kind, weight);
    }
    for _ in 0..i.whole(0, 2) {
        let kind = i.whole(0, 9);
        counts.insert(kind, i.whole(0, 4));
    }
    let per = if i.yes() {
        i.between(0.0, 8.0)
    } else {
        i.whole(0, 8) as f64
    };
    let marbles = marble_bag::in_proportion(&weights, per, &counts);
    o.whole(marbles.len() as i64);
    for held in marbles {
        o.whole(held);
    }
    let known = [
        "a", "b", "ab", "ba", "park", "Park", "Zoë", "zoo", "über", "uber", "", "🍼",
    ];
    let names: Vec<String> = (0..i.whole(0, 12))
        .map(|_| i.one_of(&known).to_owned())
        .collect();
    for place in seeded_order::of(&names) {
        o.whole(place as i64);
    }
}
