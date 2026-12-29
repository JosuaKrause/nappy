//! What the old game kept in this browser. It is read and never written.

/// The browser's database the old engine keeps its files in, named after the folder it mounts there.
pub(crate) const DATABASE: &str = "/userfs";
/// The old engine's `user://` in it: the folder of the project `Nappy` among the engine's files of every project.
const USER_FOLDER: &str = "/userfs/godot/app_userdata/Nappy";

/// The key of a file of the old game's in [`DATABASE`].
pub(crate) fn path_of(name: &str) -> String {
    format!("{USER_FOLDER}/{name}")
}

/// What became of a file of the old game's that was asked for.
#[derive(Clone, Debug, PartialEq)]
pub enum OldFile {
    /// Its text. Whether that is a save is the save's own part to say.
    There(String),
    /// The old game has left no such file in this browser.
    NotThere,
    /// Nobody knows whether there is one, for this reason: the browser hands over no database, or not in the shape the old
    /// game gave it, or what the file holds is no text.
    DidNotCome(String),
}

/// **The old game's files**, by the names it gave them (`save.json` for the release, `save-rc.json` for the candidate,
/// `src/autoload/game_save.gd`). Reading one takes the browser a moment, so it
/// is asked for in one picture and is there in a later one.
#[derive(Clone, Debug, Default)]
pub struct OldFiles {
    asked: Vec<String>,
    came: Vec<(String, OldFile)>,
}

impl OldFiles {
    pub fn ask(&mut self, name: &str) {
        self.asked.push(name.to_owned());
    }

    /// What became of the files asked for, since the last call.
    pub fn take(&mut self) -> Vec<(String, OldFile)> {
        std::mem::take(&mut self.came)
    }

    /// The browser's side: what has been asked for since the last call, for whoever reads the old game's files.
    pub fn take_asked(&mut self) -> Vec<String> {
        std::mem::take(&mut self.asked)
    }

    /// The browser's side: what became of one file that was asked for, its bytes or `None` for no such file, or why
    /// neither can be said. The bytes may be cut short or no text at all.
    pub fn came(&mut self, name: String, bytes: Result<Option<Vec<u8>>, String>) {
        let file = match bytes.map(|bytes| bytes.map(String::from_utf8)) {
            Ok(Some(Ok(text))) => OldFile::There(text),
            Ok(Some(Err(_))) => OldFile::DidNotCome("what it holds is no text".to_owned()),
            Ok(None) => OldFile::NotThere,
            Err(why) => OldFile::DidNotCome(why),
        };
        self.came.push((name, file));
    }
}

#[cfg(test)]
mod tests;
