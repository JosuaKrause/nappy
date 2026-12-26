//! The questions of `game/recordings/base/grounds.gd`, put to `base` in the same order.

use crate::asking::{Answers, Asking, Inputs};
use base::{
    Cell, CellRect, CitySizes, DrawnStep, FrontGrid, FrontPlaces, GroundRule, GroundShape,
    OrderedMap, Rect, RectBuckets, ShutLanes, StreetId, StreetLattice, StreetSide, Stride,
    TileGrid, Vec2,
};
use base::{eight_direction, field, frontage, polygons, rolling_wheels, wheel_bob};

pub fn ask_all(a: &mut Asking) {
    a.ask("city sizes", |i, o| {
        let sizes = sizes(i, true);
        o.text(&sizes.words());
        o.text(&sizes.refusal());
    });
    a.ask("streets", streets);
    a.ask("a sidewalk", a_sidewalk);
    a.ask_by_angles("shut lanes", shut_lanes);
    a.ask_by_angles("shapes", shapes);
    a.ask_by_angles("shapes' outlines", outlines);
    a.ask("lines and outlines", lines);
    a.ask_by_angles("moving things", moving);
    a.ask("ground rules", ground_rules);
    a.ask("boxes", |i, o| {
        let rects: Vec<Rect> = (0..i.whole(0, 30)).map(|_| i.rect()).collect();
        let area = i.rect().grow(i.between(0.0, 900.0));
        for index in RectBuckets::new(&rects).near(area) {
            o.whole(index as i64);
        }
    });
}

fn sizes(i: &mut Inputs, any: bool) -> CitySizes {
    let mut asked = OrderedMap::new();
    let mut ask = |setting: &str, said: String| asked.insert(setting.to_owned(), said);
    let all = |good: &[&'static str], bad: &[&'static str]| -> Vec<&'static str> {
        let bad = if any { bad } else { &[] };
        good.iter().chain(bad).copied().collect()
    };
    if i.yes() {
        let tiles = all(
            &["32x32", "28x48", "48x30", "40x44"],
            &["31x32", "32", "-32x32", "axb"],
        );
        ask("tile", i.one_of(&tiles).to_owned());
    }
    if i.yes() {
        ask(
            "block",
            format!("{}x13", i.whole(if any { 9 } else { 10 }, 14)),
        );
    }
    for way in ["streets-up", "streets-across"] {
        if i.yes() {
            let streets = all(
                &["64,64", "72,96", "80,128", "96,208", "64,144"],
                &["65,96", "60,96", "64,300", "64,65", "64"],
            );
            ask(way, i.one_of(&streets).to_owned());
        }
    }
    if any && i.yes() {
        ask("house-rows", i.whole(1, 7).to_string());
        ask("archways", i.whole(0, 3).to_string());
        ask("roof-reach", i.whole(-4, 40).to_string());
    }
    CitySizes::read(&asked)
}

fn streets(i: &mut Inputs, o: &mut Answers) {
    let lattice = StreetLattice::new(&sizes(i, false), None);
    let (place, tile, junction) = (i.ground(), i.cell(-30, 280), i.cell(-1, 12));
    let (vertical, corner) = (i.yes(), i.cell(0, 1));
    let (x, y) = (i64::from(tile.x), i64::from(tile.y));
    o.cell(lattice.map_tiles());
    o.cells(lattice.block_rect(junction));
    o.cell(lattice.block_of(tile));
    o.cells(lattice.blocks_rect(CellRect::at(junction, Cell::new(2, 3))));
    o.cells(lattice.box_rect(junction));
    o.place(lattice.box_middle(junction));
    o.cells(lattice.corner_rect(junction, corner));
    o.place(lattice.curb_corner(junction, corner));
    o.cell(lattice.junction_at(tile));
    o.cell(lattice.offsets_at(tile));
    o.number(lattice.road_px_at(tile));
    o.whole(lattice.street_at(vertical, x));
    o.cell(lattice.sidewalk_side_at(tile));
    o.cell(lattice.streets_before(tile));
    let rect = lattice.street_rect(junction, vertical);
    o.cells(rect);
    for band in lattice.sidewalk_bands(rect, vertical) {
        o.cells(band);
    }
    o.cells(lattice.with_the_streets_round(rect));
    o.number(lattice.tightest_turn());
    o.place(lattice.curb_beside(place));
    o.place(lattice.street_middle_beside(place));
    o.whole(lattice.widest_street());
    for value in [
        lattice.widest_street_px(),
        lattice.widest_road_px(),
        lattice.narrowest_sidewalk_px(),
        lattice.widest_sidewalk_px(),
        lattice.nearest_far_lane_px(),
        lattice.longest_period_px(),
    ] {
        o.number(value);
    }
    let street = lattice.streets(vertical);
    let offset = i.whole(0, street.width() - 1);
    for lanes in [
        street.curb_lanes(),
        street.sidewalk_lanes(),
        street.road_lanes(),
    ] {
        for lane in lanes {
            o.whole(*lane);
        }
    }
    let lane = street.lane(offset);
    o.yes(lane.is_some());
    if let Some(lane) = lane {
        o.number(lane.line());
        o.place(lane.band());
        o.number(lane.curb_side());
        o.yes(lane.is_inner());
    }
    o.number(street.far_lane_px());
    o.number(street.frontage_tile_px());
    o.number(street.road_px());
    o.yes(street.is_on_the_sidewalk_of(x, x + offset));
    o.whole(street.block_middle(i64::from(junction.x)));
    o.number(street.middle_px(i64::from(junction.x)));
    o.whole(street.coordinate_at(place.x()));
    o.number(street.into_px(place.x()));
    o.number(street.sidewalk_middle_px(offset));
    o.number(street.px_of(y));
    let grid = lattice.grid();
    o.cell(grid.tile_at(place));
    for value in [
        grid.start_of(tile),
        grid.size_of(tile),
        grid.middle_of(tile),
    ] {
        o.place(value);
    }
    o.number(grid.span_from(place, vertical, offset));
    o.rect(grid.rect_of(CellRect::at(tile, corner + Cell::new(1, 4))));
    let outward = i.one_of(&[Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT]);
    o.number(grid.size_beyond(rect, outward));
    o.whole(grid.most_tiles_in(place.x().abs()));
    o.number(frontage::door_reach(&lattice));
    o.number(frontage::alley_mouth_body_reach(&lattice, vertical));
}

fn a_sidewalk(i: &mut Inputs, o: &mut Answers) {
    let lattice = StreetLattice::new(&sizes(i, false), None);
    let key = StreetId {
        junction: i.cell(0, 10),
        runs_up: i.whole(0, 1) == 1,
    };
    let curb = lattice.streets(key.runs_up).curb_lanes()[i.whole(0, 1) as usize];
    let side = StreetSide::new(&lattice, key, curb);
    o.whole(side.lane());
    o.cell(side.toward_the_road());
    o.cells(side.tiles());
    o.rect(side.ground());
    o.rect(side.curb_lane());
    o.cell(side.block());
    o.rect(side.stretch(i.yes(), i.whole(1, 4), 2));
    let x = i.between(1.0, 90.0);
    let along = i.between(0.0, 4000.0);
    let foot = side.foot_at(along, Vec2::new(x, 17.3), i.between(0.0, 20.0));
    o.rect(foot);
    o.rect(side.cross_section(foot, i.whole(0, 3)));
    let opening = CellRect::at(side.tiles().position + i.cell(-2, 2), Cell::new(2, 1));
    o.rect(side.ground_before(opening, 1));
}

fn shut_lanes(i: &mut Inputs, o: &mut Answers) {
    let mut lanes = ShutLanes::new(&StreetLattice::new(&sizes(i, false), None));
    for _ in 0..2 {
        let at = i.ground();
        lanes.shut_by(&a_shape(i), at, a_way(i));
    }
    for tiles in [lanes.up(), lanes.across()] {
        o.whole(tiles.len() as i64);
        for tile in tiles {
            o.cell(*tile);
        }
    }
}

fn a_shape(i: &mut Inputs) -> GroundShape {
    let (long, wide) = (i.between(0.0, 90.0), i.between(0.0, 60.0));
    match i.whole(0, 3) {
        0 => GroundShape::point(wide),
        1 => GroundShape::segment(long, wide),
        2 => GroundShape::band(long),
        _ => GroundShape::rect(Vec2::new(long, wide)),
    }
}

fn a_way(i: &mut Inputs) -> Vec2 {
    match i.whole(0, 9) {
        0 => Vec2::RIGHT,
        1 => Vec2::DOWN,
        2 => Vec2::LEFT,
        3 => Vec2::UP,
        4 => Vec2::ONE,
        5 => Vec2::ZERO,
        _ => {
            let x = i.between(-3.0, 3.0);
            Vec2::new(x, i.between(-3.0, 3.0))
        }
    }
}

fn shapes(i: &mut Inputs, o: &mut Answers) {
    let (shape, way, at) = (a_shape(i), a_way(i), i.ground());
    let x = i.between(-120.0, 120.0);
    let point = at + Vec2::new(x, i.between(-120.0, 120.0));
    let velocity = a_way(i) * i.between(0.0, 150.0);
    o.number(shape.reach());
    o.yes(shape.covers(point, at, way));
    o.place(shape.nearest_to(point, at, way));
    let x = i.between(1.0, 90.0);
    let ground = Rect::at(point, Vec2::new(x, 40.0));
    o.yes(shape.reaches_over(ground, at, way));
    o.number(shape.distance_to_spine(point - at));
    o.number(shape.field_distance(at, way, velocity, point));
    for tile in shape.tiles_under(&TileGrid::even(), at, way) {
        o.cell(tile);
    }
    o.number(field::falloff(x.abs(), 3.0, 20.0, 60.0));
}

fn outlines(i: &mut Inputs, o: &mut Answers) {
    let (shape, way, at) = (a_shape(i), a_way(i), i.ground());
    let velocity = a_way(i) * i.between(0.0, 150.0);
    let level = i.between(1.0, 200.0);
    o.places(&shape.field_outline(at, way, velocity, level, i.whole(3, 40)));
    o.places(&shape.field_outline(at, way, Vec2::ZERO, 30.0, i.whole(3, 40)));
    o.places(&shape.shadow_outline(at, way));
    for oval in shape.paired_shadow_ovals(at, way, 3.3) {
        o.rect(oval);
    }
    for outline in shape.paired_shadow_outlines(at, way, 3.3) {
        o.places(&outline);
    }
    for oval in shape.shadow_ovals(at) {
        o.rect(oval);
    }
}

fn a_corner(i: &mut Inputs) -> Vec2 {
    if i.yes() {
        return i.cell(-3, 3).to_vec2() * 16.0;
    }
    let x = i.between(-60.0, 60.0);
    Vec2::new(x, i.between(-60.0, 60.0))
}

fn lines(i: &mut Inputs, o: &mut Answers) {
    let corners: Vec<Vec2> = (0..i.whole(4, 9)).map(|_| a_corner(i)).collect();
    let (a, b, c, d) = (corners[0], corners[1], corners[2], corners[3]);
    o.place(polygons::closest_on_segment(a, b, c));
    let (near, there) = polygons::closest_between_segments(a, b, c, d);
    o.places(&[near, there]);
    let crossing = polygons::where_segments_cross(a, b, c, d);
    o.yes(crossing.is_some());
    if let Some(crossing) = crossing {
        o.place(crossing);
    }
    let place = a_corner(i);
    o.yes(polygons::is_inside(place, &corners));
    o.yes(polygons::is_clockwise(&corners));
    let hull = polygons::convex_hull(&corners);
    o.places(&hull);
    for outline in [&corners, &hull] {
        let triangles = polygons::triangulate(outline);
        o.whole(3 * triangles.len() as i64);
        for corner in triangles.as_flattened() {
            o.whole(*corner as i64);
        }
    }
}

fn moving(i: &mut Inputs, o: &mut Answers) {
    let (way, sector) = (a_way(i), i.whole(0, 7));
    let (travelled, share) = (i.between(-300.0, 900.0), i.between(0.0, 1.2));
    o.whole(eight_direction::nearest(way));
    o.whole(eight_direction::update(sector, way, 0.5));
    o.place(eight_direction::way(sector));
    o.yes(eight_direction::is_mirrored(sector));
    o.whole(eight_direction::mirror_of(sector));
    o.number(wheel_bob::lift(travelled, share));
    o.text(&rolling_wheels::picture("wheel", sector, travelled));
    o.number(rolling_wheels::lift(travelled, share));
    o.whole(rolling_wheels::drawing(travelled, share));
    let stride = Stride::new(2 * i.whole(1, 9), i.between(5.0, 90.0));
    o.whole(stride.picture_after(travelled));
    o.number(stride.to_its_picture(share));
    let mut step = DrawnStep::default();
    step.take(travelled);
    step.take(share);
    step.show_between_ticks(0.3);
    o.number(step.shown());
    o.number(step.at_the_tick());
    let front = FrontGrid::new(i.whole(1, 4), i.whole(1, 4));
    o.whole(front.bays_in(sector * 3));
    o.whole(front.floors_in(sector));
    o.number(front.width_of(sector));
    let mut places = FrontPlaces::default();
    for _ in 0..6 {
        let x = 8.0 * i.whole(-9, 9) as f64;
        places.add(Vec2::new(x, i.whole(-4, 4) as f64));
    }
    for x in places.near(Vec2::new(4.0, 0.0), 50.0) {
        o.number(x);
    }
}

fn ground_rules(i: &mut Inputs, o: &mut Answers) {
    let said = i.one_of(&[
        "0.643,1", "1,1", "0.4,0.7", "0.39,1", "1", "a,1", "1e0,.5", "+0.9,1.0", "0.5,1.01", "",
    ]);
    let asked = [("up-the-screen".to_owned(), said.to_owned())];
    let rule = GroundRule::read(&asked.into_iter().collect());
    o.text(rule.refusal());
    o.text(&rule.words());
    o.yes(rule.same_as(&GroundRule::shipped()));
    let way = i.place();
    o.place(rule.travel().of_seen(way));
    o.place(rule.travel().seen(way));
    o.number(rule.reach().length(way));
    o.number(rule.travel().pace(way));
    o.place(rule.drawn().heading_of_seen(way));
    o.place(rule.drawn().heading_seen(way));
    o.place(rule.travel().step(way, 3.7));
}
