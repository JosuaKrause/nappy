//! The table of the pictures as the page fetches it: `tools/page-files.py` writes it and says what stands on its lines.

use base::{Cell, CellRect, Json, OrderedMap, Rect};
use paint::{Region, SheetId};
use painter::Table;
use rows::PictureSizes;
use rows::picture_sizes::PictureSize;

/// Reads it into the table of the sheets, the pictures' sizes, and the record of what else stands in it.
pub fn read(text: &str) -> Result<(Table, PictureSizes, Json), String> {
    let mut sheets = Vec::new();
    let mut pictures: Vec<(String, Region)> = Vec::new();
    let mut sizes = OrderedMap::new();
    let mut lines = text.lines();
    let rest = loop {
        let line = lines
            .next()
            .ok_or("the table of the pictures ends too soon")?;
        if line == "rest" {
            break lines.next().unwrap_or_default();
        }
        if let Some(sheet) = line.strip_prefix("sheet ") {
            sheets.push(sheet.to_owned());
            continue;
        }
        let bad = || format!("the table of the pictures has a line it should not: {line}");
        let (name, numbers) = line.split_once(' ').ok_or_else(bad)?;
        let (sheet, on_it, lies, size) = picture_on(numbers).ok_or_else(bad)?;
        let is_in_order = pictures
            .last()
            .is_none_or(|(before, _)| before.as_str() < name);
        if !is_in_order || usize::from(sheet) >= sheets.len() {
            return Err(bad());
        }
        let region = Region {
            sheet: SheetId(sheet),
            rect: Rect::at(on_it.position.to_vec2(), on_it.size.to_vec2()),
            at: lies.to_vec2(),
            size: size.to_vec2(),
            is_by_number: false,
        };
        pictures.push((name.to_owned(), region));
        let size = PictureSize {
            native: size,
            drawn: CellRect::at(lies, on_it.size),
        };
        sizes.insert(name.to_owned(), size);
    };
    let rest = Json::parse(rest).map_err(|_| "the rest of the table of the pictures is no JSON")?;
    let sizes = PictureSizes::read(&rest)?.with_pictures(sizes);
    Ok((Table::of(sheets, pictures), sizes, rest))
}

/// The sheet, the part of it, where that lies on the picture, and how large the picture is.
fn picture_on(numbers: &str) -> Option<(u16, CellRect, Cell, Cell)> {
    let mut numbers = numbers.split(' ').map(str::parse::<i32>);
    let sheet = u16::try_from(numbers.next()?.ok()?).ok()?;
    let mut pair = || Some(Cell::new(numbers.next()?.ok()?, numbers.next()?.ok()?));
    let part = CellRect::at(pair()?, pair()?);
    // Where nothing more is said the whole picture is on the sheet.
    let lies = pair().unwrap_or(Cell::new(0, 0));
    let size = pair().unwrap_or(part.size);
    Some((sheet, part, lies, size))
}

#[cfg(test)]
mod tests;
