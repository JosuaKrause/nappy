use super::*;
use crate::layout::Part;
use base::{CitySizes, GroundRule, OrderedSet, StreetLattice};
use std::rc::Rc;

/// The building, the rows and what the building plans of them.
struct Inside {
    here: Building,
    rows: EventCatalogue,
    plans: Vec<EventPlan>,
}

fn inside() -> Inside {
    let here = Building::new(GroundRule::shipped());
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let plans = plans(&rows, &here);
    Inside { here, rows, plans }
}

impl Inside {
    fn of(&self, row: &str) -> Vec<&EventPlan> {
        self.plans
            .iter()
            .filter(|plan| plan.row_id() == row)
            .collect()
    }
    fn one(&self, row: &str) -> &EventPlan {
        let found = self.of(row);
        assert_eq!(found.len(), 1, "{row}");
        found[0]
    }
}

#[test]
fn the_fire_the_man_the_rat_the_vents_and_the_explosions_come_in_that_order() {
    let inside = inside();
    let rows: Vec<String> = inside.plans.iter().map(EventPlan::row_id).collect();
    let steam = "basement_steam";
    let fire = inside.rows.building_fire().id().to_string();
    let rat = inside.rows.building_rat().id().to_string();
    let bang = inside.rows.explosion_outside().id().to_string();
    assert_eq!(
        rows,
        [&fire, "masked_pursuer", &rat, steam, steam, steam, &bang]
    );
}

/// Every tile within the fire's blocking reach of her middle.
fn burnt(inside: &Inside) -> OrderedSet<Cell> {
    let fire = inside.one(inside.rows.building_fire().id());
    let reach = fire.row().obstructs_within() + tuning::PLAYER_BODY_RADIUS;
    assert!(reach > 0.0);
    let mut shut = OrderedSet::new();
    for tile in inside.here.plan.floor.keys() {
        if inside
            .here
            .tile_to_world(*tile)
            .distance_to(fire.placed_at())
            < reach
        {
            shut.insert(*tile);
        }
    }
    shut
}

/// Whether `to` is walked to from `from` with `shut` taken out of the floor, no door taken.
fn walks_between(inside: &Inside, shut: &OrderedSet<Cell>, from: Cell, to: Cell) -> bool {
    let mut seen = OrderedSet::new();
    seen.insert(from);
    let mut open = vec![from];
    while let Some(tile) = open.pop() {
        for dx in -1..=1 {
            for dy in -1..=1 {
                let next = tile + Cell::new(dx, dy);
                if inside.here.is_walkable(next) && !shut.has(&next) && seen.insert(next) {
                    open.push(next);
                }
            }
        }
    }
    seen.has(&to)
}

#[test]
fn the_fire_stands_below_the_first_floors_landing_and_shuts_the_left_stairs_there() {
    let inside = inside();
    let landing = inside
        .here
        .plan
        .place("stairwell_left:landing_first")
        .expect("a landing");
    let fire = inside.one(inside.rows.building_fire().id());
    assert_eq!(
        inside.here.world_to_tile(fire.placed_at()),
        landing + Cell::DOWN
    );
    let shut = burnt(&inside);
    assert!(
        shut.iter()
            .all(|tile| Part::at(*tile) == Some(Part::StairwellLeft))
    );
    let door = |id: &str| inside.here.plan.door(id).expect("a door").tile;
    let (second, first, lobby) = (
        door("stairwell_left:landing_second"),
        door("stairwell_left:landing_first"),
        door("stairwell_left:landing_lobby"),
    );
    assert!(walks_between(&inside, &shut, second, first));
    assert!(!walks_between(&inside, &shut, first, lobby));
    let right = (
        door("stairwell_right:landing_first"),
        door("stairwell_right:landing_lobby"),
    );
    assert!(walks_between(&inside, &shut, right.0, right.1));
    // And the way out leads past it and the fallen ceiling together.
    let tiles: OrderedSet<Cell> = shut;
    assert!(
        !inside
            .here
            .way_out(inside.here.plan.start, &tiles)
            .is_empty()
    );
}

/// Its upper edge lies a pixel over the top of the fire's body, so the fire is never met before it, and it reaches into the
/// side of the flight above, so no line on the stairs comes down beside it. It ends where the burning steps begin.
#[test]
fn the_ground_before_the_fire_lies_over_its_body_and_reaches_the_side_of_the_stairs() {
    let inside = inside();
    let ground = before_the_fire(&inside.here).expect("it burns");
    let fire = inside.one(inside.rows.building_fire().id());
    let top = fire.placed_at().y() - fire.row().obstructs_within();
    assert_eq!(ground.position.y(), top - 1.0);
    let steps = burning_steps(&inside.here).expect("they burn");
    assert_eq!(ground.end(), Vec2::new(steps.end().x(), steps.position.y()));
    let mut walls = ports::SolidNearHer::new();
    let corner = Rect::at(ground.position, Vec2::ZERO).grow(0.5);
    ports::SolidThings::solid_within(&inside.here, corner, &mut walls);
    let is_in_the_side = walls.iter().any(|wall| match &wall.shape {
        ports::SolidShape::Outline(points) => {
            base::polygons::is_inside(ground.position - wall.at, points)
        }
        _ => false,
    });
    assert!(is_in_the_side, "{:?}", ground.position);
}

#[test]
fn the_steps_below_the_fire_burn_from_its_tile_down_and_to_the_left() {
    let inside = inside();
    let steps = burning_steps(&inside.here).expect("they burn");
    let fire = inside.one(inside.rows.building_fire().id());
    let tile = inside.here.tile_rect_to_world(CellRect::at(
        inside.here.world_to_tile(fire.placed_at()),
        Cell::ONE,
    ));
    assert_eq!(
        steps.position,
        Vec2::new(tile.position.x() - 128.0, tile.end().y())
    );
    assert_eq!(steps.size, Vec2::new(tile.size.x() + 128.0, 110.0));
}

#[test]
fn the_man_comes_as_she_steps_onto_the_door_to_his_stairs_from_as_far_as_his_row_says() {
    let inside = inside();
    let man = inside.one("masked_pursuer");
    let way_in = inside
        .here
        .plan
        .door("hallway_first:right")
        .expect("a door");
    let step = inside.here.tile_to_world(way_in.tile);
    assert!(man.comes_whenever_she_steps_on_it());
    assert!(man.is_stepped_onto(step + Vec2::new(-32.0, 0.0), step));
    assert!(!man.is_stepped_onto(step + Vec2::new(-64.0, 0.0), step + Vec2::new(-32.0, 0.0)));
    let out = inside
        .here
        .plan
        .door(way_in.leads_to)
        .expect("its other side");
    let far = man.placed_at().distance_to(inside.here.comes_out_at(out));
    let row = man.row();
    assert!((far - row.sets_off_within()).abs() < 1.0, "{far}");
    assert!(row.warning_time() > row.minimum_telegraph());
    // His line is his stairs', from a little way down it to its end.
    let line = inside.here.run_down_the_right_stairs();
    assert_eq!(man.walks().last(), line.last());
    assert_eq!(man.walks()[0], man.placed_at());
    assert!(line.len() >= man.walks().len());
}

#[test]
fn what_is_cut_off_a_line_is_that_far_along_it_and_never_its_last_leg() {
    let ground = GroundRule::shipped();
    let line = || vec![Vec2::ZERO, Vec2::new(10.0, 0.0), Vec2::new(20.0, 0.0)];
    let cut = |on| from_further_on(line(), on, ground.travel());
    assert_eq!(cut(4.0), [Vec2::new(4.0, 0.0), line()[1], line()[2]]);
    assert_eq!(cut(14.0), [Vec2::new(14.0, 0.0), line()[2]]);
    // Past its end: half of the last leg is left.
    assert_eq!(cut(100.0), [Vec2::new(15.0, 0.0), line()[2]]);
}

#[test]
fn the_rat_stands_on_the_basements_walk_short_of_its_middle() {
    let inside = inside();
    let walk = inside.here.basement_walk();
    let rat = inside.one(inside.rows.building_rat().id());
    let along = walk
        .iter()
        .position(|tile| rat.placed_at() == inside.here.tile_to_world(*tile))
        .expect("on the walk");
    assert!(
        along > 0 && along * 2 < walk.len() - 1,
        "{along} of {}",
        walk.len()
    );
    assert_eq!(along, walk.len() / 3, "a third of the way along");
}

#[test]
fn a_vent_stands_on_each_narrow_of_the_corridor_with_a_pocket_between_two() {
    let inside = inside();
    let vents = inside.of("basement_steam");
    assert_eq!(vents.len(), inside.here.plan.narrows.len());
    let reach = vents[0].row().obstructs_within() + tuning::PLAYER_BODY_RADIUS;
    assert!(
        reach > 16.0,
        "there is no line past a blowing vent in one tile"
    );
    for (vent, narrow) in vents.iter().zip(&inside.here.plan.narrows) {
        assert_eq!(vent.placed_at(), inside.here.tile_to_world(*narrow));
    }
    for pair in vents.windows(2) {
        assert!(pair[0].placed_at().distance_to(pair[1].placed_at()) > reach * 2.0);
    }
}

/// Each blows on its own clock, first before that clock is out, with open corridor enough to pass between two blows.
#[test]
fn no_two_vents_share_a_clock_and_each_leaves_time_to_pass() {
    let inside = inside();
    let vents = inside.of("basement_steam");
    let row = vents[0].row();
    let crossing = (row.obstructs_within() + tuning::PLAYER_BODY_RADIUS) * 2.0 / tuning::WALK_SPEED;
    let mut periods = Vec::new();
    let mut firsts = Vec::new();
    for vent in &vents {
        let (first, period) = (vent.first_comes_in(), vent.comes_again_every());
        assert!(first >= 0.0 && first < period, "{first} of {period}");
        assert!(period - rows::event_catalogue::FINALE_STEAM_BLOWS_FOR >= crossing + 1.0);
        assert!(!periods.contains(&period.to_bits()));
        assert!(!firsts.contains(&((first * 10.0).round() as i64)));
        periods.push(period.to_bits());
        firsts.push((first * 10.0).round() as i64);
    }
}

/// No pocket between two adjacent vents is shut at both ends for longer than she can stand what they charge there.
#[test]
fn no_pocket_between_two_vents_is_shut_for_longer_than_she_can_stand() {
    let inside = inside();
    let vents = inside.of("basement_steam");
    let row = vents[0].row();
    let is_shut = |vent: &EventPlan, at: f64| {
        let since = at - (vent.first_comes_in() - vent.comes_again_every());
        let phase = since % vent.comes_again_every();
        since >= 0.0
            && phase >= row.telegraphs_for()
            && phase < row.telegraphs_for() + rows::event_catalogue::FINALE_STEAM_BLOWS_FOR
    };
    for pair in vents.windows(2) {
        let (mut longest, mut run, mut at) = (0.0_f64, 0.0, 0.0);
        while at < 150.0 {
            run = if is_shut(pair[0], at) && is_shut(pair[1], at) {
                run + 1.0 / 60.0
            } else {
                0.0
            };
            longest = base::floats::maxf(longest, run);
            at += 1.0 / 60.0;
        }
        let half = pair[0].placed_at().distance_to(pair[1].placed_at()) * 0.5;
        let rate =
            2.0 * base::field::falloff(half, row.peak(), row.core_within(), row.heard_within());
        assert!(longest * rate < tuning::METER_MAX, "{longest} s at {rate}");
    }
}

#[test]
fn the_explosions_come_where_she_stands_and_on_every_floor_but_his_stairs() {
    let inside = inside();
    let row = inside.rows.explosion_outside();
    let bang = inside.one(row.id());
    assert!(bang.comes_where_she_stands());
    assert_eq!(bang.first_comes_in(), row.comes_again_every() - 5.4);
    assert_eq!(bang.arrives_aged(), row.telegraphs_for());
    assert_eq!(bang.comes_after_it(), 1.0);
    let mut asked = 0;
    for tile in inside.here.plan.floor.keys() {
        if inside.here.is_walkable(*tile) {
            asked += 1;
            let at = inside.here.tile_to_world(*tile);
            let is_his = Part::at(*tile) == Some(Part::StairwellRight);
            assert_eq!(bang.stays_off(at), is_his, "{tile:?}");
        }
    }
    assert!(asked > 100);
}

/// The vents' clocks as she finds them: the old game's periods, and how long after she sets out each blows first.
#[test]
fn the_vents_blow_every_four_four_and_a_half_and_five_and_a_half_seconds() {
    let inside = inside();
    let clocks: Vec<(f64, f64)> = inside
        .of("basement_steam")
        .iter()
        .map(|vent| {
            (
                vent.comes_again_every(),
                (vent.first_comes_in() * 1000.0).round(),
            )
        })
        .collect();
    // A third, two thirds and a whole period, less the 5.4 s the clocks are ahead.
    assert_eq!(clocks, [(4.0, 3933.0), (4.5, 2100.0), (5.5, 100.0)]);
}
