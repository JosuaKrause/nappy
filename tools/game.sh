#!/usr/bin/env bash
# The one command of the new game in Rust, the folder game/. It brings its own tools: Rust with
# clippy, rustfmt and the browser's target, in the one version named below, is installed on first use
# into a folder outside the repository that every checkout of this machine shares.
#
#   tools/game.sh check            # what has to hold before a part is handed in
#   tools/game.sh check walkers    # the same for one crate
#   tools/game.sh test walkers     # its tests alone
#
# **Everything downloaded is pinned.** The installer (rustup-init) is held to a checksum per machine,
# and Rust's own list of the version's files to another; that list names a checksum for every file, which
# the installer holds each download to. rustup is used to install and never afterwards: the programs
# are started from their folder, so no profile, PATH or other Rust of the machine takes part.
#
# **Two that start at once install once.** The kernel's own lock on a file (flock, asked through
# Python, since a Mac has no `flock` program) keeps the second waiting, and is given back when its
# holder ends, however it ends. `mkdir` is not a lock here: the one of uutils (Ubuntu's since 25.10)
# looks first and makes the folder then, and lets two through. The installation is made under
# another name and renamed when it is whole, so half of one is never taken for one.
#
# Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

RUST=1.101.0
RUST_LIST_SHA256=b750ac42a1da37e4f7cb272b27926dccfd7832a5c502ec5706a4bb9c6e1f441f
RUSTUP=1.29.4
RUSTUP_SHA256_X86_64_UNKNOWN_LINUX_GNU=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13
RUSTUP_SHA256_AARCH64_APPLE_DARWIN=217d1f3386b158fa54c14e234bf59b060abfb955d511e2603e94ace0467796f8
RUSTUP_SHA256_X86_64_APPLE_DARWIN=f97e49b1b02ec47930267463c8f1167971e1cef8b664ef98eabb891cdd420d40
DOWNLOADS=https://static.rust-lang.org

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/tools/lib_platform.sh"

usage() {
    cat <<'USAGE'
usage: tools/game.sh [--help|-h] check [CRATE] | test CRATE [NAME] | page

The new game in Rust (game/), checked, tested and built with the one pinned Rust.

  check              The format, what each crate may name and use (tools/lib_game_crates.py), clippy
                     with every warning an error, and all tests. Goes on after a failure and ends
                     with what failed.
  check CRATE        The same for one crate, a folder under game/crates/.
  test CRATE [NAME]  The tests of one crate, or those of them whose name has NAME in it.
  page               The build for the browser. There is no page yet: it says so and fails.

The first use installs Rust into NAPPY_RUST_TOOLS (default: nappy-rust in XDG_CACHE_HOME, else in
~/.cache), on Linux x86_64 and on a Mac. What is built goes to game/target. CARGO_BUILD_JOBS
bounds how many compilers run side by side.

  tools/game.sh check
  tools/game.sh test walkers
USAGE
}

refuse() {
    echo "tools/game.sh: $1" >&2
    echo >&2
    usage >&2
    exit 2
}

crate=""
name=""
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    check)
        [[ $# -le 2 ]] || refuse "check takes one crate at most"
        [[ $# -eq 1 || -n "$2" ]] || refuse "check: the crate's name is empty"
        crate="${2:-}" ;;
    test)
        [[ $# -ge 2 && -n "$2" ]] || refuse "test needs a crate (check runs all tests)"
        [[ $# -le 3 ]] || refuse "test takes a crate and one name at most"
        crate="$2"
        name="${3:-}"
        [[ "$name" != -* ]] || refuse "unknown flag: $name" ;;
    page)
        [[ $# -eq 1 ]] || refuse "page takes nothing" ;;
    "") refuse "nothing to do" ;;
    *) refuse "unknown argument: $1" ;;
esac
case "$crate" in
    -*) refuse "unknown flag: $crate" ;;
    */*|.*) refuse "no crate is named $crate" ;;
esac
[[ -z "$crate" || -f "$root/game/crates/$crate/Cargo.toml" ]] || refuse "no crate is named $crate; they are the folders under game/crates/"

if [[ "$1" == page ]]; then
    echo "tools/game.sh: there is no page of the new game yet" >&2
    exit 1
fi

tools="${NAPPY_RUST_TOOLS:-${XDG_CACHE_HOME:-$HOME/.cache}/nappy-rust}"
installed="$tools/rust-$RUST"

# This machine's name in Rust's own words, or a refusal.
host_triple() {
    case "$(platform_name) $(uname -m)" in
        "darwin arm64")  echo aarch64-apple-darwin ;;
        "darwin x86_64") echo x86_64-apple-darwin ;;
        "linux x86_64")
            [[ "$(uname -s)" == Linux ]] && { echo x86_64-unknown-linux-gnu; return 0; }
            return 1 ;;
        *) return 1 ;;
    esac
}

# Downloads $1 to $2 and holds it to the checksum $3.
fetch() {
    local got
    curl --fail --silent --show-error --location --retry 3 -o "$2" "$1" || return 1
    got="$(shasum -a 256 "$2" | awk '{print $1}')"
    [[ "$got" == "$3" ]] && return 0
    echo "tools/game.sh: $1 is not what it should be: its SHA-256 is $got, and $3 was expected" >&2
    return 1
}

install_rust() {
    local host="$1" pin new="$tools/unfinished"
    pin="RUSTUP_SHA256_$(printf '%s' "$host" | tr 'a-z-' 'A-Z_')"
    source "$root/tools/lib_disk_headroom.sh"
    headroom_preflight tools/game.sh "$tools" "" rust-toolchain || return 1
    echo "tools/game.sh: installing Rust $RUST into $installed (once for this machine)" >&2
    # What an interrupted installation left; nobody else is at it, since the lock is held.
    rm -rf "$new"
    mkdir -p "$new/cargo" "$new/rustup" || return 1
    fetch "$DOWNLOADS/dist/channel-rust-$RUST.toml" "$new/list.toml" "$RUST_LIST_SHA256" || return 1
    fetch "$DOWNLOADS/rustup/archive/$RUSTUP/$host/rustup-init" "$new/rustup-init" "${!pin}" || return 1
    chmod +x "$new/rustup-init"
    env -u RUSTUP_TOOLCHAIN RUSTUP_HOME="$new/rustup" CARGO_HOME="$new/cargo" RUSTUP_INIT_SKIP_PATH_CHECK=yes \
        "$new/rustup-init" -y --quiet --no-modify-path --profile minimal --default-host "$host" \
        --default-toolchain "$RUST" --component clippy,rustfmt --target wasm32-unknown-unknown >&2 || return 1
    mv "$new/rustup/toolchains/$RUST-$host" "$new/rust" || return 1
    "$new/rust/bin/cargo" --version >/dev/null || return 1
    rm -rf "$new/rustup" "$new/cargo" "$new/rustup-init"
    mv "$new" "$installed"
}

if [[ ! -d "$installed" ]]; then
    host="$(host_triple)" || {
        echo "tools/game.sh: Rust is pinned for Linux x86_64 and for a Mac, and this is $(uname -sm)" >&2
        exit 1
    }
    mkdir -p "$tools" || exit 1
    exec 9>"$tools/lock"
    python3 -c 'import fcntl; fcntl.flock(9, fcntl.LOCK_EX)' || exit 1
    # Looked at again: whoever held the lock may have installed it.
    if [[ ! -d "$installed" ]]; then
        install_rust "$host" 9>&- || { echo "tools/game.sh: Rust $RUST could not be installed" >&2; exit 1; }
    fi
    exec 9>&-
fi

export PATH="$installed/rust/bin:$PATH" CARGO_HOME="$tools/cargo"
unset RUSTC RUSTC_WRAPPER RUSTC_WORKSPACE_WRAPPER RUSTFLAGS CARGO_ENCODED_RUSTFLAGS RUSTUP_TOOLCHAIN
cd "$root/game" || exit 1

# `rust` and not `cargo`: a function of that name would call itself.
rust() { "$installed/rust/bin/cargo" "$@"; }

if [[ "$1" == test ]]; then
    rust test --locked --package "$crate" ${name:+"$name"}
    exit
fi

failed=""
step() {
    local what="$1"
    shift
    echo "== $what"
    "$@" || failed="$failed${failed:+, }$what"
}
if [[ -n "$crate" ]]; then
    crates=(--package "$crate")
    formatted=(--package "$crate")
else
    crates=(--workspace)
    formatted=(--all)
fi
step "the format" rust fmt "${formatted[@]}" --check
step "what each crate may name and use" uv run --project "$root" python "$root/tools/lib_game_crates.py" ${crate:+"$crate"}
step "clippy" rust clippy --quiet --locked --no-deps --all-targets "${crates[@]}" -- --deny warnings
# A crate with no test says so in six lines, twice; those are left out.
tests() {
    rust test --quiet --locked "$@" 2>&1 \
        | sed -e '/^$/d' -e '/^running 0 tests$/d' -e '/^test result: ok\. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered/d'
}
step "the tests" tests "${crates[@]}"
echo
if [[ -n "$failed" ]]; then
    echo "FAILED: $failed" >&2
    exit 1
fi
echo "OK"
