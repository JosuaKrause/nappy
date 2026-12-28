#!/usr/bin/env bash
# Tests for tools/game.sh, in copies of what it reads, so nothing of this checkout is touched:
#
#   - how it installs Rust, with stand-ins for the network and the archives: once when two start at
#     once, never from a download with another checksum, never half, nothing left running when it is
#     killed, and the right archives per machine;
#   - that its check is red for each thing the game's code may not do, with the real Rust (which it
#     installs if this machine has none): one break at a time is put into a crate, and the check has to
#     name it. tools/test_lib_game_crates.py holds the finer cases of the rules that are not clippy's.
#
#   tools/test_game.sh
#
# Bash 3.2-safe, like the rest of tools/.
set -uo pipefail

case "${1:-}" in
    "") ;;
    --help|-h) sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "tools/test_game.sh takes nothing: $*" >&2; exit 2 ;;
esac

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/nappy-test-game.XXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT

checks=0
failures=0
ok() { checks=$((checks + 1)); echo "ok   $1"; }
bad() { checks=$((checks + 1)); failures=$((failures + 1)); echo "FAIL $1" >&2; }
same() { if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1: expected '$2', got '$3'"; fi; }
# has WHAT WORDS FILE
has() { if grep -qF -- "$2" "$3"; then ok "$1"; else bad "$1: no '$2' in:"; sed 's/^/       /' "$3" >&2; fi; }

# ------------------------------------------------------------------ how Rust gets here, all stand-ins
stub="$work/stub"
tree="$work/tree"
mkdir -p "$stub" "$tree/tools" "$tree/game/crates/her"
cp "$root/tools/lib_platform.sh" "$root/tools/lib_disk_headroom.sh" "$tree/tools/"
: > "$tree/game/crates/her/Cargo.toml"

# The archives: a compiler, a cargo that says what it is asked, and the browser's target.
sum() { shasum -a 256 "$1" | awk '{print $1}'; }
mkdir -p "$work/dist/day"
# archive MACHINE NAME FILE...: packs the files, programs that say their name and what they are asked.
archive() {
    local machine="$1" name="$2" file
    shift 2
    for file in "$@"; do
        mkdir -p "$work/pack/$name/part/$(dirname "$file")"
        printf '#!/bin/sh\necho "%s $*"\n' "$(basename "$file")" > "$work/pack/$name/part/$file"
        chmod +x "$work/pack/$name/part/$file"
    done
    tar -cJf "$work/dist/day/$name.tar.xz" -C "$work/pack" "$name"
    echo "$machine $(sum "$work/dist/day/$name.tar.xz") day/$name.tar.xz" >> "$tree/game/rust-toolchain.sha256"
}
echo "# a list" > "$tree/game/rust-toolchain.sha256"
for machine in x86_64-unknown-linux-gnu aarch64-apple-darwin x86_64-apple-darwin; do
    archive "$machine" "rustc-$machine" bin/rustc
    archive "$machine" "cargo-$machine" bin/cargo bin/cargo-clippy bin/cargo-fmt
done
archive every std-browser lib/std
cp "$root/tools/game.sh" "$tree/tools/game.sh"

# Slow enough for two to meet; it stops at the second archive when told to, and hangs when told to.
cat > "$stub/curl" <<'STUB'
#!/usr/bin/env bash
while [[ $# -gt 0 ]]; do
    if [[ "$1" == -o ]]; then out="$2"; shift; fi
    url="$1"
    shift
done
echo "$url" >> "$STUB_WORK/fetched"
if [[ -e "$STUB_WORK/hang" ]]; then echo half > "$out"; echo "$$" > "$STUB_WORK/hangs"; exec sleep 60; fi
if [[ -e "$STUB_WORK/break" && "$url" == */cargo-* ]]; then exit 1; fi
sleep 0.5
cp "$STUB_WORK/dist/day/$(basename "$url")" "$out"
if [[ -e "$STUB_WORK/tamper" ]]; then echo x >> "$out"; fi
STUB
cat > "$stub/uname" <<'STUB'
#!/bin/sh
case "$1" in
    -m) echo "$STUB_MACHINE" ;;
    -s) echo "$STUB_SYSTEM" ;;
    *) echo "$STUB_SYSTEM $STUB_MACHINE" ;;
esac
STUB
chmod +x "$stub/curl" "$stub/uname"

# on SYSTEM MACHINE TOOLS_FOLDER: sets `run`, the start of `test her` on such a machine.
on() {
    run=(env -u NAPPY_PLATFORM PATH="$stub:$PATH" STUB_WORK="$work" STUB_SYSTEM="$1" STUB_MACHINE="$2"
        NAPPY_RUST_TOOLS="$work/$3" NAPPY_HEADROOM_CHECK=off "$tree/tools/game.sh" test her)
}
downloads() { grep -c "" "$work/fetched" 2>/dev/null; }

on Linux x86_64 shared
"${run[@]}" > "$work/first" 2>&1 & first=$!
"${run[@]}" > "$work/second" 2>&1 & second=$!
wait "$first"; same "of two at once, the first goes through" 0 $?
wait "$second"; same "and so does the second" 0 $?
same "and one of them installed, three archives" 3 "$(downloads)"
asked="cargo test --manifest-path $tree/game/Cargo.toml --locked --package her"
has "the first ran its tests" "$asked" "$work/first"
has "the second too" "$asked" "$work/second"
"${run[@]}" > "$work/out" 2>&1
same "what is there is not downloaded again" 3 "$(downloads)"
echo "# another list" >> "$tree/game/rust-toolchain.sha256"
"${run[@]}" > "$work/out" 2>&1
same "another list of archives is another installation" 6 "$(downloads)"

on Linux x86_64 tampered
touch "$work/tamper"
"${run[@]}" > "$work/out" 2>&1
same "a download that is not the pinned one is refused" 1 $?
has "and the refusal says so" "is not what it should be" "$work/out"
rm "$work/tamper"
touch "$work/break"
"${run[@]}" > "$work/out" 2>&1
same "a download that stops halfway is a failure" 1 $?
rm "$work/break"
"${run[@]}" > "$work/out" 2>&1
same "and the next start installs it whole" 0 $?

on Linux x86_64 killed
touch "$work/hang"
"${run[@]}" > "$work/out" 2>&1 & started=$!
for ((i = 0; i < 100; i++)); do [[ ! -s "$work/hangs" ]] || break; sleep 0.1; done
kill -9 "$started"
wait "$started" 2>/dev/null
left="$(cat "$work/hangs")"
for ((i = 0; i < 50; i++)); do kill -0 "$left" 2>/dev/null || break; sleep 0.1; done
if kill -0 "$left" 2>/dev/null; then bad "a killed start leaves its download running"; kill "$left"; else ok "a killed start leaves nothing running"; fi
rm "$work/hang"
"${run[@]}" > "$work/out" 2>&1
same "and the next start installs it whole, half a file in its way or not" 0 $?
has "and runs" "$asked" "$work/out"

env NAPPY_RUST_TOOLS=here "$tree/tools/game.sh" test her > "$work/out" 2>&1
same "a place for Rust that is no whole path is refused" 2 $?

for machine in "Darwin arm64 aarch64-apple-darwin" "Darwin x86_64 x86_64-apple-darwin" \
    "Linux x86_64 x86_64-unknown-linux-gnu"; do
    set -- $machine
    : > "$work/fetched"
    on "$1" "$2" "$3"
    "${run[@]}" > "$work/out" 2>&1
    same "$1 on $2 gets its own archives" "rustc-$3 cargo-$3 std-browser" \
        "$(sed 's|.*/||; s|\.tar\.xz$||' "$work/fetched" | tr '\n' ' ' | sed 's/ $//')"
done
: > "$work/fetched"
on Linux aarch64 other
"${run[@]}" > "$work/out" 2>&1
same "a machine Rust is not pinned for is refused" 1 $?
same "before anything is downloaded" "" "$(cat "$work/fetched")"

# ------------------------------------------------------------------ what turns the check red
real="$work/real"
mkdir -p "$real/tools"
cp "$root/tools/game.sh" "$root/tools/lib_platform.sh" "$root/tools/lib_disk_headroom.sh" \
    "$root/tools/lib_game_crates.py" "$root/tools/lib_game_members.py" "$root/tools/game_test_only_members.txt" \
    "$real/tools/"
cp "$root/pyproject.toml" "$root/uv.lock" "$root/.python-version" "$real/"
(cd "$root" && tar -cf - --exclude '*/target' game tools/bake-without-godot tools/painter-page) | tar -xf - -C "$real"

# verdict CRATE: what the check of one crate says, in $work/out, and how it ended.
verdict() { "$real/tools/game.sh" check "$1" > "$work/out" 2>&1; }
# caught WHAT WORDS CRATE FILE, the break on standard input: the check of the crate fails and says WORDS.
caught() {
    local file="$real/game/crates/$3/$4"
    cp "$file" "$work/kept"
    cat >> "$file"
    if verdict "$3"; then bad "$1: the check passes"; else has "$1" "$2" "$work/out"; fi
    cp "$work/kept" "$file"
}
# passes WHAT CRATE, the code on standard input.
passes() {
    local file="$real/game/crates/$2/src/lib.rs"
    cp "$file" "$work/kept"
    cat >> "$file"
    if verdict "$2"; then ok "$1"; else bad "$1: the check fails:"; sed 's/^/       /' "$work/out" >&2; fi
    cp "$work/kept" "$file"
}

if verdict her; then ok "the crate passes as it is"; else bad "the crate fails as it is:"; cat "$work/out" >&2; fi
caught "HashMap" 'disallowed type `std::collections::HashMap`' her src/lib.rs <<'RUST'

/// A map.
pub type Map = std::collections::HashMap<u8, u8>;
RUST
caught "HashSet" 'disallowed type `std::collections::HashSet`' her src/lib.rs <<'RUST'

/// A set.
pub type Set = std::collections::HashSet<u8>;
RUST
caught "a sine outside base" 'disallowed method `f32::sin`' her src/lib.rs <<'RUST'

/// A sine.
#[must_use]
pub fn sine(x: f32) -> f32 {
    x.sin()
}
RUST
caught "degrees made into radians outside base" 'disallowed method `f32::to_radians`' her src/lib.rs <<'RUST'

/// Radians.
#[must_use]
pub fn radians(x: f32) -> f32 {
    x.to_radians()
}
RUST
caught "a clock with no name of its own" 'disallowed method `std::time::SystemTime::elapsed`' her src/lib.rs <<'RUST'

/// A clock.
#[must_use]
pub fn since() -> bool {
    std::time::UNIX_EPOCH.elapsed().is_ok()
}
RUST
caught "what is compiled for the browser alone" "FAILED: clippy for the browser" her src/lib.rs <<'RUST'

/// A map.
#[cfg(target_arch = "wasm32")]
pub type Map = std::collections::HashMap<u8, u8>;
RUST
caught "a clock outside the shell" 'disallowed type `std::time::Instant`' her src/lib.rs <<'RUST'

/// A clock.
#[must_use]
pub fn now() -> std::time::Instant {
    std::time::Instant::now()
}
RUST
unsafe='
/// The first.
///
/// # Safety
/// There is one.
#[must_use]
pub unsafe fn first(all: &[u8]) -> u8 {
    unsafe { *all.get_unchecked(0) }
}'
caught "unsafe code in a part" 'usage of an `unsafe`' her src/lib.rs <<<"$unsafe"
caught "unsafe code in the shell" 'usage of an `unsafe`' shell src/lib.rs <<<"$unsafe"
caught "unsafe code that lets itself pass" "incompatible with previous forbid" her src/lib.rs \
    <<<"${unsafe/'#[must_use]'/#[must_use]
#[allow(unsafe_code)]}"
caught "an open field beside a closed one" "mixed usage of pub and non-pub fields" her src/lib.rs <<'RUST'

/// Half open.
#[derive(Clone)]
pub struct Half {
    /// Open.
    pub open: u8,
    closed: u8,
}

impl Half {
    /// The closed one.
    #[must_use]
    pub fn closed(&self) -> u8 {
        self.closed
    }
}
RUST
caught "an open field on what is no plain value" "Keeper has an open field and is no plain value" her src/lib.rs <<'RUST'

/// Keeps.
pub struct Keeper {
    /// Open.
    pub kept: Vec<u8>,
}
RUST
# lets_pass WHAT ATTRIBUTE: a map under such an attribute.
lets_pass() {
    caught "a lint let pass, $1" "incompatible with previous forbid" her src/lib.rs <<RUST

/// A map.
$2
pub type Map = std::collections::HashMap<u8, u8>;
RUST
}
lets_pass "by its name" "#[allow(clippy::disallowed_types)]"
lets_pass "by its old name" "#[allow(renamed_and_removed_lints, clippy::disallowed_type)]"
lets_pass "with a gap in it" "#[rustfmt::skip] #[allow(clippy :: disallowed_types)]"
lets_pass "by its group" "#[allow(clippy::style)]"
caught "a lint let pass, by a macro" "incompatible with previous forbid" her src/lib.rs <<'RUST'

macro_rules! map {
    ($lint:ident) => {
        /// A map.
        #[allow(clippy::$lint)]
        pub type Map = std::collections::HashMap<u8, u8>;
    };
}
map!(disallowed_types);
RUST
caught "a lint let pass in the shell" "clippy::disallowed_types may not be let pass here" shell src/lib.rs <<'RUST'

/// A map.
#[allow(clippy::disallowed_types)]
pub type Map = std::collections::HashMap<u8, u8>;
RUST
# A setting of Cargo's above the repository that would silence every lint.
mkdir "$work/.cargo"
printf '[build]\nrustflags = ["--cap-lints", "allow"]\n' > "$work/.cargo/config.toml"
export CARGO_BUILD_RUSTFLAGS="--cap-lints allow"
caught "a setting of the machine's Cargo" 'disallowed type `std::collections::HashMap`' her src/lib.rs <<'RUST'

/// A map.
pub type Map = std::collections::HashMap<u8, u8>;
RUST
unset CARGO_BUILD_RUSTFLAGS
rm -r "$work/.cargo"
caught "a street shut past the closure planner" "shuts a street; a street is shut only as" her src/lib.rs <<'RUST'

/// A shut street.
pub fn shut(today: &mut facts::Today, map: &facts::CityMap) {
    today.close_streets(map, &[], &[]);
}
RUST
caught "an item only a test names" 'nothing outside tests names the `pub` item only_a_test_asks' her src/lib.rs <<'RUST'

/// Nothing of the game calls it.
pub fn only_a_test_asks() {}
RUST
caught "a size read past the lattice" 'constant `ROAD_PX_UP` is private' her src/lib.rs <<'RUST'

/// A width.
pub const WIDE: i64 = base::tuning::ROAD_PX_UP;
RUST
caught "another part named for the tests alone" "crowd is a part, and a part names contracts only" her Cargo.toml <<'TOML'

[dev-dependencies]
crowd.workspace = true
TOML
caught "a warning of clippy's own" "FAILED: clippy" her src/lib.rs <<'RUST'

/// A yes.
#[must_use]
pub fn yes(x: bool) -> bool {
    return x == true;
}
RUST
caught "a line that is not in the format" "FAILED: the format" her src/lib.rs <<'RUST'

/// One.
pub const ONE:u8=1;
RUST
caught "a test that fails" "FAILED: the tests" her src/lib.rs <<'RUST'

#[cfg(test)]
mod tests {
    #[test]
    fn one_is_two() {
        assert_eq!(1, 2);
    }
}
RUST
passes "base has the sine" base <<'RUST'

/// A sine.
#[must_use]
pub fn sine(x: f32) -> f32 {
    x.sin()
}
RUST
passes "the shell has what wasm-bindgen writes" shell <<'RUST'

use wasm_bindgen::prelude::*;

/// The page.
#[wasm_bindgen]
#[derive(Debug)]
pub struct Page {
    steps: u32,
}

#[wasm_bindgen]
impl Page {
    /// How many steps were made.
    #[must_use]
    pub fn steps(&self) -> u32 {
        self.steps
    }
}
RUST
passes "the shell has the clock" shell <<'RUST'

/// A clock.
#[must_use]
pub fn now() -> std::time::Instant {
    std::time::Instant::now()
}
RUST

echo
echo "$checks checks, $failures failures"
[[ "$failures" -eq 0 ]]
