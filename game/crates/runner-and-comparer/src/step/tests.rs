use super::{Filled, Kept};

/// More things than one block of a sum holds and than a file hands out at once.
fn many(change: impl FnOnce(&mut Vec<u8>)) -> [u8; 8] {
    let mut bytes = (0..300 * 37).map(|at| (at * 7 % 251) as u8).collect();
    change(&mut bytes);
    Filled {
        kept: Kept::Whole,
        things: 300,
        print: [0; 8],
        bytes,
    }
    .fingerprint()
}

/// As Python's `hashlib` has it, over the count and the 11,100 bytes.
#[test]
fn a_fingerprint_is_the_sum_over_all_of_a_long_group() {
    let sound = many(|_| {});
    assert_eq!(sound, [0x68, 0x13, 0xe7, 0x35, 0x9d, 0x84, 0x78, 0xcf]);
    for at in (0..300 * 37).step_by(61).chain([300 * 37 - 1]) {
        assert_ne!(many(|bytes| bytes[at] ^= 1), sound, "byte {at}");
    }
}
