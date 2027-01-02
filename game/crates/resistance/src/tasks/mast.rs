//! **Day 11's mast**: she goes to the foot of a loudspeaker mast and silences it for the rest of the run. One that stands
//! near the mark she read is drawn, a nearer one likelier; where none does, one more goes up there. **Any live mast
//! answers the task**, the one she is at before the one she was sent to.

use super::arrow::{Arrow, Place, PointedAt, Target};
use super::contact::{self, Touch};
use super::near::{self, Circle};
use super::{Lent, OnOffer, REACH, Task, mark, way};
use base::{Cell, Random, TileType, Vec2, floats::maxf, run_trace, tuning, words};
use facts::{CityNow, EventPlan, PlanId, PlanToday, WorldMap, mark_reach};
use ports::{AroundHer, EventWord, SendAsk, Sent, StartRule, WayOnFoot};
use rows::event_rules::SILENCED_MAST;
use rows::resistance_steps::Step;

/// The tiles beside a foot, in the order they are asked for one she touches it from.
const SIDES: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

#[derive(Default)]
pub(super) struct Mast {
    arrow: Arrow,
    /// The step's number, and the mast that a touch silences.
    index: i64,
    sent_to: Option<PlanId>,
    /// The kind of way that leads to it, and so to every other the arrow may point at.
    by: WayOnFoot,
    /// Where it stands, as the arrow moves it.
    foot: Vec2,
}

/// A mast that answers the task, and the ground beside its foot she touches it from.
struct Offered {
    plan: PlanId,
    foot: Vec2,
    beside: Vec<Cell>,
}

impl Task for Mast {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        self.index = step.index;
        let (plan, ground) = way::openly_first(|by| {
            self.by = by;
            a_way_leads_to_one(step.index, mark, by, lent)
        })?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        self.foot = around.on.plans.plan(plan).placed_at();
        self.sent_to = Some(plan);
        self.arrow = Arrow::at(Target::Mast(plan));
        let lattice = around.on.ground.city()?.map.lattice();
        let (touch, reach) = contact::of_a_place(step, around.rows.mast().as_deref(), lattice);
        debug_assert_eq!(touch, Touch::Near);
        let at = self.foot;
        Some(OnOffer::of_a_place(step.clone(), at, ground, touch, reach))
    }

    fn step(&mut self, delta: f64, offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
        let mut arrow = std::mem::take(&mut self.arrow);
        arrow.choose_in_time(delta, self, lent);
        arrow.sweep_on(self, lent);
        self.go_with_her(&mut arrow, lent);
        self.arrow = arrow;
        offer.at = self.foot;
    }

    fn done(&mut self, _: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        if let Some(plan) = self.sent_to {
            silence(plan, lent.around);
        }
    }
}

impl Mast {
    /// The mast within touch of her is the one a touch silences, however the arrow last chose.
    fn go_with_her(&mut self, arrow: &mut Arrow, lent: &mut Lent<'_, '_, '_>) {
        let her = lent.around.her.place;
        let reach = reach_of(lent.around);
        if self.foot.distance_to(her) <= reach {
            return;
        }
        let plans = &*lent.around.on.plans;
        let near: Vec<PlanId> = plans
            .ids()
            .iter()
            .copied()
            .filter(|&id| {
                // Farther than any reach, for one that has no place.
                let at = plans.plan(id).placed_at();
                Some(id) != self.sent_to && at.distance_to(her) <= reach
            })
            .collect();
        let there = near
            .into_iter()
            .find_map(|id| offered(id, WayOnFoot::AlongARoad, lent.around));
        if let Some(mast) = there {
            arrow.point_at(&place_of(&mast, reach), self, lent);
        }
    }
}

impl PointedAt for Mast {
    fn places(&self, lent: &mut Lent<'_, '_, '_>) -> Vec<Place> {
        let reach = reach_of(lent.around);
        let masts = all_offered(self.by, lent.around);
        masts.iter().map(|mast| place_of(mast, reach)).collect()
    }

    fn own(&self) -> Option<Target> {
        self.sent_to.map(Target::Mast)
    }

    fn is_there(&self, _: Target, _: &Lent<'_, '_, '_>) -> bool {
        // A mast stands where it stands all day.
        true
    }

    /// **The task goes with the arrow**, so a mast is asked like any place she is sent to.
    fn may_point_at(&mut self, place: &Place, lent: &mut Lent<'_, '_, '_>) -> bool {
        let Target::Mast(plan) = place.target else {
            return false;
        };
        // One she is at is the task's however she came to it.
        let is_at_it = place.at.distance_to(lent.around.her.place) <= place.reach;
        let by = if is_at_it {
            WayOnFoot::AlongARoad
        } else {
            self.by
        };
        let Some(mast) = offered(plan, by, lent.around) else {
            return false;
        };
        let is_open = mast
            .beside
            .iter()
            .any(|&side| can_be_sent_to(side, by, lent));
        if is_open {
            self.sent_to = Some(plan);
            self.foot = place.at;
        }
        is_open
    }

    fn index(&self) -> i64 {
        self.index
    }
}

fn place_of(mast: &Offered, reach: f64) -> Place {
    Place {
        target: Target::Mast(mast.plan),
        at: mast.foot,
        reach,
        beat: Vec::new(),
    }
}

/// How far from a foot a touch counts.
fn reach_of(around: &AroundHer<'_>) -> f64 {
    let pole = around.rows.mast().map_or(0.0, |mast| mast.solid_reach());
    contact::body_reach(pole, REACH)
}

fn can_be_sent_to(tile: Cell, by: WayOnFoot, lent: &mut Lent<'_, '_, '_>) -> bool {
    lent.ways.lead_to(
        tile,
        by,
        &mut |around| is_open(around, tile),
        lent.around,
        lent.task.confirms,
    )
}

fn is_open(around: &AroundHer<'_>, tile: Cell) -> bool {
    let at = around.on.ground.tile_to_world(tile);
    mark::is_open(around, &StartRule::CONTACT_GROUND, at)
}

/// Every mast that answers the task today and a way of the kind `by` leads to, in the day's order.
fn all_offered(by: WayOnFoot, around: &AroundHer<'_>) -> Vec<Offered> {
    let ids = around.on.plans.ids();
    ids.iter()
        .filter_map(|&id| offered(id, by, around))
        .collect()
}

/// The plan `id` where it is a live mast with ground beside its foot she can walk to, off the home block and off every
/// closed street. The pole is a body, so it is touched from beside it and never from its own tile.
fn offered(id: PlanId, by: WayOnFoot, around: &AroundHer<'_>) -> Option<Offered> {
    let plans = &*around.on.plans;
    let (plan, today): (&EventPlan, &PlanToday) = (plans.plan(id), plans.today(id));
    if !today.is_a_live_mast(plan) || !plan.is_placed() {
        return None;
    }
    let city = around.on.ground.city()?;
    let foot = city.world_to_tile(plan.placed_at());
    if city.today.is_closed(foot) || city.map.is_on_home_block(foot) {
        return None;
    }
    let beside: Vec<Cell> = SIDES
        .into_iter()
        .map(|side| foot + side)
        .filter(|&tile| is_open(around, tile) && around.reach.reaches(tile, by))
        .collect();
    (!beside.is_empty()).then(|| Offered {
        plan: id,
        foot: plan.placed_at(),
        beside,
    })
}

/// The mast of the task and the tile beside it she is sent to, once a way of the kind `by` is confirmed to that.
fn a_way_leads_to_one(
    index: i64,
    mark: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(PlanId, Cell)> {
    let (plan, ground) = near_the_mark(mark, by, lent)?;
    let stands = lent.ways.lead_to(
        ground,
        by,
        &mut |around| mark::nothing_stands_on(around, ground),
        lent.around,
        lent.task.confirms,
    );
    if !stands {
        let tile = run_trace::tile(ground);
        let line = format!(
            "step {index}: no way stands to {tile} over ground that has drawn; it has no place"
        );
        lent.around.trace.note("contact", line);
    }
    stands.then_some((plan, ground))
}

/// The mast of the task whose mark she has just read at `mark`, and the tile beside it she is sent to.
fn near_the_mark(mark: Vec2, by: WayOnFoot, lent: &mut Lent<'_, '_, '_>) -> Option<(PlanId, Cell)> {
    let radius = mark_reach(lent.around.on.ground.city()?.map.lattice());
    near::draw_the_ground(radius, lent);
    let masts = all_offered(by, lent.around);
    let circle = Circle::round_her(lent.around);
    let near: Vec<(PlanId, Cell)> = masts
        .iter()
        .map(|mast| (mast.plan, mast.beside[0]))
        .filter(|(_, beside)| circle.has(beside))
        .collect();
    if !near.is_empty() {
        return Some(drawn_by_nearness(&near, lent.chance, lent.around));
    }
    if let Some(added) = put_one_up(&circle, mark, (radius, by), lent) {
        return Some(added);
    }
    let stand_in = nearest_confirmed(&masts, mark, by, lent);
    let how_far = stand_in.map_or_else(
        || "none".to_owned(),
        |(plan, _)| {
            let foot = lent.around.on.plans.plan(plan).placed_at();
            let away = words::fixed(foot.distance_to(mark), 0);
            format!("{away}px from the mark")
        },
    );
    let radius = words::fixed(radius, 0);
    let line = format!(
        "no mast stands where a path reaches the {radius}px circle round her and none could be put up; the nearest live one a way is confirmed to is {how_far}"
    );
    lent.around.trace.note("contact", line);
    let stand_in = stand_in?;
    // The one of one is drawn too, so the day's stream goes on as after any other.
    Some(drawn_by_nearness(&[stand_in], lent.chance, lent.around))
}

/// One of `masts`, each as likely as the square of its distance from her is small. One she stands beside is no nearer than
/// a tile.
fn drawn_by_nearness(
    masts: &[(PlanId, Cell)],
    chance: &mut Random,
    around: &AroundHer<'_>,
) -> (PlanId, Cell) {
    let her = around.her.place;
    let mut weights = Vec::new();
    let mut total = 0.0;
    for &(_, beside) in masts {
        let at = around.on.ground.tile_to_world(beside);
        let far = maxf(her.distance_to(at), tuning::TILE_SIZE as f64);
        let weight = 1.0 / (far * far);
        weights.push(weight);
        total += weight;
    }
    let mut left = chance.randf() * total;
    let mut chosen = masts[0];
    for (&mast, weight) in masts.iter().zip(weights) {
        chosen = mast;
        left -= weight;
        if left < 0.0 {
            break;
        }
    }
    chosen
}

/// The live mast nearest the mark that a way is confirmed to, wherever it stands: the nearest first, each by all the
/// tiles she touches it from.
fn nearest_confirmed(
    masts: &[Offered],
    mark: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(PlanId, Cell)> {
    let mut refused = vec![false; masts.len()];
    loop {
        let mut nearest = None;
        let mut nearest_far = f64::INFINITY;
        for (index, mast) in masts.iter().enumerate() {
            let at = lent.around.on.ground.tile_to_world(mast.beside[0]);
            let far = at.distance_to(mark);
            if !refused[index] && far < nearest_far {
                nearest = Some(index);
                nearest_far = far;
            }
        }
        let index = nearest?;
        // Asked again over the ground as the refusals before it drew it.
        let sides =
            offered(masts[index].plan, by, lent.around).map_or_else(Vec::new, |it| it.beside);
        if let Some(side) = sides
            .into_iter()
            .find(|&side| can_be_sent_to(side, by, lent))
        {
            return Some((masts[index].plan, side));
        }
        refused[index] = true;
    }
}

/// One more mast where one of her paths ends at the circle, out of her view, and the tile beside it she reaches. What
/// makes it is the sender; only the ground is offered here.
fn put_one_up(
    circle: &Circle,
    mark: Vec2,
    (radius, by): (f64, WayOnFoot),
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(PlanId, Cell)> {
    let feet = feet_for_one_more(circle, by, lent.around);
    let tiles: Vec<Cell> = feet.iter().map(|&(foot, _)| foot).collect();
    let sent = if tiles.is_empty() {
        Sent::Nothing
    } else {
        lent.task.sender.ask(SendAsk::AMast(tiles), lent.around)
    };
    let around = &mut *lent.around;
    let Some(plan) = (match sent {
        Sent::Placed(plans) => plans.first().copied(),
        Sent::Nothing | Sent::Owed | Sent::NextOnHerRoute(_) => None,
    }) else {
        let radius = words::fixed(radius, 0);
        let line = format!("no ground where her paths reach the {radius}px circle can take a mast");
        around.trace.note("contact", line);
        return None;
    };
    let at = around.on.plans.plan(plan).placed_at();
    let foot = around.on.ground.world_to_tile(at);
    let tile = run_trace::tile(foot);
    let away = words::fixed(at.distance_to(mark), 0);
    let line = format!("a mast is generated at {tile} for the task, {away}px from the mark");
    around.trace.note("contact", line);
    let beside = feet
        .iter()
        .find(|(offered, _)| *offered == foot)
        .map_or(foot, |&(_, beside)| beside);
    Some((plan, beside))
}

/// The tiles of the circle's edge a mast may be put up on, each with the first tile beside it that she reaches.
fn feet_for_one_more(circle: &Circle, by: WayOnFoot, around: &AroundHer<'_>) -> Vec<(Cell, Cell)> {
    let (Some(city), Some(mast)) = (around.on.ground.city(), around.rows.mast()) else {
        return Vec::new();
    };
    let doors = city.map.possible_door_points();
    let mut feet = Vec::new();
    for tile in edge_tiles_in_order(circle, city) {
        let at = city.tile_to_world(tile);
        if !near::is_unseen(around, at)
            || !is_open(around, tile)
            || !around.reach.reaches(tile, by)
            || !facts::a_mast_may_stand(&mast, at, city, &doors)
        {
            continue;
        }
        let beside = SIDES.into_iter().map(|side| tile + side).find(|next| {
            is_open(around, *next) && around.reach.reaches(*next, by) && circle.has(next)
        });
        if let Some(beside) = beside {
            feet.push((tile, beside));
        }
    }
    feet
}

/// The sidewalks of the circle's edge and then its squares, each row by row, as the city lists its tiles.
fn edge_tiles_in_order(circle: &Circle, city: CityNow<'_>) -> Vec<Cell> {
    let of = |kind: TileType| {
        let mut tiles: Vec<Cell> = circle
            .edge
            .iter()
            .copied()
            .filter(|&tile| city.tile_at(tile) == kind)
            .collect();
        tiles.sort_unstable_by_key(|tile| (tile.y, tile.x));
        tiles
    };
    [of(TileType::Sidewalk), of(TileType::Square)].concat()
}

/// It goes quiet where she stands and for the rest of the run: its own plan and whatever else speaks from it today, and a
/// scar at its foot, by which every later day finds it silent.
fn silence(plan: PlanId, around: &mut AroundHer<'_>) {
    let plans = &*around.on.plans;
    let id = plans.plan(plan).mast_id().to_owned();
    let foot = plans.plan(plan).placed_at();
    let speaking: Vec<PlanId> = plans
        .ids()
        .iter()
        .copied()
        .filter(|&other| plans.plan(other).mast_id() == id)
        .collect();
    for plan in speaking {
        around.on.plans.today_mut(plan).silence();
        if let Some(event) = around.events.of_plan(plan) {
            let her = Some(around.her);
            let quiet = EventWord::Silence;
            around.events.tell(&mut around.on, her, event, quiet);
        }
    }
    around.run.add_scar(SILENCED_MAST, foot);
    let line = format!("mast {id} is silenced for the rest of the run");
    around.trace.note("contact", line);
}

#[cfg(test)]
mod tests;
