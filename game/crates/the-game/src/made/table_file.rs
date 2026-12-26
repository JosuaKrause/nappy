//! The file of the pictures as the page fetches it: the bake's own table, then a line `rest` and one record under it with
//! what else is known of them. `tools/page-files.py` puts the two together, so that a phone fetches one file.

use base::{Json, Rect, Vec2};
use painter::Table;
use rows::PictureSizes;
use rows::picture_sizes::PictureSize;

/// The line that parts the table from the record. The table keeps the newline before it, by which its reader knows that it
/// is whole.
const REST: &str = "rest\n";

/// Reads it into the table of the sheets, the pictures' sizes, and the record of what else stands in it.
pub fn read(text: &str) -> Result<(Table, PictureSizes, Json), String> {
    let parts = text.find(&format!("\n{REST}"));
    let (table, rest) = text.split_at(parts.ok_or("the file of the pictures ends too soon")? + 1);
    let rest = &rest[REST.len()..];
    let table = Table::read(table).map_err(|why| why.0)?;
    let rest =
        Json::parse(rest).map_err(|_| "the record under the table of pictures is no JSON")?;
    // The sizes are the table's, which has them all: said twice they would be fetched twice and could differ.
    let sizes = table.pictures().map(|(name, region)| {
        let size = PictureSize {
            native: Rect::at(Vec2::ZERO, region.size).to_cells().size,
            drawn: Rect::at(region.at, region.rect.size).to_cells(),
        };
        (name.to_owned(), size)
    });
    let sizes = PictureSizes::read(&rest)?.with_pictures(sizes.collect());
    Ok((table, sizes, rest))
}

#[cfg(test)]
mod tests;
