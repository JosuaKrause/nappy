//! Carries over `tests/test_build_info.gd`: which channel names the release candidate, the one the page's save and
//! visit counts both rest on.

use super::*;

fn built(channel: &'static str) -> BuildInfo {
    BuildInfo {
        version: "v0.31.0-rc.1",
        commit: "abcdef0",
        channel,
    }
}

#[test]
fn the_channel_of_the_build_at_rc_is_the_candidate() {
    assert!(built("rc").is_the_release_candidate());
}

/// A release, a placeholder, another spelling and a version that says `rc` are none of them the candidate.
#[test]
fn nothing_else_a_build_can_carry_names_the_candidate() {
    for channel in ["release", "", "unknown", "RC", "main", "v0.31.0-rc.1"] {
        assert!(!built(channel).is_the_release_candidate(), "{channel}");
    }
}

#[test]
fn the_words_handed_in_stand_in_the_build() {
    let build = BuildInfo::handed_in(Some("v0.31.0"), Some("abcdef0"), Some("release"));
    assert_eq!(build, built_as("v0.31.0", "abcdef0", "release"));
    assert_eq!(build.text(), "v0.31.0 (abcdef0)");
    let build = BuildInfo::handed_in(None, None, Some("rc"));
    assert_eq!(build, built_as("unknown", "unknown", "rc"));
}

#[test]
fn a_whole_commit_is_cut_to_its_short_form() {
    const WHOLE: &str = "0123456789abcdef0123456789abcdef01234567";
    let build = BuildInfo::handed_in(Some(WHOLE), Some(WHOLE), None);
    assert_eq!(build.text(), "0123456 (0123456)");
}

/// A version of forty letters that are no commit, and a commit's digits one more or one less, are words as any other.
#[test]
fn only_forty_hex_digits_are_taken_for_a_commit() {
    for word in [
        "v0.31.0-4-gabcdef0",
        "0123456789abcdef0123456789abcdef0123456",
        "0123456789abcdef0123456789abcdef012345678",
        "0123456789abcdef0123456789abcdef0123456g",
    ] {
        let build = BuildInfo::handed_in(Some(word), None, None);
        assert_eq!(build.version, word);
    }
}

/// A build that names no channel is one for trying out: published nowhere, and no candidate.
#[test]
fn a_build_that_names_no_channel_is_published_nowhere() {
    let build = BuildInfo::handed_in(None, None, None);
    assert_eq!(build.channel, "next");
    assert!(!build.is_published() && !build.is_the_release_candidate());
}

#[test]
fn the_release_and_its_candidate_are_the_published_builds() {
    assert!(built("release").is_published());
    assert!(built("rc").is_published());
    for channel in ["next", "", "unknown", "RC", "Release"] {
        assert!(!built(channel).is_published(), "{channel}");
    }
}

/// The root asks in a `const`, where this panic fails the build.
#[test]
fn a_channel_of_another_name_is_refused() {
    for channel in ["", "next", "RC", "Release", "rc ", "main"] {
        let asked = std::panic::catch_unwind(|| BuildInfo::handed_in(None, None, Some(channel)));
        assert!(asked.is_err(), "{channel:?}");
    }
}

fn built_as(version: &'static str, commit: &'static str, channel: &'static str) -> BuildInfo {
    BuildInfo {
        version,
        commit,
        channel,
    }
}
