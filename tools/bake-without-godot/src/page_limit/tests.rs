//! How a page over the limit is laid on several, on lists of made-up pictures that weigh ten bytes each.

use super::*;
use std::collections::BTreeSet;

const LIMIT: usize = 40;

/// A page of the pictures `names` tells, a folder with its files at a time: `men/old/ a_0 a_1`.
fn page(names: &[&str]) -> Group {
    let mut members = Vec::new();
    for line in names {
        let (folder, files) = line.split_once(' ').unwrap();
        members.extend(
            files
                .split(' ')
                .map(|file| format!("art/{folder}{file}.png")),
        );
    }
    members.sort();
    Group {
        extrude: false,
        drawn: false,
        by_number: false,
        whole: BTreeSet::new(),
        members,
    }
}

fn split_with(name: &str, group: Group, kits: &[(&str, usize)]) -> BTreeMap<String, Group> {
    let kits = kits
        .iter()
        .map(|(kit, words)| (format!("art/{kit}"), *words));
    let limit = Limit {
        bytes: LIMIT,
        kits: kits.collect(),
    };
    let groups = BTreeMap::from([(name.to_owned(), group)]);
    split(groups, &limit, &["whole"], |_, page| {
        Ok(page.members.len() * 10)
    })
    .unwrap()
}

/// Each page with its files' names.
fn laid(name: &str, group: Group, kits: &[(&str, usize)]) -> Vec<(String, String)> {
    let file = |member: &String| parted(member).1.to_owned();
    let pages = split_with(name, group, kits).into_iter();
    pages
        .map(|(name, page)| {
            (
                name,
                page.members.iter().map(file).collect::<Vec<_>>().join(" "),
            )
        })
        .collect()
}

fn told(pages: &[(String, String)]) -> Vec<(&str, &str)> {
    pages
        .iter()
        .map(|(name, files)| (name.as_str(), files.as_str()))
        .collect()
}

#[test]
fn a_page_within_the_limit_stays_as_it_is() {
    let pages = laid(
        "fronts",
        page(&["fronts/ door shop wall window"]),
        &[("fronts/", 1)],
    );
    assert_eq!(told(&pages), [("fronts", "door shop wall window")]);
}

/// The next thing goes on the page as long as it is within the limit, and what is alike lies side by side.
#[test]
fn a_kit_goes_on_as_many_pages_as_it_takes_in_the_order_of_its_things() {
    let fronts = page(&["fronts/ door_red door_blue shop_a shop_b shop_c wall window_a window_b"]);
    let pages = laid("fronts", fronts, &[("fronts/", 1)]);
    assert_eq!(
        told(&pages),
        [
            ("fronts", "door_blue door_red"),
            ("fronts-2", "shop_a shop_b shop_c wall"),
            ("fronts-3", "window_a window_b"),
        ]
    );
}

/// However heavy, and whatever the names of its poses begin with.
#[test]
fn a_figure_stays_whole_with_its_long_shadow() {
    let crowd = page(&[
        "men/cat/ sits",
        "men/guard/ jog_0 jog_1 jog_2 stand walk_0",
        "men/long-shadows/ cat_sits guard_jog_0 guard_stand",
    ]);
    let pages = split_with("men", crowd, &[("men/long-shadows/", 1)]);
    let members = |name: &str| pages[name].members.join(" ");
    assert_eq!(pages.len(), 2);
    assert_eq!(
        members("men"),
        "art/men/cat/sits.png art/men/long-shadows/cat_sits.png"
    );
    assert_eq!(pages["men-2"].members.len(), 7);
}

/// A van's shadow goes by the word its pictures' names begin with, since its folder has many vans.
#[test]
fn a_shadow_goes_with_the_folder_that_has_its_thing() {
    let vans = page(&[
        "men/vans/ repair_a repair_b repair_c repair_d",
        "men/long-shadows/ repair_a",
    ]);
    let pages = laid("van", vans, &[("men/long-shadows/", 1)]);
    assert_eq!(pages.len(), 1);
}

/// Shadows whose figures lie elsewhere are told apart by whose they are.
#[test]
fn a_page_of_shadows_alone_is_a_kit() {
    let shadows = page(&["men/long-shadows/ car_a car_b man_0 man_1 man_2"]);
    let pages = laid("shadows", shadows, &[("men/long-shadows/", 1)]);
    assert_eq!(
        told(&pages),
        [
            ("shadows", "car_a car_b"),
            ("shadows-2", "man_0 man_1 man_2")
        ]
    );
}

/// The pictures of one motion are one thing, though the kit's things go by more words than their names have.
#[test]
fn a_number_is_no_word_of_a_things_name() {
    let fire = page(&["fire/ door_0 door_1 door_2 window_a_0 window_a_1 window_b_0 window_b_1"]);
    let pages = laid("fire", fire, &[("fire/", 2)]);
    assert_eq!(
        told(&pages),
        [
            ("fire", "door_0 door_1 door_2"),
            ("fire-2", "window_a_0 window_a_1 window_b_0 window_b_1"),
        ]
    );
}

#[test]
fn a_page_by_number_and_one_that_is_put_together_stay_whole() {
    let many = || page(&["fire/ a b c d e f"]);
    let by_number = Group {
        by_number: true,
        ..many()
    };
    assert_eq!(laid("water", by_number, &[("fire/", 1)]).len(), 1);
    assert_eq!(laid("whole", many(), &[("fire/", 1)]).len(), 1);
    assert_eq!(laid("other", many(), &[("fire/", 1)]).len(), 2);
}

/// What is drawn on a page is drawn once, and a picture laid with its whole canvas stays so on its new page.
#[test]
fn a_part_of_a_page_is_laid_as_the_page_was() {
    let mut kit = page(&["kit/ a b c d e f"]);
    (kit.extrude, kit.drawn) = (true, true);
    kit.whole = ["art/kit/a.png", "art/kit/f.png"].map(str::to_owned).into();
    let pages = split_with("kit", kit, &[("kit/", 1)]);
    let whole = |name: &str| pages[name].whole.iter().cloned().collect::<Vec<_>>();
    assert_eq!(
        (whole("kit"), whole("kit-2")),
        (
            vec!["art/kit/a.png".to_owned()],
            vec!["art/kit/f.png".to_owned()]
        )
    );
    assert!(pages["kit"].extrude && pages["kit-2"].extrude);
    assert!(pages["kit"].drawn && !pages["kit-2"].drawn);
}

#[test]
fn a_name_that_would_be_read_as_one_of_several_is_refused() {
    let groups = BTreeMap::from([("ui-2".to_owned(), page(&["ui/ a"]))]);
    let refused = split(groups, &Limit::default(), &[], |_, _| Ok(0));
    assert!(refused.unwrap_err().contains("ui-2"));
}
