//! **Whom a day can bring**, so that the page has their pictures before they are drawn. Most of who comes is in the world
//! long before she sees them, and their sheets are fetched as they are named; a man let out of a vehicle stands in the
//! middle of the picture at once, and one a task sends after her arrives within a second or two. **A picture that is not
//! there when it is drawn is a hole**, so from her first step on the sheets of everybody drawn from a model whom the day
//! can bring are named at every picture: they come while nobody needs them yet and are held as long as the day lasts.
//! Whom it cannot bring is never fetched.

use paint::{Region, SheetId};
use picture_tables::{modelled, roadblock_man};
use ports::{FigurePose, ModelledFigure};
use rows::event_def::{EventDef, Look};
use rows::{DaySpec, EventCatalogue, resistance_steps};
use std::collections::BTreeSet;
use std::rc::Rc;

/// Every row by which somebody can come on the day, a row as often as it is asked for:
///
/// - whoever stands or goes in the day's streets, however heated,
/// - whom a vehicle among those lets out,
/// - who waits at a task's place or is sent after her for a task, of this day or of an earlier one,
/// - who stands at the region wall's doors and comes after her there,
/// - and who is sent after her for a poster she tears.
///
/// **Each source is asked for itself**, although on most days two of them bring the same figure: what one of them
/// brings may change without the other.
fn met(rows: &EventCatalogue, spec: &DaySpec) -> Vec<Rc<EventDef>> {
    let day = spec.day_number();
    let heats = 0..=EventCatalogue::heat_levels();
    let mut met: Vec<_> = heats
        .flat_map(|heat| rows.available_on(day, heat))
        .collect();
    let vehicles = met
        .iter()
        .filter(|row| row.investigates() || row.takes_a_passer_by_by().is_some());
    let let_out: Vec<_> = vehicles.map(|row| rows.man_out_of(row, spec)).collect();
    met.extend(let_out);
    let tasks = resistance_steps::all().into_iter();
    for step in tasks.filter(|step| step.day <= day) {
        if step.is_pickup {
            met.push(rows.mark_guard());
        }
        if step.is_a_guarded_band {
            met.push(Rc::clone(rows.task_guard()));
            met.push(Rc::clone(rows.task_guard_sent()));
        }
        met.extend(rows.by_id(step.trap_row));
    }
    if spec.region_wall_stands() {
        met.push(rows.door_guard());
        let huts = rows.all().iter();
        let huts = huts.filter(|row| row.look().picture() == Look::CheckpointHut);
        met.extend(huts.cloned());
    }
    // A poster hangs from the day a crew is first out pasting.
    let is_pasting = |row: &Rc<EventDef>| {
        matches!(
            row.look().picture(),
            Look::PosterCrew | Look::PosterCrewSquare
        )
    };
    if spec.sends_a_pursuer_for_a_torn_poster() && met.iter().any(is_pasting) {
        met.push(rows.on_foot_on(spec));
    }
    met
}

/// Everybody drawn from a model whom the day can bring.
fn who(rows: &EventCatalogue, spec: &DaySpec) -> Vec<ModelledFigure> {
    let mut who = Vec::new();
    for row in met(rows, spec) {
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

/// Where the pictures of an officer who puts up day 12's cordon lie.
const WITH_THE_POLES: &str = "illustrated/policeman-carrying/";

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
    let mut wanted: Vec<String> = who(rows, spec).into_iter().flat_map(beginnings).collect();
    // Who carries the poles of the cordon is drawn from pictures of his own, which no row names.
    if spec.day_number() == resistance_steps::swing_day() {
        wanted.extend(beginnings(ModelledFigure::Policeman));
        wanted.push(WITH_THE_POLES.to_owned());
    }
    let held: BTreeSet<SheetId> = pictures
        .filter(|(name, _)| wanted.iter().any(|one| name.starts_with(one.as_str())))
        .map(|(_, region)| region.sheet)
        .collect();
    held.into_iter().collect()
}

#[cfg(test)]
mod tests;
