//! What one plan says about itself to whoever reads the day, on rows of the catalogue and rows drafted by hand, with
//! no city. The old `tests/test_event_plan.gd`; what the walk notes of a plan is `plan_today`'s.

use super::*;
use base::EventKind;
use base::floats::is_equal_approx;
use rows::body_spec::BodySpec;
use rows::event_def::{HEAT_HUNTS_LEVEL, Pavement, Role};
use rows::field_spec::FieldSpec;
use rows::lethal_spec::LethalSpec;
use rows::route_spec::{Kind, RouteSpec};
use rows::{
    Aftermath, DaySwitch, HoldSpec, NoticeSpec, OnHerWay, PursuitSpec, WarningSpec,
    sent_ahead::SentAhead,
};

const HERE: Vec2 = Vec2::new(320.0, 320.0);
const HER_REACH: f64 = 14.0;

fn a_lattice(sizes: &CitySizes) -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(sizes, None))
}

fn the_lattice() -> Rc<StreetLattice> {
    a_lattice(&CitySizes::of_the_game())
}

fn rows_on(lattice: &Rc<StreetLattice>) -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), lattice)
}

fn row(id: &str) -> Rc<EventDef> {
    rows_on(&the_lattice()).by_id(id).expect("a row")
}

fn a_plan(id: &str, at: Vec2) -> EventPlan {
    EventPlan::new(&row(id), at, &[])
}

/// A plan of the row pinned to the curb, so that it stands where it is put: how the region planner stands a body.
fn pinned(id: &str, at: Vec2) -> EventPlan {
    let mut draft = row(id).redraft();
    draft.pavement_side = Pavement::AtTheKerb;
    EventPlan::new(&draft.build(), at, &[])
}

fn a_door(id: &str) -> EventPlan {
    let mut body = pinned(id, HERE);
    body.stand_as_a_door();
    body
}

/// Where `tiles`, counted in tiles and their fractions, lies in px.
fn px_at(lattice: &StreetLattice, tile_x: f64, tile_y: f64) -> Vec2 {
    let grid = lattice.grid();
    let whole = Cell::new(tile_x.floor() as i32, tile_y.floor() as i32);
    let size = grid.size_of(whole);
    grid.start_of(whole)
        + Vec2::new(
            (tile_x - f64::from(whole.x)) * size.x(),
            (tile_y - f64::from(whole.y)) * size.y(),
        )
}

#[test]
fn a_doors_body_neither_counts_against_the_line_nor_blocks_the_way_and_the_walls_does_both() {
    for id in ["checkpoint_hut", "checkpoint_gate"] {
        let door = a_door(id);
        assert!(door.is_door(), "{id}");
        assert!(!door.counts_against_the_line(), "{id}");
        assert!(!door.obstructs(), "{id}");
    }
    let wall = pinned("roadblock", HERE);
    assert!(!wall.is_door());
    assert!(wall.counts_against_the_line());
    assert!(wall.obstructs());
    let unplaced = a_plan("roadblock", Vec2::INF);
    assert!(!unplaced.counts_against_the_line());
    assert!(!unplaced.obstructs());
}

#[test]
fn a_body_is_the_walls_only_once_it_is_stood_in_it() {
    let mut wall = pinned("roadblock", HERE);
    assert!(!wall.is_in_the_wall());
    wall.stand_in_the_wall();
    assert!(wall.is_in_the_wall());
    assert!(!wall.is_door());
}

#[test]
fn a_plan_with_a_route_moves_and_one_without_stands_still() {
    assert!(a_plan("roadblock", HERE).stands_still());
    let route = [HERE, Vec2::new(640.0, 320.0)];
    assert!(!EventPlan::new(&row("roadblock"), HERE, &route).stands_still());
}

/// A row with no body and nothing that ends the day, one with a silent body 40 px round, one with a body and a field,
/// one with a catch whose field reaches less than her shape past it, and one with a catch past its field.
fn rows_of_each_reach() -> [Rc<EventDef>; 5] {
    let bare = EventDraft::new("", &the_lattice()).build();
    let mut silent = bare.redraft();
    silent.body = BodySpec::solid(GroundShape::point(40.0));
    silent.field = bare.field().at_peak(0.0);
    let mut loud = bare.redraft();
    loud.body = BodySpec::solid(GroundShape::point(40.0));
    loud.field = bare.field().at_peak(10.0).reaching(200.0);
    let mut cored = bare.redraft();
    cored.lethal = LethalSpec::at_its_core();
    cored.field = FieldSpec::of(10.0, 40.0, 46.0);
    let mut armed = bare.redraft();
    armed.field = cored.field.clone();
    armed.lethal = LethalSpec::within(80.0);
    [
        bare,
        silent.build(),
        loud.build(),
        cored.build(),
        armed.build(),
    ]
}

#[test]
fn what_stands_clear_of_an_event_is_the_farthest_of_its_body_its_field_and_its_catch() {
    let [bare, silent, loud, cored, armed] = rows_of_each_reach();
    let plan = |row: &Rc<EventDef>| EventPlan::new(row, HERE, &[]);
    assert_eq!(plan(&bare).clearance(HER_REACH), 0.0);
    // Its own radius and her whole shape.
    assert!(is_equal_approx(plan(&silent).clearance(HER_REACH), 54.0));
    let field = plan(&loud).clearance(HER_REACH);
    assert!(field >= loud.field_reach() && field > 54.0, "{field}");
    // A catch is measured to her centre, so here the field is what a point has to clear.
    assert!(cored.field_reach() - cored.lethal_reach() < HER_REACH);
    assert!(is_equal_approx(
        plan(&cored).clearance(HER_REACH),
        cored.field_reach()
    ));
    assert!(armed.field_reach() < 80.0);
    assert_eq!(plan(&armed).clearance(HER_REACH), 80.0);
}

#[test]
fn an_event_keeps_ground_clear_of_it_by_a_body_in_the_way_or_by_ending_the_day() {
    let [bare, silent, _, cored, _] = rows_of_each_reach();
    let keeps = |row: &Rc<EventDef>| EventPlan::new(row, HERE, &[]).keeps_ground_clear_of_it();
    assert!(!keeps(&bare) && keeps(&silent) && keeps(&cored));
    let catalogue = rows_on(&the_lattice());
    let (mut kept, mut free) = (0, 0);
    for day in 1..15 {
        for row in catalogue.available_on(day, 0) {
            let plan = EventPlan::new(&row, HERE, &[]);
            assert_eq!(
                plan.keeps_ground_clear_of_it(),
                plan.clearance(HER_REACH) > 0.0,
                "{}",
                row.id()
            );
            if plan.keeps_ground_clear_of_it() {
                kept += 1;
            } else {
                free += 1;
            }
        }
    }
    assert!(kept > 0 && free > 0, "{kept} keep, {free} do not");
}

#[test]
fn a_deadly_event_shuts_the_wider_of_its_band_and_its_catch_where_it_holds_its_place() {
    assert!(
        !a_plan("abduction", HERE).obstructs(),
        "a van that never kills"
    );
    let catalogue = rows_on(&the_lattice());
    let hunting_row = catalogue.heated(&row("roadblock"), HEAT_HUNTS_LEVEL);
    let hunting = EventPlan::new(&hunting_row, HERE, &[]);
    let row_there = hunting.row();
    assert!(!is_equal_approx(
        hunting.blocking_radius(),
        row_there.core_within()
    ));
    assert!(is_equal_approx(
        hunting.blocking_radius(),
        row_there.obstructs_within().max(row_there.lethal_reach())
    ));
    let robbery = a_plan("alley_robbery", HERE);
    assert!(robbery.pursues(), "a pursuer waiting at its post");
    assert!(is_equal_approx(
        robbery.blocking_radius(),
        robbery.row().lethal_reach()
    ));
    let cyclist = a_plan("cyclist", HERE);
    assert!(cyclist.row().ends_the_day() && cyclist.row().moves());
    assert_eq!(cyclist.blocking_radius(), 0.0);
    assert!(!cyclist.obstructs());
}

#[test]
fn the_wall_the_doors_the_seals_the_masts_and_the_playgrounds_are_the_citys_fixed_parts() {
    assert!(!a_plan("cafe_tables", HERE).is_a_fixed_part());
    assert!(!pinned("barricade", HERE).is_a_fixed_part());
    let mut shell = a_plan("burnt_shell", HERE);
    shell.make_permanent();
    assert!(
        !shell.is_a_fixed_part(),
        "what a fire left is a regular event"
    );
    let mut seal = pinned("barricade", HERE);
    seal.stand_as_a_seal();
    assert!(seal.is_a_fixed_part());
    let mut wall = pinned("roadblock", HERE);
    wall.stand_in_the_wall();
    assert!(wall.is_a_fixed_part());
    assert!(a_door("checkpoint_hut").is_a_fixed_part());
    let catalogue = rows_on(&the_lattice());
    let mut mast = EventPlan::new(&catalogue.mast().expect("a mast"), HERE, &[]);
    mast.stand_as_a_mast("a mast's site");
    assert!(mast.is_a_fixed_part());
    assert!(a_plan("playground", HERE).is_a_fixed_part());
}

#[test]
fn a_walker_is_held_at_a_doors_hut_and_never_at_its_boom() {
    assert!(a_door("checkpoint_hut").detains_her());
    assert!(!a_door("checkpoint_gate").detains_her());
}

/// A tile down the road from the lane a roadblock is put in, on the game's street running up the screen: the road's
/// first lane, a few blocks of tiles past a corridor along it.
fn a_lane(rows_down: f64) -> Vec2 {
    let lattice = the_lattice();
    px_at(
        &lattice,
        lattice.up().road_start() as f64 + 0.5,
        lattice.across().width() as f64 + 3.5 + rows_down,
    )
}

/// The kerb beside that lane, moved toward the road by half of what the road (128 px) is wider than the sidewalk
/// (80 px): 104 px into the street.
fn on_its_kerb(lane: Vec2) -> Vec2 {
    Vec2::new(104.0, lane.y())
}

#[test]
fn a_roadblock_put_in_a_lane_stands_on_its_kerb_and_is_read_there() {
    let lane = a_lane(0.0);
    let roadblock = a_plan("roadblock", lane);
    assert_eq!(roadblock.body_at(), on_its_kerb(lane));
    assert_eq!(roadblock.placed_at(), lane);
    assert_eq!(roadblock.distance_from(on_its_kerb(lane)), 0.0);
    assert_eq!(a_plan("market_stall", lane).body_at(), lane);
    assert_eq!(pinned("roadblock", lane).body_at(), lane);
}

#[test]
fn a_body_is_asked_again_after_the_plans_place_changes() {
    let (lane, other) = (a_lane(0.0), a_lane(1.0));
    assert_ne!(on_its_kerb(lane), on_its_kerb(other));
    let mut moved = a_plan("roadblock", lane);
    assert_eq!(moved.body_at(), on_its_kerb(lane));
    moved.stand_where(&a_plan("roadblock", other));
    assert_eq!(moved.body_at(), on_its_kerb(other));
    moved.came_at(lane);
    assert_eq!(moved.body_at(), on_its_kerb(lane));
}

/// A lattice whose streets are seven tiles wide up the screen and six across it, on blocks of 8, sidewalks of two
/// tiles of 32 px.
fn seven_up_six_across() -> Rc<StreetLattice> {
    let game = CitySizes::of_the_game();
    a_lattice(&CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &base::StreetSizes::new(64, 96, 2, 3),
        &base::StreetSizes::new(64, 64, 2, 2),
        2,
        game.archways(),
        game.roof_reach(),
    ))
}

/// The middle of the first road tile of the street running up the screen where `vertical`, across it where not, a
/// block along from its first junction.
fn a_road_tile(lattice: &StreetLattice, vertical: bool) -> Vec2 {
    let street = lattice.streets(vertical);
    let road = (street.start_of(1) + street.road_start()) as i32;
    let along = (lattice.streets(!vertical).end_of(1) + 2) as i32;
    let tile = if vertical {
        Cell::new(road, along)
    } else {
        Cell::new(along, road)
    };
    lattice.grid().middle_of(tile)
}

#[test]
fn a_plan_moved_to_another_street_holds_the_row_for_that_street() {
    let lattice = seven_up_six_across();
    let catalogue = rows_on(&lattice);
    let (up, across) = (a_road_tile(&lattice, true), a_road_tile(&lattice, false));
    // Half the street less a sidewalk for the roadblock, half the road for the boom: on the narrow street and
    // on the widest.
    for (id, narrow_reach, wide_reach) in
        [("roadblock", 64.0, 80.0), ("checkpoint_gate", 32.0, 48.0)]
    {
        let catalogue_row = catalogue.by_id(id).expect("a row");
        let mut plan = EventPlan::new(&catalogue_row, across, &[]);
        let narrow = Rc::clone(plan.row());
        assert!(!Rc::ptr_eq(&narrow, &catalogue_row), "{id}");
        assert_eq!(plan.obstructs_within(), narrow_reach, "{id}");
        plan.stand_where(&EventPlan::new(&catalogue_row, up, &[]));
        assert!(Rc::ptr_eq(plan.row(), &catalogue_row), "{id}");
        assert_eq!(plan.obstructs_within(), wide_reach, "{id}");
        plan.came_at(across);
        assert!(
            Rc::ptr_eq(plan.row(), &narrow),
            "{id}: one copy for a street"
        );
        plan.stand_where(&EventPlan::new(&catalogue_row, up, &[]));
        plan.came_at(up);
        assert!(Rc::ptr_eq(plan.row(), &catalogue_row), "{id}");
    }
}

#[test]
fn a_plan_stands_where_a_candidate_was_judged() {
    let crew = row("poster_crew");
    let beat = [Vec2::new(640.0, 96.0), Vec2::new(704.0, 96.0)];
    let mut judged = EventPlan::new(&crew, beat[0], &beat);
    judged.face(Vec2::UP);
    judged.give_role(BlockerRole::Wall);
    let mut owed = EventPlan::new(&crew, Vec2::INF, &[]);
    assert!(!owed.is_placed());
    owed.stand_where(&judged);
    assert!(owed.is_placed());
    assert_eq!(owed.placed_at(), beat[0]);
    assert_eq!(owed.walks(), beat);
    assert!(!owed.stands_still());
    assert_eq!(owed.faces(), Vec2::UP);
    assert_eq!(owed.role(), BlockerRole::Wall);
    assert_eq!(judged.placed_at(), beat[0]);
    assert_eq!(judged.role(), BlockerRole::Wall);
}

#[test]
fn a_plan_turns_to_face_where_it_is_told_to() {
    let mut plan = a_plan("poster_crew", Vec2::new(640.0, 96.0));
    plan.face(Vec2::UP);
    assert_eq!(plan.faces(), Vec2::UP);
    plan.face(Vec2::LEFT);
    assert_eq!(plan.faces(), Vec2::LEFT);
}

const ROUTE: [Vec2; 3] = [
    Vec2::new(100.0, 400.0),
    Vec2::new(100.0, 160.0),
    Vec2::new(260.0, 160.0),
];

fn a_convoy_on_its_route() -> EventPlan {
    EventPlan::new(&row("military_convoy"), ROUTE[0], &ROUTE)
}

#[test]
fn the_bounds_box_what_a_plan_measures_from() {
    let at = Vec2::new(320.0, 480.0);
    let still = a_plan("military_convoy", at);
    assert_eq!(still.bounds(), Rect::at(still.body_at(), Vec2::ZERO));
    let van = a_plan("moving_van", at);
    assert_eq!(
        van.bounds(),
        van.body_ground().bounds(0.0).expand(van.body_at())
    );
    assert!(van.bounds().has_area());
    assert_eq!(
        a_convoy_on_its_route().bounds(),
        Rect::new(100.0, 160.0, 160.0, 240.0)
    );
}

#[test]
fn no_rect_a_reach_touches_lies_outside_the_reach_box() {
    let going = a_convoy_on_its_route();
    let reach = 50.0;
    let around = going.reach_box(reach);
    let (mut touched, mut untouched_outside) = (0, 0);
    for y in 0..60 {
        for x in 0..45 {
            let rect = Rect::new(f64::from(x) * 10.0, f64::from(y) * 10.0, 20.0, 20.0);
            if going.reach_touches(rect, reach) {
                touched += 1;
                assert!(around.touches(rect), "{rect:?}");
            } else if !around.touches(rect) {
                untouched_outside += 1;
            }
        }
    }
    assert!(touched > 50, "{touched}");
    assert!(untouched_outside > 50, "{untouched_outside}");
}

#[test]
fn the_reach_box_starts_where_the_body_stands_and_not_where_the_plan_was_put() {
    let lane = a_lane(0.0);
    let reach = 40.0;
    // The closing roadblock stands 42 px from the lane it is put in, the other 2 px.
    for id in ["roadblock", "closing_roadblock"] {
        let block = a_plan(id, lane);
        assert_ne!(block.body_at(), block.placed_at(), "{id}");
        let around = block.reach_box(reach);
        let mut touched = 0;
        for y in -25..26 {
            for x in -25..26 {
                let corner = lane + Vec2::new(f64::from(x), f64::from(y)) * 10.0;
                let rect = Rect::at(corner, Vec2::new(6.0, 6.0));
                if block.reach_touches(rect, reach) {
                    touched += 1;
                    assert!(around.touches(rect), "{id}: {rect:?}");
                }
            }
        }
        assert!(touched > 50, "{id}: {touched}");
    }
}

const GROUND: Rect = Rect::new(1000.0, 1000.0, 100.0, 100.0);

#[test]
fn a_plan_is_loud_within_its_reach_of_the_rect_itself_and_not_of_the_grown_square() {
    let reach = row("leaf_blower").loud_within();
    assert!(reach > 40.0, "{reach}");
    let corner = a_plan("leaf_blower", GROUND.end() + Vec2::ONE * (reach * 0.8));
    assert!(corner.reach_touches(GROUND, reach));
    assert!(!corner.is_loud_on(GROUND));
    let level = GROUND.center().y();
    let beside = |out: f64| {
        a_plan("leaf_blower", Vec2::new(GROUND.position.x() - out, level)).is_loud_on(GROUND)
    };
    assert!(beside(reach - 1.0));
    assert!(!beside(reach + 1.0));
}

#[test]
fn a_pacing_row_is_loud_where_the_middle_of_a_leg_passes() {
    let yeller = row("homeless_yeller");
    let reach = yeller.loud_within();
    assert!(reach > 40.0, "{reach}");
    let along = GROUND.end().y() + reach - 10.0;
    let beat = [
        Vec2::new(GROUND.center().x() - reach * 3.0, along),
        Vec2::new(GROUND.center().x() + reach * 3.0, along),
    ];
    assert!(!EventPlan::new(&yeller, beat[0], &[]).is_loud_on(GROUND));
    assert!(EventPlan::new(&yeller, beat[0], &beat).is_loud_on(GROUND));
}

#[test]
fn a_row_quieter_than_the_decay_is_never_loud_even_on_the_ground_itself() {
    let playground = a_plan("playground", GROUND.center());
    assert_eq!(playground.row().loud_within(), 0.0);
    assert!(!playground.is_loud_on(GROUND));
}

/// A row drafted from nothing, changed by `write`.
fn drafted(write: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    let mut draft = EventDraft::new("drafted", &the_lattice());
    write(&mut draft);
    draft.build()
}

fn a_plan_of(row: &Rc<EventDef>) -> EventPlan {
    EventPlan::new(row, HERE, &[])
}

#[test]
fn a_plan_is_of_its_row_by_the_rows_id() {
    let named = |id| drafted(|draft| draft.id = id);
    let one = a_plan_of(&named("one"));
    assert_eq!(one.row_id(), "one");
    assert!(one.is_the_same_row_as(&a_plan_of(&named("one"))));
    assert!(!one.is_the_same_row_as(&a_plan_of(&named("other"))));
}

#[test]
fn a_plan_passes_on_each_measure_of_its_row() {
    let row = drafted(|draft| {
        draft.body = BodySpec::solid(GroundShape::point(23.0));
        draft.field = FieldSpec::of(10.0, 40.0, 90.0);
        draft.route = RouteSpec::at(100.0, Kind::AlongStreet);
        draft.warning = WarningSpec::lasting(3.5);
        draft.hold = HoldSpec::for_seconds(2.0).from(7.0);
        draft.notice = Some(NoticeSpec::at(55.0));
        draft.aftermath = Aftermath::none().calling_in("fire_engine");
    });
    let plan = a_plan_of(&row);
    assert_eq!(plan.obstructs_within(), 23.0);
    assert_eq!(plan.solid_reach(), 23.0);
    assert_eq!(plan.ground_shape(), Some(GroundShape::point(23.0)));
    assert_eq!(plan.telegraphs_for(), 3.5);
    assert_eq!(plan.notice_within(), 55.0);
    assert_eq!(plan.detain_distance(), 30.0);
    assert_eq!(plan.calls_in(), "fire_engine");
    // Three reaches that differ, so that none can stand for another.
    let (heard, field, line) = (row.heard_within(), row.field_reach(), row.line_reach());
    assert!(heard != field && field != line && line != heard);
    assert_eq!(plan.heard_within(), heard);
    assert_eq!(plan.field_reach(), field);
    assert_eq!(plan.line_reach(), line);
}

#[test]
fn a_catch_shuts_the_ground_of_a_row_that_holds_its_place_alone() {
    let standing = drafted(|draft| draft.lethal = LethalSpec::within(80.0));
    assert_eq!(a_plan_of(&standing).catch_shuts_within(), 80.0);
    let mut moving = standing.redraft();
    moving.route = RouteSpec::at(100.0, Kind::AlongStreet);
    assert_eq!(a_plan_of(&moving.build()).catch_shuts_within(), 0.0);
}

/// Which of the yes-or-no questions a plan passes on from its row are answered yes.
fn yes_of(plan: &EventPlan) -> Vec<&'static str> {
    [
        ("holds her", plan.detains_her()),
        ("holds again", plan.detains_again()),
        ("boom", plan.is_a_boom()),
        ("fixed body", plan.stands_as_a_fixed_body()),
        ("ends the day", plan.ends_the_day()),
        ("ambient", plan.is_ambient()),
        ("paces", plan.paces_a_beat()),
        ("pursues", plan.pursues()),
        ("sent ahead", plan.is_sent_ahead()),
        ("set off by a place", plan.is_set_off_by_a_place()),
        ("one shot", plan.is_a_one_shot()),
        ("handed to her walk", plan.is_handed_to_her_walk()),
        ("sited from her walk", plan.is_sited_from_her_walk()),
        ("set piece on her way", plan.is_a_set_piece_on_her_way()),
        ("at a front", plan.stands_at_a_front()),
        ("mast", plan.is_a_mast()),
        ("spans the street", plan.spans_the_street()),
    ]
    .into_iter()
    .filter_map(|(name, yes)| yes.then_some(name))
    .collect()
}

#[test]
fn each_yes_of_a_plan_comes_from_its_own_part_of_the_row() {
    let yes = |write: fn(&mut EventDraft)| yes_of(&a_plan_of(&drafted(write)));
    let none: [&str; 0] = [];
    assert_eq!(yes(|_| {}), none);
    assert_eq!(
        yes(|draft| draft.hold = HoldSpec::for_seconds(2.0)),
        ["holds her"]
    );
    assert_eq!(
        yes(|draft| draft.hold = HoldSpec::for_seconds(2.0).again()),
        ["holds her", "holds again"]
    );
    let boom = |draft: &mut EventDraft| {
        draft.body = BodySpec::solid(GroundShape::point(20.0)).while_lowered();
    };
    assert_eq!(yes(boom), ["boom"]);
    assert_eq!(
        yes(|draft| draft.body = BodySpec::solid(GroundShape::point(20.0))),
        ["fixed body"]
    );
    assert_eq!(
        yes(|draft| draft.lethal = LethalSpec::within(80.0)),
        ["ends the day"]
    );
    assert_eq!(yes(|draft| draft.kind = EventKind::Ambient), ["ambient"]);
    assert_eq!(
        yes(|draft| draft.route = RouteSpec::at(40.0, Kind::AlongStreet).pacing()),
        ["paces"]
    );
    assert_eq!(
        yes(|draft| draft.pursuit = Some(PursuitSpec::at(90.0))),
        ["pursues"]
    );
    assert_eq!(
        yes(|draft| draft.sent_ahead = Some(SentAhead::at_once())),
        ["sent ahead"]
    );
    assert_eq!(
        yes(|draft| draft.set_off_within = 50.0),
        ["set off by a place"]
    );
    assert_eq!(yes(|draft| draft.kind = EventKind::OneShot), ["one shot"]);
    assert_eq!(
        yes(|draft| draft.on_her_way = Some(OnHerWay::on_its_ground())),
        ["handed to her walk", "sited from her walk"]
    );
    assert_eq!(
        yes(|draft| draft.on_her_way = Some(OnHerWay::at_a_front())),
        ["handed to her walk", "sited from her walk", "at a front"]
    );
    let set_piece = |draft: &mut EventDraft| {
        draft.kind = EventKind::OneShot;
        draft.on_her_way = Some(OnHerWay::on_its_ground());
    };
    assert_eq!(
        yes(set_piece),
        ["one shot", "sited from her walk", "set piece on her way"]
    );
    assert_eq!(yes(|draft| draft.role = Role::Mast), ["mast"]);
    assert_eq!(
        yes(|draft| draft.spans_the_street = true),
        ["spans the street"]
    );
}

#[test]
fn a_plan_is_sited_as_its_row_is_on_the_day_asked() {
    let row = drafted(|draft| {
        draft.from_day_after = Some(DaySwitch::after(4, SpawnMode::TowardPlayer, None));
    });
    assert_eq!(a_plan_of(&row).spawn_mode_on(4), SpawnMode::Map);
    assert_eq!(a_plan_of(&row).spawn_mode_on(5), SpawnMode::TowardPlayer);
}

#[test]
fn a_plan_keeps_what_it_is_told_of_itself() {
    let mut plan = a_plan_of(&drafted(|_| {}));
    assert!(!plan.is_silent_from_dawn());
    assert!(!plan.comes_where_she_stands());
    assert_eq!(plan.first_comes_in(), 0.0);
    assert_eq!(plan.arrives_aged(), 0.0);
    assert_eq!(plan.mast_id(), "");
    assert_eq!(plan.gate(), None);
    plan.silence_from_dawn();
    plan.come_where_she_stands();
    plan.come_first_in(6.5);
    plan.arrive_aged(2.5);
    plan.stand_as_a_mast("mast_3");
    plan.stand_as_the_boom_of(GateId(3));
    assert!(plan.is_silent_from_dawn());
    assert!(plan.comes_where_she_stands());
    assert_eq!(plan.first_comes_in(), 6.5);
    assert_eq!(plan.arrives_aged(), 2.5);
    assert_eq!(plan.mast_id(), "mast_3");
    assert_eq!(plan.gate(), Some(GateId(3)));
}

#[test]
fn a_plan_stays_off_the_ground_it_is_told_to_for_the_seconds_it_is_told() {
    let mut plan = a_plan_of(&drafted(|_| {}));
    let stairs = Rect::new(10.0, 20.0, 30.0, 40.0);
    assert!(!plan.stays_off(stairs.center()));
    assert_eq!(plan.comes_after_it(), 0.0);
    plan.stay_off(stairs, 4.5);
    assert!(plan.stays_off(stairs.center()));
    assert!(!plan.stays_off(stairs.end() + Vec2::ONE));
    assert_eq!(plan.comes_after_it(), 4.5);
}

#[test]
fn a_plan_comes_again_on_its_clock_or_on_her_next_step_onto_its_ground() {
    let once = a_plan_of(&drafted(|_| {}));
    assert!(!once.repeats());
    assert_eq!(once.comes_again_every(), 0.0);

    let row = drafted(|draft| draft.repeat_every = 30.0);
    let mut clocked = a_plan_of(&row);
    assert!(clocked.repeats());
    assert_eq!(clocked.comes_again_every(), 30.0);
    clocked.come_again_every(12.0);
    assert_eq!(clocked.comes_again_every(), 12.0);
    clocked.come_again_every(0.0);
    assert!(!clocked.repeats());

    let mut stepped = a_plan_of(&drafted(|_| {}));
    assert!(!stepped.comes_whenever_she_steps_on_it());
    stepped.come_whenever_she_steps_on(Rect::new(0.0, 0.0, 10.0, 10.0));
    assert!(stepped.comes_whenever_she_steps_on_it());
    assert!(stepped.repeats(), "with no clock of its own");
    assert_eq!(stepped.comes_again_every(), 0.0);
}

#[test]
fn only_a_step_from_off_its_ground_onto_it_sends_a_fresh_one() {
    let (off, also_off) = (Vec2::new(-5.0, 5.0), Vec2::new(-6.0, 5.0));
    let (on, also_on) = (Vec2::new(5.0, 5.0), Vec2::new(6.0, 5.0));
    let mut plan = a_plan_of(&drafted(|_| {}));
    assert!(!plan.is_stepped_onto(off, on), "it has no such ground");
    plan.come_whenever_she_steps_on(Rect::new(0.0, 0.0, 10.0, 10.0));
    assert!(plan.is_stepped_onto(off, on));
    assert!(!plan.is_stepped_onto(on, also_on), "she stands on it still");
    assert!(!plan.is_stepped_onto(on, off));
    assert!(!plan.is_stepped_onto(off, also_off));
}

#[test]
fn a_plan_rests_for_what_its_clock_leaves_after_the_warning_and_the_time_it_lasts() {
    let resting = |every| {
        let row = drafted(|draft| {
            draft.warning = WarningSpec::lasting(3.0);
            draft.duration = 5.0;
            draft.repeat_every = every;
        });
        a_plan_of(&row).rests_for()
    };
    assert_eq!(resting(20.0), 12.0);
    assert_eq!(resting(6.0), 0.0);
    assert_eq!(resting(0.0), f64::INFINITY);
}

#[test]
fn a_beat_denies_only_what_both_its_ends_reach() {
    let yeller = row("homeless_yeller");
    let beat = [Vec2::ZERO, Vec2::new(100.0, 0.0)];
    let pacing = EventPlan::new(&yeller, beat[0], &beat);
    assert!(pacing.walks_a_beat());
    assert!(pacing.denies(Vec2::new(50.0, 0.0), 60.0));
    assert!(!pacing.denies(Vec2::new(10.0, 0.0), 60.0), "one end only");
    assert!(!pacing.denies(Vec2::new(90.0, 0.0), 60.0), "the other only");
    let standing = EventPlan::new(&yeller, beat[0], &[]);
    assert!(standing.denies(Vec2::new(10.0, 0.0), 60.0));
}

#[test]
fn a_plan_of_what_stands_already_keeps_its_row_wherever_it_is_moved() {
    let lattice = seven_up_six_across();
    let catalogue = rows_on(&lattice);
    let (up, across) = (a_road_tile(&lattice, true), a_road_tile(&lattice, false));
    // The roadblock is fitted to the narrow street where a plan of its own is made there.
    let roadblock = catalogue.by_id("roadblock").expect("a row");
    assert!(!Rc::ptr_eq(
        EventPlan::new(&roadblock, across, &[]).row(),
        &roadblock
    ));
    let mut stands = EventPlan::as_it_stands(&roadblock, across, Vec2::UP);
    assert!(Rc::ptr_eq(stands.row(), &roadblock));
    assert_eq!(stands.placed_at(), across);
    assert_eq!(stands.faces(), Vec2::UP);
    stands.came_at(up);
    stands.came_at(across);
    assert!(Rc::ptr_eq(stands.row(), &roadblock));
}

/// The middle of the box where the first streets past the map's edge cross, on the game's blocks.
fn in_a_junction() -> Vec2 {
    let lattice = the_lattice();
    let (up, across) = (lattice.up(), lattice.across());
    px_at(
        &lattice,
        up.start_of(1) as f64 + up.width() as f64 * 0.5,
        across.start_of(1) as f64 + across.width() as f64 * 0.5,
    )
}

#[test]
fn a_plan_turned_after_its_ground_was_asked_shuts_and_covers_the_ground_it_turned_to() {
    let at = in_a_junction();
    let turned_to = |way: Vec2| {
        let mut van = a_plan("moving_van", at);
        van.face(way);
        (van.shut_ground().clone(), van.body_ground().clone())
    };
    let (along, down) = (turned_to(Vec2::RIGHT), turned_to(Vec2::DOWN));
    assert_ne!(along.0, down.0);
    assert_ne!(along.1, down.1);
    let mut van = a_plan("moving_van", at);
    van.face(Vec2::RIGHT);
    assert_eq!((van.shut_ground(), van.body_ground()), (&along.0, &along.1));
    van.face(Vec2::DOWN);
    assert_eq!((van.shut_ground(), van.body_ground()), (&down.0, &down.1));
}

/// The crash is solid in pieces: a siting keeps clear of all the ground from one car's far end to the other's, and no
/// one of its bodies reaches as far from its own middle.
#[test]
fn a_crash_in_pieces_obstructs_further_than_any_of_its_bodies_reaches() {
    let crash = row("car_accident");
    assert!(crash.body().declared_pieces().len() > 1, "it is in pieces");
    let plan = EventPlan::new(&crash, Vec2::new(4000.0, 4000.0), &[]);
    assert_eq!(plan.obstructs_within(), crash.obstructs_within());
    assert_eq!(plan.solid_reach(), crash.body().solid_reach());
    assert!(plan.obstructs_within() > plan.solid_reach());
}

/// What the day keeps between two events is measured to the nearest part of either: where each stands, or the walk
/// it makes, from whichever side is nearer.
#[test]
fn the_gap_between_two_plans_is_to_the_nearest_of_their_places_and_walks() {
    let stall = row("market_stall");
    let stands = |x, y| EventPlan::new(&stall, Vec2::new(x, y), &[]);
    let walks = |from: Vec2, to: Vec2| EventPlan::new(&stall, from, &[from, to]);
    let (one, other) = (stands(100.0, 100.0), stands(100.0, 340.0));
    assert_eq!(one.gap_to(&other), 240.0);
    // A walk past it is as near as it comes to it, asked from either.
    let past = walks(Vec2::new(0.0, 140.0), Vec2::new(400.0, 140.0));
    assert_eq!(one.gap_to(&past), 40.0);
    assert_eq!(past.gap_to(&one), 40.0);
    // Of two walks, an end of either against the other.
    let along = walks(Vec2::new(0.0, 0.0), Vec2::new(400.0, 0.0));
    let ends_beside = walks(Vec2::new(200.0, 900.0), Vec2::new(200.0, 30.0));
    assert_eq!(along.gap_to(&ends_beside), 30.0);
    assert_eq!(ends_beside.gap_to(&along), 30.0);
}

/// Carried from `tests/test_events_costs.gd`: nothing else stands in the whole field of what ends the day, but for two:
/// what pursues her, whose field follows her and can be kept clear nowhere, and what was placed as a wall.
#[test]
fn a_deadly_event_keeps_its_field_clear_unless_it_pursues_or_is_a_wall() {
    let (pursuer, standing) = (row("alley_robbery"), row("reversing_lorry"));
    assert!(pursuer.ends_the_day() && pursuer.pursues());
    assert!(standing.ends_the_day() && !standing.pursues());
    let keeps = |row: &Rc<EventDef>, role| {
        let mut plan = EventPlan::new(row, HERE, &[]);
        plan.give_role(role);
        plan.keeps_its_field_clear()
    };
    assert!(!keeps(&pursuer, BlockerRole::Friction));
    assert!(keeps(&standing, BlockerRole::Friction));
    assert!(!keeps(&standing, BlockerRole::Wall));
}
