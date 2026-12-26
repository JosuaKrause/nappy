//! Where each picture of a page goes: the packer of `AtlasLibrary.plan()`.
//!
//! Replaces the layout half of `src/visuals/atlas_library.gd`, step for step, so that a page is laid
//! out the same way from the same sizes. It is `MaxRects` with best-area fit, members tried tallest
//! first, the page's width picked from a short list by area and aspect. Every comparison ends in the
//! member's index, so no sort here has a tie to break its own way. Whole numbers are used for every
//! length and area; the square roots and the aspect ratio are 64-bit floats, as `GDScript`'s are.

/// The widest and tallest a page may be, which a phone's graphics still take.
pub const MAX_ATLAS_SIDE: i32 = 2048;
/// The empty (or repeated-edge) border each region owns.
pub const PADDING: i32 = 1;
/// The gap two regions keep, the two borders side by side.
pub const SEPARATION: i32 = 2 * PADDING;

/// The number of evenly spaced widths tried between the narrowest and the widest.
const WIDTH_STEPS: i32 = 16;
/// How many of the widest members' running sum of widths are tried as page widths.
const WIDEST_MEMBERS_TRIED: usize = 8;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Size {
    pub w: i32,
    pub h: i32,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Rect {
    pub x: i32,
    pub y: i32,
    pub w: i32,
    pub h: i32,
}

impl Rect {
    const fn end_x(self) -> i32 {
        self.x + self.w
    }

    const fn end_y(self) -> i32 {
        self.y + self.h
    }

    /// Whether the two share any area; touching edges do not.
    const fn intersects(self, other: Self) -> bool {
        self.x < other.end_x()
            && self.end_x() > other.x
            && self.y < other.end_y()
            && self.end_y() > other.y
    }

    const fn encloses(self, other: Self) -> bool {
        other.x >= self.x
            && other.y >= self.y
            && other.end_x() <= self.end_x()
            && other.end_y() <= self.end_y()
    }
}

/// A packed page: a place for each size in the caller's own order, and the page that holds them.
#[derive(Debug)]
pub struct Layout {
    pub regions: Vec<Rect>,
    pub size: Size,
    pub fits: bool,
    /// The one member too large for any page, when that is why it does not fit.
    pub overflow: Option<usize>,
}

/// Lays `sizes` out on one page.
#[must_use]
pub fn plan(sizes: &[Size]) -> Layout {
    if sizes.is_empty() {
        return Layout {
            regions: Vec::new(),
            size: Size::default(),
            fits: true,
            overflow: None,
        };
    }
    let padded: Vec<Size> = sizes
        .iter()
        .map(|s| Size {
            w: s.w + SEPARATION,
            h: s.h + SEPARATION,
        })
        .collect();
    let total_area: i64 = padded.iter().map(|p| area(*p)).sum();
    let widest = padded.iter().map(|p| p.w).max().unwrap_or(0);
    for (index, p) in padded.iter().enumerate() {
        if p.w + SEPARATION > MAX_ATLAS_SIDE || p.h + SEPARATION > MAX_ATLAS_SIDE {
            return Layout {
                regions: Vec::new(),
                size: Size {
                    w: p.w + SEPARATION,
                    h: p.h + SEPARATION,
                },
                fits: false,
                overflow: Some(index),
            };
        }
    }
    let mut order: Vec<usize> = (0..sizes.len()).collect();
    order.sort_by(|&a, &b| {
        padded[b]
            .h
            .cmp(&padded[a].h)
            .then_with(|| area(padded[b]).cmp(&area(padded[a])))
            .then_with(|| a.cmp(&b))
    });
    let ceiling = aspect_ceiling(sizes);
    let mut best: Option<(Vec<Rect>, Size, bool, i64)> = None;
    for width in candidate_widths(&padded, widest, total_area) {
        let attempt = pack_at_width(&order, &padded, sizes, width);
        if !attempt.fits {
            continue;
        }
        let size = attempt.size;
        let aspect = f64::from(size.w.max(size.h)) / f64::from(size.w.min(size.h));
        let meets = aspect <= ceiling;
        let page_area = area(size);
        // Only a strict improvement replaces the kept result, so the narrowest width wins a tie.
        let better = match &best {
            None => true,
            Some((_, _, best_meets, best_area)) => {
                (meets && !best_meets) || (meets == *best_meets && page_area < *best_area)
            }
        };
        if better {
            best = Some((attempt.regions, size, meets, page_area));
        }
    }
    match best {
        Some((regions, size, _, _)) => Layout {
            regions,
            size,
            fits: size.w <= MAX_ATLAS_SIDE && size.h <= MAX_ATLAS_SIDE,
            overflow: None,
        },
        None => {
            let mut narrowest = pack_at_width(&order, &padded, sizes, widest);
            narrowest.fits = false;
            narrowest
        }
    }
}

fn area(size: Size) -> i64 {
    i64::from(size.w) * i64::from(size.h)
}

/// The page widths to try, narrowest first, each once.
#[allow(
    clippy::cast_precision_loss,
    clippy::cast_possible_truncation,
    reason = "page areas are far below what a float holds exactly"
)]
fn candidate_widths(padded: &[Size], widest: i32, total_area: i64) -> Vec<i32> {
    let low = widest;
    let root = (total_area as f64).sqrt();
    // GDScript's clampi() takes the lower bound first, so it wins when the two cross.
    let high = clamp_low_first((2.0 * root).ceil() as i32, low, MAX_ATLAS_SIDE - SEPARATION);
    let mut widths: Vec<i32> = Vec::new();
    let mut add = |width: i32| {
        let clamped = clamp_low_first(width, low, high);
        if !widths.contains(&clamped) {
            widths.push(clamped);
        }
    };
    add(low);
    add(high);
    add(clamp_low_first(root.ceil() as i32, low, high));
    let mut by_width: Vec<usize> = (0..padded.len()).collect();
    by_width.sort_by(|&a, &b| padded[b].w.cmp(&padded[a].w).then_with(|| a.cmp(&b)));
    let mut running = 0;
    for &index in by_width.iter().take(WIDEST_MEMBERS_TRIED) {
        running += padded[index].w;
        add(running);
    }
    for step in 0..=WIDTH_STEPS {
        let offset = (f64::from(high - low) * f64::from(step) / f64::from(WIDTH_STEPS)).round();
        add(low + offset as i32);
    }
    widths.sort_unstable();
    widths
}

fn clamp_low_first(value: i32, low: i32, high: i32) -> i32 {
    if value < low {
        low
    } else if value > high {
        high
    } else {
        value
    }
}

fn pack_at_width(order: &[usize], padded: &[Size], sizes: &[Size], width: i32) -> Layout {
    let mut regions = vec![Rect::default(); sizes.len()];
    let mut free: Vec<Rect> = Vec::new();
    let mut floor_y = SEPARATION;
    for &index in order {
        let footprint = padded[index];
        // The free rectangle with the least area left over, then the least short side left over;
        // of equal ones the first.
        let mut found: Option<((i64, i32), (i32, i32))> = None;
        for f in &free {
            if footprint.w > f.w || footprint.h > f.h {
                continue;
            }
            let leftover = i64::from(f.w) * i64::from(f.h) - area(footprint);
            let key = (leftover, (f.w - footprint.w).min(f.h - footprint.h));
            if found.is_none_or(|(best, _)| key < best) {
                found = Some((key, (f.x, f.y)));
            }
        }
        let (x, y) = if let Some((_, at)) = found {
            at
        } else {
            // Nothing free is big enough: the page grows downward by this member's height.
            let grown = Rect {
                x: SEPARATION,
                y: floor_y,
                w: width,
                h: footprint.h,
            };
            floor_y += footprint.h;
            free.push(grown);
            (grown.x, grown.y)
        };
        regions[index] = Rect {
            x,
            y,
            w: sizes[index].w,
            h: sizes[index].h,
        };
        split_free_rects(
            &mut free,
            Rect {
                x,
                y,
                w: footprint.w,
                h: footprint.h,
            },
        );
    }
    let used_x = regions.iter().map(|r| r.end_x()).max().unwrap_or(0);
    let used_y = regions.iter().map(|r| r.end_y()).max().unwrap_or(0);
    let size = Size {
        w: used_x + SEPARATION,
        h: used_y + SEPARATION,
    };
    Layout {
        regions,
        size,
        fits: size.h <= MAX_ATLAS_SIDE,
        overflow: None,
    }
}

/// The longer side over the shorter that a page should not exceed.
#[allow(
    clippy::cast_precision_loss,
    reason = "page areas are far below what a float holds exactly"
)]
fn aspect_ceiling(sizes: &[Size]) -> f64 {
    let mut bordered_area: i64 = 0;
    let mut longest = 0;
    for s in sizes {
        bordered_area += i64::from(s.w + 2 * PADDING) * i64::from(s.h + 2 * PADDING);
        longest = longest.max(s.w).max(s.h);
    }
    let ideal_side = (bordered_area as f64).sqrt();
    let dominance = if ideal_side > 0.0 {
        f64::from(longest) / ideal_side
    } else {
        0.0
    };
    (1.0 + dominance).max(1.8)
}

/// Takes `placed` out of the free space: each free rectangle it overlaps becomes the up to four
/// slabs beside it, and a slab that another free rectangle encloses is dropped (of equal ones the
/// first stays).
fn split_free_rects(free: &mut Vec<Rect>, placed: Rect) {
    let mut kept: Vec<Rect> = Vec::with_capacity(free.len() + 4);
    let mut slabs: Vec<usize> = Vec::new();
    for &f in free.iter() {
        if !f.intersects(placed) {
            kept.push(f);
            continue;
        }
        let mut slab = |rect: Rect| {
            slabs.push(kept.len());
            kept.push(rect);
        };
        if placed.x > f.x {
            slab(Rect {
                w: placed.x - f.x,
                ..f
            });
        }
        if placed.end_x() < f.end_x() {
            slab(Rect {
                x: placed.end_x(),
                w: f.end_x() - placed.end_x(),
                ..f
            });
        }
        if placed.y > f.y {
            slab(Rect {
                h: placed.y - f.y,
                ..f
            });
        }
        if placed.end_y() < f.end_y() {
            slab(Rect {
                y: placed.end_y(),
                h: f.end_y() - placed.end_y(),
                ..f
            });
        }
    }
    let mut redundant = vec![false; kept.len()];
    for &i in &slabs {
        redundant[i] = kept
            .iter()
            .enumerate()
            .any(|(j, other)| j != i && other.encloses(kept[i]) && (*other != kept[i] || j < i));
    }
    free.clear();
    free.extend(
        kept.iter()
            .zip(&redundant)
            .filter(|(_, gone)| !**gone)
            .map(|(rect, _)| *rect),
    );
}
