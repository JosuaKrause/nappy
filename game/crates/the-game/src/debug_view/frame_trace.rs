//! `?frame-trace`: the raw time between any two pictures while she walks, each with what was going on in it, saved by the link
//! "Save the frames". It is kept apart from the frame record, whose own clock-readings are part of what a picture costs.

use crate::Play;
use base::Json;
use frame_figures::{Sample, Trace};
use ports::LiveEvents as _;

/// As many pictures as ten minutes have at sixty a second.
const PICTURES: usize = 36_000;

pub(super) struct KeptTrace {
    trace: Trace,
    pictures: i64,
    /// A screen stands over the game: the pause does while the day still counts her as walking.
    is_covered: bool,
}

impl Default for KeptTrace {
    fn default() -> Self {
        Self {
            trace: Trace::new(PICTURES),
            pictures: 0,
            is_covered: false,
        }
    }
}

impl KeptTrace {
    pub fn cover(&mut self, is_covered: bool) {
        self.is_covered = is_covered;
    }

    /// A picture is on the card, at `now` in microseconds. `shown` says whether the readout and the graph are on.
    pub fn presented(&mut self, now: i64, calls: usize, shown: [bool; 2], play: &Play) {
        self.pictures += 1;
        let [out, _] = play.counted();
        let her = play.day().her().now().place;
        let thousandths = |px: f64| base::floats::roundi(px * 1000.0);
        let sample = Sample {
            picture: self.pictures,
            steps: play.run().header().play_ticks(),
            draw_calls: calls as i64,
            live_events: play.events().living().ids().len() as i64,
            crowd_agents: (out.walkers + out.cars) as i64,
            player_x_millipx: thousandths(her.x()),
            player_y_millipx: thousandths(her.y()),
            day: play.day().spec.day_number(),
            readout_on: i64::from(shown[0]),
            graph_on: i64::from(shown[1]),
            telemetry_on: i64::from(play.keeps_a_log()),
        };
        let is_playing = play.is_she_walked() && !self.is_covered;
        self.trace.presented(now, is_playing, sample);
    }

    /// Its file. A page does not know how often its screen is drawn a second.
    pub fn file(&self, about: &[(&str, Json)]) -> String {
        self.trace.report(-1.0, about)
    }
}
