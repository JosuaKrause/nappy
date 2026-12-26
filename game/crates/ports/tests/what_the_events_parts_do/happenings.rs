//! ResistanceHappenings: the market, the raid, the park, the column.
use base::*;
use facts::*;
use ports::*;
use rows::*;
use std::rc::Rc;

pub struct Happenings {
    day: i64,
    column_owed: bool,
    raid: Vec<EventId>,
    vans: Vec<Vec2>,
    warned: Option<WarningId>,
    warned_going: f64,
}
impl Happenings {
    /// `board_up()`: the block's arc goes on now, its front is boarded, its stalls are taken away.
    fn board_up(
        &mut self,
        block: Cell,
        frontage: Rect,
        around: &mut AroundHer<'_>,
        sender: &mut dyn SendsToHer,
    ) -> bool {
        let city = around.on.ground.city().expect("a city");
        let plans = city.map.plans_by_block();
        if !around.run.attempt_spend_mut().block_arcs_mut().advance_now(
            plans,
            block,
            self.day,
            BlockPurpose::BoardedUp,
            BlockCause::Scheduled,
            around.trace,
        ) {
            return false;
        }
        sender.ask(
            SendAsk::TheGroundRound(frontage.center(), frontage.size.length() * 0.5),
            around,
        );
        for plan in around.on.plans.ids().to_vec() {
            let (it, today) = (around.on.plans.plan(plan), around.on.plans.today(plan));
            if today.is_spent()
                || !it.is_placed()
                || it.row_id() != "market_stall"
                || !frontage.has_point(it.placed_at())
            {
                continue;
            }
            let live = around
                .events
                .ids()
                .iter()
                .copied()
                .find(|id| around.events.now(*id).is_some_and(|e| e.plan == Some(plan)));
            if let Some(id) = live {
                around
                    .events
                    .tell(&mut around.on, Some(around.her), id, EventWord::TakeAway)
            } else {
                around.on.plans.today_mut(plan).spend();
                around.on.ground.release(BodyOwner::Plan(plan));
            }
        }
        true
    }
    /// `_maybe_raid()`.
    fn raid(&mut self, door: Vec2, around: &mut AroundHer<'_>) {
        let van = around.rows.by_id("night_raid").expect("a row");
        let asked = StartAsk {
            her: around.her.place,
            drawing: rows::event_boxes::footprint_of(around.sizes, &van),
            mover: None,
            in_sight: false,
        };
        let sight = Sight {
            world: &*around.on.ground,
            view: around.view,
        };
        if self.vans.iter().any(|at| {
            !around
                .starts
                .allows(sight, &[StartRule::DrawingOffTheView], &asked, *at)
        }) {
            return;
        }
        for at in self.vans.clone() {
            let id = around
                .events
                .spawn(&mut around.on, &Spawn::at(&van, at, Vec2::new(1.0, 0.0)));
            self.raid.push(id)
        }
        around
            .on
            .told
            .push(Told::ScarLeft(rows::picture_names::SEALED_DOOR_SCAR, door));
    }
    /// `take_the_park()`.
    fn take_the_park(&mut self, park: Cell, around: &mut AroundHer<'_>, cordon: &mut dyn Cordon) {
        let shut = around.reach.shut().to_vec();
        cordon.go_up(around.on.ground.city().expect("a city"), park, &shut);
    }
    /// `_send_the_column()`.
    fn send_the_column(&mut self, lane: Vec2, going: f64, around: &mut AroundHer<'_>) {
        let row = around.rows.by_id("military_convoy").expect("a row");
        let place = Vec2::new(lane.x(), around.her.place.y() - going * 900.0);
        self.warned_going = going;
        let id = around.warnings.put_up(Warned {
            logged_name: row.id().to_owned(),
            row,
            is_the_pelican: false,
            by: WarnedBy::Resistance,
            way: ComesBy::ItsLane {
                lane,
                going: Vec2::new(0.0, going),
                low: 16.0,
                high: 9000.0,
            },
            place,
            her: around.her.place,
            along: None,
        });
        self.warned = Some(id);
        self.column_owed = false;
    }
}
impl OwnsWarnings for Happenings {
    fn comes(&mut self, w: &Warned, _: WarningId, around: &mut AroundHer<'_>) -> Comes {
        let mut ids = Vec::new();
        for i in 0..tuning::COLUMN_TRUCKS {
            let from = Vec2::new(
                w.place.x(),
                w.place.y() - self.warned_going * tuning::COLUMN_SPACING * i as f64,
            );
            ids.push(around.events.spawn(
                &mut around.on,
                &Spawn {
                    route: vec![from, w.place],
                    was_warned: true,
                    ..Spawn::at(&w.row, from, Vec2::new(0.0, self.warned_going))
                },
            ));
        }
        Comes::Came(ids)
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) {
        self.column_owed = true
    }
}
