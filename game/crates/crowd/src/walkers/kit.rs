//! Puts a body and its kind together: `ports::MakesBodies`. The root makes one kit for a city and lends it the keeper.

use super::curb_ground::CurbGrounds;
use facts::CityMap;
use ports::{CrowdBody, CrowdId, MakesBodies, SetDown, Streets};
use std::rc::Rc;

#[derive(Clone, Debug)]
pub struct Kit {
    curbs: Rc<CurbGrounds>,
}

impl Kit {
    pub fn new(map: &CityMap) -> Self {
        Self {
            curbs: Rc::new(CurbGrounds::new(map)),
        }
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
        todo!()
    }
}
