//! **The drawn pictures and the render's own numbers, read for the tests that hold the kits to them**: a PNG's
//! pixels and the JSON beside the pictures. Only tests use it, those of other crates too: the game never reads a pixel, and no crate from
//! outside comes in to decode one, so the few lines that inflate and unfilter a PNG stand here.

use std::cell::RefCell;
use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;

use base::{Json, Rect, Vec2};

/// Every look a window has, in the order of the enum, for the tests of what deals and moves windows.
pub fn every_window_look() -> Vec<super::WindowLook> {
    let mut looks: Vec<super::WindowLook> = super::WINDOWS.iter().map(|&(look, _)| look).collect();
    looks.sort();
    looks
}

/// The least alpha that is more than half: a pixel a player sees as a thing and not as the air over its edge.
pub const SOLID: u8 = 128;

const ART: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../../../art/");

/// One picture, four bytes a pixel, red, green, blue and alpha, row by row from the top.
pub struct Picture {
    width: i64,
    height: i64,
    rgba: Vec<u8>,
}

impl Picture {
    pub fn width(&self) -> i64 {
        self.width
    }

    pub fn height(&self) -> i64 {
        self.height
    }

    pub fn size(&self) -> Vec2 {
        Vec2::new(self.width as f64, self.height as f64)
    }

    pub fn has(&self, x: i64, y: i64) -> bool {
        x >= 0 && y >= 0 && x < self.width && y < self.height
    }

    /// Whether the pixel at (`x`, `y`) is there and its alpha is `least` or more.
    pub fn shows(&self, x: i64, y: i64, least: u8) -> bool {
        self.has(x, y) && self.pixel(x, y)[3] >= least
    }

    /// The bytes of the pixel at (`x`, `y`), which has to be in the picture.
    pub fn pixel(&self, x: i64, y: i64) -> [u8; 4] {
        assert!(self.has(x, y), "({x}, {y}) is outside the picture");
        let at = usize::try_from((y * self.width + x) * 4).expect("a place in the picture");
        [0, 1, 2, 3].map(|channel| self.rgba[at + channel])
    }

    /// How opaque it is, 0 to 1.
    pub fn alpha(&self, x: i64, y: i64) -> f64 {
        f64::from(self.pixel(x, y)[3]) / 255.0
    }

    /// How bright it is, as the engine weighs the three colors.
    pub fn luminance(&self, x: i64, y: i64) -> f64 {
        let [r, g, b, _] = self.pixel(x, y).map(|channel| f64::from(channel) / 255.0);
        0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    /// The smallest rect round the pixels that are not clear, `None` for a picture with none: what a sheet
    /// keeps of it.
    pub fn drawn_rect(&self) -> Option<Rect> {
        let whole = (0, 0, self.width, self.height);
        self.rect_within(whole, 1)
    }

    /// The smallest rect round the pixels of `within` (left, top, width, height, which may reach past the
    /// picture) whose alpha is `least` or more, `None` where there is none.
    pub fn rect_within(&self, within: (i64, i64, i64, i64), least: u8) -> Option<Rect> {
        let mut found: Option<(i64, i64, i64, i64)> = None;
        for y in within.1.max(0)..(within.1 + within.3).min(self.height) {
            for x in within.0.max(0)..(within.0 + within.2).min(self.width) {
                if self.pixel(x, y)[3] < least {
                    continue;
                }
                let (left, top, right, bottom) = found.unwrap_or((x, y, x + 1, y + 1));
                found = Some((left.min(x), top.min(y), right.max(x + 1), bottom.max(y + 1)));
            }
        }
        found.map(|(left, top, right, bottom)| {
            Rect::new(
                left as f64,
                top as f64,
                (right - left) as f64,
                (bottom - top) as f64,
            )
        })
    }
}

thread_local! {
    static READ: RefCell<BTreeMap<String, Rc<Picture>>> = const { RefCell::new(BTreeMap::new()) };
}

/// The picture the region name `region` is baked from, `art/<region>.png`.
pub fn picture(region: &str) -> Rc<Picture> {
    if let Some(found) = READ.with(|read| read.borrow().get(region).cloned()) {
        return found;
    }
    let file = format!("{ART}{region}.png");
    let bytes = std::fs::read(&file).unwrap_or_else(|fault| panic!("{file}: {fault}"));
    let made = Rc::new(decoded(&bytes));
    READ.with(|read| read.borrow_mut().insert(region.to_owned(), made.clone()));
    made
}

/// Whether there is a picture for the region name `region`.
pub fn has_picture(region: &str) -> bool {
    std::path::Path::new(&format!("{ART}{region}.png")).is_file()
}

/// The names, without `.png`, of the pictures in the art folder `folder`.
pub fn pictures_in(folder: &str) -> BTreeSet<String> {
    let listed = std::fs::read_dir(format!("{ART}{folder}")).expect("a folder of the art");
    let mut names = BTreeSet::new();
    for entry in listed {
        let name = entry.expect("an entry of the folder").file_name();
        if let Some(stem) = name.to_string_lossy().strip_suffix(".png") {
            names.insert(stem.to_owned());
        }
    }
    names
}

/// The JSON file `file` under `art/`.
pub fn json(file: &str) -> Json {
    let text = std::fs::read_to_string(format!("{ART}{file}")).expect("a file beside the art");
    Json::parse(&text).expect("JSON beside the art")
}

/// The numbers of a list of numbers, the empty list where `value` is none.
pub fn numbers(value: Option<&Json>) -> Vec<f64> {
    value
        .and_then(Json::as_list)
        .map(|list| list.iter().filter_map(Json::as_f64).collect())
        .unwrap_or_default()
}

/// The pictures the atlas page `group` holds, each by its region name.
pub fn members_of(group: &str) -> BTreeSet<String> {
    let text = std::fs::read_to_string(format!("{ART}../assets/atlases/membership.json"))
        .expect("the pages of the atlas");
    let table = Json::parse(&text).expect("the pages are JSON");
    let members = table
        .get("groups")
        .and_then(|groups| groups.get(group))
        .and_then(|page| page.get("members"))
        .and_then(Json::as_list)
        .expect("a page with its members");
    members
        .iter()
        .filter_map(Json::as_str)
        .filter_map(|file| file.strip_prefix("art/"))
        .filter_map(|file| file.rsplit_once('.'))
        .map(|(region, _)| region.to_owned())
        .collect()
}

/// Where the sheets' list (`assets/atlases/membership.json`) puts a picture.
#[derive(Clone)]
pub struct OnAPage {
    pub page: String,
    /// Whether its page holds numbers in place of colors.
    pub is_by_number: bool,
}

/// Every picture a page of the sheets holds, by its region name, the pictures of the game's own bake among them.
pub fn on_the_pages() -> BTreeMap<String, OnAPage> {
    let text = std::fs::read_to_string(format!("{ART}../assets/atlases/membership.json"))
        .expect("the pages of the atlas");
    let table = Json::parse(&text).expect("the pages are JSON");
    let groups = table
        .get("groups")
        .and_then(Json::as_record)
        .expect("the groups of the pages");
    let mut found = BTreeMap::new();
    for (page, record) in groups.iter() {
        for list in ["members", "members_png"] {
            let members = record.get(list).and_then(Json::as_list).unwrap_or(&[]);
            for file in members.iter().filter_map(Json::as_str) {
                let named = file.strip_prefix("art/").and_then(|f| f.rsplit_once('.'));
                let (region, _) = named.expect("a picture of the art");
                let on = OnAPage {
                    page: page.clone(),
                    is_by_number: record.get("by_number").and_then(Json::as_bool) == Some(true),
                };
                found.insert(region.to_owned(), on);
            }
        }
    }
    found
}

/// The pixels of a PNG of eight bits a channel with alpha and without interlacing, which all of the art is.
fn decoded(file: &[u8]) -> Picture {
    let word = |at: usize| u32::from_be_bytes([0, 1, 2, 3].map(|byte| file[at + byte])) as usize;
    assert_eq!(&file[1..4], b"PNG", "a PNG");
    let (mut at, mut size, mut packed) = (8, (0, 0), Vec::new());
    while at < file.len() {
        let length = word(at);
        let body = &file[at + 8..at + 8 + length];
        match &file[at + 4..at + 8] {
            b"IHDR" => {
                size = (word(at + 8), word(at + 12));
                assert_eq!(
                    &body[8..13],
                    &[8, 6, 0, 0, 0],
                    "eight bits, color and alpha"
                );
            }
            b"IDAT" => packed.extend_from_slice(body),
            _ => {}
        }
        at += length + 12;
    }
    let (width, height) = size;
    let stride = width * 4;
    let filtered = inflated(&packed);
    let mut rgba = vec![0_u8; stride * height];
    for row in 0..height {
        let filter = filtered[row * (stride + 1)];
        for column in 0..stride {
            let here = row * stride + column;
            let left = if column >= 4 { rgba[here - 4] } else { 0 };
            let up = if row > 0 { rgba[here - stride] } else { 0 };
            let corner = if row > 0 && column >= 4 {
                rgba[here - stride - 4]
            } else {
                0
            };
            let added = match filter {
                0 => 0,
                1 => left,
                2 => up,
                3 => u8::try_from(u16::midpoint(left.into(), up.into())).expect("a byte"),
                4 => paeth(left, up, corner),
                other => panic!("no filter {other}"),
            };
            rgba[here] = filtered[row * (stride + 1) + 1 + column].wrapping_add(added);
        }
    }
    Picture {
        width: width as i64,
        height: height as i64,
        rgba,
    }
}

fn paeth(left: u8, up: u8, corner: u8) -> u8 {
    let guess = i32::from(left) + i32::from(up) - i32::from(corner);
    let off = |byte: u8| (guess - i32::from(byte)).abs();
    if off(left) <= off(up) && off(left) <= off(corner) {
        left
    } else if off(up) <= off(corner) {
        up
    } else {
        corner
    }
}

/// The bits of a packed stream, the lowest of each byte first.
struct Bits<'a> {
    packed: &'a [u8],
    at: usize,
}

impl Bits<'_> {
    fn take(&mut self, count: usize) -> usize {
        let mut value = 0;
        for bit in 0..count {
            let one = (self.packed[self.at / 8] >> (self.at % 8)) & 1;
            value |= usize::from(one) << bit;
            self.at += 1;
        }
        value
    }
}

/// A canonical Huffman code: how many codes each length has, and the symbols in the order of their codes.
struct Code {
    counts: [usize; 16],
    symbols: Vec<usize>,
}

impl Code {
    fn of(lengths: &[usize]) -> Self {
        let mut counts = [0; 16];
        for &length in lengths {
            counts[length] += 1;
        }
        counts[0] = 0;
        let mut symbols = Vec::new();
        for length in 1..16 {
            symbols.extend((0..lengths.len()).filter(|&symbol| lengths[symbol] == length));
        }
        Self { counts, symbols }
    }

    fn read(&self, bits: &mut Bits) -> usize {
        let (mut code, mut first, mut index) = (0, 0, 0);
        for length in 1..16 {
            code |= bits.take(1);
            let count = self.counts[length];
            if code - first < count {
                return self.symbols[index + code - first];
            }
            index += count;
            first = (first + count) << 1;
            code <<= 1;
        }
        panic!("no code of the table");
    }
}

/// The two codes a block is written in: of its bytes and lengths, and of its distances. A block of the first
/// kind has the fixed ones, one of the second carries its own in front.
fn codes(bits: &mut Bits, fixed: bool) -> (Code, Code) {
    const ORDER: [usize; 19] = [
        16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15,
    ];
    if fixed {
        let mut lengths = [8; 288];
        lengths[144..256].fill(9);
        lengths[256..280].fill(7);
        return (Code::of(&lengths), Code::of(&[5; 30]));
    }
    let literal_count = bits.take(5) + 257;
    let distance_count = bits.take(5) + 1;
    let mut order_lengths = [0; 19];
    let order_count = bits.take(4) + 4;
    for &symbol in &ORDER[..order_count] {
        order_lengths[symbol] = bits.take(3);
    }
    let order = Code::of(&order_lengths);
    let mut lengths = Vec::new();
    while lengths.len() < literal_count + distance_count {
        let (value, times) = match order.read(bits) {
            16 => (
                *lengths.last().expect("a length to repeat"),
                3 + bits.take(2),
            ),
            17 => (0, 3 + bits.take(3)),
            18 => (0, 11 + bits.take(7)),
            length => (length, 1),
        };
        lengths.extend(std::iter::repeat_n(value, times));
    }
    (
        Code::of(&lengths[..literal_count]),
        Code::of(&lengths[literal_count..]),
    )
}

/// The bytes of a zlib stream.
fn inflated(stream: &[u8]) -> Vec<u8> {
    const LENGTHS: [usize; 29] = [
        3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115,
        131, 163, 195, 227, 258,
    ];
    const DISTANCES: [usize; 30] = [
        1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537,
        2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577,
    ];
    let mut bits = Bits {
        packed: &stream[2..],
        at: 0,
    };
    let mut out = Vec::new();
    loop {
        let last = bits.take(1) == 1;
        let kind = bits.take(2);
        if kind == 0 {
            bits.at = bits.at.div_ceil(8) * 8;
            let count = bits.take(16);
            bits.take(16);
            for _ in 0..count {
                out.push(u8::try_from(bits.take(8)).expect("a byte"));
            }
        } else {
            let (literals, distances) = codes(&mut bits, kind == 1);
            loop {
                let symbol = literals.read(&mut bits);
                if symbol == 256 {
                    break;
                }
                if symbol < 256 {
                    out.push(u8::try_from(symbol).expect("a byte"));
                    continue;
                }
                let at = symbol - 257;
                let extra = if at < 8 || at == 28 { 0 } else { at / 4 - 1 };
                let length = LENGTHS[at] + bits.take(extra);
                let far = distances.read(&mut bits);
                let extra = if far < 4 { 0 } else { far / 2 - 1 };
                let distance = DISTANCES[far] + bits.take(extra);
                for _ in 0..length {
                    out.push(out[out.len() - distance]);
                }
            }
        }
        if last {
            return out;
        }
    }
}
