use super::*;
use base::{Cell, GroundRule};

/// A picture's length, a tenth of the black's and no whole part of it.
const PICTURE: f64 = 0.04;

struct Walk {
    building: Building,
    doors: Doors,
    her: Vec2,
    told: Vec<Told>,
    is_chased: bool,
}

impl Walk {
    fn begun() -> Self {
        let building = Building::new(GroundRule::shipped());
        Self {
            doors: Doors::new(&building),
            her: building.start(),
            building,
            told: Vec::new(),
            is_chased: false,
        }
    }
    /// She stands at `her` for `seconds`, and is put wherever a door puts her.
    fn stand(&mut self, her: Vec2, seconds: f64) {
        self.her = her;
        for _ in 0..(seconds / PICTURE).ceil() as i64 {
            let before = self.told.len();
            self.doors.picture(
                &self.building,
                self.her,
                self.is_chased,
                PICTURE,
                &mut self.told,
            );
            if let Some(Told::CameThroughADoor { at, .. }) = self.told.get(before) {
                self.her = *at;
            }
        }
    }
    fn at_door(&self, id: &str) -> Vec2 {
        let tile = self.building.plan.door(id).expect("a door").tile;
        self.building.tile_to_world(tile)
    }
}

#[test]
fn a_door_puts_her_behind_the_other_one_in_the_black_and_the_picture_comes_back() {
    let mut walk = Walk::begun();
    let door = walk.at_door("hallway_second:left");
    walk.stand(door, 0.3);
    assert!(walk.told.is_empty(), "the screen is not black yet");
    assert!(walk.doors.black() > 0.8 && walk.doors.black() < 1.0);
    assert_eq!(walk.doors.lit_for(), Some(Part::HallwaySecond));
    walk.stand(door, 0.08);
    let out = walk.at_door("stairwell_left:landing_second");
    let came = Told::CameThroughADoor {
        at: out,
        look: Vec2::UP,
        black: 0.35,
    };
    assert_eq!(walk.told, vec![came]);
    assert_eq!(walk.doors.lit_for(), Some(Part::StairwellLeft));
    walk.stand(walk.her, 0.4);
    assert_eq!(walk.doors.black(), 0.0);
}

#[test]
fn the_door_she_came_out_of_takes_her_again_only_once_she_has_been_away() {
    let mut walk = Walk::begun();
    let door = walk.at_door("hallway_second:left");
    walk.stand(door, 0.8);
    let out = walk.her;
    walk.stand(out, 2.0);
    walk.stand(out + Vec2::new(0.0, 40.0), 0.1);
    walk.stand(out, 2.0);
    assert_eq!(walk.told.len(), 1, "she has not left its circle");
    walk.stand(out + Vec2::new(0.0, 60.0), 0.1);
    walk.stand(out, 0.8);
    assert_eq!(walk.told.len(), 2);
}

#[test]
fn with_somebody_after_her_the_door_takes_her_back_as_soon_as_she_turns_to_it() {
    for (is_chased, by, times) in [
        (true, Vec2::new(0.0, -2.0), 2),
        (false, Vec2::new(0.0, -2.0), 1),
        // Down the stairs is no turning back.
        (true, Vec2::new(0.0, 2.0), 1),
        // Nor is standing where she was put down.
        (true, Vec2::ZERO, 1),
    ] {
        let mut walk = Walk::begun();
        let door = walk.at_door("hallway_second:left");
        walk.stand(door, 0.8);
        walk.is_chased = is_chased;
        walk.stand(walk.her + by, 0.4);
        assert_eq!(walk.told.len(), times, "{is_chased} {by:?}");
    }
}

#[test]
fn the_exit_is_told_once_and_stays_black_until_it_is_cleared() {
    let mut walk = Walk::begun();
    let exit = walk.building.tile_to_world(walk.building.plan.exit);
    walk.stand(exit, 3.0);
    assert_eq!(walk.told, vec![Told::ReachedTheExit]);
    assert_eq!(walk.doors.black(), 1.0);
    walk.doors.clear();
    walk.stand(walk.building.start(), 0.4);
    assert_eq!(walk.doors.black(), 0.0);
}

#[test]
fn a_lost_section_begun_again_takes_her_through_no_door_she_was_on() {
    let mut walk = Walk::begun();
    walk.stand(walk.at_door("hallway_second:left"), 0.2);
    walk.doors.clear();
    walk.stand(walk.building.start(), 1.0);
    assert!(walk.told.is_empty());
    assert_eq!(walk.doors.black(), 0.0);
}

/// Every door leads somewhere, and the one behind it leads back: no flight and no sill that ends in nothing.
#[test]
fn every_door_leads_to_one_that_leads_back() {
    let building = Building::new(GroundRule::shipped());
    assert!(!building.plan.doors.is_empty());
    for door in &building.plan.doors {
        let other = building.plan.door(door.leads_to).expect(door.leads_to);
        assert_eq!(other.leads_to, door.id);
        let out = building.world_to_tile(building.comes_out_at(door));
        assert!(building.is_walkable(out), "{} into a wall", door.id);
        assert!(building.is_walkable(out + Cell::DOWN) || building.is_walkable(out + Cell::UP));
    }
}

#[test]
fn the_exits_black_runs_down_once_she_is_out_and_the_building_is_lent_no_more() {
    let mut walk = Walk::begun();
    let exit = walk.building.tile_to_world(walk.building.plan.exit);
    walk.stand(exit, 1.0);
    walk.doors.picture_outside(1.0);
    assert_eq!(walk.doors.black(), 1.0, "it stays until it is cleared");
    walk.doors.clear();
    walk.doors.picture_outside(0.175);
    assert_eq!(walk.doors.black(), 0.5);
    walk.doors.picture_outside(0.2);
    assert_eq!(walk.doors.black(), 0.0);
}

/// The old fade passes on what of a picture is left over, and nothing is left at the very end.
#[test]
fn a_black_that_ends_exactly_takes_her_through_at_the_next_picture_with_all_of_its_time() {
    let mut walk = Walk::begun();
    let door = walk.at_door("hallway_second:left");
    let mut picture = |delta| {
        walk.doors
            .picture(&walk.building, door, false, delta, &mut walk.told);
        (walk.told.len(), walk.doors.black())
    };
    assert_eq!(picture(0.35), (0, 1.0));
    let (told, black) = picture(0.175);
    assert_eq!((told, black), (1, 0.5));
}

#[test]
fn the_light_is_that_of_the_part_she_stands_in_from_the_first_picture_on() {
    let mut walk = Walk::begun();
    assert_eq!(walk.doors.lit_for(), Some(Part::HallwaySecond));
    let basement = walk
        .building
        .start_in("basement")
        .expect("a part of the building");
    walk.stand(basement, 0.1);
    assert_eq!(walk.doors.lit_for(), Some(Part::Basement));
}

/// The circle round where a door put her down is a tile and a half, and at the door on the masked man's stairs as much
/// more as she is put down below it.
#[test]
fn a_door_holds_until_she_is_past_its_circle() {
    for (from, to, radius) in [
        ("hallway_second:left", "stairwell_left:landing_second", 48.0),
        (
            "hallway_first:right",
            "stairwell_right:landing_first",
            106.0,
        ),
    ] {
        for (off, times) in [(radius - 1.0, 1), (radius + 1.0, 2)] {
            let mut walk = Walk::begun();
            walk.stand(walk.at_door(from), 0.8);
            let out = walk.her;
            walk.stand(out + Vec2::new(off, 0.0), 0.1);
            walk.stand(walk.at_door(to), 0.8);
            assert_eq!(walk.told.len(), times, "{to}: {off}");
        }
    }
}

/// With somebody after her the door takes her again while the picture is still coming back, and the black goes on from
/// where it is.
#[test]
fn a_door_that_takes_her_on_the_way_back_goes_to_black_from_there() {
    let mut walk = Walk::begun();
    walk.stand(walk.at_door("hallway_second:left"), 0.48);
    let lit = walk.doors.black();
    assert!(lit > 0.5 && lit < 1.0, "on its way back: {lit}");
    walk.is_chased = true;
    walk.stand(walk.her + Vec2::new(0.0, -2.0), PICTURE);
    let darker = walk.doors.black();
    assert!(darker > lit && darker < 1.0, "{lit} then {darker}");
}

#[test]
fn half_a_pixel_on_the_doors_own_tile_is_no_turning_back() {
    let mut walk = Walk::begun();
    walk.stand(walk.at_door("hallway_second:left"), 0.8);
    walk.is_chased = true;
    walk.stand(walk.her + Vec2::new(0.0, -0.5), 0.4);
    assert_eq!(walk.told.len(), 1);
}

/// Where she stands is where the door has put her, from that picture on: with somebody after her too, she has not stepped
/// from the door she went in at onto the one she came out of.
#[test]
fn with_somebody_after_her_standing_where_a_door_put_her_takes_her_nowhere() {
    let ids: Vec<&str> = Walk::begun()
        .building
        .plan
        .doors
        .iter()
        .map(|door| door.id)
        .collect();
    for id in ids {
        let mut walk = Walk::begun();
        walk.is_chased = true;
        walk.stand(walk.at_door(id), 0.8);
        walk.stand(walk.her, 1.0);
        assert_eq!(walk.told.len(), 1, "{id}");
    }
}

/// The light goes over in the picture that puts her down, under the black, and not one picture later.
#[test]
fn the_picture_that_puts_her_behind_a_door_is_lit_for_the_part_she_is_put_in() {
    let mut walk = Walk::begun();
    let door = walk.at_door("hallway_second:left");
    let mut lit = Vec::new();
    while walk.told.is_empty() {
        walk.doors
            .picture(&walk.building, door, false, PICTURE, &mut walk.told);
        lit.push(walk.doors.lit_for());
        assert!(lit.len() < 20, "no door took her");
    }
    assert_eq!(lit.pop(), Some(Some(Part::StairwellLeft)));
    assert!(lit.iter().all(|part| *part == Some(Part::HallwaySecond)));
}
