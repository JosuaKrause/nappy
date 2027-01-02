//! **No page is much larger than the others**: one whose file is over the limit is laid on several, so that nobody waits
//! for one page alone (inbox #3107).
//!
//! `cuts.json` beside this program names the limit, in bytes of the PNG the bake writes, which the page's own file comes
//! to about two thirds of. **What belongs together stays together**: a folder is one thing, a figure with every pose and
//! its long shadow, and is never taken apart, however heavy. A folder `cuts.json` names among the `kits` holds many
//! things, and the file says how many words of a picture's name are its thing's, the number that counts the pictures of
//! a motion never among them. The things go on the pages in the order of their names, so that what is alike is on one,
//! and a page takes the next as long as the limit holds.

use std::collections::BTreeMap;

use crate::membership::Group;

/// Where the long shadows lie, each file's name beginning with its figure's.
const SHADOWS: &str = "/long-shadows/";

/// What `cuts.json` says of it.
#[derive(Debug, Default)]
pub struct Limit {
    /// The most a page's PNG may weigh, in bytes.
    pub bytes: usize,
    /// The folders that hold many things, each with how many words of a picture's name its thing goes by.
    pub kits: BTreeMap<String, usize>,
}

/// `groups` with every page over the limit laid on several. The first keeps the page's name, and the next are
/// `<name>-2`, `<name>-3`. `weigh` says what the PNG of a page comes to. `stays` names the pages that are never split:
/// something is put together from several of their pictures.
///
/// # Errors
/// What `weigh` cannot bake, or a page's name that would be taken for one of several.
pub fn split(
    groups: BTreeMap<String, Group>,
    limit: &Limit,
    stays: &[&str],
    weigh: impl Fn(&str, &Group) -> Result<usize, String>,
) -> Result<BTreeMap<String, Group>, String> {
    let mut pages = BTreeMap::new();
    for (name, group) in groups {
        // The game reads a sheet's page off its name (`page_of()`, `game/crates/the-game/src/made.rs`).
        if name.contains('-') {
            return Err(format!("{name}: a page's name has no '-' in it"));
        }
        let is_whole = group.by_number
            || stays.contains(&name.as_str())
            || weigh(&name, &group)? <= limit.bytes;
        let parts = if is_whole {
            vec![group]
        } else {
            parts_of(&name, &group, limit, &weigh)?
        };
        for (at, part) in parts.into_iter().enumerate() {
            let page = if at == 0 {
                name.clone()
            } else {
                format!("{name}-{}", at + 1)
            };
            pages.insert(page, part);
        }
    }
    Ok(pages)
}

fn parts_of(
    name: &str,
    group: &Group,
    limit: &Limit,
    weigh: &impl Fn(&str, &Group) -> Result<usize, String>,
) -> Result<Vec<Group>, String> {
    let mut parts: Vec<Group> = Vec::new();
    let mut last: Vec<&str> = Vec::new();
    for thing in things_of(group, &limit.kits) {
        let with_it = [last.as_slice(), &thing].concat();
        let is_first = parts.is_empty();
        if last.is_empty() || weigh(name, &part_of(group, &with_it, is_first))? <= limit.bytes {
            last = with_it;
        } else {
            parts.push(part_of(group, &last, is_first));
            last = thing;
        }
    }
    let is_first = parts.is_empty();
    parts.push(part_of(group, &last, is_first));
    Ok(parts)
}

/// The things on a page, in the order of their names.
fn things_of<'a>(group: &'a Group, kits: &BTreeMap<String, usize>) -> Vec<Vec<&'a str>> {
    let owners = owners_of(&group.members);
    let mut things: BTreeMap<String, Vec<&str>> = BTreeMap::new();
    for member in &group.members {
        let thing = thing_of(member, &owners, kits);
        things.entry(thing).or_default().push(member);
    }
    things.into_values().collect()
}

/// The folder each long shadow on a page belongs to, by the word its name begins with: the folder of that name, or the one
/// whose pictures' names begin so too. A shadow whose thing is on another page has none.
fn owners_of(members: &[String]) -> BTreeMap<&str, &str> {
    let mut owners = BTreeMap::new();
    let of_things = members.iter().filter(|it| !it.contains(SHADOWS));
    for (folder, file) in of_things.map(|it| parted(it)) {
        let named = folder.trim_end_matches('/').rsplit('/').next();
        for word in named.into_iter().chain(file.split('_').next()) {
            owners.entry(word).or_insert(folder);
        }
    }
    owners
}

/// What the picture at `member` belongs to.
fn thing_of(member: &str, owners: &BTreeMap<&str, &str>, kits: &BTreeMap<String, usize>) -> String {
    let (folder, file) = parted(member);
    if folder.ends_with(SHADOWS) {
        let whose = file.split('_').next().and_then(|word| owners.get(word));
        if let Some(whose) = whose {
            return (*whose).to_owned();
        }
    }
    let Some(words) = kits.get(folder) else {
        return folder.to_owned();
    };
    let is_word = |word: &&str| !word.starts_with(|first: char| first.is_ascii_digit());
    let named: Vec<&str> = file.split('_').take_while(is_word).take(*words).collect();
    format!("{folder}{}", named.join("_"))
}

/// The folder of a path with the stroke after it, and the file's name without its ending.
fn parted(member: &str) -> (&str, &str) {
    let (folder, file) = member.split_at(member.rfind('/').map_or(0, |at| at + 1));
    (folder, file.split_once('.').map_or(file, |(stem, _)| stem))
}

/// A page of these pictures of `group`, the first of its pages with what is drawn on it by the bake.
fn part_of(group: &Group, members: &[&str], is_first: bool) -> Group {
    let mut members: Vec<String> = members.iter().map(|it| (*it).to_owned()).collect();
    members.sort();
    let is_on_it = |whole: &&String| members.binary_search(whole).is_ok();
    Group {
        extrude: group.extrude,
        drawn: group.drawn && is_first,
        by_number: false,
        whole: group.whole.iter().filter(is_on_it).cloned().collect(),
        members,
    }
}

#[cfg(test)]
mod tests;
