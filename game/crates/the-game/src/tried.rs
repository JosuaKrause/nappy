//! What plays with no page in a checkout, the root's suites and the comparer's program, is handed in place of what the page
//! loads: the table of the pictures the bake last measured, and the files it is read from.

use crate::cordon::HANDS;
use base::Json;
use std::collections::BTreeMap;
use std::path::Path;

/// A file by its place beside the crates.
pub(crate) fn read(path: &str) -> String {
    let crates = Path::new(env!("CARGO_MANIFEST_DIR")).parent();
    let file = crates.expect("a crate stands beside the others").join(path);
    std::fs::read_to_string(&file).unwrap_or_else(|why| panic!("{}: {why}", file.display()))
}

/// Each sheet of the bake with the names of its pictures.
pub(crate) fn sheets() -> BTreeMap<String, Vec<String>> {
    let file = Json::parse(&read("../../assets/atlases/membership.json"));
    let file = file.expect("the bake's own list");
    let groups = file.get("groups").and_then(Json::as_record);
    let names = |group: &Json| {
        let members = group.get("members").and_then(Json::as_list);
        let paths = members.expect("members").iter().filter_map(Json::as_str);
        let name = |path: &str| Some(path.strip_prefix("art/")?.rsplit_once('.')?.0.to_owned());
        paths.filter_map(name).collect()
    };
    let groups = groups.expect("groups").iter();
    let listed = groups.map(|(name, group)| (name.clone(), names(group)));
    let mut sheets: BTreeMap<String, Vec<String>> = listed.collect();
    cut(&mut sheets);
    sheets
}

/// The sheets that hold numbers in place of colors.
fn sheets_of_numbers() -> Vec<String> {
    let file = Json::parse(&read("../../assets/atlases/membership.json"));
    let file = file.expect("the bake's own list");
    let groups = file.get("groups").and_then(Json::as_record);
    let holds_numbers = |group: &Json| group.get("by_number").and_then(Json::as_bool) == Some(true);
    let groups = groups.expect("groups").iter();
    let of_numbers = groups.filter(|(_, group)| holds_numbers(group));
    of_numbers.map(|(name, _)| name.clone()).collect()
}

/// The pages the new game's bake cuts out of the list's (`tools/bake-without-godot/src/page_cuts.rs`).
fn cut(sheets: &mut BTreeMap<String, Vec<String>>) {
    let file = Json::parse(&read("../../tools/bake-without-godot/cuts.json"));
    let file = file.expect("the bake's own cuts");
    let pages = file.get("pages").and_then(Json::as_record);
    for (page, beginnings) in pages.expect("pages").iter() {
        let beginnings = beginnings.as_list().expect("a list").iter();
        let beginnings: Vec<&str> = beginnings
            .filter_map(|one| one.as_str()?.strip_prefix("art/"))
            .collect();
        let mut taken = Vec::new();
        for names in sheets.values_mut() {
            names.retain(|name| {
                let is_taken = beginnings.iter().any(|one| name.starts_with(one));
                if is_taken {
                    taken.push(name.clone());
                }
                !is_taken
            });
        }
        sheets.insert(page.clone(), taken);
    }
    // As the bake does: a page of which nothing is left is gone.
    sheets.retain(|_, names| !names.is_empty());
}

/// The page's table over the pictures the bake last measured, each on the sheet the bake lays it on; what the bake puts
/// together itself is all the ground's. Where on its sheet a picture lies nobody has measured, so all lie in its corner.
///
/// # Panics
/// Outside a checkout, whose files it reads.
pub fn table() -> String {
    let file = Json::parse(&read("rows/data/picture_sizes.json")).expect("the bake's own file");
    let sheets = sheets();
    let ground = sheets.keys().position(|name| name == "ground");
    let ground = ground.expect("the bake has one");
    let mut lies = BTreeMap::new();
    for (line, names) in sheets.values().enumerate() {
        lies.extend(names.iter().map(|name| (name.as_str(), line)));
    }
    let pictures = file.get("pictures").and_then(Json::as_record);
    let mut lines: Vec<String> = pictures
        .expect("pictures")
        .iter()
        .map(|(name, size)| {
            let size = size.as_list().expect("a size").iter();
            let size = size.map(|part| part.as_i64().expect("a number"));
            let [wide, high, x, y, drawn_wide, drawn_high] = *size.collect::<Vec<_>>() else {
                panic!("six numbers");
            };
            let sheet = lies.get(name.as_str()).unwrap_or(&ground);
            format!("{name} {sheet} 0 0 {drawn_wide} {drawn_high} {x} {y} {wide} {high}")
        })
        .collect();
    lines.sort();
    let hands = Json::parse(&read("../../assets/cordon_hands.json")).expect("the bake's own hands");
    let record = |of| file.get(of).expect("the bake's own record");
    let rest = [
        ("figures", record("figures")),
        ("roof_outlines", record("roof_outlines")),
        (HANDS, &hands),
    ];
    let rest = rest.map(|(of, its)| format!("\"{of}\":{}", its.write("", false)));
    let of_numbers = sheets_of_numbers();
    let line = |name: &String| format!("{name} {}", u8::from(of_numbers.contains(name)));
    let sheets: Vec<String> = sheets.keys().map(line).collect();
    format!(
        "pictures 1\n{} {}\n{}\n{}\nrest\n{{\"pictures\":{{}},{}}}\n",
        sheets.len(),
        lines.len(),
        sheets.join("\n"),
        lines.join("\n"),
        rest.join(",")
    )
}

/// The table with the pictures of the page `page` that `goes` names on a further sheet of it, as the bake lays a page over the
/// limit (`tools/bake-without-godot/src/page_limit.rs`).
#[cfg(test)]
pub(crate) fn laid_on_two(page: &str, goes: impl Fn(&str) -> bool) -> String {
    let whole = table();
    let count = sheets().len();
    let line_of = sheets().keys().position(|name| name == page);
    let line_of = line_of.expect("the bake has it").to_string();
    let mut lines = Vec::new();
    for (at, line) in whole.lines().enumerate() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[..] {
            [sheets, pictures] if at == 1 => {
                assert_eq!(sheets, count.to_string());
                lines.push(format!("{} {pictures}", count + 1));
            }
            [name, sheet, ..] if words.len() == 10 && sheet == line_of && goes(name) => {
                lines.push(format!("{name} {count} {}", words[2..].join(" ")));
            }
            _ => lines.push(line.to_owned()),
        }
        if at == count + 1 {
            lines.push(format!("{page}-2 0"));
        }
    }
    lines.join("\n") + "\n"
}

/// The table without the pictures `is_gone` names.
#[cfg(test)]
pub(crate) fn without(is_gone: impl Fn(&str) -> bool) -> String {
    let whole = table();
    let is_picture = |line: &&str| line.split(' ').count() == 10;
    let gone = whole
        .lines()
        .filter(is_picture)
        .filter(|line| is_gone(line))
        .count();
    let kept = whole
        .lines()
        .filter(|line| !(is_picture(line) && is_gone(line)));
    let all = whole.lines().filter(is_picture).count();
    let kept: Vec<String> = kept
        .map(|line| line.replace(&format!(" {all}"), &format!(" {}", all - gone)))
        .collect();
    kept.join("\n") + "\n"
}
