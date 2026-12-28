//! Replaces `src/build_info.gd`: which build of the game this is.

/// **Whether the new game has taken the old one's place.** Until it has, its page is one for trying out: it counts
/// nothing, keeps its run log without being asked, keeps everything under names of its own, which the released game
/// never reads, and leaves the old game's save alone. The switch sets it, once, here, among its other steps:
/// docs/todo/2026-12-25-sandy-bunny/the-new-game-takes-the-old-ones-place.md has them all.
pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = false;

/// The build, as three words written into the program when it is built. The game never asks a machine for them: the
/// build puts them in, and the shell hands the value to whoever shows or sends it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct BuildInfo {
    /// What `git describe --tags --always` says, `-dirty` behind it for changes not committed, or `unknown`.
    pub version: &'static str,
    /// The short commit, or `unknown`.
    pub commit: &'static str,
    /// Where it is published: [`BuildInfo::RELEASE`], [`BuildInfo::RELEASE_CANDIDATE`] or a name of its own.
    pub channel: &'static str,
}

impl BuildInfo {
    /// The channel of the page at the root address.
    pub const RELEASE: &'static str = "release";
    /// The channel of the page at `/rc/`, which keeps a save of its own and sends no visit counts.
    pub const RELEASE_CANDIDATE: &'static str = "rc";

    pub fn is_the_release_candidate(&self) -> bool {
        self.channel == Self::RELEASE_CANDIDATE
    }

    /// The line the title screen and the run log show: `v0.29.3 (a7972ae)`.
    pub fn text(&self) -> String {
        format!("{} ({})", self.version, self.commit)
    }
}

#[cfg(test)]
mod tests;
