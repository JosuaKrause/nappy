//! **The words of `--walk`**: a bare direction held for the whole walk, or a script of timed steps such as `1s5e`,
//! `3@45@2E` or `2p`, pressed for their times. Replaces the script half of `src/dev/auto_screenshot.gd` and all of
//! `src/dev/walk_plan.gd`.

use crate::Press;
use base::{UnshortenedGround, Vec2, angles, held_way, tuning};

/// How long a smooth turn takes where both neighboring steps have room for it.
const TURN_SECONDS: f64 = 0.8;

/// One step: which way, how long, and whether she runs. A stand has no way.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Step {
    /// The way on the screen, of length 1, or none.
    pub direction: Vec2,
    pub seconds: f64,
    pub runs: bool,
}

/// What `--walk` was given.
#[derive(Clone, Debug, PartialEq)]
pub enum Walk {
    /// `north`, `south`, `east` or `west`: held until the walk ends.
    Held(Vec2),
    /// Steps in turn; after the last nothing is held.
    Script(Vec<Step>),
}

impl Walk {
    /// The walk a word names; `None` for a word that names none, and then nothing is pressed.
    pub fn of(word: &str) -> Option<Self> {
        let held = match word {
            "north" => Some(Vec2::UP),
            "south" => Some(Vec2::DOWN),
            "east" => Some(Vec2::RIGHT),
            "west" => Some(Vec2::LEFT),
            _ => None,
        };
        match held {
            Some(way) => Some(Self::Held(way)),
            None => parse(word).map(Self::Script),
        }
    }
}

/// The steps of a script, read left to right: a number of seconds (digits with at most one point, above zero) and then a
/// letter of `n`, `s`, `e`, `w` (in capitals she runs), `p` to stand, or whole degrees clockwise from north between two
/// `@`. A word that is not so from end to end names no walk.
pub fn parse(word: &str) -> Option<Vec<Step>> {
    let mut steps = Vec::new();
    let mut rest = word;
    while !rest.is_empty() {
        let digits = rest.len()
            - rest
                .trim_start_matches(|c: char| c.is_ascii_digit() || c == '.')
                .len();
        let (number, after) = rest.split_at(digits);
        if number.matches('.').count() > 1 {
            return None;
        }
        let seconds: f64 = number.parse().ok()?;
        let letter = after.chars().next()?;
        if seconds <= 0.0 {
            return None;
        }
        let mut after = &after[letter.len_utf8()..];
        let mut runs = false;
        let direction = match letter {
            '@' => {
                let end = after.find('@')?;
                let degrees = &after[..end];
                if degrees.is_empty() || !degrees.bytes().all(|b| b.is_ascii_digit()) {
                    return None;
                }
                after = &after[end + 1..];
                bearing(degrees.parse().ok()?)
            }
            'p' => Vec2::ZERO,
            _ => {
                runs = letter.is_ascii_uppercase();
                match letter.to_ascii_lowercase() {
                    'n' => Vec2::UP,
                    's' => Vec2::DOWN,
                    'e' => Vec2::RIGHT,
                    'w' => Vec2::LEFT,
                    _ => return None,
                }
            }
        };
        steps.push(Step {
            direction,
            seconds,
            runs,
        });
        rest = after;
    }
    (!steps.is_empty()).then_some(steps)
}

/// The way `degrees` clockwise from north, of length 1.
fn bearing(degrees: f64) -> Vec2 {
    let radians = degrees * (std::f64::consts::PI / 180.0);
    Vec2::new(angles::sin(radians), -angles::cos(radians)).normalized()
}

/// The walk as a rig holds it while the steps go: a bare direction and an abrupt script are timed on the clock of the
/// pictures (`AutoScreenshot`'s), a smooth one tick by tick ([`Plan`]).
#[derive(Clone, Debug)]
pub struct Walker {
    walk: Walk,
    ground: UnshortenedGround,
    plan: Option<Plan>,
    /// Seconds gone, and when the step that is on began.
    elapsed: f64,
    began: f64,
    step: usize,
    tick: i64,
    held: Press,
}

impl Walker {
    /// A walk over `ground` (what the run's movers cover). `smooth` smooths a script's turns at `ticks_per_second`.
    pub fn new(walk: Walk, ground: UnshortenedGround, smooth: bool, ticks_per_second: i64) -> Self {
        let plan = match &walk {
            Walk::Script(steps) if smooth => Some(Plan::new(steps, ticks_per_second, true, ground)),
            _ => None,
        };
        let mut walker = Self {
            walk,
            ground,
            plan,
            elapsed: 0.0,
            began: 0.0,
            step: 0,
            tick: 0,
            held: Press::NONE,
        };
        walker.held = walker.first();
        walker
    }

    fn first(&self) -> Press {
        match (&self.walk, &self.plan) {
            (Walk::Held(way), _) => self.hold(*way, false),
            (Walk::Script(_), Some(plan)) => plan.press(plan.input_at(0)),
            (Walk::Script(steps), None) => self.of_step(steps[0]),
        }
    }

    fn hold(&self, way: Vec2, runs: bool) -> Press {
        Press {
            axis: self.ground.heading_of_seen(way),
            runs,
        }
    }

    fn of_step(&self, step: Step) -> Press {
        self.hold(step.direction, step.runs)
    }

    /// What is held for the step that comes.
    pub fn press(&self) -> Press {
        self.held
    }

    /// A step of the game went by.
    pub fn advance(&mut self, delta: f64) {
        self.elapsed += delta;
        if let Some(plan) = &self.plan {
            self.tick += 1;
            self.held = plan.press(plan.input_at(self.tick));
            return;
        }
        let Walk::Script(steps) = &self.walk else {
            return;
        };
        while self.step < steps.len() {
            if self.elapsed - self.began < steps[self.step].seconds {
                return;
            }
            self.began += steps[self.step].seconds;
            self.step += 1;
            self.held = match steps.get(self.step) {
                Some(&next) => self.of_step(next),
                None => Press::NONE,
            };
        }
    }
}

/// What a plan presses on one tick, before the deadzone is added.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Input {
    pub direction: Vec2,
    pub runs: bool,
    /// Whether it is inside a smoothed turn.
    pub is_blending: bool,
}

#[derive(Clone, Copy, Debug)]
struct Turn {
    from: Vec2,
    to: Vec2,
    center: f64,
    width: i64,
}

/// What a script presses on each physics tick, abruptly or with its turns smoothed. **A smooth turn blends what the
/// press moves her by**, over a window placed so that she ends where the abrupt script puts her: the old `WalkPlan`,
/// which the trailer's scenes and `--smooth-walk` read.
#[derive(Clone, Debug)]
pub struct Plan {
    steps: Vec<Step>,
    ticks_per_second: i64,
    ground: UnshortenedGround,
    turns: Vec<Turn>,
}

impl Plan {
    pub fn new(
        steps: &[Step],
        ticks_per_second: i64,
        smooth: bool,
        ground: UnshortenedGround,
    ) -> Self {
        let mut plan = Self {
            steps: steps.to_vec(),
            ticks_per_second,
            ground,
            turns: Vec::new(),
        };
        if smooth {
            plan.plan_turns();
        }
        plan
    }

    /// The step held for the input sampled at `tick`, or the number of steps once the script has ended.
    pub fn step_at(&self, tick: i64) -> usize {
        let mut remaining = tick as f64 / self.ticks_per_second as f64;
        for (index, step) in self.steps.iter().enumerate() {
            if remaining < step.seconds {
                return index;
            }
            remaining -= step.seconds;
        }
        self.steps.len()
    }

    pub fn input_at(&self, tick: i64) -> Input {
        let step = self.steps.get(self.step_at(tick));
        let (direction, runs) = step.map_or((Vec2::ZERO, false), |s| (s.direction, s.runs));
        for turn in &self.turns {
            let fraction = fraction(turn, tick);
            if fraction > 0.0 && fraction < 1.0 {
                return Input {
                    direction: self.blend(turn.from, turn.to, fraction),
                    runs,
                    is_blending: true,
                };
            }
        }
        Input {
            direction,
            runs,
            is_blending: false,
        }
    }

    /// The press that moves her `fraction` of the way from what `from` moves her by to what `to` does.
    fn blend(&self, from: Vec2, to: Vec2, fraction: f64) -> Vec2 {
        let seen = self
            .ground
            .step(from, 1.0)
            .lerp(self.ground.step(to, 1.0), fraction);
        seen / self.ground.pace(seen)
    }

    /// What is held for `input`: its direction turned to the ground, and a blended one lengthened by the deadzone.
    pub fn press(&self, input: Input) -> Press {
        let mut axis = self.ground.heading_of_seen(input.direction);
        if input.is_blending {
            axis = lengthened(axis);
        }
        Press {
            axis,
            runs: input.runs,
        }
    }

    fn starts(&self) -> Vec<i64> {
        let total: f64 = self.steps.iter().map(|step| step.seconds).sum();
        let mut starts = Vec::new();
        let last = base::floats::ceili(total * self.ticks_per_second as f64) + 2;
        let mut tick = 0;
        while starts.len() <= self.steps.len() && tick <= last {
            let index = self.step_at(tick);
            while starts.len() <= index {
                starts.push(tick);
            }
            tick += 1;
        }
        while starts.len() <= self.steps.len() {
            starts.push(last);
        }
        starts
    }

    /// Her velocity under the abrupt script from standing still, one entry a tick and one before them.
    fn abrupt_velocity(&self, ticks: i64) -> Vec<Vec2> {
        let delta = 1.0 / self.ticks_per_second as f64;
        let mut velocity = Vec2::ZERO;
        let mut replay = vec![velocity];
        for tick in 0..ticks {
            let step = self.steps.get(self.step_at(tick));
            velocity = match step {
                Some(step) if step.direction != Vec2::ZERO => {
                    let speed = speed_of(step.runs);
                    self.ground.eased(velocity, step.direction, speed, delta)
                }
                _ => self.ground.eased(velocity, Vec2::ZERO, 0.0, delta),
            };
            replay.push(velocity);
        }
        replay
    }

    fn plan_turns(&mut self) {
        let starts = self.starts();
        let velocity = self.abrupt_velocity(starts[self.steps.len()] + 1);
        let delta = 1.0 / self.ticks_per_second as f64;
        let wanted_width = base::floats::roundi(TURN_SECONDS * self.ticks_per_second as f64);
        let at = |tick: i64| velocity[tick as usize];
        let settled = |here: Vec2, target: Vec2| here.distance_to(target) < 0.001;
        for k in 1..self.steps.len() {
            let (before, after) = (self.steps[k - 1], self.steps[k]);
            let (a, b) = (before.direction, after.direction);
            if a == Vec2::ZERO
                || b == Vec2::ZERO
                || a.is_equal_approx(b)
                || before.runs != after.runs
            {
                continue;
            }
            let speed = speed_of(after.runs);
            let (before_it, after_it) = (self.ground.step(a, speed), self.ground.step(b, speed));
            let (previous_start, n0, next_start) = (starts[k - 1], starts[k], starts[k + 1]);
            if !settled(at(n0), before_it) || !settled(at(next_start), after_it) {
                continue;
            }
            let mut settled_from = n0;
            while settled_from - 1 > previous_start && settled(at(settled_from - 1), before_it) {
                settled_from -= 1;
            }
            let change = after_it - before_it;
            let mut shortfall = 0.0;
            for j in n0 + 1..=next_start {
                shortfall += 1.0 - (at(j) - before_it).dot(change) / change.length_squared();
            }
            let center = n0 as f64 - 0.5 + shortfall;
            let earliest = base::floats::maxf(
                0.5 * (previous_start + n0) as f64,
                (settled_from - 1) as f64,
            );
            let latest = 0.5 * (n0 + next_start) as f64;
            let room = base::floats::minf(center - earliest, latest - center);
            let width = wanted_width.min(base::floats::floori(2.0 * room));
            let fastest = base::floats::ceili(
                self.ground.length(change) / (tuning::ACCELERATION * delta) * (1.0 + 1e-6),
            );
            if width < fastest {
                continue;
            }
            self.turns.push(Turn {
                from: a,
                to: b,
                center,
                width,
            });
        }
    }
}

fn speed_of(runs: bool) -> f64 {
    if runs {
        tuning::RUN_SPEED
    } else {
        tuning::WALK_SPEED
    }
}

/// How far through `turn` the input sampled at `tick` is, 0 to 1.
fn fraction(turn: &Turn, tick: i64) -> f64 {
    base::floats::clampf(
        (tick as f64 - turn.center) / turn.width as f64 + 0.5,
        0.0,
        1.0,
    )
}

/// The press that the engine's deadzone reads back as `wanted`, whose length is below one; nothing for nothing.
fn lengthened(wanted: Vec2) -> Vec2 {
    let length = wanted.length();
    if length == 0.0 {
        return Vec2::ZERO;
    }
    let deadzone = f64::from(held_way::no_way());
    wanted * ((deadzone + length * (1.0 - deadzone)) / length)
}

#[cfg(test)]
mod tests;
