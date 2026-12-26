//! Godot's sort, which leaves equal entries in an order of its own.

/// `Array.sort_custom()`: sorts `items` so that `comes_first(a, b)` holds for no later `a` and earlier `b`.
///
/// **Entries that tie come out where the engine's sort puts them**, which is neither their old order nor what Rust's
/// `sort_by` gives: an introsort with a threshold of 16, the median of the first, the middle and the last as its
/// pivot, a heap sort once it is `2 * log2(n)` deep, and an insertion pass at the end. Every sort of the old game that
/// can tie goes through this. A list of whole numbers or texts sorted by themselves cannot show the difference and
/// takes `sort()`.
///
/// `comes_first` is strict: false for two that tie.
pub fn sort_custom<T: Clone>(items: &mut [T], comes_first: impl FnMut(&T, &T) -> bool) {
    todo!()
}
