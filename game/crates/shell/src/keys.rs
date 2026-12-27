//! The browser's names of the keys.

use ports::Key;

/// The key of this `KeyboardEvent.code`, which names its place on the keyboard; `None` for one the game has no use for.
pub(crate) fn key_of(code: &str) -> Option<Key> {
    Some(match code {
        "ArrowUp" => Key::Up,
        "ArrowDown" => Key::Down,
        "ArrowLeft" => Key::Left,
        "ArrowRight" => Key::Right,
        "ShiftLeft" | "ShiftRight" => Key::Shift,
        "Escape" => Key::Escape,
        "Enter" | "NumpadEnter" => Key::Enter,
        "Space" => Key::Space,
        _ => return sign(code).or_else(|| function(code)),
    })
}

fn sign(code: &str) -> Option<Key> {
    let rest = code
        .strip_prefix("Key")
        .or_else(|| code.strip_prefix("Digit"))?;
    let mut signs = rest.chars();
    let sign = signs.next().filter(char::is_ascii_alphanumeric)?;
    signs.next().is_none().then_some(Key::Sign(sign))
}

fn function(code: &str) -> Option<Key> {
    let number = code.strip_prefix('F')?.parse().ok()?;
    (1..=12).contains(&number).then_some(Key::Function(number))
}

/// Whether the browser would do something of its own with it that spoils play: scroll the page.
pub(crate) fn is_taken_from_the_browser(key: Key) -> bool {
    matches!(
        key,
        Key::Up | Key::Down | Key::Left | Key::Right | Key::Space
    )
}

#[cfg(test)]
mod tests;
