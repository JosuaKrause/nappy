//! Which functions of the seven seams are written down, with what each is asked and what it answers: `answers.tsv` in the
//! crate's `data`. The recorder in the old game goes by its copy at `game/recordings/steps/answers.tsv`.

use crate::groups::NUMBERS_OF_A_QUESTION;
use crate::md5::Md5;
use base::hash::hash_text;
use std::collections::BTreeMap;
use std::sync::LazyLock;

/// The table, its first line the names of its columns.
pub(crate) const TABLE: &str = include_str!("../data/answers.tsv");

/// How many numbers a kind takes. The README says which they are, and `tools/ci_steps_readme.py` that both say one
/// number.
const KINDS: [(&str, usize); 13] = [
    ("number", 1),
    ("place", 2),
    ("cell", 2),
    ("rect", 4),
    ("cells", 4),
    ("mover", 2),
    ("row", 1),
    ("color", 1),
    ("event", 1),
    ("walker", 1),
    ("hut", 1),
    ("who", 2),
    ("location", 4),
];

/// A piece of a question or an answer.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) enum Piece {
    Numbers(usize),
    /// 1 or 0.
    Yes,
    /// How many, then each.
    List(Vec<Self>),
    /// 0 for nothing, or 1 and then it.
    Maybe(Vec<Self>),
}

/// Why numbers are not what the table says.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Misfit {
    /// They end too soon.
    TooFew,
    /// One of them is neither a yes nor a no, or no count.
    NoSuchNumber,
}

/// A function that is written down.
#[derive(Clone, Debug)]
pub(crate) struct Recorded {
    pub name: &'static str,
    pub seam: u8,
    pub asks: Vec<Piece>,
    pub answers: Vec<Piece>,
}

/// Those that are written down, by the number of their name's word.
static RECORDED: LazyLock<BTreeMap<u32, Recorded>> = LazyLock::new(|| {
    let lines = lines().filter(|line| line[2] != "-").map(|line| {
        let [seam, name, _, asks, answers, _] = line;
        let number = u32::try_from(hash_text(name)).expect("a hash has 32 bits");
        let recorded = Recorded {
            name,
            seam: seam.parse().expect("the table has a seam's number first"),
            asks: pieces(asks),
            answers: pieces(answers),
        };
        (number, recorded)
    });
    lines.collect()
});

/// The table's lines without the first: seam, function, asked in, asked with, answers, in the old game.
fn lines() -> impl Iterator<Item = [&'static str; 6]> {
    TABLE.lines().skip(1).map(|line| {
        let columns: Vec<&str> = line.split('\t').collect();
        columns
            .try_into()
            .unwrap_or_else(|_| panic!("answers.tsv has no six columns in {line:?}"))
    })
}

/// The sum over the table, as a head has it: two files written by other tables ask in other words.
pub(crate) fn sum_of_the_table() -> String {
    let mut sum = Md5::default();
    sum.add(TABLE.as_bytes());
    sum.sum().iter().map(|byte| format!("{byte:02x}")).collect()
}

/// The function of a word's number, `None` for one that is not written down.
pub(crate) fn recorded(word: u32) -> Option<&'static Recorded> {
    RECORDED.get(&word)
}

impl Recorded {
    /// Whether it is asked with these numbers, all of them.
    pub fn is_asked_with(&self, numbers: &[f64]) -> bool {
        take(&self.asks, numbers) == Ok(numbers.len())
    }

    /// Whether these may be the six numbers a question has room for: with 0 for each it does not need, and where it needs
    /// more, one number in the sixth place for all from there on.
    pub fn may_be_asked_with(&self, six: &[f64]) -> bool {
        match take(&self.asks, &six[..NUMBERS_OF_A_QUESTION - 1]) {
            Ok(needed) => six[needed..].iter().all(|number| *number == 0.0),
            Err(Misfit::TooFew) => true,
            Err(Misfit::NoSuchNumber) => false,
        }
    }

    /// Whether it answers with these numbers, all of them.
    pub fn answers_with(&self, numbers: &[f64]) -> bool {
        take(&self.answers, numbers) == Ok(numbers.len())
    }
}

/// How many of the numbers the pieces take, from the first on.
fn take(pieces: &[Piece], numbers: &[f64]) -> Result<usize, Misfit> {
    let mut taken = 0;
    for piece in pieces {
        let rest = &numbers[taken..];
        let first = || rest.first().copied().ok_or(Misfit::TooFew);
        taken += match piece {
            Piece::Numbers(many) if rest.len() < *many => return Err(Misfit::TooFew),
            Piece::Numbers(many) => *many,
            Piece::Yes => is_yes(first()?).map(|_| 1)?,
            Piece::Maybe(what) if is_yes(first()?)? => 1 + take(what, &rest[1..])?,
            Piece::Maybe(_) => 1,
            Piece::List(what) => {
                let mut many = first()?;
                if many < 0.0 || many.fract() != 0.0 || !many.is_finite() {
                    return Err(Misfit::NoSuchNumber);
                }
                let mut all = 1;
                while many > 0.0 {
                    all += take(what, &rest[all..])?;
                    many -= 1.0;
                }
                all
            }
        };
    }
    Ok(taken)
}

fn is_yes(number: f64) -> Result<bool, Misfit> {
    if number == 1.0 {
        Ok(true)
    } else if number == 0.0 {
        Ok(false)
    } else {
        Err(Misfit::NoSuchNumber)
    }
}

/// Reads a column: `nothing`, or pieces with a space between, each a kind with or without a name and a colon before it.
/// `list(...)` and `maybe(...)` hold pieces of their own.
fn pieces(text: &str) -> Vec<Piece> {
    if text == "nothing" {
        return Vec::new();
    }
    let mut depth = 0;
    let parts = text.split(|sign| {
        match sign {
            '(' => depth += 1,
            ')' => depth -= 1,
            _ => {}
        }
        sign == ' ' && depth == 0
    });
    parts.map(piece).collect()
}

fn piece(text: &str) -> Piece {
    // The first bracket may hold colons of its own.
    let outside = text.find('(').unwrap_or(text.len());
    let kind = text[..outside]
        .find(':')
        .map_or(text, |colon| &text[colon + 1..]);
    let inside = |of: &str| kind.strip_prefix(of)?.strip_suffix(')').map(pieces);
    if kind == "yes" {
        Piece::Yes
    } else if let Some(what) = inside("list(") {
        Piece::List(what)
    } else if let Some(what) = inside("maybe(") {
        Piece::Maybe(what)
    } else {
        let known = KINDS.iter().find(|(name, _)| *name == kind);
        let (_, many) = known.unwrap_or_else(|| panic!("answers.tsv has the kind {text:?}"));
        Piece::Numbers(*many)
    }
}

#[cfg(test)]
mod tests;
