//! What the comparisons with the old game read: the folder of its answers, its table of pictures and the recorded bytes,
//! from the front.

use base::{Color, Rect, Vec2};
use paint::{PictureId, Pictures, Region, SheetId};
use std::path::PathBuf;

/// The old game's table of pictures: its names, and where each one's part lies.
pub(crate) struct OldSheets(pub(crate) Vec<(String, Region)>);

impl Pictures for OldSheets {
    fn find(&self, name: &str) -> Option<PictureId> {
        let line = self.0.binary_search_by(|(here, _)| here.as_str().cmp(name));
        line.ok()
            .and_then(|line| u32::try_from(line).ok())
            .map(PictureId)
    }
    fn region(&self, picture: PictureId) -> Region {
        self.0[picture.0 as usize].1
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.0[picture.0 as usize].0
    }
    fn of_the_ground(&self, _source: i64, _which: u32) -> Option<PictureId> {
        None
    }
}

/// The small set beside the tests, or the folder `OLD_GAME_ANSWERS` names.
pub(crate) fn answers() -> PathBuf {
    std::env::var("OLD_GAME_ANSWERS").map_or_else(
        |_| PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    )
}

/// The table written down in `file`, one picture a line: its name, its size, where its part begins and how large that is.
pub(crate) fn sheets(file: &str) -> OldSheets {
    let text = std::fs::read_to_string(answers().join(file)).expect("the names");
    let lines = text.lines().map(|line| {
        let mut words = line.split(' ');
        let name = words.next().expect("a name").to_owned();
        let numbers: Vec<f64> = words.map(|word| word.parse().expect("a number")).collect();
        let [wide, high, at_x, at_y, part_wide, part_high] = numbers[..] else {
            panic!("six numbers for {name}");
        };
        let region = Region {
            sheet: SheetId(0),
            rect: Rect::new(0.0, 0.0, part_wide, part_high),
            at: Vec2::new(at_x, at_y),
            size: Vec2::new(wide, high),
            is_by_number: false,
        };
        (name, region)
    });
    OldSheets(lines.collect())
}

/// A recording, read from the front.
pub(crate) struct Reader(Vec<u8>, usize);

impl Reader {
    pub(crate) fn of(file: &str) -> Self {
        Self(std::fs::read(answers().join(file)).expect("the answers"), 0)
    }
    pub(crate) fn has_more(&self) -> bool {
        self.1 < self.0.len()
    }
    fn take<const N: usize>(&mut self) -> [u8; N] {
        let bytes = self.0[self.1..self.1 + N]
            .try_into()
            .expect("so many bytes");
        self.1 += N;
        bytes
    }
    pub(crate) fn byte(&mut self) -> u8 {
        self.take::<1>()[0]
    }
    pub(crate) fn line(&mut self) -> usize {
        usize::from(u16::from_le_bytes(self.take()))
    }
    pub(crate) fn part(&mut self) -> f32 {
        f32::from_le_bytes(self.take())
    }
    pub(crate) fn number(&mut self) -> f64 {
        f64::from_le_bytes(self.take())
    }
    pub(crate) fn whole(&mut self) -> i64 {
        i64::from_le_bytes(self.take())
    }
    /// A text behind its length in bytes.
    pub(crate) fn text(&mut self) -> String {
        let length = u32::from_le_bytes(self.take()) as usize;
        let bytes = self.0[self.1..self.1 + length].to_vec();
        self.1 += length;
        String::from_utf8(bytes).expect("a text")
    }
    pub(crate) fn small(&mut self) -> i64 {
        i64::from(i32::from_le_bytes(self.take()))
    }
    pub(crate) fn place(&mut self) -> Vec2 {
        let x = self.part();
        Vec2::new(f64::from(x), f64::from(self.part()))
    }
    pub(crate) fn rect(&mut self) -> Rect {
        let position = self.place();
        Rect::at(position, self.place())
    }
    pub(crate) fn color(&mut self) -> Color {
        Color {
            r: self.part(),
            g: self.part(),
            b: self.part(),
            a: self.part(),
        }
    }
    /// A picture's name by its line, and where its foot is.
    pub(crate) fn picture<'a>(&mut self, sheets: &'a OldSheets) -> (&'a str, Vec2) {
        let line = self.line();
        (&sheets.0[line].0, self.place())
    }
}
