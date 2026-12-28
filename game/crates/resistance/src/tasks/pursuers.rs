//! **Who comes after her for what she did**: a task's price is paid on the way out. He is warned of at the picture's edge
//! first and with nothing in the street, along a bearing that is fixed as the badge goes up, and is made just out of her
//! sight as its time is over, already chasing. Where no start has an open way at her he is owed: no badge, and looked for
//! again as she walks on, until the day is over.

use base::{Random, Vec2, angles, run_trace};
use facts::Mover;
use ports::{
    AroundHer, AskedAgain, Comes, ComesBy, FIGURE_RADIUS, Owed, Sight, Spawn, Start, StartAsk,
    StartRule, Warned, WarnedBy, WarningId,
};
use rows::EventDef;
use std::rc::Rc;

/// How many bearings above and below her are drawn.
const DRAWS: usize = 24;
/// How far either side of straight up or down a drawn bearing lies, in radians.
const CONE: f64 = angles::PI / 6.0;

/// What a start chosen a moment ago is still held to as he is made there. His way to her is not asked again, since a
/// chase finds its own way round.
const STILL_STANDS: [StartRule; 4] = [
    StartRule::OutOfSight,
    StartRule::LegalGround,
    StartRule::OffTheView,
    StartRule::ClearOfTheBoundary,
];

/// Somebody sent after her today.
struct Pursuer {
    row: Rc<EventDef>,
    /// She stands at a door on a house's front, so he comes from across the street where he can.
    at_a_front_door: bool,
    /// Who he is, for the log.
    who: &'static str,
    /// His badge while it is up.
    badge: Option<WarningId>,
    /// Where she stood as a start was last looked for.
    stood: Vec2,
    again: AskedAgain,
}

/// Everybody sent after her today, by the number the board has for each that is owed.
#[derive(Default)]
pub(super) struct Pursuers {
    sent: Vec<Pursuer>,
}

impl Pursuers {
    /// Sends `row` after her from where she is now.
    pub(super) fn send(
        &mut self,
        row: &Rc<EventDef>,
        at_a_front_door: bool,
        who: &'static str,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
    ) {
        let which = self.sent.len();
        self.sent.push(Pursuer {
            row: Rc::clone(row),
            at_a_front_door,
            who,
            badge: None,
            stood: around.her.place,
            again: AskedAgain::default(),
        });
        self.look_for_a_start(which, chance, around);
    }

    /// Puts his badge up, or owes him where there is no start.
    fn look_for_a_start(&mut self, which: usize, chance: &mut Random, around: &mut AroundHer<'_>) {
        let pursuer = &mut self.sent[which];
        let her = around.her.place;
        pursuer.stood = her;
        let Some(start) = start_for(pursuer, None, chance, around) else {
            pursuer.owe(which, around);
            return;
        };
        let bearing = (start.at - her).normalized();
        pursuer.badge = Some(around.warnings.put_up(Warned {
            row: Rc::clone(&pursuer.row),
            logged_name: pursuer.row.id().to_owned(),
            is_the_pelican: false,
            by: WarnedBy::Resistance,
            way: ComesBy::OutOfSight { start, bearing },
            place: start.at,
            her,
            along: None,
        }));
    }

    /// The time of his badge is over: he is made at the start it chose, or where that is none any more at another on its
    /// bearing first.
    pub(super) fn comes(
        &mut self,
        warned: &Warned,
        id: WarningId,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
    ) -> Comes {
        let pursuer = self.sent.iter_mut().find(|one| one.badge == Some(id));
        let (Some(pursuer), &ComesBy::OutOfSight { start, bearing }) = (pursuer, &warned.way)
        else {
            return Comes::Never;
        };
        pursuer.stood = around.her.place;
        let asked = StartAsk {
            mover: Some(ports::mover_for(&pursuer.row)),
            ..ask_for(pursuer, around)
        };
        let sight = Sight {
            world: &*around.on.ground,
            view: around.view,
        };
        let stands = around
            .starts
            .allows(sight, &STILL_STANDS[..1], &asked, start.at)
            && around
                .starts
                .allows(sight, &STILL_STANDS[1..], &asked, start.at);
        let start = if stands {
            Some(start)
        } else {
            start_for(pursuer, Some(bearing), chance, around)
        };
        let Some(start) = start else {
            return Comes::NotYet;
        };
        pursuer.badge = None;
        Comes::Came(vec![pursuer.arrive(start, around)])
    }

    /// His badge came down with nobody.
    pub(super) fn was_withdrawn(&mut self, id: WarningId, around: &mut AroundHer<'_>) {
        let which = self.sent.iter().position(|one| one.badge == Some(id));
        if let Some(which) = which {
            let pursuer = &mut self.sent[which];
            pursuer.badge = None;
            pursuer.owe(which, around);
        }
    }

    pub(super) fn search_again(
        &mut self,
        owed: &Owed,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
    ) {
        let which = owed.which as usize;
        if which < self.sent.len() {
            self.sent[which].again = owed.again;
            self.look_for_a_start(which, chance, around);
        }
    }
}

impl Pursuer {
    /// Owes him from where she stood as he was last looked for. It is said once.
    fn owe(&mut self, which: usize, around: &mut AroundHer<'_>) {
        let her = self.stood;
        if !self.again.was_refused() {
            let tile = run_trace::tile(around.on.ground.world_to_tile(her));
            let line = format!(
                "{} has no open way at her from out of her sight at {tile}; asked again as she walks on",
                self.row.id()
            );
            around.trace.note("ahead", line);
        }
        let owed = Owed {
            row: Rc::clone(&self.row),
            by: WarnedBy::Resistance,
            which: u32::try_from(which).expect("a few a day"),
            again: self.again,
        };
        around.warnings.owe(owed, her);
        self.again.refuse(her);
    }

    fn arrive(&self, start: Start, around: &mut AroundHer<'_>) -> facts::EventId {
        let (at, her) = (start.at, around.her.place);
        let world = &*around.on.ground;
        let is_clear = around
            .ways
            .clear_line(world, at, her, ports::mover_for(&self.row), &[]);
        let run = if start.across {
            "a walk at her from across the street"
        } else if !is_clear {
            "no clear run at her"
        } else if start.beside {
            "a clear run at her along her street, beside her"
        } else {
            "a clear run at her"
        };
        let line = format!(
            "task handed over: {} sent after her from {}, {}px off ({run})",
            self.who,
            run_trace::tile(world.world_to_tile(at)),
            base::words::fixed(her.distance_to(at), 0)
        );
        let asked = Spawn {
            route: vec![at],
            was_warned: true,
            ..Spawn::at(
                &self.row,
                at,
                facts::unplanned_heading(world, &self.row, at),
            )
        };
        let id = around.events.spawn(&mut around.on, &asked);
        around.trace.note("roll", line);
        id
    }
}

fn ask_for(pursuer: &Pursuer, around: &AroundHer<'_>) -> StartAsk {
    StartAsk {
        her: around.her.place,
        drawing: rows::event_boxes::arriving_footprint_of(around.sizes, &pursuer.row),
        mover: Some(Mover::on_foot(FIGURE_RADIUS)),
        in_sight: false,
    }
}

/// Where he starts: on the bearing his badge has, at a front door from across the street, else above or below her, which
/// is nearer than beside her, and along her own street last. The day's stream is drawn from only where the first two
/// gave nothing, and then for all the bearings at once.
fn start_for(
    pursuer: &Pursuer,
    bearing: Option<Vec2>,
    chance: &mut Random,
    around: &AroundHer<'_>,
) -> Option<Start> {
    let asked = ask_for(pursuer, around);
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    let starts = around.starts;
    if let Some(bearing) = bearing {
        let kept = starts.start_out_of_sight(sight, &asked, &[bearing], pursuer.at_a_front_door);
        if kept.is_some() {
            return kept;
        }
    }
    if pursuer.at_a_front_door {
        let at = starts.across_the_street(sight, &asked);
        if at != Vec2::INF {
            return Some(Start {
                at,
                clear: starts.allows(sight, &[StartRule::ClearRun], &asked, at),
                beside: false,
                across: true,
            });
        }
    }
    let half = |chance: &mut Random| {
        if chance.randf() < 0.5 { 1.0 } else { -1.0 }
    };
    let quarter = angles::PI / 2.0;
    let up = half(chance) * quarter;
    let mut bearings = vec![Vec2::RIGHT.rotated(up), Vec2::RIGHT.rotated(-up)];
    for _ in 0..DRAWS {
        let side = half(chance) * quarter;
        bearings.push(Vec2::RIGHT.rotated(side + chance.randf_range(-CONE, CONE)));
    }
    let along = half(chance);
    bearings.push(Vec2::new(along, 0.0));
    bearings.push(Vec2::new(-along, 0.0));
    starts.start_out_of_sight(sight, &asked, &bearings, false)
}

#[cfg(test)]
mod tests;
