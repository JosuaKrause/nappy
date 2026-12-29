//! One `crowd` observation, watched over the whole play: the scene plays among a living crowd if the walkers it asks for
//! move in the picture at once on some tick, and the cars it asks for do on some tick. Which tick that is does not matter,
//! nor whether it is the same for both. Replaces `src/dev/recipe_crowd_watch.gd`.

/// The walkers or the cars on one tick.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counted {
    pub held: i64,
    pub shown: i64,
    /// Of those in the picture.
    pub moving: i64,
}

impl Counted {
    pub fn add(&mut self, in_picture: bool, moves: bool) {
        self.held += 1;
        self.shown += i64::from(in_picture);
        self.moving += i64::from(in_picture && moves);
    }
}

/// What was met of one kind.
#[derive(Clone, Debug)]
struct Tally {
    noun: &'static str,
    asked: i64,
    ticks: i64,
    first: Option<i64>,
    most: i64,
    most_at: i64,
    most_held: i64,
    most_shown: i64,
}

#[derive(Clone, Debug)]
pub struct CrowdWatch {
    ticks: i64,
    kinds: [Tally; 2],
}

fn counted(count: i64, of: &str) -> String {
    format!("{count} {of}{}", if count == 1 { "" } else { "s" })
}

impl Tally {
    fn new(noun: &'static str, asked: i64) -> Self {
        Self {
            noun,
            asked,
            ticks: 0,
            first: None,
            most: 0,
            most_at: -1,
            most_held: 0,
            most_shown: 0,
        }
    }

    fn see(&mut self, tick: i64, now: Counted) {
        self.most_held = self.most_held.max(now.held);
        self.most_shown = self.most_shown.max(now.shown);
        if now.moving > self.most {
            (self.most, self.most_at) = (now.moving, tick);
        }
        if self.asked > 0 && now.moving >= self.asked {
            self.ticks += 1;
            self.first.get_or_insert(tick);
        }
    }

    fn is_met(&self) -> bool {
        self.asked == 0 || self.first.is_some()
    }

    fn said(&self) -> String {
        let most = if self.most == 0 {
            "the most at once none".to_owned()
        } else {
            format!("the most at once {} (tick {})", self.most, self.most_at)
        };
        if self.asked == 0 {
            return format!("{}s: none asked, {most}", self.noun);
        }
        let wanted = format!("{} asked", counted(self.asked, self.noun));
        if let Some(first) = self.first {
            let ticks = counted(self.ticks, "tick");
            return format!("{wanted} and met on {ticks}, first at tick {first}, {most}");
        }
        if self.most_held == 0 {
            return format!("{wanted} and the crowd held none");
        }
        if self.most_shown == 0 {
            let held = self.most_held;
            return format!("{wanted} and none of the crowd's {held} ever came into the picture");
        }
        if self.most == 0 {
            let shown = self.most_shown;
            return format!(
                "{wanted} and none in the picture ever moved, up to {shown} standing there"
            );
        }
        format!("{wanted} and never that many, {most}")
    }
}

impl CrowdWatch {
    pub fn new(walkers: i64, cars: i64) -> Self {
        Self {
            ticks: 0,
            kinds: [Tally::new("walker", walkers), Tally::new("car", cars)],
        }
    }

    pub fn see(&mut self, tick: i64, walkers: Counted, cars: Counted) {
        self.ticks += 1;
        self.kinds[0].see(tick, walkers);
        self.kinds[1].see(tick, cars);
    }

    /// Whether each kind that is asked for has moved in the picture in its number at once.
    pub fn is_met(&self) -> bool {
        self.kinds.iter().all(Tally::is_met)
    }

    /// What was met and what was not, in one sentence.
    pub fn said(&self) -> String {
        let [walkers, cars] = &self.kinds;
        let ticks = counted(self.ticks, "tick");
        format!("over {ticks}, {}; {}", walkers.said(), cars.said())
    }
}

#[cfg(test)]
mod tests;
