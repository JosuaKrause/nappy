//! Replaces `src/city/city_exit.gd`.

/// The city's two ways out, which the escape's last section ends at one of: the day's spec says where each stands, the
/// day reports which one she reached, and the ending screen's sentence is keyed on it. No way out taken is `None`.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum CityExit {
    /// North: the spine runs on under the mountain.
    Tunnel,
    /// South: the spine runs on over the water.
    Bridge,
}

impl CityExit {
    /// Its word for a line of the run log: `tunnel` or `bridge`.
    pub fn name(self) -> &'static str {
        match self {
            Self::Tunnel => "tunnel",
            Self::Bridge => "bridge",
        }
    }
}
