use super::*;

#[test]
fn a_file_is_asked_for_once_and_told_once() {
    let mut files = OldFiles::default();
    files.ask("save.json");
    assert_eq!(files.take_asked(), ["save.json"]);
    assert!(files.take_asked().is_empty());
    files.came("save.json".to_owned(), Ok(Some(b"{}".to_vec())));
    assert_eq!(
        files.take(),
        [("save.json".to_owned(), OldFile::There("{}".to_owned()))]
    );
    assert!(files.take().is_empty());
}

/// A browser that does not say whether there is a file is another thing than one that has none.
#[test]
fn what_became_of_a_file_is_told_apart() {
    let mut files = OldFiles::default();
    let no_text = "what it holds is no text";
    for (bytes, came_to) in [
        (Ok(None), OldFile::NotThere),
        (Ok(Some(Vec::new())), OldFile::There(String::new())),
        (
            Ok(Some(vec![0x7b, 0xff, 0xfe])),
            OldFile::DidNotCome(no_text.to_owned()),
        ),
        (
            Err("refused".to_owned()),
            OldFile::DidNotCome("refused".to_owned()),
        ),
    ] {
        files.came("save.json".to_owned(), bytes);
        assert_eq!(files.take(), [("save.json".to_owned(), came_to)]);
    }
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
