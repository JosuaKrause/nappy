//! Who gets a rim: which live sources charge the meter now, and how much each is why the bar climbs. Replaces
//! `src/ui/excitement_halo.gd`, and of `entity_halo.gd` and `source_rim.gd` which rims are held and how they
//! ease; the drawing is [`paint::trace_halo`].
//!
//! A rim says what a source has cost her, less its share of what walking gave back, never a distance: the color
//! runs straight to the points at which a caret goes amber, and the strength rises fast and is full long before,
//! so that the two say different things. What each source will net her next is [`ports::all_that_lands`]'s.

use base::floats::clampf;
use base::{Color, Vec2, palette, sort, tuning};
use facts::WorldMap;
use paint::HaloNow;
use ports::{BabyNow, ExcitementSources, SourceId, net_landed};

/// What a source has to give a second at her place to earn a rim: the thin tail of a field is left off.
const CONTRIBUTION_FLOOR: f64 = 1.0;
/// The most one picture lights up; past it the weakest are left out.
const MOST_SOURCES: usize = 8;
/// How many rims exist at once, fading ones included.
const RIM_BUDGET: usize = 15;
/// What a source just picked fades in to, and the net at which its rim is full.
const LEAST_STRENGTH: f64 = 0.2;
const LOW_EMPHASIS_POINTS: f64 = 15.0;

pub(crate) fn strength_for(net: f64) -> f64 {
    clampf((net / LOW_EMPHASIS_POINTS).sqrt(), LEAST_STRENGTH, 1.0)
}

/// Through the middle color, so that the ramp stays as saturated as its ends.
pub(crate) fn color_for(net: f64) -> Color {
    let share = clampf(net / tuning::EXPECTED_IMPACT_POINTS, 0.0, 1.0);
    if share < 0.5 {
        palette::HALO_WEAK.lerp(palette::HALO_MID, share * 2.0)
    } else {
        palette::HALO_MID.lerp(palette::HALO_STRONG, (share - 0.5) * 2.0)
    }
}

const DARK: HaloNow = HaloNow {
    color: palette::HALO_WEAK,
    strength: 0.0,
};

/// The rims that are held, each with what it glows now.
#[derive(Clone, Debug, Default)]
pub struct ExcitementHalo {
    held: Vec<(SourceId, HaloNow)>,
}

impl ExcitementHalo {
    /// What each held rim glows, for the looks to trace.
    pub fn rims(&self) -> &[(SourceId, HaloNow)] {
        &self.held
    }

    /// One picture, `delta` seconds after the last. `owners` are lent in the order the baby's sum takes.
    pub fn step(
        &mut self,
        delta: f64,
        owners: &[&dyn ExcitementSources],
        world: &dyn WorldMap,
        here: Vec2,
        baby: &BabyNow,
    ) {
        let mut ranked: Vec<(f64, SourceId, usize)> = Vec::new();
        let mut alive = Vec::new();
        let mut total_landed = 0.0;
        for (number, owner) in owners.iter().enumerate() {
            for source in owner.sources() {
                total_landed += owner.landed(source).lately;
                alive.push((source, number));
            }
            for (source, gives) in owner.sources_at(world, here) {
                if gives > CONTRIBUTION_FLOOR && !owner.is_outranked(source) {
                    ranked.push((gives, source, number));
                }
            }
        }
        sort::sort_custom(&mut ranked, |a, b| a.0 > b.0);
        ranked.truncate(MOST_SOURCES);
        // Who is no more gives its rim back at once; who is not picked fades.
        self.held
            .retain(|(source, _)| alive.iter().any(|(of, _)| of == source));
        for (source, glow) in &mut self.held {
            if !ranked.iter().any(|(_, picked, _)| picked == source) {
                glow.ease_toward(DARK, delta);
            }
        }
        // A rim that has faded out is given back before any pick without one is served.
        self.held.retain(|(source, glow)| {
            glow.strength > 0.0 || ranked.iter().any(|(_, picked, _)| picked == source)
        });
        for &(_, source, number) in &ranked {
            let at = self.held.iter().position(|(of, _)| *of == source);
            let at = match at {
                Some(at) => at,
                None if self.held.len() >= RIM_BUDGET => continue,
                None => {
                    self.held.push((source, DARK));
                    self.held.len() - 1
                }
            };
            let landed = owners[number].landed(source).lately;
            let net = net_landed(landed, total_landed, baby.decay_lately);
            let wanted = HaloNow {
                color: color_for(net),
                strength: strength_for(net),
            };
            let glow = &mut self.held[at].1;
            // A new rim takes its color at once and fades its strength in.
            if glow.strength == 0.0 {
                glow.color = wanted.color;
            }
            glow.ease_toward(wanted, delta);
        }
    }
}

#[cfg(test)]
mod tests;
