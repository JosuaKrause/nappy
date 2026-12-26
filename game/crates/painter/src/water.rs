//! The harbor's water: when a moment of it is worked out, over which stretch, and what the card is told for it. Replaces
//! `src/city/harbor_water.gd` and `src/city/harbor_waves.gd`; what lays its pictures is [`paint::Harbor`].
//!
//! - **waves**: the water's surface, a px for 2 by 2 of it (`field`), and under it how high the water stands at the wall and
//!   how fast it rises there, now and at moments back (`wall`).
//! - **foam**: what the splash leaves on the water.
//! - **picture**: the water in its few colors and the splash, and under it how wet the wall's stone still is (`stone`).
//! - **mark**: when water was last on each px of the wall. It alone is remembered.
//!
//! A moment is drawn half in one picture and half in the next, over a stretch a little wider than the view and further on
//! the way the view moves; where the view still leaves what is drawn, a whole moment is drawn at once.

use crate::pen::{self, Quad, Way};
use base::{Color, Rect, Vec2, floats};
use paint::Harbor;
use paint::card::{CardCall, CardTarget, CardTexture, CardWork, KeptPicture, READS};
use std::ops::Range;

/// Rows of the field past what the picture shows: a wave shows what lies up to this many px further out.
const FIELD_PAST: f64 = 32.0;
/// The moments back the wall's rows hold, and the seconds from one to the next.
const BACKS: f64 = 42.0;
const BACK_STEP: f64 = 0.1;
/// The rows nothing is drawn in between two things in one picture.
const APART: f64 = 2.0;
/// Where the wall's rows begin in the waves' picture, and the stone's in the water's.
const WALL_ROW: f64 = (Harbor::DEEP + FIELD_PAST) / 2.0 + APART;
pub(crate) const STONE_ROW: f64 = Harbor::UP + Harbor::DEEP + APART;
const FOAM_ROWS: f64 = 30.0;
/// The seconds from one moment of the water to the next, and how much sooner one may start, so that three pictures of a
/// sixtieth make one.
const PACE: f64 = 0.05;
const PACE_SLACK: f64 = 0.005;
/// How far outside the view the water is drawn when the view stands still.
const MARGIN: f64 = 12.0;
/// The clock is handed on taken round here, before a number of 32 bits loses its hundredths: a whole number of times round
/// the noise and the bursts.
const NOW_ROUND: f64 = 1280.0;
/// In how many pictures of the game a moment is drawn.
const PARTS: usize = 2;

/// The kept pictures, by their lines in [`KEPT`].
const WAVES: usize = 0;
const FOAM: usize = 1;
pub(crate) const PICTURE: usize = 2;
const MARK: usize = 3;
pub(crate) const KEPT: [KeptPicture; 4] = [
    kept(Harbor::AROUND / 2.0, WALL_ROW + BACKS),
    kept(Harbor::AROUND / 2.0, FOAM_ROWS),
    kept(Harbor::AROUND, STONE_ROW + Harbor::UP + APART),
    kept(Harbor::AROUND, Harbor::UP),
];
const fn kept(width: f64, height: f64) -> KeptPicture {
    KeptPicture {
        width: width as i32,
        height: height as i32,
    }
}

/// One of the six shaders: the picture it draws in, and which rows of it.
struct Pass {
    program: usize,
    on: usize,
    part: usize,
}
/// In the order one needs the other. The stone is drawn before the mark is told of the water beside it.
const PASSES: [Pass; 6] = [
    Pass {
        program: crate::FIELD,
        on: WAVES,
        part: 0,
    },
    Pass {
        program: crate::WALL,
        on: WAVES,
        part: 0,
    },
    Pass {
        program: crate::FOAM,
        on: FOAM,
        part: 0,
    },
    Pass {
        program: crate::PICTURE,
        on: PICTURE,
        part: 1,
    },
    Pass {
        program: crate::STONE,
        on: PICTURE,
        part: 1,
    },
    Pass {
        program: crate::MARK,
        on: MARK,
        part: 1,
    },
];

/// What of the water lies in the kept pictures.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Water {
    /// The moment being drawn, the stretch of the world it is drawn over, from the wall's foot down, and which part of it is
    /// next.
    moment: f64,
    stretch: Rect,
    part: usize,
    /// The stretch the picture that is laid now was drawn over: nothing before the first, and once the view left the water.
    shown: Rect,
    /// The columns the mark knows of, for the moment being drawn.
    known: Rect,
    /// Where the view stood as the moment being drawn began, and the clock in the picture before.
    viewed_from: Vec2,
    clock: f64,
}

impl Water {
    /// The view shows none of it: what was drawn is not gone on with.
    pub(crate) fn leave(&mut self) {
        self.shown = Rect::default();
        self.part = 0;
    }

    /// Has the water drawn that is seen in `view` of the world at `seconds` of its clock. Once a picture.
    pub(crate) fn show(&mut self, harbor: Harbor, view: Rect, seconds: f64, work: &mut CardWork) {
        let drawn = if self.part > 0 {
            self.stretch
        } else {
            self.shown
        };
        if !view.has_area() || view.end().y() + MARGIN <= harbor.foot - Harbor::UP {
            self.leave();
        } else if !covers(drawn, view) {
            self.begin(harbor, view, seconds);
            for part in 0..PARTS {
                self.draw(part, work);
            }
        } else if self.part > 0 {
            self.draw(self.part, work);
        } else if seconds - self.moment >= PACE - PACE_SLACK {
            self.begin(harbor, view, seconds);
            self.draw(0, work);
        }
        self.clock = seconds;
    }

    /// Starts the moment `seconds`: every part of it shows the same water over the same stretch.
    fn begin(&mut self, harbor: Harbor, view: Rect, seconds: f64) {
        self.stretch = self.stretch_for(harbor, view, seconds);
        self.moment = seconds;
        self.viewed_from = view.position;
        self.part = 0;
        self.known = self.shown;
    }

    /// The water the view shows until the next moment is laid: `view`, and where it gets to by then if it goes on as it
    /// moved since the last moment began.
    fn stretch_for(&self, harbor: Harbor, view: Rect, seconds: f64) -> Rect {
        let mut on = Vec2::ZERO;
        if seconds > self.moment {
            let frame = seconds - self.clock;
            let ahead = floats::maxf(PARTS as f64 * frame, PACE + frame);
            on = (view.position - self.viewed_from) * ahead / (seconds - self.moment);
        }
        let near = view
            .merge(Rect::at(view.position + on, view.size))
            .grow(MARGIN);
        Rect::new(
            near.position.x(),
            harbor.foot,
            floats::minf(near.size.x(), Harbor::AROUND),
            floats::clampf(near.end().y() - harbor.foot, 1.0, Harbor::DEEP),
        )
    }

    fn draw(&mut self, part: usize, work: &mut CardWork) {
        let numbers = self.numbers(work);
        for pass in PASSES.iter().filter(|pass| pass.part == part) {
            let (row, high) = rows_of(pass.program, self.stretch.size.y());
            let quads = self.quads(pass, row, high, work);
            let mut reads = [None; READS];
            for (kept, read) in reads.iter_mut().enumerate().take(KEPT.len()) {
                // A picture is not read while it is drawn on.
                *read = (kept != pass.on).then_some(CardTexture::Kept(kept));
            }
            reads[KEPT.len()] = Some(CardTexture::Noise);
            work.calls.push(CardCall {
                program: pass.program,
                on: CardTarget::Kept(pass.on),
                is_laid_over: false,
                quads,
                numbers: numbers.clone(),
                reads,
            });
        }
        self.part = (part + 1) % PARTS;
        if self.part == 0 {
            self.shown = self.stretch;
        }
    }

    /// The stretch in a picture's columns, `high` rows from `row` down, and once more where it runs over the picture's end.
    fn quads(&self, pass: &Pass, row: f64, high: f64, work: &mut CardWork) -> Range<usize> {
        let first = work.count();
        let share = f64::from(KEPT[pass.on].width) / Harbor::AROUND;
        let from = floats::fposmod(self.stretch.position.x(), Harbor::AROUND);
        for around in [0.0, Harbor::AROUND] {
            let left = ((from - around) * share).floor();
            let wide = (self.stretch.size.x() * share).ceil() + 1.0;
            if left + wide > 0.0 {
                let quad = Quad {
                    corners: pen::straight(left, row, wide, high),
                    part: [0.0; 4],
                    tint: Color::WHITE,
                    way: Way::Flat,
                    also: 0,
                    row: 0,
                };
                pen::write(&quad, 0, work);
            }
        }
        first..work.count()
    }

    /// The table every program of the water reads (`water_common.glsl`).
    fn numbers(&self, work: &mut CardWork) -> Range<usize> {
        let first = work.numbers.len();
        let four = |line: [f64; 4]| line.map(|number| number as f32);
        work.numbers.extend([
            four([Harbor::AROUND, BACK_STEP, WALL_ROW, STONE_ROW]),
            four([
                floats::fposmod(self.moment, NOW_ROUND),
                self.moment,
                floats::fposmod(self.known.position.x(), Harbor::AROUND),
                self.known.size.x(),
            ]),
        ]);
        work.numbers.extend(SHAPES.map(four));
        let by_four = |of: &dyn Fn(usize) -> f64, work: &mut CardWork| {
            for line in 0..SHAPES.len().div_ceil(4) {
                let number = |at: usize| if at < SHAPES.len() { of(at) } else { 0.0 };
                let from = line * 4;
                let line = [from, from + 1, from + 2, from + 3];
                work.numbers.push(four(line.map(number)));
            }
        };
        let phase = |wave: usize| {
            floats::fposmod(
                PHASES[wave] + TURNS[wave] * self.moment,
                std::f64::consts::TAU,
            )
        };
        by_four(&phase, work);
        by_four(&|wave| TURNS[wave], work);
        first..work.numbers.len()
    }
}

/// From which row of its picture a program draws, and how many, of water that is `deep` from the wall's foot.
fn rows_of(program: usize, deep: f64) -> (f64, f64) {
    match program {
        crate::FIELD => (0.0, ((deep + FIELD_PAST) * 0.5).ceil()),
        crate::WALL => (WALL_ROW, BACKS),
        crate::FOAM => (0.0, FOAM_ROWS),
        crate::PICTURE => (0.0, Harbor::UP + deep.ceil()),
        crate::STONE => (STONE_ROW, Harbor::UP),
        _ => (0.0, Harbor::UP),
    }
}

/// Whether everything of the water that `view` shows lies in `stretch`.
fn covers(stretch: Rect, view: Rect) -> bool {
    let (from, to) = (stretch.position, stretch.end());
    stretch.has_area()
        && (stretch.size.x() >= Harbor::AROUND
            || (from.x() <= view.position.x() && to.x() >= view.end().x()))
        && (stretch.size.y() >= Harbor::DEEP || to.y() >= view.end().y())
}

/// A wave each: how fast its phase grows along the wall, out from it and both together, a px, and how high it is, in px. Each
/// comes a whole number of times along the picture and swings as a wave of its own length does on deep water, so the picture
/// comes round without a seam and the waves never come round together.
const SHAPES: [[f64; 4]; 27] = [
    [0.00981747704, 0.050317375, 0.0512661787, 0.873510871],
    [0.0294524311, 0.0420117005, 0.0513071991, 0.655133153],
    [-0.00981747704, 0.0461897074, 0.0472215197, 0.436755435],
    [0.0147262156, 0.0979367423, 0.0990377046, 1.06515857],
    [0.0343611696, 0.0850762776, 0.0917532724, 0.798868927],
    [-0.00490873852, 0.101984813, 0.102102878, 0.532579285],
    [0.0539961237, 0.0875847614, 0.102891554, 0.479321356],
    [0.0196349541, 0.161443886, 0.162633514, 0.470847297],
    [0.0392699082, 0.158021633, 0.162828014, 0.353135473],
    [0.0, 0.215909392, 0.215909392, 0.235423648],
    [-0.0196349541, 0.195556779, 0.196540035, 0.211881284],
    [0.0785398163, 0.154371517, 0.173202391, 0.188338919],
    [0.0245436926, 0.287072906, 0.288120194, 0.258206582],
    [0.0638136008, 0.329046921, 0.335177642, 0.193654937],
    [-0.0147262156, 0.328170766, 0.328501009, 0.129103291],
    [0.0834485549, 0.312900442, 0.323836916, 0.116192962],
    [-0.0539961237, 0.279234877, 0.284407626, 0.103282633],
    [0.0490873852, 0.419327697, 0.422191057, 0.151886225],
    [0.107992247, 0.431977037, 0.445271249, 0.113914669],
    [-0.0490873852, 0.364586971, 0.367876652, 0.0759431124],
    [0.127627202, 0.410679843, 0.430054225, 0.0683488012],
    [-0.0883572934, 0.384321475, 0.394347572, 0.0607544899],
    [0.0736310778, 0.63653421, 0.640778695, 0.0987260461],
    [0.152170894, 0.477650781, 0.501304547, 0.0740445346],
    [-0.0834485549, 0.600721528, 0.606489913, 0.0493630231],
    [0.191440802, 0.609798564, 0.639143074, 0.0444267208],
    [-0.142353417, 0.509696494, 0.52920224, 0.0394904185],
];
/// How fast the phase of each grows, a second.
const TURNS: [f64; 27] = [
    2.74764772, 2.74874676, 2.63703295, 3.8189666, 3.67583796, 3.87761395, 3.89256111, 4.89384939,
    4.8967749, 5.63873057, 5.37986145, 5.0503621, 6.51377009, 7.02559479, 6.95526899, 6.90571664,
    6.47166749, 7.88497084, 8.09762953, 7.36031988, 7.95805957, 7.62052974, 9.71403376, 8.59204215,
    9.45055618, 9.70162805, 8.82787985,
];
/// Where each starts.
const PHASES: [f64; 27] = [
    6.26834915,
    5.37079108,
    1.36776399,
    6.15843526,
    2.56724028,
    5.90036286,
    1.40723588,
    1.91849604,
    5.98267182,
    0.909837389,
    3.2556461,
    2.25909297,
    5.42026925,
    0.49604889,
    0.656771915,
    3.11621379,
    4.77369629,
    0.866424238,
    3.794443,
    2.56386923,
    4.62243921,
    2.87641536,
    1.64886684,
    3.19132808,
    5.01192513,
    2.03427566,
    4.51563733,
];

#[cfg(test)]
mod tests;
