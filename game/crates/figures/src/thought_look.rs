//! The bubble over her head: the street sign of what she thinks of and, beside it, the sign of what to do about it, in a
//! paper-white cloud.
//!
//! Replaces `src/player/hints/thought_bubble.gd` and the turning of `src/city/scenery_drawer.gd`.
//!
//! **A sign is laid at the one size it was judged at and never scaled**: the cloud is the one that fits, round one sign or
//! round two. The action stands beside the thing and never on it, to its left where its arrow points left.
//!
//! **A thing that has no sign yet is shown as the street draws it** (the loud vans), in the small cloud and with the small
//! marks such a picture has beside it, until the player has chosen its sign.

use base::{Cell, Color, Rect, Vec2, floats};
use paint::{DrawList, Drawn, Layer, Look, PictureId, Pictures, Shape, Turn};
use ports::{ActionSign, HerSeen, ThingSeen, ThoughtSeen};
use rows::ThingSign;

/// From her place to the foot of the cloud's trailing dots, at the bottom center of either cloud.
const FOOT_HEIGHT: f64 = 50.0;

/// The clouds round one sign and round two.
const CLOUD_OF_ONE: &str = "ui/thought_cloud_one";
const CLOUD_OF_TWO: &str = "ui/thought_cloud_pair";
/// A sign and its cloud are drawn at twice their size in the world.
const DRAWN_AT: f64 = 2.0;
/// The signs' middle in either cloud, over its foot.
const SIGNS_OVER_THE_FOOT: f64 = 46.5;
/// Between the two signs.
const SIGN_GAP: f64 = 4.0;
/// The blue rounds: the arrow on, drawn pointing right; the one back, its head pointing left; the turn, up and then to the
/// right; and the question mark.
const GO_ON: &str = "ui/thought_go";
const TURN_BACK: &str = "ui/thought_turn";
const TAKE_THE_TURN: &str = "ui/thought_bend";
const LOOK: &str = "ui/thought_look";

/// The cloud round a thing as the street draws it, and its paper: 44 by 20 px, centered this far from the foot.
const CLOUD_OF_A_PICTURE: &str = "ui/thought_bubble";
const PAPER_CENTER: Vec2 = Vec2::new(0.0, -28.0);
const PAPER: Vec2 = Vec2::new(44.0, 20.0);
/// The mark beside such a picture: an arrow on (drawn pointing right) or back (pointing left), or the lines of a noise to
/// keep away from. Its seat is at least this wide, and this far from the picture.
const MARK_GO_ON: &str = "ui/hint_sign_move";
const MARK_TURN_BACK: &str = "ui/hint_sign_turn";
const MARK_NOISE: &str = "ui/hint_sign_noise";
const MARK_SEAT: f64 = 14.0;
const MARK_GAP: f64 = 2.0;

/// The four screen steps in the order a clockwise quarter turn takes one to the next.
const CLOCKWISE: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

/// What the bubble is drawn from: the thought, and her, over whose head it stands. Lent for one picture.
#[derive(Clone, Copy, Debug)]
pub struct ThoughtOverHer<'a> {
    pub her: &'a HerSeen,
    pub thought: &'a ThoughtSeen,
}

/// The look of the bubble. Its pictures are found by name while it stands, which is seldom and for seconds.
#[derive(Clone, Copy, Debug, Default)]
pub struct ThoughtLook;

impl ThoughtLook {
    /// The names of its pictures that no sheet has.
    pub fn missing(pictures: &dyn Pictures) -> impl Iterator<Item = &'static str> {
        let of_its_own = [
            CLOUD_OF_ONE,
            CLOUD_OF_TWO,
            GO_ON,
            TURN_BACK,
            TAKE_THE_TURN,
            LOOK,
            CLOUD_OF_A_PICTURE,
            MARK_GO_ON,
            MARK_TURN_BACK,
            MARK_NOISE,
        ];
        of_its_own
            .into_iter()
            .chain(ThingSign::ALL.map(ThingSign::picture))
            .filter(move |name| pictures.find(name).is_none())
    }
}

/// How many clockwise quarter turns take `from` to `to`.
fn quarter_turns(from: Cell, to: Cell) -> u8 {
    let place = |step| {
        let at = CLOCKWISE.iter().position(|one| *one == step);
        at.expect("a way is one of the four screen steps") as u8
    };
    (place(to) + 4 - place(from)) % 4
}

/// The arrow's drawing and how it is laid, so that it points the way it names.
fn sign_of(action: ActionSign) -> (&'static str, Turn) {
    let turned = |quarters: u8, is_mirrored| Turn {
        angle: f64::from(quarters) * std::f64::consts::FRAC_PI_2,
        is_mirrored,
    };
    match action {
        ActionSign::GoOn(way) => (GO_ON, turned(quarter_turns(Cell::RIGHT, way), false)),
        ActionSign::TurnBack(way) => (TURN_BACK, turned(quarter_turns(Cell::LEFT, way), false)),
        ActionSign::TakeTheTurn { came, way_on } => {
            let is_to_the_left = quarter_turns(came, way_on) == 3;
            let turn = turned(quarter_turns(Cell::UP, came), is_to_the_left);
            (TAKE_THE_TURN, turn)
        }
        ActionSign::Look => (LOOK, Turn::default()),
    }
}

/// Whether the action stands to the left of its thing: where it points there.
fn stands_left(action: ActionSign) -> bool {
    match action {
        ActionSign::GoOn(way) | ActionSign::TurnBack(way) => way == Cell::LEFT,
        ActionSign::TakeTheTurn { way_on, .. } => way_on == Cell::LEFT,
        ActionSign::Look => false,
    }
}

/// The small mark beside a thing as the street draws it, and its quarter turns.
fn mark_of(action: Option<ActionSign>) -> (&'static str, u8) {
    match action {
        Some(ActionSign::GoOn(way) | ActionSign::TakeTheTurn { way_on: way, .. }) => {
            (MARK_GO_ON, quarter_turns(Cell::RIGHT, way))
        }
        Some(ActionSign::TurnBack(way)) => (MARK_TURN_BACK, quarter_turns(Cell::LEFT, way)),
        Some(ActionSign::Look) | None => (MARK_NOISE, 0),
    }
}

/// The bubble's foot and color in one picture, and what it lays.
struct Laid<'a> {
    foot: Vec2,
    /// Where she stands, which says what lies before it.
    feet: f64,
    tint: Color,
    pictures: &'a dyn Pictures,
}

impl Laid<'_> {
    fn lay(&self, list: &mut DrawList, picture: PictureId, on: Rect, turn: Turn) {
        let what = Shape::Picture { picture, on, turn };
        list.add(Drawn::new(Layer::Warning, self.feet, what).tinted(self.tint));
    }

    /// Lays a cloud drawn at `drawn_at` times its size, on its foot.
    fn cloud(&self, list: &mut DrawList, name: &str, drawn_at: f64) {
        if let Some(cloud) = self.pictures.find(name) {
            let size = self.pictures.region(cloud).size / drawn_at;
            let corner = self.foot - Vec2::new(size.x() * 0.5, size.y());
            self.lay(list, cloud, Rect::at(corner, size), Turn::default());
        }
    }

    /// Lays the thing's sign, and the action's beside it, the two centered in their cloud.
    fn signs(&self, list: &mut DrawList, thing: ThingSign, action: Option<ActionSign>) {
        let cloud = if action.is_some() {
            CLOUD_OF_TWO
        } else {
            CLOUD_OF_ONE
        };
        self.cloud(list, cloud, DRAWN_AT);
        let mut signs = vec![(thing.picture(), Turn::default())];
        if let Some(action) = action {
            let place = if stands_left(action) { 0 } else { 1 };
            signs.insert(place, sign_of(action));
        }
        let found: Vec<(PictureId, Vec2, Turn)> = signs
            .into_iter()
            .filter_map(|(name, turn)| {
                let picture = self.pictures.find(name)?;
                let size = self.pictures.region(picture).size / DRAWN_AT;
                Some((picture, size, turn))
            })
            .collect();
        let gaps = SIGN_GAP * found.len().saturating_sub(1) as f64;
        let whole = found.iter().fold(gaps, |sum, one| sum + one.1.x());
        let mut left = -whole * 0.5;
        for (picture, size, turn) in found {
            let corner = Vec2::new(left, -SIGNS_OVER_THE_FOOT - size.y() * 0.5);
            // On a whole px of its drawing, so that its edges stay as sharp as they are drawn.
            let corner = (corner * DRAWN_AT).round() / DRAWN_AT;
            self.lay(list, picture, Rect::at(self.foot + corner, size), turn);
            left += size.x() + SIGN_GAP;
        }
    }

    /// Lays a thing as the street draws it with its mark beside it, the pair centered on the paper. The picture is never
    /// enlarged, and its pictures lie over one canvas.
    fn as_in_the_street(
        &self,
        list: &mut DrawList,
        layers: &[String],
        size: Vec2,
        action: Option<ActionSign>,
    ) {
        self.cloud(list, CLOUD_OF_A_PICTURE, 1.0);
        let (mark, quarters) = mark_of(action);
        let mark = self.pictures.find(mark);
        let unturned = mark.map_or(Vec2::ZERO, |mark| self.pictures.region(mark).size);
        let turned = if quarters % 2 == 0 {
            unturned
        } else {
            Vec2::new(unturned.y(), unturned.x())
        };
        let seat = floats::maxf(MARK_SEAT, turned.x());
        let room = Vec2::new(PAPER.x() - MARK_GAP - seat, PAPER.y());
        let fits = floats::minf(room.x() / size.x(), room.y() / size.y());
        let shown = size * floats::minf(1.0, fits);
        let center = self.foot + PAPER_CENTER;
        let left = center.x() - (shown.x() + MARK_GAP + seat) * 0.5;
        let is_left = action.is_some_and(stands_left);
        let (picture_left, seat_middle) = if is_left {
            (left + seat + MARK_GAP, left + seat * 0.5)
        } else {
            (left, left + shown.x() + MARK_GAP + seat * 0.5)
        };
        let on = Rect::at(Vec2::new(picture_left, center.y() - shown.y() * 0.5), shown);
        for picture in layers.iter().filter_map(|name| self.pictures.find(name)) {
            self.lay(list, picture, on, Turn::default());
        }
        if let Some(mark) = mark {
            let corner = (Vec2::new(seat_middle, center.y()) - turned * 0.5 - self.foot).round();
            // A turned picture is laid unturned about the middle of the box it fills turned.
            let on = Rect::at(self.foot + corner + (turned - unturned) * 0.5, unturned);
            let turn = Turn {
                angle: f64::from(quarters) * std::f64::consts::FRAC_PI_2,
                is_mirrored: false,
            };
            self.lay(list, mark, on, turn);
        }
    }
}

impl<'a> Look<ThoughtOverHer<'a>> for ThoughtLook {
    fn draw(
        &self,
        over: &ThoughtOverHer<'a>,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let ThoughtOverHer { her, thought } = *over;
        if !her.is_shown {
            return;
        }
        // It hangs over her and goes into the dark of a tunnel with what else does, and it leaves by fading.
        let left = (1.0 - floats::clampf(her.in_the_dark, 0.0, 1.0)) as f32;
        let strength = floats::clampf(thought.strength, 0.0, 1.0) as f32;
        let at = her.place_before.lerp(her.place, between);
        let laid = Laid {
            foot: at - Vec2::new(0.0, FOOT_HEIGHT),
            feet: at.y(),
            tint: Color {
                r: left,
                g: left,
                b: left,
                a: left * strength,
            },
            pictures,
        };
        match &thought.thing {
            ThingSeen::Sign(sign) => laid.signs(list, *sign, thought.action),
            ThingSeen::FromTheStreet { layers, size } => {
                laid.as_in_the_street(list, layers, *size, thought.action);
            }
        }
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
