//! **Whom a day can bring**, so that the page has their pictures before they are drawn. Most of who comes is in the world
//! long before she sees them, and their sheets are fetched as they are named; a man let out of a vehicle stands in the
//! middle of the picture at once, and one a task sends after her arrives within a second or two. **A picture that is not
//! there when it is drawn is a hole**, so from her first step on the sheets of everybody drawn from a model whom the day
//! can bring are named at every picture: they come while nobody needs them yet and are held as long as the day lasts.
//! Whom it cannot bring is never fetched.

use paint::{Region, SheetId};
use picture_tables::{modelled, roadblock_man};
use ports::{FigurePose, ModelledFigure};
use rows::event_def::Look;
use rows::{DaySpec, EventCatalogue, resistance_steps};
use std::collections::BTreeSet;

/// Everybody drawn from a model whom the day can bring: who stands in one of its rows, however heated, who is let out of
/// one of their vehicles, and whom a task of the day or of an earlier one sends after her.
fn who(rows: &EventCatalogue, spec: &DaySpec) -> Vec<ModelledFigure> {
    let day = spec.day_number();
    let heats = 0..=EventCatalogue::heat_levels();
    let mut met: Vec<_> = heats
        .flat_map(|heat| rows.available_on(day, heat))
        .collect();
    let vehicles = met
        .iter()
        .filter(|row| row.investigates() || row.takes_a_passer_by_by().is_some());
    let let_out: Vec<_> = vehicles.map(|row| rows.man_out_of(row, spec)).collect();
    let tasks = resistance_steps::all().into_iter();
    let sent = tasks
        .filter(|step| step.day <= day)
        .filter_map(|step| rows.by_id(step.trap_row));
    met.extend(let_out);
    met.extend(sent);
    let mut who = Vec::new();
    for row in met {
        let look = row.look().picture();
        // A roadblock's picture can hold either man, and by the day it holds one.
        let of_the_look = match look {
            Look::Roadblock | Look::ClosingRoadblock => {
                vec![roadblock_man(spec.guards_walk_the_city())]
            }
            _ => modelled(look).to_vec(),
        };
        for figure in of_the_look {
            if !who.contains(&figure) {
                who.push(figure);
            }
        }
    }
    who
}

/// How the names of the figure's pictures begin, and those of his long shadow.
fn beginnings(figure: ModelledFigure) -> [String; 2] {
    let picture = figure.picture(FigurePose::Standing, 0, 0.0, None);
    let (folder, _) = picture
        .rsplit_once('/')
        .expect("a figure's pictures lie in a folder of his own");
    let (above, word) = folder
        .rsplit_once('/')
        .expect("and it lies with the other illustrated ones");
    [
        format!("{folder}/"),
        format!("{above}/long-shadows/{word}_"),
    ]
}

/// The sheets that hold a picture of anybody the day of `spec` can bring, out of all `pictures` with where each lies.
pub(crate) fn sheets_of<'a>(
    rows: &EventCatalogue,
    spec: &DaySpec,
    pictures: impl Iterator<Item = (&'a str, &'a Region)>,
) -> Vec<SheetId> {
    let wanted: Vec<String> = who(rows, spec).into_iter().flat_map(beginnings).collect();
    let held: BTreeSet<SheetId> = pictures
        .filter(|(name, _)| wanted.iter().any(|one| name.starts_with(one.as_str())))
        .map(|(_, region)| region.sheet)
        .collect();
    held.into_iter().collect()
}

#[cfg(test)]
mod tests;
