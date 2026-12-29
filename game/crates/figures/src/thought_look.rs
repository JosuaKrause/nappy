//! The bubble over her head: the street sign of what she thinks of and, beside it, the sign of what to do about it, in a
//! paper-white cloud.
//!
//! Replaces `src/player/hints/thought_bubble.gd` and the turning of `src/city/scenery_drawer.gd`.
//!
//! **A sign is laid at the one size it was judged at and never scaled**: the cloud is the one that fits, round one sign or
//! round two. The action stands beside the thing and never on it, to its left where its arrow points left.
//!
//! **Where the picture has no room over her, the cloud slides down beside her** and its dots go with it, still leading to her
//! head: she has walked down the screen for a while and the camera leads her far, or stands at the city's upper edge. It
//! slides as softly back once there is room again, at a pace of its own ([`CloudStand`]): the camera is over her again in a
//! moment as she turns off such a walk, and the cloud would come across her with it.
//!
//! **A thing that has no sign yet is shown as the street draws it** (the loud vans), in the small cloud and with the small
//! marks such a picture has beside it, until the player has chosen its sign.

use base::{Cell, Color, Rect, Vec2, floats};
use paint::{DrawList, Drawn, Layer, Look, PictureId, Pictures, Shape, Turn};
use ports::{ActionSign, HerSeen, ThingSeen, ThoughtSeen};
use rows::ThingSign;

/// The clouds round one sign and round two, each round its signs' middle, and the dots that trail to her head.
const CLOUD_OF_ONE: &str = "ui/thought_cloud_one";
const CLOUD_OF_TWO: &str = "ui/thought_cloud_pair";
const DOT: &str = "ui/thought_dot";
const SMALL_DOT: &str = "ui/thought_dot_small";
/// A sign and its cloud are drawn at twice their size in the world.
const DRAWN_AT: f64 = 2.0;
/// From where she stands to the signs' middle and to the two dots, with the cloud over her head.
const OVER_HER: Vec2 = Vec2::new(0.0, -96.5);
const DOT_OVER_HER: Vec2 = Vec2::new(3.5, -61.1);
const SMALL_DOT_OVER_HER: Vec2 = Vec2::new(0.0, -54.9);
/// The same with the cloud beside her: the dots at her head's side, and the edge of the cloud past them. For her right; her
/// left is the mirror image.
const DOT_BESIDE_HER: Vec2 = Vec2::new(20.0, -42.0);
const SMALL_DOT_BESIDE_HER: Vec2 = Vec2::new(13.0, -38.0);
const CLOUD_BESIDE_HER: f64 = 22.0;
/// How far the cloud may come down over her head before it has to be beside her.
const ROOM_OVER_HER_HEAD: f64 = 17.0;
/// How long the cloud takes from beside her back over her head, in seconds.
const BACK_OVER_HER: f64 = 0.8;
/// What the clock keeps of the picture's upper edge, and the meters and the pause button of its sides, as shares of its
/// height and width.
const CLOCK: f64 = 48.0 / 720.0;
const METERS: f64 = 300.0 / 1280.0;
const PAUSE_BUTTON: f64 = 96.0 / 1280.0;
/// The width of the cloud round two signs, and the height of either.
const WIDEST_CLOUD: f64 = 114.0;
const CLOUD_HEIGHT: f64 = 67.0;
/// She faces across the screen from this much of her facing on.
const SLANT: f64 = 0.5;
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
/// From her place to the foot of its trailing dots, which are drawn on it.
const FOOT_HEIGHT: f64 = 50.0;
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

/// Which side of her a cloud goes to where the picture has no room over her.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum CloudSide {
    Left,
    Right,
}

impl CloudSide {
    /// Behind her, where neither the stroller is nor what she walks to; her right where she walks up or down the screen. The
    /// other side where `view`, the picture's part of the world, has no room for the widest cloud there, clear of the
    /// meters at its left and the pause button at its right.
    fn for_her(her: &HerSeen, view: Rect) -> Self {
        let wide = CLOUD_BESIDE_HER + WIDEST_CLOUD;
        let at = her.place.x();
        let has_room = |side| match side {
            Self::Left => at - wide >= view.position.x() + view.size.x() * METERS,
            Self::Right => at + wide <= view.end().x() - view.size.x() * PAUSE_BUTTON,
        };
        let (behind, before) = if her.facing.x() > SLANT {
            (Self::Left, Self::Right)
        } else {
            (Self::Right, Self::Left)
        };
        if has_room(before) && !has_room(behind) {
            before
        } else {
            behind
        }
    }

    fn sign(self) -> f64 {
        match self {
            Self::Left => -1.0,
            Self::Right => 1.0,
        }
    }
}

/// How far the clock pushes a cloud down that is to stand over her at `at`, in a picture that shows `view`.
fn pushed_down(at: Vec2, view: Rect) -> f64 {
    let highest = view.position.y() + view.size.y() * CLOCK + CLOUD_HEIGHT * 0.5;
    floats::maxf(highest - (at.y() + OVER_HER.y()), 0.0)
}

/// Where a cloud stands about her from the step it goes up in to the one it comes down in: the side it goes to where there is
/// no room over her, and how far down it is.
///
/// **The side is chosen once, as the cloud goes up**, and stays the same whatever else changes under it, an arrow that comes
/// off or turns and a thought that takes the place of another: a cloud that chose anew while it stands beside her would jump
/// across her.
#[derive(Clone, Copy, Debug)]
pub struct CloudStand {
    side: CloudSide,
    /// How far down it is at the start of the step and at its end.
    down: [f64; 2],
}

impl CloudStand {
    /// A cloud goes up over her in a picture that shows `view`, at once where it belongs: nothing of one that stood before is
    /// left in it.
    pub fn goes_up(her: &HerSeen, view: Rect) -> Self {
        let down = pushed_down(her.place, view);
        Self {
            side: CloudSide::for_her(her, view),
            down: [down, down],
        }
    }

    /// It stands on for `delta` seconds: down at once where the clock comes nearer, since it may never lie under it, and back
    /// over her head no faster than [`BACK_OVER_HER`].
    pub fn stands_on(&mut self, her: &HerSeen, view: Rect, delta: f64) {
        let was = self.down[1];
        let back = ROOM_OVER_HER_HEAD * delta / BACK_OVER_HER;
        let no_higher = floats::minf(was, ROOM_OVER_HER_HEAD) - back;
        let down = floats::maxf(pushed_down(her.place, view), no_higher);
        self.down = [was, down];
    }
}

/// What the bubble is drawn from: the thought, her, over whose head it stands, where its cloud stands about her, and `view`,
/// the part of the world the picture shows, in which it has to have room. Lent for one picture.
#[derive(Clone, Copy, Debug)]
pub struct ThoughtOverHer<'a> {
    pub her: &'a HerSeen,
    pub thought: &'a ThoughtSeen,
    pub view: Rect,
    pub stands: CloudStand,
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
            DOT,
            SMALL_DOT,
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

/// Where she stands and the bubble's color in one picture, and what it lays.
struct Laid<'a> {
    at: Vec2,
    tint: Color,
    pictures: &'a dyn Pictures,
}

impl Laid<'_> {
    fn lay(&self, list: &mut DrawList, picture: PictureId, on: Rect, turn: Turn) {
        let what = Shape::Picture { picture, on, turn };
        list.add(Drawn::new(Layer::Warning, self.at.y(), what).tinted(self.tint));
    }

    /// Lays a picture drawn at `drawn_at` times its size with its middle there.
    fn centered(&self, list: &mut DrawList, name: &str, drawn_at: f64, middle: Vec2) {
        if let Some(picture) = self.pictures.find(name) {
            let size = self.pictures.region(picture).size / drawn_at;
            self.lay(
                list,
                picture,
                Rect::at(middle - size * 0.5, size),
                Turn::default(),
            );
        }
    }

    /// Lays the cloud and its dots, `down` px lower than over her head, and answers the signs' middle in it. It comes down
    /// and goes aside in one movement, so that it is clear of her head by the time it is as low.
    fn cloud(&self, list: &mut DrawList, name: &str, (side, down): (CloudSide, f64)) -> Vec2 {
        let cloud = self.pictures.find(name);
        let size = cloud.map_or(Vec2::ZERO, |cloud| {
            self.pictures.region(cloud).size / DRAWN_AT
        });
        let aside = floats::smoothstep(0.0, ROOM_OVER_HER_HEAD, down);
        let place = |over: Vec2, beside: Vec2| {
            // Aside first and then down, round her head and not across it.
            let across = aside * (2.0 - aside);
            let x = floats::lerpf(over.x(), beside.x() * side.sign(), across);
            let y = floats::lerpf(over.y(), beside.y(), aside * aside * aside);
            self.at + Vec2::new(x, y)
        };
        // The dots first: the cloud's edge lies over the one beside it.
        let small = place(SMALL_DOT_OVER_HER, SMALL_DOT_BESIDE_HER);
        self.centered(list, SMALL_DOT, DRAWN_AT, small);
        self.centered(list, DOT, DRAWN_AT, place(DOT_OVER_HER, DOT_BESIDE_HER));
        let far = (CLOUD_BESIDE_HER + size.x() * 0.5) * side.sign() * aside;
        let middle = self.at + OVER_HER + Vec2::new(far, down);
        self.centered(list, name, DRAWN_AT, middle);
        middle
    }

    /// Lays the thing's sign, and the action's beside it, the two centered in their cloud.
    fn signs(
        &self,
        list: &mut DrawList,
        (thing, action): (ThingSign, Option<ActionSign>),
        place: (CloudSide, f64),
    ) {
        let cloud = if action.is_some() {
            CLOUD_OF_TWO
        } else {
            CLOUD_OF_ONE
        };
        let middle = self.cloud(list, cloud, place);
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
            let corner = Vec2::new(left, -size.y() * 0.5);
            // On a whole px of its drawing, so that its edges stay as sharp as they are drawn.
            let corner = (corner * DRAWN_AT).round() / DRAWN_AT;
            self.lay(list, picture, Rect::at(middle + corner, size), turn);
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
        let foot = self.at - Vec2::new(0.0, FOOT_HEIGHT);
        if let Some(cloud) = self.pictures.find(CLOUD_OF_A_PICTURE) {
            let size = self.pictures.region(cloud).size;
            let corner = foot - Vec2::new(size.x() * 0.5, size.y());
            self.lay(list, cloud, Rect::at(corner, size), Turn::default());
        }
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
        let center = foot + PAPER_CENTER;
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
            let corner = (Vec2::new(seat_middle, center.y()) - turned * 0.5 - foot).round();
            // A turned picture is laid unturned about the middle of the box it fills turned.
            let on = Rect::at(foot + corner + (turned - unturned) * 0.5, unturned);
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
        let ThoughtOverHer {
            her,
            thought,
            view,
            stands,
        } = *over;
        if !her.is_shown {
            return;
        }
        // It hangs over her and goes into the dark of a tunnel with what else does, and it leaves by fading.
        let left = (1.0 - floats::clampf(her.in_the_dark, 0.0, 1.0)) as f32;
        let strength = floats::clampf(thought.strength, 0.0, 1.0) as f32;
        let at = her.place_before.lerp(her.place, between);
        let laid = Laid {
            at,
            tint: Color {
                r: left,
                g: left,
                b: left,
                a: left * strength,
            },
            pictures,
        };
        match &thought.thing {
            ThingSeen::Sign(sign) => {
                let [from, to] = stands.down;
                let slid = floats::lerpf(from, to, between);
                // The clock keeps its room in every picture, a closer one too.
                let down = floats::maxf(slid, pushed_down(at, view));
                laid.signs(list, (*sign, thought.action), (stands.side, down));
            }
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
