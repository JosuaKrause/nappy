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
use crate::page_limit::Limit;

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
    let Some(data) = file_of(root)? else {
        return Ok(groups);
    };
    // They join the list's pages only when all are made, so that no page takes off another cut.
    let mut cuts = BTreeMap::new();
    for (page, beginnings) in read(&data)? {
        if groups.contains_key(&page) {
            return Err(format!("{CUTS}: {page} is the name of a page already"));
        }
        let cut = take(&page, &beginnings, &mut groups)?;
        cuts.insert(page, cut);
    }
    groups.extend(cuts);
    // A page whose pictures all lie on others is no page of the new game's.
    groups.retain(|_, group| !group.members.is_empty() || group.drawn);
    Ok(groups)
}

/// The limit of a page's file in `root` (`page_limit.rs`), `None` for a tree that names none.
///
/// # Errors
/// Says what in the file is wrong.
pub fn limit(root: &Path) -> Result<Option<Limit>, String> {
    let Some(data) = file_of(root)? else {
        return Ok(None);
    };
    let Some(said) = data.get("limit") else {
        return Ok(None);
    };
    let bytes = said.get("bytes").and_then(Value::as_u64);
    let bytes = bytes.and_then(|bytes| usize::try_from(bytes).ok());
    let bytes = bytes.ok_or_else(|| format!("{CUTS}: the limit says no number of bytes"))?;
    let kits = said.get("kits").and_then(Value::as_object);
    let kits = kits.and_then(|kits| {
        let words = |words: &Value| usize::try_from(words.as_u64()?).ok().filter(|it| *it > 0);
        let kit = |(folder, said): (&String, &Value)| Some((folder.clone(), words(said)?));
        kits.iter().map(kit).collect::<Option<_>>()
    });
    let kits = kits.ok_or_else(|| {
        format!("{CUTS}: the limit's kits are no folders with a number of words each")
    })?;
    Ok(Some(Limit { bytes, kits }))
}

/// What the file says, `None` in a tree without it.
fn file_of(root: &Path) -> Result<Option<Value>, String> {
    let file = root.join(CUTS);
    let text = match fs::read_to_string(&file) {
        Ok(text) => text,
        Err(e) if e.kind() == ErrorKind::NotFound => return Ok(None),
        Err(e) => return Err(format!("cannot read {}: {e}", file.display())),
    };
    let data: Value =
        serde_json::from_str(&text).map_err(|e| format!("{CUTS}: not valid JSON: {e}"))?;
    if data.get("version").and_then(Value::as_i64) != Some(1) {
        return Err(format!("{CUTS}: not a version 1 file of cuts"));
    }
    Ok(Some(data))
}

fn beginnings(list: &Value) -> Option<Vec<String>> {
    let list = list.as_array()?.iter();
    list.map(|one| one.as_str().map(str::to_owned)).collect()
}

/// Each page the file names with the beginnings of its paths.
fn read(data: &Value) -> Result<BTreeMap<String, Vec<String>>, String> {
    let pages = data
        .get("pages")
        .and_then(Value::as_object)
        .ok_or_else(|| format!("{CUTS}: names no pages"))?;
    pages
        .iter()
        .map(|(page, list)| match beginnings(list) {
            Some(beginnings) if !beginnings.is_empty() => Ok((page.clone(), beginnings)),
            _ => Err(format!("{CUTS}: {page} is no list of beginnings of paths")),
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
