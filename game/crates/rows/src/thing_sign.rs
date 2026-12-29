//! The street signs that say what a thought is about.

/// **The sign of the thing a thought is about**, by the rules of the street: a red rim is danger, keep away; a red round is a
/// street that is shut; blue is a good place; brown is a place worth a look. Each stands for a kind of thing and not for one of
/// them, so that it is learned once: every dog has the same, and so has whatever shuts a street.
///
/// A thing seen in the street has the one its row says ([`crate::ThoughtSpec::shown_by`]); the others belong to a hint each.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ThingSign {
    // Red rims: somebody or something loud.
    Shouting,
    Dog,
    /// The knife and fork: a restaurant's tables.
    Restaurant,
    Kids,
    /// The head with ear defenders on: the man with the leaf blower, and nothing else.
    LeafBlower,
    /// The loudspeaker: the mast and the steam pipe.
    LoudMachine,
    Music,
    Birds,
    Crash,
    /// The red round with its bar, whatever it is that shuts the street.
    ShutStreet,
    // Blue squares.
    Crosswalk,
    Park,
    Home,
    /// A checkpoint's hut she may walk through.
    Guardhouse,
    /// The brown square: the chalk mark, by the paper boat it is drawn as.
    ChalkMark,
}

impl ThingSign {
    pub const ALL: [Self; 15] = [
        Self::Shouting,
        Self::Dog,
        Self::Restaurant,
        Self::Kids,
        Self::LeafBlower,
        Self::LoudMachine,
        Self::Music,
        Self::Birds,
        Self::Crash,
        Self::ShutStreet,
        Self::Crosswalk,
        Self::Park,
        Self::Home,
        Self::Guardhouse,
        Self::ChalkMark,
    ];

    /// The name its drawing has on the sheets.
    pub fn picture(self) -> &'static str {
        match self {
            Self::Shouting => "ui/thought_shouting",
            Self::Dog => "ui/thought_dog",
            Self::Restaurant => "ui/thought_restaurant",
            Self::Kids => "ui/thought_kids",
            Self::LeafBlower => "ui/thought_leaf_blower",
            Self::LoudMachine => "ui/thought_loud",
            Self::Music => "ui/thought_music",
            Self::Birds => "ui/thought_birds",
            Self::Crash => "ui/thought_crash",
            Self::ShutStreet => "ui/thought_shut",
            Self::Crosswalk => "ui/thought_crossing",
            Self::Park => "ui/thought_park",
            Self::Home => "ui/thought_home",
            Self::Guardhouse => "ui/thought_door",
            Self::ChalkMark => "ui/thought_chalk_mark",
        }
    }
}
