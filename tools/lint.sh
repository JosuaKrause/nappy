#!/usr/bin/env bash
# tools/lint.sh — the volatile-fact linter.
#
# CLAUDE.md: "every document states what is true now and only what is true now" — no commit
# hash, no branch name, no check count, no ticked box, no status marker anywhere in the doc.
# Those are exactly the sentence shapes that go stale the moment somebody merges, because
# nothing rereads a doc after the fact that made it true has passed. This scans for those
# shapes and fails loudly instead of waiting for the next reader to notice a lie. A named file
# that does not exist is the same kind of lie waiting to happen and is also a hard failure,
# rather than a silently skipped check.
#
#   tools/lint.sh              # the whole governed set
#   tools/lint.sh a.md b.md    # just these files (how the PostToolUse hook calls it)
#
# project.godot is read too, for one thing: it never sets application/config/use_custom_user_dir or
# custom_user_dir_name (a worktree's override.cfg does, and a project-settings save copies it).
#
# Governed: AGENTS.md, CLAUDE.md, every Markdown file under .claude/skills/ (each SKILL.md and the
# reference files beside it, at any depth), README.md, docs/*.md, and every file
# of the queue (docs/todo/<entry>/*.md) and of the review list (docs/review/*.md) — except
# docs/DECISIONS.md, the records under docs/decisions/ and the playtests under docs/playtests/,
# which are history and primary sources and are allowed to say what was true then, and
# docs/evidence/README.md, whose job is filenames that embed hashes.
#
# Four checks read the code rather than a doc: every override of a project class carries its
# `## Overrides Class.method.` line (tools/check_overrides.py); no street is closed, nor the closed
# ground written, anywhere under src/ the closure planner does not reach
# (tools/check_closure_writers.py); none of the numbers the streets are laid out by is read anywhere but
# in the street lattice (tools/check_lattice_readers.py); no place under src/ is turned into a tile, or a tile into a
# place, by arithmetic on the tile's size anywhere but in the tile grid (tools/check_tile_arithmetic.py); no way is
# measured in the screen's px where the ground rule should be asked (tools/check_ground_lengths.py); and no doc
# or code comment names a file under
# tests/ that does not exist (tools/check_test_paths.py), which reads the governed docs but DECISIONS.md and the
# queue's and review list's files, and the comments of every .gd file under src/, tests/ and tools/.
#
# One check reads the governed docs for a path that is not there: every backticked token shaped like
# a path of this repository (a top-level folder's path, or a bare file name with a repository
# extension) must name a file or a folder, git-ignored ones included (tools/check_doc_paths.py).
#
# One check reads the history and the docs for a path only one machine has (tools/check_local_paths.py): a
# /Users/<name>, /tmp/, /private/tmp/, /private/var/ or /var/folders/ path, $CLAUDE_JOB_DIR, or a file inside the
# git-ignored .claude/briefs/, in README.md, docs/*.md but DECISIONS.md, docs/decisions/, docs/review/ and the queue.
#
# One check reads the evidence folders (tools/check_evidence_folders.py): every folder directly under
# docs/evidence/ (not archive/) dated on or after the day the README rule landed holds a README.md,
# GENERATION.md or manifest, the "N files" of a README's footprint line is the folder's count, a folder dated
# 2026-12-12 or later names a commit in full (40 hex digits) in it; and no
# file is over 1 MB as stored in a folder dated 2026-12-12 or later, or added or changed by the pull request
# (evidence from before that day, archive/ and the loose files are not swept, unless a pull request
# rewrites one); and in a folder dated 2026-12-27 or later a picture or clip that is no WebP is named in the
# README with its reason, a still is at most 300 KB and a clip at most 1 MB. It reads the folders from git, so a sparse checkout, where docs/evidence/ is absent, reads
# the same as a full one; a clone that lacks the blobs (CI's gates job) sizes a pull request's changed files,
# named by --base origin/$GITHUB_BASE_REF, and on a push to main the dated folders' files from GitHub's tree.
#
# Five checks are about the queue's layout rather than a sentence, and run on the history too:
# a name (<date>-<word>-<word>) used for two different things across docs/todo, docs/decisions,
# docs/review and docs/playtests; a checkbox anywhere under
# docs/todo/, where finishing an item deletes its file; a link in docs/TODO.md to an entry
# folder that does not exist; and an entry's band line, which tools/queue.sh --check judges (no
# `priority:` line opening its README.md, a band outside bug/now/next/later/parked, an `after:` naming
# neither an open entry nor a closed one's record, an `after:` cycle, a band line below the opening
# block), so the band set lives in that one script; and an entry's README that names an item file
# that is gone, with a line of any queue file that narrates work done (a leading status word, or work
# merged or built in a PR or a branch), which tools/check_queue_layout.py judges.
#
# One check is about the citations of the player's words in CLAUDE.md, the skills, the records, the
# queue and the review items, and runs whenever one of them or a playtest is linted: every cited name
# exactly one file under docs/playtests/ or docs/decisions/, and every `#N` a `## #N` heading in it;
# in CLAUDE.md and the skills also no Markdown link, path or anchor into those two folders
# (tools/check_citations.py, under the host's python3).
#
# A hit is `file:line: label`, and a nonzero exit if there is at least one. The marker
# `lint-allow` inside an HTML comment on the same line is a deliberate exception and is not
# reported.
#
# Bash 3.2-safe (no associative arrays, no globstar), no dependency beyond grep/sed/awk.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/lint.sh [--help|-h] [file...]

Scans governed docs for volatile-fact sentence shapes (a commit hash, a branch name, a check
count, a ticked box, a status marker anywhere in the doc) and materialized tracked SVGs for
well-formed XML. Absent skip-worktree SVGs are explicitly reported as omitted; other missing
or unreadable SVGs and parser failures fail the command. With no arguments, scans the whole
governed set (AGENTS.md, CLAUDE.md, README.md, every
.claude/skills/**/*.md, a skill's reference files included, every docs/*.md except DECISIONS.md,
and every file under docs/todo/ and docs/review/). Also fails when project.godot sets
application/config/use_custom_user_dir or custom_user_dir_name (a worktree's override.cfg owns them;
a project-settings save can copy them into project.godot), on a full lint and when it is named. Also checks the queue's layout: a name used for two things across docs/todo,
docs/decisions, docs/review and docs/playtests (a decision or review item drawn without `--entry`, whose
heading ends "· not from an entry", beside an entry of the same date and pair is one), a checkbox under docs/todo/, a link in
docs/TODO.md to an entry folder that does not exist, and every entry's band line (through
tools/queue.sh --check), a README naming an item file that is gone and a queue line narrating work done
(tools/check_queue_layout.py; the same scope, the queue's files), and the citations of the player's words in CLAUDE.md, every
.claude/skills/**/*.md, docs/decisions/, docs/todo/ and docs/review/ (tools/check_citations.py), and that every method of src/ and tests/ overriding a
method of a project class carries its `## Overrides Class.method.` doc line and every such line is true
(tools/check_overrides.py; run on a full lint and when a .gd file is named), that nothing under src/
closes a street or writes the closed ground where the closure planner does not reach
(tools/check_closure_writers.py; run on a full lint and when a .gd file under src/ is named), that
none of the numbers the city's streets are laid out by is read anywhere but in the street lattice
(tools/check_lattice_readers.py; run on a full lint and when a .gd file is named), that
no place under src/ is divided by a tile's size and floored and no tile's number multiplied by it anywhere but in the tile grid
(tools/check_tile_arithmetic.py; run on a full lint and when a .gd file under src/ is named), that
no way under src/ is measured in the screen's px where the ground rule should be asked
(tools/check_ground_lengths.py; the same scope), and
that no doc or .gd comment names a tests/ file that does not exist (tools/check_test_paths.py; on a
full lint over everything it covers, else over the named files it covers), and that no governed doc
names in backticks a path of this repository that does not exist (tools/check_doc_paths.py; the same scope), and that every
evidence folder directly under docs/evidence/ dated on or after the day the README rule landed has a README or manifest and
no README footprint line states a wrong file count and, from 2026-12-12 on, the README names a commit in full (40 hex digits) and no file is over 1 MB as stored in a folder dated 2026-12-12 or later or
added or changed by the pull request, older evidence not being swept, and that in a folder dated 2026-12-27 or later
a picture or clip that is no WebP is named in the README with its reason, a still is at most 300 KB and a clip at most 1 MB
(tools/check_evidence_folders.py;
on a full lint over all folders, else over the folders of the named files under docs/evidence/; in a pull request's CI run the
sizes of the files it changed are read as well, where the clone lacks the blobs, and on a push to main the dated folders' files are sized from GitHub's tree), and that no committed doc names a path only one machine has (a /Users/<name>, /tmp/,
/private/tmp/, /private/var/ or /var/folders/ path, $CLAUDE_JOB_DIR, or a file inside the git-ignored .claude/briefs/) in
README.md, docs/*.md but DECISIONS.md, docs/decisions/, docs/review/ and the queue's files (tools/check_local_paths.py; on a full lint over all
of them, else over the named files it covers). Given file arguments, scans only those --
how the PostToolUse hook calls it after an edit -- and runs the layout check each one belongs to.
A named file that does not exist is an error, not a silent skip.

  tools/lint.sh
  tools/lint.sh docs/CITY.md README.md
EOF
}

for arg in "$@"; do
    case "$arg" in
        --help|-h) usage; exit 0 ;;
        -*)
            echo "unknown option: $arg" >&2
            echo >&2
            usage >&2
            exit 2
            ;;
    esac
done

files=()
if [[ $# -gt 0 ]]; then
    # The hook passes absolute paths; every rule below is written against the repository's own.
    for f in "$@"; do
        files+=("${f#"$root"/}")
    done
else
    [[ -f AGENTS.md ]] && files+=("AGENTS.md")
    [[ -f CLAUDE.md ]] && files+=("CLAUDE.md")
    [[ -f README.md ]] && files+=("README.md")
    # A skill's reference files are rules like its SKILL.md, so every Markdown file under the
    # folder is governed, at any depth; find stands in for the globstar bash 3.2 lacks.
    if [[ -d .claude/skills ]]; then
        while IFS= read -r f; do
            files+=("$f")
        done < <(find .claude/skills -type f -name '*.md' | LC_ALL=C sort)
    fi
    for f in docs/*.md docs/todo/*/*.md docs/review/*.md; do
        [[ -f "$f" ]] && files+=("$f")
    done
fi

hits=0

# True if the line carries a same-line `lint-allow` HTML-comment escape.
is_allowed() {
    grep -qE '<!--[^>]*lint-allow[^>]*-->' <<<"$1"
}

# $1 file  $2 line number  $3 label  $4 full line text (checked for the escape hatch)
report() {
    if is_allowed "$4"; then
        return
    fi
    printf '%s:%s: %s\n' "$1" "$2" "$3"
    hits=$((hits + 1))
}

# A backticked 7-40 digit hex string: shaped exactly like a git commit hash.
lint_hex() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "backticked commit-hash-shaped hex string" "$content"
    done < <(grep -nE '`[0-9a-f]{7,40}`' "$f")
}

# A branch name: feature/<slug>.
lint_branch() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "branch name" "$content"
    done < <(grep -nE '(^|[^a-zA-Z0-9_])feature/[a-z0-9-]+' "$f")
}

# A check count: "NN checks" or "checks, NN failures".
lint_checks() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "check count" "$content"
    done < <(grep -nE '[0-9]+ checks|checks, [0-9]+ failures' "$f")
}

# A ticked box: "- [x]", at the start of a (possibly indented) list item.
lint_ticked() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "ticked box" "$content"
    done < <(grep -nE '^[[:space:]]*- \[x\]' "$f")
}

# A status word after a "·" in a heading line (# through ####).
lint_heading_status() {
    local f="$1" n content after
    while IFS=: read -r n content; do
        after="${content#*·}"
        [[ "$after" == "$content" ]] && continue
        if grep -qE '(^|[^a-zA-Z])(in progress|not started|partly built|done)([^a-zA-Z]|$)' <<<"$after"; then
            report "$f" "$n" "status word in a heading" "$content"
        fi
    done < <(grep -nE '^#{1,4} .*·' "$f")
}

# A status marker anywhere in a governed doc, not only after a middot in a heading: a
# parenthetical status word — `(done)`, optionally wrapped in emphasis asterisks — or a `Done:`
# paragraph prefix. CLAUDE.md: "a 'Done:' paragraph ... or a status word in a heading is a quest
# log wherever it stands."
lint_status_marker() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "status marker" "$content"
    done < <(grep -nE '\*?\((in progress|not started|partly built|done)\)\*?|^[[:space:]]*Done:' "$f")
}

# A checkbox anywhere in the queue's files: an item is a file, and finishing it deletes the file.
lint_queue_checkbox() {
    local f="$1" n content
    while IFS=: read -r n content; do
        report "$f" "$n" "checkbox in a queue file (an item is a file; finishing it deletes the file)" "$content"
    done < <(grep -nE '^[[:space:]]*[-*] \[[ ~xX]\]' "$f")
}

# A link in docs/TODO.md to docs/todo/<name>/ where no such folder is.
lint_order_links() {
    local f="docs/TODO.md" n content name
    [[ -f "$f" ]] || return
    while IFS=: read -r n content; do
        for name in $(printf '%s\n' "$content" | grep -oE '\]\(todo/[^)/]+' | sed 's#^](todo/##'); do
            [[ -d "docs/todo/$name" ]] \
                || report "$f" "$n" "link to an entry folder that does not exist: todo/$name/" "$content"
        done
    done < <(grep -nE '\]\(todo/[^)/]+' "$f")
}

# One pair of words is one thing. A name is <date>-<word>-<word>, with a -2, -3 or -<word>-<word> suffix
# for a further decision or review item from one entry; the words need not be in tools/names/, since a name typed
# by hand is taken all the same. A pair may appear under two dates, or as a playtest and as
# anything else, nowhere. Under one date, an entry's folder, its decisions and its review items
# share the name on purpose; a decision or review item new-name.sh drew without --entry says so in
# its heading ("· not from an entry"), and may share its name with nothing. A milestone-numbered
# file, or a record named by a longer heading slug, is not a name and is skipped. A four-word name
# is a further record only when its first two words are themselves an entry, a folder under
# docs/todo or a record `<entry>.md`; its last two words are a name too, and are checked as one.
lint_duplicate_names() {
    local folder path base own entries
    entries=" "
    for folder in docs/todo docs/decisions docs/review; do
        [[ -d "$folder" ]] || continue
        for path in "$folder"/*; do
            [[ -e "$path" ]] || continue
            base="${path##*/}"
            base="${base%.md}"
            [[ "$base" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z]+-[a-z]+$ ]] && entries="$entries$base "
        done
    done
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        printf '%s\n' "$line"
        hits=$((hits + 1))
    done < <(
        for folder in docs/todo docs/decisions docs/review docs/playtests; do
            [[ -d "$folder" ]] || continue
            for path in "$folder"/*; do
                [[ -e "$path" ]] || continue
                base="${path##*/}"
                base="${base%.md}"
                [[ "$base" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z]+-[a-z]+(-[0-9]+|-[a-z]+-[a-z]+)?$ ]] || continue
                if [[ "$base" =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z]+-[a-z]+)-[a-z]+-[a-z]+$ ]]; then
                    [[ "$entries" == *" ${BASH_REMATCH[1]} "* ]] || continue
                fi
                own=0
                if [[ "$folder" == docs/decisions || "$folder" == docs/review ]] \
                    && grep -qF '· not from an entry' <<<"$(head -n 1 "$path")"; then
                    own=1
                fi
                printf '%s %s %s\n' "$folder" "$base" "$own"
            done
        done | awk '
            {
                folder = $1; base = $2; own = $3
                n = split(substr(base, 12), part, "-")
                pair = part[1] "-" part[2]
                date = substr(base, 1, 10)
                kind = (folder == "docs/playtests") ? "playtest" : "entry"
                key = date " " kind
                if (!((pair, key) in seen)) { seen[pair, key] = 1; count[pair]++ }
                files[pair, key]++
                if (own) owned[pair, key] = 1
                where[pair] = where[pair] " " folder "/" base
                if (n == 4) {
                    pair2 = part[3] "-" part[4]
                    key2 = date " second " base
                    if (!((pair2, key2) in seen)) { seen[pair2, key2] = 1; count[pair2]++ }
                    where[pair2] = where[pair2] " " folder "/" base
                }
            }
            END {
                for (k in owned) if (files[k] > 1) { split(k, kp, SUBSEP); bad[kp[1]] = 1 }
                for (p in count) if (count[p] > 1) bad[p] = 1
                for (p in bad) printf "%s: duplicate name, used for more than one thing:%s\n", p, where[p]
            }
        '
    )
}

# Every entry's band line, as tools/queue.sh --check judges it: that script owns the band set and
# the order, so the rules are written once. A missing queue.sh is a hit, not a skipped check.
lint_bands() {
    local out status
    if [[ ! -x tools/queue.sh ]]; then
        echo "tools/lint.sh: tools/queue.sh is needed to check the entries' band lines and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(./tools/queue.sh --check 2>&1)"
    status=$?
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        printf '%s\n' "$line"
        hits=$((hits + 1))
    done <<< "$out"
    if [[ "$status" -ne 0 && -z "$out" ]]; then
        echo "tools/lint.sh: tools/queue.sh --check failed without naming a line" >&2
        hits=$((hits + 1))
    fi
}

layout_names=0
layout_order=0
# The player's own game and editor must keep Godot's default user:// folder: a project.godot that
# sets a custom one sends their save, logs and telemetry to an agent's folder, and the tools that
# delete that folder with its worktree then delete the player's. An agent worktree's folder is set
# in its git-ignored override.cfg (tools/lib_user_dir.sh), which Godot's own project-settings save
# can copy into project.godot; this is where that copy is caught.
lint_project_godot() {
    local f="$1" n content
    [[ -f "$f" ]] || { echo "tools/lint.sh: no such file: $f" >&2; exit 2; }
    while IFS=: read -r n content; do
        report "$f" "$n" "project.godot sets a custom user:// folder (${content%%=*}); only a worktree's override.cfg may" "$content"
    done < <(grep -nE '^config/(use_custom_user_dir|custom_user_dir_name)[[:space:]]*=' "$f")
}
if [[ $# -eq 0 ]]; then
    [[ ! -f project.godot ]] || lint_project_godot project.godot
fi

for f in "${files[@]}"; do
    case "$f" in
        project.godot|*/project.godot) lint_project_godot "$f"; continue ;;
    esac
    case "$f" in
        docs/todo/*|docs/decisions/*|docs/review/*|docs/playtests/*) layout_names=1 ;;
    esac
    case "$f" in
        docs/TODO.md|docs/todo/*) layout_order=1 ;;
    esac
    if [[ -f "$f" ]]; then
        case "$f" in
            docs/todo/*) lint_queue_checkbox "$f" ;;
        esac
    fi
    case "$f" in
        docs/DECISIONS.md|docs/decisions/*|docs/playtests/*|docs/evidence/README.md)
            [[ -f "$f" ]] || { echo "tools/lint.sh: no such file: $f" >&2; exit 2; }
            continue
            ;;
    esac
    if [[ ! -f "$f" ]]; then
        echo "tools/lint.sh: no such file: $f" >&2
        exit 2
    fi
    lint_hex "$f"
    lint_branch "$f"
    lint_checks "$f"
    lint_ticked "$f"
    lint_heading_status "$f"
    lint_status_marker "$f"
done

# Every tracked SVG is well-formed XML. Godot's importer forgives a comment containing `--`, which
# the XML grammar forbids, so a picture can boot and draw here and still be a parse error to
# every other reader — GitHub refuses to render it. Checked with python3's own parser, which CI
# and every development machine carry; a missing python3 is reported rather than skipped, since
# a check that silently does nothing is the failure this whole script exists to prevent. When
# called with explicit files (the hook's way), only SVGs among them are checked. Default scans
# report intentionally absent skip-worktree paths separately; ordinary missing files fail.
lint_svgs() {
    local svgs=() f output
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            [[ "$f" == *.svg ]] && svgs+=("$f")
        done
    else
        svgs=(--tracked)
    fi
    [[ ${#svgs[@]} -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check SVG well-formedness and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if ! output="$(python3 - "${svgs[@]}" <<'PY'
import os
import subprocess
import sys
import xml.etree.ElementTree as ET
paths = sys.argv[1:]
omitted = 0
if paths == ["--tracked"]:
    tracked = subprocess.check_output(["git", "ls-files", "-t", "-z", "--", "*.svg"])
    paths = []
    for entry in tracked.split(b"\0"):
        if not entry:
            continue
        path = os.fsdecode(entry[2:])
        if entry[:1] == b"S" and not os.path.lexists(path):
            omitted += 1
        else:
            paths.append(path)
failed = False
for path in paths:
    try:
        ET.parse(path)
    except ET.ParseError as error:
        print("%s:%s: not well-formed XML (%s)" % (path, error.position[0], error))
        failed = True
    except OSError as error:
        print("%s: cannot read SVG (%s)" % (path, error))
        failed = True
if omitted:
    print("SVG scope: %d materialized files checked; %d absent skip-worktree files omitted" % (len(paths), omitted))
sys.exit(1 if failed else 0)
PY
)"; then
        echo "tools/lint.sh: SVG validation failed" >&2
        hits=$((hits + 1))
    fi
    [[ -z "$output" ]] || printf '%s\n' "$output"
}

# The citations of the player's words (CLAUDE.md, "cite the player's words and never quote
# them"). tools/check_citations.py does the reading under the host's python3, since CI runs this
# before it installs uv. Given files, it checks CLAUDE.md, the skill files, the queue's and the review
# items' among them; a playtest or a record among them can break a citation anywhere, so that checks
# them all.
lint_citations() {
    local targets=() f out status all=0
    [[ $# -eq 0 ]] && all=1
    for f in "$@"; do
        case "$f" in
            docs/playtests/*|docs/decisions/*) all=1 ;;
            CLAUDE.md|.claude/skills/*.md|docs/todo/*.md|docs/todo/*/*.md|docs/review/*.md) targets+=("$f") ;;
        esac
    done
    if [[ "$all" -eq 0 && ${#targets[@]} -eq 0 ]]; then
        return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the citations and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ "$all" -eq 1 ]]; then
        out="$(python3 tools/check_citations.py 2>&1)"
    else
        out="$(python3 tools/check_citations.py "${targets[@]}" 2>&1)"
    fi
    status=$?
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        printf '%s\n' "$line"
        hits=$((hits + 1))
    done <<< "$out"
    if [[ "$status" -ne 0 && -z "$out" ]]; then
        echo "tools/lint.sh: tools/check_citations.py failed without naming a line" >&2
        hits=$((hits + 1))
    fi
}

# Every override of a project class carries its `## Overrides Class.method.` doc line, and every such
# line is true (tools/check_overrides.py, under the host's python3, reading src/ and tests/ as text).
# It reads the whole tree, so it runs on a full lint and when a `.gd` file is among the arguments.
lint_overrides() {
    local f run=0 out status
    [[ $# -eq 0 ]] && run=1
    for f in "$@"; do
        [[ "$f" == *.gd ]] && run=1
    done
    [[ "$run" -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the overrides and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(python3 tools/check_overrides.py 2>&1)"
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            # The script's own summary line is not a hit; each `path:line:` line is.
            [[ "$line" == tools/check_overrides.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
    fi
}

# No street is closed, nor the closed ground written, anywhere under src/ that the closure planner
# does not reach (tools/check_closure_writers.py, under the host's python3, reading src/ as text).
# It reads the whole of src/, so it runs on a full lint and when a `.gd` file under src/ is named.
lint_closure_writers() {
    local f run=0 out status
    [[ $# -eq 0 ]] && run=1
    for f in "$@"; do
        [[ "$f" == src/*.gd ]] && run=1
    done
    [[ "$run" -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the closure writers and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(python3 tools/check_closure_writers.py 2>&1)"
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            # The script's own summary line is not a hit; each `path:line:` line is.
            [[ "$line" == tools/check_closure_writers.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
    fi
}

# None of the numbers the city's streets are laid out by is read anywhere but in the street lattice
# (tools/check_lattice_readers.py, under the host's python3, reading src/, tests/ and tools/ as text).
# It reads all three, so it runs on a full lint and when a `.gd` file under one of them is named.
lint_lattice_readers() {
    local f run=0 out status
    [[ $# -eq 0 ]] && run=1
    for f in "$@"; do
        [[ "$f" == src/*.gd || "$f" == tests/*.gd || "$f" == tools/*.gd ]] && run=1
    done
    [[ "$run" -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the lattice readers and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(python3 tools/check_lattice_readers.py 2>&1)"
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            # The script's own summary line is not a hit; each `path:line:` line is.
            [[ "$line" == tools/check_lattice_readers.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
    fi
}

# No place under src/ is turned into a tile, or a tile into a place, by arithmetic on the tile's size anywhere
# but in the tile grid (tools/check_tile_arithmetic.py, under the host's python3, reading src/ as text), so it
# runs on a full lint and when a `.gd` file under src/ is named.
lint_tile_arithmetic() {
    local f run=0 out status
    [[ $# -eq 0 ]] && run=1
    for f in "$@"; do
        [[ "$f" == src/*.gd ]] && run=1
    done
    [[ "$run" -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the tile arithmetic and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(python3 tools/check_tile_arithmetic.py 2>&1)"
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            # The script's own summary line is not a hit; each `path:line:` line is.
            [[ "$line" == tools/check_tile_arithmetic.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
    fi
}

# No way under src/ is measured in the screen's own px but where the check's tables hold it: the run's ground
# rule is asked (tools/check_ground_lengths.py, under the host's python3, reading src/ as text), so it runs on a
# full lint and when a `.gd` file under src/ is named.
lint_ground_lengths() {
    local f run=0 out status
    [[ $# -eq 0 ]] && run=1
    for f in "$@"; do
        [[ "$f" == src/*.gd ]] && run=1
    done
    [[ "$run" -eq 0 ]] && return
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the ground lengths and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    out="$(python3 tools/check_ground_lengths.py 2>&1)"
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            # The script's own summary line is not a hit; each `path:line:` line is.
            [[ "$line" == tools/check_ground_lengths.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
    fi
}

# No doc or code comment names a tests/ file that does not exist (tools/check_test_paths.py, under
# the host's python3). On a full lint it reads everything it covers; given files, the ones of them
# it covers (a governed doc, or a .gd file under src/, tests/ or tools/).
lint_test_paths() {
    local targets=() f out status
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            [[ -f "$f" ]] || continue
            # The script's own scope, so a lint of a file it does not read never starts it.
            case "$f" in
                docs/DECISIONS.md|docs/*/*) ;;
                AGENTS.md|CLAUDE.md|README.md|.claude/skills/*.md|docs/*.md) targets+=("$f") ;;
                src/*.gd|tests/*.gd|tools/*.gd) targets+=("$f") ;;
            esac
        done
        [[ ${#targets[@]} -eq 0 ]] && return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the named test files and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ ${#targets[@]} -eq 0 ]]; then
        out="$(python3 tools/check_test_paths.py 2>&1)"
    else
        out="$(python3 tools/check_test_paths.py "${targets[@]}" 2>&1)"
    fi
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            [[ "$line" == tools/check_test_paths.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
        if [[ -z "$out" ]]; then
            echo "tools/lint.sh: tools/check_test_paths.py failed without naming a line" >&2
            hits=$((hits + 1))
        fi
    fi
}

# No governed doc names, in backticks, a path of this repository that does not exist
# (tools/check_doc_paths.py, under the host's python3). On a full lint it reads everything it
# covers; given files, the ones of them it covers (a governed doc).
lint_doc_paths() {
    local targets=() f out status
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            [[ -f "$f" ]] || continue
            # The script's own scope, so a lint of a file it does not read never starts it.
            case "$f" in
                docs/DECISIONS.md|docs/*/*) ;;
                AGENTS.md|CLAUDE.md|README.md|.claude/skills/*.md|docs/*.md) targets+=("$f") ;;
            esac
        done
        [[ ${#targets[@]} -eq 0 ]] && return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the named paths and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ ${#targets[@]} -eq 0 ]]; then
        out="$(python3 tools/check_doc_paths.py 2>&1)"
    else
        out="$(python3 tools/check_doc_paths.py "${targets[@]}" 2>&1)"
    fi
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            [[ "$line" == tools/check_doc_paths.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
        if [[ -z "$out" ]]; then
            echo "tools/lint.sh: tools/check_doc_paths.py failed without naming a line" >&2
            hits=$((hits + 1))
        fi
    fi
}

# An entry's README names no item file that is gone, and no queue file narrates work done
# (tools/check_queue_layout.py, under the host's python3). On a full lint it reads the whole queue;
# given files, the ones of them in an entry's folder.
lint_queue_layout() {
    local targets=() f out status
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            [[ -f "$f" ]] || continue
            case "$f" in
                docs/todo/*/*.md) targets+=("$f") ;;
            esac
        done
        [[ ${#targets[@]} -eq 0 ]] && return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the queue's files and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ ${#targets[@]} -eq 0 ]]; then
        out="$(python3 tools/check_queue_layout.py 2>&1)"
    else
        out="$(python3 tools/check_queue_layout.py "${targets[@]}" 2>&1)"
    fi
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            [[ "$line" == tools/check_queue_layout.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
        if [[ -z "$out" ]]; then
            echo "tools/lint.sh: tools/check_queue_layout.py failed without naming a line" >&2
            hits=$((hits + 1))
        fi
    fi
}

# Every evidence folder has a README or manifest, a true footprint count and, from 2026-12-12 on, a commit named in
# full (40 hex digits) in it
# (tools/check_evidence_folders.py, under the host's python3, reading the folders from git). On a full
# lint it reads every folder; given files, the folders of those of them under docs/evidence/. The size cap
# needs a blob a partial clone does not hold, so CI reads it one of two ways and neither is skipped quietly:
# in a pull request's run (GITHUB_BASE_REF set) it sizes the files the pull request changed since
# origin/$GITHUB_BASE_REF, whose blobs are fetched, and a base that does not resolve is a failure; in a
# push's run (GITHUB_EVENT_NAME is push, with GITHUB_REPOSITORY and GITHUB_SHA) it sizes the files of the folders
# dated 2026-12-12 or later from GitHub's tree of the pushed commit, which downloads no blob (it needs gh and
# GH_TOKEN, and a tree it cannot read is a failure). A pull request's changed files are judged wherever they are.
lint_evidence_folders() {
    local targets=() flags=() f out status
    if [[ "${GITHUB_EVENT_NAME:-}" == push && -n "${GITHUB_REPOSITORY:-}" && -n "${GITHUB_SHA:-}" ]]; then
        flags+=(--github "${GITHUB_REPOSITORY}@${GITHUB_SHA}")
    elif [[ -n "${GITHUB_BASE_REF:-}" ]]; then
        flags+=(--base "origin/${GITHUB_BASE_REF}")
    fi
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            case "$f" in
                docs/evidence/*) targets+=("$f") ;;
            esac
        done
        [[ ${#targets[@]} -eq 0 ]] && return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the evidence folders and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ ${#targets[@]} -eq 0 ]]; then
        out="$(python3 tools/check_evidence_folders.py ${flags[@]+"${flags[@]}"} 2>&1)"
    else
        out="$(python3 tools/check_evidence_folders.py ${flags[@]+"${flags[@]}"} "${targets[@]}" 2>&1)"
    fi
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            [[ "$line" == tools/check_evidence_folders.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
        if [[ -z "$out" ]]; then
            echo "tools/lint.sh: tools/check_evidence_folders.py failed without naming a line" >&2
            hits=$((hits + 1))
        fi
    fi
}

# No committed doc names a path only one machine has (tools/check_local_paths.py, under the host's
# python3). On a full lint it reads everything it covers; given files, the ones of them it covers
# (README.md, a top-level docs/*.md but DECISIONS.md, a record, a review item, a queue file).
lint_local_paths() {
    local targets=() f out status
    if [[ $# -gt 0 ]]; then
        for f in "$@"; do
            [[ -f "$f" ]] || continue
            # The script's own scope, so a lint of a file it does not read never starts it.
            case "$f" in
                docs/DECISIONS.md) ;;
                README.md|docs/decisions/*.md|docs/review/*.md|docs/todo/*/*.md) targets+=("$f") ;;
                docs/*/*) ;;
                docs/*.md) targets+=("$f") ;;
            esac
        done
        [[ ${#targets[@]} -eq 0 ]] && return
    fi
    if ! command -v python3 >/dev/null 2>&1; then
        echo "tools/lint.sh: python3 is needed to check the docs for local paths and was not found" >&2
        hits=$((hits + 1))
        return
    fi
    if [[ ${#targets[@]} -eq 0 ]]; then
        out="$(python3 tools/check_local_paths.py 2>&1)"
    else
        out="$(python3 tools/check_local_paths.py "${targets[@]}" 2>&1)"
    fi
    status=$?
    if [[ "$status" -ne 0 ]]; then
        while IFS= read -r line; do
            [[ -z "$line" ]] && continue
            printf '%s\n' "$line"
            [[ "$line" == tools/check_local_paths.py:* ]] || hits=$((hits + 1))
        done <<< "$out"
        if [[ -z "$out" ]]; then
            echo "tools/lint.sh: tools/check_local_paths.py failed without naming a line" >&2
            hits=$((hits + 1))
        fi
    fi
}

lint_svgs "$@"
lint_overrides "$@"
if [[ $# -eq 0 ]]; then
    lint_closure_writers
    lint_lattice_readers
    lint_tile_arithmetic
    lint_ground_lengths
    lint_test_paths
    lint_doc_paths
    lint_queue_layout
    lint_evidence_folders
    lint_local_paths
else
    lint_closure_writers "${files[@]}"
    lint_lattice_readers "${files[@]}"
    lint_tile_arithmetic "${files[@]}"
    lint_ground_lengths "${files[@]}"
    lint_test_paths "${files[@]}"
    lint_doc_paths "${files[@]}"
    lint_queue_layout "${files[@]}"
    lint_evidence_folders "${files[@]}"
    lint_local_paths "${files[@]}"
fi
if [[ $# -eq 0 ]]; then
    lint_citations
else
    lint_citations "${files[@]}"
fi
if [[ $# -eq 0 || "$layout_names" -eq 1 ]]; then
    lint_duplicate_names
fi
if [[ $# -eq 0 || "$layout_order" -eq 1 ]]; then
    lint_order_links
    lint_bands
fi

if [[ "$hits" -gt 0 ]]; then
    echo
    echo "FAILED: $hits lint hit(s)" >&2
    exit 1
fi

echo "OK"
