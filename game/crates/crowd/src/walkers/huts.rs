//! The lines at the checkpoints' huts: `ports::HutLines`. Replaces `src/crowd/walker_door_hold.gd`. The root owns it,
//! since a neighbor of an event stands in the same lines.

use base::{StreetLattice, Vec2};
use facts::GateId;
use ports::{HutLines, InLine};

#[derive(Clone, Debug)]
struct Hut {
    stands_at: Vec2,
    inside: Option<InLine>,
    line: Vec<InLine>,
}

#[derive(Clone, Debug)]
pub struct Huts {
    ids: Vec<GateId>,
    huts: Vec<Hut>,
    lattice: StreetLattice,
}

impl Huts {
    /// Somebody comes to a hut whose middle is at most so far beside his way.
    pub const LANE_TOLERANCE: f64 = 32.0;

    pub fn new(lattice: &StreetLattice) -> Self {
        Self {
            ids: Vec::new(),
            huts: Vec::new(),
            lattice: lattice.clone(),
        }
    }
    fn hut(&self, id: GateId) -> Option<&Hut> {
        let line = self.ids.iter().position(|here| *here == id)?;
        self.huts.get(line)
    }
    fn hut_mut(&mut self, id: GateId) -> Option<&mut Hut> {
        let line = self.ids.iter().position(|here| *here == id)?;
        self.huts.get_mut(line)
    }
}

impl HutLines for Huts {
    fn open_for_the_day(&mut self, huts: &[(GateId, Vec2)]) {
        self.ids = huts.iter().map(|(id, _)| *id).collect();
        self.huts = huts
            .iter()
            .map(|(_, stands_at)| Hut {
                stands_at: *stands_at,
                inside: None,
                line: Vec::new(),
            })
            .collect();
    }
    fn huts(&self) -> &[GateId] {
        &self.ids
    }
    fn stands_at(&self, hut: GateId) -> Vec2 {
        self.hut(hut).map_or(Vec2::ZERO, |hut| hut.stands_at)
    }
    fn seen_from(&self, _hut: GateId) -> f64 {
        super::body::looks_ahead(&self.lattice)
    }
    fn in_front_of(&self, hut: GateId, at: Vec2, way: Vec2, reach: f64) -> Option<f64> {
        let stands_at = self.hut(hut)?.stands_at;
        let offset = stands_at - at;
        let along = offset.dot(way);
        if along < 0.0 || along > reach {
            return None;
        }
        if (offset - way * along).length() > Self::LANE_TOLERANCE {
            return None;
        }
        let runs_up = way.y().abs() >= way.x().abs();
        let street = self.lattice.streets(runs_up);
        let across = if runs_up {
            stands_at.x()
        } else {
            stands_at.y()
        };
        (street.offset_at(street.coordinate_at(across)) >= 0).then_some(along)
    }
    fn join(&mut self, hut: GateId, who: InLine) {
        if let Some(hut) = self.hut_mut(hut)
            && hut.inside != Some(who)
            && !hut.line.contains(&who)
        {
            hut.line.push(who);
        }
    }
    fn place_of(&self, hut: GateId, who: InLine) -> Option<u32> {
        let place = self.hut(hut)?.line.iter().position(|here| *here == who)?;
        u32::try_from(place).ok()
    }
    fn committed(&self, hut: GateId) -> u32 {
        self.hut(hut).map_or(0, |hut| {
            u32::try_from(hut.line.len() + usize::from(hut.inside.is_some()))
                .expect("a line is short")
        })
    }
    fn admit(&mut self, hut: GateId, who: InLine) -> bool {
        let Some(hut) = self.hut_mut(hut) else {
            return false;
        };
        let goes_in = hut.inside.is_none() && hut.line.first() == Some(&who);
        if goes_in {
            hut.line.remove(0);
            hut.inside = Some(who);
        }
        goes_in
    }
    fn leave(&mut self, hut: GateId, who: InLine) {
        if let Some(hut) = self.hut_mut(hut) {
            if hut.inside == Some(who) {
                hut.inside = None;
            }
            if let Some(place) = hut.line.iter().position(|here| *here == who) {
                hut.line.remove(place);
            }
        }
    }
}
