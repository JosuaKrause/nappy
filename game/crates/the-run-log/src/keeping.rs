//! The runs' logs in the browser's store, as the old game kept its files. Replaces the folder per run under
//! `user://telemetry/`.
//!
//! **Each run is kept on its own and every line at once**, so that a page that is closed or breaks has lost none. A
//! run lies in parts of [`PART`] characters, since a line is added by writing its part again and no more.
//!
//! **The old game keeps every run and deletes none**: a folder a run, with no count and no size at which one goes,
//! until a person removes it. A page cannot have that rule. What it has to keep in is the browser's `localStorage`,
//! about five million characters for the whole address, which the save of this page and the old game's page share, and
//! a store that is full refuses the next write whoever makes it, the save's too. So the logs take [`MOST`] characters
//! at the most: the oldest run goes first, whole, and a run that alone is longer keeps its beginning and says how many
//! lines were left out. **A page that can keep nothing** (a store that drops what is written) still has this run's log
//! in memory, for the link that saves it.

use ports::Store;

/// The most characters of log that are kept, about a tenth of what a browser gives an address: hours of walks, and the
/// rest is left to the saves.
const MOST: usize = 500_000;
/// The most of one part; a longer line has a part of its own.
const PART: usize = 8_000;
/// Which runs are kept, oldest first: a line each of its number, its parts and its characters.
const INDEX: &str = "nappy-log-index";
/// How every name of the logs in the store begins.
const NAMES: &str = "nappy-log-";

/// Whether the store holds a piece of the logs under this name. What becomes of a write of one is nobody's news: the log
/// that is still in memory is the one that is saved as a file.
pub fn is_a_name_of_the_log(name: &str) -> bool {
    name.starts_with(NAMES)
}

#[derive(Clone, Copy, Debug)]
struct Run {
    number: u64,
    parts: usize,
    length: usize,
}

fn key(run: u64, part: usize) -> String {
    format!("{NAMES}{run}-{part}")
}

/// The most parts a run of this many characters is written in: a part is closed only when the next line would take it
/// over [`PART`], so any two parts side by side hold more than one part's worth.
fn most_parts(length: usize) -> usize {
    2 * (length / PART) + 1
}

/// The runs of the index, which comes from the browser's store and so may hold anything. A line that is not three
/// numbers, or whose numbers no run of this page has (more characters than are ever kept, or more parts than that many
/// are written in), is no run; and of what is left only the newest, as many as are kept together, count. So whatever
/// stands there, the store is asked no more than a whole log takes.
fn index(store: &dyn Store) -> Vec<Run> {
    let text = store.read(INDEX).unwrap_or_default();
    let run = |line: &str| {
        let mut words = line.split(' ');
        Some(Run {
            number: words.next()?.parse().ok()?,
            parts: words.next()?.parse().ok()?,
            length: words.next()?.parse().ok()?,
        })
    };
    let is_a_run = |run: &Run| {
        (1..=MOST).contains(&run.length) && (1..=most_parts(run.length)).contains(&run.parts)
    };
    let mut runs: Vec<Run> = text.lines().filter_map(run).filter(is_a_run).collect();
    let mut kept = 0;
    let newest = runs.iter().rev().take_while(|run| {
        kept += run.length;
        kept <= MOST
    });
    let first = runs.len() - newest.count();
    runs.drain(..first);
    runs
}

/// The open run's log and its place in the store.
#[derive(Clone, Debug)]
pub struct Keeping {
    number: u64,
    /// The whole run, each line ended by a line feed.
    text: String,
    /// Where the part being written begins in `text`, and its number.
    part_from: usize,
    part: usize,
    left_out: usize,
}

impl Keeping {
    /// A run begins: it is numbered after the highest number kept. The index stands in the order the runs were last
    /// written, so with another tab writing beside this one its last is not the highest, and a number taken twice would
    /// write one run's parts over the other's.
    pub fn open(store: &dyn Store) -> Self {
        Self {
            number: index(store)
                .iter()
                .map(|run| run.number)
                .max()
                .map_or(1, |highest| highest.saturating_add(1)),
            text: String::new(),
            part_from: 0,
            part: 0,
            left_out: 0,
        }
    }

    /// Keeps the lines, writing what they changed.
    pub fn keep(&mut self, store: &mut dyn Store, lines: &[String]) {
        if lines.is_empty() {
            return;
        }
        for line in lines {
            if self.left_out > 0 || self.text.len() + line.len() + 1 > MOST {
                self.left_out += 1;
                continue;
            }
            let part_is_full = self.text.len() - self.part_from + line.len() + 1 > PART;
            if part_is_full && self.text.len() > self.part_from {
                store.write(&key(self.number, self.part), &self.text[self.part_from..]);
                (self.part_from, self.part) = (self.text.len(), self.part + 1);
            }
            self.text.push_str(line);
            self.text.push('\n');
        }
        let mut runs = index(store);
        runs.retain(|run| run.number != self.number);
        let mut total: usize = runs.iter().map(|run| run.length).sum();
        let mut gone = 0;
        while gone < runs.len() && total + self.text.len() > MOST {
            let oldest = runs[gone];
            for part in 0..oldest.parts {
                store.delete(&key(oldest.number, part));
            }
            total -= oldest.length;
            gone += 1;
        }
        runs.drain(..gone);
        store.write(&key(self.number, self.part), &self.text[self.part_from..]);
        runs.push(Run {
            number: self.number,
            parts: self.part + 1,
            length: self.text.len(),
        });
        let said = runs
            .iter()
            .map(|run| format!("{} {} {}\n", run.number, run.parts, run.length));
        store.write(INDEX, &said.collect::<String>());
    }

    /// The file the page hands out: every kept run, oldest first, and this one as it is in memory.
    pub fn file(&self, store: &dyn Store) -> String {
        let mut file = String::new();
        for run in index(store) {
            if run.number != self.number {
                for part in 0..run.parts {
                    file.push_str(&store.read(&key(run.number, part)).unwrap_or_default());
                }
                file.push('\n');
            }
        }
        file.push_str(&self.text);
        if self.left_out > 0 {
            file.push_str(&format!("{} lines more were left out\n", self.left_out));
        }
        file
    }
}

#[cfg(test)]
mod tests;
