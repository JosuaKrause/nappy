//! Nobody stands where a parked vehicle is drawn over him.
//!
//! Replaces `src/events/model/street_rules/in_view_rule.gd`. The candidate gives way whichever of the two it is, since
//! nothing placed is moved. Whoever walks is not judged.

use super::{Asked, Rule};
use facts::{CityNow, DrawnBox};
use ports::DrawnBoxes;
use std::rc::Rc;

pub(crate) struct NobodyHidden(pub(crate) Rc<dyn DrawnBoxes>);

impl NobodyHidden {
    fn hides_somebody(&self, asked: &Asked<'_>, vehicle: &DrawnBox) -> bool {
        let (boxes, city): (_, CityNow<'_>) = (&self.0, asked.city);
        asked.among.reads.iter().any(|read| {
            let plan = &read.plan;
            if !plan.is_placed() {
                return false;
            }
            let reach = *read
                .people_reach
                .get_or_init(|| boxes.people_reach(&city, plan));
            reach.has_area()
                && reach.intersects(vehicle.bounds())
                && read
                    .people
                    .get_or_init(|| boxes.people_of(&city, plan))
                    .iter()
                    .any(|person| person.is_hidden_by(vehicle))
        })
    }
}

impl Rule for NobodyHidden {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (boxes, city, plan) = (&self.0, asked.city, &asked.candidate.plan);
        if !plan.is_placed() {
            return true;
        }
        let vehicle = boxes.vehicle_of(&city, plan);
        if vehicle.is_some_and(|vehicle| self.hides_somebody(asked, &vehicle)) {
            return false;
        }
        let reach = boxes.people_reach(&city, plan);
        if !reach.has_area() {
            return true;
        }
        let near: Vec<&DrawnBox> = asked
            .among
            .reads
            .iter()
            .filter(|read| read.plan.is_placed())
            .filter_map(|read| {
                read.vehicle
                    .get_or_init(|| boxes.vehicle_of(&city, &read.plan))
                    .as_ref()
            })
            .filter(|vehicle| vehicle.bounds().intersects(reach))
            .collect();
        near.is_empty()
            || !boxes
                .people_of(&city, plan)
                .iter()
                .any(|person| near.iter().any(|vehicle| person.is_hidden_by(vehicle)))
    }
}

#[cfg(test)]
mod tests;
