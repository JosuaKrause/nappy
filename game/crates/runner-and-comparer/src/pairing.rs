//! Which thing of one list is which of the other, so that one that is missing is named and does not make all behind it
//! differ.

/// One line of two lists laid beside each other.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Pair {
    Both(usize, usize),
    OnlyLeft(usize),
    OnlyRight(usize),
}

/// Above this many pairs to be tried, things are paired by their place alone.
const TOO_MANY: usize = 4_000_000;

/// Pairs two lists in their order with as little left over as can be. `differs` says how many quantities two things
/// differ in, 0 for the same, `None` for two that can never be one. A thing that is left out of a pair costs `whole`, and
/// two that are paired and differ cost `whole` and what they differ in, so two are one changed thing and not a missing
/// and an extra one.
pub(crate) fn pair_up(
    left: usize,
    right: usize,
    whole: u32,
    differs: impl Fn(usize, usize) -> Option<u32>,
) -> Vec<Pair> {
    let is_same = |one: usize, two: usize| differs(one, two) == Some(0);
    let least = left.min(right);
    let before = (0..least).take_while(|at| is_same(*at, *at)).count();
    let behind = (1..=least - before)
        .take_while(|back| is_same(left - back, right - back))
        .count();
    let (rows, columns) = (left - before - behind, right - before - behind);
    let mut pairs: Vec<Pair> = (0..before).map(|at| Pair::Both(at, at)).collect();
    if rows == 0 || columns == 0 || rows.saturating_mul(columns) > TOO_MANY {
        let both = rows.min(columns);
        pairs.extend((before..before + both).map(|at| Pair::Both(at, at)));
        pairs.extend((before + both..before + rows).map(Pair::OnlyLeft));
        pairs.extend((before + both..before + columns).map(Pair::OnlyRight));
    } else {
        pairs.extend(
            cheapest(rows, columns, whole, |row, column| {
                differs(before + row, before + column)
            })
            .into_iter()
            .map(|pair| match pair {
                Pair::Both(row, column) => Pair::Both(before + row, before + column),
                Pair::OnlyLeft(row) => Pair::OnlyLeft(before + row),
                Pair::OnlyRight(column) => Pair::OnlyRight(before + column),
            }),
        );
    }
    pairs.extend((0..behind).map(|at| Pair::Both(left - behind + at, right - behind + at)));
    pairs
}

/// The cheapest pairing of the part in the middle: `cost[row][column]` is that of what stands from there on.
fn cheapest(
    rows: usize,
    columns: usize,
    whole: u32,
    differs: impl Fn(usize, usize) -> Option<u32>,
) -> Vec<Pair> {
    let wide = columns + 1;
    let mut cost = vec![0u32; (rows + 1) * wide];
    let paired = |cost: &[u32], row: usize, column: usize| {
        let own = match differs(row, column)? {
            0 => 0,
            some => whole + some,
        };
        Some(own + cost[(row + 1) * wide + column + 1])
    };
    for row in (0..=rows).rev() {
        for column in (0..=columns).rev() {
            let mut least = u32::MAX;
            if row < rows {
                least = least.min(whole + cost[(row + 1) * wide + column]);
            }
            if column < columns {
                least = least.min(whole + cost[row * wide + column + 1]);
            }
            if row < rows && column < columns {
                least = least.min(paired(&cost, row, column).unwrap_or(u32::MAX));
            }
            cost[row * wide + column] = if least == u32::MAX { 0 } else { least };
        }
    }
    let (mut row, mut column) = (0, 0);
    let mut pairs = Vec::new();
    while row < rows || column < columns {
        let here = cost[row * wide + column];
        if row < rows && column < columns && paired(&cost, row, column) == Some(here) {
            pairs.push(Pair::Both(row, column));
            (row, column) = (row + 1, column + 1);
        } else if row < rows && whole + cost[(row + 1) * wide + column] == here {
            pairs.push(Pair::OnlyLeft(row));
            row += 1;
        } else {
            pairs.push(Pair::OnlyRight(column));
            column += 1;
        }
    }
    pairs
}

#[cfg(test)]
mod tests;
