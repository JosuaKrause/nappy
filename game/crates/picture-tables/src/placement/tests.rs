//! The boxes a placement asks about, on a hand-drawn street with the sizes the bake writes.

use super::*;
use base::{Cell, CitySizes, Json, StreetLattice};
use facts::map::city_draft::CityDraft;
use ports::FakeCity;
use rows::body_spec::Lie;
use rows::{EventCatalogue, EventDef};

/// A street running up the screen: a sidewalk, the road and a sidewalk, between houses.
fn a_street() -> FakeCity {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let rows = vec!["..====..########"; 48];
    let draft = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    FakeCity::new(draft.finish())
}

fn baked() -> Rc<PictureSizes> {
    let file = format!(
        "{}/../rows/data/picture_sizes.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let read = PictureSizes::read(&Json::parse(&text).expect("JSON"));
    Rc::new(read.expect("a whole table"))
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn row(id: &str) -> Rc<EventDef> {
    catalogue().by_id(id).expect("a row of the catalogue")
}

/// A plan of `row` standing on the curb lane of the western sidewalk, `down` tiles down the street.
fn standing(map: &FakeCity, id: &str, down: i32) -> EventPlan {
    let mut plan = EventPlan::new(&row(id), map.tile_to_world(Cell::new(1, down)), &[]);
    plan.face(Vec2::DOWN);
    plan
}

#[test]
fn a_van_parked_below_a_man_covers_him_and_one_above_him_does_not() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let blower = standing(&map, "leaf_blower", 20);
    let man = pictures.people_of(&map, &blower);
    let below = pictures
        .vehicle_of(&map, &standing(&map, "delivery_van", 22))
        .expect("a van has a picture");
    let above = pictures
        .vehicle_of(&map, &standing(&map, "delivery_van", 15))
        .expect("a van has a picture");
    assert_eq!(man.len(), 1);
    assert!(man[0].is_hidden_by(&below));
    assert!(!man[0].is_hidden_by(&above));
    assert!(pictures.vehicle_of(&map, &blower).is_none());
    let van = standing(&map, "delivery_van", 22);
    assert!(pictures.people_of(&map, &van).is_empty());
    let burnt = standing(&map, "burnt_out_car", 20);
    assert!(pictures.vehicle_of(&map, &burnt).is_some());
}

#[test]
fn somebody_at_a_filled_sidewalk_is_only_part_of_the_place() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let guests = pictures.people_of(&map, &standing(&map, "cafe_tables", 20));
    assert!(!guests.is_empty());
    assert!(guests.iter().all(|one| one.may_be_covered() == 0.5));
    let alone = pictures.people_of(&map, &standing(&map, "leaf_blower", 20));
    assert!(alone.iter().all(|one| one.may_be_covered() == 0.0));
}

#[test]
fn everybody_of_a_filled_sidewalk_has_a_box_of_his_own() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let mut most = 0;
    for def in catalogue().all() {
        if def.body().fills_as().is_empty() || def.moves() {
            continue;
        }
        let mut plan = EventPlan::new(def, map.tile_to_world(Cell::new(1, 20)), &[]);
        plan.face(Vec2::DOWN);
        let stance = BodyStance::of_plan(&map, &plan);
        let filling = stance.filling_picture().expect("a filled sidewalk");
        let found = pictures.people_of(&map, &plan);
        assert_eq!(found.len(), filling.people().len(), "{}", def.id());
        for (at, one) in found.iter().enumerate() {
            let another = found[at + 1..]
                .iter()
                .all(|next| next.bounds() != one.bounds());
            assert!(another, "{}: two of them in one box", def.id());
        }
        most = most.max(found.len());
    }
    assert!(most > 1, "no place with a second person was asked");
}

#[test]
fn a_persons_box_is_what_his_pictures_show_about_the_middle_of_the_place() {
    let map = a_street();
    let plan = standing(&map, "cafe_tables", 20);
    let stance = BodyStance::of_plan(&map, &plan);
    let filling = stance.filling_picture().expect("a filled sidewalk");
    let person = &filling.people()[0];
    // Each of his pictures holds another corner of one canvas; the box is round all of them.
    let pictures: base::OrderedMap<String, rows::picture_sizes::PictureSize> = person
        .pictures()
        .iter()
        .enumerate()
        .map(|(at, name)| {
            let size = rows::picture_sizes::PictureSize {
                native: Cell::new(60, 60),
                drawn: base::CellRect::new(10 + at as i32 * 3, 20 - at as i32 * 2, 8, 12),
            };
            (name.clone(), size)
        })
        .collect();
    let last = person.pictures().len() as i32 - 1;
    assert!(last > 0, "a person of one picture holds no union");
    let sizes = Rc::new(PictureSizes::new(pictures, Default::default()));
    let found = PlacementPictures::new(sizes).people_of(&map, &plan);
    let corner = stance.center() - person.middle() + Vec2::new(10.0, f64::from(20 - last * 2));
    let size = Vec2::new(f64::from(8 + last * 3), f64::from(12 + last * 2));
    assert_eq!(found[0].bounds(), Rect::at(corner, size));
    assert_eq!(found[0].sorts_at(), stance.center().y());
}

#[test]
fn a_guard_stands_at_each_post_and_sorts_at_his_own_feet() {
    let map = a_street();
    let plan = standing(&map, "roadblock", 20);
    let pictures = PlacementPictures::new(Rc::new(PictureSizes::default()));
    let guards = pictures.people_of(&map, &plan);
    let stance = BodyStance::of_plan(&map, &plan);
    let sides = plan.row().look().guard_sides().to_vec();
    assert_eq!(guards.len(), sides.len());
    for (guard, side) in guards.iter().zip(sides) {
        let feet = stance.center() + event_boxes::guard_post_offset(stance.lies_vertically(), side);
        assert_eq!(
            guard.bounds(),
            Rect::new(feet.x() - 17.0, feet.y() - 44.0, 34.0, 44.0)
        );
        assert_eq!(guard.sorts_at(), feet.y());
        assert_eq!(guard.may_be_covered(), 0.0);
    }
}

/// Where the picture of `plan`'s vehicle lies about the middle of its ground when its canvas is 44 by 90 px and its sheet
/// holds 30 by 80 of it from (2, 3), worked out from its way, the view that way is seen in, and `middle`.
fn parked_box_by_hand(plan: &EventPlan, facing: Vec2, middle: f64) -> (String, Rect) {
    // A plan's row carries the one vehicle that stands at its place.
    let [vehicle] = plan.row().body().vehicles() else {
        panic!("one vehicle a plan: {:?}", plan.row().body().vehicles());
    };
    let kit = VehicleKit::of(vehicle).expect("a vehicle of the kit");
    let across = plan.row().body().lies() == Lie::Across;
    let way = if across {
        ["north", "south"]
            .into_iter()
            .find(|way| kit.headings().contains(way))
            .expect("a wreck has an end")
    } else if facing == Vec2::RIGHT {
        "east"
    } else if facing == Vec2::LEFT {
        "west"
    } else if facing == Vec2::DOWN {
        "south"
    } else {
        "north"
    };
    let view = match way {
        "south" => "front",
        "north" => "back",
        _ => "side",
    };
    let toward = if across { Vec2::DOWN } else { facing };
    let line = VehicleFootprint::of(kit.name()).southern_reach(toward);
    let margin = kit.canvas_margins().get(&view).copied().unwrap_or(0.0);
    let corner = Vec2::new(middle, line + margin) - Vec2::new(22.0, 90.0);
    let shown = Rect::at(corner + Vec2::new(2.0, 3.0), Vec2::new(30.0, 80.0));
    (kit.body(way), shown)
}

fn one_picture(name: &str) -> Rc<PictureSizes> {
    let size = rows::picture_sizes::PictureSize {
        native: Cell::new(44, 90),
        drawn: base::CellRect::new(2, 3, 30, 80),
    };
    let pictures = [(name.to_owned(), size)].into_iter().collect();
    Rc::new(PictureSizes::new(pictures, Default::default()))
}

#[test]
fn a_standing_vehicle_is_covered_by_what_its_sheet_holds_of_the_way_it_stands() {
    let map = a_street();
    // Every row with a vehicle to itself, so that each way's own room under its picture is asked for.
    let mut asked = 0;
    for def in catalogue().all() {
        let id = def.id();
        if def.moves() || def.body().vehicles().is_empty() {
            continue;
        }
        asked += 1;
        for facing in [Vec2::RIGHT, Vec2::DOWN, Vec2::LEFT, Vec2::UP] {
            let mut plan = standing(&map, id, 20);
            plan.face(facing);
            let stance = BodyStance::of_plan(&map, &plan);
            let (picture, shown) = parked_box_by_hand(&plan, facing, 0.0);
            let found = PlacementPictures::new(one_picture(&picture))
                .vehicle_of(&map, &plan)
                .expect("a van has a picture");
            let expected = Rect::at(stance.center() + shown.position, shown.size);
            assert_eq!(found.bounds(), expected, "{id} {facing:?}");
            assert_eq!(found.sorts_at(), stance.center().y());
            assert_eq!(found.may_be_covered(), 0.0);
        }
    }
    assert!(asked >= 5);
}

#[test]
fn a_van_backed_into_a_house_stands_with_its_nose_at_the_curb() {
    let map = a_street();
    for facing in [Vec2::LEFT, Vec2::RIGHT] {
        let at = map.tile_to_world(Cell::new(6, 12));
        let mut plan = EventPlan::new(&row("reversing_lorry"), at, &[]);
        plan.face(facing);
        let stance = BodyStance::of_plan(&map, &plan);
        let house = stance.backs_in_over();
        assert!(house.has_area(), "the van backs into the house east of it");
        let half = VehicleFootprint::of(plan.row().body().vehicles()[0]).half_length(false);
        let middle = if facing == Vec2::LEFT {
            house.position.x() + half
        } else {
            house.end().x() - half
        };
        assert!(middle != 0.0);
        let (picture, shown) = parked_box_by_hand(&plan, facing, middle);
        let found = PlacementPictures::new(one_picture(&picture))
            .vehicle_of(&map, &plan)
            .expect("a van has a picture");
        assert_eq!(found.bounds().position, stance.center() + shown.position);
    }
}

#[test]
fn whoever_is_the_event_or_stands_at_its_thing_covers_what_his_row_draws() {
    let map = a_street();
    let sizes = baked();
    let pictures = PlacementPictures::new(Rc::clone(&sizes));
    let somebody = [
        Look::Busker,
        Look::LeafBlower,
        Look::PosterCrew,
        Look::PosterCrewSquare,
        Look::FoodCart,
        Look::Robber,
        Look::ChargingDog,
        Look::Protest,
        Look::Firefight,
    ];
    for look in somebody {
        let mut met = 0;
        for def in catalogue().all() {
            if def.look().picture() != look || def.moves() {
                continue;
            }
            let mut plan = EventPlan::new(def, map.tile_to_world(Cell::new(1, 20)), &[]);
            plan.face(Vec2::DOWN);
            let stance = BodyStance::of_plan(&map, &plan);
            let own = event_boxes::drawn_box_of(&sizes, plan.row(), stance.lies_vertically());
            let found = pictures.people_of(&map, &plan);
            let id = def.id();
            assert_eq!(found.len(), 1, "{id}");
            let covered = Rect::at(stance.center() + own.position, own.size);
            assert_eq!(found[0].bounds(), covered, "{id}");
            assert_eq!(found[0].sorts_at(), stance.center().y(), "{id}");
            assert_eq!(found[0].may_be_covered(), 0.0, "{id}");
            met += 1;
        }
        assert!(met > 0, "no standing row is drawn as {}", look.name());
    }
    // A barrier with a guard posted has a man at each of its sides.
    for def in catalogue().all() {
        let posted = [Look::Roadblock, Look::ClosingRoadblock].contains(&def.look().picture());
        if !posted || def.moves() {
            continue;
        }
        let plan = EventPlan::new(def, map.tile_to_world(Cell::new(1, 20)), &[]);
        let guards = pictures.people_of(&map, &plan);
        assert_eq!(guards.len(), def.look().guard_sides().len(), "{}", def.id());
    }
}

#[test]
fn a_crash_covers_the_run_it_shuts_and_sorts_at_its_lower_end() {
    let map = a_street();
    let plan = standing(&map, "car_accident", 20);
    let sizes = baked();
    let stance = BodyStance::of_plan(&map, &plan);
    let run = event_boxes::drawn_box_of(&sizes, plan.row(), stance.lies_vertically());
    let found = PlacementPictures::new(sizes)
        .vehicle_of(&map, &plan)
        .expect("a crash covers");
    assert_eq!(
        found.bounds(),
        Rect::at(stance.center() + run.position, run.size)
    );
    assert_eq!(found.sorts_at(), found.bounds().end().y());
    assert_eq!(found.may_be_covered(), 0.0);
}

#[test]
fn whoever_walks_is_not_meant() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let from = map.tile_to_world(Cell::new(1, 20));
    let walker = EventPlan::new(
        &row("homeless_yeller"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(!walker.stands_still());
    assert!(pictures.people_of(&map, &walker).is_empty());
    assert_eq!(pictures.people_reach(&map, &walker), Rect::default());
    // A van on its way somewhere covers nothing that a placement can ask about.
    let driving = EventPlan::new(
        &row("delivery_van"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(pictures.vehicle_of(&map, &driving).is_none());
    let walking_guard = EventPlan::new(
        &row("roadblock"),
        from,
        &[from, from + Vec2::new(0.0, 200.0)],
    );
    assert!(pictures.people_of(&map, &walking_guard).is_empty());
    assert_eq!(pictures.people_reach(&map, &walking_guard), Rect::default());
    // A thing that stands with nobody at it says so before anything of it is worked out.
    let van = standing(&map, "delivery_van", 20);
    assert_eq!(pictures.people_reach(&map, &van), Rect::default());
}

#[test]
fn every_person_is_inside_the_box_his_plan_says_its_people_are_in() {
    let map = a_street();
    let pictures = PlacementPictures::new(baked());
    let mut with_people = 0;
    for def in catalogue().all() {
        let mut plan = EventPlan::new(def, map.tile_to_world(Cell::new(1, 20)), &[]);
        plan.face(Vec2::DOWN);
        let reach = pictures.people_reach(&map, &plan);
        let people = pictures.people_of(&map, &plan);
        with_people += i32::from(!people.is_empty());
        if people.is_empty() {
            continue;
        }
        assert_eq!(reach, plan.bounds().grow(64.0), "{}", def.id());
        for person in people {
            let inner = person.bounds();
            assert_eq!(reach.merge(inner), reach, "{}", def.id());
        }
    }
    assert!(with_people > 8, "the rows with somebody were not asked");
}
