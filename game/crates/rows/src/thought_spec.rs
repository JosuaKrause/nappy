//! Replaces `src/events/data/parts/thought_spec.gd`.

use crate::ThingSign;

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    Undeclared,
    None,
    ToAvoid,
}

/// **Which thought a row may raise about a thing she has seen**, as one value: to avoid (and whether crossing
/// the street is an answer to it), or none. A row's draft holds one (`EventDraft::thought()` writes it),
/// `EventDef::thought()` hands it on and nothing changes it once it exists (a refinement returns a new value,
/// as `WarningSpec`'s do). `SeenThings` asks it before each case and names a case only where the row declares
/// it, so a thought comes from what the row says and never from a rule that sorts every row alike: a rule over
/// a field and a body cannot tell a night raid from a street musician, or a person from a skip (inbox #2066 in
/// velvet-kestrel).
///
/// - **To avoid** (`to_avoid()`): the row is noise to keep off. *Keep away* is open to every such row, and
///   `crossed_for()` says the far sidewalk is an answer to it too: it does not come at her faster than she
///   walks.
/// - **None** (`none()`): the row is offered in no case, whatever its field and its place: a harmless thing (no
///   thought says that a thing is harmless, `SeenCase`), a figure who makes no noise and is no obstacle is
///   neither to avoid nor to point at, a thing that has a thought of its own (a chase, a boom, a hut) needs no
///   other, and a thing that is no lesson raises none.
///
/// **A row declares one** (`EventDef::validate()` refuses a row that does not), and `undeclared()` is only what
/// a draft holds until its row says: it raises nothing.
///
/// **A row that raises a thought also says what she calls the thing** (`called()`): one key, under which
/// `Texts` holds her name for it and, for a thing that is loud, the sound it makes (`Texts::THING_NAMES`,
/// `THING_SOUNDS`), which `HintWords` builds a line from. The row holds only the key, so the events layer holds
/// no words.
///
/// **And which street sign shows it** (`shown_by()`). A row that raises a thought and says none is shown as the
/// street draws the thing: the loud vans, whose sign the player has not chosen yet.
#[derive(Clone, Debug)]
pub struct ThoughtSpec {
    /// Starts as `Kind::Undeclared`.
    kind: Kind,
    /// Whether crossing to the far sidewalk may be the answer to a thing to avoid. Starts as `false`.
    crossed_for: bool,
    /// The key of what she calls the thing (`Texts::THING_NAMES`), empty until the row says. Starts as `""`.
    called: &'static str,
    /// The sign that shows it in the bubble. Starts as `None`.
    sign: Option<ThingSign>,
}

impl ThoughtSpec {
    /// A row that has not said which thought it raises; it raises none.
    pub fn undeclared() -> Self {
        Self {
            kind: Kind::Undeclared,
            crossed_for: false,
            called: "",
            sign: None,
        }
    }

    /// A row offered in no case.
    pub fn none() -> Self {
        Self {
            kind: Kind::None,
            ..Self::undeclared()
        }
    }

    /// A thing to avoid, with no further answer: *keep away* only.
    pub fn to_avoid() -> Self {
        Self {
            kind: Kind::ToAvoid,
            ..Self::undeclared()
        }
    }

    /// The same thing to avoid, with crossing the street an answer to it.
    pub fn crossed_for(self) -> Self {
        debug_assert!(
            self.kind == Kind::ToAvoid,
            "only a thing to avoid has an answer to refine"
        );
        let mut next = self.clone();
        next.crossed_for = true;
        next
    }

    /// The same thought, with her name for the thing under `key` (`Texts::THING_NAMES`; its sound, where the
    /// thing is loud, under the same key in `Texts::THING_SOUNDS`). A district door's row is called too
    /// (`&"hut"`, the key `WalkThroughHutWatcher` hands on), though it raises no thought of a thing.
    pub fn called(self, key: &'static str) -> Self {
        debug_assert!(
            self.is_declared(),
            "a name goes on a thought the row has declared"
        );
        let mut next = self.clone();
        next.called = key;
        next
    }

    /// The same thought, shown by `sign`.
    pub fn shown_by(self, sign: ThingSign) -> Self {
        debug_assert!(
            self.raises(),
            "only a thought about a thing has a sign of it"
        );
        Self {
            sign: Some(sign),
            ..self
        }
    }

    /// Whether the row said which thought it raises, none included.
    pub fn is_declared(&self) -> bool {
        self.kind != Kind::Undeclared
    }

    /// Whether the row may be the subject of a thought about a thing seen at all: a thing to avoid.
    pub fn raises(&self) -> bool {
        self.kind == Kind::ToAvoid
    }

    /// The key of what she calls the thing, empty where the row has not said (`called()`).
    pub fn called_as(&self) -> &'static str {
        self.called
    }

    /// The sign that shows the thing, `None` where the bubble shows it as the street draws it.
    pub fn sign(&self) -> Option<ThingSign> {
        self.sign
    }

    /// Whether crossing the street may be the answer to it: a thing to avoid declared `crossed_for()`.
    pub fn may_be_crossed_for(&self) -> bool {
        self.kind == Kind::ToAvoid && self.crossed_for
    }
}
