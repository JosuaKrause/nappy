//! What a staged scene has the live events do that no day does: to stand still in its hand, to come at her with no warning,
//! to go on after her for as long as the scene lasts; and the army column, brought where the file says.

use super::{AmongTheOthers, Events};
use base::Vec2;
use facts::EventId;
use ports::{EventWord, EventsAtHand as _};

impl Events {
    /// Nothing is sent to her: what stands in a scene is what its file names.
    pub(crate) fn send_her_nothing(&mut self) {
        self.sends_on_her_way = false;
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
