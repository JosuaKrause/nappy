# The cargo that builds the programs of tools/bake-without-godot/, for tools/bake-atlases.sh and
# tools/svg-preview.sh. Not a script of its own -- `source` it, then call `baker_cargo TOOL ROOT`.
# It needs tools/lib_disk_headroom.sh sourced first. Bash 3.2-safe, like the rest of tools/.
#
# Puts the pinned Rust tools/game.sh installs first on PATH (its version is read from there), or
# leaves the machine's own cargo where that is not installed; answers 127 where there is neither,
# and 1 where the disk has no room for the build.

baker_cargo() {
    local tool="$1" root="$2" version tools pinned candidate
    version="$(sed -n 's/^RUST=//p' "$root/tools/game.sh")"
    tools="${NAPPY_RUST_TOOLS:-${XDG_CACHE_HOME:-$HOME/.cache}/nappy-rust}"
    pinned=""
    for candidate in "$tools"/rust-"$version"-*/bin; do
        [[ -x "$candidate/cargo" ]] && pinned="$candidate"
    done
    if [[ -n "$pinned" ]]; then
        export PATH="$pinned:$PATH" CARGO_HOME="$tools/cargo"
        unset RUSTC RUSTC_WRAPPER RUSTFLAGS CARGO_ENCODED_RUSTFLAGS RUSTUP_TOOLCHAIN
    elif ! command -v cargo >/dev/null 2>&1; then
        echo "$tool: the bake without Godot needs cargo (Rust $version), and there is none" >&2
        echo "  under $tools nor on PATH; tools/game.sh installs the pinned one" >&2
        return 127
    fi
    headroom_preflight "$tool" "$root/tools/bake-without-godot/target" "" bake-without-godot || return 1
}

# Builds the two programs, quiet unless it fails.
baker_build() {
    cargo build --quiet --release --locked --manifest-path "$1/tools/bake-without-godot/Cargo.toml"
}

# The folder the built programs are in.
baker_bin() {
    echo "${CARGO_TARGET_DIR:-$1/tools/bake-without-godot/target}/release"
}
