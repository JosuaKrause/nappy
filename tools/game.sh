#!/usr/bin/env bash
# The one command of the new game in Rust, the folder game/. It brings its own tools: Rust with
# clippy, rustfmt and the browser's target, in the one version named below, is installed on first use
# into a folder outside the repository that every checkout of this machine shares.
#
#   tools/game.sh check            # what has to hold before a part is handed in
#   tools/game.sh check walkers    # the same for one crate
#   tools/game.sh test crowd     # its tests alone
#   tools/game.sh steps --help   # two recorded walks compared, one played again
#   tools/game.sh scenes         # every staged scene played to its end, and which of them fail
#
# **What is unpacked is what was checked.** game/rust-toolchain.sha256 names every archive with its checksum;
# each is downloaded, held to it and unpacked here, and no installer fetches anything of its own. The
# folder's name carries the checksum of that list, so another list is another installation.
#
# **Two that start at once install once.** The kernel's own lock on a file (flock, asked through
# Python, since a Mac has no `flock` program) keeps the second waiting, and is given back when its
# last holder ends, however it ends; what the installation starts holds it too, and stops when this script
# is gone (`watched`). `mkdir` is not a lock here: the one of uutils (Ubuntu's since 25.10)
# looks first and makes the folder then, and lets two through. The installation is made under
# another name and renamed when it is whole, so half of one is never taken for one.
#
# **No setting of the machine takes part.** Cargo looks for a .cargo/config.toml in every folder above the one it
# is started in, and for its variables, and either can switch the lints off. So it is started in `/`,
# with none of those variables but the few named below.
#
# Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

RUST=1.101.0
DOWNLOADS=https://static.rust-lang.org/dist

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/tools/lib_platform.sh"

usage() {
    cat <<'USAGE'
usage: tools/game.sh [--help|-h] check [CRATE] | test CRATE [NAME] | steps COMMAND ... | scenes [NAME ...] |
                     costs FILE [--check] | placements [CITIES] | page [TRIAL]

The new game in Rust (game/), checked, tested and built with the one pinned Rust.

  check              The format, what each crate may name and use (tools/lib_game_crates.py), what only
                     tests name (tools/lib_game_members.py), clippy with every warning an error, for this machine and for
                     the browser, and all tests. Goes on after a failure and ends with what failed.
  check CRATE        The same for one crate, a folder under game/crates/.
  test CRATE [NAME]  The tests of one crate, or those of them whose name has NAME in it.
  steps COMMAND ...  Two recorded walks (game/recordings/steps) compared step by step, or one played again: the
                     program of the crate runner-and-comparer, which `steps --help` has say what it takes.
  scenes [NAME ...]  Every staged scene of scene-recipes/, or those named, played to its end without a screen. Names
                     those that fail and ends with 1 where one does: the program of the crate scene-recipes
                     (`scenes --help`).
  costs FILE         What each row of the events costs, as the game in Rust prices it, written to FILE; with
                     --check held to it. The program `cost-table` of the crate rigs, which has say what it takes;
                     tools/cost-table.sh runs it for docs/COSTS.md.
  placements [CITIES]
                     How many of each row each day places, over CITIES cities (default 18), by view and by kind of
                     ground, printed for tools/compare-placement-rows.py. Takes minutes.
  page               The game for the browser, into game/target/page/game: the root's own page
                     (game/crates/the-game/src/main.rs). It fails while there is none.
  serve ...          The page built where it is stale, served to this machine alone: play it (serve --help).
  shot OUT ...       One still of the new game from a headless Chrome (shot --help).
  burst FOLDER ...   Many of them, at exact steps of the game, for tools/clip.sh (burst --help).
  page TRIAL         One of the shell's try-out pages (game/crates/shell/src/bin/), into
                     game/target/page/TRIAL. Any web server shows the folder:
                     python3 -m http.server --directory game/target/page/one_box

The first use installs Rust into NAPPY_RUST_TOOLS (default: nappy-rust in XDG_CACHE_HOME, else in
~/.cache), on Linux x86_64 and on a Mac. What is built goes to game/target. CARGO_BUILD_JOBS
bounds how many compilers run side by side.

  tools/game.sh check
  tools/game.sh test crowd
  tools/game.sh placements > main.log
  tools/game.sh page one_box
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
    serve|shot|burst)
        # Their words and their help are tools/game_run.py's, which builds with `page` below.
        if ! command -v uv >/dev/null 2>&1; then
            # The help is had without uv, from the machine's own Python: a first start looks there.
            for word in "$@"; do
                case "$word" in --help|-h) exec python3 "$root/tools/game_run.py" "$@" ;; esac
            done
            cat >&2 <<NEEDS
tools/game.sh: $1 needs uv on the PATH. What a Mac needs for the new game:
  brew install uv
  brew install node                    (22 or later for pictures)
  xcode-select --install               Apple's command line tools, for their linker
  brew install --cask google-chrome    (for shot and burst alone)
NEEDS
            exit 127
        fi
        exec uv run --quiet --project "$root" python "$root/tools/game_run.py" "$@" ;;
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
    steps)
        [[ $# -ge 2 ]] || refuse "steps needs a command (tools/game.sh steps --help)" ;;
    scenes) ;; # Its own words are refused by the program, before it plays anything.
    costs)
        [[ $# -ge 2 ]] || refuse "costs needs a file (tools/cost-table.sh is the command for docs/COSTS.md)" ;;
    placements)
        [[ $# -le 2 ]] || refuse "placements takes a number of cities at most"
        cities="${2-18}"
        [[ "$cities" =~ ^[1-9][0-9]{0,3}$ ]] || refuse "placements: not a number of cities: $cities" ;;
    page)
        [[ $# -le 2 ]] || refuse "page takes one try-out page at most"
        trial="${2:-}"
        [[ $# -eq 1 || "$trial" =~ ^[a-z][a-z0-9_]*$ ]] || refuse "no try-out page is named '$trial'"
        [[ -z "$trial" || -f "$root/game/crates/shell/src/bin/$trial.rs" ]] ||
            refuse "no try-out page is named $trial; they are the files in game/crates/shell/src/bin/" ;;
    "") refuse "nothing to do" ;;
    *) refuse "unknown argument: $1" ;;
esac
case "$crate" in
    -*) refuse "unknown flag: $crate" ;;
    */*|.*) refuse "no crate is named $crate" ;;
esac
[[ -z "$crate" || -f "$root/game/crates/$crate/Cargo.toml" ]] || refuse "no crate is named $crate; they are the folders under game/crates/"

if [[ "$1" == page && -z "$trial" && ! -f "$root/game/crates/the-game/src/main.rs" ]]; then
    echo "tools/game.sh: there is no page of the new game yet: the root has no main.rs" >&2
    exit 1
fi

tools="${NAPPY_RUST_TOOLS:-${XDG_CACHE_HOME:-$HOME/.cache}/nappy-rust}"
case "$tools" in
    /*) ;;
    *) echo "tools/game.sh: NAPPY_RUST_TOOLS has to be a whole path, from / on: $tools" >&2; exit 2 ;;
esac
archives="$root/game/rust-toolchain.sha256"
sha256() { shasum -a 256 "$1" | awk '{print $1}'; }
pins="$(sha256 "$archives")"
installed="$tools/rust-$RUST-${pins:0:12}"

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

# Runs a command, and stops it when this script is gone, a kill that no trap sees included.
watched() {
    python3 -c 'import os, subprocess, sys, time
child = subprocess.Popen(sys.argv[2:], close_fds=False)
while child.poll() is None:
    if os.getppid() != int(sys.argv[1]):
        child.kill()
        child.wait()
        sys.exit(1)
    time.sleep(0.1)
sys.exit(child.returncode if child.returncode >= 0 else 1)' "$$" "$@"
}

install_rust() {
    local host="$1" new="$tools/unfinished" machine sum path got
    source "$root/tools/lib_disk_headroom.sh"
    headroom_preflight tools/game.sh "$tools" "" rust-toolchain || return 1
    echo "tools/game.sh: installing Rust $RUST into $installed (once for this machine)" >&2
    # What a killed installation left. Nothing of it runs any more: it would hold the lock.
    rm -rf "$new"
    mkdir -p "$new" || return 1
    while read -r machine sum path; do
        [[ "$machine" == "$host" || "$machine" == every ]] || continue
        watched curl --fail --silent --show-error --location --retry 3 -o "$new/archive" "$DOWNLOADS/$path" || return 1
        got="$(sha256 "$new/archive")"
        if [[ "$got" != "$sum" ]]; then
            echo "tools/game.sh: $path is not what it should be: its SHA-256 is $got, and $sum was expected" >&2
            return 1
        fi
        # An archive holds a folder of its name, and in it one for its component, whose content goes together.
        watched tar -xJf "$new/archive" --strip-components=2 -C "$new" || return 1
        rm "$new/archive"
    done < "$archives"
    for program in rustc cargo cargo-clippy cargo-fmt; do
        watched env PATH="$new/bin:$PATH" "$new/bin/$program" --version >/dev/null || return 1
    done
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
        install_rust "$host" || { echo "tools/game.sh: Rust $RUST could not be installed" >&2; exit 1; }
    fi
    exec 9>&-
fi

export PATH="$installed/bin:$PATH"
for variable in $(compgen -e); do
    case "$variable" in
        CARGO_BUILD_JOBS|CARGO_TERM_*|RUST_BACKTRACE) ;;
        CARGO*|RUST*|CLIPPY*|__CARGO*) unset "$variable" ;;
    esac
done
export CARGO_HOME="$tools/cargo"
for config in /.cargo/config /.cargo/config.toml "$CARGO_HOME/config" "$CARGO_HOME/config.toml"; do
    [[ ! -e "$config" ]] || { echo "tools/game.sh: $config would change what is checked; remove it" >&2; exit 1; }
done
# Where the files stand that `steps` is handed.
from="$PWD"
cd / || exit 1
manifest="$root/game/Cargo.toml"

# `rust` and not `cargo`: a function of that name would call itself.
rust() {
    local command="$1"
    shift
    "$installed/bin/cargo" "$command" --manifest-path "$manifest" "$@"
}

if [[ "$1" == test ]]; then
    exec "$installed/bin/cargo" test --manifest-path "$manifest" --locked --package "$crate" ${name:+"$name"}
fi

if [[ "$1" == steps ]]; then
    shift
    # Its own words are refused by the program, which holds the one list of them, before it opens a file.
    # What it plays is held to what the old game did, so it reckons with the angles of the machine, as that did.
    rust build --quiet --locked --release --package runner-and-comparer --features base/old-game-angles || exit 2
    cd "$from" || exit 2
    exec "$root/game/target/release/runner-and-comparer" "$@"
fi

if [[ "$1" == scenes ]]; then
    shift
    # The angles of the machine, as for `steps`: what a scene asks for was tried in the old game, which had those.
    rust build --quiet --locked --release --package scene-recipes --features base/old-game-angles || exit 2
    exec "$root/game/target/release/scene-recipes" "$@"
fi

if [[ "$1" == costs ]]; then
    shift
    # Its own words are refused by the program, which holds the one list of them, before it writes a file.
    rust build --quiet --locked --package rigs --bin cost-table || exit 2
    cd "$from" || exit 2
    exec "$root/game/target/debug/cost-table" "$@"
fi

# A measurement and no test of the game: it is left out of every run of the tests but this one, which builds it for speed.
if [[ "$1" == placements ]]; then
    PLACEMENT_CITIES="$cities" exec "$installed/bin/cargo" test --manifest-path "$manifest" --locked --release \
        --package the-game --lib placements::tests::what_each_day_places -- --exact --ignored --nocapture
fi

# The tool that makes a page of what the compiler wrote, installed as Rust is: held to its checksum, under another name
# until it is whole, once for this machine.
page_tools="$root/game/page-tools.sha256"
PAGE_TOOL_DOWNLOADS=https://github.com/wasm-bindgen/wasm-bindgen/releases/download

install_page_tool() {
    local host="$1" into="$2" new="$tools/unfinished-page-tool" machine sum path got
    echo "tools/game.sh: installing what makes the page into $into (once for this machine)" >&2
    rm -rf "$new"
    mkdir -p "$new" || return 1
    while read -r machine sum path; do
        [[ "$machine" == "$host" ]] || continue
        watched curl --fail --silent --show-error --location --retry 3 -o "$new/archive" "$PAGE_TOOL_DOWNLOADS/$path" || return 1
        got="$(sha256 "$new/archive")"
        if [[ "$got" != "$sum" ]]; then
            echo "tools/game.sh: $path is not what it should be: its SHA-256 is $got, and $sum was expected" >&2
            return 1
        fi
        watched tar -xzf "$new/archive" --strip-components=1 -C "$new" || return 1
        rm "$new/archive"
    done < "$page_tools"
    "$new/wasm-bindgen" --version >/dev/null || return 1
    mv "$new" "$into"
}

# What the root's page fetches (the root's `FILES`) and its sheets of pictures, baked anew without Godot and packed.
lay_the_files_beside_it() {
    local out="$1"
    "$root/tools/bake-atlases.sh" --without-godot >&2 || return 1
    mkdir -p "$out/assets/shaders" || return 1
    cp "$root/assets/shaders/harbor_noise.png" "$out/assets/shaders/" || return 1
    (cd "$root" && uv run --quiet python tools/page-files.py --into "$out")
}

make_the_page() {
    local host tool out what built
    host="$(host_triple)" || return 1
    tool="$(sha256 "$page_tools")"
    tool="$tools/wasm-bindgen-${tool:0:12}"
    if [[ ! -d "$tool" ]]; then
        exec 9>"$tools/lock"
        python3 -c 'import fcntl; fcntl.flock(9, fcntl.LOCK_EX)' || return 1
        [[ -d "$tool" ]] || install_page_tool "$host" "$tool" || return 1
        exec 9>&-
    fi
    built="$root/game/target/wasm32-unknown-unknown/release"
    if [[ -n "$trial" ]]; then
        what=(--package shell --bin "$trial")
        built="$built/$trial.wasm"
    else
        what=(--package the-game --bin the-game)
        built="$built/the-game.wasm"
    fi
    out="$root/game/target/page/${trial:-game}"
    # The names and what the machine code asks of a browser stay in for wasm-bindgen, which takes them out itself.
    rust build --locked --release --target wasm32-unknown-unknown --config 'profile.release.strip="debuginfo"' "${what[@]}" || return 1
    rm -rf "$out"
    mkdir -p "$out" || return 1
    "$tool/wasm-bindgen" --target web --no-typescript --remove-name-section --remove-producers-section --out-dir "$out" --out-name page "$built" || return 1
    cp "$root/game/crates/shell/page/index.html" "$out/" || return 1
    if [[ -z "$trial" ]]; then
        lay_the_files_beside_it "$out" || return 1
    fi
    echo "$out"
    (cd "$out" && find . -type f -exec wc -c {} + | sort -k2) | sed 's/^/  /'
}

if [[ "$1" == page ]]; then
    make_the_page || { echo "tools/game.sh: the page was not made" >&2; exit 1; }
    exit 0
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
step "what only tests name" uv run --project "$root" python "$root/tools/lib_game_members.py" ${crate:+"$crate"}
lint=(rust clippy --quiet --locked --no-deps --all-targets "${crates[@]}")
step "clippy" "${lint[@]}" -- --deny warnings
# Code that is compiled for the browser alone is seen here and nowhere else.
step "clippy for the browser" "${lint[@]}" --target wasm32-unknown-unknown -- --deny warnings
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
