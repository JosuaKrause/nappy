//! **The named quantities of a step**: what the recorder writes from the old game and the new game writes of itself, in
//! this order and these widths, so that the comparer can name the first step, thing and quantity that differ.
//!
//! **Only what a thing is, never how a class holds it.** The insides of the two games differ; the place, the pace and
//! what is drawn may not.
//!
//! **The form of a file.** Little-endian throughout. The four bytes `NSTP`, a `u32` 1 for this form, a `u32` for the
//! number of sections. Then the steps, each: its number as `u32`, and for every section of [`SECTIONS`] in order a `u32`
//! with how many things follow, and each thing as its section's quantities in order. A section that a run cannot fill
//! (there is no crowd in the building) says 0. Things stand in the order the game walks them, which is itself compared.
//!
//! **A step is taken at its end**, after [`crate::StepPart::ToldIsRead`]. Her orders are those given in the step,
//! whoever gave them, before they are carried out.
//!
//! **What is drawn is taken at the step's own moment**: every thing at its place after the step, none between two
//! ([`crate::StepPart`]'s end, `between` 1 for a look). That is the one moment both games can give. The old game draws
//! only what a screen asks for, and its order by feet is not to be read off it, so the recorder works the list out from
//! the nodes: every canvas item that is visible in the tree and lies in the picture grown by a tile, in the order of
//! layer, feet and place in the tree, each with the calls its drawing makes. **Two kinds are left out on both sides**:
//! the still ground (tiles, decals, the houses' shadows), which is dawn's and compared there, and the twelve repeats of
//! a halo, of which the first alone is written, its strength in the tint. A shadow is written once for each oval or
//! picture. A line of text is one thing, its outline none.
//!
//! **What is not there has a number of its own**: a car that holds no box writes [`NO_CELL`] twice and one with no turn
//! -1 for what it covered; an event that has no flock writes 0. A place that is nowhere is infinite, as in the old game.
//!
//! **A word** (a row, a picture, a cause) is written as Godot's `String.hash()` of it ([`base::hash`]), and the words of
//! a run stand once in a text file beside the recording, one a line, so that the comparer can say them. A number of
//! the new game (an [`facts::EventId`]) is in no quantity, since the old game has none: a thing is told by its place in
//! the order.

/// Where a car holds no box: a cell no city has.
pub const NO_CELL: i32 = i32::MIN;

/// How many bytes a quantity takes, and as what they are read.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Width {
    /// Half a place, as Godot keeps it.
    F32,
    /// A number of GDScript.
    F64,
    I32,
    U32,
    /// A small count or a yes (1) or no (0).
    U8,
    /// The hash of a word.
    Word,
}

impl Width {
    /// Its bytes.
    pub const fn bytes(self) -> usize {
        match self {
            Self::F64 => 8,
            Self::F32 | Self::I32 | Self::U32 | Self::Word => 4,
            Self::U8 => 1,
        }
    }
}

/// One named quantity.
pub type Quantity = (&'static str, Width);

/// A kind of thing and what is written of each.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Section {
    pub name: &'static str,
    pub quantities: &'static [Quantity],
}

use Width::{F32, F64, I32, U8, U32, Word};

/// Every section, in the order it is written.
pub const SECTIONS: [Section; 12] = [
    // One thing. In the runs of rung 4 her place and the camera's are given and equal for that reason alone.
    Section {
        name: "her",
        quantities: &[
            ("place.x", F32),
            ("place.y", F32),
            ("facing.x", F32),
            ("facing.y", F32),
            ("velocity.x", F32),
            ("velocity.y", F32),
            ("run excess", F64),
            // The bits, from the lowest: detained, led, hidden in a hut.
            ("hold", U8),
            // 0 none, 1 soon, 2 now.
            ("alert", U8),
            // In shares of a cycle.
            ("stride", F64),
        ],
    },
    // One thing: the noted place and how far the drawn one can stand off it.
    Section {
        name: "camera",
        quantities: &[("place.x", F32), ("place.y", F32), ("margin", F64)],
    },
    // One thing.
    Section {
        name: "baby",
        quantities: &[
            ("excitement", F64),
            ("sleepiness", F64),
            ("incoming", F64),
            ("decay", F64),
            ("state", U8),
        ],
    },
    // One thing.
    Section {
        name: "day",
        quantities: &[
            ("phase", U8),
            ("seconds left", F64),
            ("nerves", I32),
            ("resistance", I32),
            ("owed ahead", U32),
        ],
    },
    // One for each order, in the order given. Which it is is its line in [`crate::HerOrder`], from 0; the four numbers
    // are its own, in the order they stand there, 0 where it has fewer. A mark's level and its source are numbers too.
    Section {
        name: "orders to her",
        quantities: &[
            ("which", U8),
            ("first", F64),
            ("second", F64),
            ("third", F64),
            ("fourth", F64),
        ],
    },
    Section {
        name: "walkers",
        quantities: &[
            ("place.x", F32),
            ("place.y", F32),
            ("velocity.x", F32),
            ("velocity.y", F32),
            ("speed", F64),
            ("lane", I32),
            // The bits, from the lowest: held back, at a hut, inside one, waits at a curb, on a road.
            ("doing", U8),
        ],
    },
    Section {
        name: "cars",
        quantities: &[
            ("place.x", F32),
            ("place.y", F32),
            ("heading.x", F32),
            ("heading.y", F32),
            ("speed", F64),
            ("lane", I32),
            ("covered of its turn", F64),
            ("box held.x", I32),
            ("box held.y", I32),
            // The bits, from the lowest: held back, sounds its horn, waits for people, waits for her.
            ("doing", U8),
        ],
    },
    // The live events, in the order they came into the world.
    Section {
        name: "events",
        quantities: &[
            ("row", Word),
            ("place.x", F32),
            ("place.y", F32),
            ("facing.x", F32),
            ("facing.y", F32),
            // The line in [`crate::EventPhase`], from 0.
            ("phase", U8),
            ("clock", F64),
            ("travelled", F64),
            ("intensity", F64),
            ("gives her", F64),
            // Its birds' or beasts' places added up, 0 for one that is no flock.
            ("flock.x", F32),
            ("flock.y", F32),
        ],
    },
    Section {
        name: "warnings",
        quantities: &[
            ("row", Word),
            ("points at.x", F32),
            ("points at.y", F32),
            ("seconds left", F64),
        ],
    },
    // What was written on the ground in this step, in the order written: each tile of a body, a post or a closure that
    // was laid or taken up. "Shut for" is the layers a mover is stopped by there from now on, as the bits of
    // [`facts::Mover`] (ground 1, posts 2 and on); 0 says that nothing shuts it any more.
    Section {
        name: "ground written",
        quantities: &[("tile.x", I32), ("tile.y", I32), ("shut for", I32)],
    },
    // What happened: [`crate::Told::signal`] and [`crate::Told::about`], the one table of the old names. What has no
    // signal is left out.
    Section {
        name: "told",
        quantities: &[("signal", Word), ("about", Word)],
    },
    // The list of what is drawn over the still ground, in the order it is drawn: the world's by layer and feet, then the
    // screen's own (the bars, the words, the badges, the bubble), in px of the screen. A line of text is one thing whose
    // picture is the text.
    Section {
        name: "drawn",
        quantities: &[
            // Its name in the table of pictures; for a filled shape or a line the word of its kind ("rectangle",
            // "outline", "line").
            ("picture", Word),
            // The part of the picture that is laid, in the picture's px; all 0 for the whole.
            ("part.x", F32),
            ("part.y", F32),
            ("part width", F32),
            ("part height", F32),
            ("layer", U8),
            ("at.x", F32),
            ("at.y", F32),
            ("width", F32),
            ("height", F32),
            // Clockwise, in radians; for a picture on a slant the angle of its upper edge.
            ("turned by", F32),
            ("is mirrored", U8),
            // The row of colors a picture by numbers is worn in, -1 for one in its own.
            ("coat", I32),
            // Red, green, blue and alpha, each 0 to 255, the red lowest.
            ("tint", U32),
        ],
    },
];

impl Section {
    /// The bytes one thing takes.
    pub fn bytes(&self) -> usize {
        self.quantities.iter().map(|(_, width)| width.bytes()).sum()
    }
}

/// Writes one step after another in the form above. The recorder's GDScript is held to the same bytes by reading them
/// back through [`SECTIONS`].
#[derive(Clone, Debug)]
pub struct StepWriter {
    bytes: Vec<u8>,
    section: usize,
}

/// One value on its way into a file; its kind has to be the quantity's.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Value {
    F32(f32),
    F64(f64),
    I32(i32),
    U32(u32),
    U8(u8),
    Word(u32),
}

impl Value {
    fn width(self) -> Width {
        match self {
            Self::F32(_) => F32,
            Self::F64(_) => F64,
            Self::I32(_) => I32,
            Self::U32(_) => U32,
            Self::U8(_) => U8,
            Self::Word(_) => Word,
        }
    }
}

impl Default for StepWriter {
    fn default() -> Self {
        let mut bytes = b"NSTP".to_vec();
        bytes.extend(1u32.to_le_bytes());
        bytes.extend(u32::try_from(SECTIONS.len()).expect("few").to_le_bytes());
        Self {
            bytes,
            section: SECTIONS.len(),
        }
    }
}

impl StepWriter {
    /// Begins a step.
    ///
    /// # Panics
    /// Where the step before lacks a section.
    pub fn begin_step(&mut self, step: u32) {
        assert_eq!(
            self.section,
            SECTIONS.len(),
            "the step before {step} lacks a section"
        );
        self.section = 0;
        self.bytes.extend(step.to_le_bytes());
    }

    /// Writes the next section, a list of values for each of its things.
    ///
    /// # Panics
    /// Where it is not `name`'s turn, or a thing's values are not the section's quantities: a recording with a quantity
    /// too few is worse than none.
    pub fn section(&mut self, name: &str, things: &[Vec<Value>]) {
        let section = &SECTIONS[self.section];
        assert_eq!(section.name, name, "the sections stand in one order");
        self.section += 1;
        self.bytes
            .extend(u32::try_from(things.len()).expect("few").to_le_bytes());
        for thing in things {
            let widths: Vec<Width> = thing.iter().map(|value| value.width()).collect();
            let wanted: Vec<Width> = section.quantities.iter().map(|(_, width)| *width).collect();
            assert_eq!(widths, wanted, "the quantities of {name}");
            for value in thing {
                match value {
                    Value::F32(value) => self.bytes.extend(value.to_le_bytes()),
                    Value::F64(value) => self.bytes.extend(value.to_le_bytes()),
                    Value::I32(value) => self.bytes.extend(value.to_le_bytes()),
                    Value::U32(value) | Value::Word(value) => {
                        self.bytes.extend(value.to_le_bytes())
                    }
                    Value::U8(value) => self.bytes.push(*value),
                }
            }
        }
    }

    /// The file so far.
    pub fn bytes(&self) -> &[u8] {
        &self.bytes
    }
}

#[cfg(test)]
mod tests {
    use super::{SECTIONS, StepWriter, Value};

    #[test]
    fn a_step_is_as_long_as_its_things_say() {
        let mut file = StepWriter::default();
        let head = file.bytes().len();
        file.begin_step(241);
        for section in &SECTIONS {
            let things = if section.name == "camera" {
                vec![vec![
                    Value::F32(3707.717),
                    Value::F32(4422.004),
                    Value::F64(12.0),
                ]]
            } else {
                Vec::new()
            };
            file.section(section.name, &things);
        }
        let camera = SECTIONS
            .iter()
            .find(|section| section.name == "camera")
            .expect("a camera");
        assert_eq!(
            file.bytes().len() - head,
            4 + 4 * SECTIONS.len() + camera.bytes()
        );
    }

    #[test]
    #[should_panic(expected = "the quantities of her")]
    fn a_thing_that_lacks_a_quantity_is_never_written() {
        let mut file = StepWriter::default();
        file.begin_step(0);
        file.section("her", &[vec![Value::F32(1.0)]]);
    }

    #[test]
    fn no_section_and_no_quantity_of_one_has_a_name_twice() {
        for (line, section) in SECTIONS.iter().enumerate() {
            assert!(
                SECTIONS[..line]
                    .iter()
                    .all(|before| before.name != section.name),
                "{}",
                section.name
            );
            for (place, (name, _)) in section.quantities.iter().enumerate() {
                assert!(
                    section.quantities[..place]
                        .iter()
                        .all(|(before, _)| before != name),
                    "{name}"
                );
            }
        }
    }
}
