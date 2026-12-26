//! MarbleDrawJob and RuledLocationGround against what `MakesTheDraw` hands over.
use base::*;
use facts::*;
use ports::*;
use rows::EventDef;
use std::rc::Rc;

pub struct Draw {
    judge: Box<dyn PlaceJudge>,
    open: Vec<LocationId>,
    rows: Vec<Rc<EventDef>>,
    laid: Vec<(LocationId, EventPlan)>,
}
impl Draw {
    /// `_begin_row()`: the open places by their weight for the row, ties by the unit's own order.
    fn ranked(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        book: &dyn PlaceBook,
    ) -> Vec<(f64, usize, LocationId)> {
        let mut out: Vec<_> = self
            .open
            .iter()
            .enumerate()
            .filter_map(|(i, id)| {
                let location = book.get(*id)?;
                Some((self.judge.scale(city, row, location), i, *id))
            })
            .collect();
        out.sort_by(|a, b| b.0.total_cmp(&a.0).then(a.1.cmp(&b.1)));
        out
    }
    /// `_ask()`: one look at one tile, until the step's time is over.
    fn work(
        &mut self,
        row: &Rc<EventDef>,
        at: LocationId,
        street: DrawnStreet<'_>,
        spent: &mut dyn FnMut() -> bool,
    ) -> Option<EventPlan> {
        let among: Vec<&EventPlan> = street
            .plans
            .ids()
            .iter()
            .map(|id| street.plans.plan(*id))
            .collect();
        let location = street.book.get(at)?;
        loop {
            if let Some(done) = self
                .judge
                .go_on_with_offer(street.city, row, location, &among)
            {
                return done;
            }
            if spent() {
                return None;
            }
        }
    }
    fn draw(&mut self, on: &mut GroundAndPlans<'_>, book: &mut dyn PlaceBook) -> Vec<PlanId> {
        let mut out = Vec::new();
        for id in self.open.clone() {
            let row = self.rows[0].clone();
            let plan = {
                let city = on.ground.city().expect("a city");
                let among: Vec<&EventPlan> =
                    on.plans.ids().iter().map(|id| on.plans.plan(*id)).collect();
                book.get(id)
                    .and_then(|l| self.judge.offer(city, &row, l, &among))
            };
            if let Some(plan) = plan {
                let p = on.lay(plan);
                book.record(id, Some(p));
                out.push(p)
            } else {
                book.record(id, None)
            }
        }
        out
    }
}
