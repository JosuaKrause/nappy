#!/usr/bin/env bash
# The two-path test the cli-tools skill asks for, for every shell entry point in tools/: --help
# (or -h) prints usage and exits 0 without doing any work, and a flag none of them recognise is
# rejected -- usage on stderr, a non-zero exit -- before any work happens either.
#
#   tools/test_cli_help.sh
#
# Wired into CI in .github/workflows/ci.yml, right beside tools/lint.sh -- it needs nothing but
# bash and the scripts under test, no uv and no real Godot binary: GODOT points at a stub that
# only records whether it was ever invoked, so a script whose own validation regresses and
# launches "Godot" anyway on a bad flag is caught even on a runner with no engine installed.
#
# tools/test.sh is deliberately not asserted against an unknown flag here in general: it forwards
# anything that is not --serial/--plan/--record-costs/--shard/--shuffle/--repeat/--help/-h straight to the test scene
# as either a suite-name substring or a flag the scene itself reads off
# OS.get_cmdline_user_args() -- there is no fixed list to
# validate that free-text surface against, so only its --help path is checked there. --shard and
# --record-costs are its own recognised flags with their own shape to get wrong, though, and both
# validate before the import pass that would otherwise touch the Godot stub -- so their malformed
# cases are asserted below alongside the rest.
#
# Bash 3.2-safe (no associative arrays, no mapfile) -- the same reason the rest of tools/ stays
# this side of bash 4; see tools/lint.sh's own header.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

# A stand-in for the Godot binary: touches a marker, exits 0, and -- since M195 -- also writes an
# empty file at whatever path follows a `--screenshot` in its own argv, standing in for the PNG a
# real `AutoScreenshot._capture()` would save; shot.sh now fails loudly when that file is missing
# (see lib_dev_flags.sh's own doc), so a launch stub that produced no picture at all would make
# every "does shot.sh still launch Godot" case below fail for the wrong reason.
GODOT_MARKER="$work_dir/godot-invoked"
GODOT_STUB="$work_dir/godot-stub.sh"
GODOT_ARGS="$work_dir/godot-args"
{
    echo '#!/usr/bin/env bash'
    printf 'touch %q\n' "$GODOT_MARKER"
    printf 'printf "%%s\\n" "$@" > %q\n' "$GODOT_ARGS"
    echo 'args=("$@")'
    echo 'for i in "${!args[@]}"; do'
    echo '    if [[ "${args[$i]}" == "--screenshot" && $((i + 1)) -lt ${#args[@]} ]]; then'
    echo '        : > "${args[$((i + 1))]}"'
    echo '    fi'
    echo 'done'
    echo 'exit 0'
} > "$GODOT_STUB"
chmod +x "$GODOT_STUB"
export GODOT="$GODOT_STUB"

checks=0
failures=0

# $1 label  $2 "zero"|"nonzero"  $3.. command
assert_exit() {
    local label="$1" expect="$2"
    shift 2
    checks=$(( checks + 1 ))
    rm -f "$GODOT_MARKER"
    local out status
    out="$("$@" 2>&1)"
    status=$?
    if [[ "$expect" == "zero" && "$status" -ne 0 ]]; then
        echo "FAIL $label: expected exit 0, got $status" >&2
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        failures=$(( failures + 1 ))
        return
    fi
    if [[ "$expect" == "nonzero" && "$status" -eq 0 ]]; then
        echo "FAIL $label: expected a non-zero exit, got 0" >&2
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        failures=$(( failures + 1 ))
        return
    fi
    if ! grep -qi usage <<<"$out"; then
        echo "FAIL $label: no 'usage' anywhere in the output" >&2
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        failures=$(( failures + 1 ))
        return
    fi
    if [[ -f "$GODOT_MARKER" ]]; then
        echo "FAIL $label: launched Godot" >&2
        failures=$(( failures + 1 ))
        return
    fi
    echo "ok   $label"
}

# --------------------------------------------------------- --help / -h: exit 0, usage, no work ---
assert_exit "ci-costs.sh --help"   zero ./tools/ci-costs.sh --help
assert_exit "ci-costs.sh -h"       zero ./tools/ci-costs.sh -h
assert_exit "ci-costs-merge.sh --help" zero ./tools/ci-costs-merge.sh --help
assert_exit "ci-costs-merge.sh -h"     zero ./tools/ci-costs-merge.sh -h
assert_exit "check.sh --help"      zero ./tools/check.sh --help
assert_exit "check.sh -h"          zero ./tools/check.sh -h
assert_exit "scene-recipes.sh --help" zero ./tools/scene-recipes.sh --help
assert_exit "scene-recipes.sh -h" zero ./tools/scene-recipes.sh -h
assert_exit "scene-recipes.sh unknown" nonzero ./tools/scene-recipes.sh --not-a-flag
assert_exit "scene-recipes.sh missing value" nonzero ./tools/scene-recipes.sh --recipe
assert_exit "scene-draft.sh --help" zero ./tools/scene-draft.sh --help
assert_exit "scene-draft.sh -h" zero ./tools/scene-draft.sh -h
assert_exit "scene-draft.sh unknown" nonzero ./tools/scene-draft.sh --not-a-flag
assert_exit "scene-draft.sh missing value" nonzero ./tools/scene-draft.sh --recipe
assert_exit "scene-draft.sh no destination" nonzero ./tools/scene-draft.sh --recipe scene-recipes/task-07-package.json
assert_exit "scene-draft.sh two destinations" nonzero ./tools/scene-draft.sh --recipe scene-recipes/task-07-package.json --in-place --output "$work_dir/draft.json"

# A crashed coverage pass and a body still in the void never overwrite an author's recipe.
# This stub runs the actual three-round shell workflow without launching the engine.
draft_stub="$work_dir/draft-stub.sh"
cat > "$draft_stub" <<'EOF'
#!/usr/bin/env bash
set -eu
draft=""
manifest=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --recipe-draft) draft="$2"; shift 2 ;;
        --recipe-manifest) manifest="$2"; shift 2 ;;
        *) shift ;;
    esac
done
if [[ -n "$draft" ]]; then
    cp "$NAPPY_DRAFT_TEST_SOURCE" "$draft"
elif [[ -n "$manifest" ]]; then
    case "$NAPPY_DRAFT_TEST_CASE" in
        crash) exit 9 ;;
        missing) exit 0 ;;
        error) echo 'SCRIPT ERROR: coverage crashed'; exit 0 ;;
        incomplete) echo '{"playback_complete":false}' > "$manifest" ;;
        included) echo '{"playback_complete":true,"in_the_void":[{"tile":[20,20]}]}' > "$manifest" ;;
        rounds)
            round=0
            [[ ! -f "$NAPPY_DRAFT_TEST_STATE" ]] || round="$(cat "$NAPPY_DRAFT_TEST_STATE")"
            round=$((round + 1))
            echo "$round" > "$NAPPY_DRAFT_TEST_STATE"
            printf '{"playback_complete":true,"in_the_void":[{"tile":[%d,20]}]}' "$((20 + round))" > "$manifest" ;;
    esac
fi
EOF
chmod +x "$draft_stub"
printf '{"draft":{"include":[[20,20]]},"playback":{"observations":[]}}\n' > "$work_dir/draft-input.json"
for failure_case in crash missing error incomplete included rounds; do
    checks=$((checks + 1))
    destination="$work_dir/draft-$failure_case.json"
    printf 'keep the authored file\n' > "$destination"
    if NAPPY_DRAFT_TEST_SOURCE="$work_dir/draft-input.json" NAPPY_DRAFT_TEST_CASE="$failure_case" \
            NAPPY_DRAFT_TEST_STATE="$work_dir/round-count" GODOT="$draft_stub" \
            ./tools/scene-draft.sh --recipe "$work_dir/draft-input.json" --output "$destination" \
            >"$work_dir/draft-$failure_case.log" 2>&1 \
            || [[ "$(cat "$destination")" != 'keep the authored file' ]] \
            || [[ ! -s "$destination.rejected" ]]; then
        echo "FAIL scene-draft.sh must reject $failure_case and retain the draft" >&2
        cat "$work_dir/draft-$failure_case.log" >&2
        failures=$((failures + 1))
    else
        echo "ok   scene-draft.sh rejects $failure_case and preserves the authored file"
    fi
done
assert_exit "measure-ground-frames.sh --help" zero ./tools/measure-ground-frames.sh --help
assert_exit "measure-ground-frames.sh -h" zero ./tools/measure-ground-frames.sh -h
assert_exit "measure-ground-frames.sh unknown" nonzero ./tools/measure-ground-frames.sh --not-a-flag
assert_exit "measure-ground-frames.sh missing engine" nonzero ./tools/measure-ground-frames.sh --godot
assert_exit "measure-ground-frames.sh missing output" nonzero ./tools/measure-ground-frames.sh --output
assert_exit "measure-ground-frames.sh stray" nonzero ./tools/measure-ground-frames.sh stray
assert_exit "measure-ground-frames.sh validates before mkdir" nonzero ./tools/measure-ground-frames.sh --output "$work_dir/unwanted-measurement" --not-a-flag
if [[ -e "$work_dir/unwanted-measurement" ]]; then
    echo "FAIL measure-ground-frames.sh created output on invalid arguments" >&2
    failures=$((failures + 1))
fi
assert_exit "lint.sh --help"       zero ./tools/lint.sh --help
assert_exit "pycheck.sh --help"    zero ./tools/pycheck.sh --help
assert_exit "export-web.sh --help" zero ./tools/export-web.sh --help
assert_exit "build-web-template.sh --help" zero ./tools/build-web-template.sh --help
assert_exit "build-web-template.sh -h" zero ./tools/build-web-template.sh -h
assert_exit "build-web-template.sh unknown" nonzero ./tools/build-web-template.sh --not-a-flag
assert_exit "build-web-template.sh missing jobs" nonzero ./tools/build-web-template.sh --jobs
assert_exit "build-web-template.sh invalid jobs" nonzero ./tools/build-web-template.sh --jobs 0
assert_exit "build-web-template.sh stray word" nonzero ./tools/build-web-template.sh stray
assert_exit "measure-disk-peak.sh --help" zero ./tools/measure-disk-peak.sh --help
assert_exit "measure-disk-peak.sh -h" zero ./tools/measure-disk-peak.sh -h
assert_exit "measure-disk-peak.sh unknown" nonzero ./tools/measure-disk-peak.sh --not-a-flag
assert_exit "measure-disk-peak.sh missing path" nonzero ./tools/measure-disk-peak.sh --path
assert_exit "measure-disk-peak.sh no command" nonzero ./tools/measure-disk-peak.sh --path build
assert_exit "measure-disk-peak.sh zero interval" nonzero ./tools/measure-disk-peak.sh --interval 0 --path build -- true
assert_exit "measure-disk-peak.sh validates before running" nonzero ./tools/measure-disk-peak.sh --path "$work_dir" --not-a-flag -- touch "$work_dir/measured-command-ran"
if [[ -e "$work_dir/measured-command-ran" ]]; then
    echo "FAIL measure-disk-peak.sh ran its command on invalid arguments" >&2
    failures=$((failures + 1))
fi
assert_exit "check-web-engine.sh --help" zero ./tools/check-web-engine.sh --help
assert_exit "check-web-engine.sh -h" zero ./tools/check-web-engine.sh -h
assert_exit "check-web-engine.sh unknown" nonzero ./tools/check-web-engine.sh --not-a-flag
assert_exit "check-web-engine.sh missing value" nonzero ./tools/check-web-engine.sh --browser
assert_exit "check-web-engine.sh without a browser" nonzero ./tools/check-web-engine.sh --output "$work_dir/engine-check"
assert_exit "browser-check.mjs help" zero node ./tools/web-template/browser-check.mjs --help
assert_exit "browser-check.mjs unknown" nonzero node ./tools/web-template/browser-check.mjs --not-a-flag
assert_exit "browser-check.mjs missing value" nonzero node ./tools/web-template/browser-check.mjs --export
assert_exit "compare.mjs help" zero node ./tools/web-template/compare.mjs --help
assert_exit "compare.mjs unknown" nonzero node ./tools/web-template/compare.mjs --not-a-flag
assert_exit "compare.mjs missing value" nonzero node ./tools/web-template/compare.mjs --export

if [[ "$(node -p 'Number(process.versions.node.split(".")[0])')" -ge 22 ]]; then
    browser_fixture="$work_dir/browser-startup"
    mkdir -p "$browser_fixture"
    printf '#!/bin/sh\nexit 0\n' > "$browser_fixture/not-executable"
    for browser_case in missing not-executable; do
        checks=$(( checks + 1 ))
        TMPDIR="$browser_fixture" node tools/web-template/browser-check.mjs \
            --export "$browser_fixture" --output "$browser_fixture/$browser_case-result" \
            --browser "$browser_fixture/$browser_case" > "$browser_fixture/$browser_case.log" 2>&1
        browser_status=$?
        browser_result="$browser_fixture/$browser_case-result/result.json"
        if [[ "$browser_status" -eq 0 ]] || ! grep -q '"success": false' "$browser_result" \
                || ! grep -Eq 'ENOENT|EACCES' "$browser_result" \
                || [[ -n "$(find "$browser_fixture" -maxdepth 1 -name 'nappy-web-check-*' -print)" ]]; then
            echo "FAIL browser startup $browser_case did not report failure and clean its profile" >&2
            failures=$(( failures + 1 ))
        else
            echo "ok   browser startup $browser_case reports failure and cleans its profile"
        fi
    done
else
    echo "skip browser startup lifecycle checks (requires Node 22; web-template CI runs them)"
fi

# A cached template must belong to these exact build inputs and its bytes must still match.
# The fake archive is deliberate: this checks invalidation without compiling an engine.
template_repo="$work_dir/template-repo"
mkdir -p "$template_repo/tools/web-template"
cp tools/build-web-template.sh "$template_repo/tools/"
cp -R tools/web-template/profile.args tools/web-template/pins.env tools/web-template/patches "$template_repo/tools/web-template/"
template_key="$("$template_repo/tools/build-web-template.sh" --key)"
checks=$(( checks + 1 ))
if [[ -e "$template_repo/build" ]] || "$template_repo/tools/build-web-template.sh" --verify >/dev/null 2>&1; then
    echo "FAIL template lookup writes or accepts a missing artifact" >&2
    failures=$(( failures + 1 ))
fi
mkdir -p "$template_repo/build/web-template"
printf 'fixture template\n' > "$template_repo/build/web-template/template.zip"
template_hash="$(shasum -a 256 "$template_repo/build/web-template/template.zip" | awk '{print $1}')"
printf '%s %s\n' "$template_key" "$template_hash" > "$template_repo/build/web-template/receipt"
checks=$(( checks + 1 ))
if ! "$template_repo/tools/build-web-template.sh" --verify >/dev/null; then
    echo "FAIL matching template receipt rejected" >&2
    failures=$(( failures + 1 ))
fi
printf 'corruption\n' >> "$template_repo/build/web-template/template.zip"
checks=$(( checks + 1 ))
if "$template_repo/tools/build-web-template.sh" --verify >/dev/null 2>&1; then
    echo "FAIL corrupted template accepted" >&2
    failures=$(( failures + 1 ))
fi
printf 'fixture template\n' > "$template_repo/build/web-template/template.zip"
printf '\n# changed input\n' >> "$template_repo/tools/web-template/profile.args"
checks=$(( checks + 1 ))
if "$template_repo/tools/build-web-template.sh" --verify >/dev/null 2>&1; then
    echo "FAIL stale profile template accepted" >&2
    failures=$(( failures + 1 ))
fi
assert_exit "serve-web.sh --help"  zero ./tools/serve-web.sh --help
assert_exit "sound-lab.sh --help"  zero ./tools/sound-lab.sh --help
assert_exit "sound-lab.sh -h"      zero ./tools/sound-lab.sh -h
assert_exit "release.sh --help"    zero ./tools/release.sh --help
assert_exit "agent-setup.sh --help"  zero ./tools/agent-setup.sh --help
assert_exit "agent-setup.sh -h"      zero ./tools/agent-setup.sh -h
assert_exit "agent-setup.sh unknown" nonzero ./tools/agent-setup.sh --not-a-flag
assert_exit "agent-setup.sh missing include path" nonzero ./tools/agent-setup.sh a feature/a --include
assert_exit "agent-setup.sh stray word" nonzero ./tools/agent-setup.sh only-one
assert_exit "agent-setup.sh --detach without a name" nonzero ./tools/agent-setup.sh --detach HEAD
assert_exit "agent-setup.sh --remove without a name" nonzero ./tools/agent-setup.sh --remove
assert_exit "agent-setup.sh --remove of a path" nonzero ./tools/agent-setup.sh --remove ../somewhere
assert_exit "run.sh --help"        zero ./tools/run.sh --help
assert_exit "shot.sh --help"       zero ./tools/shot.sh --help
assert_exit "trailer.sh --help"    zero ./tools/trailer.sh --help
assert_exit "trailer.sh -h"        zero ./tools/trailer.sh -h
trailer_list="$(./tools/trailer.sh --list)"
trailer_rows="$(printf '%s\n' "$trailer_list" | awk 'NR > 1 && $1 != "total" { print $1, $2 }')"
trailer_expected_rows="$(jq -r '.shots[] | "\(.name) \(.kind // "scene")"' tools/trailer/shots.json)"
trailer_reported_total="$(printf '%s\n' "$trailer_list" | awk '/^total / { sub(/s$/, "", $2); print $2 }')"
trailer_expected_total="$(jq -r '[.shots[] | (.gap // 0) + .length] | add' tools/trailer/shots.json)"
checks=$(( checks + 1 ))
if [[ "$trailer_rows" == "$trailer_expected_rows" ]] \
    && awk -v reported="$trailer_reported_total" -v expected="$trailer_expected_total" \
        'BEGIN { exit !((reported - expected)^2 < 0.0001) }'; then
    echo "ok   trailer.sh --list reports every configured shot and the cut's total"
else
    echo "FAIL trailer.sh --list disagrees with its shot list" >&2
    failures=$(( failures + 1 ))
fi
assert_exit "record.sh --help"     zero ./tools/record.sh --help
assert_exit "record.sh -h"         zero ./tools/record.sh -h
assert_exit "stats.sh --help"      zero ./tools/stats.sh --help
assert_exit "telemetry.sh --help"  zero ./tools/telemetry.sh --help
assert_exit "test.sh --help"       zero ./tools/test.sh --help
assert_exit "clip.sh --help"       zero ./tools/clip.sh --help
assert_exit "reference.sh --help"  zero ./tools/reference.sh --help
assert_exit "goatcounter.sh --help" zero ./tools/goatcounter.sh --help
assert_exit "goatcounter.sh -h"     zero ./tools/goatcounter.sh -h
assert_exit "bake-atlases.sh --help" zero ./tools/bake-atlases.sh --help
assert_exit "bake-atlases.sh -h"     zero ./tools/bake-atlases.sh -h
assert_exit "audit-pck.sh --help"    zero ./tools/audit-pck.sh --help
assert_exit "svg-preview.sh --help"  zero ./tools/svg-preview.sh --help
assert_exit "svg-preview.sh -h"      zero ./tools/svg-preview.sh -h
assert_exit "audit-pck.sh -h"        zero ./tools/audit-pck.sh -h
# Its help and its refusals are its Python file's own, so they need uv.
if command -v uv >/dev/null 2>&1; then
    assert_exit "render-models.sh --help"  zero ./tools/render-models.sh --help
    assert_exit "render-models.sh --bogus" nonzero ./tools/render-models.sh --bogus
    assert_exit "render-models.sh (unknown family)" nonzero ./tools/render-models.sh nobody
else
    echo "skip render-models.sh --help and refusals (no uv on PATH; CI's game job runs them)"
fi
assert_exit "cost-table.sh --help"   zero ./tools/cost-table.sh --help
assert_exit "cost-table.sh -h"       zero ./tools/cost-table.sh -h
assert_exit "prune-merged.sh --help" zero ./tools/prune-merged.sh --help
assert_exit "prune-merged.sh -h"     zero ./tools/prune-merged.sh -h
assert_exit "agent-status.sh --help" zero ./tools/agent-status.sh --help
assert_exit "agent-status.sh -h"     zero ./tools/agent-status.sh -h
assert_exit "machine-figures.sh --help" zero ./tools/machine-figures.sh --help
assert_exit "machine-figures.sh -h"     zero ./tools/machine-figures.sh -h
assert_exit "machine-setup.sh --help" zero ./tools/machine-setup.sh --help
assert_exit "machine-setup.sh -h"     zero ./tools/machine-setup.sh -h
assert_exit "update-pr.sh --help" zero ./tools/update-pr.sh --help
assert_exit "update-pr.sh -h"     zero ./tools/update-pr.sh -h
assert_exit "await-merge.sh --help" zero ./tools/await-merge.sh --help
assert_exit "await-merge.sh -h"     zero ./tools/await-merge.sh -h
assert_exit "request-ci.sh --help" zero ./tools/request-ci.sh --help
assert_exit "request-ci.sh -h"     zero ./tools/request-ci.sh -h
assert_exit "ci-local.sh --help" zero ./tools/ci-local.sh --help
assert_exit "ci-local.sh -h"     zero ./tools/ci-local.sh -h
assert_exit "game.sh --help" zero ./tools/game.sh --help
assert_exit "game.sh -h"     zero ./tools/game.sh -h
assert_exit "record.sh --help" zero ./game/recordings/steps/record.sh --help
assert_exit "record.sh -h"     zero ./game/recordings/steps/record.sh -h
assert_exit "count.sh --help" zero ./game/recordings/moments/count.sh --help
assert_exit "count.sh compared --help" zero ./game/recordings/moments/count.sh compared --help
assert_exit "test_runner_fixtures.sh --help" zero ./tools/test_runner_fixtures.sh --help
assert_exit "land-prs.sh --help" zero ./tools/land-prs.sh --help
assert_exit "land-prs.sh -h"     zero ./tools/land-prs.sh -h
assert_exit "new-name.sh --help" zero ./tools/new-name.sh --help
assert_exit "new-name.sh -h"     zero ./tools/new-name.sh -h
assert_exit "decisions.sh --help" zero ./tools/decisions.sh --help
assert_exit "decisions.sh -h"     zero ./tools/decisions.sh -h
assert_exit "queue.sh --help" zero ./tools/queue.sh --help
assert_exit "queue.sh -h"     zero ./tools/queue.sh -h

# ---------------------------------------- an unknown flag: rejected, usage, non-zero, no work ---
assert_exit "ci-costs.sh --bogus"        nonzero ./tools/ci-costs.sh --bogus
assert_exit "ci-costs.sh --runs (missing value)" nonzero ./tools/ci-costs.sh --runs
assert_exit "ci-costs.sh --runs (not a number)"  nonzero ./tools/ci-costs.sh --runs abc
assert_exit "ci-costs.sh (stray argument)"       nonzero ./tools/ci-costs.sh bogus-suite
assert_exit "ci-costs-merge.sh --bogus"          nonzero ./tools/ci-costs-merge.sh --bogus
assert_exit "ci-costs-merge.sh (no flags)"       nonzero ./tools/ci-costs-merge.sh
assert_exit "ci-costs-merge.sh --out (no value)" nonzero ./tools/ci-costs-merge.sh --frozen a --measured b --out
assert_exit "ci-costs-merge.sh (stray argument)" nonzero ./tools/ci-costs-merge.sh bogus
assert_exit "check.sh --bogus"        nonzero ./tools/check.sh --bogus
assert_exit "machine-figures.sh --bogus" nonzero ./tools/machine-figures.sh --bogus
assert_exit "machine-figures.sh (stray argument)" nonzero ./tools/machine-figures.sh bogus
assert_exit "machine-figures.sh --pid (no value)" nonzero ./tools/machine-figures.sh --pid
assert_exit "machine-setup.sh --bogus" nonzero ./tools/machine-setup.sh --bogus
assert_exit "machine-setup.sh (stray argument)" nonzero ./tools/machine-setup.sh bogus
assert_exit "machine-setup.sh --force (no such flag)" nonzero ./tools/machine-setup.sh --force
assert_exit "lint.sh --bogus-flag"    nonzero ./tools/lint.sh --bogus-flag
assert_exit "pycheck.sh --bogus"      nonzero ./tools/pycheck.sh --bogus
assert_exit "export-web.sh --bogus"   nonzero ./tools/export-web.sh --bogus
# export-web.sh refuses a CHANNEL that is neither "release" nor "rc" before any work: a misspelt
# "rc" read as the release would put the counter on the candidate's page. It may not reach Godot.
checks=$(( checks + 1 ))
rm -f "$GODOT_MARKER"
ew_out="$(CHANNEL=candidate ./tools/export-web.sh debug 2>&1)"
ew_status=$?
if [[ "$ew_status" -eq 0 ]] || [[ -f "$GODOT_MARKER" ]] || ! grep -q "CHANNEL" <<<"$ew_out"; then
    echo "FAIL export-web.sh refuses an unknown CHANNEL (exit $ew_status)" >&2
    printf '%s\n' "$ew_out" | sed 's/^/    /' >&2
    failures=$(( failures + 1 ))
else
    echo "ok   export-web.sh refuses an unknown CHANNEL"
fi
# The channel names export-web.sh accepts, defaults to and strips count.js for are BuildInfo's own
# (src/build_info.gd), so the game reads the channel the export baked: a drift would put /rc/ on
# the counter and on the root's save, and nothing else fails before the deploy.
checks=$(( checks + 1 ))
bi_rc="$(sed -n 's/^const RELEASE_CANDIDATE_CHANNEL := "\(.*\)"$/\1/p' src/build_info.gd)"
bi_release="$(sed -n 's/^const RELEASE_CHANNEL := "\(.*\)"$/\1/p' src/build_info.gd)"
if [[ -z "$bi_rc" || -z "$bi_release" ]] \
        || ! grep -qxF "    $bi_release|$bi_rc) ;;" tools/export-web.sh \
        || ! grep -qF "CHANNEL=\"\${CHANNEL:-$bi_release}\"" tools/export-web.sh \
        || ! grep -qF "if channel == \"$bi_rc\":" tools/export-web.sh; then
    echo "FAIL export-web.sh's channels are not BuildInfo's ('$bi_release', '$bi_rc')" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   export-web.sh's channels are BuildInfo's ('$bi_release', '$bi_rc')"
fi
assert_exit "serve-web.sh --bogus"    nonzero ./tools/serve-web.sh --bogus
assert_exit "sound-lab.sh --bogus"    nonzero ./tools/sound-lab.sh --bogus
assert_exit "sound-lab.sh --pass (there is one pass; the flag is gone)" nonzero ./tools/sound-lab.sh --pass pass-4
assert_exit "sound-lab.sh (bad port)" nonzero ./tools/sound-lab.sh notaport
assert_exit "release.sh --bogus"      nonzero ./tools/release.sh --bogus
assert_exit "release.sh rc minor (no candidate tag is cut)" nonzero ./tools/release.sh rc minor
assert_exit "run.sh --bogus"          nonzero ./tools/run.sh --bogus
assert_exit "shot.sh --bogus"         nonzero ./tools/shot.sh "$work_dir/shot-out.webp" 1 --bogus
assert_exit "trailer.sh --bogus"      nonzero ./tools/trailer.sh --bogus
assert_exit "trailer.sh --shot (missing name)" nonzero ./tools/trailer.sh --shot
assert_exit "trailer.sh --check-load (missing name)" nonzero ./tools/trailer.sh --check-load
assert_exit "trailer.sh --validate --shot (combined)" nonzero ./tools/trailer.sh --validate --shot choice
assert_exit "trailer.sh --list --shot (combined)" nonzero ./tools/trailer.sh --list --shot choice
assert_exit "trailer.sh --list --auditions (combined)" nonzero ./tools/trailer.sh --list --auditions
assert_exit "trailer.sh --selected --selected-remix (combined)" nonzero ./tools/trailer.sh --selected --selected-remix
# A reuse mode cuts the kept footage at the shot list's times, so a shot list that no longer
# matches the timeline final-score.json records for the base is refused before anything renders.
trailer_cut_dir="$work_dir/trailer-cut"
mkdir -p "$trailer_cut_dir"
jq '(.shots[] | select(.name == "choice") | .length) = 6' tools/trailer/shots.json > "$trailer_cut_dir/shorter.json"
for trailer_reuse_mode in selected-reuse selected-remix; do
    checks=$(( checks + 1 ))
    trailer_cut_output="$(TRAILER_SHOTS="$trailer_cut_dir/shorter.json" TRAILER_OUT="$trailer_cut_dir/out" \
        ./tools/trailer.sh "--$trailer_reuse_mode" 2>&1)"
    trailer_cut_status=$?
    if [[ "$trailer_cut_status" -ne 0 && "$trailer_cut_output" == *"no longer matches the timeline the retained base was cut with"* ]]; then
        echo "ok   trailer.sh --$trailer_reuse_mode refuses a changed choice length"
    else
        echo "FAIL trailer.sh --$trailer_reuse_mode accepted a changed choice length (status $trailer_cut_status): $trailer_cut_output" >&2
        failures=$(( failures + 1 ))
    fi
done
# The unchanged shot list passes that check and reaches the retained-footage check instead (past
# the uv and ffmpeg requirements and current atlases, so only where all are present; the refusals
# above need none of them, and the case says `skip` where one is missing). CI's `game` job, which
# has the baked atlases, uv and ffmpeg, is where it runs on every pull request. The editorial font
# is not a precondition: the check is about the retained manifests, which trailer.sh reads after it
# has resolved the font, so a stub `fc-match` answers the family asked for with a file that exists
# (Georgia is a proprietary font a Linux runner does not ship).
checks=$(( checks + 1 ))
# trailer.sh rebuilds stale atlases through tools/check.sh, which the stubbed GODOT here cannot do,
# so a checkout whose atlases were never baked never reaches the check and the case says `skip`.
atlases_current() { ./tools/bake-atlases.sh --check >/dev/null 2>&1; }
trailer_font_stub="$work_dir/trailer-font-stub"
mkdir -p "$trailer_font_stub"
cat > "$trailer_font_stub/fc-match" <<'STUB'
#!/usr/bin/env bash
# fc-match -f FORMAT FAMILY: the file is this script, the family is the one asked for.
if [[ "$2" == *'%{file}'* ]]; then echo "$0"; else echo "$3"; fi
STUB
chmod +x "$trailer_font_stub/fc-match"
trailer_cut_output=""
if atlases_current && command -v jq >/dev/null 2>&1; then
    trailer_cut_output="$(PATH="$trailer_font_stub:$PATH" TRAILER_OUT="$trailer_cut_dir/out" ./tools/trailer.sh --selected-remix 2>&1)"
fi
if ! command -v uv >/dev/null 2>&1; then
    echo "skip trailer.sh --selected-remix retained-footage check (no uv on PATH; CI's game job runs it)"
elif ! command -v ffmpeg >/dev/null 2>&1; then
    echo "skip trailer.sh --selected-remix retained-footage check (no ffmpeg on PATH; CI's game job runs it)"
elif ! command -v jq >/dev/null 2>&1; then
    echo "skip trailer.sh --selected-remix retained-footage check (no jq on PATH; CI's game job runs it)"
elif ! atlases_current; then
    echo "skip trailer.sh --selected-remix retained-footage check (no current atlases in this checkout; CI's game job bakes them and runs it)"
elif [[ "$trailer_cut_output" == *"requires the retained selected base"* ]]; then
    echo "ok   trailer.sh --selected-remix with the recorded timeline reaches the retained-footage check"
else
    echo "FAIL trailer.sh --selected-remix did not reach the retained-footage check: $trailer_cut_output" >&2
    failures=$(( failures + 1 ))
fi
assert_exit "record.sh --bogus"       nonzero ./tools/record.sh --bogus
assert_exit "record.sh (no flags)"    nonzero ./tools/record.sh
assert_exit "record.sh --this-is-not-a-dev-flag" nonzero ./tools/record.sh --this-is-not-a-dev-flag
assert_exit "record.sh --out (missing name)" nonzero ./tools/record.sh --out
assert_exit "record.sh --out --recipe (missing name)" nonzero ./tools/record.sh --out --recipe scene.json
assert_exit "record.sh --recipe-validate (owned)" nonzero ./tools/record.sh --recipe-validate
assert_exit "record.sh refuses free recipe before launch" nonzero env GODOT=/missing/godot ./tools/record.sh --recipe scene.json --recipe-mode free
assert_exit "stats.sh --bogus"        nonzero ./tools/stats.sh --bogus
assert_exit "telemetry.sh --bogus"    nonzero ./tools/telemetry.sh --bogus
assert_exit "clip.sh --bogus"         nonzero ./tools/clip.sh --bogus
assert_exit "reference.sh --bogus"    nonzero ./tools/reference.sh --bogus
assert_exit "reference.sh --cover without a value" nonzero ./tools/reference.sh --cover
assert_exit "reference.sh --cover with two files" nonzero ./tools/reference.sh --cover 1,2,3,4 a b
assert_exit "goatcounter.sh --bogus"  nonzero ./tools/goatcounter.sh --bogus
assert_exit "bake-atlases.sh --bogus" nonzero ./tools/bake-atlases.sh --bogus
# --check and --force mean opposite things about whether anything may be written, so asking for
# both is a typo rather than a preference, and it is rejected before either happens.
assert_exit "bake-atlases.sh --check --force" nonzero ./tools/bake-atlases.sh --check --force
# --without-godot asks cargo and not the engine, and each refusal comes before either is started.
# What the flags do for that bake is tools/test_bake_atlases.py's, on a tree of its own.
assert_exit "bake-atlases.sh --without-godot --check --force" nonzero ./tools/bake-atlases.sh --without-godot --check --force
assert_exit "bake-atlases.sh --without-godot --bogus" nonzero ./tools/bake-atlases.sh --without-godot --bogus
assert_exit "bake-atlases.sh --without-godot --help" zero ./tools/bake-atlases.sh --without-godot --help
assert_exit "bake-atlases.sh --test-without-godot --svg" nonzero ./tools/bake-atlases.sh --test-without-godot --svg
assert_exit "audit-pck.sh --bogus"    nonzero ./tools/audit-pck.sh --bogus
assert_exit "svg-preview.sh --bogus"  nonzero ./tools/svg-preview.sh --bogus
assert_exit "svg-preview.sh (no files)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev"
assert_exit "svg-preview.sh (missing file)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" "$work_dir/none.svg"
assert_exit "svg-preview.sh (two SVGs of one name)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" art/icon_stroller.svg art/icon_stroller.svg
assert_exit "svg-preview.sh (zero scale)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" --scale 0 art/icon_stroller.svg

# shot.sh writes WebP, the format of a picture kept as evidence; a PNG is asked for with --png, and the name
# has to say the same as the switch, so nothing is written under another name.
assert_exit "shot.sh out.png (no --png)"  nonzero ./tools/shot.sh "$work_dir/shot-format.png" 1
assert_exit "shot.sh --png out.webp"      nonzero ./tools/shot.sh --png "$work_dir/shot-format.webp" 1
assert_exit "shot.sh out.jpg"             nonzero ./tools/shot.sh "$work_dir/shot-format.jpg" 1
assert_exit "shot.sh --png alone"         nonzero ./tools/shot.sh --png
assert_exit "scene-recipes.sh --png --bogus" nonzero ./tools/scene-recipes.sh --png --bogus
assert_exit "svg-preview.sh --png (no files)" nonzero ./tools/svg-preview.sh --png --out "$work_dir/prev"
assert_exit "clip.sh --crop (missing value)"  nonzero ./tools/clip.sh --crop
assert_exit "clip.sh --crop (not four numbers)" nonzero ./tools/clip.sh --crop 1,2 burst
assert_exit "clip.sh --mp4 --crop"            nonzero ./tools/clip.sh --mp4 --crop 0,0,8,8 burst
assert_exit "audit-pck.sh (two packs)" nonzero ./tools/audit-pck.sh one.pck two.pck
assert_exit "cost-table.sh --bogus"   nonzero ./tools/cost-table.sh --bogus
assert_exit "prune-merged.sh --bogus" nonzero ./tools/prune-merged.sh --bogus feature/x
# With no branch named there is nothing it may safely touch, so it refuses rather than sweeping.
assert_exit "prune-merged.sh (no branch)" nonzero ./tools/prune-merged.sh
assert_exit "agent-status.sh --bogus" nonzero ./tools/agent-status.sh --bogus
assert_exit "update-pr.sh --bogus" nonzero ./tools/update-pr.sh --bogus
# With nothing to update there is nothing it may safely fetch or merge, so it refuses rather
# than guessing a target.
assert_exit "update-pr.sh (no target)" nonzero ./tools/update-pr.sh
assert_exit "update-pr.sh (two targets)" nonzero ./tools/update-pr.sh 1 2
assert_exit "await-merge.sh --verbose (no PR)" nonzero ./tools/await-merge.sh --verbose
assert_exit "await-merge.sh --bogus"       nonzero ./tools/await-merge.sh --bogus 1
assert_exit "await-merge.sh (no PR)"       nonzero ./tools/await-merge.sh
assert_exit "await-merge.sh (bad PR)"      nonzero ./tools/await-merge.sh abc
assert_exit "await-merge.sh --max-poll (no value)" nonzero ./tools/await-merge.sh --max-poll
assert_exit "await-merge.sh --max-poll (not a number)" nonzero ./tools/await-merge.sh --max-poll x 1
assert_exit "request-ci.sh --bogus"  nonzero ./tools/request-ci.sh --bogus 1
assert_exit "request-ci.sh (no PR)"  nonzero ./tools/request-ci.sh
assert_exit "request-ci.sh (bad PR)" nonzero ./tools/request-ci.sh abc
assert_exit "game.sh (no command)"      nonzero ./tools/game.sh
assert_exit "game.sh --bogus"            nonzero ./tools/game.sh --bogus
assert_exit "game.sh check --bogus"      nonzero ./tools/game.sh check --bogus
assert_exit "game.sh check (no such crate)" nonzero ./tools/game.sh check nobody
assert_exit "game.sh check (stray word)" nonzero ./tools/game.sh check her cars
assert_exit "game.sh test (no crate)"    nonzero ./tools/game.sh test
assert_exit "game.sh page (stray word)"  nonzero ./tools/game.sh page her
# What follows `steps` is the program's own to refuse, which its tests hold (crates/runner-and-comparer, cli/tests.rs).
assert_exit "record.sh (no word)" nonzero ./game/recordings/steps/record.sh
assert_exit "record.sh (--bogus)" nonzero ./game/recordings/steps/record.sh --bogus
assert_exit "record.sh (no walk)" nonzero ./game/recordings/steps/record.sh out.walk
assert_exit "record.sh (no dev flags)" nonzero ./game/recordings/steps/record.sh out.walk day --steps 3 --
assert_exit "record.sh (unknown dev flag)" nonzero ./game/recordings/steps/record.sh out.walk day -- --bogus
assert_exit "record.sh (steps no number)" nonzero ./game/recordings/steps/record.sh out.walk day --steps x -- --seed 1
assert_exit "record.sh (whole backward)" nonzero ./game/recordings/steps/record.sh out.walk day --whole 5-3 -- --seed 1
assert_exit "record.sh (of alone)" nonzero ./game/recordings/steps/record.sh out.walk day --of 9 -- --seed 1
assert_exit "record.sh (no such folder)" nonzero ./game/recordings/steps/record.sh no-such-folder/out.walk day -- --seed 1
assert_exit "record.sh (small, stray word)" nonzero ./game/recordings/steps/record.sh small a b
assert_exit "record.sh (alone, no walk)" nonzero ./game/recordings/steps/record.sh alone
assert_exit "record.sh (then, no route)" nonzero ./game/recordings/steps/record.sh out.walk day --then 2s -- --seed 1
assert_exit "record.sh (from, no then)" nonzero ./game/recordings/steps/record.sh out.walk day --from 9 -- --seed 1 --route home
assert_exit "record.sh (moments, no walk)" nonzero ./game/recordings/steps/record.sh moments out
assert_exit "count.sh (no word)" nonzero ./game/recordings/moments/count.sh
assert_exit "count.sh compared (no such folder)" nonzero ./game/recordings/moments/count.sh compared no-such-folder .
assert_exit "count.sh compared (no recordings)" nonzero ./game/recordings/moments/count.sh compared .
assert_exit "count.sh compared --bogus" nonzero ./game/recordings/moments/count.sh compared --bogus .
assert_exit "game.sh steps (no command)" nonzero ./tools/game.sh steps
# What follows `scenes` is its program's to refuse as well (crates/scene-recipes, cli/tests.rs).
assert_exit "game.sh costs (no file)"    nonzero ./tools/game.sh costs
assert_exit "game.sh placements (not a number)" nonzero ./tools/game.sh placements many
assert_exit "game.sh placements (no city)" nonzero ./tools/game.sh placements 0
assert_exit "game.sh placements (stray word)" nonzero ./tools/game.sh placements 3 4
assert_exit "ci-local.sh --bogus"    nonzero ./tools/ci-local.sh --bogus
assert_exit "ci-local.sh (stray word)" nonzero ./tools/ci-local.sh gates
assert_exit "ci-local.sh --jobs (no value)" nonzero ./tools/ci-local.sh --jobs
assert_exit "ci-local.sh --jobs 0"   nonzero ./tools/ci-local.sh --jobs 0
assert_exit "ci-local.sh --only (unknown part)" nonzero ./tools/ci-local.sh --only gates,everything
assert_exit "ci-local.sh --browser (no such program)" nonzero ./tools/ci-local.sh --browser /no/such/chrome
assert_exit "test_runner_fixtures.sh (stray word)" nonzero ./tools/test_runner_fixtures.sh all
assert_exit "land-prs.sh --bogus"    nonzero ./tools/land-prs.sh --bogus 1
# With no PR number there is nothing to land, and a non-numeric argument is not a PR number --
# both are rejected before any gh call, same as a real PR number would trigger one.
assert_exit "land-prs.sh (no PR)"        nonzero ./tools/land-prs.sh
assert_exit "land-prs.sh (bad PR number)" nonzero ./tools/land-prs.sh abc
assert_exit "land-prs.sh --timeout (no longer a flag)" nonzero ./tools/land-prs.sh --timeout 5 1
assert_exit "new-name.sh --bogus" nonzero ./tools/new-name.sh --bogus todo "x"
# A name with no kind or no title would write an empty or an unfindable thing, so it writes none.
assert_exit "new-name.sh (no title)" nonzero ./tools/new-name.sh todo
assert_exit "new-name.sh (unknown kind)" nonzero ./tools/new-name.sh entry "x"
assert_exit "new-name.sh --entry on a todo" nonzero ./tools/new-name.sh todo --entry M1 "x"
assert_exit "new-name.sh --priority on a review" nonzero ./tools/new-name.sh review --priority now "x"
assert_exit "new-name.sh --priority (unknown band)" nonzero ./tools/new-name.sh todo --priority soon "x"
assert_exit "new-name.sh --priority (missing value)" nonzero ./tools/new-name.sh todo --priority
assert_exit "decisions.sh --bogus" nonzero ./tools/decisions.sh --bogus
assert_exit "decisions.sh --in (unknown folder)" nonzero ./tools/decisions.sh --in archive M129
assert_exit "queue.sh --bogus" nonzero ./tools/queue.sh --bogus
assert_exit "queue.sh --band (unknown band)" nonzero ./tools/queue.sh --band soon
assert_exit "queue.sh --band (missing value)" nonzero ./tools/queue.sh --band
assert_exit "queue.sh (a stray word)" nonzero ./tools/queue.sh next

# A bare `--` before the flags -- Godot's own separator, and the form the docs quote -- is
# accepted by run.sh and shot.sh and dropped before forwarding, so the stub sees the flags and
# exactly one `--` (the script's own). Launching the stub is the expected outcome here.
assert_launch() {
    local label="$1"
    shift
    checks=$(( checks + 1 ))
    rm -f "$GODOT_MARKER" "$GODOT_ARGS"
    local out status
    out="$("$@" 2>&1)"
    status=$?
    if [[ "$status" -ne 0 || ! -f "$GODOT_MARKER" ]]; then
        echo "FAIL $label: expected a launch and exit 0, got $status" >&2
        printf '%s\n' "$out" | sed 's/^/    /' >&2
        failures=$(( failures + 1 ))
        return
    fi
    local dashes
    dashes="$(grep -c -x -- '--' "$GODOT_ARGS")"
    if [[ "$dashes" -ne 1 ]] || ! grep -q -x -- '--overview' "$GODOT_ARGS"; then
        echo "FAIL $label: Godot got $dashes bare '--' (want 1) or lost --overview" >&2
        sed 's/^/    /' "$GODOT_ARGS" >&2
        failures=$(( failures + 1 ))
        return
    fi
    echo "ok   $label"
}
# Both launch paths repair before they start the game: run.sh rebuilds .godot's class cache when
# a class_name is missing from it, and run.sh and shot.sh both rebuild the baked atlas pages
# through tools/check.sh when a source hash has moved. Neither repair can succeed with the stub
# standing in for Godot -- it registers no class and bakes no page -- so each script correctly
# refuses to launch, which is not what these two cases are about.
#
# So each runs only where its own precondition is already met, which is a developer's checkout,
# and says so loudly where it is not. What a skip costs is only the proof that a leading `--` is
# dropped and the flags still arrive; the --help and rejection cases above cover both scripts
# everywhere, including on a runner with nothing built.

# A page whose group no longer exists is staleness, and --check has to say so by name -- the case
# that reaches the player is a group folded into another (head_indicators into ui), whose page
# then sits in assets/atlases/baked/ with every input hash still agreeing. It is not a picture
# anything loads, but that folder is imported, so the engine exports it into the pack.
#
# Only checked where the atlases are already current, for the same reason the two launch cases
# above are: on a checkout with nothing baked, --check is already non-zero for a different reason
# and would pass this vacuously. It plants the page and takes it away again itself; the bake that
# removes one for real needs the engine, which the stub above is not.
checks=$(( checks + 1 ))
if atlases_current; then
    planted="$root/assets/atlases/baked/zz_no_such_group.png"
    cp "$root/assets/atlases/baked/ui.png" "$planted"
    reason="$(./tools/bake-atlases.sh --check 2>&1)"
    status=$?
    rm -f "$planted"
    if [[ $status -eq 0 ]]; then
        echo "FAIL bake-atlases.sh --check called a tree with an orphan page current" >&2
        failures=$(( failures + 1 ))
    elif ! grep -q "zz_no_such_group.png" <<<"$reason"; then
        echo "FAIL bake-atlases.sh --check did not name the orphan page: $reason" >&2
        failures=$(( failures + 1 ))
    else
        echo "ok   bake-atlases.sh --check names a page no group claims"
    fi
    if ! atlases_current; then
        echo "FAIL the orphan-page case left the tree stale" >&2
        failures=$(( failures + 1 ))
    fi
else
    echo "skip bake-atlases.sh --check orphan page (no current atlases in this checkout; CI's game job runs it)"
fi

if [[ -f "$root/.godot/global_script_class_cache.cfg" ]] && atlases_current; then
    assert_launch "run.sh -- --overview (separator dropped)" ./tools/run.sh -- --overview
else
    echo "skip run.sh -- --overview (no import cache or no current atlases in this checkout; CI's game job runs it)"
fi
if atlases_current; then
    assert_launch "shot.sh ... -- --overview (separator dropped)" ./tools/shot.sh --png "$work_dir/shot-sep.png" 1 -- --overview
else
    echo "skip shot.sh ... -- --overview (no current atlases in this checkout; CI's game job runs it)"
fi
# And only there: a `--` after a flag is not a separator, it is a stray word.
assert_exit "run.sh --overview -- (late separator)"  nonzero ./tools/run.sh --overview -- --debug
assert_exit "shot.sh ... --overview -- (late separator)" nonzero ./tools/shot.sh "$work_dir/shot-sep2.webp" 1 --overview --

# A run.sh / shot.sh dev flag missing its required value is the other rejected shape -- checked
# once each here since lib_dev_flags.sh's own arity handling already has a focused smoke test in
# its validate_dev_flags() cases; this only proves the two callers actually wired it in.
assert_exit "run.sh --seed (missing value)"  nonzero ./tools/run.sh --seed
# A setting's value (dev_flags.gd's DEV_FLAG_VALUES) is refused before Godot starts where it has another form.
assert_exit "run.sh --up-the-screen (missing value)"   nonzero ./tools/run.sh --up-the-screen 0.643
assert_exit "run.sh --up-the-screen (under its range)" nonzero ./tools/run.sh --up-the-screen 0.39 1
assert_exit "run.sh --up-the-screen (over its range)"  nonzero ./tools/run.sh --up-the-screen 1 1.01
assert_exit "run.sh --up-the-screen (no number)"       nonzero ./tools/run.sh --up-the-screen 1 fast
assert_exit "run.sh --block (under its range)"         nonzero ./tools/run.sh --block 9x13
assert_exit "run.sh --block (one number)"              nonzero ./tools/run.sh --block 13
assert_exit "run.sh --block (no whole number)"         nonzero ./tools/run.sh --block 10x12.5
assert_exit "run.sh --streets-up (over its range)"     nonzero ./tools/run.sh --streets-up 80,210
assert_exit "run.sh --lead-grows (over its range)"     nonzero ./tools/run.sh --lead-grows 200
assert_exit "run.sh --lead-grows (under its range)"    nonzero ./tools/run.sh --lead-grows -1
assert_exit "run.sh --lead-grows (no number)"          nonzero ./tools/run.sh --lead-grows far
assert_exit "run.sh --lead-grows (over its range down)" nonzero ./tools/run.sh --lead-grows 80 46
assert_exit "shot.sh --meters (missing values)" nonzero ./tools/shot.sh "$work_dir/shot-out2.webp" 1 --meters 3

# -------------------------------------------- --route + --screenshot: refused, not raced ---
# M195: RouteRig (src/dev/route_rig.gd) quits the process itself the moment she arrives, which can
# beat --screenshot's own --after timer, so the combination could silently write nothing rather
# than a picture. reject_route_with_screenshot() is the shared function both scripts call before
# ever launching Godot -- checked directly here since its own message does not say "usage" (it is
# not a malformed flag, it is a conflict between two well-formed ones), so assert_exit's own grep
# does not fit it.
PROJECT_DIR="$root"
# shellcheck source=tools/lib_dev_flags.sh
source "$root/tools/lib_dev_flags.sh"
checks=$(( checks + 1 ))
if reject_route_with_screenshot --route mark --screenshot out.png; then
    echo "FAIL reject_route_with_screenshot: --route with --screenshot was accepted" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_route_with_screenshot refuses --route with --screenshot"
fi
checks=$(( checks + 1 ))
if ! reject_route_with_screenshot --route mark --seed 1; then
    echo "FAIL reject_route_with_screenshot: a plain --route was refused" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_route_with_screenshot leaves a plain --route alone"
fi
checks=$(( checks + 1 ))
if ! reject_route_with_screenshot --screenshot out.png --seed 1; then
    echo "FAIL reject_route_with_screenshot: a plain --screenshot was refused" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_route_with_screenshot leaves a plain --screenshot alone"
fi

# --walk, --flee, --press and --tap move her only where a screenshot rig carries them
# (RunConfig.screenshot_rig()): refused with no launch when nothing does, accepted when something does.
for input in "--walk 3n" "--flee" "--press pause 1" "--tap 1 1"; do
    # shellcheck disable=SC2086
    set -- $input
    checks=$(( checks + 1 ))
    if reject_input_flag_without_carrier live --seed 1 "$@" 2>/dev/null; then
        echo "FAIL reject_input_flag_without_carrier: $1 with no rig was accepted" >&2
        failures=$(( failures + 1 ))
    else
        echo "ok   reject_input_flag_without_carrier refuses $1 with no rig"
    fi
    for carrier in "--screenshot out.png" "--frame-trace --after 25" "--frame-record --after 25"; do
        checks=$(( checks + 1 ))
        # shellcheck disable=SC2086
        if ! reject_input_flag_without_carrier live --seed 1 "$@" $carrier 2>/dev/null; then
            echo "FAIL reject_input_flag_without_carrier: $1 with $carrier was refused" >&2
            failures=$(( failures + 1 ))
        fi
    done
done
checks=$(( checks + 1 ))
if reject_input_flag_without_carrier live --walk 3n --frame-record 2>/dev/null; then
    echo "FAIL reject_input_flag_without_carrier: --walk beside a --frame-record with no --after was accepted" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_input_flag_without_carrier wants --after beside --frame-record"
fi
checks=$(( checks + 1 ))
if reject_input_flag_without_carrier recording --walk 3n 2>/dev/null; then
    echo "FAIL reject_input_flag_without_carrier: a recording with --walk and no --after was accepted" >&2
    failures=$(( failures + 1 ))
elif ! reject_input_flag_without_carrier recording --walk 3n --after 5 2>/dev/null; then
    echo "FAIL reject_input_flag_without_carrier: a recording with --walk and --after was refused" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_input_flag_without_carrier takes a recording bounded by --after as a carrier"
fi
checks=$(( checks + 1 ))
if ! reject_input_flag_without_carrier live --seed 1 --day 3 2>/dev/null; then
    echo "FAIL reject_input_flag_without_carrier: a line with no input flag was refused" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   reject_input_flag_without_carrier leaves a line with no input flag alone"
fi

# A recording of a recipe with --walk gets the recipe's own refusal, not the carrier message.
out="$(./tools/record.sh --recipe "$work_dir/none.json" --walk 3n 2>&1)"
checks=$(( checks + 1 ))
if grep -q "nothing to carry it" <<<"$out"; then
    echo "FAIL record.sh --recipe --walk: the carrier message was given for a recipe line" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   record.sh --recipe --walk leaves the refusal to the recipe's own checks"
fi

rm -f "$GODOT_MARKER"
out="$(./tools/run.sh --no-save --seed 1 --walk 3n 2>&1)"
status=$?
checks=$(( checks + 1 ))
if [[ $status -eq 0 ]]; then
    echo "FAIL run.sh --walk with no rig: expected a non-zero exit, got 0" >&2
    failures=$(( failures + 1 ))
elif ! grep -q -- "--screenshot" <<<"$out"; then
    echo "FAIL run.sh --walk with no rig: the message did not name what carries it" >&2
    failures=$(( failures + 1 ))
elif [[ -f "$GODOT_MARKER" ]]; then
    echo "FAIL run.sh --walk with no rig: launched Godot" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   run.sh --walk with no rig is refused before any launch"
fi

rm -f "$GODOT_MARKER"
out="$(./tools/shot.sh "$work_dir/shot-route.webp" 1 --route mark 2>&1)"
status=$?
checks=$(( checks + 1 ))
if [[ $status -eq 0 ]]; then
    echo "FAIL shot.sh --route (implicit --screenshot): expected a non-zero exit, got 0" >&2
    failures=$(( failures + 1 ))
elif ! grep -qi -- "--route" <<<"$out"; then
    echo "FAIL shot.sh --route: rejection message did not mention --route" >&2
    printf '%s\n' "$out" | sed 's/^/    /' >&2
    failures=$(( failures + 1 ))
elif [[ -f "$GODOT_MARKER" ]]; then
    echo "FAIL shot.sh --route: launched Godot despite the conflict" >&2
    failures=$(( failures + 1 ))
else
    echo "ok   shot.sh --route (implicit --screenshot) is refused before any launch"
fi

# test.sh's own --shard and --record-costs get the same treatment as the rest of tools/: every
# malformed shape is rejected -- usage, non-zero, no launch -- before the import pass that would
# otherwise touch the Godot stub.
assert_exit "test.sh --shard (missing value)" nonzero ./tools/test.sh --shard
assert_exit "test.sh --shard (not I/N)"       nonzero ./tools/test.sh --shard bogus
assert_exit "test.sh --shard 9/8 (I > N)"     nonzero ./tools/test.sh --shard 9/8
assert_exit "test.sh --shard 0/8 (I < 1)"     nonzero ./tools/test.sh --shard 0/8
assert_exit "test.sh --record-costs (with a filter)" nonzero ./tools/test.sh --record-costs bogus
assert_exit "test.sh --shuffle (missing value)"  nonzero ./tools/test.sh --shuffle
assert_exit "test.sh --shuffle (not a number)"   nonzero ./tools/test.sh --shuffle bogus
assert_exit "test.sh --shuffle (negative)"       nonzero ./tools/test.sh --shuffle -3
assert_exit "test.sh --shuffle (twice)"          nonzero ./tools/test.sh --shuffle 1 --shuffle 2 crowd
assert_exit "test.sh --repeat (missing value)"   nonzero ./tools/test.sh crowd --repeat
assert_exit "test.sh --repeat (not a number)"    nonzero ./tools/test.sh --repeat 2.5 crowd
assert_exit "test.sh --repeat 0"                 nonzero ./tools/test.sh --repeat 0 crowd
assert_exit "test.sh --repeat (twice)"           nonzero ./tools/test.sh --repeat 1 --repeat 2 crowd
assert_exit "test.sh --record-costs --repeat"    nonzero ./tools/test.sh --record-costs --repeat 2

if [[ -e "$work_dir/shot-out.webp" || -e "$work_dir/shot-out2.webp" ]]; then
    echo "FAIL: a rejected shot.sh run wrote its output file anyway" >&2
    failures=$(( failures + 1 ))
fi

# ---------------------------- README.md's Dev flags table stays in step with DEV_FLAG_TABLE ---
# The table in src/dev/dev_flags.gd is the accept-list run.sh and shot.sh validate against and
# is shape only (see lib_dev_flags.sh); README.md's "Dev flags" section is the semantics -- what
# each flag means. Nothing enforces the two staying in step except this: every flag named in the
# table must still appear, literally, somewhere in that one section.
PROJECT_DIR="$root"
# shellcheck source=tools/lib_dev_flags.sh
source "$root/tools/lib_dev_flags.sh"
readme_section="$(sed -n '/^## Dev flags$/,/^## /p' "$root/README.md" | sed '$d')"
while read -r flag; do
    checks=$(( checks + 1 ))
    if grep -qF -- "$flag" <<<"$readme_section"; then
        echo "ok   README documents $flag"
    else
        echo "FAIL $flag is in dev_flags.gd's DEV_FLAG_TABLE but not in README.md's Dev flags section" >&2
        failures=$(( failures + 1 ))
    fi
done < <(dev_flag_names)

# --------------------- tools/trailer.sh's kill deadline follows the shot's length, not the day's ---
checks=$(( checks + 1 ))
if rig_flag_present --recipe scene.json --recipe-mode scripted \
    && ! rig_flag_present --recipe scene.json \
    && ! rig_flag_present --recipe-mode free --recipe scene.json; then
    echo "ok   scripted recipes are supervised while free recipes keep physical input"
else
    echo "FAIL recipe rig detection disagrees with the game" >&2
    failures=$(( failures + 1 ))
fi

checks=$(( checks + 1 ))
free_record_output="$(GODOT=/missing/godot ./tools/record.sh --recipe scene.json --recipe-mode free 2>&1)"
if [[ "$free_record_output" == *"requires --recipe-mode scripted"* ]]; then
    echo "ok   free recipe recording is refused before checking Godot"
else
    echo "FAIL free recipe recording lacks its specific mode diagnostic" >&2
    failures=$(( failures + 1 ))
fi

checks=$(( checks + 1 ))
cp scene-recipes/trailer-birds.json "$work_dir/relative.json"
cp scene-recipes/trailer-birds.json "$work_dir/second.json"
two_output="$(GODOT="$GODOT_STUB" "$root/tools/scene-recipes.sh" --recipe "$work_dir/relative.json" \
    --recipe "$work_dir/second.json" --output "$work_dir/two" 2>&1)"
two_status=$?
if [[ "$two_status" -ne 0 && "$two_output" == *"2 of 2 scenes failed: relative second"* ]]; then
    echo "ok   scene-recipes plays the next scene after a failed one and names them all"
else
    echo "FAIL scene-recipes after a failed scene ($two_status): $two_output" >&2
    failures=$(( failures + 1 ))
fi

checks=$(( checks + 1 ))
relative_output="$(cd "$work_dir" && GODOT="$GODOT_STUB" "$root/tools/scene-recipes.sh" --recipe relative.json --output captures 2>&1)"
if [[ "$relative_output" == *"scene assertions failed:"*"relative.json"*"log:"* ]] \
    && grep -qF "$work_dir/relative.json" "$GODOT_ARGS"; then
    echo "ok   caller-relative recipes are resolved and failed assertions name their log"
else
    echo "FAIL caller-relative recipe or failure diagnostic: $relative_output" >&2
    failures=$(( failures + 1 ))
fi
# A successful engine exit and passing manifest must not hide its diagnostics, on either
# the action or screenshot path. The capture stub writes the still and provenance too.
# Exercise the real runner and shot wrapper without depending on this checkout's baked art:
# the no-Godot Linux gate has no atlas cache, and its engine stub cannot repair one. Only that
# unrelated prerequisite is stubbed; flag validation, process supervision and log checks stay real.
recipe_project="$work_dir/recipe-project"
mkdir -p "$recipe_project/tools" "$recipe_project/src/dev"
cp tools/scene-recipes.sh tools/shot.sh tools/lib_dev_flags.sh tools/lib_disk_headroom.sh tools/lib_quiet_machine.sh tools/lib_platform.sh "$recipe_project/tools/"
cp src/dev/dev_flags.gd "$recipe_project/src/dev/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$recipe_project/tools/bake-atlases.sh"
chmod +x "$recipe_project/tools/bake-atlases.sh"
recipe_stub="$work_dir/recipe-stub.sh"
cat > "$recipe_stub" <<'EOF'
#!/usr/bin/env bash
set -eu
capture=false
manifest=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --recipe-manifest) manifest="$2"; shift 2 ;;
        --screenshot) capture=true; touch "$2"; shift 2 ;;
        *) shift ;;
    esac
done
[[ -z "$manifest" ]] || echo '{"playback_complete":true,"observations":[{"passed":true}]}' > "$manifest"
if $capture; then
    touch "$NAPPY_RECIPE_TEST_LOG"
    echo "[Telemetry] $NAPPY_RECIPE_TEST_LOG"
fi
if [[ "$NAPPY_RECIPE_TEST_PATH" == action ]] || $capture; then
    echo "$NAPPY_RECIPE_TEST_ERROR"
fi
exit 0
EOF
chmod +x "$recipe_stub"
# The default path: the game's PNG goes to a scratch file and the converter makes the named WebP from it. The
# converter itself is tools/test_evidence_picture.py's; here a stand-in for uv records what it is handed.
fake_uv="$work_dir/fake-uv"
mkdir -p "$fake_uv"
cat > "$fake_uv/uv" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$NAPPY_FAKE_UV_ARGS"
: > "${@: -1}"
EOF
chmod +x "$fake_uv/uv"
export NAPPY_FAKE_UV_ARGS="$work_dir/fake-uv-args"
checks=$(( checks + 1 ))
rm -f "$NAPPY_FAKE_UV_ARGS" "$work_dir/wired.webp"
if PATH="$fake_uv:$PATH" "$recipe_project/tools/shot.sh" "$work_dir/wired.webp" 1 >"$work_dir/wired.log" 2>&1 \
        && grep -q '/tools/evidence_picture.py$' "$NAPPY_FAKE_UV_ARGS" \
        && grep -q '/nappy-shot\..*/shot.png$' "$NAPPY_FAKE_UV_ARGS" \
        && grep -qx "$work_dir/wired.webp" "$NAPPY_FAKE_UV_ARGS" \
        && [[ ! -e "$(grep '/shot.png$' "$NAPPY_FAKE_UV_ARGS")" ]]; then
    echo "ok   shot.sh converts the game's PNG into the named WebP and removes the scratch file"
else
    echo "FAIL shot.sh did not hand its PNG to the WebP writer" >&2
    cat "$work_dir/wired.log" >&2
    failures=$(( failures + 1 ))
fi
checks=$(( checks + 1 ))
rm -f "$NAPPY_FAKE_UV_ARGS"
if PATH="$fake_uv:$PATH" "$recipe_project/tools/shot.sh" --png "$work_dir/wired.png" 1 >"$work_dir/wired.log" 2>&1 \
        && [[ -f "$work_dir/wired.png" && ! -e "$NAPPY_FAKE_UV_ARGS" ]]; then
    echo "ok   shot.sh --png keeps the game's PNG and converts nothing"
else
    echo "FAIL shot.sh --png" >&2
    cat "$work_dir/wired.log" >&2
    failures=$(( failures + 1 ))
fi
# --exact is Godot's flag and no word of the game's, so it stands before the --, and only where it was asked for.
exact_stub="$work_dir/exact-stub.sh"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "%s"\ntouch "%s"\n' "$work_dir/exact-args" "$work_dir/exact.png" > "$exact_stub"
chmod +x "$exact_stub"
checks=$(( checks + 1 ))
GODOT="$exact_stub" "$recipe_project/tools/shot.sh" --png "$work_dir/exact.png" 1 --seed 7 >"$work_dir/exact.log" 2>&1
exact_without="$(grep -c -x -e --fixed-fps "$work_dir/exact-args")"
GODOT="$exact_stub" "$recipe_project/tools/shot.sh" --png --exact "$work_dir/exact.png" 1 --seed 7 >>"$work_dir/exact.log" 2>&1
if [[ "$exact_without" == 0 ]] && tr '\n' ' ' < "$work_dir/exact-args" | grep -q -e ' --fixed-fps 60 -- .*--seed 7 $'; then
    echo "ok   shot.sh --exact has Godot count its frames, and only then"
else
    echo "FAIL shot.sh --exact" >&2
    cat "$work_dir/exact.log" "$work_dir/exact-args" >&2
    failures=$(( failures + 1 ))
fi
# A time of --exact stands half a frame past the one asked for, or the sum of the frames decides which step hears it.
checks=$(( checks + 1 ))
GODOT="$exact_stub" "$recipe_project/tools/shot.sh" --png --exact "$work_dir/exact.png" 1 --walk 2s3e --press pause 1 \
    --press key:r 1.5 >"$work_dir/exact.log" 2>&1
exact_times="$(tr '\n' ' ' < "$work_dir/exact-args")"
GODOT="$exact_stub" "$recipe_project/tools/shot.sh" --png --exact "$work_dir/exact.png" 1 --walk 2s3e --smooth-walk \
    >>"$work_dir/exact.log" 2>&1
exact_smooth="$(tr '\n' ' ' < "$work_dir/exact-args")"
GODOT="$exact_stub" "$recipe_project/tools/shot.sh" --png "$work_dir/exact.png" 1 --walk 2s3e --press pause 1 \
    >>"$work_dir/exact.log" 2>&1
if [[ "$exact_times" == *" --after 1.008333 --walk 2.008333s3e --press pause 1.008333 --press key:r 1.508333 " ]] \
        && [[ "$exact_smooth" == *" --after 1.008333 --walk 2s3e --smooth-walk " ]] \
        && tr '\n' ' ' < "$work_dir/exact-args" | grep -q -e ' --after 1 --walk 2s3e --press pause 1 $'; then
    echo "ok   shot.sh --exact hands each time on half a frame later, and only then"
else
    echo "FAIL shot.sh --exact and its times" >&2
    printf '%s\n' "$exact_times" "$exact_smooth" >&2
    cat "$work_dir/exact.log" "$work_dir/exact-args" >&2
    failures=$(( failures + 1 ))
fi
for diagnostic in 'ERROR: denied' 'SCRIPT ERROR: failed' 'Parse Error: invalid'; do
    for action_path in action capture; do
        checks=$((checks + 1))
        if PATH="$fake_uv:$PATH" NAPPY_RECIPE_TEST_ERROR="$diagnostic" NAPPY_RECIPE_TEST_PATH="$action_path" \
                NAPPY_RECIPE_TEST_LOG="$work_dir/recipe-run.log" GODOT="$recipe_stub" \
                "$recipe_project/tools/scene-recipes.sh" --recipe "$work_dir/relative.json" \
                --output "$work_dir/recipe-diagnostic" --screenshots > "$work_dir/diagnostic.log" 2>&1; then
            echo "FAIL scene-recipes accepts $action_path $diagnostic" >&2
            failures=$((failures + 1))
        elif ! grep -qE 'scene assertions failed:|scene capture engine error:' "$work_dir/diagnostic.log"; then
            echo "FAIL scene-recipes rejected $action_path for the wrong reason" >&2
            cat "$work_dir/diagnostic.log" >&2
            [[ ! -f "$work_dir/recipe-diagnostic/relative-start-capture.log" ]] || \
                cat "$work_dir/recipe-diagnostic/relative-start-capture.log" >&2
            failures=$((failures + 1))
        else
            echo "ok   scene-recipes rejects $action_path $diagnostic despite exit 0"
        fi
    done
done
source "$root/tools/lib_movie_evidence.sh"
for scope in bounded full stretch unknown; do
    printf '{"classification":"normal","scope":"%s","bounds":[0,0,10,10]}' "$scope" > "$work_dir/movie.json"
    checks=$((checks + 1))
    movie_manifest_check "$work_dir/movie.json" > "$work_dir/movie-check.log" 2>&1
    status=$?
    if { [[ "$scope" == unknown ]] && [[ "$status" -ne 0 ]]; } \
            || { [[ "$scope" != unknown ]] && [[ "$status" -eq 0 ]]; }; then
        echo "ok   movie manifest checks scope $scope"
    else
        echo "FAIL movie manifest scope $scope returned $status" >&2
        failures=$((failures + 1))
    fi
done

# rig_kill_after_movie_seconds only reads --after/--day-length out of the argv it is given --
# passing it a bare number (tools/trailer.sh once did: `rig_kill_after_movie_seconds "$after"`)
# silently falls back to the day's own length times `movie_slowdown`, killing a hung Godot after
# about 38 minutes instead of about 4 for a short shot. Checked two ways: the function itself
# answers differently for a short --after than for none at all, and trailer.sh's own call site is
# grepped for the exact --after shape rather than a bare value, which is the one thing that would
# have caught this regression at the source instead of only in the function's own unit shape.
checks=$(( checks + 1 ))
short_kill="$(rig_kill_after_movie_seconds --after 5)"
long_kill="$(rig_kill_after_movie_seconds)"
if [[ "$short_kill" -lt "$long_kill" ]]; then
    echo "ok   rig_kill_after_movie_seconds follows --after ($short_kill < $long_kill)"
else
    echo "FAIL rig_kill_after_movie_seconds did not shorten for a short --after ($short_kill vs $long_kill)" >&2
    failures=$(( failures + 1 ))
fi

checks=$(( checks + 1 ))
if grep -qE 'rig_kill_after_movie_seconds +--after +"\$after"' "$root/tools/trailer.sh"; then
    echo "ok   trailer.sh calls rig_kill_after_movie_seconds with --after, not a bare value"
else
    echo "FAIL trailer.sh's call to rig_kill_after_movie_seconds does not pass --after \"\$after\" -- a hung Godot would be killed after the day's own length instead of the shot's" >&2
    failures=$(( failures + 1 ))
fi

# ------------------------------------------------- new-name.sh and decisions.sh, on a scratch tree ---
# Both work on the repository they sit in, so they are copied into a throwaway tree with a docs/
# of its own: new-name.sh must write what it names and never reuse a pair of words, and
# decisions.sh must find a record by its title and by its text.
names_repo="$work_dir/names-repo"
mkdir -p "$names_repo/tools/names" "$names_repo/docs/todo/2026-09-26-M210" "$names_repo/docs/decisions" \
    "$names_repo/docs/review" "$names_repo/docs/playtests"
cp "$root/tools/new-name.sh" "$root/tools/decisions.sh" "$root/tools/queue.sh" "$names_repo/tools/"
printf 'busy\n' > "$names_repo/tools/names/adjectives.txt"
printf 'badger\notter\n' > "$names_repo/tools/names/animals.txt"
printf 'priority: next\n\n## M210 — The brief is the coming day\x27s · asked for 2026-09-26\n' \
    > "$names_repo/docs/todo/2026-09-26-M210/README.md"
printf '# Playtest busy-badger — Taken\n' > "$names_repo/docs/playtests/2026-09-01-busy-badger.md"

check_that() {
    checks=$(( checks + 1 ))
    if eval "$2"; then
        echo "ok   $1"
    else
        echo "FAIL $1" >&2
        failures=$(( failures + 1 ))
    fi
}

# ------------------------------------------------ wait_or_kill leaves nothing holding the pipe ---
# The process lives 0.3s, long enough for the watchdog to have forked its `sleep 7`. The call's
# output is captured, so the command substitution only returns once every holder of the pipe has
# closed it: a watchdog `sleep` that outlived wait_or_kill would keep it open for the whole 7s.
wok_started=$SECONDS
wok_out="$(
    # shellcheck source=tools/lib_dev_flags.sh
    source "$root/tools/lib_dev_flags.sh"
    sleep 0.3 &
    wait_or_kill "$!" 7
    echo "returned $? status $WAIT_OR_KILL_STATUS"
)"
wok_elapsed=$(( SECONDS - wok_started ))
check_that "wait_or_kill returns at once for a process that exited, with no watchdog holding the pipe" \
    '[[ "$wok_out" == "returned 0 status 0" && $wok_elapsed -lt 5 ]]'

# A limit that is not whole seconds is refused, never turned into an instant kill, and the
# caller's own fd 9 is the same file after a call as before it.
wok_fd_file="$work_dir/wok-fd9"
wok_out="$(
    # shellcheck source=tools/lib_dev_flags.sh
    source "$root/tools/lib_dev_flags.sh"
    exec 9>"$wok_fd_file"
    sleep 0.2 &
    sleep 30 &
    wok_bad=$!
    wait_or_kill "$wok_bad" 1.5 2>&1
    echo "rc $?"
    kill -0 "$wok_bad" 2>/dev/null && echo "bad-limit process still running"
    sleep 0.2 &
    wait_or_kill "$!" 5
    echo "after" >&9
    echo "fd9 ok"
)"
check_that "wait_or_kill refuses a limit that is not whole seconds and leaves the caller's fd 9 alone" \
    '[[ "$wok_out" == *"limit must be whole seconds"*"rc 2"*"fd9 ok" && "$wok_out" != *"still running"* && "$(cat "$wok_fd_file")" == "after" ]]'
# The full-run guard: a live process whose command line names the test scene refuses a full run
# (exit 3, before the Godot stub is touched) and spares --plan.
guard_stub="$work_dir/guard-live-run.sh"
printf '#!/usr/bin/env bash\nsleep 60\n' > "$guard_stub"
chmod +x "$guard_stub"
"$guard_stub" --headless --path /elsewhere res://tests/tests.tscn -- fake &
guard_pid=$!
rm -f "$GODOT_MARKER"
guard_out="$(./tools/test.sh 2>&1)"; guard_status=$?
check_that "test.sh full-run refusal exits 3, names the process, runs nothing" \
    '[[ $guard_status -eq 3 && "$guard_out" == *"$guard_pid"* && ! -f "$GODOT_MARKER" ]]'
check_that "test.sh --serial and --record-costs are refused too" \
    '[[ "$(./tools/test.sh --serial >/dev/null 2>&1; echo $?)" == 3 && "$(./tools/test.sh --record-costs >/dev/null 2>&1; echo $?)" == 3 ]]'
check_that "test.sh --plan is not refused" './tools/test.sh --plan >/dev/null 2>&1'
kill "$guard_pid" 2>/dev/null; wait "$guard_pid" 2>/dev/null
check_that "test.sh --help mentions the full-run refusal" '[[ "$(./tools/test.sh --help 2>&1)" == *"refuses to start"* ]]'

check_that "test.sh --help lists --shuffle and --repeat" \
    '[[ "$(./tools/test.sh --help 2>&1)" == *"--shuffle SEED"*"--repeat N"* ]]'
# A flag test.sh does not know reaches the runner on a filtered run. Run in a scratch project of its
# own (test.sh finds its project from its own path): a checkout with no baked atlases, as CI's is,
# makes the real bake fail before any engine launch, and the stub's single argument file is
# overwritten by every later launch (the import pass). So the scratch project has a no-op bake and
# a stub that appends one line per launch, and the check is that one launch carried both the test
# scene and the flag.
pt_root="$work_dir/passthrough"
mkdir -p "$pt_root/tools" "$pt_root/tests"
cp tools/test.sh tools/lib_godot_import.sh tools/lib_suite_costs.sh tools/lib_platform.sh "$pt_root/tools/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$pt_root/tools/bake-atlases.sh"
chmod +x "$pt_root/tools/bake-atlases.sh"
pt_log="$work_dir/passthrough-launches"
pt_stub="$work_dir/passthrough-stub.sh"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> %q\nexit 0\n' "$pt_log" > "$pt_stub"
chmod +x "$pt_stub"
GODOT="$pt_stub" "$pt_root/tools/test.sh" probes/calm_pelican_fields_layer_cost.gd --all-events >/dev/null 2>&1
check_that "test.sh passes a flag it does not know through to a filtered run" \
    'grep -q -- "res://tests/tests.tscn .*probes/calm_pelican_fields_layer_cost.gd.* --all-events" "$pt_log"'
check_that "test.sh refuses a TEST_SHARD_TIMEOUT_S that is not whole seconds before any work" \
    '[[ "$(GODOT=/nonexistent TEST_SHARD_TIMEOUT_S=1.5 ./tools/test.sh 2>&1; echo "rc $?")" == *"must be whole seconds"*"rc 2" ]]'

# The kill limit follows the plan: a fake cost table with one heavy suite makes its shard's limit
# 2.5x its planned time plus the 120 s floor, a lighter shard's limit is lower, and the override
# replaces both.
tsl_costs="$work_dir/shard-limit-costs.txt"
{
    ls tests/test_*.gd | tail -n +2 | while read -r f; do echo "$(basename "$f") 0"; done
    echo "$(basename "$(ls tests/test_*.gd | head -n 1)") 400000"
} > "$tsl_costs"
tsl_plan="$(GODOT=/usr/bin/true TEST_SUITE_COSTS="$tsl_costs" TEST_SHARDS=2 ./tools/test.sh --plan 2>&1)"
check_that "test.sh --plan prints a limit of 2.5x the planned time plus 120 s for the heavy shard" \
    '[[ "$tsl_plan" == *"shard 0  ~400s  limit 1120s"* || "$tsl_plan" == *"shard 1  ~400s  limit 1120s"* ]]'
check_that "test.sh --plan gives the light shard a lower limit" \
    '[[ "$tsl_plan" == *"~  0s  limit  120s"* ]]'
check_that "TEST_SHARD_TIMEOUT_S replaces every shard's limit in --plan" \
    '[[ "$(GODOT=/usr/bin/true TEST_SUITE_COSTS="$tsl_costs" TEST_SHARDS=2 TEST_SHARD_TIMEOUT_S=77 ./tools/test.sh --plan 2>&1)" == *"limit   77s"*"limit   77s"* ]]'

# ------------------------------------------------- test.sh stops a run whose log passes the limit ---
# A stand-in engine behaves as STUB_MODE says, and starts its children as a suite that launches the
# game does: in a session of their own where there is a `setsid`, in a process group of their own
# otherwise (macOS). Every process of a run writes its pid to STUB_PIDS, and none may be alive once
# test.sh has returned, while a bystander started beside them must be. What any of them writes is
# bounded, so no regression fills a disk, and one that is not stopped waits `lim_wait` seconds. Run
# in the scratch project above, with a TMPDIR of its own that must be empty afterwards, by each
# path: named suites (`tee`), one shard, and the local shards.
: > "$pt_root/tests/test_a.gd"
: > "$pt_root/tests/test_b.gd"
printf 'test_a.gd 1000\ntest_b.gd 1000\n' > "$pt_root/tests/suite_costs.txt"
# The `[` holds the search for the run's pipe to comparing paths as text, never as a pattern.
lim_tmp="$work_dir/limit-tmp[1]"
lim_pids="$work_dir/limit-pids"
lim_wait=60
lim_stub="$work_dir/limit-stub.sh"
cat > "$lim_stub" <<'STUB'
#!/usr/bin/env bash
case " $* " in *" --import "*|*" --version "*) exit 0 ;; esac
echo $$ >> "$STUB_PIDS"
echo "-- test_a.gd 1 ms"
own_session() {
    if command -v setsid >/dev/null 2>&1; then
        setsid "$@" &
    else
        set -m
        "$@" &
        set +m
    fi
}
# A child that prints past a 1 MB limit, about 7 MB in all, and then waits, holding the output.
loud='echo $$ >> "$STUB_PIDS"
for (( n = 0; n < 100; n++ )); do yes "SCRIPT ERROR: limit child sentinel" | head -n 2000; sleep 0.1; done
exec sleep "$STUB_WAIT"'
quiet='echo $$ >> "$STUB_PIDS"; exec sleep "$STUB_WAIT"'
case "$STUB_MODE" in
    flood) yes 'SCRIPT ERROR: limit stub sentinel' | head -n 100000 ;;
    child) own_session bash -c "$loud" ;;
    orphan) own_session bash -c "$loud"; exit 0 ;;
    quiet-orphan) own_session bash -c "$quiet"; sleep 0.5; exit 0 ;;
    # The same after a closing line, so that a shard has its count.
    counted-orphan) own_session bash -c "$quiet"; sleep 0.5; echo "1 checks, 0 failures"; exit 0 ;;
    # One child that holds the output and one that redirected its own, which only the process
    # table connects to the run.
    wait-children)
        own_session bash -c "$quiet"
        own_session bash -c "$quiet" >/dev/null 2>&1
        ;;
esac
exec sleep "$STUB_WAIT"
STUB
chmod +x "$lim_stub"
sleep 600 &
lim_bystander=$!

# Whether any process named in STUB_PIDS is still alive, waiting a moment for a killed one to be
# reaped by whoever adopted it.
lim_alive() {
    local pid i
    while read -r pid; do
        for (( i = 0; i < 20; i++ )); do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.1
        done
        kill -0 "$pid" 2>/dev/null && return 0
    done < "$lim_pids"
    return 1
}

# $1 label  $2 passed (0 or 1)  $3 what to show when it did not
lim_verdict() {
    checks=$(( checks + 1 ))
    if [[ $2 -eq 1 ]]; then
        echo "ok   $1"
    else
        echo "FAIL $1: left in TMPDIR: $(ls -A "$lim_tmp" | tr '\n' ' ')" >&2
        printf '%s\n' "$3" | head -n 40 | cut -c1-200 | sed 's/^/    /' >&2
        failures=$(( failures + 1 ))
    fi
}

# $1 label  $2 stub mode  $3 the arguments of test.sh, one word each  $4 log limit in MB
# $5 what the output must hold  $6 NAPPY_PLATFORM (empty for this machine's own)
# $7 expected exit status (1 when absent)
assert_run_ended() {
    local out status started=$SECONDS passed=0
    rm -rf "$lim_tmp" "$lim_pids"
    mkdir -p "$lim_tmp"
    # shellcheck disable=SC2086
    out="$(GODOT="$lim_stub" STUB_PIDS="$lim_pids" STUB_MODE="$2" STUB_WAIT="$lim_wait" TMPDIR="$lim_tmp" \
        TEST_LOG_LIMIT_MB="$4" TEST_ALLOW_PARALLEL_RUN=1 TEST_SHARDS=2 NAPPY_PLATFORM="${6:-}" \
        "$pt_root/tools/test.sh" $3 2>&1)"
    status=$?
    if [[ $status -eq ${7:-1} && "$out" == *"$5"* && -z "$(ls -A "$lim_tmp")" \
            && $(( SECONDS - started )) -lt $lim_wait ]] && ! lim_alive; then
        passed=1
    fi
    lim_verdict "$1" "$passed" "exit $status"$'\n'"$out"
}
over="the log passed 1 MB: the run repeats an error"
assert_run_ended "test.sh stops a named suite's run at the log limit" flood "test_a" 1 "$over"
assert_run_ended "test.sh stops --serial at the log limit" flood "--serial" 1 "$over"
assert_run_ended "test.sh stops one shard at the log limit" flood "--shard 1/2" 1 "$over"
assert_run_ended "test.sh stops the local shards at the log limit" flood "" 1 "$over"
assert_run_ended "a printing child ends with a named suite's run" child "test_a" 1 "$over"
assert_run_ended "a printing child ends with --serial" child "--serial" 1 "$over"
assert_run_ended "a printing child ends with one shard" child "--shard 1/2" 1 "$over"
assert_run_ended "a printing child ends with the local shards" child "" 1 "$over"
assert_run_ended "a printing child the engine left behind is stopped at the limit" orphan "test_a" 1 "$over"
assert_run_ended "a printing child a shard's engine left behind is stopped at the limit" orphan "" 1 "$over"
assert_run_ended "a silent child the engine left behind is killed" \
    quiet-orphan "test_a" 50 "still held its output"
assert_run_ended "a silent child a shard's engine left behind is killed" \
    quiet-orphan "--shard 1/2" 50 "still held its output"
assert_run_ended "the local shards say so when every shard has its count" \
    counted-orphan "" 50 "still held its output" "" 0
# macOS reads the pipe's holders through `lsof`, which this machine may have too.
if command -v lsof >/dev/null 2>&1; then
    assert_run_ended "a printing child left behind is found through lsof, as on macOS" \
        orphan "test_a" 1 "$over" darwin
else
    echo "skip the lsof path of test.sh (no lsof here)"
fi

check_that "test.sh refuses a TEST_LOG_LIMIT_MB that is not whole MB before any work" \
    '[[ "$(GODOT=/nonexistent TEST_LOG_LIMIT_MB=0 ./tools/test.sh 2>&1; echo "rc $?")" == *"TEST_LOG_LIMIT_MB must be"*"rc 2" ]]'

# A run that is stopped from outside takes its engine, what the engine started and its scratch with
# it. `set -m` gives the background job a process group of its own, without which bash starts it
# with INT ignored; the signal goes to the script alone, so what ends the rest is the script's own
# trap.
# $1 label  $2 signal  $3 expected exit status  $4 arguments  $5 processes to wait for
# $6 NAPPY_PLATFORM (empty for this machine's own)
assert_stopped_run() {
    local run status i started=$SECONDS passed=0
    rm -rf "$lim_tmp" "$lim_pids"
    mkdir -p "$lim_tmp"
    : > "$lim_pids"
    set -m
    # shellcheck disable=SC2086
    GODOT="$lim_stub" STUB_PIDS="$lim_pids" STUB_MODE=wait-children STUB_WAIT="$lim_wait" TMPDIR="$lim_tmp" \
        TEST_ALLOW_PARALLEL_RUN=1 TEST_SHARDS=2 NAPPY_PLATFORM="${6:-}" \
        "$pt_root/tools/test.sh" $4 >/dev/null 2>&1 &
    run=$!
    set +m
    for (( i = 0; i < 200; i++ )); do
        [[ "$(wc -l < "$lim_pids")" -ge "$5" ]] && break
        sleep 0.1
    done
    kill -"$2" "$run" 2>/dev/null
    wait "$run" 2>/dev/null
    status=$?
    if [[ $status -eq $3 && "$(wc -l < "$lim_pids")" -ge "$5" && -z "$(ls -A "$lim_tmp")" \
            && $(( SECONDS - started )) -lt $lim_wait ]] && ! lim_alive; then
        passed=1
    fi
    lim_verdict "$1" "$passed" "exit $status (want $3)"
}
assert_stopped_run "test.sh stopped by TERM leaves no process and no scratch" TERM 143 "test_a" 3
assert_stopped_run "test.sh stopped by INT leaves no process and no scratch" INT 130 "test_a" 3
assert_stopped_run "test.sh stopped by HUP leaves no process and no scratch" HUP 129 "--shard 1/2" 3
assert_stopped_run "the local shards stopped by TERM leave no process and no scratch" TERM 143 "" 6
if command -v lsof >/dev/null 2>&1; then
    assert_stopped_run "test.sh stopped by TERM leaves no process, as on macOS" TERM 143 "test_a" 3 darwin
fi

checks=$(( checks + 1 ))
if kill -0 "$lim_bystander" 2>/dev/null; then
    echo "ok   test.sh ends nothing that is not of its run"
else
    echo "FAIL a process that was no part of any run was ended with one" >&2
    failures=$(( failures + 1 ))
fi
kill "$lim_bystander" 2>/dev/null
wait "$lim_bystander" 2>/dev/null

# The shard timeout still ends a shard that only waits, and names why.
lim_out="$(GODOT="$lim_stub" STUB_PIDS="$lim_pids" STUB_MODE=wait STUB_WAIT="$lim_wait" \
    TEST_SHARD_TIMEOUT_S=1 TEST_ALLOW_PARALLEL_RUN=1 TEST_SHARDS=1 "$pt_root/tools/test.sh" 2>&1)"
check_that "test.sh kills a shard at its timeout and says so" \
    '[[ "$lim_out" == *"killed at the shard timeout (1s)"* ]]'

# ------------------------------------------ a measuring run's readings leave no folder behind ---
# In the scratch project above that has a no-op atlas bake. A `uv` that only sleeps holds the
# reading before the run, and the whole group is interrupted there, as Ctrl-C does it.
cp tools/run.sh tools/lib_godot_import.sh "$recipe_project/tools/"
# run.sh imports first when a declared class is missing from the cache or an imported file is missing,
# so the scratch project has a cache and one import of its own.
mkdir -p "$recipe_project/.godot/imported" "$recipe_project/assets" "$recipe_project/scenes"
printf '"class": &"DevFlags"\n' > "$recipe_project/.godot/global_script_class_cache.cfg"
printf 'dest_files=["res://.godot/imported/icon"]\n' > "$recipe_project/icon.svg.import"
: > "$recipe_project/.godot/imported/icon"
qm_tmp="$work_dir/quiet-tmp"
mkdir -p "$work_dir/quiet-bin"
printf '#!/usr/bin/env bash\nexec sleep 60\n' > "$work_dir/quiet-bin/uv"
chmod +x "$work_dir/quiet-bin/uv"
# $1 label  $2.. the command
assert_interrupted_reading() {
    local label="$1" run i made=0 passed=0
    shift
    rm -rf "$qm_tmp"
    mkdir -p "$qm_tmp"
    set -m
    PATH="$work_dir/quiet-bin:$PATH" TMPDIR="$qm_tmp" "$@" >/dev/null 2>&1 &
    run=$!
    set +m
    for (( i = 0; i < 100; i++ )); do
        [[ -z "$(ls -d "$qm_tmp"/quiet-machine.* 2>/dev/null)" ]] || { made=1; break; }
        sleep 0.1
    done
    kill -INT -- "-$run" 2>/dev/null
    wait "$run" 2>/dev/null
    [[ $made -eq 1 && -z "$(ls -d "$qm_tmp"/quiet-machine.* 2>/dev/null)" ]] && passed=1
    checks=$(( checks + 1 ))
    if [[ $passed -eq 1 ]]; then
        echo "ok   $label"
    else
        echo "FAIL $label: folder made: $made, left: $(ls -A "$qm_tmp" | tr '\n' ' ')" >&2
        failures=$(( failures + 1 ))
    fi
}
assert_interrupted_reading "shot.sh interrupted in the reading before the run leaves no quiet-machine folder" \
    "$recipe_project/tools/shot.sh" "$work_dir/quiet.webp" 1 --frame-record
assert_interrupted_reading "run.sh interrupted in the reading before the run leaves no quiet-machine folder" \
    "$recipe_project/tools/run.sh" --walk north --frame-record --after 5
mkdir -p "$work_dir/inherited-quiet"
: > "$work_dir/inherited-quiet/kept"
QUIET_MACHINE_DIR="$work_dir/inherited-quiet" "$recipe_project/tools/shot.sh" "$work_dir/quiet.webp" 1 >/dev/null 2>&1
check_that "an inherited QUIET_MACHINE_DIR is not removed" '[[ -f "$work_dir/inherited-quiet/kept" ]]'

# ------------------------------------------------ audit-pck.sh reads the artefact, not the tree ---
# A minimal format-4 pack keeps this regression independent of Godot and export templates while
# exercising the same directory and file bytes a real export exposes. The dirty fixture carries
# each shape the Web export must lose: a compiled test remap under tests/, a probe resource and a
# global class cache outside tests/ that still points back into that tree. The clean companion is
# what stops a parser failure or an unconditional rejection from satisfying the case vacuously.
clean_pack="$work_dir/audit-clean.pck"
dirty_pack="$work_dir/audit-tests.pck"
recipe_pack="$work_dir/audit-recipes.pck"
python3 - "$clean_pack" "$dirty_pack" "$recipe_pack" <<'PY'
import hashlib
import struct
import sys


def write_pack(path, entries):
    data = bytearray()
    records = []
    for name, contents in entries:
        offset = len(data)
        data.extend(contents)
        encoded = name.encode("utf-8") + b"\0"
        encoded += b"\0" * (-len(encoded) % 4)
        records.append((encoded, offset, len(contents), hashlib.md5(contents).digest()))

    base = struct.calcsize("<6I2Q")
    directory = base + len(data)
    blob = bytearray(struct.pack("<6I2Q", 0x43504447, 4, 4, 7, 2, 0, base, directory))
    blob.extend(data)
    blob.extend(struct.pack("<I", len(records)))
    for name, offset, size, digest in records:
        blob.extend(struct.pack("<I", len(name)))
        blob.extend(name)
        blob.extend(struct.pack("<QQ", offset, size))
        blob.extend(digest)
        blob.extend(struct.pack("<I", 0))
    with open(path, "wb") as handle:
        handle.write(blob)


production = [
    ("src/main.gd.remap", b'path="res://src/main.gdc"\n'),
    (".godot/global_script_class_cache.cfg", b'path="res://src/main.gd"\n'),
]
write_pack(sys.argv[1], production)
write_pack(
    sys.argv[2],
    production[:1]
    + [
        ("tests/test_export.gd.remap", b'path="res://tests/test_export.gdc"\n'),
        ("tests/probes/export_probe.tscn", b'[gd_scene format=3]\n'),
        (
            ".godot/global_script_class_cache.cfg",
            b'path="res://src/main.gd"\npath="res://tests/probes/export_probe.gd"\n',
        ),
    ],
)
write_pack(
    sys.argv[3],
    production + [("scene-recipes/task-06-note.json", b'{"version":1}\n')],
)
PY

out="$(./tools/audit-pck.sh --fatal "$clean_pack" 2>&1)"
status=$?
check_that "audit-pck.sh accepts a pack with only production paths and class-cache entries" \
    '[[ $status -eq 0 && "$out" == *"0 test paths, 0 other files referring to tests"* ]]'
out="$(./tools/audit-pck.sh --fatal "$dirty_pack" 2>&1)"
status=$?
check_that "audit-pck.sh rejects test remaps, probes and a class-cache reference in the pack" \
    '[[ $status -ne 0 && "$out" == *"2 test paths, 1 other files referring to tests"* && "$out" == *"test path: tests/probes/export_probe.tscn"* && "$out" == *"test reference: .godot/global_script_class_cache.cfg"* ]]'
out="$(./tools/audit-pck.sh --fatal "$recipe_pack" 2>&1)"
status=$?
check_that "audit-pck.sh rejects a development scene recipe actually present in the pack" \
    '[[ $status -ne 0 && "$out" == *"1 development recipe paths"* && "$out" == *"development recipe: scene-recipes/task-06-note.json"* ]]'

made="$(cd "$names_repo" && ./tools/new-name.sh --date 2026-09-27 todo "Stars for nerves" 2>/dev/null)"
check_that "new-name.sh takes the one pair not already used, in any folder, whatever its date" \
    '[[ "$made" == 2026-09-27-busy-otter ]]'
check_that "new-name.sh writes the entry's context file with its heading and date" \
    'grep -qx "# busy-otter — Stars for nerves · filed 2026-09-27" "$names_repo/docs/todo/2026-09-27-busy-otter/README.md"'
check_that "new-name.sh opens a new entry with the band line priority: later" \
    '[[ "$(head -n 1 "$names_repo/docs/todo/2026-09-27-busy-otter/README.md")" == "priority: later" ]]'
out="$(cd "$names_repo" && ./tools/new-name.sh playtest "No words left" 2>&1)"
status=$?
check_that "new-name.sh refuses when every pair is taken, and writes nothing" \
    '[[ $status -ne 0 && $(ls "$names_repo/docs/playtests" | wc -l | tr -d " ") -eq 1 ]]'
printf 'busy\nswift\n' > "$names_repo/tools/names/adjectives.txt"
first="$(cd "$names_repo" && ./tools/new-name.sh review --entry busy-otter "Look at it" 2>/dev/null)"
second="$(cd "$names_repo" && ./tools/new-name.sh review --entry busy-otter "Look again" 2>/dev/null)"
printf 'busy\n' > "$names_repo/tools/names/adjectives.txt"
check_that "new-name.sh names a review item after its entry, and a second one with a drawn pair, never a number" \
    '[[ "$first" == 2026-09-27-busy-otter && "$second" =~ ^2026-09-27-busy-otter-[a-z]+-[a-z]+$ && -s "$names_repo/docs/review/$second.md" ]]'
printf 'otter\nheron\n' > "$names_repo/tools/names/animals.txt"
fresh="$(cd "$names_repo" && ./tools/new-name.sh --date 2026-09-29 decision "Moved out of a docstring" 2>/dev/null)"
check_that "new-name.sh marks a decision drawn without --entry as not from an entry" \
    '[[ "$fresh" == 2026-09-29-busy-heron ]] && grep -q "· not from an entry$" "$names_repo/docs/decisions/$fresh.md"'
rm -f "$names_repo/docs/decisions/2026-09-29-busy-heron.md"
printf 'badger\notter\n' > "$names_repo/tools/names/animals.txt"
closed="$(cd "$names_repo" && ./tools/new-name.sh decision --entry M210 "Built" 2>/dev/null)"
check_that "new-name.sh names an old entry's decision by its folder" \
    '[[ "$closed" == 2026-09-26-M210 && -s "$names_repo/docs/decisions/2026-09-26-M210.md" ]]'
out="$(cd "$names_repo" && ./tools/new-name.sh decision --entry gone-entry "Built" 2>&1)"; status=$?
check_that "new-name.sh --entry of an entry whose folder is gone says to draw the record before deleting the folder" \
    '[[ $status -ne 0 && "$out" == *"no entry named gone-entry"* && "$out" == *"draw it first and delete the folder after"* ]] && ! ls "$names_repo"/docs/decisions | grep -q gone-entry'
if command -v rg >/dev/null 2>&1; then
    printf 'The brief says what is coming, spent or not.\n' >> "$names_repo/docs/decisions/2026-09-26-M210.md"
    found="$(cd "$names_repo" && ./tools/decisions.sh M210)"
    check_that "decisions.sh finds a record by the milestone in its title" \
        '[[ "$found" == "docs/decisions/2026-09-26-M210.md  M210 — Built · "* ]]'
    found="$(cd "$names_repo" && ./tools/decisions.sh --in all spent coming)"
    check_that "decisions.sh finds a record by words only in its text, under its own line" \
        '[[ "$found" == $'"'"'-- in the text:\ndocs/decisions/2026-09-26-M210.md'"'"'* ]]'
    (cd "$names_repo" && ./tools/decisions.sh nothing-says-this >/dev/null 2>&1)
    status=$?
    check_that "decisions.sh exits non-zero when nothing matches" '[[ $status -ne 0 ]]'
else
    echo "skip decisions.sh's search cases: rg is not on PATH (CI's game job installs it)"
fi

# ------------------------------------ new-name.sh checks the open pull requests' branches too ---
# A scratch git checkout whose `gh` stub lists three open branches: `other`, whose head holds a
# review item named busy-badger while the checkout's own origin/other is stale (an older commit
# without it), `gone`, which cannot be read, and `fork`, a fork's pull request. Two branches cut
# from the same main must not draw the same pair, so the draw skips busy-badger, reads the pull
# request's head rather than the stale ref, leaves the caller's FETCH_HEAD and refs/ as they were,
# and says that it skipped `gone` and `fork`; with a `gh` that fails (no network) it draws from
# this tree alone.
pr_repo="$work_dir/names-pr-repo"
pr_bin="$work_dir/names-pr-bin"
mkdir -p "$pr_repo/tools/names" "$pr_repo/docs/todo" "$pr_repo/docs/decisions" "$pr_repo/docs/review" \
    "$pr_repo/docs/playtests" "$pr_bin"
cp "$root/tools/new-name.sh" "$pr_repo/tools/"
printf 'busy\n' > "$pr_repo/tools/names/adjectives.txt"
printf 'badger\notter\n' > "$pr_repo/tools/names/animals.txt"
touch "$pr_repo/docs/review/.gitkeep"
(
    cd "$pr_repo" || exit 1
    git init --quiet
    git add -A
    git -c user.name=t -c user.email=t@example.com commit --quiet -m main
    git init --quiet --bare "$pr_repo.origin.git"
    git remote add origin "$pr_repo.origin.git"
    git update-ref refs/remotes/origin/other HEAD
    git checkout --quiet -b other
    printf '# busy-badger — Taken elsewhere\n' > docs/review/2026-09-02-busy-badger.md
    git add -A
    git -c user.name=t -c user.email=t@example.com commit --quiet -m other
    git push --quiet origin other
    git rev-parse HEAD > "$pr_repo.other-oid"
    git checkout --quiet -
    git branch --quiet -D other
    printf 'kept\n' > .git/FETCH_HEAD
)
pr_oid="$(cat "$pr_repo.other-oid")"
printf '#!/usr/bin/env bash\nprintf "other\\t%s\\tfalse\\ngone\\t%s\\tfalse\\nfork\\t%s\\ttrue\\n"\n' \
    "$pr_oid" "$(printf '%040d' 1)" "$pr_oid" > "$pr_bin/gh"
chmod +x "$pr_bin/gh"
# With the one pair the other branch holds as the only one, the draw has nothing free (a draw that
# ignored the branch would take it).
printf 'badger\n' > "$pr_repo/tools/names/animals.txt"
pr_out="$(cd "$pr_repo" && PATH="$pr_bin:$PATH" ./tools/new-name.sh --date 2026-09-27 playtest "Only" 2>&1)"; pr_status=$?
check_that "new-name.sh finds no free pair when an open branch holds the only one" \
    '[[ $pr_status -ne 0 && "$pr_out" == *"no free adjective-animal pair"* ]]'
printf 'badger\notter\n' > "$pr_repo/tools/names/animals.txt"
pr_out="$(cd "$pr_repo" && PATH="$pr_bin:$PATH" ./tools/new-name.sh --date 2026-09-27 playtest "Second" 2>&1)"
check_that "new-name.sh passes over a name an open pull request's branch holds" \
    '[[ "$pr_out" == *"2026-09-27-busy-otter"* && -s "$pr_repo/docs/playtests/2026-09-27-busy-otter.md" ]]'
check_that "new-name.sh says that it skipped a branch it cannot read, and goes on" \
    '[[ "$pr_out" == *"cannot read branch gone; skipped"* ]]'
check_that "new-name.sh skips a fork's pull request with a note" \
    '[[ "$pr_out" == *"fork is from a fork; skipped"* ]]'
check_that "new-name.sh leaves the caller's FETCH_HEAD and refs/new-name alone" \
    '[[ "$(cat "$pr_repo/.git/FETCH_HEAD")" == kept && -z "$(git -C "$pr_repo" for-each-ref refs/new-name)" ]]'
rm -f "$pr_repo/docs/playtests/2026-09-27-busy-otter.md"
printf '#!/usr/bin/env bash\nexit 1\n' > "$pr_bin/gh"
pr_out="$(cd "$pr_repo" && PATH="$pr_bin:$PATH" ./tools/new-name.sh --date 2026-09-27 playtest "Offline" 2>&1)"
check_that "new-name.sh offline says so and draws from its own tree" \
    '[[ "$pr_out" == *"gh pr list failed; names on open pull requests are not checked"* && -n "$(ls "$pr_repo/docs/playtests")" ]]'

# ------------------------------------------------------- lint.sh's checks of the queue's layout ---
# On the same scratch tree: an entry, its review items and an old entry's decision share names on
# purpose and pass; a second use of a pair of words, a checkbox in a queue file, and a link in
# TODO.md to an entry folder that is not there are each a hit.
cp "$root/tools/lint.sh" "$root/tools/check_citations.py" "$root/tools/check_test_paths.py" "$root/tools/check_doc_paths.py" \
    "$root/tools/check_queue_layout.py" "$root/tools/check_evidence_folders.py" "$root/tools/check_local_paths.py" \
    "$root/tools/check_closure_writers.py" "$root/tools/check_lattice_readers.py" \
    "$root/tools/check_tile_arithmetic.py" "$root/tools/check_ground_lengths.py" "$names_repo/tools/"
lint_in_names_repo() {
    (cd "$names_repo" && ./tools/lint.sh "$@" >/dev/null 2>&1)
}
lint_in_names_repo docs/todo/2026-09-27-busy-otter/README.md docs/review/2026-09-27-busy-otter.md \
    "docs/review/$second.md" docs/decisions/2026-09-26-M210.md
status=$?
check_that "lint.sh passes an entry, its review items and an old entry's decision sharing a name" '[[ $status -eq 0 ]]'
printf '# cold-fish — A long slug\n' > "$names_repo/docs/decisions/2026-09-27-cold-fish-big-tank.md"
printf '# Playtest big-tank\n' > "$names_repo/docs/playtests/2026-09-20-big-tank.md"
lint_in_names_repo docs/decisions/2026-09-27-cold-fish-big-tank.md
status=$?
rm "$names_repo/docs/decisions/2026-09-27-cold-fish-big-tank.md" "$names_repo/docs/playtests/2026-09-20-big-tank.md"
check_that "lint.sh skips a four-word slug whose first two words are no entry, as it skips any longer slug" \
    '[[ $status -eq 0 ]]'
printf '# busy-otter — Further · 2026-09-27\n' > "$names_repo/docs/decisions/2026-09-27-busy-otter-feathery-gecko.md"
lint_in_names_repo docs/decisions/2026-09-27-busy-otter-feathery-gecko.md
status=$?
check_that "lint.sh accepts a further record named after its entry" '[[ $status -eq 0 ]]'
mkdir -p "$names_repo/docs/todo/2026-09-20-feathery-gecko"
printf 'priority: later\n\n# feathery-gecko — Another entry\n' > "$names_repo/docs/todo/2026-09-20-feathery-gecko/README.md"
lint_in_names_repo docs/decisions/2026-09-27-busy-otter-feathery-gecko.md
status=$?
rm -r "$names_repo/docs/todo/2026-09-20-feathery-gecko"
rm "$names_repo/docs/decisions/2026-09-27-busy-otter-feathery-gecko.md"
check_that "lint.sh rejects a further record whose own pair another entry already uses" '[[ $status -ne 0 ]]'
for entry_words in cold-fish warm-yak; do
    mkdir -p "$names_repo/docs/todo/2026-11-03-$entry_words"
    printf 'priority: later\n\n# %s — An entry\n' "$entry_words" > "$names_repo/docs/todo/2026-11-03-$entry_words/README.md"
    printf '# %s — Further · 2026-11-03\n' "$entry_words" > "$names_repo/docs/decisions/2026-11-03-$entry_words-feathery-gecko.md"
done
lint_in_names_repo docs/decisions/2026-11-03-cold-fish-feathery-gecko.md docs/decisions/2026-11-03-warm-yak-feathery-gecko.md
status=$?
rm -r "$names_repo/docs/todo/2026-11-03-cold-fish" "$names_repo/docs/todo/2026-11-03-warm-yak"
rm "$names_repo/docs/decisions/2026-11-03-cold-fish-feathery-gecko.md" "$names_repo/docs/decisions/2026-11-03-warm-yak-feathery-gecko.md"
check_that "lint.sh rejects one second pair under two entries of the same date" '[[ $status -ne 0 ]]'
printf '# Playtest busy-otter — A second thing\n' > "$names_repo/docs/playtests/2026-09-28-busy-otter.md"
lint_in_names_repo docs/playtests/2026-09-28-busy-otter.md
status=$?
rm "$names_repo/docs/playtests/2026-09-28-busy-otter.md"
check_that "lint.sh rejects a pair of words used again for another thing" '[[ $status -ne 0 ]]'
printf '# busy-otter — Drawn fresh · 2026-09-27 · not from an entry\n' \
    > "$names_repo/docs/decisions/2026-09-27-busy-otter.md"
lint_in_names_repo docs/decisions/2026-09-27-busy-otter.md
status=$?
rm "$names_repo/docs/decisions/2026-09-27-busy-otter.md"
check_that "lint.sh rejects a decision drawn without --entry that shares its date and pair with an entry" \
    '[[ $status -ne 0 ]]'
printf '# Playtest copper-lark — Typed by hand\n' > "$names_repo/docs/playtests/2026-09-26-copper-lark.md"
printf '# copper-lark — Another thing · 2026-09-28 · not from an entry\n' \
    > "$names_repo/docs/decisions/2026-09-28-copper-lark.md"
lint_in_names_repo docs/decisions/2026-09-28-copper-lark.md
status=$?
rm "$names_repo/docs/decisions/2026-09-28-copper-lark.md"
check_that "lint.sh counts a name whose words are not in tools/names/ as taken" '[[ $status -ne 0 ]]'
lint_in_names_repo docs/playtests/2026-09-26-copper-lark.md
status=$?
rm "$names_repo/docs/playtests/2026-09-26-copper-lark.md"
check_that "lint.sh passes a name typed by hand that nothing else uses" '[[ $status -eq 0 ]]'
printf -- '- [ ] **Do it**\n' > "$names_repo/docs/todo/2026-09-27-busy-otter/do-it.md"
lint_in_names_repo docs/todo/2026-09-27-busy-otter/do-it.md
status=$?
rm "$names_repo/docs/todo/2026-09-27-busy-otter/do-it.md"
check_that "lint.sh rejects a checkbox in an item file" '[[ $status -ne 0 ]]'
printf '# TODO\n\n- [busy-otter](todo/2026-09-27-busy-otter/)\n- [M210](todo/2026-09-26-M210/)\n' \
    > "$names_repo/docs/TODO.md"
lint_in_names_repo docs/TODO.md
status=$?
check_that "lint.sh passes TODO.md's links to entry folders that exist" '[[ $status -eq 0 ]]'
printf -- '- [gone](todo/2026-09-01-quiet-heron/)\n' >> "$names_repo/docs/TODO.md"
lint_in_names_repo docs/TODO.md
status=$?
check_that "lint.sh rejects a link in TODO.md to an entry folder that does not exist" '[[ $status -ne 0 ]]'
printf '# TODO\n' > "$names_repo/docs/TODO.md"
cp "$names_repo/docs/todo/2026-09-26-M210/README.md" "$work_dir/M210-README.md"
sed '1d' "$work_dir/M210-README.md" > "$names_repo/docs/todo/2026-09-26-M210/README.md"
lint_in_names_repo docs/todo/2026-09-26-M210/README.md
status=$?
check_that "lint.sh rejects an entry with no priority line" '[[ $status -ne 0 ]]'
printf 'priority: next\nafter: 2026-09-01-gone-heron\n' > "$names_repo/docs/todo/2026-09-26-M210/README.md"
sed '1d' "$work_dir/M210-README.md" >> "$names_repo/docs/todo/2026-09-26-M210/README.md"
lint_in_names_repo docs/todo/2026-09-26-M210/README.md
status=$?
check_that "lint.sh rejects an after naming no entry" '[[ $status -ne 0 ]]'
cp "$work_dir/M210-README.md" "$names_repo/docs/todo/2026-09-26-M210/README.md"
lint_in_names_repo docs/todo/2026-09-26-M210/README.md
status=$?
check_that "lint.sh passes the entry again once its band line is whole" '[[ $status -eq 0 ]]'
printf 'otter\nwren\n' > "$names_repo/tools/names/animals.txt"
made="$(cd "$names_repo" && ./tools/new-name.sh --date 2026-09-30 todo --priority now "Now it is" 2>/dev/null)"
check_that "new-name.sh --priority writes the band it names" \
    '[[ "$made" == 2026-09-30-busy-wren && "$(head -n 1 "$names_repo/docs/todo/$made/README.md")" == "priority: now" ]]'
rm -rf "$names_repo/docs/todo/2026-09-30-busy-wren"
printf 'badger\notter\n' > "$names_repo/tools/names/animals.txt"
mv "$names_repo/tools/queue.sh" "$work_dir/queue.sh.aside"
lint_in_names_repo docs/todo/2026-09-26-M210/README.md
status=$?
check_that "lint.sh counts a missing queue.sh as a hit rather than skipping the band check" '[[ $status -ne 0 ]]'
printf 'otter\nwren\n' > "$names_repo/tools/names/animals.txt"
made="$(cd "$names_repo" && ./tools/new-name.sh --date 2026-09-30 playtest "Filed without the queue" 2>/dev/null)"
check_that "new-name.sh files a playtest with queue.sh missing, since only an entry needs the bands" \
    '[[ "$made" == 2026-09-30-busy-wren && -s "$names_repo/docs/playtests/$made.md" ]]'
rm -f "$names_repo/docs/playtests/2026-09-30-busy-wren.md"
printf 'badger\notter\n' > "$names_repo/tools/names/animals.txt"
mv "$work_dir/queue.sh.aside" "$names_repo/tools/queue.sh"

# ----------------------------------------------------- queue.sh orders the entries by their bands ---
# A scratch queue: two `now` entries, which print newest first; two old `next` entries under one
# date, which print in milestone-number order; a `next` entry that waits on a `later` one, which
# moves to straight behind it; and a `parked` one last. Then each broken band line --check names.
queue_repo="$work_dir/queue-repo"
mkdir -p "$queue_repo/tools"
cp "$root/tools/queue.sh" "$queue_repo/tools/"
add_entry() {
    # $1 folder name  $2 opening block (band and after lines)  $3 heading
    mkdir -p "$queue_repo/docs/todo/$1"
    printf '%s\n\n## %s\n\nText.\n' "$2" "$3" > "$queue_repo/docs/todo/$1/README.md"
}
add_entry 2026-09-20-quiet-heron "priority: now" "quiet-heron — Older and now · filed 2026-09-20"
add_entry 2026-09-22-busy-otter "priority: now" "busy-otter — Newer and now · filed 2026-09-22"
add_entry 2026-09-01-M40 "priority: next" "M40 — Forty"
add_entry 2026-09-01-M5 "priority: next" "M5 — Five · asked for 2026-09-01"
add_entry 2026-09-01-able-ant "priority: next" "able-ant — Named, filed the same day as M5 · filed 2026-09-01"
add_entry 2026-09-02-calm-fox "$(printf 'priority: next\nafter: 2026-09-25-lazy-cat')" "calm-fox — Waits · filed 2026-09-02"
add_entry 2026-09-25-lazy-cat "priority: later" "lazy-cat — Waited on · filed 2026-09-25"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked · filed 2026-09-03"
order="$(cd "$queue_repo" && LC_ALL=en_US.UTF-8 ./tools/queue.sh 2>/dev/null | awk '{ print $1 " " $2 }' | tr '\n' ' ')"
check_that "queue.sh prints now newest first, the rest oldest first, and an entry behind what it waits on" \
    '[[ "$order" == "now 2026-09-22-busy-otter now 2026-09-20-quiet-heron next 2026-09-01-M5 next 2026-09-01-M40 next 2026-09-01-able-ant later 2026-09-25-lazy-cat next 2026-09-02-calm-fox parked 2026-09-03-slow-owl " ]]'
check_that "queue.sh sorts same-day entries by name whatever the caller's locale (numbers, then words)" \
    '[[ "$order" == *"M40 next 2026-09-01-able-ant"* ]]'
mkdir -p "$queue_repo/docs/decisions"
printf '# gone-bird — Built · 2026-09-04\n' > "$queue_repo/docs/decisions/2026-09-04-gone-bird.md"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nafter: 2026-09-04-gone-bird')" "slow-owl — Parked"
(cd "$queue_repo" && ./tools/queue.sh --check)
status=$?
line="$(cd "$queue_repo" && ./tools/queue.sh --band parked)"
check_that "queue.sh counts an after naming a closed entry (a record, no folder) as satisfied, shown as closed" \
    '[[ $status -eq 0 && "$line" == *"(after 2026-09-04-gone-bird, closed)" ]]'
rm "$queue_repo/docs/decisions/2026-09-04-gone-bird.md"
printf '# gone-bird — Built · 2026-09-04\n' > "$queue_repo/docs/decisions/2026-09-04-gone-bird-brisk-heron.md"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nafter: 2026-09-04-gone-bird')" "slow-owl — Parked"
(cd "$queue_repo" && ./tools/queue.sh --check)
status=$?
line="$(cd "$queue_repo" && ./tools/queue.sh --band parked)"
check_that "queue.sh counts an after naming an entry whose only record is a named further record as closed" \
    '[[ $status -eq 0 && "$line" == *"(after 2026-09-04-gone-bird, closed)" ]]'
rm "$queue_repo/docs/decisions/2026-09-04-gone-bird-brisk-heron.md"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"
line="$(cd "$queue_repo" && ./tools/queue.sh --band next | tail -n 1)"
check_that "queue.sh --band prints one band, each line with its title and what it waits on" \
    '[[ "$line" == "next    2026-09-02-calm-fox  calm-fox — Waits  (after 2026-09-25-lazy-cat)" ]]'
(cd "$queue_repo" && ./tools/queue.sh --check)
status=$?
check_that "queue.sh --check passes a queue whose band lines are whole" '[[ $status -eq 0 ]]'
queue_check_fails() {
    # $1 label  $2 text --check's output must contain
    local out status want="$2"
    out="$(cd "$queue_repo" && ./tools/queue.sh --check 2>&1)"
    status=$?
    check_that "$1" '[[ $status -ne 0 && "$out" == *"$want"* ]]'
    out="$(cd "$queue_repo" && ./tools/queue.sh 2>&1)"
    status=$?
    check_that "queue.sh refuses to print the order while --check fails ($2)" '[[ $status -ne 0 ]]'
}
printf '## slow-owl — Parked\n' > "$queue_repo/docs/todo/2026-09-03-slow-owl/README.md"
queue_check_fails "queue.sh --check rejects an entry with no priority line" "no \`priority:\` line"
add_entry 2026-09-03-slow-owl "priority: someday" "slow-owl — Parked"
queue_check_fails "queue.sh --check rejects a band outside the set" "band outside"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nafter: 2026-09-04-gone-bird')" "slow-owl — Parked"
queue_check_fails "queue.sh --check rejects an after naming no entry" "names no entry"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nafter: 2026-09-02-calm-fox')" "slow-owl — Parked"
add_entry 2026-09-25-lazy-cat "$(printf 'priority: later\nafter: 2026-09-03-slow-owl')" "lazy-cat — Waited on"
queue_check_fails "queue.sh --check rejects an after cycle" "cycle"
add_entry 2026-09-25-lazy-cat "priority: later" "lazy-cat — Waited on"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"
printf 'priority: next\n' >> "$queue_repo/docs/todo/2026-09-03-slow-owl/README.md"
queue_check_fails "queue.sh --check rejects a band line below the opening block" "outside the opening block"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nupnext: yes')" "slow-owl — Parked"
queue_check_fails "queue.sh --check rejects an upnext with any value but true" "takes only"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nupnext: true\nupnext: true')" "slow-owl — Parked"
queue_check_fails "queue.sh --check rejects a repeated upnext" "twice"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"
printf 'upnext: true\n' >> "$queue_repo/docs/todo/2026-09-03-slow-owl/README.md"
queue_check_fails "queue.sh --check rejects an upnext below the opening block" "outside the opening block"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"
# A bug entry prints before now (newest first among bugs); an upnext entry prints first under its
# heading with its own band shown, and leaves its band's place.
add_entry 2026-09-10-sad-hen "priority: bug" "sad-hen — Older bug"
add_entry 2026-09-11-red-elk "priority: bug" "red-elk — Newer bug"
add_entry 2026-09-03-slow-owl "$(printf 'priority: parked\nupnext: true')" "slow-owl — Parked"
order="$(cd "$queue_repo" && ./tools/queue.sh 2>/dev/null | awk 'NF { print $1 " " $2 }' | tr '\n' ' ')"
check_that "queue.sh prints an upnext entry first under its heading, then bug (newest first) ahead of now" \
    '[[ "$order" == "up next parked 2026-09-03-slow-owl bug 2026-09-11-red-elk bug 2026-09-10-sad-hen now 2026-09-22-busy-otter "* ]]'
(cd "$queue_repo" && ./tools/queue.sh --check)
status=$?
band_out="$(cd "$queue_repo" && ./tools/queue.sh --band bug | awk '{ print $2 }' | tr '\n' ' ')"
check_that "queue.sh --check passes an upnext beside a band, and --band bug lists the bugs without a heading" \
    '[[ $status -eq 0 && "$band_out" == "2026-09-11-red-elk 2026-09-10-sad-hen " ]]'
# A marked entry waiting on an open entry stays behind it, in its band, tagged; once what it waits
# on is closed it joins the section.
add_entry 2026-09-12-wet-fox "$(printf 'priority: bug\nupnext: true\nafter: 2026-09-11-red-elk')" "wet-fox — Marked, waits"
line="$(cd "$queue_repo" && ./tools/queue.sh | grep wet-fox)"
order="$(cd "$queue_repo" && ./tools/queue.sh 2>/dev/null | awk 'NF && $1 != "up" { print $2 }' | tr '\n' ' ')"
band_line="$(cd "$queue_repo" && ./tools/queue.sh --band bug | grep wet-fox)"
check_that "queue.sh holds a marked entry behind an open after, in its band, and still shows it marked" \
    '[[ "$order" == "2026-09-03-slow-owl 2026-09-11-red-elk 2026-09-12-wet-fox 2026-09-10-sad-hen "* && "$line" == *"(after 2026-09-11-red-elk)  [up next]" && "$band_line" == *"[up next]" ]]'
printf '# red-elk — Built · 2026-09-13\n' > "$queue_repo/docs/decisions/2026-09-11-red-elk.md"
rm -rf "$queue_repo/docs/todo/2026-09-11-red-elk"
order="$(cd "$queue_repo" && ./tools/queue.sh 2>/dev/null | awk 'NF && $1 != "up" { print $2 }' | tr '\n' ' ')"
line="$(cd "$queue_repo" && ./tools/queue.sh | grep wet-fox)"
check_that "queue.sh pulls a marked entry into up next once its after is closed" \
    '[[ "$order" == "2026-09-12-wet-fox 2026-09-03-slow-owl "* && "$line" == *"closed)  [up next]" ]]'
rm -f "$queue_repo/docs/decisions/2026-09-11-red-elk.md"
rm -rf "$queue_repo/docs/todo/2026-09-12-wet-fox"
add_entry 2026-09-11-red-elk "priority: bug" "red-elk — Newer bug"
rm -rf "$queue_repo/docs/todo/2026-09-10-sad-hen" "$queue_repo/docs/todo/2026-09-11-red-elk"
add_entry 2026-09-03-slow-owl "priority: parked" "slow-owl — Parked"

# ------------------------------------ update-pr.sh stops a branch still on the old single queue ---
# A throwaway origin whose base has the old single-file queue, a main that has it as files, and two
# branches cut from the base: one edited docs/REVIEW.md the old way (which git merges cleanly into
# the new file), one touched nothing of the queue. update-pr.sh must refuse the first before
# merging, naming the file and the converter, and let the second through; land-prs.sh runs the
# same check (tools/lib_old_queue.sh), which is asserted directly since it needs GitHub.
guard_origin="$work_dir/guard-origin.git"
guard_repo="$work_dir/guard-repo"
git init -q --bare -b main "$guard_origin"
git init -q -b main "$guard_repo"
guard_git() { git -C "$guard_repo" -c user.name=t -c user.email=t@example.com "$@"; }
mkdir -p "$guard_repo/tools" "$guard_repo/docs"
cp "$root/tools/update-pr.sh" "$root/tools/lib_old_queue.sh" "$root/tools/lib_agent_role.sh" "$guard_repo/tools/"
printf '# Decisions\n\n## M1 — Old record\n\nText.\n' > "$guard_repo/docs/DECISIONS.md"
printf '# TODO\n\n## The order\n' > "$guard_repo/docs/TODO.md"
printf '# Review\n\nWhat waits.\n\n- **Look at it.**\n' > "$guard_repo/docs/REVIEW.md"
printf 'code\n' > "$guard_repo/code.txt"
guard_git add -A && guard_git commit -q -m base
guard_git remote add origin "$guard_origin"
guard_git checkout -q -b pr-old
printf '# Review\n\n## A section the old way\n\nTry this.\n\nWhat waits.\n\n- **Look at it.**\n' \
    > "$guard_repo/docs/REVIEW.md"
guard_git commit -q -am "old-format review edit"
guard_git checkout -q -b pr-code main
printf 'more code\n' >> "$guard_repo/code.txt"
guard_git commit -q -am "code only"
guard_git checkout -q main
printf '# Decisions\n\n**Every decision is a file of its own.**\n' > "$guard_repo/docs/DECISIONS.md"
guard_git commit -q -am "the queue is files"
guard_git push -q origin main pr-old pr-code 2>/dev/null
out="$(cd "$guard_repo" && ./tools/update-pr.sh --dry-run pr-old 2>&1)"
status=$?
check_that "update-pr.sh refuses a branch that edited the old queue, naming the file and the converter" \
    '[[ $status -ne 0 && "$out" == *"docs/REVIEW.md"* && "$out" == *"tools/convert-queue-edits.py"* ]]'
(cd "$guard_repo" && ./tools/update-pr.sh --dry-run pr-code >/dev/null 2>&1)
status=$?
check_that "update-pr.sh lets a branch that left the queue alone through" '[[ $status -eq 0 ]]'
found="$(cd "$guard_repo" && source tools/lib_old_queue.sh && old_queue_edits pr-old pr-code)"
check_that "the check says nothing while main still has the old queue" '[[ -z "$found" ]]'
found="$(cd "$guard_repo" && source tools/lib_old_queue.sh && old_queue_edits pr-old main)"
check_that "the check land-prs.sh runs names the old queue file a branch edited" '[[ "$found" == docs/REVIEW.md ]]'

# ------------------------- update-pr.sh's whitespace check judges the branch, not main ---
# main carries a trailing-whitespace line in main.txt that the branch never touched: the update
# must go through. A second branch adds its own trailing whitespace: that one must be refused.
# lint.sh and check.sh are stubbed to pass so only the whitespace check can decide.
ws_origin="$work_dir/ws-origin.git"
ws_repo="$work_dir/ws-repo"
git init -q --bare -b main "$ws_origin"
git init -q -b main "$ws_repo"
ws_git() { git -C "$ws_repo" -c user.name=t -c user.email=t@example.com "$@"; }
mkdir -p "$ws_repo/tools"
cp "$root/tools/update-pr.sh" "$root/tools/lib_old_queue.sh" "$root/tools/lib_agent_role.sh" "$ws_repo/tools/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$ws_repo/tools/lint.sh"
cp "$ws_repo/tools/lint.sh" "$ws_repo/tools/check.sh"
chmod +x "$ws_repo/tools/lint.sh" "$ws_repo/tools/check.sh"
printf 'clean\n' > "$ws_repo/main.txt"
printf 'clean\n' > "$ws_repo/branch.txt"
ws_git add -A && ws_git commit -q -m base
ws_git remote add origin "$ws_origin"
ws_git branch pr-clean && ws_git branch pr-dirty
ws_git checkout -q pr-clean
printf 'fine\n' >> "$ws_repo/branch.txt"
ws_git commit -q -am "clean branch work"
ws_git checkout -q pr-dirty
printf 'trailing   \n' >> "$ws_repo/branch.txt"
ws_git commit -q -am "branch with its own whitespace error"
ws_git checkout -q main
printf 'main brings this   \n' >> "$ws_repo/main.txt"
ws_git commit -q -am "main with its own whitespace error"
ws_git push -q origin main pr-clean pr-dirty 2>/dev/null
ws_git checkout -q pr-clean
out="$(cd "$ws_repo" && GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com ./tools/update-pr.sh pr-clean 2>&1)"
status=$?
check_that "update-pr.sh does not blame a branch for whitespace main already carries" \
    '[[ $status -eq 0 && "$out" == *"committed"* ]]'
ws_git checkout -q pr-dirty
out="$(cd "$ws_repo" && GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com ./tools/update-pr.sh pr-dirty 2>&1)"
status=$?
check_that "update-pr.sh refuses a branch that adds its own whitespace error" \
    '[[ $status -ne 0 && "$out" == *"branch.txt"* && "$out" == *"git diff --cached --check"* ]]'

# ------------------- godot_import runs the import pass under a settings directory of its own -------------
# The editor restores the script editor's open tabs on an `--import` and saves them on the way out,
# converting indentation to the player's setting (tools/lib_godot_import.sh says why). The helper's
# promise is that the pass sees `convert_indent_on_save = false` in the editor settings it finds, that
# those settings are in a directory the helper makes and removes, that the caller's own environment is
# left alone, and that Godot's exit status comes back. The stub records what an `--import` run saw.
gi_log="$work_dir/godot-import-log"
gi_stub="$work_dir/godot-import-stub.sh"
cat > "$gi_stub" <<'STUB'
#!/usr/bin/env bash
if [[ "$1" == "--version" ]]; then echo "4.7.2.stable.official.0000000"; exit 0; fi
{
    echo "args: $*"
    echo "home: $HOME"
    echo "xdg: ${XDG_CONFIG_HOME:-}"
    cat "$HOME"/Library/Application\ Support/Godot/editor_settings-4.7.tres "${XDG_CONFIG_HOME:-/nonexistent}"/godot/editor_settings-4.7.tres 2>/dev/null
} > "$GI_LOG"
exit "${GI_EXIT:-0}"
STUB
chmod +x "$gi_stub"
# shellcheck source=tools/lib_godot_import.sh
source "$root/tools/lib_godot_import.sh"
gi_home_before="$HOME"
GI_LOG="$gi_log" godot_import "$gi_stub" "$work_dir/project" >/dev/null 2>&1
gi_status=$?
check_that "godot_import runs the headless import pass on the project and returns Godot's status" \
    '[[ $gi_status -eq 0 && "$(sed -n 1p "$gi_log")" == "args: --headless --import --path $work_dir/project" ]]'
check_that "godot_import's import pass sees convert_indent_on_save turned off" \
    'grep -Fxq "text_editor/behavior/files/convert_indent_on_save = false" "$gi_log"'
gi_seen_dir="$(sed -n 's/^home: //p;s/^xdg: //p' "$gi_log" | grep godot-import-config | head -1)"
check_that "godot_import's settings directory is its own and is gone after the call" \
    '[[ -n "$gi_seen_dir" && "$gi_seen_dir" != "$gi_home_before" && ! -e "$gi_seen_dir" && "$HOME" == "$gi_home_before" ]]'
GI_LOG="$gi_log" GI_EXIT=7 godot_import "$gi_stub" "$work_dir/project" >/dev/null 2>&1
gi_status=$?
check_that "godot_import returns a failing Godot's exit status" '[[ $gi_status -eq 7 ]]'
# Every pass that imports goes through the helper; a bare `--import` brings the rewrite back. Caught:
# `--import` on any line of a tools/*.sh or tools/*.py that is not a whole-line comment, in any argument
# order and quoting, outside the helper and the tests. Not caught: an import started without that word
# (a variable holding it, or a different entry point such as `--editor`).
check_that "no tool names --import outside godot_import" \
    '! grep -nH -e "--import" "$root"/tools/*.sh "$root"/tools/*.py | grep -v -e "/lib_godot_import\.sh:" -e "/test_[^:]*:" | grep -Ev "^[^:]*:[0-9]+:[[:space:]]*#" | grep -q .'
gi_call='godot_import "$GODOT" '
for gi_script in check test bake-atlases; do
    check_that "$gi_script.sh sources lib_godot_import.sh and calls godot_import" \
        'grep -Fq "tools/lib_godot_import.sh\"" "$root/tools/$gi_script.sh" \
         && grep -Fq -e "$gi_call" "$root/tools/$gi_script.sh"'
done

# ------------------- bake-atlases.sh runs the import pass when its class cache is behind the tree ---
# A scratch project with the real script and its libraries, one group list and a stub for Godot. The
# stub's import pass writes a cache naming every class_name; its bake behaves as the engine does
# with a cache that lacks one: script errors, a manifest that stops before the last group, exit 0.
bk_root="$work_dir/bake-cache"
mkdir -p "$bk_root/tools" "$bk_root/src" "$bk_root/assets/atlases"
cp tools/bake-atlases.sh tools/lib_godot_import.sh tools/lib_platform.sh tools/lib_disk_headroom.sh tools/lib_baker_cargo.sh "$bk_root/tools/"
printf '{"version": 1, "groups": {"aaa": {}, "zzz": {}}}\n' > "$bk_root/assets/atlases/membership.json"
echo 'class_name BkOld' > "$bk_root/src/bk_old.gd"
echo 'class_name BkNew extends RefCounted' > "$bk_root/src/bk_new.gd"
bk_stub="$work_dir/bake-cache-godot.sh"
cat > "$bk_stub" <<'STUB'
#!/usr/bin/env bash
if [[ "$1" == "--version" ]]; then echo "4.7.2.stable.official.0000000"; exit 0; fi
project=""
while [[ $# -gt 0 ]]; do
    if [[ "$1" == "--path" ]]; then project="$2"; fi
    if [[ "$1" == "--import" ]]; then mode="import"; fi
    shift
done
cache="$project/.godot/global_script_class_cache.cfg"
if [[ "${mode:-}" == "import" ]]; then
    echo import >> "$BK_LOG"
    mkdir -p "$project/.godot"
    printf '"class": &"BkOld",\n"class": &"BkNew",\n"path": "current"\n' > "$cache"
    exit 0
fi
echo bake >> "$BK_LOG"
pages="aaa zzz"
if ! grep -q '"path": "current"' "$cache" || [[ -n "${BK_BROKEN:-}" ]]; then
    pages="aaa"
    echo 'SCRIPT ERROR: Parse Error: Identifier "BkNew" not declared in the current scope.'
fi
baked="$project/assets/atlases/baked"
mkdir -p "$baked"
outputs=""
for page in $pages; do
    : > "$baked/$page.png"
    outputs="$outputs\"assets/atlases/baked/$page.png\", "
done
printf '{"version": 1, "mode": "png", "outputs": [%s"assets/atlases/baked/bake_manifest.json"]}\n' \
    "$outputs" > "$baked/bake_manifest.json"
exit 0
STUB
chmod +x "$bk_stub"
# Runs the scratch bake with a cache of the given lines ("none" for no cache file at all).
bk_run() {
    rm -rf "$bk_root/.godot" "$bk_root/assets/atlases/baked"
    if [[ "$1" != "none" ]]; then
        mkdir -p "$bk_root/.godot"
        printf '%b' "$1" > "$bk_root/.godot/global_script_class_cache.cfg"
    fi
    : > "$work_dir/bake-cache-log"
    out="$(BK_LOG="$work_dir/bake-cache-log" GODOT="$bk_stub" "$bk_root/tools/bake-atlases.sh" --force 2>&1)"
    status=$?
    bk_calls="$(tr '\n' ' ' < "$work_dir/bake-cache-log")"
}
bk_run '"class": &"BkOld",\n'
check_that "bake-atlases.sh imports first, and says so, when the class cache lacks a class_name" \
    '[[ $status -eq 0 && "$bk_calls" == "import bake " && "$out" == *"the class cache lacks BkNew"* && "$out" != *"SCRIPT ERROR"* ]]'
bk_run '"class": &"BkOld",\n"class": &"BkNew",\n"path": "current"\n'
check_that "bake-atlases.sh starts no import pass when the class cache is current" \
    '[[ $status -eq 0 && "$bk_calls" == "bake " && "$out" != *"import pass"* ]]'
bk_run none
check_that "bake-atlases.sh imports silently when there is no class cache" \
    '[[ $status -eq 0 && "$bk_calls" == "import bake " && "$out" != *"import pass"* ]]'
bk_run '"class": &"BkOld",\n"class": &"BkNew",\n"path": "moved"\n'
check_that "bake-atlases.sh imports and bakes once more when the bake fails with script errors" \
    '[[ $status -eq 0 && "$bk_calls" == "bake import bake " && "$out" == *"baking once more"* ]]'
BK_BROKEN=1 bk_run '"class": &"BkOld",\n"class": &"BkNew",\n"path": "current"\n'
check_that "bake-atlases.sh retries a failing bake once, then fails and says so" \
    '[[ $status -ne 0 && "$bk_calls" == "bake import bake " && "$out" == *"baking once more"* && "$out" == *"FAILED: the bake ran and its outputs are still stale"* ]]'
BK_BROKEN=1 bk_run none
check_that "bake-atlases.sh fails a bake that exits 0 without every group's page" \
    '[[ $status -ne 0 && "$bk_calls" == "import bake " && "$out" == *"groups with no page: zzz"* ]]'

# ------------------- ci-costs-merge.sh blends, and refuses a run that did not measure every suite ---
cm_dir="$work_dir/ci-costs-merge"
mkdir -p "$cm_dir"
cm_first="$(cd "$root/tests" && ls test_*.gd | head -1)"
cm_second="$(cd "$root/tests" && ls test_*.gd | sed -n 2p)"
{ for f in "$root"/tests/test_*.gd; do echo "-- $(basename "$f")   1000 ms"; done; } > "$cm_dir/all.txt"
printf '%s\n' "$cm_first 3000" "test_gone_forever.gd 5000" > "$cm_dir/frozen.txt"
"$root/tools/ci-costs-merge.sh" --frozen "$cm_dir/frozen.txt" --measured "$cm_dir/all.txt" --out "$cm_dir/next.txt" 2> "$cm_dir/merge.err"
check_that "the shared row rules drop a frozen row whose suite is no longer under tests/ and name it" \
    '! grep -q test_gone_forever "$cm_dir/next.txt" && grep -q test_gone_forever "$cm_dir/merge.err"'
printf '%s\n' "$cm_first 3000" "$cm_second 4000" > "$cm_dir/old_kept.txt"
printf '%s\n' "$cm_first 1000" > "$cm_dir/new_only.txt"
cm_kept_err="$work_dir/ci-costs-merge/kept.err"
(
    # shellcheck source=tools/lib_suite_costs.sh
    source "$root/tools/lib_suite_costs.sh"
    costs_merge "t" "$root" "$cm_dir/old_kept.txt" "$cm_dir/new_only.txt" "$cm_dir/kept.txt" 2> "$cm_kept_err"
)
check_that "the shared row rules keep the old row of a suite nothing measured and name it" \
    'grep -qx "$cm_second 4000" "$cm_dir/kept.txt" && grep -qx "$cm_first 1000" "$cm_dir/kept.txt" && grep -q "$cm_second" "$cm_kept_err"'
check_that "ci-costs-merge.sh blends a measured row half and half with the frozen one" \
    'grep -qx "$cm_first 2000" "$cm_dir/next.txt"'
check_that "ci-costs-merge.sh takes a measurement as it stands where the frozen file has no row" \
    '[[ "$(grep -cE "^test_.*\.gd [0-9]+$" "$cm_dir/next.txt")" -eq "$(grep -c "^--" "$cm_dir/all.txt")" ]] && [[ -n "$(grep -v "^#" "$cm_dir/next.txt" | grep -vx "$cm_first 2000" | grep -x "[a-z_0-9]*.gd 1000")" ]]'
head -1 "$cm_dir/all.txt" > "$cm_dir/partial.txt"
check_that "ci-costs-merge.sh refuses, writing nothing, when a suite was not measured" \
    '! "$root/tools/ci-costs-merge.sh" --frozen "$cm_dir/frozen.txt" --measured "$cm_dir/partial.txt" --out "$cm_dir/none.txt" 2>/dev/null && [[ ! -e "$cm_dir/none.txt" ]]'
cat "$cm_dir/all.txt" "$cm_dir/partial.txt" > "$cm_dir/twice.txt"
check_that "ci-costs-merge.sh refuses a suite measured twice, writing nothing" \
    '! "$root/tools/ci-costs-merge.sh" --frozen "$cm_dir/frozen.txt" --measured "$cm_dir/twice.txt" --out "$cm_dir/none.txt" 2>/dev/null && [[ ! -e "$cm_dir/none.txt" ]]'

# ------------------- every tools/*.sh and tools/*.py entry point has a row in using-tools ---
# The using-tools skill's catalogue is the point of this check -- a tool that is not in it is
# undocumented the way audit-pck.sh, export-web.sh, release.sh, serve-web.sh and stats.sh used to
# be. lib_* and test_* are helpers and this suite's own files, not entry points a person reaches
# for, so they carry no row and are excluded here the same way they are excluded from the skill.
catalogue="$root/.claude/skills/using-tools/SKILL.md"
for f in "$root"/tools/*.sh "$root"/tools/*.py; do
    name="$(basename "$f")"
    case "$name" in
        lib_*|test_*) continue ;;
    esac
    checks=$(( checks + 1 ))
    if grep -qF -- "\`tools/$name\`" "$catalogue"; then
        echo "ok   using-tools catalogues $name"
    else
        echo "FAIL $name has no row in .claude/skills/using-tools/SKILL.md's catalogue" >&2
        failures=$(( failures + 1 ))
    fi
done

echo
echo "$checks checks, $failures failures"
if [[ "$failures" -gt 0 ]]; then
    exit 1
fi
