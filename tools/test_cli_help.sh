#!/usr/bin/env bash
# The two-path test the cli-tools skill asks for, for every shell entry point in tools/: --help
# (or -h) prints usage and exits 0 without doing any work, and a flag none of them recognise is
# rejected -- usage on stderr, a non-zero exit -- before any work happens either.
#
#   tools/test_cli_help.sh
#
# Wired into CI in .github/workflows/ci.yml, right beside tools/lint.sh -- it needs nothing but
# bash and the scripts under test, and uv for the two whose help is a Python file's. CARGO points at a
# stub that only records whether it was ever invoked, so a script whose own validation regresses and
# starts to build on a bad flag is caught.
#
# Bash 3.2-safe (no associative arrays, no mapfile) -- the same reason the rest of tools/ stays
# this side of bash 4; see tools/lint.sh's own header.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

# A stand-in for cargo, which touches a marker and exits 0.
CARGO_MARKER="$work_dir/cargo-invoked"
mkdir -p "$work_dir/bin"
printf '#!/usr/bin/env bash\ntouch %q\n' "$CARGO_MARKER" > "$work_dir/bin/cargo"
chmod +x "$work_dir/bin/cargo"
export PATH="$work_dir/bin:$PATH" NAPPY_RUST_TOOLS="$work_dir/no-pinned-rust"

checks=0
failures=0

# $1 label  $2 "zero"|"nonzero"  $3.. command
assert_exit() {
    local label="$1" expect="$2"
    shift 2
    checks=$(( checks + 1 ))
    rm -f "$CARGO_MARKER"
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
    if [[ -f "$CARGO_MARKER" ]]; then
        echo "FAIL $label: started cargo" >&2
        failures=$(( failures + 1 ))
        return
    fi
    echo "ok   $label"
}

# --------------------------------------------------------- --help / -h: exit 0, usage, no work ---

assert_exit "lint.sh --help"       zero ./tools/lint.sh --help
assert_exit "pycheck.sh --help"    zero ./tools/pycheck.sh --help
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
assert_exit "stats.sh --help"      zero ./tools/stats.sh --help
assert_exit "clip.sh --help"       zero ./tools/clip.sh --help
assert_exit "reference.sh --help"  zero ./tools/reference.sh --help
assert_exit "goatcounter.sh --help" zero ./tools/goatcounter.sh --help
assert_exit "goatcounter.sh -h"     zero ./tools/goatcounter.sh -h
assert_exit "bake-atlases.sh --help" zero ./tools/bake-atlases.sh --help
assert_exit "bake-atlases.sh -h"     zero ./tools/bake-atlases.sh -h
assert_exit "svg-preview.sh --help"  zero ./tools/svg-preview.sh --help
assert_exit "svg-preview.sh -h"      zero ./tools/svg-preview.sh -h
# Its help and its refusals are its Python file's own, so they need uv.
if command -v uv >/dev/null 2>&1; then
    assert_exit "render-models.sh --help"  zero ./tools/render-models.sh --help
    assert_exit "render-models.sh --bogus" nonzero ./tools/render-models.sh --bogus
    assert_exit "render-models.sh (unknown family)" nonzero ./tools/render-models.sh nobody
else
    echo "skip render-models.sh --help and refusals (no uv on PATH; CI's gates job runs them)"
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
assert_exit "land-prs.sh --help" zero ./tools/land-prs.sh --help
assert_exit "land-prs.sh -h"     zero ./tools/land-prs.sh -h
assert_exit "new-name.sh --help" zero ./tools/new-name.sh --help
assert_exit "new-name.sh -h"     zero ./tools/new-name.sh -h
assert_exit "decisions.sh --help" zero ./tools/decisions.sh --help
assert_exit "decisions.sh -h"     zero ./tools/decisions.sh -h
assert_exit "queue.sh --help" zero ./tools/queue.sh --help
assert_exit "queue.sh -h"     zero ./tools/queue.sh -h

# ---------------------------------------- an unknown flag: rejected, usage, non-zero, no work ---
assert_exit "machine-figures.sh --bogus" nonzero ./tools/machine-figures.sh --bogus
assert_exit "machine-figures.sh (stray argument)" nonzero ./tools/machine-figures.sh bogus
assert_exit "machine-figures.sh --pid (no value)" nonzero ./tools/machine-figures.sh --pid
assert_exit "machine-setup.sh --bogus" nonzero ./tools/machine-setup.sh --bogus
assert_exit "machine-setup.sh (stray argument)" nonzero ./tools/machine-setup.sh bogus
assert_exit "machine-setup.sh --force (no such flag)" nonzero ./tools/machine-setup.sh --force
assert_exit "lint.sh --bogus-flag"    nonzero ./tools/lint.sh --bogus-flag
assert_exit "pycheck.sh --bogus"      nonzero ./tools/pycheck.sh --bogus
assert_exit "sound-lab.sh --bogus"    nonzero ./tools/sound-lab.sh --bogus
assert_exit "sound-lab.sh --pass (there is one pass; the flag is gone)" nonzero ./tools/sound-lab.sh --pass pass-4
assert_exit "sound-lab.sh (bad port)" nonzero ./tools/sound-lab.sh notaport
assert_exit "release.sh --bogus"      nonzero ./tools/release.sh --bogus
assert_exit "release.sh rc minor (no candidate tag is cut)" nonzero ./tools/release.sh rc minor
assert_exit "stats.sh --bogus"        nonzero ./tools/stats.sh --bogus
assert_exit "stats.sh (no log)"       nonzero ./tools/stats.sh
assert_exit "stats.sh (no such file)" nonzero ./tools/stats.sh "$work_dir/no-such-log.txt"
assert_exit "clip.sh --bogus"         nonzero ./tools/clip.sh --bogus
assert_exit "reference.sh --bogus"    nonzero ./tools/reference.sh --bogus
assert_exit "reference.sh --cover without a value" nonzero ./tools/reference.sh --cover
assert_exit "reference.sh --cover with two files" nonzero ./tools/reference.sh --cover 1,2,3,4 a b
assert_exit "goatcounter.sh --bogus"  nonzero ./tools/goatcounter.sh --bogus
assert_exit "bake-atlases.sh --bogus" nonzero ./tools/bake-atlases.sh --bogus
# --check and --force mean opposite things about whether anything may be written, so asking for
# both is a typo rather than a preference, and it is rejected before either happens.
assert_exit "bake-atlases.sh --check --force" nonzero ./tools/bake-atlases.sh --check --force
assert_exit "bake-atlases.sh --test --svg" nonzero ./tools/bake-atlases.sh --test --svg
assert_exit "svg-preview.sh --bogus"  nonzero ./tools/svg-preview.sh --bogus
assert_exit "svg-preview.sh (no files)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev"
assert_exit "svg-preview.sh (missing file)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" "$work_dir/none.svg"
assert_exit "svg-preview.sh (two SVGs of one name)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" art/icon_stroller.svg art/icon_stroller.svg
assert_exit "svg-preview.sh (zero scale)" nonzero ./tools/svg-preview.sh --out "$work_dir/prev" --scale 0 art/icon_stroller.svg

assert_exit "svg-preview.sh --png (no files)" nonzero ./tools/svg-preview.sh --png --out "$work_dir/prev"
assert_exit "clip.sh --crop (missing value)"  nonzero ./tools/clip.sh --crop
assert_exit "clip.sh --crop (not four numbers)" nonzero ./tools/clip.sh --crop 1,2 burst
assert_exit "clip.sh --mp4 --crop"            nonzero ./tools/clip.sh --mp4 --crop 0,0,8,8 burst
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
assert_exit "game.sh steps (no command)" nonzero ./tools/game.sh steps
# What follows `scenes` is its program's to refuse as well (crates/scene-recipes, cli/tests.rs).
assert_exit "game.sh costs (no file)"    nonzero ./tools/game.sh costs
assert_exit "game.sh placements (not a number)" nonzero ./tools/game.sh placements many
assert_exit "game.sh placements (no city)" nonzero ./tools/game.sh placements 0
assert_exit "game.sh placements (stray word)" nonzero ./tools/game.sh placements 3 4
assert_exit "ci-local.sh --bogus"    nonzero ./tools/ci-local.sh --bogus
assert_exit "ci-local.sh (stray word)" nonzero ./tools/ci-local.sh gates
assert_exit "ci-local.sh --pr (not a number)" nonzero ./tools/ci-local.sh --pr abc
assert_exit "ci-local.sh --only (unknown part)" nonzero ./tools/ci-local.sh --only gates,everything
assert_exit "ci-local.sh --browser (no such program)" nonzero ./tools/ci-local.sh --browser /no/such/chrome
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
    echo "skip decisions.sh's search cases: rg is not on PATH (CI's gates job installs it)"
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
cp "$root/tools/lint.sh" "$root/tools/check_citations.py" "$root/tools/check_doc_paths.py" \
    "$root/tools/check_queue_layout.py" "$root/tools/check_evidence_folders.py" "$root/tools/check_local_paths.py" "$names_repo/tools/"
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
# lint.sh and game.sh are stubbed to pass so only the whitespace check can decide.
ws_origin="$work_dir/ws-origin.git"
ws_repo="$work_dir/ws-repo"
git init -q --bare -b main "$ws_origin"
git init -q -b main "$ws_repo"
ws_git() { git -C "$ws_repo" -c user.name=t -c user.email=t@example.com "$@"; }
mkdir -p "$ws_repo/tools"
cp "$root/tools/update-pr.sh" "$root/tools/lib_old_queue.sh" "$root/tools/lib_agent_role.sh" "$ws_repo/tools/"
printf '#!/usr/bin/env bash\nexit 0\n' > "$ws_repo/tools/lint.sh"
cp "$ws_repo/tools/lint.sh" "$ws_repo/tools/game.sh"
chmod +x "$ws_repo/tools/lint.sh" "$ws_repo/tools/game.sh"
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

# ------------------- stats.sh counts the runs of saved logs, a run saved twice once ---
stats_dir="$work_dir/stats"
mkdir -p "$stats_dir"
stats_run() {
    # $1 the second it began in, $2 the lines after it
    printf 'nappy run log  2026-01-31T17:05:%s  version v1\n\nday 5  act 2\n%b' "$1" "$2"
}
stats_first='  12.0s  near     loose_dog 40px\n  80.0s  lost     lost_timeout after 80s\n'
{ stats_run 01 "$stats_first"; echo; stats_run 02 '  9.0s  near     loose_dog 40px\n'; } > "$stats_dir/one.txt"
{ stats_run 02 '  9.0s  near     loose_dog 40px\n  70.0s  home     WON, 4s to spare\n'; } > "$stats_dir/two.txt"
echo "a shopping list" > "$stats_dir/other.txt"
out="$(./tools/stats.sh "$stats_dir" 2>&1)"
status=$?
check_that "stats.sh counts every run of a folder's logs, and one saved twice once, as far as it went" \
    '[[ $status -eq 0 && "$out" == *"runs: 2"* && "$out" == *"days: 1 won, 1 lost"* ]] && grep -Eq "lost_timeout +1$" <<<"$out" && grep -Eq "loose_dog +2$" <<<"$out"'
out="$(./tools/stats.sh "$stats_dir/other.txt" 2>&1)"
status=$?
check_that "stats.sh says so of a file that is no log" '[[ $status -ne 0 && "$out" == *"no run log in"* ]]'

# ------------------- every tools/*.sh and tools/*.py entry point has a row in using-tools ---
# The using-tools skill's catalogue is the point of this check -- a tool that is not in it is
# undocumented. lib_* and test_* are helpers and this suite's own files, not entry points a person reaches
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
