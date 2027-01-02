//! Whether she can be sent to a place, asked by the tile she is to stand on: the one question every place of a task is
//! asked before it is offered, whichever search found it.

use base::{Cell, Vec2};
use ports::{AroundHer, ConfirmsAWay, GroundAndPlans, HerNow, WayOnFoot};

/// **A place with no open way to it is none she is sent to while the day has another**: the whole of a search goes by the
/// open ways first, and only where that finds nothing once more by those along a road.
pub(super) fn openly_first<T>(mut look: impl FnMut(WayOnFoot) -> Option<T>) -> Option<T> {
    look(WayOnFoot::Open).or_else(|| look(WayOnFoot::AlongARoad))
}

/// The places a way was confirmed to today. **Such a place keeps its way**: nothing drawn later takes it, so it is asked
/// once.
#[derive(Clone, Debug, Default)]
pub(super) struct Ways {
    confirmed: Vec<(Cell, WayOnFoot)>,
}

impl Ways {
    fn knows(&self, tile: Cell, by: WayOnFoot) -> bool {
        // An open way is one of either kind.
        self.leads_openly_to(tile) || self.confirmed.contains(&(tile, by))
    }

    /// Whether an open way to `tile` was confirmed today.
    pub(super) fn leads_openly_to(&self, tile: Cell) -> bool {
        self.confirmed.contains(&(tile, WayOnFoot::Open))
    }

    /// Whether a way from home to `tile` stands over ground that has drawn, with nobody walking yet. `still_stands` is
    /// asked again after each pass that drew more.
    pub(super) fn lead_from_home_to(
        &mut self,
        tile: Cell,
        by: WayOnFoot,
        still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) -> bool {
        if self.knows(tile, by) {
            return true;
        }
        let nobody = HerNow {
            place: Vec2::INF,
            ..around.her.clone()
        };
        self.lead_to(
            tile,
            by,
            still_stands,
            &mut lent_with(&nobody, around),
            confirms,
        )
    }

    /// The same asked while she walks, with her where she is: a place inside the ground drawn round her is confirmed
    /// with no search.
    pub(super) fn lead_to(
        &mut self,
        tile: Cell,
        by: WayOnFoot,
        still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) -> bool {
        if self.knows(tile, by) {
            return true;
        }
        let stands = confirms.a_way_stands(tile, by, still_stands, around);
        if stands {
            self.confirmed.push((tile, by));
        }
        stands
    }
}

/// All that is lent, with `her` in her place: at a dawn she is nowhere yet, so no way of her own is looked for and the
/// ground round her door is not drawn for it.
fn lent_with<'a>(her: &'a HerNow, around: &'a mut AroundHer<'_>) -> AroundHer<'a> {
    AroundHer {
        her,
        rows: around.rows,
        sizes: around.sizes,
        routes: around.routes,
        first_days_route: around.first_days_route,
        fires: around.fires,
        run: around.run,
        view: around.view,
        passers_by: around.passers_by,
        ways: around.ways,
        starts: around.starts,
        ground: around.ground,
        builds: around.builds,
        legs: around.legs,
        fronts: around.fronts,
        lands: around.lands,
        lights: around.lights,
        clock: around.clock,
        on: GroundAndPlans {
            ground: around.on.ground,
            ways: around.on.ways,
            plans: around.on.plans,
            moves: around.on.moves,
            gates: around.on.gates,
            told: around.on.told,
        },
        judge: around.judge,
        book: around.book,
        draw: around.draw,
        reach: around.reach,
        events: around.events,
        warnings: around.warnings,
        fronts_do: around.fronts_do,
        trace: around.trace,
    }
}
