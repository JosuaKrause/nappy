use super::*;

#[test]
fn a_file_is_asked_for_once_and_told_once() {
    let mut files = OldFiles::default();
    files.ask("save.json");
    assert_eq!(files.take_asked(), ["save.json"]);
    assert!(files.take_asked().is_empty());
    files.came("save.json".to_owned(), Some(b"{}".to_vec()));
    assert_eq!(
        files.take(),
        [("save.json".to_owned(), Some("{}".to_owned()))]
    );
    assert!(files.take().is_empty());
}

#[test]
fn a_file_that_is_away_empty_or_no_text_is_none() {
    let mut files = OldFiles::default();
    for bytes in [None, Some(Vec::new()), Some(vec![0x7b, 0xff, 0xfe])] {
        files.came("save.json".to_owned(), bytes);
    }
    assert!(files.take().iter().all(|(_, text)| text.is_none()));
}

/// The key as the old game's own web page writes it (`game/recordings/shell/old-database.json`), written out as text
/// since it is the old game that holds it.
#[test]
fn a_save_of_the_old_game_lies_in_its_projects_folder() {
    assert_eq!(DATABASE, "/userfs");
    assert_eq!(
        path_of("save-rc.json"),
        "/userfs/godot/app_userdata/Nappy/save-rc.json"
    );
}
