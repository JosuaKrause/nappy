//! What a staged scene has the live events do that no day does: to stand still in its hand, to come at her with no warning,
//! to go on after her for as long as the scene lasts; the army column, brought where the file says; and her route and the
//! day's task as the file has them.

use super::{AmongTheOthers, Events};
use base::Vec2;
use facts::{EventId, PlanId};
use ports::{DaysPlans as _, EventWord, EventsAtHand as _, RouteBag, SendAsk, SendsToHer as _};
use resistance::PinnedTask;

impl Events {
    /// Nothing is sent to her: what stands in a scene is what its file names.
    pub(crate) fn send_her_nothing(&mut self) {
        self.sends_on_her_way = false;
    }

    /// What stands for the plan `id` is never streamed out, however far she goes from it.
    pub(crate) fn keep_in_the_world(&mut self, id: PlanId) {
        self.plans.today_mut(id).keep_in_the_world();
    }

    /// Her route holds what `bag` holds, and from here on she is sent that and what follows of it as on a day.
    pub(crate) fn owe_her_a_route(&mut self, bag: RouteBag, among: &mut AmongTheOthers<'_>) {
        self.sends_on_her_way = true;
        self.lent(among, |who, around| {
            let (living, warnings) = who.manager.at_hand();
            let ask = SendAsk::ARouteFrom(bag);
            who.sender
                .ask(ask, &mut around.around_her(living, warnings));
        });
    }

    /// The day's task begins as the scene pins it, **with nothing of what its day has beside it**: no neighbor off to work,
    /// no raid, no market, no column. All that may not stand as it is asked for.
    pub(crate) fn the_task_begins(
        &mut self,
        pinned: PinnedTask,
        among: &mut AmongTheOthers<'_>,
    ) -> Vec<String> {
        let day = among.day.spec.day_number();
        self.lent(among, |who, around| {
            who.happen(around, |happenings, around, beside| {
                happenings.begin_day(day, false, around, beside);
            });
        });
        let mut refused = Vec::new();
        self.lent(among, |who, around| {
            who.do_a_task(around, |tasks, around, lent| {
                refused = tasks.begin_in_a_scene(day, pinned, around, lent.confirms);
            });
        });
        refused
    }

    /// Says `word` to the event `id`, beside her as she stands.
    pub(crate) fn say(&mut self, id: EventId, word: EventWord, among: &mut AmongTheOthers<'_>) {
        self.lent(among, |who, around| {
            let her = around.her.clone();
            who.manager
                .living_mut()
                .tell(&mut around.on(), Some(&her), id, word);
        });
    }

    /// The happenings of the scene's day begin, then the army column stands with its front truck at `place`, coming `going`
    /// (1 south, -1 north). Its trucks, front first.
    pub(crate) fn bring_the_column(
        &mut self,
        (place, going): (Vec2, f64),
        among: &mut AmongTheOthers<'_>,
    ) -> Vec<EventId> {
        self.the_happenings_begin(among);
        self.lent(among, |who, around| {
            let (living, warnings) = who.manager.at_hand();
            resistance::ResistanceHappenings::bring_the_column_at(
                place,
                going,
                &mut around.around_her(living, warnings),
            )
        })
    }
}
