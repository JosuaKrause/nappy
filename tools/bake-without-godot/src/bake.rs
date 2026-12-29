//! One whole bake: every page of the membership file, and the table of where each picture lies.
//!
//! Replaces `tools/bake_atlases.gd`: the same pictures read in the same order, cut, packed and laid
//! the same way, and `regions.json` written to the letter as Godot writes it (compact, keys in name
//! order, a newline at the end). The pages are the same pixels for a picture that is a PNG; a picture
//! drawn from an SVG differs as far as `resvg` and `ThorVG` differ (`svg.rs`). Godot's `.import`
//! sidecars are its own and are not written. The `bake_manifest.json` here has the form of Godot's
//! (`manifest.rs`).
//!
//! **Past Godot's pictures the pages hold those the old game puts together as it starts**
//! (`composed.rs`), in rows under the rest of the ground's, so that every other picture lies where Godot lays it. Beside
//! the table it writes `roof_outlines.json`, the record the old game traces from the pixels of what
//! stands on a roof (`outlines.rs`), and `pictures.txt`, the compact table the new game reads (`table.rs`).

use std::collections::{BTreeMap, HashMap};
use std::fs;
use std::io::ErrorKind;
use std::path::{Path, PathBuf};

use serde_json::{Map, Value, json};

use crate::composed::{self, Composed};
use crate::letters;
use crate::manifest::{self, Inputs};
use crate::membership::{self, Group};
use crate::outlines;
use crate::pack::{self, Layout, MAX_ATLAS_SIDE, Rect, Size};
use crate::page_cuts;
use crate::page_limit;
use crate::picture::{Picture, png_of, write_png};
use crate::{shadow, svg, table};

/// The empty border a cut picture keeps, where its canvas has one.
const CUT_BORDER: i32 = 1;
/// The list of the pages and what is on them, below the repository.
const LIST: &str = "assets/atlases/membership.json";
/// The most colors a page by number holds, number 0 being what is quite clear.
const MOST_COLORS: usize = 255;
/// The rows under a page by number that hold its colors: red, green, blue and alpha.
const COLOR_ROWS: i32 = 4;
/// The table of where each picture lies.
const TABLE: &str = "regions.json";
/// The outlines of what stands on a roof; an empty record where no page holds the buildings.
const OUTLINES: &str = "roof_outlines.json";
/// What the new game reads of the table.
const PICTURES: &str = "pictures.txt";
/// The files that say where things lie on the pages, what was read off their pictures, or what the
/// pages were made of: they stand beside the pages of their own bake or not at all. The last of them
/// is the manifest, which says that the folder is whole.
const TABLES: [&str; 5] = [OUTLINES, PICTURES, TABLE, LETTERS_TABLE, manifest::FILE];
/// The sheet of letters is on no list of groups: its table is the game's own (`letters.rs`).
const LETTERS: &str = "letters.png";
const LETTERS_TABLE: &str = "letters.txt";

/// What a bake did, for the one line the program prints.
pub struct Done {
    pub regions: usize,
    pub pages: usize,
}

/// A page as it is put together: its pixels, one byte or four to the pixel.
struct Page {
    width: i32,
    height: i32,
    color: png::ColorType,
    data: Vec<u8>,
}

/// Bakes every page of `root`'s membership file into `into`, with the cuts of `page_cuts.rs` made.
///
/// Every page and table is written beside its name first and takes it when all are made, so that a
/// bake that fails while it makes them leaves the folder's last one as it was. One that fails while
/// they take their names leaves no table: a table never stands beside pages of another bake.
///
/// # Errors
/// Names the member or group that cannot be baked, or the file that cannot be written.
pub fn bake(root: &Path, into: &Path, svg_mode: bool) -> Result<Done, String> {
    let list = root.join(LIST);
    // Summed before they are read (`manifest.rs`).
    let mut inputs = Inputs::default();
    inputs.add(root, LIST)?;
    inputs.add_what_decides(root)?;
    let text = fs::read_to_string(&list)
        .map_err(|e| format!("no membership file at {}: {e}", list.display()))?;
    let groups = page_cuts::apply(root, membership::read(&text, svg_mode)?)?;
    inputs.add_members(root, &groups, svg_mode)?;
    let groups = within_the_limit(root, groups, svg_mode)?;
    fs::create_dir_all(into).map_err(|e| format!("cannot create {}: {e}", into.display()))?;
    let earlier = earlier_pages(into);
    let files: Vec<String> = groups
        .keys()
        .map(|name| format!("{name}.png"))
        .chain([LETTERS.to_owned()])
        .chain(TABLES.map(str::to_owned))
        .collect();

    let made = make(root, &groups, into, svg_mode).and_then(|done| {
        let wrote: Vec<String> = files
            .iter()
            .filter(|file| file.as_str() != manifest::FILE)
            .cloned()
            .collect();
        let path = beside(into, manifest::FILE);
        fs::write(&path, inputs.manifest(&wrote, svg_mode))
            .map_err(|e| format!("could not write {}: {e}", path.display()))?;
        Ok(done)
    });
    let done = made.and_then(|done| {
        // The old tables go before the first page takes its name, and the new ones take theirs
        // after the last page.
        for table in TABLES {
            remove(&into.join(table))?;
        }
        for file in &files {
            let path = into.join(file);
            fs::rename(beside(into, file), &path)
                .map_err(|e| format!("could not write {}: {e}", path.display()))?;
        }
        Ok(done)
    });
    if done.is_err() {
        for file in &files {
            // What the bake did not get to is not there, and the failure is the one to tell.
            let _ = fs::remove_file(beside(into, file));
        }
    }
    let done = done?;
    // Only a page that an earlier bake of this folder listed is removed, never a file it did not
    // write.
    for gone in earlier.iter().filter(|name| !groups.contains_key(*name)) {
        remove(&into.join(format!("{gone}.png")))?;
    }
    Ok(done)
}

/// The pages with those over the limit laid on several (`page_limit.rs`).
fn within_the_limit(
    root: &Path,
    groups: BTreeMap<String, Group>,
    svg_mode: bool,
) -> Result<BTreeMap<String, Group>, String> {
    let Some(limit) = page_cuts::limit(root)? else {
        return Ok(groups);
    };
    page_limit::split(
        groups,
        &limit,
        &[composed::GROUP, outlines::GROUP],
        |name, group| {
            let (mut regions, mut traced) = (Map::new(), Map::new());
            let (page, _) = bake_group(root, name, group, svg_mode, &mut regions, &mut traced)?;
            png_of(page.width, page.height, page.color, &page.data).map(|png| png.len())
        },
    )
}

/// Where a file is written until the whole bake is made.
fn beside(folder: &Path, file: &str) -> PathBuf {
    folder.join(format!(".new-{file}"))
}

fn remove(path: &Path) -> Result<(), String> {
    match fs::remove_file(path) {
        Err(e) if e.kind() != ErrorKind::NotFound => {
            Err(format!("cannot remove {}: {e}", path.display()))
        }
        _ => Ok(()),
    }
}

/// Writes every page and the table beside their names.
fn make(
    root: &Path,
    groups: &BTreeMap<String, Group>,
    into: &Path,
    svg_mode: bool,
) -> Result<Done, String> {
    let letters = letters::make(letters::FONT)?;
    write_png(
        &beside(into, LETTERS),
        letters.wide as i32,
        letters.high as i32,
        png::ColorType::Rgba,
        &letters.rgba,
    )?;
    let table = beside(into, LETTERS_TABLE);
    fs::write(&table, letters.table)
        .map_err(|e| format!("could not write {}: {e}", table.display()))?;
    let mut regions = Map::new();
    let mut pages = BTreeMap::new();
    let mut traced = Map::new();
    for (name, group) in groups {
        let (page, count) = bake_group(root, name, group, svg_mode, &mut regions, &mut traced)?;
        write_png(
            &beside(into, &format!("{name}.png")),
            page.width,
            page.height,
            page.color,
            &page.data,
        )?;
        pages.insert(
            name.clone(),
            json!({
                "size": [page.width, page.height],
                "padding": if group.extrude { "extrude" } else { "transparent" },
                "members": count,
            }),
        );
    }
    let done = Done {
        regions: regions.len(),
        pages: pages.len(),
    };
    let write = |file: &str, text: String| {
        let path = beside(into, file);
        fs::write(&path, text).map_err(|e| format!("could not write {}: {e}", path.display()))
    };
    write(
        OUTLINES,
        format!("{}\n", json!({ "roof_outlines": traced })),
    )?;
    let sheets: Vec<&str> = pages.keys().map(String::as_str).collect();
    write(PICTURES, table::compact(&sheets, &regions)?)?;
    write(TABLE, regions_json(svg_mode, pages, regions))?;
    Ok(done)
}

/// The region table as Godot's `JSON.stringify(data, "", true)` writes it, and a newline.
#[must_use]
pub fn regions_json(
    svg_mode: bool,
    pages: BTreeMap<String, Value>,
    regions: Map<String, Value>,
) -> String {
    // serde_json's map keeps its keys in name order, which is what Godot's sort does.
    let table = json!({
        "version": 1,
        "mode": if svg_mode { "svg" } else { "png" },
        "pages": pages,
        "regions": regions,
    });
    format!("{table}\n")
}

/// The page names the region table already in `folder` lists.
fn earlier_pages(folder: &Path) -> Vec<String> {
    let Ok(text) = fs::read_to_string(folder.join(TABLE)) else {
        return Vec::new();
    };
    let table: Value = serde_json::from_str(&text).unwrap_or_default();
    table
        .get("pages")
        .and_then(Value::as_object)
        .map(|pages| {
            pages
                .keys()
                .filter(|name| !name.contains(['/', '\\', '.']))
                .cloned()
                .collect()
        })
        .unwrap_or_default()
}

/// The part of a picture's canvas its page holds: everything not empty, and a border round it.
#[must_use]
pub fn cut_of(picture: &Picture) -> Rect {
    let Some(used) = picture.used_rect() else {
        return Rect {
            x: 0,
            y: 0,
            w: picture.width,
            h: picture.height,
        };
    };
    let x = (used.x - CUT_BORDER).max(0);
    let y = (used.y - CUT_BORDER).max(0);
    Rect {
        x,
        y,
        w: (used.x + used.w + CUT_BORDER).min(picture.width) - x,
        h: (used.y + used.h + CUT_BORDER).min(picture.height) - y,
    }
}

/// One picture as Godot's import reads it: an SVG rendered or a PNG as it is, and the colors of its
/// clear edges filled in, but for a page by number, whose colors are counted and never mixed.
fn read_picture(root: &Path, path: &str, fixes_the_edges: bool) -> Result<Picture, String> {
    let bytes = fs::read(root.join(path)).map_err(|e| format!("unreadable: {path}: {e}"))?;
    let extension = Path::new(path).extension().and_then(|e| e.to_str());
    let mut picture = match extension {
        Some("svg") => std::str::from_utf8(&bytes)
            .map_err(|e| e.to_string())
            .and_then(svg::rasterize),
        Some("png") => Picture::from_png(&bytes),
        _ => Err("not an svg or a png".to_owned()),
    }
    .map_err(|e| format!("could not decode {path}: {e}"))?;
    if fixes_the_edges {
        picture.fix_alpha_edges();
    }
    Ok(picture)
}

/// A member's picture: its illustrated PNG in the default mode where one exists and has the size
/// of its SVG, its own picture otherwise.
pub(crate) fn member_picture(
    root: &Path,
    member: &str,
    by_number: bool,
    svg_mode: bool,
) -> Result<Picture, String> {
    let authored = read_picture(root, member, !by_number)?;
    if svg_mode {
        return Ok(authored);
    }
    let Some(illustrated) = membership::illustrated_path(member).filter(|p| root.join(p).is_file())
    else {
        return Ok(authored);
    };
    let transfer = read_picture(root, &illustrated, true)?;
    if transfer.size() != authored.size() {
        return Err(format!(
            "illustrated transfer is {}x{} and its source {member} is {}x{}: {illustrated}",
            transfer.width, transfer.height, authored.width, authored.height
        ));
    }
    Ok(transfer)
}

/// The members' pictures, read side by side on the machine's cores and given back in their order.
fn member_pictures(root: &Path, group: &Group, svg_mode: bool) -> Result<Vec<Picture>, String> {
    let workers = std::thread::available_parallelism().map_or(1, std::num::NonZero::get);
    let share = group.members.len().div_ceil(workers).max(1);
    std::thread::scope(|scope| {
        let handles: Vec<_> = group
            .members
            .chunks(share)
            .map(|part| {
                scope.spawn(move || {
                    part.iter()
                        .map(|member| member_picture(root, member, group.by_number, svg_mode))
                        .collect::<Result<Vec<_>, _>>()
                })
            })
            .collect();
        let mut pictures = Vec::with_capacity(group.members.len());
        for handle in handles {
            let part = handle
                .join()
                .unwrap_or_else(|e| std::panic::resume_unwind(e));
            pictures.extend(part?);
        }
        Ok(pictures)
    })
}

/// One group's page, its regions added to `regions`, and how many pictures it holds.
fn bake_group(
    root: &Path,
    name: &str,
    group: &Group,
    svg_mode: bool,
    regions: &mut Map<String, Value>,
    traced: &mut Map<String, Value>,
) -> Result<(Page, usize), String> {
    let mut names = Vec::new();
    let mut labels = Vec::new();
    let mut pictures = Vec::new();
    if group.drawn {
        names.push(shadow::NAME.to_owned());
        labels.push("the shadow oval".to_owned());
        pictures.push(shadow::oval());
    }
    names.extend(group.members.iter().map(|m| membership::region_name(m)));
    labels.extend(group.members.iter().cloned());
    pictures.extend(member_pictures(root, group, svg_mode)?);

    let cuts: Vec<Rect> = pictures
        .iter()
        .zip(&labels)
        .map(|(picture, label)| {
            if group.extrude || group.whole.contains(label) {
                whole(picture)
            } else {
                cut_of(picture)
            }
        })
        .collect();
    let layout = lay_out(name, &cuts, &labels)?;
    let by_name = |wanted: &str| {
        let index = names.iter().position(|region| region == wanted)?;
        pictures.get(index)
    };
    let mut composed = if name == composed::GROUP {
        composed::make(root, by_name, svg_mode)?
    } else {
        Composed::default()
    };
    let mountain = composed::mountain_above_its_foot(by_name)?;
    composed.aliases.extend(mountain);
    if name == outlines::GROUP {
        traced.extend(outlines::record(by_name)?);
    }
    // What is composed stands under the group's own pictures, so that those lie as Godot lays them.
    let made_cuts: Vec<Rect> = composed.pictures.iter().map(|(_, p)| whole(p)).collect();
    let made_labels: Vec<String> = composed
        .pictures
        .iter()
        .map(|(n, _)| n.join(" and "))
        .collect();
    let made = lay_out(name, &made_cuts, &made_labels)?;
    let size = Size {
        w: layout.size.w.max(made.size.w),
        h: layout.size.h + made.size.h,
    };
    if size.h > MAX_ATLAS_SIDE {
        return Err(format!(
            "group {name} packs to {}x{} with what is composed, over the {MAX_ATLAS_SIDE}px phone-safe canvas side",
            size.w, size.h
        ));
    }

    let mut page = Picture::new(size.w, size.h);
    let mut lay = |region: &str, picture: &Picture, cut: Rect, rect: Rect| -> Result<(), String> {
        page.blit(picture, cut, rect.x, rect.y);
        if group.extrude {
            extrude(&mut page, picture, rect);
        }
        let mut record = json!({
            "group": name,
            "rect": [rect.x, rect.y, rect.w, rect.h],
            "size": [picture.width, picture.height],
        });
        // Left out where it is the canvas's own corner, which is where the table takes it to be.
        if (cut.x, cut.y) != (0, 0) {
            record["at"] = json!([cut.x, cut.y]);
        }
        add(regions, region, record)
    };
    for (index, picture) in pictures.iter().enumerate() {
        lay(&names[index], picture, cuts[index], layout.regions[index])?;
    }
    for (index, (names, picture)) in composed.pictures.iter().enumerate() {
        let mut rect = made.regions[index];
        rect.y += layout.size.h;
        for region in names {
            lay(region, picture, made_cuts[index], rect)?;
        }
    }
    for alias in composed.aliases {
        let mut record = regions
            .get(&alias.of)
            .cloned()
            .ok_or_else(|| format!("{} is no picture of group {name}", alias.of))?;
        if let Some(high) = alias.high {
            record["rect"][3] = json!(high);
            record["size"][1] = json!(high);
        }
        add(regions, &alias.name, record)?;
    }
    let count = pictures.len() + composed.pictures.len();
    let page = if group.by_number {
        by_number(name, &page, regions)?
    } else {
        Page {
            width: page.width,
            height: page.height,
            color: png::ColorType::Rgba,
            data: page.data,
        }
    };
    Ok((page, count))
}

/// All of a picture's canvas.
fn whole(picture: &Picture) -> Rect {
    Rect {
        x: 0,
        y: 0,
        w: picture.width,
        h: picture.height,
    }
}

/// Where the parts of the pictures that `cuts` name go on a page of their own, `labels` naming each.
fn lay_out(name: &str, cuts: &[Rect], labels: &[String]) -> Result<Layout, String> {
    let sizes: Vec<Size> = cuts.iter().map(|c| Size { w: c.w, h: c.h }).collect();
    let layout = pack::plan(&sizes);
    if layout.fits {
        return Ok(layout);
    }
    Err(layout.overflow.map_or_else(
        || {
            format!(
                "group {name} packs to {}x{}, over the {MAX_ATLAS_SIDE}px phone-safe canvas side",
                layout.size.w, layout.size.h
            )
        },
        |index| {
            format!(
                "member {} is {}x{} including its own border, over the {MAX_ATLAS_SIDE}px phone-safe canvas side",
                labels[index], sizes[index].w, sizes[index].h
            )
        },
    ))
}

/// Writes a picture's record under its name, which no other picture of any page may have.
fn add(regions: &mut Map<String, Value>, region: &str, record: Value) -> Result<(), String> {
    if regions.contains_key(region) {
        return Err(format!("two members share the region name '{region}'"));
    }
    regions.insert(region.to_owned(), record);
    Ok(())
}

/// Repeats a picture's edge pixels into the border round its region, the corners too.
fn extrude(page: &mut Picture, picture: &Picture, rect: Rect) {
    let (w, h) = (picture.width, picture.height);
    let strip = |x, y, w, h| Rect { x, y, w, h };
    page.blit(picture, strip(0, 0, w, 1), rect.x, rect.y - 1);
    page.blit(picture, strip(0, h - 1, w, 1), rect.x, rect.y + h);
    page.blit(picture, strip(0, 0, 1, h), rect.x - 1, rect.y);
    page.blit(picture, strip(w - 1, 0, 1, h), rect.x + w, rect.y);
    page.blit(picture, strip(0, 0, 1, 1), rect.x - 1, rect.y - 1);
    page.blit(picture, strip(w - 1, 0, 1, 1), rect.x + w, rect.y - 1);
    page.blit(picture, strip(0, h - 1, 1, 1), rect.x - 1, rect.y + h);
    page.blit(picture, strip(w - 1, h - 1, 1, 1), rect.x + w, rect.y + h);
}

/// The page as a gray one that holds a number for each pixel, 0 where it is quite clear, and under
/// the pictures the colors those numbers stand for, one a column; their place goes into `regions`.
/// Colors are numbered as the pixels meet them, row by row.
fn by_number(name: &str, page: &Picture, regions: &mut Map<String, Value>) -> Result<Page, String> {
    let palette = i32::try_from(MOST_COLORS + 1).unwrap_or(i32::MAX);
    let (wide, high) = (page.width.max(palette), page.height);
    if high + COLOR_ROWS > MAX_ATLAS_SIDE {
        return Err(format!(
            "group {name} has no room for its colors under its pictures"
        ));
    }
    let width = usize::try_from(wide).unwrap_or(0);
    let mut numbers = vec![0_u8; width * usize::try_from(high + COLOR_ROWS).unwrap_or(0)];
    // Only looked up in, never walked, so its order shows nowhere.
    let mut number_of: HashMap<[u8; 4], u8> = HashMap::new();
    for y in 0..high {
        for x in 0..page.width {
            let here = page.at(x, y);
            if page.data[here + 3] == 0 {
                continue;
            }
            let mut color = [0; 4];
            color.copy_from_slice(&page.data[here..here + 4]);
            let number = if let Some(&number) = number_of.get(&color) {
                number
            } else {
                let next = number_of.len() + 1;
                let Some(number) = u8::try_from(next).ok().filter(|_| next <= MOST_COLORS) else {
                    return Err(format!(
                        "group {name} is by number and its pictures have more than {MOST_COLORS} colors together"
                    ));
                };
                number_of.insert(color, number);
                for (part, value) in color.iter().enumerate() {
                    let row = usize::try_from(high).unwrap_or(0) + part;
                    numbers[width * row + usize::from(number)] = *value;
                }
                number
            };
            numbers[width * usize::try_from(y).unwrap_or(0) + usize::try_from(x).unwrap_or(0)] =
                number;
        }
    }
    regions.insert(
        format!("{name}_colors"),
        json!({ "group": name, "rect": [0, high, palette, COLOR_ROWS], "size": [palette, COLOR_ROWS] }),
    );
    Ok(Page {
        width: wide,
        height: high + COLOR_ROWS,
        color: png::ColorType::Grayscale,
        data: numbers,
    })
}
