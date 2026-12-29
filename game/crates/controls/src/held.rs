//! What is held down now, by keys and by the controls themselves.

use base::Vec2;
use ports::Key;

/// What a key or a finger can hold down for her.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Action {
    Left,
    Right,
    Up,
    Down,
    Run,
}

/// The four that move her, in the order the old code asks a key for them.
pub(crate) const WAYS: [Action; 4] = [Action::Left, Action::Right, Action::Up, Action::Down];

impl Action {
    /// The keys that hold it: the arrow, then the letter.
    fn keys(self) -> [Option<Key>; 2] {
        let both = |arrow, letter| [Some(arrow), Some(Key::Sign(letter))];
        match self {
            Self::Left => both(Key::Left, 'A'),
            Self::Right => both(Key::Right, 'D'),
            Self::Up => both(Key::Up, 'W'),
            Self::Down => both(Key::Down, 'S'),
            Self::Run => [Some(Key::Shift), None],
        }
    }

    pub fn is_held_by(self, key: Key) -> bool {
        self.keys().contains(&Some(key))
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq)]
struct Holds {
    keys: [bool; 2],
    /// How strongly the controls hold it, 0 to 1.
    ours: Option<f32>,
}

/// **The engine's own list of held actions** (`Input`), with its habits, since she walks by it: whoever lets go of an
/// action lets go of it for all, so a key that is still down holds nothing until the keyboard repeats it; and a key let go
/// takes with it what the controls held of the same action.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Held([Holds; 5]);

impl Held {
    pub fn key(&mut self, key: Key, is_down: bool) {
        for action in WAYS.into_iter().chain([Action::Run]) {
            let Some(which) = action.keys().iter().position(|its| *its == Some(key)) else {
                continue;
            };
            let holds = &mut self.0[action as usize];
            holds.keys[which] = is_down;
            if !is_down {
                holds.ours = None;
            }
        }
    }

    pub fn press(&mut self, action: Action, strength: f64) {
        self.0[action as usize].ours = Some((strength as f32).clamp(0.0, 1.0));
    }

    pub fn release(&mut self, action: Action) {
        self.0[action as usize] = Holds::default();
    }

    /// One signed number for two actions that go against each other: the one it does not name is let go of.
    pub fn press_axis(&mut self, less: Action, more: Action, value: f64) {
        if value > 0.0 {
            self.press(more, value);
            self.release(less);
        } else if value < 0.0 {
            self.press(less, -value);
            self.release(more);
        } else {
            self.release(less);
            self.release(more);
        }
    }

    pub fn release_all(&mut self) {
        *self = Self::default();
    }

    pub fn is_pressed(&self, action: Action) -> bool {
        let holds = self.0[action as usize];
        holds.ours.is_some() || holds.keys.contains(&true)
    }

    fn strength(&self, action: Action) -> f32 {
        let holds = self.0[action as usize];
        let by_key = if holds.keys.contains(&true) { 1.0 } else { 0.0 };
        holds.ours.map_or(by_key, |ours| ours.max(by_key))
    }

    /// The way that is held, no longer than 1 (`base::held_way`).
    pub fn way(&self) -> Vec2 {
        let ways = [Action::Left, Action::Right, Action::Up, Action::Down];
        base::held_way::held_way(ways.map(|way| self.strength(way)))
    }
}

#[cfg(test)]
mod tests;
