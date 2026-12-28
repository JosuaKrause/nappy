//! The pages the new game's bake cuts out of the list's groups, so that a day fetches no more of one
//! than it can show.
//!
//! `assets/atlases/membership.json` is both games' list, and the old game's pages stay as they are.
//! `cuts.json` beside this program is the new game's alone: a page and the beginnings of the paths of
//! the pictures it takes, out of whichever groups list them. **A cut follows who is met together**,
//! a figure and his long shadow, or one thing that only some days bring, never a day's files. A
//! picture keeps its name, its pixels and how it is laid; only the page it lies on is another.

use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::io::ErrorKind;
use std::path::Path;

use serde_json::Value;

use crate::membership::Group;

/// Where the cuts stand under the tree that is baked.
const CUTS: &str = "tools/bake-without-godot/cuts.json";

/// `groups` with the cuts of `root` made. A tree without the file is baked as the list says.
///
/// # Errors
/// Says what in the file is wrong, or what of it the groups cannot give.
pub fn apply(
    root: &Path,
    mut groups: BTreeMap<String, Group>,
) -> Result<BTreeMap<String, Group>, String> {
    let file = root.join(CUTS);
    let text = match fs::read_to_string(&file) {
        Ok(text) => text,
        Err(e) if e.kind() == ErrorKind::NotFound => return Ok(groups),
        Err(e) => return Err(format!("cannot read {}: {e}", file.display())),
    };
    // They join the list's pages only when all are made, so that no page takes off another cut.
    let mut cuts = BTreeMap::new();
    for (page, beginnings) in read(&text)? {
        if groups.contains_key(&page) {
            return Err(format!("{CUTS}: {page} is the name of a page already"));
        }
        let cut = take(&page, &beginnings, &mut groups)?;
        cuts.insert(page, cut);
    }
    groups.extend(cuts);
    let emptied = groups
        .iter()
        .find(|(_, group)| group.members.is_empty() && !group.drawn);
    match emptied {
        Some((name, _)) => Err(format!("{CUTS}: nothing is left on the page {name}")),
        None => Ok(groups),
    }
}

/// Each page the file names with the beginnings of its paths.
fn read(text: &str) -> Result<BTreeMap<String, Vec<String>>, String> {
    let data: Value =
        serde_json::from_str(text).map_err(|e| format!("{CUTS}: not valid JSON: {e}"))?;
    if data.get("version").and_then(Value::as_i64) != Some(1) {
        return Err(format!("{CUTS}: not a version 1 file of cuts"));
    }
    let pages = data
        .get("pages")
        .and_then(Value::as_object)
        .ok_or_else(|| format!("{CUTS}: names no pages"))?;
    pages
        .iter()
        .map(|(page, beginnings)| {
            let beginnings: Option<Vec<String>> = beginnings.as_array().and_then(|list| {
                list.iter()
                    .map(|one| one.as_str().map(str::to_owned))
                    .collect()
            });
            match beginnings {
                Some(beginnings) if !beginnings.is_empty() => Ok((page.clone(), beginnings)),
                _ => Err(format!("{CUTS}: {page} is no list of beginnings of paths")),
            }
        })
        .collect()
}

/// The page `page`, its pictures taken off the groups that list them.
fn take(
    page: &str,
    beginnings: &[String],
    groups: &mut BTreeMap<String, Group>,
) -> Result<Group, String> {
    let mut members = BTreeSet::new();
    let mut whole = BTreeSet::new();
    let mut extrude = None;
    for beginning in beginnings {
        let mut found = false;
        for (name, group) in groups.iter_mut() {
            let (taken, left): (Vec<String>, Vec<String>) = std::mem::take(&mut group.members)
                .into_iter()
                .partition(|member| member.starts_with(beginning.as_str()));
            group.members = left;
            if taken.is_empty() {
                continue;
            }
            if group.by_number {
                return Err(format!(
                    "{CUTS}: {page} takes from {name}, which is by number"
                ));
            }
            if extrude.is_some_and(|before| before != group.extrude) {
                return Err(format!(
                    "{CUTS}: {page} takes from pages of two kinds of padding"
                ));
            }
            extrude = Some(group.extrude);
            found = true;
            for member in taken {
                if group.whole.remove(&member) {
                    whole.insert(member.clone());
                }
                members.insert(member);
            }
        }
        if !found {
            return Err(format!(
                "{CUTS}: {page} names {beginning}, and no picture is left that begins so"
            ));
        }
    }
    Ok(Group {
        extrude: extrude.unwrap_or_default(),
        drawn: false,
        by_number: false,
        members: members.into_iter().collect(),
        whole,
    })
}
