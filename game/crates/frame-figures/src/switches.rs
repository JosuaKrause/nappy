//! Replaces the switches of `src/dev/debug_readout.gd` and `src/dev/debug_mode_note.gd`: which layers of the debug
//! view are on.
//!
//! **Gated, not merely hidden**: a build that is no debug one and was asked for no readout has no layer at all,
//! whatever its address names. Only a debug build answers a key.

use crate::Graph;
use rows::RunConfig;

/// The seven layers, by the number of their key.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum DebugLayer {
    Fields,
    Shadows,
    Bodies,
    Readout,
    Routes,
    Graph,
    EventWays,
}

const LAYERS: [DebugLayer; 7] = [
    DebugLayer::Fields,
    DebugLayer::Shadows,
    DebugLayer::Bodies,
    DebugLayer::Readout,
    DebugLayer::Routes,
    DebugLayer::Graph,
    DebugLayer::EventWays,
];

#[derive(Clone, Debug)]
pub struct Switches {
    debug: bool,
    asked: bool,
    on: [bool; 7],
    in_the_title: bool,
}

impl Switches {
    /// As the run's configuration starts them: the readout alone, but under the player's view without it; the graph
    /// under `--spikes`; and whatever `--layers` names, the readout's number not among what it sets.
    pub fn new(config: &RunConfig) -> Self {
        let asked = config.asks_for_the_readout();
        let mut on = [false; 7];
        for (number, is_on) in (1_i64..).zip(&mut on) {
            *is_on = config.layers_override().contains(&number);
        }
        on[DebugLayer::Readout as usize] = !config.asks_for_the_player_view() || asked;
        on[DebugLayer::Graph as usize] |= config.asks_for_spikes();
        Self {
            debug: config.is_debug_build(),
            asked,
            on,
            in_the_title: false,
        }
    }

    fn gate(&self) -> bool {
        self.debug || self.asked
    }

    /// Whether the layer is drawn now. The readout and the graph speak of a player who is not there behind the
    /// title, and are not.
    pub fn shows(&self, layer: DebugLayer) -> bool {
        let behind_the_title = matches!(layer, DebugLayer::Readout | DebugLayer::Graph);
        self.gate() && self.on[layer as usize] && !(behind_the_title && self.in_the_title)
    }

    /// The number key `key` was pressed, no echo of it. The graph switched off is emptied, so twice leaves a blank
    /// one that fills from then on.
    pub fn press(&mut self, key: u8, graph: &mut Graph) {
        let Some(layer) = usize::from(key)
            .checked_sub(1)
            .and_then(|at| LAYERS.get(at))
        else {
            return;
        };
        if !self.debug {
            return;
        }
        self.on[*layer as usize] = !self.on[*layer as usize];
        if *layer == DebugLayer::Graph && !self.on[*layer as usize] {
            graph.clear();
        }
    }

    pub fn title(&mut self, is_up: bool) {
        self.in_the_title = is_up;
    }

    /// The fixed note of a page asked for its readout, which nothing takes off; with the charger's warning and notice
    /// where the run sets them.
    pub fn mode_note(&self, build: &str, chargers: Option<(f64, f64)>) -> Option<String> {
        self.asked.then(|| {
            let mut note = format!("DEBUG MODE ON   {build}");
            if let Some((warning, notice)) = chargers {
                note += &format!("   chargers {warning:.2}s x{notice:.2}");
            }
            note
        })
    }
}

#[cfg(test)]
mod tests;
