//! What a door under her does: the black, her place behind the other door, and the black gone again; and the exit, whose
//! black stays until the city stands. Replaces "transitions" of `src/interior/interior_scene.gd`.

use crate::building::Building;
use crate::layout::{Door, Part};
use base::floats::{maxf, minf};
use base::{Vec2, tuning};
use facts::WorldMap;
use ports::{ReleaseLatch, Told};

/// How long the screen takes to go black, and to come back from it, in seconds.
const FADE: f64 = 0.35;

/// How far from where a door put her down she has to go before a door takes her again, in px.
const RELEASED_BEYOND: f64 = tuning::TILE_SIZE as f64 * 1.5;

/// How far off its tile's middle, toward its opening, she stands to be going back in at a door she has not left yet, in px:
/// pressed against the wall behind it she is 2 px off.
const GOING_BACK_IN: f64 = 1.0;

/// Where a fade goes.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Fade {
    None,
    /// To black, from this dark, for so long already, and what comes then.
    Closing {
        from: f64,
        gone: f64,
        then: Behind,
    },
    /// Black until somebody clears it: the exit's, for however long the city takes to stand.
    Held,
    /// From this dark back to the picture, for so long already.
    Opening {
        from: f64,
        gone: f64,
    },
}

/// What is behind the black.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Behind {
    /// The door she comes out at.
    Door(Door),
    Exit,
}

/// The building's doors as she walks over them.
///
/// A door's tile is both where she goes in and where she comes out, so coming out arms a latch round her, and no door takes
/// her before she has left its circle.
#[derive(Clone, Debug)]
pub struct Doors {
    fade: Fade,
    /// How black the screen is, 0 to 1.
    black: f64,
    latch: ReleaseLatch,
    /// Where she was at the last picture, or where a door has put her since.
    was_at: Vec2,
    /// The part the picture is lit for.
    lit_for: Option<Part>,
}

impl Doors {
    /// The doors as she stands at her own.
    pub fn new(building: &Building) -> Self {
        Self {
            fade: Fade::None,
            black: 0.0,
            latch: ReleaseLatch::default(),
            was_at: Vec2::INF,
            lit_for: building.part_at(building.start()),
        }
    }

    /// Once a picture, at [`ports::PicturePart::BuildingsDoors`], unless the game is stopped, with her at `her`: whether
    /// she stands in a door or at the exit, and `delta` seconds of the black. What happens is told
    /// ([`Told::CameThroughADoor`], [`Told::ReachedTheExit`]).
    ///
    /// `is_chased` is [`ports::LiveEvents::is_chased`]: with somebody after her, the door she has just come out of takes
    /// her back as soon as she turns to it.
    pub fn picture(
        &mut self,
        building: &Building,
        her: Vec2,
        is_chased: bool,
        delta: f64,
        told: &mut Vec<Told>,
    ) {
        self.lit_for = building.part_at(her);
        self.latch.update(her);
        let from = std::mem::replace(&mut self.was_at, her);
        if !matches!(self.fade, Fade::Closing { .. } | Fade::Held)
            && let Some(behind) = self.takes_her(building, from, her, is_chased)
        {
            self.fade = Fade::Closing {
                from: self.black,
                gone: 0.0,
                then: behind,
            };
        }
        self.fade_on(building, delta, told);
    }

    /// The black goes at once back to the picture: once the city stands behind the exit, and as a lost section begins
    /// again. A door she was on her way through does not carry her off any more.
    pub fn clear(&mut self) {
        self.fade = if self.black > 0.0 {
            Fade::Opening {
                from: self.black,
                gone: 0.0,
            }
        } else {
            Fade::None
        };
    }

    /// How black the screen is, 0 to 1, laid over everything ([`paint::Layer::Screen`]).
    pub fn black(&self) -> f64 {
        self.black
    }

    /// The part whose light lies over the picture: hers, and from the moment she is put down behind a door that one's.
    pub fn lit_for(&self) -> Option<Part> {
        self.lit_for
    }

    /// What the ground under her leads to, if it takes her now.
    fn takes_her(
        &self,
        building: &Building,
        from: Vec2,
        her: Vec2,
        is_chased: bool,
    ) -> Option<Behind> {
        let tile = building.world_to_tile(her);
        if let Some(door) = building.plan.door_on(tile) {
            let is_free =
                !self.latch.holds() || (is_chased && turns_back_in(building, door, from, her));
            let other = building.plan.door(door.leads_to)?;
            return is_free.then_some(Behind::Door(*other));
        }
        (tile == building.plan.exit && !self.latch.holds()).then_some(Behind::Exit)
    }

    /// The time left over at one end of the fade goes on into the next.
    fn fade_on(&mut self, building: &Building, delta: f64, told: &mut Vec<Told>) {
        let mut left = delta;
        if let Fade::Closing { from, gone, then } = self.fade {
            let gone = gone + left;
            self.black = toward(from, 1.0, gone);
            if gone < FADE {
                self.fade = Fade::Closing { from, gone, then };
                return;
            }
            left = gone - FADE;
            match then {
                Behind::Door(door) => {
                    self.put_down_behind(building, &door, told);
                    self.fade = Fade::Opening {
                        from: 1.0,
                        gone: 0.0,
                    };
                }
                Behind::Exit => {
                    told.push(Told::ReachedTheExit);
                    self.fade = Fade::Held;
                    return;
                }
            }
        }
        if let Fade::Opening { from, gone } = self.fade {
            let gone = gone + left;
            self.black = toward(from, 0.0, gone);
            self.fade = if gone < FADE {
                Fade::Opening { from, gone }
            } else {
                Fade::None
            };
        }
    }

    fn put_down_behind(&mut self, building: &Building, door: &Door, told: &mut Vec<Told>) {
        let at = building.comes_out_at(door);
        self.latch.arm(at, RELEASED_BEYOND + door.lower_by);
        self.was_at = at;
        self.lit_for = Part::at(door.tile);
        told.push(Told::CameThroughADoor {
            at,
            look: Vec2::UP,
            black: FADE,
        });
    }
}

/// How dark a fade from `from` to `to` is after `gone` seconds.
fn toward(from: f64, to: f64, gone: f64) -> f64 {
    from + (to - from) * minf(maxf(gone, 0.0) / FADE, 1.0)
}

/// Whether she, come from `from` to `her` on the tile of the door she came out at, goes back in: she steps onto it toward
/// its opening, or presses into that. Standing where she was put down is neither, and nor is crossing it on her way down.
fn turns_back_in(building: &Building, door: &Door, from: Vec2, her: Vec2) -> bool {
    let opening = if Part::at(door.tile).is_some_and(Part::is_a_stairwell) {
        Vec2::UP
    } else {
        Vec2::DOWN
    };
    let steps_in = building.world_to_tile(from) != door.tile && (her - from).dot(opening) > 0.0;
    steps_in || (her - building.tile_to_world(door.tile)).dot(opening) > GOING_BACK_IN
}

#[cfg(test)]
mod tests;
