#!/usr/bin/env bash
# Bake the atlas pages if the tree has moved since the last bake.
#
#   tools/bake-atlases.sh            # bake only if something changed, and say which
#   tools/bake-atlases.sh --check    # say whether a bake is needed; bake nothing; exit 1 if it is
#   tools/bake-atlases.sh --force    # bake regardless
#   tools/bake-atlases.sh --svg      # the custom local SVG bake -- never the release
#   tools/bake-atlases.sh --without-godot   # the same, by the Rust program, into build/
#   tools/bake-atlases.sh --test-without-godot  # that program's own tests
#
# **Two programs bake, and `BAKER` below says which a plain call takes**: `godot`, the engine
# running tools/bake_atlases.gd into assets/atlases/baked/, whose pages the old game draws from; or
# `without-godot`, the program in tools/bake-without-godot/ (a Cargo workspace of its own, run on our
# machines only) into build/bake-without-godot/, whose pages the new game's page is packed from.
# --without-godot takes the second whatever the word says. Every flag means the same for both.
#
# The second reads the same membership file and writes the same pages and regions.json, with its own
# bake_manifest.json and no .import sidecar. tools/compare-bakes.py lays its pictures beside
# Godot's. Past Godot's pictures it has those the old game puts together as it starts: the grass with its
# clumps and the curbs in the route's yellow on the ground's page, the mountain above its foot on the mountain's.
# Beside regions.json it writes pictures.txt, the compact table the new game reads, and
# roof_outlines.json, which game/recordings/rows/picture_sizes.py puts into the new game's sizes file.
# It is built and tested with the pinned Rust tools/game.sh installs (tools/lib_baker_cargo.sh).
#
# tools/check.sh, tools/test.sh, tools/run.sh and tools/export-web.sh all call this before they
# import, so a checkout whose art has changed bakes on the way into whatever was actually asked
# for. That is the whole of "baked on demand": nothing is committed and nothing has to be
# remembered.
#
# **The staleness question is answered without starting the engine.** assets/atlases/baked/
# bake_manifest.json records the mode and the SHA-256 of every input the last bake read -- each
# member picture, each illustrated PNG it used, the membership file and the two scripts that
# decide the layout -- so the check is one pass of hashlib over a few hundred files, tens of
# milliseconds, cheap enough to pay on every run of every tool. Launching Godot to ask would cost
# a second and a half and defeat the point. A default bake is also stale when an illustrated PNG
# has appeared beside an SVG it baked from, since that PNG has no recorded hash to disagree with.
#
# A group with no page in the manifest counts as staleness: a script error partway through a bake
# ends one group's bake without ending the run, so the engine exits 0 and writes a manifest that
# stops short of the groups after it. Its hashes all agree, so only the list of groups shows it.
#
# A page no current group names counts as staleness too. Folding one group into another leaves
# its page on disk, where every input hash still agrees and nothing says otherwise -- and because
# assets/atlases/baked/ is an imported folder, the engine imports that page and exports it into
# the pack. Reporting it here is what makes every tool that calls this rebake, and the bake is
# what deletes it.
#
# The bake without Godot writes a manifest of the same form (tools/bake-without-godot/src/manifest.rs),
# so the one check reads both. Its inputs add what decides its pictures: its own sources, the two
# contracts of the game it composes with, the font and the recipe of the grass. A leftover page is
# not looked for there: nothing imports the folder, and the page is packed from its table. Nor is a
# group with no page: its manifest is written last, over a whole folder, and its cuts (cuts.json) may
# leave nothing of a group.
#
# A mode mismatch is staleness like any other: a tree baked with --svg is stale for a default
# bake and the other way round, so the release build can never pick up a local SVG bake.
#
# **A mode only hashes what it bakes.** A group in membership.json lists the pictures both modes
# carry under "members" and the ones only one mode draws under "members_png" / "members_svg"; the
# bake reads and hashes its own mode's list alone, so editing a picture only the other mode draws
# leaves this tree up to date. The ground is the group that needs it: a default bake composes 46
# of its tiles out of layers, so those tiles' whole pictures are on an --svg page only.
#
# **Godot's bake starts from a class cache that is built and current.** This runs Godot with --script,
# which loads every autoload first whatever the script references. A class_name the cache at
# .godot/global_script_class_cache.cfg does not hold resolves nowhere, so the scripts that name it
# fail to parse and the engine prints a cascade of ERROR: and SCRIPT ERROR: lines. With no cache at
# all -- every fresh clone and every new worktree -- every autoload fails while the pages still bake
# whole; with a cache made before a class_name was added, a script the bake draws with can fail, and
# the bake then stops partway.
#
# So one `--headless --import` pass, which builds the cache, runs first when the file is missing, or
# when a class_name declared under src/ or tests/ is not in it (godot_missing_classes,
# tools/lib_godot_import.sh). And when no pass has run and the bake itself fails with script errors --
# a cache that holds every name and is behind some other way, such as a class script that moved --
# the pass runs and the bake is tried once more. Each pass prints nothing of its own unless it fails;
# the one for a cache that is there and behind is announced in one line. A bake with a current cache
# starts no pass. An ERROR: the bake still prints after a pass is a real one.
set -uo pipefail

# shellcheck source=tools/lib_platform.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib_platform.sh"
GODOT="$(platform_godot)"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Which program a plain call bakes with: `godot` or `without-godot` (the header). **When the new game
# takes the old one's place this word turns** (docs/todo/2026-12-25-sandy-bunny/).
BAKER=godot
# shellcheck source=tools/lib_disk_headroom.sh
source "$PROJECT_DIR/tools/lib_disk_headroom.sh"
# shellcheck source=tools/lib_baker_cargo.sh
source "$PROJECT_DIR/tools/lib_baker_cargo.sh"

usage() {
    cat <<'EOF'
usage: tools/bake-atlases.sh [--help|-h] [--without-godot] [--svg] [--check|--force]
       tools/bake-atlases.sh --test-without-godot

Bakes the atlas pages -- one PNG page per group in assets/atlases/membership.json, plus
regions.json and bake_manifest.json -- when the tree has moved since the last bake. With no
flags it compares the recorded source hashes and prints one line saying whether it baked. A plain
call bakes with Godot into assets/atlases/baked/.

  --svg     bake every paired picture from its authored SVG raster, ignoring its illustrated
            PNG; a family that exists only as PNG (the roof equipment) is baked from it. The custom
            local build; the release is always the default PNG bake, and a tree baked this way
            counts as stale for every tool that wants a release build. A group's page also
            holds what its mode draws: "members" is what both bake, "members_png" and
            "members_svg" what only that one does, and only that one's are read and hashed.
  --check   report whether a bake is needed and exit non-zero if it is; bake nothing. For Godot's
            bake a page left behind by a group that no longer exists counts as needing one, and
            the bake is what removes it.
  --force   bake whether or not anything changed.
  --without-godot
            bake with the Rust program in tools/bake-without-godot/ instead of Godot, into
            build/bake-without-godot/ (assets/atlases/baked/ is not touched); --svg, --check and
            --force mean for that folder what they mean for Godot's. It needs cargo to bake, the
            pinned one in NAPPY_RUST_TOOLS (default ~/.cache/nappy-rust), else the one on PATH,
            and only python3 to check. Its pages also hold the pictures the old game puts
            together as it starts (the grass with its clumps, the curbs in the route's
            yellow, the mountain above its foot), and beside regions.json stand pictures.txt, the
            compact table the new game reads, and roof_outlines.json, the outlines of what stands
            on a roof.
  --test-without-godot
            run that program's tests, one of which paints every drawing under art/; bake nothing.
            It takes no other flag, and needs cargo as --without-godot does.

  tools/bake-atlases.sh
  tools/bake-atlases.sh --check
  GODOT=/path/to/Godot tools/bake-atlases.sh --svg
  tools/bake-atlases.sh --without-godot
  tools/bake-atlases.sh --without-godot --check
  tools/bake-atlases.sh --test-without-godot
EOF
}

mode="png"
check_only=0
force=0
baker="$BAKER"
test_without_godot=0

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
        --without-godot) baker=without-godot ;;
        --test-without-godot) test_without_godot=1 ;;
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

if [[ $test_without_godot -eq 1 && $# -ne 1 ]]; then
    echo "tools/bake-atlases.sh: --test-without-godot takes no other flag" >&2
    echo >&2
    usage >&2
    exit 2
fi

if [[ $test_without_godot -eq 1 ]]; then
    baker_cargo tools/bake-atlases.sh "$PROJECT_DIR" || exit $?
    cargo test --quiet --release --locked --manifest-path "$PROJECT_DIR/tools/bake-without-godot/Cargo.toml"
    exit
fi

# Where the pages go, and the words that tell the two bakes apart in what this prints.
if [[ "$baker" == without-godot ]]; then
    BAKED="$PROJECT_DIR/build/bake-without-godot"
    in_mode="$mode mode, without Godot"
else
    BAKED="$PROJECT_DIR/assets/atlases/baked"
    in_mode="$mode mode"
fi
MANIFEST="$BAKED/bake_manifest.json"

# Prints one line of reason and exits 1 when a bake is needed, exits 0 when the outputs are
# current. Standard library only: this runs on every tool invocation, including on a CI runner
# with nothing installed but bash, python3 and the engine.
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
# Godot's manifest names its outputs below the repository; the other bake names the files beside it.
baked = os.path.dirname(manifest_path)
beside = "files" in manifest
outputs = manifest.get("files" if beside else "outputs", [])
for output in outputs:
    if not os.path.exists(os.path.join(baked if beside else root, output)):
        print("missing output: %s" % output)
        sys.exit(1)

# A group the bake never reached. A membership file that does not read is left to the input
# hashes below, and to the bake, which names what is wrong with it.
pages = set(os.path.basename(o) for o in outputs if o.endswith(".png"))
try:
    with open(os.path.join(root, "assets/atlases/membership.json"), encoding="utf-8") as handle:
        groups = list(json.load(handle)["groups"])
except (OSError, ValueError, KeyError, TypeError):
    groups = []
unbaked = [] if beside else sorted(group for group in groups if group + ".png" not in pages)
if unbaked:
    print("groups with no page: %s" % ", ".join(unbaked))
    sys.exit(1)

# A page whose group is gone. `outputs` is exactly what the last bake wrote, so anything else
# under Godot's baked folder is a leftover -- and the bake is what deletes it, which is why this is
# reported as staleness rather than as its own kind of failure.
orphans = sorted(
    name for name in ([] if beside else os.listdir(baked))
    if (name.endswith(".png") or name.endswith(".png.import"))
    and name[:-len(".import")] not in pages and name not in pages
)
if orphans:
    print("pages no group names: %s" % ", ".join(orphans))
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
# AtlasLibrary.illustrated_path_for()'s, restated because this runs without the engine.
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
            echo "atlases: up to date ($in_mode)"
        else
            echo "atlases: up to date ($in_mode), nothing baked"
        fi
        exit 0
    fi
fi

if [[ $check_only -eq 1 ]]; then
    echo "atlases: STALE -- $reason" >&2
    if [[ "$baker" != "$BAKER" ]]; then
        echo "run tools/bake-atlases.sh --$baker to rebuild them" >&2
    else
        echo "run tools/bake-atlases.sh to rebuild them" >&2
    fi
    exit 1
fi

bake_args=()
if [[ "$mode" == "svg" ]]; then
    bake_args+=(--svg)
fi

# No edit hook sees a picture being written, so the tool that writes one names its rules.
rules="The rules for an atlas page: .claude/skills/illustrated-png/SKILL.md"

# The bake without Godot.
if [[ "$baker" == without-godot ]]; then
    baker_cargo tools/bake-atlases.sh "$PROJECT_DIR" || exit $?
    echo "atlases: baking ($in_mode) -- $reason"
    # Godot scans every folder of the project that does not say otherwise, and these pages are not its.
    mkdir -p "$PROJECT_DIR/build" && : >"$PROJECT_DIR/build/.gdignore" || exit 1
    baker_build "$PROJECT_DIR" || exit 1
    "$(baker_bin "$PROJECT_DIR")/bake-without-godot" --root "$PROJECT_DIR" --into "$BAKED" \
        ${bake_args[@]+"${bake_args[@]}"} || exit 1
    if ! staleness_reason >/dev/null; then
        echo "FAILED: the bake ran and its outputs are still stale" >&2
        staleness_reason >&2
        exit 1
    fi
    echo "$rules" >&2
    exit 0
fi

if [[ ! -x "$GODOT" ]]; then
    echo "godot not found at $GODOT (override with GODOT=...)" >&2
    exit 127
fi

# Checked only on the path that writes pages: --check, an up-to-date tree and a rejected argument
# allocate nothing.
headroom_preflight tools/bake-atlases.sh "$BAKED" "" atlas-bake || exit 1

# shellcheck source=tools/lib_godot_import.sh
source "$PROJECT_DIR/tools/lib_godot_import.sh"

echo "atlases: baking ($in_mode) -- $reason"

# The import pass: quiet unless it fails, and at most one per call.
imported=0
import_pass() {
    local output
    output="$(godot_import "$GODOT" "$PROJECT_DIR" 2>&1)" || {
        echo "$output"
        echo "FAILED: the import pass that builds the class cache did not succeed" >&2
        exit 1
    }
    imported=1
}

# One run of the bake. Sets bake_output and bake_status; returns non-zero unless the bake is done.
# It is only done when its own manifest says the tree it just read is the tree on disk -- a page
# written from a half-read source would otherwise look exactly like a fresh bake.
run_bake() {
    # Captured and echoed right after, so the engine's own lines land on stdout in order, stderr
    # folded in, before the bake's status is read.
    bake_output="$("$GODOT" --headless --path "$PROJECT_DIR" --script tools/bake_atlases.gd -- \
            ${bake_args[@]+"${bake_args[@]}"} 2>&1)"
    bake_status=$?
    echo "$bake_output"
    [[ $bake_status -eq 0 ]] && staleness_reason >/dev/null
}

# The class cache (see the header). A missing one is every fresh checkout's and is built silently.
if [[ ! -f "$PROJECT_DIR/.godot/global_script_class_cache.cfg" ]]; then
    import_pass
else
    missing="$(godot_missing_classes "$PROJECT_DIR")"
    if [[ -n "$missing" ]]; then
        echo "atlases: running the import pass first, the class cache lacks ${missing//$'\n'/, }"
        import_pass
    fi
fi

if ! run_bake; then
    if [[ $imported -eq 0 ]] && grep -q "SCRIPT ERROR:" <<<"$bake_output"; then
        echo "atlases: the bake failed with script errors, running the import pass and baking once more"
        import_pass
        run_bake
    fi
    if [[ $bake_status -ne 0 ]]; then
        echo "FAILED: the atlas bake did not succeed" >&2
        exit 1
    fi
    if ! staleness_reason >/dev/null; then
        echo "FAILED: the bake ran and its outputs are still stale" >&2
        staleness_reason >&2
        exit 1
    fi
fi

echo "$rules" >&2
exit 0
