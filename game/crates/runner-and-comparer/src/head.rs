//! The head of a recorded walk: which day of which run it is, how it was played, and how a step is laid out.

use crate::fault::Fault;
use crate::groups::head_lines;
use crate::recorded::sum_of_the_table;

/// How she was moved while a file was written.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MovedBy {
    /// By her keys, through her own slide.
    Keys,
    /// Her place, and the camera's, were given in each step.
    Places,
}

impl MovedBy {
    /// Its word, in a head and on the command line.
    pub fn word(self) -> &'static str {
        match self {
            Self::Keys => "keys",
            Self::Places => "places",
        }
    }

    pub fn of_word(word: &str) -> Option<Self> {
        [Self::Keys, Self::Places]
            .into_iter()
            .find(|by| by.word() == word)
    }
}

/// The line of the head with the sum over `game/recordings/steps/answers.tsv`.
const ANSWERS: &str = "answers";

/// What stands before the steps.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Head {
    /// The walk's name in `game/recordings/walks.tsv`.
    pub walk: String,
    /// Which game wrote it.
    pub game: String,
    pub moved_by: MovedBy,
    pub seed: i64,
    pub day: u32,
    pub steps_a_second: u32,
    /// How many steps the walk has, from its first to its end. A file may hold fewer, and is then no whole walk.
    pub steps: u32,
    /// The dev flags the day was begun with, `-` for none.
    pub settings: String,
    /// The run as the day began, as the save writes it, `-` for a fresh one of that seed.
    pub run: String,
}

impl Head {
    fn lines(&self) -> [(&'static str, String); 9] {
        [
            ("walk", self.walk.clone()),
            ("game", self.game.clone()),
            ("moved by", self.moved_by.word().to_string()),
            ("seed", self.seed.to_string()),
            ("day", self.day.to_string()),
            ("steps a second", self.steps_a_second.to_string()),
            ("steps", self.steps.to_string()),
            ("settings", self.settings.clone()),
            ("run", self.run.clone()),
        ]
    }

    /// The text of the head, the sum of the table of questions and the groups included.
    pub(crate) fn text(&self) -> Result<String, Fault> {
        self.has_steps()?;
        let mut text = String::new();
        for (name, value) in self.lines() {
            if value.is_empty() || value.contains(['\t', '\n']) {
                return Err(Fault::new(format!(
                    "`{name}` of the head is {value:?}: it has to be one line with no tab, and `-` for nothing"
                )));
            }
            text += &format!("{name}\t{value}\n");
        }
        text += &format!("{ANSWERS}\t{}\n", sum_of_the_table());
        for line in head_lines() {
            text += &line;
            text.push('\n');
        }
        Ok(text)
    }

    /// Reads a head back. Every line has to be there, once, in its place.
    pub(crate) fn read(text: &str) -> Result<Self, Fault> {
        let mut lines = text.split_terminator('\n');
        let mut value_of = |name: &str| {
            let line = lines.next().unwrap_or_default();
            match line.split_once('\t') {
                Some((found, value)) if found == name && !value.is_empty() => Ok(value.to_string()),
                _ => Err(Fault::new(format!(
                    "the head has {line:?} where `{name}` and its value have to stand"
                ))),
            }
        };
        let head = Self {
            walk: value_of("walk")?,
            game: value_of("game")?,
            moved_by: {
                let word = value_of("moved by")?;
                MovedBy::of_word(&word).ok_or_else(|| {
                    Fault::new(format!("`moved by` is {word:?}, not `keys` or `places`"))
                })?
            },
            seed: number("seed", &value_of("seed")?)?,
            day: number("day", &value_of("day")?)?,
            steps_a_second: number("steps a second", &value_of("steps a second")?)?,
            steps: number("steps", &value_of("steps")?)?,
            settings: value_of("settings")?,
            run: value_of("run")?,
        };
        head.has_steps()?;
        let table = value_of(ANSWERS)?;
        if table != sum_of_the_table() {
            return Err(Fault::new(format!(
                "it was written by another table of questions: `{ANSWERS}` is {table}, and the sum of this comparer's \
                 answers.tsv {}",
                sum_of_the_table()
            )));
        }
        for wanted in head_lines() {
            let line = lines.next().unwrap_or_default();
            if line != wanted {
                return Err(Fault::new(format!(
                    "its groups are not those of this comparer: it has {line:?} where {wanted:?} has to stand"
                )));
            }
        }
        if let Some(line) = lines.next() {
            return Err(Fault::new(format!(
                "the head has a line too many: {line:?}"
            )));
        }
        Ok(head)
    }

    fn has_steps(&self) -> Result<(), Fault> {
        if self.steps == 0 {
            return Err(Fault::new(
                "`steps` of the head is 0, and a walk has one at the least",
            ));
        }
        Ok(())
    }

    /// Two files can be compared only where they are the same walk: another day, another length of a step or other
    /// settings differ for no fault of the new game.
    pub(crate) fn is_the_same_walk(&self, other: &Self) -> Result<(), Fault> {
        for ((name, one), (_, two)) in self.lines().into_iter().zip(other.lines()) {
            if !matches!(name, "game" | "moved by") && one != two {
                return Err(Fault::new(format!(
                    "these are two walks: `{name}` is {one:?} in the left and {two:?} in the right"
                )));
            }
        }
        Ok(())
    }
}

fn number<N: std::str::FromStr>(name: &str, value: &str) -> Result<N, Fault> {
    value.parse().map_err(|_| {
        Fault::new(format!(
            "`{name}` of the head is {value:?}, which is no number it can be"
        ))
    })
}

#[cfg(test)]
mod tests;
