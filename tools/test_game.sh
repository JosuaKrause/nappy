#!/usr/bin/env bash
# Tests for tools/game.sh, in copies of what it reads, so nothing of this checkout is touched:
#
#   - how it installs Rust, with stand-ins for the network and the installer: once when two start at
#     once, never from a download with another checksum, never half, and the right one per machine;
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

# The installer: slow enough for two to meet, and it makes a cargo that says what it is asked.
cat > "$work/rustup-init" <<'STUB'
#!/usr/bin/env bash
while [[ $# -gt 0 ]]; do
    if [[ "$1" == --default-host ]]; then host="$2"; fi
    if [[ "$1" == --default-toolchain ]]; then version="$2"; fi
    shift
done
bin="$RUSTUP_HOME/toolchains/$version-$host/bin"
mkdir -p "$bin"
sleep 1
if [[ -e "$STUB_WORK/break" ]]; then exit 1; fi
printf '#!/bin/sh\necho "cargo $*"\n' > "$bin/cargo"
chmod +x "$bin/cargo"
STUB
echo "the list" > "$work/list"
sum() { shasum -a 256 "$1" | awk '{print $1}'; }
sed -e "s/^RUST_LIST_SHA256=.*/RUST_LIST_SHA256=$(sum "$work/list")/" \
    -e "s/^\(RUSTUP_SHA256_[A-Z0-9_]*\)=.*/\1=$(sum "$work/rustup-init")/" \
    "$root/tools/game.sh" > "$tree/tools/game.sh"
chmod +x "$tree/tools/game.sh"

cat > "$stub/curl" <<'STUB'
#!/usr/bin/env bash
while [[ $# -gt 0 ]]; do
    if [[ "$1" == -o ]]; then out="$2"; shift; fi
    url="$1"
    shift
done
echo "$url" >> "$STUB_WORK/fetched"
case "$url" in
    *.toml) cp "$STUB_WORK/list" "$out" ;;
    *) cp "$STUB_WORK/rustup-init" "$out" ;;
esac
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

# on SYSTEM MACHINE TOOLS_FOLDER: one run of `test her` on such a machine.
on() {
    env -u NAPPY_PLATFORM PATH="$stub:$PATH" STUB_WORK="$work" STUB_SYSTEM="$1" STUB_MACHINE="$2" \
        NAPPY_RUST_TOOLS="$work/$3" NAPPY_HEADROOM_CHECK=off "$tree/tools/game.sh" test her
}
installers() { grep -c rustup-init "$work/fetched" 2>/dev/null; }

on Linux x86_64 shared > "$work/first" 2>&1 & first=$!
on Linux x86_64 shared > "$work/second" 2>&1 & second=$!
wait "$first"; same "of two at once, the first goes through" 0 $?
wait "$second"; same "and so does the second" 0 $?
same "and one of them installed" 1 "$(installers)"
has "the first ran its tests" "cargo test --locked --package her" "$work/first"
has "the second too" "cargo test --locked --package her" "$work/second"
on Linux x86_64 shared > "$work/out" 2>&1
same "what is there is not downloaded again" 1 "$(installers)"

touch "$work/tamper"
on Linux x86_64 tampered > "$work/out" 2>&1
same "a download that is not the pinned one is refused" 1 $?
has "and the refusal says so" "is not what it should be" "$work/out"
rm "$work/tamper"
touch "$work/break"
on Linux x86_64 tampered > "$work/out" 2>&1
same "an installer that stops halfway is a failure" 1 $?
rm "$work/break"
on Linux x86_64 tampered > "$work/out" 2>&1
same "and the next start installs it whole" 0 $?

for machine in "Darwin arm64 aarch64-apple-darwin" "Darwin x86_64 x86_64-apple-darwin" \
    "Linux x86_64 x86_64-unknown-linux-gnu"; do
    set -- $machine
    : > "$work/fetched"
    on "$1" "$2" "$3" > "$work/out" 2>&1
    has "$1 on $2 gets its own installer" "/$3/rustup-init" "$work/fetched"
done
: > "$work/fetched"
on Linux aarch64 other > "$work/out" 2>&1
same "a machine Rust is not pinned for is refused" 1 $?
same "before anything is downloaded" "" "$(cat "$work/fetched")"

# ------------------------------------------------------------------ what turns the check red
real="$work/real"
mkdir -p "$real/tools"
cp "$root/tools/game.sh" "$root/tools/lib_platform.sh" "$root/tools/lib_disk_headroom.sh" \
    "$root/tools/lib_game_crates.py" "$real/tools/"
cp "$root/pyproject.toml" "$root/uv.lock" "$root/.python-version" "$real/"
(cd "$root" && tar -cf - --exclude game/target game) | tar -xf - -C "$real"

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
caught "a lint let pass" "clippy::disallowed_methods may not be let pass" her src/lib.rs <<'RUST'

/// A sine.
#[must_use]
#[allow(clippy::disallowed_methods)]
pub fn sine(x: f32) -> f32 {
    x.sin()
}
RUST
caught "another part named for the tests alone" "cars is a part, and a part names contracts only" her Cargo.toml <<'TOML'

[dev-dependencies]
cars.workspace = true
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
