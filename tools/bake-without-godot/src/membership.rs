//! `assets/atlases/membership.json`, the one list of what is on which page, read with the checks
//! `tools/bake_atlases.gd` makes, so that a mistake in it fails here too.

use std::collections::{BTreeMap, BTreeSet};

use serde_json::Value;

/// Every key a group may carry; a mistyped one would bake a group short of what a mode draws.
const KEYS: [&str; 8] = [
    "lifetime",
    "padding",
    "consumers",
    "members",
    "members_png",
    "members_svg",
    "drawn",
    "whole",
];
const BY_NUMBER: &str = "by_number";

/// One page's record, for one mode.
#[derive(Debug)]
pub struct Group {
    /// The empty border of a region is left clear, or repeats the picture's edge.
    pub extrude: bool,
    /// Whether the page starts with the drawn shadow disc.
    pub drawn: bool,
    pub by_number: bool,
    /// The pictures the mode reads, in name order.
    pub members: Vec<String>,
    /// The pictures laid with their whole canvas.
    pub whole: BTreeSet<String>,
}

/// The groups of the mode, by name in the order the pages are baked.
///
/// # Errors
/// Says what in the file is wrong.
pub fn read(text: &str, svg_mode: bool) -> Result<BTreeMap<String, Group>, String> {
    let data: Value = serde_json::from_str(text).map_err(|e| format!("not valid JSON: {e}"))?;
    if data.get("version").and_then(Value::as_i64) != Some(1) {
        return Err("not a version 1 membership file".to_owned());
    }
    let groups = data
        .get("groups")
        .and_then(Value::as_object)
        .filter(|groups| !groups.is_empty())
        .ok_or_else(|| "lists no groups".to_owned())?;
    let mode = if svg_mode { "svg" } else { "png" };
    let other_list = if svg_mode {
        "members_svg"
    } else {
        "members_png"
    };
    let mut read = BTreeMap::new();
    for (name, record) in groups {
        let record = record
            .as_object()
            .ok_or_else(|| format!("group {name} is no record"))?;
        if let Some(key) = record
            .keys()
            .find(|key| !KEYS.contains(&key.as_str()) && key.as_str() != BY_NUMBER)
        {
            return Err(format!("group {name} carries the unknown key '{key}'"));
        }
        let padding = record
            .get("padding")
            .and_then(Value::as_str)
            .unwrap_or("transparent");
        if padding != "transparent" && padding != "extrude" {
            return Err(format!("group {name} asks for unknown padding '{padding}'"));
        }
        let drawn = match record.get("drawn") {
            None => false,
            Some(value) if value.as_str() == Some("shadow_oval") => true,
            Some(value) => {
                return Err(format!(
                    "group {name} asks for the unknown drawn picture '{value}'"
                ));
            }
        };
        if drawn && (record.contains_key("members_png") || record.contains_key("members_svg")) {
            return Err(format!(
                "group {name} is drawn and lists members of one mode: list them as members"
            ));
        }
        let mut members = Vec::new();
        if !drawn || record.contains_key("members") {
            let mut seen = BTreeSet::new();
            for list in ["members", other_list] {
                for member in strings(name, list, record.get(list))? {
                    if !seen.insert(member.clone()) {
                        return Err(format!(
                            "group {name} lists {member} twice in the {mode} bake"
                        ));
                    }
                }
            }
            if seen.is_empty() {
                return Err(format!("group {name} has no members in the {mode} bake"));
            }
            members = seen.into_iter().collect();
        }
        let whole: BTreeSet<String> = strings(name, "whole", record.get("whole"))?
            .into_iter()
            .collect();
        if let Some(member) = whole.iter().find(|m| members.binary_search(m).is_err()) {
            return Err(format!(
                "group {name} keeps {member} whole and does not list it as a member"
            ));
        }
        read.insert(
            name.clone(),
            Group {
                extrude: padding == "extrude",
                drawn,
                by_number: record.get(BY_NUMBER).and_then(Value::as_bool) == Some(true),
                members,
                whole,
            },
        );
    }
    Ok(read)
}

fn strings(group: &str, key: &str, value: Option<&Value>) -> Result<Vec<String>, String> {
    let Some(value) = value else {
        return Ok(Vec::new());
    };
    value
        .as_array()
        .and_then(|list| {
            list.iter()
                .map(|item| item.as_str().map(str::to_owned))
                .collect()
        })
        .ok_or_else(|| format!("group {group}: '{key}' is no list of paths"))
}

/// The name a picture is baked under: its path below `art/` without the extension.
#[must_use]
pub fn region_name(member: &str) -> String {
    let path = member.strip_prefix("art/").unwrap_or(member);
    match path.rsplit_once('.') {
        Some((stem, extension)) if !extension.contains('/') => stem.to_owned(),
        _ => path.to_owned(),
    }
}

/// The illustrated PNG that stands in for an authored SVG in the default bake, if it has a place.
#[must_use]
pub fn illustrated_path(member: &str) -> Option<String> {
    let rest = member.strip_prefix("art/")?.strip_suffix(".svg")?;
    Some(format!("art/illustrated/svg-transfer/{rest}.png"))
}
