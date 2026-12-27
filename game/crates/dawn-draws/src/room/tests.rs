//! Rules of the room left in a unit.

use super::*;

#[test]
fn a_section_fits_only_while_none_is_half_filled() {
    let mut room = Room {
        whole: 3,
        halves: 0,
    };
    assert!(room.fits(StreetShare::ASection));
    room.take(StreetShare::ALocation);
    assert!(!room.fits(StreetShare::ASection));
    room.take(StreetShare::ALocation);
    assert!(room.fits(StreetShare::ASection));
    room.take(StreetShare::ASection);
    room.take(StreetShare::ASection);
    assert!(!room.is_open());
    assert!(!room.fits(StreetShare::ALocation));
}
