//! **Which sheets a day asks for**: all it can show, by what its plan says, so that no picture is fetched in the moment it is
//! first drawn. The old game held every page a day can draw (`_hold_every_page_a_day_draws()` of `src/main.gd`), and so a
//! sheet here is every day's unless [`ONLY_SOME_DAYS`] names it: one that is new in the bake and named nowhere is asked
//! for, which costs memory and leaves no hole.

use super::*;
use crate::comers;
use rows::DaySpec;

/// The sheets only some days draw, by their files' names: who walks; her on her feet with the baby on her arm and the
/// rooms of the building, both the escape's; the men a day can bring (`comers.rs`); and the crane that shuts a street,
/// where one stands.
pub(crate) const ONLY_SOME_DAYS: [&str; 13] = [
    "mother",
    "father",
    "mother_carrying",
    "father_carrying",
    "interior",
    "escape_rooms",
    "men_police",
    "men_guards",
    "men_robbers",
    "cordon_men",
    "crane",
    "crane_load",
    "crane_load_shadow",
];

impl Play {
    /// The day whose walk comes next: behind a day's screen the one that has dawned there, once it has.
    pub(crate) fn day_to_walk(&self) -> &DaySpec {
        match &self.dawning {
            Some(Dawning::Done(day)) => &day.0.spec,
            _ => &self.day.spec,
        }
    }

    /// Puts on `sheets` what is not there of all that [`Play::day_to_walk`] can show with `parent` walking it: first what
    /// stands in its streets and whom it can bring, then what every day has.
    pub(crate) fn sheets_of_the_day(&mut self, parent: &str, sheets: &mut Vec<SheetId>) {
        let half = f64::from(u16::MAX);
        self.ahead.begin(PictureNow {
            view: Rect::new(-half, -half, half * 2.0, half * 2.0),
            ..self.list.now()
        });
        let pictures = &self.made.pictures;
        self.city
            .things
            .draw(&self.city.signals, 1.0, pictures, &mut self.ahead);
        let mut of_the_day = self.ahead.sheets(pictures);
        let spec = self.day_to_walk();
        of_the_day.extend(comers::sheets_of(
            &self.city.rows,
            spec,
            self.made.pictures.pictures(),
        ));
        let is_the_escape = spec.section_kind() != Section::None;
        let carrying = format!("{parent}_carrying");
        let is_hers = |name: &str| {
            name == parent
                || is_the_escape && [&carrying, "interior", "escape_rooms"].contains(&name)
        };
        let all = (0..).map_while(|line| Some((SheetId(line), self.made.sheet(SheetId(line))?)));
        let every_day = all.filter(|(_, name)| !ONLY_SOME_DAYS.contains(name) || is_hers(name));
        of_the_day.extend(every_day.map(|(sheet, _)| sheet));
        for sheet in of_the_day {
            if !sheets.contains(&sheet) {
                sheets.push(sheet);
            }
        }
    }
}

#[cfg(test)]
mod tests;
