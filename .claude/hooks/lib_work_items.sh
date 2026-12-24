#!/usr/bin/env bash
# Sourced by project-rules.sh: the work items a brief names, and whether an agent has read them.
#
# What the player has said of a model stands in the model's work item, and is read before work on it
# starts or goes on (inbox #2788). A brief, .claude/briefs/<branch>.md in the main checkout, names its
# items on a line
#
#   Items: docs/todo/<entry>/<item>.md, /absolute/path/of/a/local/file.md
#
# an absolute path, with no space in it, being for words that are not in an item yet. The brief is
# found from the edited file's checkout and its branch. Where there is none (CI, a fresh clone, the
# main checkout on main, a detached review checkout) nothing is said of items.
#
# An edit of any file in the brief's checkout is refused while an item is unread, however often it is
# made: a file can always be read, so there is no cap of attempts as there is for a skill. An item
# is let go unread only where it cannot be read or its reading cannot be seen, and the answer says so
# once: the file does not exist (a finished item is deleted by its branch), or the transcript cannot
# be read.
#
# What is a read. The transcript's tool calls on the item, compared with the file as it stands now:
#   - a Read, whole or in parts, by the lines it returned: every line of the file that is not blank
#     has to stand in one of them at its own place;
#   - a shell command with a plain `cat` of the file (alone, or in a row of commands joined by && or
#     ; or a new line) and no pipe, redirection, substitution or option anywhere, whose output
#     holds the whole file, which an output cut for its length does not.
# So an item that changed after it was read is asked for again, and what the item gained in the
# middle of the work reaches the agent. Where the transcript does not hold what a call returned, a
# whole call, or a part by its offset and limit, counts if it is not older than the file.
#
# An agent's own edit of an item does not ask again: what the edit will leave in the file is
# worked out here, before it is made, and counts as read. A change it makes through the shell is not
# told from anybody else's and is asked for.
#
# The hashes of the contents that count as read are kept beside the skills' markers, one file for each
# item, so a transcript is searched only while something is unread.
#
# A model's source edited under a brief with no `Items:` line is refused every time too, until the
# orchestrating session writes the line; `Items: none, <reason>` is the line of a brief that works on
# no model.

# Prints the path of the brief that the branch checked out in $1 would have, there or not: the
# main checkout's .claude/briefs/<branch with / as ->.md, where tools/agent-setup.sh writes it.
# Nothing where git has no answer.
brief_of() {
	local answer main
	answer=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir --abbrev-ref HEAD 2>/dev/null) || return
	main="${answer%%$'\n'*}"
	answer="${answer#*$'\n'}"
	printf '%s/.claude/briefs/%s.md' "${main%/.git}" "${answer//\//-}"
}

# $1 the brief. Prints the items its `Items:` lines name, one to a line, each once; "none" for
# `Items: none`; nothing where there is no such line. A word that ends in an item's path is that item,
# whatever stands in front of it, and a word that starts with "/" is a file of its own.
brief_items() {
	local line
	line=$(sed -n -E 's/^(\*\*)?Items:(\*\*)?[[:space:]]*//p' "$1" 2>/dev/null)
	case "$line" in
		none*) printf 'none\n'; return ;;
	esac
	printf '%s\n' "$line" | tr ' \t,`()[]*' '[\n*]' | sed -nE \
		-e 's#^.*(docs/todo/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+\.md)[.;]?$#\1#p' -e t \
		-e 's#^(/.*[^.;])[.;]?$#\1#p' | awk '!seen[$0]++'
}

# $1 the edited file's path in its checkout, $2 its absolute path, $3 the hook's payload. True if it
# is a model's source: anything under art/ or assets/atlases/, or a script under docs/evidence/ that
# imports Blender's `bpy`, which is where a model is built (its pictures under art/ are written by
# the render, which no hook sees). Documentation and tooling are none.
model_source() {
	local blender='(^|[[:space:];])(import|from)[[:space:]]+bpy'
	case "$1" in
		art/*|assets/atlases/*) return 0 ;;
		docs/evidence/*.py)
			grep -qE "$blender" "$2" 2>/dev/null && return 0
			printf '%s' "$3" | jq -r '.tool_input.content // empty' 2>/dev/null | grep -E "$blender" >/dev/null
			return
			;;
	esac
	return 1
}

# $1 the item's file  $2 its name in the brief  $3 what is said of its reading. Prints its line:
#   - docs/todo/2026-12-14-sunny-trout/the-crash.md (3 KB): The crash is in the game [not read]
# The words after the size are the item's first heading.
item_entry() {
	local bytes kb title
	bytes=$(wc -c < "$1" 2>/dev/null | tr -d ' ')
	kb=$(( (${bytes:-0} + 512) / 1024 ))
	[ "$kb" -lt 1 ] && kb=1
	title=$(sed -n 's/^#\{1,\}[[:space:]]*//p' "$1" 2>/dev/null | head -n 1)
	[ "${#title}" -gt 110 ] && title="${title:0:107}..."
	printf -- '- %s (%s KB)%s [%s]\n' "$2" "$kb" "${title:+: $title}" "$3"
}

# The jq both passes over a transcript share: the calls that may read the item $item.
# shellcheck disable=SC2016  # the $names are jq's
item_calls='
	def plain_cat:
		(test("[|<>`]|\\$\\(|(^|[^&])&([^&]|$)") | not) and
		any(splits("&&|;|\n") | select(test("^\\s*cat(\\s+[^-\\s]\\S*)+\\s*$")) | splits("\\s+")
			| gsub("^[\"\u0027]|[\"\u0027]$"; ""); endswith($item));
	def calls:
		select(.type == "assistant") | .timestamp as $at | .message.content[]? | select(.type == "tool_use")
		| select((.name == "Read" and (.input.file_path // "" | tostring | endswith($item)))
			or (.name == "Bash" and (.input.command // "" | tostring | plain_cat)))
		| {id, name, input, at: $at};'

# $1 the transcript  $2 the item's name in the brief  $3 its file. Prints how the transcript shows it
# read as the file stands now: "read", "read in part, or changed since" or "not read".
item_reading() {
	local ids id
	local -a wanted_ids=()
	ids=$(transcript_lines "$1" "$2" | jq -rR --arg item "$2" "$item_calls"' fromjson? | calls | .id' 2>/dev/null)
	for id in $ids; do
		wanted_ids+=("$id")
	done
	if [ "${#wanted_ids[@]}" -eq 0 ]; then
		printf 'not read'
		return
	fi
	transcript_lines "$1" "${wanted_ids[@]}" | jq -nrR --arg item "$2" --rawfile now "$3" \
		--argjson written "$(file_mtime "$3")" "$item_calls"'
		def ended: gsub("\r"; "") | sub("\n+$"; "");
		def seconds: tostring | sub("\\.[0-9]+Z$"; "Z") | (fromdateiso8601? // 0);
		def shown: if type == "string" then . elif type == "array" then map(.text? // "") | join("\n") else "" end;
		[inputs | fromjson?] as $lines
		| ($now | ended | split("\n")) as $file
		| ([$lines[] | select(.type == "user") | . as $line | .message.content[]? | select(.type? == "tool_result")
			| {key: .tool_use_id, value: {failed: (.is_error == true), text: (.content | shown | ended),
				read: (($line.toolUseResult | objects | .file?) // null)}}] | from_entries) as $results
		# Each call that did not fail, as the lines it returned and the place of the first of them.
		| [$lines[] | calls | . as $call | ($results[.id] // {failed: false, text: "", read: null}) as $result
			| select($result.failed | not)
			| [$result.text | split("\n")[] | capture("^ *(?<at>[0-9]+)\t(?<text>.*)$")?] as $numbered
			| if .name == "Bash" and $result.text != "" then
				{from: 0, lines: (if $result.text | contains($now | ended) then $file else [] end)}
			  elif .name == "Read" and ($result.read.content? | type) == "string" then
				{from: (($result.read.startLine // 1) - 1), lines: ($result.read.content | ended | split("\n"))}
			  elif .name == "Read" and ($numbered | length) > 0 then
				{from: (($numbered[0].at | tonumber) - 1), lines: ($numbered | map(.text))}
			  elif ($call.at | seconds) < $written then {from: 0, lines: []}
			  else ([((.input.offset | tonumber?) // 1) - 1, 0] | max) as $from
				| ((.input.limit | tonumber?) // ($file | length)) as $many
				| {from: $from, lines: $file[$from:$from + $many]}
			  end] as $parts
		| (reduce $parts[] as $part ({}; reduce range(0; $part.lines | length) as $i (.;
			if $file[$part.from + $i] == $part.lines[$i] then .[$part.from + $i | tostring] = true else . end))) as $seen
		| if ($parts | length) == 0 then "not read"
		  elif all(range(0; $file | length); $seen[tostring] or ($file[.] | test("^\\s*$"))) then "read"
		  else "read in part, or changed since" end' 2>/dev/null
}

# The time a file was last written, in seconds since the epoch: GNU stat, then BSD stat.
file_mtime() {
	stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || printf '0'
}

# The hash of the text on stdin, as `git hash-object` names it for a file.
text_hash() {
	git hash-object --no-filters --stdin 2>/dev/null
}

# $1 the item's file  $2 the hook's payload. Prints the hash of what the payload's own Edit, MultiEdit
# or Write will leave in it.
hash_after_edit() {
	local hash
	hash=$(printf '%s' "$2" | jq -j --rawfile now "$1" '
		def edited($edit):
			if ($edit.old_string // "") == "" then ($edit.new_string // "")
			elif $edit.replace_all == true then split($edit.old_string) | join($edit.new_string // "")
			else index($edit.old_string) as $at
				| if $at == null then . else split($edit.old_string)
					| .[0] + ($edit.new_string // "") + (.[1:] | join($edit.old_string)) end
			end;
		if .tool_name == "Write" then (.tool_input.content // "")
		else reduce ((.tool_input.edits // [.tool_input])[]) as $edit ($now; edited($edit)) end' 2>/dev/null | text_hash)
	printf '%s' "$hash"
}

# Reads the state of the brief's items into $items_unread (the lines of the unread ones, "" where
# there are none) and $items_note (what is let go, "" where there is nothing to say or it was said).
#   $1 the checkout  $2 the state directory  $3 the transcript ("" where the payload has none)
#   the rest: the items
read_items() {
	local where="$1" keep="$2" transcript="$3" item file hash mark reading
	items_unread=""
	items_note=""
	shift 3
	for item in "$@"; do
		file="$where/$item"
		case "$item" in
			/*) file="$item" ;;
		esac
		mark="$keep/${item//\//+}"
		if [ ! -f "$file" ]; then
			[ -f "$mark.gone" ] && continue
			: 2>/dev/null > "$mark.gone"
			items_note+="The work item $item, which the brief names, does not exist in this checkout, so nothing holds you to reading it. A finished item is deleted by its branch: git show origin/main:$item prints it as it stood."$'\n'
			continue
		fi
		hash=$(text_hash < "$file")
		[ -n "$hash" ] && grep -qxF -- "$hash" "$mark.read" 2>/dev/null && continue
		if [ ! -r "$transcript" ]; then
			[ -f "$mark.unchecked" ] && continue
			: 2>/dev/null > "$mark.unchecked"
			items_note+="The work item $item, which the brief names, could not be checked for a whole read: the hook cannot read this session's transcript${transcript:+ at $transcript}. Read it whole, with what the player said of its model, unless you have."$'\n'
			continue
		fi
		reading=$(item_reading "$transcript" "$item" "$file")
		if [ "$reading" = "read" ]; then
			printf '%s\n' "$hash" 2>/dev/null >> "$mark.read"
		else
			items_unread+="$(item_entry "$file" "$item" "${reading:-not read}")"$'\n'
		fi
	done
}

# Where the edit let through is of an item itself, notes what it will leave there as read.
#   $1 the checkout  $2 the state directory  $3 the edited file  $4 the payload  the rest: the items
note_own_edit() {
	local where="$1" keep="$2" edited="$3" payload="$4" item
	shift 4
	for item in "$@"; do
		if [ "$edited" = "$where/$item" ] || [ "$edited" = "$item" ]; then
			hash_after_edit "$edited" "$payload" 2>/dev/null >> "$keep/${item//\//+}.read"
			printf '\n' 2>/dev/null >> "$keep/${item//\//+}.read"
		fi
	done
}
