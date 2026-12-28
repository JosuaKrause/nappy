//! **`docs/COSTS.md`, what each row of the events costs**: its shape and role, what she loses a second at a fixed
//! distance, and what one real pass lands, awake and asleep ([`fresh`]), and a table that is written held to a fresh one
//! cell by cell ([`moved`]). The program `cost-table` writes and checks the file; `tools/cost-table.sh` runs it.
//!
//! Replaces `tools/cost_table.gd`.

mod pass;
mod prose;

use base::{BlockerRole, CitySizes, StreetLattice, Vec2, tuning, words};
use her::Baby;
use rows::event_rules::role_for;
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

const GEOMETRY: &str = "Geometry and role";
const DISTANCE_AWAKE: &str = "Walking at a fixed distance — awake";
const DISTANCE_ASLEEP: &str = "Walking at a fixed distance — asleep";
const PASS_AWAKE: &str = "The pass — awake";
const PASS_ASLEEP: &str = "The pass — asleep";

const GEOMETRY_HEADERS: [&str; 10] = [
    "role",
    "intensity",
    "core_intensity",
    "core_radius",
    "inner_radius",
    "outer_radius",
    "pulse_period",
    "pulse_trough",
    "speed",
    "walk_through_cost",
];
/// Fixed distances in px, the same for every row: dense inside the first hundred, where the inner radii sit, and the
/// last past the widest outer radius, so that it reads the bare decay for every row.
const DISTANCES: [f64; 10] = [
    0.0, 25.0, 50.0, 75.0, 100.0, 150.0, 200.0, 300.0, 400.0, 550.0,
];
/// The pass's columns after the offsets' own: the far sidewalk's.
const FAR_HEADER: &str = "far sidewalk";
/// What a pulse averages to over one whole beat, whatever its length.
const PULSE_MEAN: f64 = 0.625;
const ID_WIDTH: usize = 20;
const DASH: &str = "—";

/// One table: its title, its columns, and a row of cells under each event's name, in catalogue order.
#[derive(Clone, Debug, PartialEq)]
pub struct Table {
    title: &'static str,
    headers: Vec<String>,
    rows: Vec<(String, Vec<String>)>,
}

/// The file as it would be written now, and the tables in it.
#[derive(Clone, Debug, PartialEq)]
pub struct Costs {
    pub text: String,
    pub tables: Vec<Table>,
}

/// The table of the game's own rows; why not, where a row or a rule of the table itself would leave it saying
/// something that is not so.
pub fn fresh() -> Result<Costs, String> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    costs_of(&rows, &lattice)
}

fn costs_of(rows: &EventCatalogue, lattice: &StreetLattice) -> Result<Costs, String> {
    let all: Vec<&Rc<EventDef>> = rows.all().iter().collect();
    check_the_rows(&all)?;
    let asleep = sensitivity_asleep();
    let ground = pass::Ground::of(rows, lattice);
    let far = pass::far_sidewalk_offset(lattice);
    let tables = vec![
        table(GEOMETRY, strings(&GEOMETRY_HEADERS), &all, geometry),
        table(DISTANCE_AWAKE, distance_headers(), &all, |row| {
            at_distances(row, 1.0)
        }),
        table(DISTANCE_ASLEEP, distance_headers(), &all, |row| {
            at_distances(row, asleep)
        }),
        table(PASS_AWAKE, pass_headers(), &all, |row| {
            passes(&ground, row, far, 1.0)
        }),
        table(PASS_ASLEEP, pass_headers(), &all, |row| {
            passes(&ground, row, far, asleep)
        }),
    ];
    let text = prose::header(asleep) + &tables.iter().map(rendered).collect::<Vec<_>>().join("\n");
    Ok(Costs { text, tables })
}

/// Every row is on some day, so that no sweep over the rows of each day leaves one unseen; and every field ends short of
/// the last distance, so that the last column reads the bare decay.
fn check_the_rows(rows: &[&Rc<EventDef>]) -> Result<(), String> {
    let last = DISTANCES[DISTANCES.len() - 1];
    for row in rows {
        if !(0..=tuning::RUN_LENGTH_DAYS).any(|day| row.available_on(day)) {
            return Err(format!(
                "{} is available on no day from 0 to {}, so what walks every row of each day never walks it",
                row.id(),
                tuning::RUN_LENGTH_DAYS
            ));
        }
        if row.heard_within() >= last {
            return Err(format!(
                "{} has outer_radius {}px, at or past the table's own last distance {}px: widen the distances so that \
                 the last column still reads the bare decay for it",
                row.id(),
                words::fixed(row.heard_within(), 1),
                words::fixed(last, 1)
            ));
        }
    }
    Ok(())
}

/// How much of a source's cost reaches the meter of a sleeping baby, asked of one.
fn sensitivity_asleep() -> f64 {
    let mut baby = Baby::new(0.0, false);
    baby.fall_asleep(&mut Vec::new());
    baby.now().sensitivity
}

fn strings(words: &[&str]) -> Vec<String> {
    words.iter().map(|word| (*word).to_owned()).collect()
}

fn distance_headers() -> Vec<String> {
    DISTANCES
        .iter()
        .map(|distance| format!("{}px", words::fixed(*distance, 0)))
        .collect()
}

fn pass_headers() -> Vec<String> {
    let offsets = pass::OFFSETS
        .iter()
        .map(|offset| format!("{}px", words::fixed(*offset, 0)));
    offsets.chain([FAR_HEADER.to_owned()]).collect()
}

fn table(
    title: &'static str,
    headers: Vec<String>,
    rows: &[&Rc<EventDef>],
    cells: impl Fn(&Rc<EventDef>) -> Vec<String>,
) -> Table {
    Table {
        title,
        headers,
        rows: rows
            .iter()
            .map(|row| (row.id().to_string(), cells(row)))
            .collect(),
    }
}

fn number(value: f64) -> String {
    words::fixed(value, 1)
}

fn geometry(row: &Rc<EventDef>) -> Vec<String> {
    let role = match role_for(row, 0) {
        BlockerRole::Wall => "wall",
        BlockerRole::Friction => "friction",
        BlockerRole::SetPiece => "set_piece",
        BlockerRole::None => "none",
    };
    let core = (row.core_rate() > 0.0).then(|| (row.core_rate(), row.core_reach()));
    let beat = (row.pulses_every() > 0.0).then(|| row.pulses_every());
    // A pursuer's speed is how fast it closes once it notices, not its cold route speed (most wait rather than patrol).
    let speed = if row.pursues() {
        Some(row.chase_speed())
    } else {
        (row.moves() && row.speed() > 0.0).then(|| row.speed())
    };
    let dashed = |value: Option<f64>| value.map_or_else(|| DASH.to_owned(), number);
    vec![
        role.to_owned(),
        number(row.peak()),
        dashed(core.map(|(rate, _)| rate)),
        dashed(core.map(|(_, reach)| reach)),
        number(row.core_within()),
        number(row.heard_within()),
        dashed(beat),
        dashed(beat.map(|_| row.peak() * 0.25)),
        dashed(speed),
        number(row.walk_through_cost()),
    ]
}

/// Net points a second standing at each distance: the field averaged over the pulse, times `sensitivity`, less the
/// walking decay.
fn at_distances(row: &Rc<EventDef>, sensitivity: f64) -> Vec<String> {
    DISTANCES
        .iter()
        .map(|distance| {
            let mut at = row.emission_at(Vec2::new(*distance, 0.0));
            if row.pulses_every() > 0.0 {
                at *= PULSE_MEAN;
            }
            number(at * sensitivity - tuning::EXCITEMENT_DECAY_WALKING)
        })
        .collect()
}

/// The pass at each offset and at the far sidewalk's. Her own line is dashed for a row with a solid, still body: she
/// cannot walk where she cannot walk through.
fn passes(ground: &pass::Ground, row: &Rc<EventDef>, far: f64, sensitivity: f64) -> Vec<String> {
    let offsets = pass::OFFSETS.iter().copied().chain([far]);
    offsets
        .map(|offset| {
            let in_the_way = offset == 0.0 && row.obstructs_within() > 0.0;
            if !pass::is_priced(row) || in_the_way {
                return DASH.to_owned();
            }
            let decay = tuning::EXCITEMENT_DECAY_WALKING;
            number(pass::net_averaged(ground, row, offset, decay, sensitivity))
        })
        .collect()
}

/// The text of one table. A column is as wide as its name, and 9 at least, whatever its numbers, so that a longer number
/// pushes no neighbor out of place.
fn rendered(table: &Table) -> String {
    let widths: Vec<usize> = table
        .headers
        .iter()
        .map(|header| header.chars().count().max(9))
        .collect();
    let right = |word: &str, width: usize| format!("{word:>width$}");
    let line = |id: String, cells: Vec<String>| format!("| {id} | {} |\n", cells.join(" | "));
    let mut out = format!("## {}\n\n", table.title);
    out += &line(
        format!("{:<ID_WIDTH$}", "id"),
        table
            .headers
            .iter()
            .zip(&widths)
            .map(|(header, width)| right(header, *width))
            .collect(),
    );
    out += &line(
        "-".repeat(ID_WIDTH),
        widths.iter().map(|width| "-".repeat(*width)).collect(),
    );
    for (id, cells) in &table.rows {
        out += &line(
            format!("{id:<ID_WIDTH$}"),
            cells
                .iter()
                .zip(&widths)
                .map(|(cell, width)| right(cell, *width))
                .collect(),
        );
    }
    out
}

/// The names of the columns of a section of a written file, and each row's cells under its event's name.
type Written = (Vec<String>, Vec<(String, Vec<String>)>);

/// Reads the section of `title` out of a written file; what is wrong with it goes to `problems`, and `None` is a file
/// that lacks the section.
fn written(text: &str, title: &str, problems: &mut Vec<String>) -> Option<Written> {
    let Some(start) = text.find(&format!("## {title}")) else {
        problems.push(format!(
            "the file is missing the '{title}' section entirely"
        ));
        return None;
    };
    let section = &text[start..];
    let section = &section[section.find('\n').map_or(section.len(), |at| at + 1)..];
    let section = &section[..section.find("\n## ").unwrap_or(section.len())];
    let mut lines = section
        .lines()
        .filter(|line| line.starts_with('|'))
        .map(|line| {
            let mut cells: Vec<String> =
                line.split('|').map(|cell| cell.trim().to_owned()).collect();
            // A whole line splits into an empty piece, the cells, and an empty one.
            cells.remove(0);
            cells.pop();
            cells
        });
    let headers: Vec<String> = lines.next()?.into_iter().skip(1).collect();
    let mut rows = Vec::new();
    for mut cells in lines.skip(1) {
        if cells.len() != headers.len() + 1 {
            problems.push(format!(
                "'{title}': a row has {} cells, wanted {}: regenerate it",
                cells.len(),
                headers.len() + 1
            ));
            continue;
        }
        let id = cells.remove(0);
        rows.push((id, cells));
    }
    Some((headers, rows))
}

/// What moved between a written file and the fresh tables, a line each, the columns found by their names; then what kept
/// a part of the file from being read. Both are empty for a file that differs outside its tables.
pub fn moved(old: &str, fresh: &Costs) -> (Vec<String>, Vec<String>) {
    let (mut problems, mut lines) = (Vec::new(), Vec::new());
    for table in &fresh.tables {
        let title = table.title;
        let Some((headers, rows)) = written(old, title, &mut problems) else {
            continue;
        };
        if !rows.is_empty() {
            for header in &table.headers {
                if !headers.contains(header) {
                    lines.push(format!("'{title}': new column '{header}'"));
                }
            }
        }
        for (id, cells) in &table.rows {
            let Some((_, was)) = rows.iter().find(|(name, _)| name == id) else {
                lines.push(format!("'{title}': new row '{id}'"));
                continue;
            };
            for (header, cell) in table.headers.iter().zip(cells) {
                let before = headers.iter().position(|name| name == header);
                if let Some(before) = before.map(|at| &was[at])
                    && before != cell
                {
                    lines.push(format!("'{title}': {id} · {header}: {before} → {cell}"));
                }
            }
        }
        for (id, _) in &rows {
            if !table.rows.iter().any(|(name, _)| name == id) {
                lines.push(format!("'{title}': row '{id}' is gone"));
            }
        }
    }
    (lines, problems)
}

#[cfg(test)]
mod tests;
