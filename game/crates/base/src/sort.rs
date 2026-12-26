//! Godot's sort, which leaves equal entries in an order of its own.
//!
//! Follows the engine's `core/templates/sort_array.h`; its notice stands in the crate's `LICENSE-godot.txt`.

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
    let mut sorting = Sorting { items, comes_first };
    let len = sorting.items.len();
    if len < 2 {
        return;
    }
    sorting.introsort(0, len, 2 * len.ilog2());
    for at in 1..len.min(THRESHOLD) {
        sorting.insert(at);
    }
    for at in THRESHOLD..len {
        let value = sorting.items[at].clone();
        sorting.move_down(at, value);
    }
}

/// Runs no longer than this are left to the insertion pass at the end.
const THRESHOLD: usize = 16;

/// The engine's `SortArray` over one list, step for step, since the steps are what puts the ties where they fall.
///
/// Its walks stop at the ends of the list as the engine's do for a script's comparison, so one that is not strict
/// gives a wrong order and never a stop.
struct Sorting<'a, T, F> {
    items: &'a mut [T],
    comes_first: F,
}

impl<T: Clone, F: FnMut(&T, &T) -> bool> Sorting<'_, T, F> {
    fn before(&mut self, a: usize, b: usize) -> bool {
        (self.comes_first)(&self.items[a], &self.items[b])
    }

    fn introsort(&mut self, first: usize, mut last: usize, mut depth_left: u32) {
        while last - first > THRESHOLD {
            if depth_left == 0 {
                self.heap_sort(first, last);
                return;
            }
            depth_left -= 1;
            let pivot = self.median(first, first + (last - first) / 2, last - 1);
            let cut = self.partition(first, last, pivot);
            self.introsort(cut, last, depth_left);
            last = cut;
        }
    }

    /// Which of the three places holds the middle value.
    fn median(&mut self, a: usize, b: usize, c: usize) -> usize {
        if self.before(a, b) {
            if self.before(b, c) {
                b
            } else if self.before(a, c) {
                c
            } else {
                a
            }
        } else if self.before(a, c) {
            a
        } else if self.before(b, c) {
            c
        } else {
            b
        }
    }

    /// Puts what comes before the pivot in front of what comes after it, and gives the place between the two.
    ///
    /// The walks pass over the place the pivot **started** in without asking, wherever it has been swapped to since.
    fn partition(&mut self, first: usize, last: usize, pivot: usize) -> usize {
        let (mut low, mut high) = (first, last);
        let mut pivot_at = pivot;
        loop {
            while low != pivot && self.before(low, pivot_at) {
                if low == last - 1 {
                    break;
                }
                low += 1;
            }
            high -= 1;
            while high != pivot && self.before(pivot_at, high) {
                if high == first {
                    break;
                }
                high -= 1;
            }
            if low >= high {
                return low;
            }
            if pivot_at == low {
                pivot_at = high;
            } else if pivot_at == high {
                pivot_at = low;
            }
            self.items.swap(low, high);
            low += 1;
        }
    }

    /// The first [`THRESHOLD`] entries: a new least one goes to the front at once.
    fn insert(&mut self, at: usize) {
        if self.before(at, 0) {
            self.items[..=at].rotate_right(1);
        } else {
            let value = self.items[at].clone();
            self.move_down(at, value);
        }
    }

    /// Puts `value`, which stood at `at`, behind the last entry before it that it does not come before.
    fn move_down(&mut self, mut at: usize, value: T) {
        while (self.comes_first)(&value, &self.items[at - 1]) {
            if at == 1 {
                break;
            }
            self.items[at] = self.items[at - 1].clone();
            at -= 1;
        }
        self.items[at] = value;
    }

    fn heap_sort(&mut self, first: usize, last: usize) {
        let len = last - first;
        for parent in (0..=(len - 2) / 2).rev() {
            let value = self.items[first + parent].clone();
            self.sift(first, parent, len, value);
        }
        for end in (first + 1..last).rev() {
            let value = self.items[end].clone();
            self.items[end] = self.items[first].clone();
            self.sift(first, 0, end - first, value);
        }
    }

    /// Lets the hole at `hole` sink to the bottom of the heap of `len` entries, then `value` rise from there.
    fn sift(&mut self, first: usize, mut hole: usize, len: usize, value: T) {
        let top = hole;
        let mut child = 2 * hole + 2;
        while child < len {
            if self.before(first + child, first + child - 1) {
                child -= 1;
            }
            self.items[first + hole] = self.items[first + child].clone();
            hole = child;
            child = 2 * (child + 1);
        }
        if child == len {
            self.items[first + hole] = self.items[first + child - 1].clone();
            hole = child - 1;
        }
        while hole > top {
            let parent = (hole - 1) / 2;
            if !(self.comes_first)(&self.items[first + parent], &value) {
                break;
            }
            self.items[first + hole] = self.items[first + parent].clone();
            hole = parent;
        }
        self.items[first + hole] = value;
    }
}

#[cfg(test)]
mod tests;
