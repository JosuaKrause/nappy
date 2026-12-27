//! What an ability writes into its event's save and reads back, by name.

use base::{Json, OrderedMap, Vec2};

pub(super) fn record<const N: usize>(of: [(&str, Json); N]) -> Json {
    let mut state = OrderedMap::default();
    for (name, value) in of {
        state.insert(name.to_owned(), value);
    }
    Json::Record(state)
}
pub(super) fn number(state: &Json, name: &str) -> Option<f64> {
    state.get(name).and_then(Json::as_f64)
}
/// Yes only where it was written so.
pub(super) fn is(state: &Json, name: &str) -> bool {
    state.get(name).and_then(Json::as_bool).unwrap_or(false)
}
pub(super) fn numbers<const N: usize>(of: [f64; N]) -> Json {
    Json::List(of.into_iter().map(Json::Number).collect())
}
/// `None` where it is no list of so many numbers.
pub(super) fn as_numbers<const N: usize>(list: &Json) -> Option<[f64; N]> {
    let list = list.as_list()?;
    let numbers: Vec<f64> = list.iter().filter_map(Json::as_f64).collect();
    numbers.try_into().ok()
}
pub(super) fn place(at: Vec2) -> Json {
    numbers([at.x(), at.y()])
}
pub(super) fn as_place(list: &Json) -> Option<Vec2> {
    as_numbers(list).map(|[x, y]| Vec2::new(x, y))
}
