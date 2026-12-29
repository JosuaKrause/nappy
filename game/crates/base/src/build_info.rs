//! Replaces `src/build_info.gd`: which build of the game this is.

/// **Whether the new game has taken the old one's place**, which it has. Unset, every page of it is one for trying out:
/// it counts nothing and keeps everything under names of its own, which the released game never reads, and a page the
/// site publishes does not compile (`the-game`, `may_be_built()`). `tools/page-files.py` reads it here too.
/// **Whether a page goes on with a run of the old game's is not this constant's to say but the channel's**
/// ([`BuildInfo::is_published()`]).
pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = true;

/// The channel of a build that names none: a page for trying out, neither the release nor its candidate.
const UNNAMED_CHANNEL: &str = "next";
/// What stands where the build handed no word in.
const UNKNOWN: &str = "unknown";

/// The build, as three words written into the program when it is built ([`BuildInfo::handed_in()`]). The game never
/// asks a machine for them: the build puts them in, and the root hands the value to whoever shows or sends it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct BuildInfo {
    /// What `git describe --tags --always` says, `-dirty` behind it for changes not committed, or `unknown`. A whole
    /// commit handed in here or as the commit is cut to its short form, which is the one a commit is shown in.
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

    /// The build from what was handed to the compiler, `None` for a word that was not. **A channel that is neither the
    /// release's nor the candidate's stops the build**, since a misspelt `rc` read as anything else would count the
    /// candidate's players and take the release's save: the root makes its one value of this in a `const`, so the
    /// panic is the compiler's.
    pub const fn handed_in(
        version: Option<&'static str>,
        commit: Option<&'static str>,
        channel: Option<&'static str>,
    ) -> Self {
        Self {
            version: match version {
                Some(version) => short(version),
                None => UNKNOWN,
            },
            commit: match commit {
                Some(commit) => short(commit),
                None => UNKNOWN,
            },
            // As bytes, since a `const` cannot compare texts.
            channel: match channel {
                None => UNNAMED_CHANNEL,
                Some(named) => match named.as_bytes() {
                    b"release" => Self::RELEASE,
                    b"rc" => Self::RELEASE_CANDIDATE,
                    _ => panic!("NAPPY_CHANNEL is `release`, `rc` or not set"),
                },
            },
        }
    }

    /// Whether the site publishes this build as the game, at the root or at `/rc/`, rather than one tried out. Only a
    /// published page goes on with a run the old game saved.
    pub fn is_published(&self) -> bool {
        self.is_the_release() || self.is_the_release_candidate()
    }

    pub fn is_the_release(&self) -> bool {
        self.channel == Self::RELEASE
    }

    pub fn is_the_release_candidate(&self) -> bool {
        self.channel == Self::RELEASE_CANDIDATE
    }

    /// The line the title screen and the run log show: `v0.29.3 (a7972ae)`.
    pub fn text(&self) -> String {
        format!("{} ({})", self.version, self.commit)
    }
}

/// A commit's forty hex digits cut to the first seven; any other word as it is. The deploy names a build of `main` by
/// its whole commit, which is too long to read off a screen.
const fn short(word: &'static str) -> &'static str {
    let digits = word.as_bytes();
    if digits.len() != 40 {
        return word;
    }
    let mut at = 0;
    while at < digits.len() {
        if !digits[at].is_ascii_hexdigit() {
            return word;
        }
        at += 1;
    }
    word.split_at(7).0
}

#[cfg(test)]
mod tests;
