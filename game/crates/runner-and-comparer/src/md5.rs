//! MD5 (RFC 1321), since Godot has it built in and the two games have to make the same fingerprints.

/// How far each round turns, four numbers for each sixteen rounds.
const TURNS: [[u32; 4]; 4] = [
    [7, 12, 17, 22],
    [5, 9, 14, 20],
    [4, 11, 16, 23],
    [6, 10, 15, 21],
];

/// The whole part of 2^32 times the sine of each round's number, as the RFC prints them.
#[rustfmt::skip]
const SINES: [u32; 64] = [
    0xd76a_a478, 0xe8c7_b756, 0x2420_70db, 0xc1bd_ceee, 0xf57c_0faf, 0x4787_c62a, 0xa830_4613, 0xfd46_9501,
    0x6980_98d8, 0x8b44_f7af, 0xffff_5bb1, 0x895c_d7be, 0x6b90_1122, 0xfd98_7193, 0xa679_438e, 0x49b4_0821,
    0xf61e_2562, 0xc040_b340, 0x265e_5a51, 0xe9b6_c7aa, 0xd62f_105d, 0x0244_1453, 0xd8a1_e681, 0xe7d3_fbc8,
    0x21e1_cde6, 0xc337_07d6, 0xf4d5_0d87, 0x455a_14ed, 0xa9e3_e905, 0xfcef_a3f8, 0x676f_02d9, 0x8d2a_4c8a,
    0xfffa_3942, 0x8771_f681, 0x6d9d_6122, 0xfde5_380c, 0xa4be_ea44, 0x4bde_cfa9, 0xf6bb_4b60, 0xbebf_bc70,
    0x289b_7ec6, 0xeaa1_27fa, 0xd4ef_3085, 0x0488_1d05, 0xd9d4_d039, 0xe6db_99e5, 0x1fa2_7cf8, 0xc4ac_5665,
    0xf429_2244, 0x432a_ff97, 0xab94_23a7, 0xfc93_a039, 0x655b_59c3, 0x8f0c_cc92, 0xffef_f47d, 0x8584_5dd1,
    0x6fa8_7e4f, 0xfe2c_e6e0, 0xa301_4314, 0x4e08_11a1, 0xf753_7e82, 0xbd3a_f235, 0x2ad7_d2bb, 0xeb86_d391,
];

/// A sum over bytes that come piece by piece.
#[derive(Clone, Debug)]
pub struct Md5 {
    state: [u32; 4],
    /// The start of a block that is not full yet.
    rest: [u8; 64],
    length: u64,
}

impl Default for Md5 {
    fn default() -> Self {
        Self {
            state: [0x6745_2301, 0xefcd_ab89, 0x98ba_dcfe, 0x1032_5476],
            rest: [0; 64],
            length: 0,
        }
    }
}

impl Md5 {
    pub fn add(&mut self, mut bytes: &[u8]) {
        let held = (self.length % 64) as usize;
        self.length += bytes.len() as u64;
        if held > 0 {
            let taken = bytes.len().min(64 - held);
            self.rest[held..held + taken].copy_from_slice(&bytes[..taken]);
            bytes = &bytes[taken..];
            if held + taken < 64 {
                return;
            }
            let block = self.rest;
            self.take(&block);
        }
        let (blocks, rest) = bytes.as_chunks::<64>();
        for block in blocks {
            self.take(block);
        }
        self.rest[..rest.len()].copy_from_slice(rest);
    }

    /// The sum of all that was added so far.
    pub fn sum(&self) -> [u8; 16] {
        let mut last = self.clone();
        let bits = self.length.wrapping_mul(8);
        last.add(&[0x80]);
        while last.length % 64 != 56 {
            last.add(&[0]);
        }
        last.add(&bits.to_le_bytes());
        let mut sum = [0; 16];
        for (four, part) in sum.as_chunks_mut::<4>().0.iter_mut().zip(last.state) {
            *four = part.to_le_bytes();
        }
        sum
    }

    fn take(&mut self, block: &[u8; 64]) {
        let mut words = [0; 16];
        for (word, four) in words.iter_mut().zip(block.as_chunks::<4>().0) {
            *word = u32::from_le_bytes(*four);
        }
        let mut state = self.state;
        // Four loops and not one that asks at each round which it is: a day's fingerprints are gigabytes.
        for (round, word) in words.iter().enumerate() {
            state = turned(state, round, *word, |b, c, d| (b & c) | (!b & d));
        }
        for round in 16..32 {
            let word = words[(5 * round + 1) % 16];
            state = turned(state, round, word, |b, c, d| (d & b) | (!d & c));
        }
        for round in 32..48 {
            let word = words[(3 * round + 5) % 16];
            state = turned(state, round, word, |b, c, d| b ^ c ^ d);
        }
        for round in 48..64 {
            let word = words[(7 * round) % 16];
            state = turned(state, round, word, |b, c, d| c ^ (b | !d));
        }
        for (part, more) in self.state.iter_mut().zip(state) {
            *part = part.wrapping_add(more);
        }
    }
}

/// One round, with how it mixes the three parts it does not change.
#[inline(always)]
fn turned(
    [a, b, c, d]: [u32; 4],
    round: usize,
    word: u32,
    mix: impl Fn(u32, u32, u32) -> u32,
) -> [u32; 4] {
    let turned = a
        .wrapping_add(mix(b, c, d))
        .wrapping_add(SINES[round])
        .wrapping_add(word)
        .rotate_left(TURNS[round / 16][round % 4]);
    [d, b.wrapping_add(turned), b, c]
}

#[cfg(test)]
mod tests;
