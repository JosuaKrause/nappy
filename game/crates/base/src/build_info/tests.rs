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
