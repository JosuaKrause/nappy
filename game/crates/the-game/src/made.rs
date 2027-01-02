//! What is there once for the page: the table of the pictures, their sizes, and every look.

mod table_file;

use crate::chalk_marks::ChalkMarks;
use crate::cordon::{HANDS, cordon_look};
use figures::{CrowdLook, HerLook, ThoughtLook};
use houses::RoofSilhouettes;
use paint::{DrawList, Drawn, Pictures, Shape, SheetId};
use painter::Table;
use rows::PictureSizes;
use screens::DangerEdge;
use std::rc::Rc;
use text_and_menus::LetterSheet;
use the_cordon::{CordonHands, CordonLook};
use water_and_edge::{EdgeLook, FountainWater};

/// The one kind of fountain whose water moves: the park's, by its name in the parks' table.
pub(crate) const FOUNTAIN: &str = "fountain";

/// The sheet of letters, by its file's name. It stands after the last of the table's, which knows pictures alone.
pub(crate) const LETTERS: &str = "letters";

/// All that is made once and read from then on.
pub struct Made {
    pub(crate) pictures: Table,
    letters: LetterSheet,
    letters_sheet: SheetId,
    pub(crate) sizes: Rc<PictureSizes>,
    pub(crate) outlines: RoofSilhouettes,
    pub(crate) her: HerLook,
    pub(crate) thought: ThoughtLook,
    pub(crate) crowd: CrowdLook,
    pub(crate) edge: EdgeLook,
    pub(crate) fountain: FountainWater,
    pub(crate) chalk_marks: ChalkMarks,
    pub(crate) cordon: CordonLook,
    /// How far from a chalk mark the robber who guards it stands at the most, in px.
    pub(crate) mark_guards_within: f64,
    problems: Vec<String>,
}

/// The page of the bake's list a sheet is of, by its file's name: a page over the limit lies on several sheets, `<page>`,
/// `<page>-2` and so on (`tools/bake-without-godot/src/page_limit.rs`).
pub(crate) fn page_of(sheet: &str) -> &str {
    sheet.split_once('-').map_or(sheet, |(page, _)| page)
}

impl Made {
    /// How large each picture is.
    pub fn sizes(&self) -> &PictureSizes {
        &self.sizes
    }

    /// Reads the table and looks every picture up. Without it there is no game, so what is wrong with it is the answer.
    pub fn of(table: &str) -> Result<Self, String> {
        let (pictures, sizes, rest) = table_file::read(table)?;
        let mut problems = Vec::new();
        let is_past_the_last = |sheet: &SheetId| pictures.sheet(*sheet).is_none();
        let letters_sheet = (0..)
            .map(SheetId)
            .find(is_past_the_last)
            .ok_or("the table has too many sheets")?;
        let outlines = RoofSilhouettes::read(&rest, &sizes).unwrap_or_else(|why| {
            problems.push(format!("what stands on the roofs throws no shade: {why}"));
            RoofSilhouettes::default()
        });
        let her = HerLook::new(&pictures);
        let crowd = CrowdLook::new(&pictures);
        let edge = EdgeLook::new(&pictures);
        let chalk_marks = ChalkMarks::new(&pictures);
        let lacks = |name: &str| format!("no sheet has the picture {name}");
        problems.extend(her.missing().iter().map(|name| lacks(name)));
        problems.extend(crowd.missing().iter().map(|name| lacks(name)));
        problems.extend(edge.missing().map(lacks));
        problems.extend(ThoughtLook::missing(&pictures).map(lacks));
        problems.extend(DangerEdge::missing(&pictures).map(lacks));
        problems.extend(chalk_marks.missing().map(lacks));
        let hands = rest.get(HANDS).and_then(CordonHands::read);
        problems.extend(hands.is_none().then(|| lacks(HANDS)));
        let cordon = cordon_look(&pictures, hands);
        problems.extend(cordon.missing().iter().map(|name| lacks(name)));
        Ok(Self {
            fountain: FountainWater::new(FOUNTAIN, &pictures),
            sizes: Rc::new(sizes),
            letters: LetterSheet::new(letters_sheet),
            letters_sheet,
            outlines,
            her,
            thought: ThoughtLook,
            pictures,
            crowd,
            edge,
            chalk_marks,
            cordon,
            mark_guards_within: resistance::MARK_GUARD_WITHIN,
            problems,
        })
    }

    /// The same with the robber of a chalk mark wherever two thirds of his alley are, however far from the mark: as the old
    /// game had him, for a walk of it that is played again.
    #[must_use]
    pub fn with_the_old_games_mark_guards(mut self) -> Self {
        self.mark_guards_within = f64::INFINITY;
        self
    }

    pub fn pictures(&self) -> &dyn Pictures {
        &self.pictures
    }

    pub fn letters(&self) -> &LetterSheet {
        &self.letters
    }

    /// Every sheet this list is drawn from, the letters' too where it has words.
    pub fn sheets_of(&self, list: &DrawList) -> Vec<SheetId> {
        let mut sheets = list.sheets(&self.pictures);
        let is_text = |drawn: &Drawn| matches!(drawn.what, Shape::Text { .. });
        if list.drawn().iter().any(is_text) {
            sheets.push(self.letters_sheet);
        }
        sheets
    }

    /// The name of a sheet, `None` past the last.
    pub fn sheet(&self, sheet: SheetId) -> Option<&str> {
        let is_letters = sheet == self.letters_sheet;
        self.pictures.sheet(sheet).or(is_letters.then_some(LETTERS))
    }

    /// What is not as it should be, a line each, for the log.
    pub fn problems(&self) -> &[String] {
        &self.problems
    }
}

#[cfg(test)]
mod tests;
