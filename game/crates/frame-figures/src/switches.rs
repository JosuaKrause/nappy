//! Replaces the switches of `src/dev/debug_readout.gd` and the words of `src/dev/debug_mode_note.gd`: which layers
//! of the debug view are on and which of them show.
//!
//! **Gated, not merely hidden**: a build that is no debug one and was asked for no readout has no layer at all,
//! whatever its address names. Only a debug build answers a key.

use crate::Graph;
use base::words;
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
    readout_is_up: bool,
    graph_is_up: bool,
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
        let mut switches = Self {
            debug: config.is_debug_build(),
            asked,
            on,
            in_the_title: false,
            readout_is_up: false,
            graph_is_up: false,
        };
        switches.show_for_the_walk();
        switches
    }

    fn gate(&self) -> bool {
        self.debug || self.asked
    }

    fn is_on(&self, layer: DebugLayer) -> bool {
        self.gate() && self.on[layer as usize]
    }

    /// Whether the layer is drawn now. The readout and the graph are also taken off the screen by the title and by a
    /// screen over the walk, their switches left as they are.
    pub fn shows(&self, layer: DebugLayer) -> bool {
        match layer {
            DebugLayer::Readout => self.readout_is_up,
            DebugLayer::Graph => self.graph_is_up,
            _ => self.is_on(layer),
        }
    }

    /// The number key `key` was pressed, no echo of it. The graph switched off is emptied, so twice leaves a blank
    /// one that fills from then on. The readout and the graph answer their key behind a screen too.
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
        if *layer == DebugLayer::Readout {
            self.readout_is_up = self.is_on(*layer);
        }
        if *layer == DebugLayer::Graph {
            self.graph_is_up = self.is_on(*layer) && !self.in_the_title;
            if !self.on[*layer as usize] {
                graph.clear();
            }
        }
    }

    /// The title opens: the readout and the graph speak of a player who is not there, and come off.
    pub fn open_the_title(&mut self) {
        self.in_the_title = true;
        self.hide_for_a_screen();
    }

    /// The title is dismissed; what comes next may still hide the two until [`Switches::show_for_the_walk`].
    pub fn close_the_title(&mut self) {
        self.in_the_title = false;
    }

    /// The readout stands under the title with its lines written, for a caller that holds it unseen until the day
    /// begins: the first drawing of all that text is a long picture, and it is the title's.
    pub fn stand_ready(&mut self) {
        self.readout_is_up = self.is_on(DebugLayer::Readout);
    }

    /// A screen over the walk takes the readout and the graph off without changing either one's switch.
    pub fn hide_for_a_screen(&mut self) {
        self.readout_is_up = false;
        self.graph_is_up = false;
    }

    /// She is walking: the readout and the graph come back as their switches have them.
    pub fn show_for_the_walk(&mut self) {
        self.readout_is_up = self.is_on(DebugLayer::Readout);
        self.graph_is_up = self.is_on(DebugLayer::Graph);
    }

    pub fn is_in_the_title(&self) -> bool {
        self.in_the_title
    }

    /// Whether the keys that keep a picture or a burst of them are answered: in a debug build alone, on every
    /// screen.
    pub fn answers_the_capture_keys(&self) -> bool {
        self.debug
    }

    /// Whether the readout's text is kept up to date: its switch is on, seen or not.
    pub fn writes_the_readout(&self) -> bool {
        self.is_on(DebugLayer::Readout)
    }

    /// The fixed note of a page asked for its readout, which nothing takes off; with the charger's warning and notice
    /// where the run sets them.
    pub fn mode_note(&self, build: &str, chargers: Option<(f64, f64)>) -> Option<String> {
        self.asked.then(|| {
            let mut note = format!("DEBUG MODE ON   {build}");
            if let Some((warning, notice)) = chargers {
                let (warning, notice) = (words::fixed(warning, 2), words::fixed(notice, 2));
                note += &format!("   chargers {warning}s x{notice}");
            }
            note
        })
    }
}

#[cfg(test)]
mod tests;
