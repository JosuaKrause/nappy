use super::Md5;

fn sum(bytes: &[u8]) -> String {
    let mut sum = Md5::default();
    sum.add(bytes);
    sum.sum().iter().map(|byte| format!("{byte:02x}")).collect()
}

/// The RFC's own examples; the last is `md5sum`'s, over a million letters.
#[test]
fn it_is_the_sum_everybody_else_makes() {
    for (text, wanted) in [
        ("", "d41d8cd98f00b204e9800998ecf8427e"),
        ("a", "0cc175b9c0f1b6a831c399e269772661"),
        ("message digest", "f96b697d7cb7938d525a2f31aaf161d0"),
        (
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789",
            "d174ab98d277d9f5a5611c2c9f419d9f",
        ),
        (
            "12345678901234567890123456789012345678901234567890123456789012345678901234567890",
            "57edf4a22be3c955ac49da2e2107b67a",
        ),
    ] {
        assert_eq!(sum(text.as_bytes()), wanted, "{text:?}");
    }
    assert_eq!(
        sum(&vec![b'a'; 1_000_003]),
        "5abe51b61ad88ec96601dfaccdc33969"
    );
}

#[test]
fn in_pieces_it_is_the_same_as_at_once() {
    let bytes: Vec<u8> = (0..200u8).collect();
    for long in 0..bytes.len() {
        for piece in [1, 7, 63, 64, 65] {
            let mut pieces = Md5::default();
            for part in bytes[..long].chunks(piece) {
                pieces.add(part);
            }
            let mut whole = Md5::default();
            whole.add(&bytes[..long]);
            assert_eq!(pieces.sum(), whole.sum(), "{long} bytes by {piece}");
        }
    }
}
