//! What the tests of this crate read off the pictures in `art/`: a part is a plain value that only names a
//! picture, and whether that picture is there, and how large, is asked of the file itself.

use base::{Json, Vec2};
use std::fs;
use std::path::PathBuf;

/// The repository's root.
pub fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../..")
}

/// The size of the picture named `name`, without its folder `art/` and its ending, from its PNG header.
pub fn size(name: &str) -> Vec2 {
    let path = root().join(format!("art/{name}.png"));
    let bytes = fs::read(&path).unwrap_or_else(|fault| panic!("{}: {fault}", path.display()));
    let number = |from: usize| {
        let mut four = [0_u8; 4];
        four.copy_from_slice(&bytes[from..from + 4]);
        f64::from(u32::from_be_bytes(four))
    };
    Vec2::new(number(16), number(20))
}

/// Whether the picture named `name` is there.
pub fn exists(name: &str) -> bool {
    root().join(format!("art/{name}.png")).is_file()
}

/// Whether `point` lies on the canvas of the picture named `name`.
pub fn lies_on(point: Vec2, name: &str) -> bool {
    let size = size(name);
    point.x() >= 0.0 && point.y() >= 0.0 && point.x() < size.x() && point.y() < size.y()
}

/// The JSON file at `path`, from the repository's root.
pub fn json(path: &str) -> Json {
    let text =
        fs::read_to_string(root().join(path)).unwrap_or_else(|fault| panic!("{path}: {fault}"));
    Json::parse(&text).unwrap_or_else(|fault| panic!("{path}: {fault:?}"))
}

/// The two numbers of a list of two, as a place.
pub fn pair(value: Option<&Json>) -> Option<Vec2> {
    let list = value?.as_list()?;
    Some(Vec2::new(list.first()?.as_f64()?, list.get(1)?.as_f64()?))
}
