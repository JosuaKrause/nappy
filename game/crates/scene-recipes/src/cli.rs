//! The command `tools/game.sh scenes`: plays the staged scenes to their ends, says which are as they are meant to be and
//! ends with 1 where one is not. Its words and its exit codes are those of `tools/scene-recipes.sh`, which plays them in
//! the old game.

use crate::{BuiltWith, Playing, Recipe, ScriptedWalks, Verdict};
use base::{RunTrace, StreetLattice, words};
use rows::{EventCatalogue, RunConfig};
use std::io::{self, Write};
use std::rc::Rc;
use the_game::{Checks, Made, Opens, Plays, RunLog, StandsStill};

const USAGE: &str = "\
usage: tools/game.sh scenes [--help|-h] [NAME ...]

Plays the staged scenes in the new game, without a screen: every file of scene-recipes/, or those named (a file's name
without its .json). Each scene's own walk is pressed, and what the file asks for is looked at on the ticks it names.
A scene that fails does not stop the run: the rest are played, the failed ones are named at the end and the exit status
is 1. A word this does not know ends it with 2 before anything is played.
Example: tools/game.sh scenes trailer-walk task-06-note
";

/// A scene's file: its name without the end, and what it holds (`None` where it cannot be read).
pub type SceneFile = (String, Option<String>);

/// Runs the command with its `args` on the scenes `known`, each played by `play`. What it ends with.
pub fn run(
    args: &[String],
    known: &[SceneFile],
    play: &mut dyn FnMut(&SceneFile) -> Result<Verdict, Vec<String>>,
    (out, err): (&mut dyn Write, &mut dyn Write),
) -> io::Result<u8> {
    if args.iter().any(|arg| arg == "--help" || arg == "-h") {
        out.write_all(USAGE.as_bytes())?;
        return Ok(0);
    }
    let mut asked = Vec::new();
    for arg in args {
        let Some(scene) = known.iter().find(|(name, _)| name == arg) else {
            let what = if arg.starts_with('-') {
                format!("unknown flag: {arg}")
            } else {
                format!("no scene is named '{arg}'; they are the files in scene-recipes/")
            };
            write!(err, "tools/game.sh scenes: {what}\n\n{USAGE}")?;
            return Ok(2);
        };
        asked.push(scene);
    }
    if asked.is_empty() {
        asked.extend(known);
    }
    if asked.is_empty() {
        writeln!(
            err,
            "tools/game.sh scenes: there is no scene in scene-recipes/"
        )?;
        return Ok(2);
    }
    let mut failed = Vec::new();
    for scene in &asked {
        let (name, _) = scene;
        let why = match play(scene) {
            Ok(verdict) if verdict.passes() => {
                writeln!(out, "PASS {name}")?;
                continue;
            }
            Ok(verdict) => why_it_fails(&verdict),
            Err(why) => why,
        };
        for line in why {
            writeln!(err, "{name}: {line}")?;
        }
        writeln!(err, "scene failed: scene-recipes/{name}.json")?;
        failed.push(name.as_str());
    }
    if failed.is_empty() {
        return Ok(0);
    }
    let (count, all) = (failed.len(), asked.len());
    writeln!(err, "{count} of {all} scenes failed: {}", failed.join(" "))?;
    Ok(1)
}

/// Everything of a play that is not as it is meant to be, a line each.
fn why_it_fails(verdict: &Verdict) -> Vec<String> {
    let missed = verdict.observed.iter().filter(|seen| !seen.is_met);
    let mut why: Vec<String> = missed
        .map(|seen| {
            let mut line = format!(
                "unmet observation on tick {}: {} {}, she at {}",
                seen.tick,
                seen.subject,
                seen.condition,
                words::vec2(seen.her_at)
            );
            if let Some(at) = seen.at {
                line += &format!(", it at {}", words::vec2(at));
            }
            if let Some(said) = &seen.said {
                line += &format!(" ({said})");
            }
            line
        })
        .collect();
    let stopped = verdict.stopped_by.iter();
    why.extend(stopped.map(|by| format!("stopped on tick {}: {by}", verdict.tick)));
    why.extend(verdict.in_the_void.iter().map(|waits| {
        let (row, tile) = (waits.row, words::cell(waits.tile));
        let tick = waits.tick;
        format!(
            "in the void on tick {tick}: {row} waits on tile {tile}, which the scene leaves out"
        )
    }));
    why.extend(verdict.seen_to_jump.iter().map(|jump| {
        let (from, to) = (words::vec2(jump.from), words::vec2(jump.to));
        let (who, tick) = (jump.who, jump.tick);
        format!("seen to jump on tick {tick}: {who:?} from {from} to {to}")
    }));
    why
}

/// Reads, builds, stands and plays the scene of one file; or why it is refused.
pub fn play_a_scene(
    (name, text): &SceneFile,
    made: &Rc<Made>,
    config: &RunConfig,
) -> Result<Verdict, Vec<String>> {
    let rule = Some(config.ground_rule());
    let lattice = Rc::new(StreetLattice::new(config.city_sizes(), rule));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let args = ["--recipe-mode".to_owned(), "scripted".to_owned()];
    let path = format!("scene-recipes/{name}.json");
    let recipe = Recipe::read(&rows, &ScriptedWalks, &path, text.as_deref(), &args)?;
    let with = BuiltWith {
        rows: &rows,
        sizes: made.sizes(),
        checks: &Checks,
    };
    let city = recipe.build(with, &mut RunTrace::new())?;
    let plays = Plays {
        opens: Opens::OnHerWalk,
        clock: Rc::new(StandsStill),
        steps_before: 0,
        log: RunLog::default(),
    };
    let playing = Playing::begin(&recipe, &city, with, config, (Rc::clone(made), plays))?;
    Ok(playing.to_the_end())
}

#[cfg(test)]
mod tests;
