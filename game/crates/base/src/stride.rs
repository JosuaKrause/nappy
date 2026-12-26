//! Replaces `src/visuals/stride.gd`.

/// One gait of somebody drawn from a model, as pictures: how many there are to a cycle of two steps, the ground
/// a cycle covers, which picture belongs to a place in the cycle, and how far that place is from where the
/// picture itself belongs.
///
/// **How many pictures a gait has is a number of the figure that walks it** (`PushingFigure`, `ModelledFigure`,
/// `WalkerFigure`), and nothing here or in what draws them counts on one: a figure rendered in more pictures
/// hands another number.
///
/// **A foot stays where it was put down only when the cycle is the ground the model's own legs cover and the
/// figure is drawn where its picture belongs.** While one picture stands and the figure moves on, the foot on
/// the ground goes with it, over the whole of `ground() / pictures()`; drawn back by `to_its_picture()`, at
/// most half of that, the foot stands still and the body takes up the difference.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Stride {
    pictures: i64,
    ground: f64,
}

impl Stride {
    pub fn new(pictures: i64, ground: f64) -> Self {
        todo!()
    }

    /// The pictures of one cycle, evenly spaced over its two steps.
    pub fn pictures(&self) -> i64 {
        todo!()
    }

    /// The pictures of one of the cycle's two steps.
    pub fn pictures_of_a_step(&self) -> i64 {
        todo!()
    }

    /// The ground one cycle covers, in px.
    pub fn ground(&self) -> f64 {
        todo!()
    }

    /// The picture that shows at `share` of a cycle, 0 to `pictures() - 1`, each from half a picture before its
    /// own place in the cycle to half a picture after it.
    pub fn picture_at(&self, share: f64) -> i64 {
        todo!()
    }

    /// The picture that shows once `covered` px of ground lie behind the figure.
    pub fn picture_after(&self, covered: f64) -> i64 {
        todo!()
    }

    /// How far on from `share` the picture shown there has its own place, as a share of the cycle: under
    /// nothing where that place is behind, and never more than half a picture either way.
    pub fn to_its_picture(&self, share: f64) -> f64 {
        todo!()
    }
}
