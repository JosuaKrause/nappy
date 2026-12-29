#!/usr/bin/env bash
# Bake the atlas pages if the tree has moved since the last bake.
#
#   tools/bake-atlases.sh            # bake only if something changed, and say which
#   tools/bake-atlases.sh --check    # say whether a bake is needed; bake nothing; exit 1 if it is
#   tools/bake-atlases.sh --force    # bake regardless
#   tools/bake-atlases.sh --svg      # the custom local SVG bake -- never the release
#   tools/bake-atlases.sh --test     # the baker's own tests
#
# **The baker is the Rust program in tools/bake-without-godot/** (a Cargo workspace of its own, run on our
# machines only). It reads assets/atlases/membership.json and writes a page for each group into
# build/bake-without-godot/, from which tools/page-files.py packs the sheets of the game's page. Beside the
# pages it writes regions.json, where each picture is; pictures.txt, the compact table the game reads;
# roof_outlines.json, which game/recordings/rows/picture_sizes.py puts into the game's sizes file; and
# bake_manifest.json. It is built and tested with the pinned Rust tools/game.sh installs
# (tools/lib_baker_cargo.sh).
#
# tools/game.sh calls this as it builds the page, so a checkout whose art has changed bakes on the way into
# whatever was actually asked for. That is the whole of "baked on demand": nothing is committed and nothing has
# to be remembered.
#
# **The staleness question is answered without building anything.** bake_manifest.json records the mode and the
# SHA-256 of every input the last bake read -- each member picture, each illustrated PNG it used, the membership
# file, the baker's own sources, the two contracts of the game it composes with, the font and the recipe of the
# grass -- so the check is one pass of hashlib over a few hundred files, tens of milliseconds, cheap enough to pay
# on every run of every tool. A default bake is also stale when an illustrated PNG has appeared beside an SVG it
# baked from, since that PNG has no recorded hash to disagree with. A leftover page of a group that is gone is not
# looked for: nothing takes the folder whole, and the page is packed from its table.
#
# A mode mismatch is staleness like any other: a tree baked with --svg is stale for a default
# bake and the other way round, so the release build can never pick up a local SVG bake.
#
# **A mode only hashes what it bakes.** A group in membership.json lists the pictures both modes
# carry under "members" and the ones only one mode draws under "members_png" / "members_svg"; the
# bake reads and hashes its own mode's list alone, so editing a picture only the other mode draws
# leaves this tree up to date. The ground is the group that needs it: a default bake composes 46
# of its tiles out of layers, so those tiles' whole pictures are on an --svg page only.
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/lib_disk_headroom.sh
source "$PROJECT_DIR/tools/lib_disk_headroom.sh"
# shellcheck source=tools/lib_baker_cargo.sh
source "$PROJECT_DIR/tools/lib_baker_cargo.sh"

usage() {
    cat <<'EOF'
usage: tools/bake-atlases.sh [--help|-h] [--svg] [--check|--force]
       tools/bake-atlases.sh --test

Bakes the atlas pages -- one PNG page per group in assets/atlases/membership.json, plus
regions.json, pictures.txt, roof_outlines.json and bake_manifest.json -- into
build/bake-without-godot/ when the tree has moved since the last bake. With no flags it compares
the recorded source hashes and prints one line saying whether it baked. It needs cargo to bake, the
pinned one in NAPPY_RUST_TOOLS (default ~/.cache/nappy-rust), else the one on PATH, and only
python3 to check.

  --svg     bake every paired picture from its authored SVG raster, ignoring its illustrated
            PNG; a family that exists only as PNG (the roof equipment) is baked from it. The custom
            local build; the release is always the default PNG bake, and a tree baked this way
            counts as stale for every tool that wants a release build. A group's page also
            holds what its mode draws: "members" is what both bake, "members_png" and
            "members_svg" what only that one does, and only that one's are read and hashed.
  --check   report whether a bake is needed and exit non-zero if it is; bake nothing.
  --force   bake whether or not anything changed.
  --test    run the baker's own tests, one of which paints every drawing under art/; bake nothing.
            It takes no other flag.

  tools/bake-atlases.sh
  tools/bake-atlases.sh --check
  tools/bake-atlases.sh --svg
  tools/bake-atlases.sh --test
EOF
}

mode="png"
check_only=0
force=0
test_only=0

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
    esac
done

for arg in "$@"; do
    case "$arg" in
        --svg)   mode="svg" ;;
        --check) check_only=1 ;;
        --force) force=1 ;;
        --test)  test_only=1 ;;
        *)
            echo "tools/bake-atlases.sh: unknown argument '$arg'" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ $check_only -eq 1 && $force -eq 1 ]]; then
    echo "tools/bake-atlases.sh: --check and --force contradict each other" >&2
    echo >&2
    usage >&2
    exit 2
fi

if [[ $test_only -eq 1 && $# -ne 1 ]]; then
    echo "tools/bake-atlases.sh: --test takes no other flag" >&2
    echo >&2
    usage >&2
    exit 2
fi

if [[ $test_only -eq 1 ]]; then
    baker_cargo tools/bake-atlases.sh "$PROJECT_DIR" || exit $?
    cargo test --quiet --release --locked --manifest-path "$PROJECT_DIR/tools/bake-without-godot/Cargo.toml"
    exit
fi

BAKED="$PROJECT_DIR/build/bake-without-godot"
MANIFEST="$BAKED/bake_manifest.json"

# Prints one line of reason and exits 1 when a bake is needed, exits 0 when the outputs are
# current. Standard library only: this runs on every tool invocation, including on a CI runner
# with nothing installed but bash and python3.
staleness_reason() {
    python3 - "$PROJECT_DIR" "$MANIFEST" "$mode" <<'PY'
import hashlib
import json
import os
import sys

root, manifest_path, wanted_mode = sys.argv[1], sys.argv[2], sys.argv[3]

if not os.path.exists(manifest_path):
    print("no bake manifest: nothing has been baked yet")
    sys.exit(1)
try:
    manifest = json.load(open(manifest_path, encoding="utf-8"))
except (OSError, ValueError) as error:
    print("unreadable bake manifest (%s)" % error)
    sys.exit(1)
if manifest.get("version") != 1:
    print("bake manifest is not version 1")
    sys.exit(1)
if manifest.get("mode") != wanted_mode:
    print("baked in %s mode, %s mode wanted" % (manifest.get("mode"), wanted_mode))
    sys.exit(1)
baked = os.path.dirname(manifest_path)
for output in manifest.get("files", []):
    if not os.path.exists(os.path.join(baked, output)):
        print("missing output: %s" % output)
        sys.exit(1)

digest_name = manifest.get("digest", "sha256")
changed, missing = [], []
for relative, digest in sorted(manifest.get("inputs", {}).items()):
    path = os.path.join(root, relative)
    try:
        with open(path, "rb") as handle:
            actual = hashlib.new(digest_name, handle.read()).hexdigest()
    except OSError:
        missing.append(relative)
        continue
    if actual != digest:
        changed.append(relative)

# A transfer that arrived beside a picture the last bake took from its SVG. It was never an input,
# so no recorded hash can notice it, yet a default bake would take it: every SVG the last bake
# read is asked whether its illustrated PNG now exists. The path rule is
# the baker's (illustrated_path() in its src/membership.rs), restated because this runs without it.
added = []
if wanted_mode == "png":
    inputs = manifest.get("inputs", {})
    for relative in sorted(inputs):
        if not relative.startswith("art/") or not relative.endswith(".svg"):
            continue
        transfer = "art/illustrated/svg-transfer/" + relative[len("art/"):-len(".svg")] + ".png"
        if transfer not in inputs and os.path.exists(os.path.join(root, transfer)):
            added.append(transfer)

if missing or changed or added:
    parts = []
    if changed:
        parts.append("%d changed (%s)" % (len(changed), ", ".join(changed[:3])))
    if missing:
        parts.append("%d gone (%s)" % (len(missing), ", ".join(missing[:3])))
    if added:
        parts.append("%d new transfers (%s)" % (len(added), ", ".join(added[:3])))
    print("sources moved: " + "; ".join(parts))
    sys.exit(1)
sys.exit(0)
PY
}

if ! command -v python3 >/dev/null 2>&1; then
    echo "tools/bake-atlases.sh needs python3 to compare the source hashes" >&2
    exit 127
fi

reason=""
if [[ $force -eq 1 ]]; then
    reason="--force"
else
    reason="$(staleness_reason)"
    fresh=$?
    if [[ $fresh -eq 0 ]]; then
        if [[ $check_only -eq 1 ]]; then
            echo "atlases: up to date ($mode mode)"
        else
            echo "atlases: up to date ($mode mode), nothing baked"
        fi
        exit 0
    fi
fi

if [[ $check_only -eq 1 ]]; then
    echo "atlases: STALE -- $reason" >&2
    echo "run tools/bake-atlases.sh to rebuild them" >&2
    exit 1
fi

bake_args=()
if [[ "$mode" == "svg" ]]; then
    bake_args+=(--svg)
fi

# No edit hook sees a picture being written, so the tool that writes one names its rules.
rules="The rules for an atlas page: .claude/skills/illustrated-png/SKILL.md"

baker_cargo tools/bake-atlases.sh "$PROJECT_DIR" || exit $?
echo "atlases: baking ($mode mode) -- $reason"
baker_build "$PROJECT_DIR" || exit 1
"$(baker_bin "$PROJECT_DIR")/bake-without-godot" --root "$PROJECT_DIR" --into "$BAKED" \
    ${bake_args[@]+"${bake_args[@]}"} || exit 1
if ! staleness_reason >/dev/null; then
    echo "FAILED: the bake ran and its outputs are still stale" >&2
    staleness_reason >&2
    exit 1
fi
echo "$rules" >&2
