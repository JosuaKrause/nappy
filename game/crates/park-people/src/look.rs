//! **One of a park's people as they are drawn**: who they are, which way they face, and the pictures of them, rendered
//! from the modeled pedestrian and a modeled child (`art/illustrated/park-people/`), with the bench of who sits
//! (`park-benches/`) and the swing of who swings or pushes (`park-swings/`).
//!
//! **A person is three pictures, one over the other**: the coat, in grays and the same for everybody, tinted with the
//! person's own color; the hands, legs and shoes of one person; and the head of one person. So a blink is another head, a
//! breath another coat with the head a pixel higher, and nobody needs a picture of every look in every pose. The long
//! shadow falls the one way whichever way the person faces.
//!
//! Every picture a person can need is found once, when they are placed ([`FigureLook::new`]); drawing them makes no
//! name and looks nothing up.
//!
//! Replaces `src/city/park_person_look.gd` and `src/city/park_kit.gd`.

use crate::clock::{self, LOOKS};
use crate::swing;
use base::Vec2;
use facts::Playground;
use paint::{DrawList, Drawn, Layer, PictureId, Pictures, Shadow, Shape};
use rows::park_person_clock::Pose;
use rows::park_seat::{self, BENCH_GROUND, BENCH_SHADOW_GROUND, EAST, NORTH, SOUTH, WEST};

/// Who stands with a paper cup in the hand; the others' arms hang loose.
const WITH_A_CUP: [&str; 2] = ["gray", "long"];

const PEOPLE: &str = "illustrated/park-people";
const BENCHES: &str = "illustrated/park-benches";
const SWINGS: &str = "illustrated/park-swings";
const SHADOWS: &str = "illustrated/long-shadows";

/// Where the middle of the bench lies on the ground on every picture of who sits there.
const SITTER_GROUND: Vec2 = Vec2::new(21.0, 24.0);
/// Where the person's ground point is on each canvas, and for a head the middle of it.
const SITTING_GROUND: Vec2 = Vec2::new(9.0, 22.0);
const STANDING_GROUND: Vec2 = Vec2::new(11.0, 30.0);
const CHILD_GROUND: Vec2 = Vec2::new(15.0, 12.0);
const GROUND_ON_FOOT: Vec2 = Vec2::new(8.0, 17.0);
const MIDDLE_OF_A_HEAD: Vec2 = Vec2::new(8.0, 7.0);
const STANDING_SHADOW_GROUND: Vec2 = Vec2::new(26.0, 3.0);
const CHILD_SHADOW_GROUND: Vec2 = Vec2::new(16.0, 5.0);
const SHADOW_GROUND_ON_FOOT: Vec2 = Vec2::new(18.0, 4.0);

/// Where the middle of the head is from the ground point, in px, by the way the person faces and the pose. While the
/// chest is up it is a pixel higher ([`BREATH`]).
const HEAD_AT: &[(&str, &str, f64, f64)] = &[
    (SOUTH, "rests", 0.0, -23.0),
    (SOUTH, "leans", 0.0, -17.0),
    (SOUTH, "crosses", 0.0, -23.0),
    (SOUTH, "to_lean_1", 0.0, -22.0),
    (SOUTH, "to_lean_2", 0.0, -21.0),
    (SOUTH, "to_lean_3", 0.0, -19.0),
    (SOUTH, "to_cross_1", 0.0, -23.0),
    (SOUTH, "to_cross_2", 0.0, -23.0),
    (SOUTH, "to_cross_3", 0.0, -23.0),
    (SOUTH, "stands", 0.0, -27.0),
    (SOUTH, "weight_left", 2.0, -27.0),
    (SOUTH, "weight_right", -2.0, -27.0),
    (EAST, "stands", 0.0, -28.0),
    (EAST, "weight_left", 0.0, -28.0),
    (EAST, "weight_right", 0.0, -26.0),
    (WEST, "stands", 0.0, -28.0),
    (WEST, "weight_left", 0.0, -26.0),
    (WEST, "weight_right", 0.0, -28.0),
    (SOUTH, "digs_1", 0.0, -9.0),
    (SOUTH, "digs_2", 0.0, -10.0),
    (SOUTH, "digs_3", 0.0, -10.0),
    (SOUTH, "digs_4", 0.0, -10.0),
    (SOUTH, "smooths_1", 0.0, -10.0),
    (SOUTH, "smooths_2", 0.0, -10.0),
    (SOUTH, "smooths_3", 0.0, -10.0),
    (EAST, "digs_1", 3.0, -11.0),
    (EAST, "digs_2", 3.0, -11.0),
    (EAST, "digs_3", 2.0, -12.0),
    (EAST, "digs_4", 2.0, -12.0),
    (EAST, "smooths_1", 3.0, -11.0),
    (EAST, "smooths_2", 3.0, -11.0),
    (EAST, "smooths_3", 3.0, -11.0),
    (WEST, "digs_1", -3.0, -11.0),
    (WEST, "digs_2", -3.0, -11.0),
    (WEST, "digs_3", -2.0, -12.0),
    (WEST, "digs_4", -2.0, -12.0),
    (WEST, "smooths_1", -3.0, -11.0),
    (WEST, "smooths_2", -3.0, -11.0),
    (WEST, "smooths_3", -3.0, -11.0),
];
const BREATH: Vec2 = Vec2::new(0.0, -1.0);

/// The same for who sits on a bench facing east, and facing away from the viewer; facing west it is east's to the other
/// side. By the poses of [`clock::SITTING_POSES`].
const BENCH_HEAD_FACING_EAST: [Vec2; 9] = [
    Vec2::new(-3.0, -21.0),
    Vec2::new(5.0, -20.0),
    Vec2::new(-3.0, -21.0),
    Vec2::new(-1.0, -22.0),
    Vec2::new(1.0, -21.0),
    Vec2::new(3.0, -21.0),
    Vec2::new(-3.0, -21.0),
    Vec2::new(-3.0, -21.0),
    Vec2::new(-3.0, -21.0),
];
const BENCH_HEAD_FACING_NORTH: [Vec2; 9] = [
    Vec2::new(0.0, -20.0),
    Vec2::new(0.0, -23.0),
    Vec2::new(0.0, -20.0),
    Vec2::new(0.0, -21.0),
    Vec2::new(0.0, -22.0),
    Vec2::new(0.0, -23.0),
    Vec2::new(0.0, -20.0),
    Vec2::new(0.0, -20.0),
    Vec2::new(0.0, -20.0),
];

/// Everything any of these pictures covers, the shadows included, from where the person is placed.
pub(crate) const REACH_FROM: Vec2 = Vec2::new(-36.0, -42.0);
pub(crate) const REACH_SIZE: Vec2 = Vec2::new(62.0, 74.0);

/// One picture of a person: which, and where its upper left corner lies from their place.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Piece {
    pub picture: PictureId,
    pub at: Vec2,
}

/// The pictures of a person in one pose, in the order they are laid: what is under them (the bench, the seat of the
/// swing), the coat with the chest down and up, the hands and legs, where the head goes, what of the bench stands before
/// them; and their shadow.
#[derive(Clone, Copy, Debug)]
struct Frame {
    pose: &'static str,
    under: Option<Piece>,
    coat: [Option<Piece>; 2],
    trim: Option<Piece>,
    head: Vec2,
    over: Option<Piece>,
    shadow: Option<Piece>,
}

/// Everything one person can be drawn with.
#[derive(Clone, Debug)]
pub(crate) struct FigureLook {
    kind: Pose,
    frames: Vec<Frame>,
    heads: [Option<PictureId>; 4],
    /// What is left where they were once they have got up, for who sat or played in the sand.
    stays: Option<Piece>,
    stays_shadow: Option<Piece>,
}

/// Finds pictures by name and keeps those the table has not.
pub(crate) struct Finder<'a> {
    pub pictures: &'a dyn Pictures,
    pub missing: &'a mut Vec<String>,
}

impl Finder<'_> {
    fn find(&mut self, name: &str) -> Option<PictureId> {
        let found = self.pictures.find(name);
        if found.is_none() && !self.missing.iter().any(|had| had == name) {
            self.missing.push(name.to_owned());
        }
        found
    }

    /// The picture of this name whose point `ground` lies on the person's place.
    fn piece(&mut self, name: &str, ground: Vec2) -> Option<Piece> {
        self.find(name).map(|picture| Piece {
            picture,
            at: -ground,
        })
    }
}

impl FigureLook {
    /// The pictures of somebody of `kind`: `who` of the grown-ups or the children, facing `way`, and for a child in the
    /// sand at which `play`.
    pub(crate) fn new(
        kind: Pose,
        who: &str,
        way: &str,
        play: &str,
        finder: &mut Finder<'_>,
    ) -> Self {
        let heads = heads(kind, who, way, finder);
        let mut look = Self {
            kind,
            frames: Vec::new(),
            heads,
            stays: None,
            stays_shadow: None,
        };
        match kind {
            Pose::Sitting => {
                look.stays = finder.piece(&format!("{BENCHES}/bench_{way}"), BENCH_GROUND);
                look.stays_shadow =
                    finder.piece(&format!("{SHADOWS}/bench_{way}"), BENCH_SHADOW_GROUND);
                for (number, pose) in clock::SITTING_POSES.into_iter().enumerate() {
                    let frame = sitting(number, pose, who, way, look.stays, finder);
                    look.frames.push(frame);
                }
            }
            Pose::Standing => {
                let hand = if WITH_A_CUP.contains(&who) {
                    "cup"
                } else {
                    "loose"
                };
                for pose in clock::STANDING_POSES {
                    let held = format!("stander_{way}_{pose}_{hand}");
                    let coat = ["", "_in"].map(|breath| {
                        finder.piece(&format!("{PEOPLE}/{held}{breath}_coat"), STANDING_GROUND)
                    });
                    look.frames.push(Frame {
                        pose,
                        under: None,
                        coat,
                        trim: finder.piece(&format!("{PEOPLE}/{held}_trim_{who}"), STANDING_GROUND),
                        head: head_over(way, pose) - MIDDLE_OF_A_HEAD,
                        over: None,
                        shadow: finder
                            .piece(&format!("{SHADOWS}/park_{held}"), STANDING_SHADOW_GROUND),
                    });
                }
            }
            Pose::Child => {
                let shadow = finder.piece(
                    &format!("{SHADOWS}/park_child_{way}_{play}"),
                    CHILD_SHADOW_GROUND,
                );
                look.stays =
                    finder.piece(&format!("{PEOPLE}/child_{way}_{play}_left"), CHILD_GROUND);
                look.stays_shadow = finder.piece(
                    &format!("{SHADOWS}/park_child_{way}_{play}_left"),
                    CHILD_SHADOW_GROUND,
                );
                let poses: &[&'static str] = if play == clock::PLAYS[0] {
                    &clock::DIGGING
                } else {
                    &clock::SMOOTHING
                };
                for &pose in poses {
                    let held = format!("child_{way}_{pose}");
                    let coat = finder.piece(&format!("{PEOPLE}/{held}_coat"), CHILD_GROUND);
                    look.frames.push(Frame {
                        pose,
                        under: None,
                        coat: [coat, coat],
                        trim: finder.piece(&format!("{PEOPLE}/{held}_trim_{who}"), CHILD_GROUND),
                        head: head_over(way, pose) - MIDDLE_OF_A_HEAD,
                        over: None,
                        shadow,
                    });
                }
            }
            Pose::ChildSwinging => {
                for pose in swing::SWINGS {
                    let frame = at_the_swings(kind, pose, who, finder);
                    look.frames.push(frame);
                }
                for pose in swing::LEFT {
                    look.frames.push(Frame {
                        pose,
                        under: seat(pose, finder),
                        coat: [None, None],
                        trim: None,
                        head: Vec2::ZERO,
                        over: None,
                        shadow: finder.piece(
                            &format!("{SHADOWS}/swings_{pose}"),
                            swing::CHILD_SHADOW_GROUND + Playground::BEFORE_THE_FRAME,
                        ),
                    });
                }
            }
            Pose::ChildPushing => {
                for pose in swing::PUSHING {
                    let frame = at_the_swings(kind, pose, who, finder);
                    look.frames.push(frame);
                }
            }
        }
        look
    }

    /// Writes the person at `place` in `pose` on the list: their shadow and their pictures, the coat in `coat`. Once they
    /// `have_left`, what stays where they were: the bench, the seat of the swing as it hangs, or the pail and the dug
    /// sand, and of who stood or pushed nothing.
    pub(crate) fn draw(&self, seen: &Now, pictures: &dyn Pictures, list: &mut DrawList) {
        let lay = |list: &mut DrawList, piece: Option<Piece>, tint| {
            if let Some(piece) = piece {
                let size = pictures.region(piece.picture).size;
                let on = base::Rect::at(seen.place + piece.at, size);
                let what = Shape::picture(piece.picture, on);
                list.add(Drawn::new(Layer::Entities, seen.place.y(), what).tinted(tint));
            }
        };
        let white = base::Color::WHITE;
        let frame = self.frames.iter().find(|frame| frame.pose == seen.pose);
        if seen.has_left {
            let (stays, shadow) = match (self.kind, frame) {
                (Pose::ChildSwinging, Some(frame)) => (frame.under, frame.shadow),
                (Pose::ChildSwinging, None) => (None, None),
                (Pose::Sitting | Pose::Child, _) => (self.stays, self.stays_shadow),
                (Pose::Standing | Pose::ChildPushing, _) => (None, None),
            };
            cast(shadow, seen.place, pictures, list);
            lay(list, stays, white);
            return;
        }
        let Some(frame) = frame else {
            return;
        };
        cast(frame.shadow, seen.place, pictures, list);
        lay(list, frame.under, white);
        lay(list, frame.coat[usize::from(seen.breathes_in)], seen.coat);
        lay(list, frame.trim, white);
        let look = LOOKS.iter().position(|look| *look == seen.look);
        if let Some(picture) = look.and_then(|look| self.heads[look]) {
            let breath = if seen.breathes_in { BREATH } else { Vec2::ZERO };
            lay(
                list,
                Some(Piece {
                    picture,
                    at: frame.head + breath,
                }),
                white,
            );
        }
        lay(list, frame.over, white);
    }
}

/// What a person does at the moment they are drawn.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Now {
    pub place: Vec2,
    pub coat: base::Color,
    pub pose: &'static str,
    pub look: &'static str,
    pub breathes_in: bool,
    /// Whether they have got up and gone.
    pub has_left: bool,
}

/// The long shadow of whoever stands at `place`.
fn cast(shadow: Option<Piece>, place: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
    if let Some(piece) = shadow {
        let shadow = Shadow::Rendered(piece.picture, place + piece.at);
        paint::cast(&[shadow], place, pictures, list);
    }
}

/// The heads of one person, one for each of [`LOOKS`]. From behind no blink shows. From a side of a bench it is the head
/// they stand with.
fn heads(kind: Pose, who: &str, way: &str, finder: &mut Finder<'_>) -> [Option<PictureId>; 4] {
    LOOKS.map(|look| {
        if kind == Pose::Sitting && way == NORTH {
            let seen = if look == clock::EYES_SHUT {
                clock::AHEAD
            } else {
                look
            };
            finder.find(&format!("{BENCHES}/head_north_{who}_{seen}"))
        } else {
            finder.find(&format!("{PEOPLE}/head_{way}_{who}_{look}"))
        }
    })
}

/// Who sits, in the pose numbered `number` of [`clock::SITTING_POSES`]: facing the viewer as the people who stand are
/// drawn, on the bench's picture, and from a side or from behind with the pictures made for the bench, and what of it
/// stands before them.
fn sitting(
    number: usize,
    pose: &'static str,
    who: &str,
    way: &str,
    bench: Option<Piece>,
    finder: &mut Finder<'_>,
) -> Frame {
    let shadow = finder.piece(
        &format!("{SHADOWS}/bench_{way}_{}", clock::nearest_seated(pose)),
        BENCH_SHADOW_GROUND,
    );
    let (folder, ground) = if way == SOUTH {
        (PEOPLE, SITTING_GROUND)
    } else {
        (BENCHES, SITTER_GROUND)
    };
    let held = format!("sitter_{way}_{pose}");
    // There is a picture with the chest up in the three ways of sitting and not on the way between them.
    let up = if clock::is_on_the_way(pose) {
        ""
    } else {
        "_in"
    };
    let coat =
        ["", up].map(|breath| finder.piece(&format!("{folder}/{held}{breath}_coat"), ground));
    let head = if way == SOUTH {
        head_over(way, pose)
    } else if way == NORTH {
        BENCH_HEAD_FACING_NORTH[number]
    } else {
        let east = BENCH_HEAD_FACING_EAST[number];
        if way == park_seat::WEST {
            Vec2::new(-east.x(), east.y())
        } else {
            east
        }
    };
    let over = if way == SOUTH {
        None
    } else {
        finder.piece(&format!("{BENCHES}/bench_{way}_before"), BENCH_GROUND)
    };
    Frame {
        pose,
        under: bench,
        coat,
        trim: finder.piece(&format!("{folder}/{held}_trim_{who}"), ground),
        head: head - MIDDLE_OF_A_HEAD,
        over,
        shadow,
    }
}

/// The seat of the swing as it hangs in `pose`.
fn seat(pose: &str, finder: &mut Finder<'_>) -> Option<Piece> {
    finder.piece(
        swing::seat(pose),
        swing::SEAT_GROUND + Playground::BEFORE_THE_FRAME,
    )
}

/// Who swings, over the seat and its chains, or who pushes.
fn at_the_swings(kind: Pose, pose: &'static str, who: &str, finder: &mut Finder<'_>) -> Frame {
    let swings = kind == Pose::ChildSwinging;
    let up = if swings {
        Playground::BEFORE_THE_FRAME
    } else {
        Vec2::ZERO
    };
    let (ground, shadow_ground) = if swings {
        (swing::CHILD_GROUND, swing::CHILD_SHADOW_GROUND)
    } else {
        (swing::PUSHER_GROUND, swing::PUSHER_SHADOW_GROUND)
    };
    let under = if swings { seat(pose, finder) } else { None };
    let coat = finder.piece(&format!("{SWINGS}/{pose}_coat"), ground + up);
    Frame {
        pose,
        under,
        coat: [coat, coat],
        trim: finder.piece(&format!("{SWINGS}/{pose}_trim_{who}"), ground + up),
        head: swing::head_at(pose) - MIDDLE_OF_A_HEAD - up,
        over: None,
        shadow: finder.piece(&format!("{SHADOWS}/swings_{pose}"), shadow_ground + up),
    }
}

/// Where the middle of the head of somebody facing `way` in `pose` is, from the ground point.
fn head_over(way: &str, pose: &str) -> Vec2 {
    HEAD_AT
        .iter()
        .find(|(faces, held, _, _)| *faces == way && *held == pose)
        .map(|&(_, _, x, y)| Vec2::new(x, y))
        .expect("every pose has a place for its head")
}

mod on_foot;
pub(crate) use on_foot::{OnFoot, Walking};

#[cfg(test)]
mod tests;
