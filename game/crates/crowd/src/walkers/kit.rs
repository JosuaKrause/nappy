//! Puts a body and its kind together: `ports::MakesBodies`. The root makes one kit for a city and lends it the keeper.

use super::body::Body;
use super::curb_ground::CurbGrounds;
use super::places::Places;
use super::walker::Walker;
use crate::cars::{Car, CarSizes};
use crate::kind::LaneKind;
use base::StreetLattice;
use facts::CityMap;
use ports::{CrowdBody, CrowdId, MakesBodies, SetDown, Streets};
use rows::PictureSizes;
use std::rc::Rc;

#[derive(Clone, Debug)]
pub struct Kit {
    curbs: Rc<CurbGrounds>,
    lattice: Rc<StreetLattice>,
    cars: Rc<CarSizes>,
}

impl Kit {
    /// `pictures` say how much of a car is seen past the edge it comes in at.
    pub fn new(map: &CityMap, pictures: &PictureSizes) -> Self {
        Self {
            curbs: Rc::new(CurbGrounds::new(map)),
            lattice: Rc::new(map.lattice().clone()),
            cars: Rc::new(CarSizes::new(map.lattice(), pictures)),
        }
    }
}

impl Kit {
    /// The ground at the curbs, which the keeper's places at them stand on too.
    pub fn curb_grounds(&self) -> &Rc<CurbGrounds> {
        &self.curbs
    }
    /// Where a car may be set down along a lane, which an opening shot's cars are laid out by.
    pub fn places_of_cars(&self) -> Places {
        Places::new(|| Box::new(Car::new(Rc::clone(&self.cars))))
    }
}

impl MakesBodies for Kit {
    fn make(
        &self,
        id: CrowdId,
        seed: i64,
        down: SetDown,
        streets: &mut Streets<'_>,
    ) -> Result<Box<dyn CrowdBody>, &'static str> {
        let kind: Box<dyn LaneKind> = match id {
            CrowdId::Walker(who) => Box::new(Walker::new(who, &self.curbs, seed)),
            CrowdId::Car(_) => Box::new(Car::new(Rc::clone(&self.cars))),
        };
        let body = Body::new(id, kind, &self.lattice, seed, down, streets)?;
        Ok(Box::new(body))
    }
}
