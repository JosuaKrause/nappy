#!/usr/bin/env bash
# Names the project skills that govern the file about to be edited, and refuses the first edit of
# an area until they have been read; and refuses every edit in an agent's worktree until the work
# items its brief names have been read (see "The work items").
#
# A skill that has to be remembered is not a rule. This fires on the Edit/Write itself, maps the
# path to the skills in .claude/skills/ that govern it, and answers with their index: each skill's
# name, path, size and one-line description (lib_rules_index.sh says why an index and never the
# text). The first edit of an area is denied with that index as the reason, which the harness
# shows to the session. Reading is the step between that and the same edit made again, and the
# retry is how a session says it has read: the hook then looks in the transcript of the session
# or sub-agent making the call (see "The transcript" below) for a tool call that reads each skill
# the refusal named, and passes the edit where every one shows a read. A refused skill with no
# read is named again, alone, and the edit is refused again. A skill can reach a session another
# way (pasted in, kept in a compaction's summary) and show no read, so a skill that has been
# refused a second time for it is let through at the third attempt, with a line of context that
# says it was not seen read: no skill costs more than two refusals.
#
# What counts as a read, anywhere in the transcript and so before the first refusal too: a `Read`
# of the skill's SKILL.md with neither offset nor limit (a partial read is no read), a `Skill`
# call naming it, or another tool call, a shell command or a script, whose input names the file
# (.claude/skills/<name>/SKILL.md). A shell command or a script is not told from a partial read
# of the file, so naming it counts. The input of a Write, Edit, MultiEdit, NotebookEdit, Agent,
# Task or SendMessage call never counts: a brief that names a skill's path does not read it. Only
# a tool call's input is searched: the refusal's own index names the path too, and sits in the
# transcript as a tool result.
#
# The transcript. The payload's `transcript_path` is the main session's transcript; a
# sub-agent's own lives beside it, at <that path without .jsonl>/subagents/agent-<agent_id>.jsonl
# (an `agent_id` in the payload; a path already of that shape is used as it is). Where the file
# cannot be read the reads cannot be checked, so the edit passes with a line of context saying
# so; a payload with no `transcript_path` passes as it always did. The search is a `perl` (`grep`
# where there is none) pass for the two strings a read can hold, then `jq` over the few lines
# that hold one: on an 87 MB transcript under the harness's environment, perl takes about a third
# of a second where BSD grep with two patterns takes about one and a half.
#
# Named once per skill per session: the marker files under $STATE record what has been named. A
# marker written by a refusal holds the time of it, and an edit that arrives within
# $BATCH_SECONDS of that time is refused as well, in one line: the calls of one message run back
# to back, so without it the first of them would be refused and the rest would land unread. The
# window is a clock standing in for "the same message", and it is wrong both ways, which is why
# it is short. A session that had read the skills before and makes the edit again at once can
# land inside it, so that refusal says both things it can be, and that the edit is made again.
# An edit of the area after the window is the retry that the transcript check judges; a marker
# holds a refusal's time until the check passes the skill, and "ok" after. A marker whose time is
# in the future (the clock stepped back) counts as old: the edit passes and the marker is
# emptied, so that it cannot refuse an edit later, when the clock reaches it. A skill's
# `<skill>.misses` file, beside its marker, is written when the check refused it once.
#
# A sub-agent's PreToolUse payload carries its own `agent_id`, but `session_id` is the
# *parent's* -- an orchestrator and every sub-agent it spawns share one session_id. Keyed on
# session_id alone, the first of them to touch an area silently used up that area's marker for
# all the others, and in two observed sessions only one of nine sub-agents that edited a .gd file
# ever received the godot rules. So the state directory is keyed on the agent too: plain
# `$session` for the main session (no agent_id in its payload), `$session-<agent_id>` for a
# sub-agent -- giving every sub-agent its own markers and so its own refusal at its own first
# edit of each area. A second area in the same session is refused the same way, naming only the
# skills not named before. After a compaction session-rules.sh clears the main session's
# markers, so each of its areas is refused once more. A sub-agent's are not cleared: the hooks
# documentation gives a sub-agent SubagentStart, when it is spawned, and describes SessionStart
# as a session's, and no hook here is wired to SubagentStart or to a compaction event. So a
# sub-agent whose context is compacted is not refused a second time for a skill, which is a known
# limit; the work items below are asked for again, by the transcript itself.
#
# The work items. A brief names the items of the models it works on, each with what the player has
# said of its model, and an agent reads them whole before it works on them (inbox #2788 in olive-lemur). They are held
# harder than a skill: no edit in the brief's checkout passes while one is unread or not to be found,
# at any attempt, and one that changed after it was read, or was read before a compaction, is asked
# for again. lib_work_items.sh holds all of it and
# says what a read is; here its answer is added to whatever is said of the skills. A refusal for an
# unread item leaves the skills' markers and their count of refusals as they are.
#
# Spawning a sub-agent (the Agent/Task tool) gets the index as context beside the call and is
# never refused: a spawn carries a whole brief, and a refusal would have it written twice.
#
# Reads the hook JSON on stdin; prints a PreToolUse permissionDecision "deny" with the index as
# its reason, hookSpecificOutput.additionalContext, or nothing.

set -uo pipefail
# No word below is ever meant as a file name pattern: the table's globs are matched as text.
set -f

input=$(cat)
tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)
path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
session=$(printf '%s' "$input" | jq -r '.session_id // "nosession"' 2>/dev/null)
agent=$(printf '%s' "$input" | jq -r '.agent_id // empty' 2>/dev/null)
tpath=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)

# Repo root: this script lives at <root>/.claude/hooks/
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
skills="$root/.claude/skills"
# shellcheck source=.claude/hooks/lib_rules_index.sh
source "$here/lib_rules_index.sh"
# shellcheck source=.claude/hooks/lib_work_items.sh
source "$here/lib_work_items.sh"
if [ -n "$agent" ]; then
	state="${TMPDIR:-/tmp}/claude-nappy-rules/$session-$agent"
else
	state="${TMPDIR:-/tmp}/claude-nappy-rules/$session"
fi
mkdir -p "$state" 2>/dev/null

# How long after a refusal another edit of the same area counts as part of the same message. The
# hook answers in well under a second and the next call's hook starts when the refusal returns,
# so two seconds cover a message's calls and catch few edits made again by a session that had
# already read.
BATCH_SECONDS=2

# What governs what, one row per line of CLAUDE.md's path table ("The rules load themselves"),
# in the same order and the same words: tools/test_rules_hooks.sh compares the two row for row.
# Left of "=>" are the row's paths, right of it the skills it brings. A path is written from the
# checkout's root; one with no "/" is a file's name at any depth; "**" stands for any folders and
# "*" for any run of characters, a "/" among them, as in a `case` pattern (so `tools/*.py` reaches
# a Python file in a folder below tools/ too). `tool:<Name>` is a tool call and not a path.
#
# Only files an edit tool can write have a row. A PNG, a recording or a sound file is written by
# a tool or copied in, which this hook never sees, so the tools that write them name their skill
# themselves (tools/reference.sh, tools/synthesize-sfx.py, tools/shot.sh).
# rules-table-begin
rows=(
	"src/events/** => events"
	"src/city/** src/routes/** => city"
	"src/crowd/** src/city/traffic_signals.gd src/city/traffic_light.gd src/ground_shape.gd => crowd-traffic"
	"src/ui/** src/player/hints/** sprites.gd palette.gd src/events/simulation/views/event_look.gd src/events/simulation/views/event_pictures.gd src/crowd/crowd_agent.gd src/player/stroller.gd src/events/simulation/warning_board.gd src/world/drawn_view.gd => cues"
	"src/telemetry/** src/autoload/telemetry.gd => telemetry"
	"src/autoload/tuning.gd src/events/data/event_catalogue.gd src/events/model/event_scheduler.gd src/crowd/crowd_lanes.gd src/player/baby.gd src/city/city.gd src/field.gd src/events/model/dawn_phases/ruled_roadblock_ground.gd src/events/model/ruled_location_ground.gd src/events/model/dawn_phases/dawn_masts.gd src/events/model/dawn_phases/dawn_spoilers.gd src/events/data/placement_density.gd src/events/model/unit_fills.gd => balance"
	"tools/*.py pyproject.toml uv.lock .python-version => python-tooling"
	"tools/synthesize-sfx.py tools/sound-lab.sh tools/sound-lab/passes.json => sound-effects"
	"tools/reference.sh tools/reference.py docs/reference/** docs/style-references/** => reference-photos"
	"tools/** src/dev/dev_flags.gd src/dev/auto_screenshot.gd => cli-tools"
	"tests/** => verify writing-tests"
	"docs/playtests/*.md docs/TODO.md docs/todo/** docs/review/** => playtest-feedback"
	"art/illustrated/** => illustrated-png"
	"assets/atlases/membership.json => svg-art illustrated-png"
	"docs/evidence/archive/rejected-graphics/** => rejected-graphics"
	"docs/evidence/** => verify session-captures"
	".github/workflows/** => verify"
	".claude/settings.json docs/decisions/** => committing"
	"*.gd *.tscn *.gdshader project.godot => godot"
	"src/**/*.gd => designing-classes"
	"*.svg => svg-art"
	"game/**/*.rs game/**/*.toml => rust"
	"game/crates/an-event/** game/crates/events-that-chase/** game/crates/events-that-drive-or-leave/** game/crates/events-sent-to-her/** game/crates/the-event-manager/** game/crates/dawn-draws/** game/crates/dawn-phases/** game/crates/street-judge/** game/crates/picture-tables/** game/crates/looks-of-people-and-animals/** game/crates/looks-of-vehicles-and-barriers/** game/crates/rows/** game/crates/facts/** game/crates/ports/** => events"
	"game/crates/city-making/** game/crates/city-dressing/** game/crates/routes/** game/crates/closures-and-regions/** game/crates/seals/** game/crates/houses/** game/crates/shadows/** game/crates/street-things/** game/crates/water-and-edge/** game/crates/atlas-and-ground/** game/crates/park-people/** game/crates/the-event-manager/** game/crates/scene-recipes/** game/crates/base/** game/crates/rows/** game/crates/facts/** game/crates/paint/** => city"
	"game/crates/walkers/** game/crates/cars/** game/crates/crowd-keeper/** game/crates/figures/** game/crates/street-things/** game/crates/facts/** game/crates/ports/** => crowd-traffic"
	"game/crates/screens/** game/crates/hints/** game/crates/controls/** game/crates/text-and-menus/** game/crates/her/** game/crates/figures/** game/crates/crowd-keeper/** game/crates/looks-of-people-and-animals/** game/crates/picture-tables/** game/crates/paint/** => cues"
	"game/crates/the-run-log/** game/crates/saves-and-counts/** game/crates/frame-figures/** => telemetry"
	"game/crates/base/** game/crates/rows/** game/crates/facts/** game/crates/her/** game/crates/dawn-draws/** game/crates/dawn-phases/** game/crates/street-things/** => balance"
	"game/crates/rows/** game/crates/rigs/** game/crates/runner-and-comparer/** => cli-tools"
	"game/crates/*/tests/** game/crates/*/tests.rs => writing-tests"
	"game/**/*.rs => designing-classes"
	"src/** tests/** game/** => orchestrating"
	"tool:Agent tool:Task => orchestrating"
)
# rules-table-end
# Why a row is there, where its paths do not say it:
# - src/routes/ holds StreetNetwork, ClosurePlanner, RouteTree, SealPlanner and RegionPlanner,
#   which the city skill's description names.
# - TrafficSignals and TrafficLight sit under src/city/ and GroundShape at the top of src/; the
#   crowd-traffic skill's description names TrafficSignals, and GroundShape.tiles_under() is the
#   crowd's footprint rule.
# - The first four files named after palette.gd draw the cues: the mark and its color, the car's
#   caret, the exclamation mark over the stroller, and the warning board that raises it. The fifth,
#   drawn_view.gd, in src/world/ since it draws nothing, is the box every off-screen redraw gate
#   asks, which the cues skill's redraw-gate rules are about.
# - The six files named after tuning.gd hold the numbers the balance skill's description names
#   outside Tuning: the catalogue's caps and weights, the role-by-view weights, the crowd's
#   busyness, the baby's excitement, the city's decay multipliers and the field's falloff.
# - The four files named after field.gd are the dawn phases and the ruled ground, which hold the
#   roadblocks' close-by distance, the mouse's two numbers (how near a sack pile it prefers to
#   stand, and how many extra copies of such a spot it draws from), the curfew day and the park
#   spoilers' numbers.
# - placement_density.gd is the declared table of the event density, and unit_fills.gd turns it
#   into the bags' fills, the numbers the balance skill's "Change the event density" sets.
# - assets/atlases/membership.json is the text file both kinds of artwork are registered in.
# - docs/evidence/ holds experiment evidence (verify: its method, provenance and retention) and
#   captures (session-captures: where a frame is kept and what it may be said to prove).
# - A workflow under .github/workflows/ decides what the `test` check means, which verify owns.
# - committing owns the two things in its row: the allow lines in the settings file and why no
#   other is added, and how a decision record is named and filed.
# - The hook scripts under .claude/hooks/ have no row. No skill says what a change to one owes
#   (CLAUDE.md does: its cases in tools/test_rules_hooks.sh, and this table kept in step with
#   CLAUDE.md's), and a row that names a skill which does not cover its path costs a read and
#   delivers no rule.
# - A crate of game/, the game in Rust, brings the skills that the old files it answers for bring, by the
#   whole crate, since its files have names of their own. Left out, where a read costs more than it
#   tells: cues for frame-figures, and for the contracts what three of their old files or fewer brought
#   (cues for base, rows and ports; events and crowd-traffic for base; city for ports). A Rust
#   module's tests bring writing-tests and not verify, since the rust skill has their one command.
#   tools/test_rules_hooks.sh fails a row that names a crate which is not there.
# - A Rust module's tests stand in a tests.rs of their own (the rust skill), so that a path tells
#   them from the code.
# - The orchestrating row for src/, tests/ and game/ is a backstop for a session that started without
#   session-rules.sh, which names that skill at the start and writes the same marker. It is the
#   orchestrating session's skill, so that row never applies to a sub-agent (an `agent_id` in the
#   payload); a sub-agent that itself spawns one is named it by the tool row.

# The subject the rows are matched against: the tool, for a spawn, or the file's path inside its
# checkout. Only a path under the computed repo root qualifies, so a same-named directory
# elsewhere on disk -- /tmp/elsewhere/src/events/x.gd -- gets none of this project's rules; an
# agent's worktree sits under the root, at .claude/worktrees/<name>/, and its files are governed
# like the main checkout's.
#
# The path is first read as text, with its "." and ".." parts and doubled slashes taken out, so
# that <root>/docs/../src/events/a.gd is named what <root>/src/events/a.gd is. Nothing is looked
# up on disk: the file need not exist yet, and a path that is not absolute is nobody's.
normalized() {
	local part out="" IFS=/
	for part in $1; do
		case "$part" in
			''|.) ;;
			..) out="${out%/*}" ;;
			*) out="$out/$part" ;;
		esac
	done
	printf '%s' "${out:-/}"
}

rel=""
checkout="$root"
spawn=0
if [ "$tool" = "Agent" ] || [ "$tool" = "Task" ]; then
	spawn=1
else
	[ -z "$path" ] && exit 0
	case "$path" in
		/*) path=$(normalized "$path") ;;
	esac
	case "$path" in
		"$root"/*) rel="${path#"$root"/}" ;;
		*) exit 0 ;;
	esac
	case "$rel" in
		.claude/worktrees/*/*)
			rel="${rel#.claude/worktrees/*/}"
			checkout="${path%"/$rel"}"
			;;
	esac
fi

# True if the glob $1 matches the subject.
matches() {
	local glob="$1" pattern
	case "$glob" in
		tool:*) [ "$spawn" -eq 1 ] && [ "${glob#tool:}" = "$tool" ]; return ;;
	esac
	[ "$spawn" -eq 1 ] && return 1
	# "**/" may stand for no folder at all, so it goes; what is left of "**" is a `case` "*".
	pattern="${glob//\*\*\//}"
	pattern="${pattern//\*\*/*}"
	# shellcheck disable=SC2254  # the pattern is meant to be one
	case "$glob" in
		*/*)
			case "$rel" in
				$pattern) return 0 ;;
			esac
			;;
		*)
			case "/$rel" in
				*/$pattern) return 0 ;;
			esac
			;;
	esac
	return 1
}

# The skills that govern the subject, in the table's order, each once.
wanted=" "
for row in "${rows[@]}"; do
	globs="${row% => *}"
	row_skills="${row#* => }"
	hit=0
	for glob in $globs; do
		if matches "$glob"; then
			hit=1
			break
		fi
	done
	[ "$hit" -eq 0 ] && continue
	for skill in $row_skills; do
		if [ "$skill" = "orchestrating" ] && [ "$spawn" -eq 0 ] && [ -n "$agent" ]; then
			continue
		fi
		case "$wanted" in
			*" $skill "*) ;;
			*) wanted="$wanted$skill " ;;
		esac
	done
done

# Of those, the ones this session has not been named yet, and whether any was named by a refusal
# less than $BATCH_SECONDS ago. Only a time from zero up to the window counts: a marker stamped
# in the future is old, and is emptied.
now=$(date +%s)
fresh=""
recent=0
pending=""
for skill in $wanted; do
	[ -f "$skills/$skill/SKILL.md" ] || continue
	if [ -f "$state/$skill" ]; then
		refused_at=$(cat "$state/$skill" 2>/dev/null)
		case "$refused_at" in
			''|*[!0-9]*) ;;
			*)
				since=$((now - 10#$refused_at))
				if [ "$since" -lt 0 ]; then
					: 2>/dev/null > "$state/$skill"
				elif [ "$since" -lt "$BATCH_SECONDS" ]; then
					recent=1
				else
					pending="$pending$skill "
				fi
				;;
		esac
		continue
	fi
	fresh="$fresh$skill "
done

# The Codex adapter gets the text of the fresh skills as context, as it always has.
if rules_caller_wants_text "$session"; then
	[ -z "$fresh" ] && exit 0
	out=""
	for skill in $fresh; do
		: > "$state/$skill"
		out+=$'\n\n===== project rule: '"$skill"$' =====\n'
		out+=$(cat "$skills/$skill/SKILL.md")
	done
	printf '%s' "$out" | jq -Rs --arg p "${path:-a sub-agent spawn}" '{
	  hookSpecificOutput: {
	    hookEventName: "PreToolUse",
	    additionalContext: ("These project rules govern \($p) and are binding for it. They are injected automatically, once per area per session.\n" + .)
	  },
	  suppressOutput: true
	}'
	exit 0
fi

# The transcript of the session or sub-agent making the call.
transcript="$tpath"
if [ -n "$agent" ] && [ -n "$tpath" ]; then
	case "$tpath" in
		*/subagents/agent-*.jsonl) ;;
		*) transcript="${tpath%.jsonl}/subagents/agent-$agent.jsonl" ;;
	esac
fi

# Prints the lines of transcript $1 that hold one of the strings after it. perl's index() takes
# about a fifth of what BSD grep with two patterns does on a large transcript.
transcript_lines() {
	local file="$1" string
	local -a patterns=()
	shift
	if command -v perl >/dev/null 2>&1; then
		perl -e 'open(my $lines, "<", shift) or exit; while (my $line = <$lines>) { for (@ARGV) { if (index($line, $_) >= 0) { print $line; last } } }' \
			"$file" "$@" 2>/dev/null
	else
		for string in "$@"; do
			patterns+=(-e "$string")
		done
		grep -a -F "${patterns[@]}" "$file" 2>/dev/null
	fi
}

# What is said of the brief's work items, added to every answer below.
items=()
items_text=""

# Refuses the edit, with stdin as the reason.
deny() {
	jq -Rs --arg items "$items_text" '{
	  hookSpecificOutput: {
	    hookEventName: "PreToolUse",
	    permissionDecision: "deny",
	    permissionDecisionReason: (. + $items | sub("^\n+"; ""))
	  },
	  suppressOutput: true
	}'
}

# Lets the edit through with stdin as context, or refuses it where a work item is unread or not found.
say() {
	if [ -n "$items_unread$items_missing$items_lost" ]; then
		deny
		return
	fi
	note_own_edit "$checkout" "$state" "$path" "$input" ${items[@]+"${items[@]}"}
	jq -Rs --arg items "$items_text" '{
	  hookSpecificOutput: { hookEventName: "PreToolUse", additionalContext: (. + $items | sub("^\n+"; "")) },
	  suppressOutput: true
	}'
}

# Ends the hook with nothing to say of the skills.
finish() {
	if [ -n "$items_text" ]; then
		printf '' | say
	else
		note_own_edit "$checkout" "$state" "$path" "$input" ${items[@]+"${items[@]}"}
	fi
	exit 0
}

items_unread=""
items_missing=""
items_lost=""
items_note=""
if [ "$spawn" -eq 0 ]; then
	brief=$(brief_of "$checkout")
	if [ -n "$brief" ] && [ -f "$brief" ]; then
		items_said=""
		while IFS=$'\t' read -r kind item; do
			items_said=1
			case "$kind" in
				item) items+=("$item") ;;
				lost) items_lost+="- $item"$'\n' ;;
			esac
		done < <(brief_items "$brief" "$checkout")
		if [ -z "$items_said" ] && model_source "$rel" "$path" "$input"; then
			printf 'Refused. %s is a model'"'"'s source, and the brief of this branch, %s, has no line that names the work items of its models: "Items: docs/todo/<entry>/<item>.md, ...", or "Items: none, <reason>" where it works on no model. A model'"'"'s item holds what the player has said of it, and is read whole before work on it starts or goes on. The line is the orchestrating session'"'"'s to write: stop, and report that it is missing. The edit is refused until it is there.\n' \
				"$rel" "$brief" | deny
			exit 0
		fi
		read_items "$checkout" "$state" "$transcript" ${items[@]+"${items[@]}"}
		if [ -n "$items_lost" ]; then
			items_text+=$'\n\n'"The hook cannot read all of what the \`Items:\` line of this branch's brief, $brief, says. Its form is"$'\n\n    Items: docs/todo/<entry>/<item>.md, docs/todo/<entry>/<other>.md\n\n'"or \"Items: none, <reason>\" where the brief works on no model and no line of it names an item. What it could not read:"$'\n\n'"$items_lost"
		fi
		if [ -n "$items_missing" ]; then
			items_text+=$'\n\n'"The brief of this branch, $brief, names work items that are no files under $checkout:"$'\n\n'"$items_missing"
		fi
		if [ -n "$items_lost$items_missing" ]; then
			items_text+=$'\n'"Correct the line in the brief yourself, so that it names the file or files that hold now what the player said of the model (its item, or the record that took it over), and read each. That line is the one part of a brief that is yours to change. Where you cannot tell which file is meant, stop and report it. Every edit in this checkout is refused until then."
		fi
		if [ -n "$items_unread" ]; then
			items_text+=$'\n\n'"The brief of this branch names the work items below, each with what the player has said of its model, and the transcript at $transcript does not show them read whole as they stand now. Read each one, under $checkout where its path is not absolute: with the Read tool, whole or in parts that cover all of it, or by a plain cat of the file with no pipe, redirection or option. Then make this edit again; it is refused until then, and an item that changes, or that was read before your context was compacted, is asked for again."$'\n\n'"$items_unread"
		fi
		[ -n "$items_note" ] && items_text+=$'\n\n'"$items_note"
	fi
fi

how="Read each one whole (the Skill tool by its name, or Read on its path under $root), unless you have read it whole in this context"

index=""
for skill in $fresh; do
	index+="$(rules_index_entry "$skills" "$skill")"$'\n'
done

if [ "$spawn" -eq 1 ]; then
	[ -z "$fresh" ] && exit 0
	for skill in $fresh; do
		: > "$state/$skill"
	done
	printf 'Spawning a sub-agent is governed by the project skill below. Its text is not put into context for you. %s, before the next spawn, and check this brief against it.\n\n%s' \
		"$how" "$index" | jq -Rs '{
	  hookSpecificOutput: { hookEventName: "PreToolUse", additionalContext: . },
	  suppressOutput: true
	}'
	exit 0
fi

if [ -n "$fresh" ]; then
	# A refusal is only given where it can be remembered. Where the marker cannot be written (no
	# writable state directory), refusing would refuse every edit for good, so the index goes
	# beside the edit as context and the edit is let through.
	stamped=1
	for skill in $fresh; do
		printf '%s\n' "$now" 2>/dev/null > "$state/$skill" || stamped=0
	done
	if [ "$stamped" -eq 0 ]; then
		printf '%s is governed by the project skills below, and their text is not put into context for you. %s, before the next edit there.\n\n%s' \
			"$rel" "$how" "$index" | say
		exit 0
	fi
	printf 'Refused once, so that the rules are read before the edit. %s is governed by the project skills below, and their text is not put into context for you. %s. Then make this edit again: it passes once the session transcript shows a tool call that reads each skill named here. (One made within %s seconds of this refusal is refused as a call of the same message.)\n\n%s' \
		"$rel" "$how" "$BATCH_SECONDS" "$index" | deny
	exit 0
fi

if [ "$recent" -eq 1 ]; then
	# True of both edits that can land here: one of the same message as the refused edit, which
	# nothing was read for, and one made again at once by a session that had read already.
	printf 'Refused, because a refusal naming the skills that govern %s was given less than %s seconds ago: this edit was sent in the same message as the one refused then, or it was made again within %s seconds of the refusal. If you have not read the skills that refusal names, read each one whole first; if you have read the skills named, make it again.\n' \
		"$rel" "$BATCH_SECONDS" "$BATCH_SECONDS" | deny
	exit 0
fi

# The retry: every skill whose refusal is past its window and not yet passed. Where the payload
# carries no transcript there is nothing to look in, and the edit passes.
[ -n "$pending" ] && [ -n "$tpath" ] || finish

# Prints the skills a tool call in transcript $1 reads, each once, on one line: a Skill call's
# name (a plugin prefix cut), a Read's file when it has neither offset nor limit, and every
# .claude/skills/<name>/SKILL.md in the input of any other tool call but those that write a text
# or send one (a brief naming a skill's path does not read it).
skills_read() {
	transcript_lines "$1" '/SKILL.md' '"skill"' | jq -rR '
		def named: scan("\\.claude/skills/([A-Za-z0-9_-]+)/SKILL\\.md") | .[0];
		fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use") |
		if .name == "Skill" then (.input.skill // empty | tostring | sub("^.*:"; ""))
		elif .name == "Read" then
			(select(.input.limit == null and .input.offset == null) | (.input.file_path // empty | tostring | named))
		elif (.name | IN("Write", "Edit", "MultiEdit", "NotebookEdit", "Agent", "Task", "SendMessage")) then empty
		else (.input | tostring | named) end' 2>/dev/null \
		| sort -u | tr '\n' ' '
}

if [ ! -r "$transcript" ]; then
	for skill in $pending; do
		printf 'ok\n' 2>/dev/null > "$state/$skill"
	done
	printf '%s is governed by the project skills %s. The hook could not read the transcript at %s, so it did not check that they were read. Read each one whole (the Skill tool by its name, or Read on its path under %s), unless you have read it whole in this context.\n' \
		"$rel" "${pending% }" "$transcript" "$root" | say
	exit 0
fi

has_read=" $(skills_read "$transcript") "
unseen=""
forgiven=""
for skill in $pending; do
	case "$has_read" in
		*" $skill "*) printf 'ok\n' 2>/dev/null > "$state/$skill" ;;
		*)
			# Refused for this once already: the skill may have reached the session another way.
			if [ -s "$state/$skill.misses" ]; then
				forgiven="$forgiven$skill "
				printf 'ok\n' 2>/dev/null > "$state/$skill"
			else
				unseen="$unseen$skill "
			fi
			;;
	esac
done

if [ -n "$unseen" ]; then
	index=""
	for skill in $unseen; do
		printf '1\n' 2>/dev/null > "$state/$skill.misses"
		printf '%s\n' "$now" 2>/dev/null > "$state/$skill"
		index+="$(rules_index_entry "$skills" "$skill")"$'\n'
	done
	passed=""
	if [ -n "$forgiven" ]; then
		passed=" Let through unread, at the third attempt after one refusal each: ${forgiven% }."
	fi
	printf 'Refused again. %s is governed by the project skills below, and the transcript at %s shows no tool call that reads them: the hook looks for a Read of a skill'"'"'s whole file (no offset or limit), the Skill tool naming it, or another tool call, a shell command or a script, that names its file (.claude/skills/<name>/SKILL.md). %s. Then make this edit again: it passes once each shows a read. A skill that reached you another way, and so shows none, is let through at the third attempt.%s (One made within %s seconds of this refusal is refused as a call of the same message.)\n\n%s' \
		"$rel" "$transcript" "$how" "$passed" "$BATCH_SECONDS" "$index" | deny
	exit 0
fi

if [ -n "$forgiven" ]; then
	printf '%s is governed by the project skills %s, which the transcript at %s shows no tool call reading. The edit passes at the third attempt, so that a skill that reached the session another way costs two refusals at most. Read each one whole (the Skill tool by its name, or Read on its path under %s), unless you have read it whole in this context.\n' \
		"$rel" "${forgiven% }" "$transcript" "$root" | say
	exit 0
fi

finish
