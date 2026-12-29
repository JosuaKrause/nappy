//! Which sheets of pictures are held, asked for and let go of.

use paint::SheetId;

/// How long a sheet nobody draws from stays. She turns a corner and back, and a sheet fetched twice in a minute costs
/// more than one held.
const STAYS_MS: f64 = 30_000.0;
/// How soon one that did not come is asked for again, once two tries right after each other failed. Each further time it
/// is twice as long, up to the most: a line that is gone for a moment is not waited out, and a server without the file is
/// not asked all day.
const AGAIN_AFTER_MS: f64 = 5_000.0;
const AT_MOST_AGAIN_AFTER_MS: f64 = 40_000.0;
/// How many sheets are on their way before no more of those the day needs are asked for. Asked for all together, the last
/// of a day's may hear nothing for longer than a fetch is given (`silence.rs`) on a slow line where they arrive one after
/// another, and be told as missing. What a picture names is asked for at once, however many are on their way.
const AT_ONCE: usize = 6;
/// Bytes of one px once it is decoded, the one figure that says what a phone's memory has to bear.
const PX_BYTES: u64 = 4;

/// Where a sheet is fetched from.
#[derive(Clone, Debug, PartialEq)]
pub struct SheetFile {
    pub address: String,
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
enum Is {
    #[default]
    Away,
    /// On its way, asked for the first or the second time.
    Coming {
        is_second: bool,
    },
    /// It did not come twice, and is asked for again from then on.
    Refused {
        until: f64,
    },
    Here {
        bytes: u64,
    },
}

/// What the browser has to do.
#[derive(Clone, Debug, PartialEq)]
pub(crate) enum SheetOrder {
    Fetch(SheetId, String),
    LetGo(SheetId),
}

/// What is held now, for the page's figures.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct SheetsNow {
    pub held: usize,
    /// Decoded.
    pub bytes: u64,
    /// The most there ever were.
    pub most_bytes: u64,
    pub coming: usize,
}

/// The sheets as a game asks for them: [`Sheets`] in the browser. What the browser does with them it does past this.
pub trait DaySheets {
    /// The day that begins needs these, and they are held until another day says otherwise. They are fetched a few at a
    /// time, in this order, whether or not anybody names them.
    fn need(&mut self, sheets: &[SheetId], now: f64);
    /// The day needs what was asked for last and no more: whatever else is held goes, but for what the picture that still
    /// stands is drawn from, which goes a while after nobody names it any more.
    fn let_go_of_the_rest(&mut self);
    /// The picture at `now` draws from these, which are fetched at once. A number no file answers to is passed over.
    fn name(&mut self, sheets: &[SheetId], now: f64);
    /// How many of those the day needs are here, and how many it needs: what [`crate::Loading::say`] is told. What is
    /// held from the start to the end counts among them.
    fn ready(&self) -> (usize, usize);
    /// How many of those the day needs did not come, of which it says so: the start waits for none of these, since what
    /// stands on one is only not drawn until it is there.
    fn missing(&self) -> usize;
    /// How many pieces of those the day needs have come, so that whoever waits knows a slow line from a silent one. None
    /// of a sheet is counted any more once it failed twice, until it is here.
    fn pieces(&self) -> u32;
    /// What went wrong since the last call, a line each, for the log.
    fn take_problems(&mut self) -> Vec<String>;
}

/// **A day holds only the sheets it draws.** The root names those of each picture's list ([`paint::DrawList::sheets`]) and before
/// a day all it will need; what is not here is fetched, what nobody named for half a minute is let go of. A sheet that does not come stops nothing: what
/// stands on it is not drawn until it is there.
#[derive(Clone, Debug, Default)]
pub struct Sheets {
    files: Vec<SheetFile>,
    is: Vec<Is>,
    named_at: Vec<f64>,
    /// How often it was refused since it was here last: above nothing it is missing, asked for again or not.
    refused: Vec<u32>,
    pieces: Vec<u32>,
    /// Held whether or not they are named: a day that is being made ready.
    needed: Vec<SheetId>,
    /// Held from the start to the end: the noise the card reads beside the sheets.
    always: Option<SheetId>,
    orders: Vec<SheetOrder>,
    problems: Vec<String>,
    most_bytes: u64,
}

impl Sheets {
    /// The files in the order of [`SheetId`].
    pub fn new(files: Vec<SheetFile>) -> Self {
        Self {
            is: vec![Is::Away; files.len()],
            named_at: vec![f64::NEG_INFINITY; files.len()],
            refused: vec![0; files.len()],
            pieces: vec![0; files.len()],
            files,
            ..Self::default()
        }
    }

    /// The same with one that is held from the first [`Sheets::tidy`] on, whoever names it or does not.
    pub(crate) fn holding(self, always: Option<SheetId>) -> Self {
        Self { always, ..self }
    }

    /// Lets go of what nobody named for a while, and asks for what the day needs and is still to come or did not come.
    /// Called once a picture.
    pub fn tidy(&mut self, now: f64) {
        if let Some(sheet) = self.always {
            self.name(&[sheet], now);
        }
        self.ask_for_the_needed(now);
        for (line, is) in self.is.iter_mut().enumerate() {
            let sheet = SheetId(line as u16);
            let is_old = now - self.named_at[line] > STAYS_MS;
            if is_old && matches!(is, Is::Here { .. }) && !self.needed.contains(&sheet) {
                *is = Is::Away;
                self.orders.push(SheetOrder::LetGo(sheet));
            }
        }
    }

    /// A piece of its file came.
    pub(crate) fn a_piece_came(&mut self, sheet: SheetId) {
        let line = usize::from(sheet.0);
        if let Some(pieces) = self.pieces.get_mut(line)
            && self.refused[line] == 0
        {
            *pieces = pieces.wrapping_add(1);
        }
    }

    /// It is there, so large in px.
    pub(crate) fn came(&mut self, sheet: SheetId, width: u32, height: u32) {
        let bytes = u64::from(width) * u64::from(height) * PX_BYTES;
        if let Some(is) = self.is.get_mut(usize::from(sheet.0)) {
            *is = Is::Here { bytes };
            self.refused[usize::from(sheet.0)] = 0;
        }
        self.most_bytes = self.most_bytes.max(self.now().bytes);
    }

    /// It did not come: asked for once more at once, then after a while that grows. Whether this was no slip any more.
    pub(crate) fn did_not_come(&mut self, sheet: SheetId, why: &str, now: f64) -> bool {
        let line = usize::from(sheet.0);
        let (Some(is), Some(file)) = (self.is.get_mut(line), self.files.get(line)) else {
            return false;
        };
        if *is == (Is::Coming { is_second: false }) {
            *is = Is::Coming { is_second: true };
            let address = file.address.clone();
            self.orders.push(SheetOrder::Fetch(sheet, address));
            false
        } else {
            let longer = f64::from(1_u32 << self.refused[line].min(5));
            *is = Is::Refused {
                until: now + (AGAIN_AFTER_MS * longer).min(AT_MOST_AGAIN_AFTER_MS),
            };
            self.refused[line] += 1;
            let address = &file.address;
            self.problems.push(format!("{address} did not load: {why}"));
            true
        }
    }

    /// The browser took the drawing surface and every sheet with it: those that were here are asked for again.
    pub(crate) fn all_are_lost(&mut self) {
        for line in 0..self.is.len() {
            if matches!(self.is[line], Is::Here { .. }) {
                self.is[line] = Is::Coming { is_second: false };
                let address = self.files[line].address.clone();
                self.orders
                    .push(SheetOrder::Fetch(SheetId(line as u16), address));
            }
        }
    }

    pub fn is_here(&self, sheet: SheetId) -> bool {
        let is = self.is.get(usize::from(sheet.0));
        matches!(is, Some(Is::Here { .. }))
    }

    /// The addresses of all that are not here, needed or not: what the start of the page left for later.
    pub(crate) fn still_to_come(&self) -> Vec<String> {
        let all = self.files.iter().zip(&self.is);
        all.filter(|(_, is)| !matches!(is, Is::Here { .. }))
            .map(|(file, _)| file.address.clone())
            .collect()
    }

    /// Whether naming it now would fetch it.
    fn is_due(&self, sheet: SheetId, now: f64) -> bool {
        match self.is.get(usize::from(sheet.0)) {
            Some(Is::Away) => true,
            Some(Is::Refused { until }) => now >= *until,
            Some(Is::Coming { .. } | Is::Here { .. }) | None => false,
        }
    }

    /// Asks for what the day needs and is due, in the day's order, while few enough are on their way: nobody else would
    /// before she stands where one is drawn. **Those never asked for go before those that failed**: else a few of which
    /// nothing comes would hand the places to each other, and the rest would never have a turn.
    fn ask_for_the_needed(&mut self, now: f64) {
        let mut coming = self.now().coming;
        for has_failed in [false, true] {
            for at in 0..self.needed.len() {
                let sheet = self.needed[at];
                if coming < AT_ONCE
                    && self.is_missing(sheet) == has_failed
                    && self.is_due(sheet, now)
                {
                    self.name(&[sheet], now);
                    coming += 1;
                }
            }
        }
    }

    fn is_missing(&self, sheet: SheetId) -> bool {
        let refused = self.refused.get(usize::from(sheet.0));
        refused.is_some_and(|times| *times > 0)
    }

    pub fn now(&self) -> SheetsNow {
        let mut now = SheetsNow {
            most_bytes: self.most_bytes,
            ..SheetsNow::default()
        };
        for is in &self.is {
            match is {
                Is::Here { bytes } => {
                    now.held += 1;
                    now.bytes += bytes;
                }
                Is::Coming { .. } => now.coming += 1,
                Is::Away | Is::Refused { .. } => {}
            }
        }
        now
    }

    pub(crate) fn take_orders(&mut self) -> Vec<SheetOrder> {
        std::mem::take(&mut self.orders)
    }
}

impl DaySheets for Sheets {
    fn need(&mut self, sheets: &[SheetId], now: f64) {
        // What was needed so far may be needed again in a moment, by the day behind a title.
        let before = std::mem::replace(&mut self.needed, sheets.to_vec());
        for sheet in sheets.iter().chain(&before) {
            if let Some(at) = self.named_at.get_mut(usize::from(sheet.0)) {
                *at = now;
            }
        }
        self.ask_for_the_needed(now);
    }

    fn let_go_of_the_rest(&mut self) {
        for (line, named_at) in self.named_at.iter_mut().enumerate() {
            if !self.needed.contains(&SheetId(line as u16)) {
                *named_at = f64::NEG_INFINITY;
            }
        }
    }

    fn name(&mut self, sheets: &[SheetId], now: f64) {
        for sheet in sheets {
            let line = usize::from(sheet.0);
            let is_due = self.is_due(*sheet, now);
            let Some(is) = self.is.get_mut(line) else {
                continue;
            };
            self.named_at[line] = now;
            if is_due {
                *is = Is::Coming { is_second: false };
                let address = self.files[line].address.clone();
                self.orders.push(SheetOrder::Fetch(*sheet, address));
            }
        }
    }

    fn ready(&self) -> (usize, usize) {
        let needed = self.needed.iter().chain(&self.always);
        let of = needed.clone().count();
        (needed.filter(|sheet| self.is_here(**sheet)).count(), of)
    }

    fn missing(&self) -> usize {
        let needed = self.needed.iter().chain(&self.always);
        needed.filter(|sheet| self.is_missing(**sheet)).count()
    }

    fn pieces(&self) -> u32 {
        let of = |sheet: &SheetId| self.pieces.get(usize::from(sheet.0)).copied();
        let pieces = self.needed.iter().filter_map(of);
        pieces.fold(0, u32::wrapping_add)
    }

    fn take_problems(&mut self) -> Vec<String> {
        std::mem::take(&mut self.problems)
    }
}

#[cfg(test)]
mod tests;
