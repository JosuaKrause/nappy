//! What the old game kept in this browser. It is read and never written.

/// The browser's database the old engine keeps its files in, named after the folder it mounts there.
pub(crate) const DATABASE: &str = "/userfs";
/// The old engine's `user://` in it: the folder of the project `Nappy` among the engine's files of every project.
const USER_FOLDER: &str = "/userfs/godot/app_userdata/Nappy";

/// The key of a file of the old game's in [`DATABASE`].
pub(crate) fn path_of(name: &str) -> String {
    format!("{USER_FOLDER}/{name}")
}

/// **The old game's files**, by the names it gave them (`save.json` for the release, `save-rc.json` for the candidate,
/// `src/autoload/game_save.gd`). Reading one takes the browser a moment, so it
/// is asked for in one picture and is there in a later one.
#[derive(Clone, Debug, Default)]
pub struct OldFiles {
    asked: Vec<String>,
    came: Vec<(String, Option<String>)>,
}

impl OldFiles {
    pub fn ask(&mut self, name: &str) {
        self.asked.push(name.to_owned());
    }

    /// The files that came since the last call, `None` for one that is not there or cannot be read. Whether the text is a
    /// save is the save's own part to say.
    pub fn take(&mut self) -> Vec<(String, Option<String>)> {
        std::mem::take(&mut self.came)
    }

    /// The browser's side: what has been asked for since the last call, for whoever reads the old game's files.
    pub fn take_asked(&mut self) -> Vec<String> {
        std::mem::take(&mut self.asked)
    }

    /// The browser's side: what became of one file that was asked for. What it hands back may be cut short or not text at
    /// all.
    pub fn came(&mut self, name: String, bytes: Option<Vec<u8>>) {
        let text = bytes.and_then(|bytes| String::from_utf8(bytes).ok());
        self.came.push((name, text.filter(|text| !text.is_empty())));
    }
}

#[cfg(test)]
mod tests;
