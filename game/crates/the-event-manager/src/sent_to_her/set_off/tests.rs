//! Which plans wait at a place, and how she has to come to one for its badge to go up.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;
use base::Rect;
use facts::EventPlan;
use ports::{EventsAtHand, Sight, StartAsk, StartRule};
use rows::PictureSizes;
use rows::picture_sizes::FigureBoxes;
use std::rc::Rc;

fn a_row(street: &Street, is_it: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
    let mut rows = street.rows.all().iter();
    rows.find(|row| is_it(row))
        .expect("a row of the catalogue")
        .clone()
}

fn waiting_at(street: &mut Street, row: &Rc<EventDef>, place: Vec2) -> PlanId {
    let plan = EventPlan::new(row, place, &[]);
    let id = street.plans.add(plan);
    street.events.may_set_off.push(id);
    id
}

#[test]
fn only_what_a_place_sets_off_waits_for_her() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    assert!(!row.is_set_off_by_a_place());
    let here = street.her.place;
    waiting_at(&mut street, &row, here);
    let mut set_off = SetOff::default();
    set_off.step(&mut street.around());
    assert!(street.warnings.badges().is_empty());
}

/// A plan that comes whenever she steps onto its ground, its ground round `place`.
fn stepped_onto(street: &mut Street) -> (PlanId, Vec2) {
    let row = a_row(street, |row| {
        row.is_set_off_by_a_place() && !row.comes_all_at_once()
    });
    let place = at(Cell::new(20, 2));
    let mut plan = EventPlan::new(&row, place, &[]);
    let door = Rect::at(
        at(Cell::new(10, 2)) - Vec2::new(16.0, 16.0),
        Vec2::new(32.0, 32.0),
    );
    plan.come_whenever_she_steps_on(door);
    let id = street.plans.add(plan);
    street.events.may_set_off.push(id);
    (id, door.center())
}

#[test]
fn one_she_steps_onto_the_ground_of_sends_each_time_and_lets_go_of_the_last() {
    let mut street = Street::new();
    let (id, door) = stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    let beside = door - Vec2::new(32.0, 0.0);
    for _ in 0..2 {
        street.her.place = beside;
        set_off.step(&mut street.around());
        street.her.place = door;
        set_off.step(&mut street.around());
        assert_eq!(set_off.warned, [id], "its badge is up");
        assert!(street.events.of_plan(id).is_none(), "the last is let go");
        let came = set_off.comes(id, &mut street.around());
        assert!(matches!(came, Comes::Came(_)), "{came:?}");
        assert!(street.events.of_plan(id).is_some());
    }
}

#[test]
fn one_set_down_on_its_ground_from_far_off_has_not_stepped_onto_it() {
    let mut street = Street::new();
    let (_, door) = stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    street.her.place = door - Vec2::new(100.0, 0.0);
    set_off.step(&mut street.around());
    street.her.place = door;
    set_off.step(&mut street.around());
    assert!(set_off.warned.is_empty());
}

#[test]
fn what_comes_all_at_once_is_warned_of_from_as_far_as_its_row_says() {
    let mut street = Street::new();
    let row = a_row(&street, |row| {
        row.is_set_off_by_a_place() && row.comes_all_at_once()
    });
    // With as much to draw as its crater and smoke, what is out of her sight with the way her view can come meanwhile
    // is past the row's own distance.
    let drawn = FigureBoxes {
        body: Rect::new(-60.0, -60.0, 120.0, 120.0),
        shadow: Rect::new(-8.0, -4.0, 16.0, 8.0),
    };
    let mut figures = base::OrderedMap::new();
    figures.insert(rows::event_def::Look::Explosion, vec![drawn, drawn]);
    street.sizes = PictureSizes::new(base::OrderedMap::new(), figures);
    let far = row.sets_off_within() + 8.0;
    let place = Vec2::new(street.her.place.x() + far, street.her.place.y());
    let id = waiting_at(&mut street, &row, place);
    let mut set_off = SetOff::default();
    set_off.step(&mut street.around());
    assert_eq!(set_off.warned, [id], "{far} px off");
}

#[test]
fn only_her_step_sends_him_not_standing_there_nor_coming_near_where_he_starts() {
    let mut street = Street::new();
    let (_, door) = stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    street.her.place = door;
    set_off.step(&mut street.around());
    set_off.step(&mut street.around());
    assert!(set_off.warned.is_empty(), "on it from the first step");
    street.her.place = at(Cell::new(19, 2));
    set_off.step(&mut street.around());
    assert!(
        set_off.warned.is_empty(),
        "beside his start and off the ground"
    );
}

/// Writes down how large each drawing is that a place is asked about.
struct Sizes(std::cell::RefCell<Vec<Vec2>>);

impl ports::WhereToStart for Sizes {
    fn allows(&self, _: Sight<'_>, _: &[StartRule], asked: &StartAsk, _: Vec2) -> bool {
        self.0.borrow_mut().push(asked.drawing.size);
        true
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        true
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        true
    }
    fn start_out_of_sight(
        &self,
        _: Sight<'_>,
        _: &StartAsk,
        _: &[Vec2],
        _: bool,
    ) -> Option<ports::Start> {
        None
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        Vec2::INF
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        Vec2::INF
    }
}

#[test]
fn a_badge_that_is_all_the_notice_waits_until_a_run_cannot_bring_its_place_into_sight() {
    let mut street = Street::new();
    let row = a_row(&street, |row| {
        row.is_set_off_by_a_place() && row.comes_all_at_once()
    });
    let id = waiting_at(&mut street, &row, at(Cell::new(20, 2)));
    let sizes = Sizes(std::cell::RefCell::default());
    let mut set_off = SetOff::default();
    let mut around = street.around();
    around.starts = &sizes;
    set_off.step(&mut around);
    set_off.comes(id, &mut around);
    let [before_the_badge, as_it_comes] = sizes.0.borrow()[..] else {
        panic!("asked twice: {}", sizes.0.borrow().len());
    };
    assert!(before_the_badge.x() > as_it_comes.x());
}

#[test]
fn each_plan_waits_once_however_long_she_walks() {
    let mut street = Street::new();
    stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    set_off.step(&mut street.around());
    set_off.step(&mut street.around());
    assert_eq!(set_off.waiting.len(), 1);
}
