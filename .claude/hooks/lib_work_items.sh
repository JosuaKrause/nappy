#!/usr/bin/env bash
# Sourced by project-rules.sh: the work items a brief names, and whether an agent has read them.
#
# What the player has said of a model stands in the model's work item, and is read before work on it
# starts or goes on (inbox #2788 in olive-lemur). A brief, .claude/briefs/<branch>.md in the main checkout, names its
# items on a line
#
#   Items: docs/todo/<entry>/<item>.md, /absolute/path/of/a/local/file.md
#
# an absolute path, with no space in it, being for words that are not in an item yet. brief_items says
# what other forms of the line are read. The brief is found from the edited file's checkout and its
# branch. Where there is none (CI, a fresh clone, the main checkout on main, a detached review
# checkout) nothing is said of items.
#
# An edit of any file in the brief's checkout is refused while an item is unread, however often it is
# made: a file can always be read, so there is no cap of attempts as there is for a skill. It is
# refused in the same way while the line names something that is no file here, or nothing at all that
# can be found: a file that was renamed or split has its words elsewhere, the refusal says where, and
# the agent corrects the path in the line and reads that file. An item is let go unread only where
# the transcript cannot be read, and the answer says so once.
#
# A read made before the agent's context was compacted counts no more, since the summary that
# replaced it holds the item in a few words at most: only what stands in the transcript after its last
# `compact_boundary` line is looked at, for a session and for a sub-agent alike. The skills keep
# their own rule for it (project-rules.sh).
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

# $1 the brief. Prints what each of its `Items:` lines says, one to a line. The line may be bold, a
# bullet, a heading or indented; what it says goes on in the lines below it that start with a path,
# in the line after a comma, and in a list right below it. "`Items:`" in a sentence about the line is
# its name and no such line, unless a file is named behind it.
items_lines() {
	awk '
		function bullet(line) { return line ~ /^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/ }
		function text(line) { sub(/^[ \t]*([-*+]|[0-9]+[.)])[ \t]+/, "", line); return line }
		function path(line) {
			line = text(line)
			sub(/^[ \t`*_(\[]+/, "", line)
			sub(/[ \t,;`)\]].*$/, "", line)
			return line ~ /\.md[.:]*$/ || line ~ /^\/./ || line ~ /docs\/todo/
		}
		function add(more) { said = said " " more; comma = more ~ /,[ \t`*_]*$/ }
		function end() { if (open) print said; open = 0 }
		/^[ \t>#*_`+-]*([0-9]+[.)][ \t]*)?[*_`]*[Ii][Tt][Ee][Mm][Ss]?[*_`]*:/ {
			end()
			sub(/^[^:]*:/, "")
			if (/^`/ && !/\.md/) next
			sub(/^[*_`]*/, "")
			said = ""
			add($0)
			open = 1
			listed = 0
			alone = $0 !~ /[^ \t]/
			next
		}
		!open { next }
		!/[^ \t]/ { if (!alone || listed) end(); next }
		bullet($0) && (alone || path($0)) { add(text($0)); listed = 1; next }
		!bullet($0) && (comma || path($0) || (listed && /^[ \t]/)) { add($0); listed = 1; next }
		{ end() }
		END { end() }' "$1" 2>/dev/null
}

# $1 the brief  $2 the checkout. Prints what its `Items:` lines come to, each line once, a kind and
# its words with a tab between them:
#   item  a file to read: a path from the checkout's root, or an absolute one. It need not exist.
#   lost  a word that should name an item and does not, or a line with no name in it, and why
#   none  `Items: none`, where no line names anything
# and nothing where there is no such line. Every line counts, so an amendment adds to what stands
# above it. A word that ends in an item's path is that item, whatever stands in front of it; a file's
# name alone, with or without its ending, is the one file under docs/todo/ with that name.
brief_items() {
	local queue line word item found count why named none=0 empty said=0
	queue=$(cd "$2" 2>/dev/null && find docs/todo -type f -name '*.md' 2>/dev/null)
	{ while IFS= read -r line; do
		named=0
		empty=0
		[[ "$line" =~ ^[[:space:]*_\`]*[Nn][Oo][Nn][Ee]([^[:alnum:]]|$) ]] && empty=1
		for word in $(printf '%s' "$line" | tr ' \t,;`()[]*"|' '[\n*]'); do
			while [[ "$word" == *[.:!?] ]]; do
				word="${word%?}"
			done
			item=""
			why=""
			case "$word" in
				*docs/todo/*.md)
					item="docs/todo/${word##*docs/todo/}"
					[[ "$item" =~ ^docs/todo/[A-Za-z0-9._-]+/[A-Za-z0-9._-]+\.md$ ]] || why="is not the path of an item"
					;;
				*docs/todo*) why="names no file" ;;
				/?*) item="$word" ;;
				*/*.md)
					item="$word"
					[ -f "$2/docs/todo/$word" ] && item="docs/todo/$word"
					[ "$empty" -eq 1 ] && [ "$item" = "$word" ] && continue
					;;
				*.md|*-*)
					found=$(printf '%s\n' "$queue" | awk -F/ -v name="${word%.md}.md" '$NF == name')
					count=$(printf '%s' "$found" | grep -c '')
					if [ "$count" -eq 1 ]; then
						item="$found"
					elif [[ "$word" != *.md ]] || [ "$empty" -eq 1 ]; then
						continue
					elif [ "$count" -eq 0 ]; then
						item="$word"
					else
						why="is the name of $count files under docs/todo/"
					fi
					;;
				*) continue ;;
			esac
			named=1
			if [ -n "$why" ]; then
				printf 'lost\t"%s" %s\n' "$word" "$why"
			else
				printf 'item\t%s\n' "$item"
			fi
		done
		if [ "$named" -eq 1 ]; then
			said=1
		elif [ "$empty" -eq 1 ]; then
			none=1
		else
			said=1
			line="${line#"${line%%[![:space:]]*}"}"
			printf 'lost\t"Items: %s" names no file\n' "${line:0:160}"
		fi
	done < <(items_lines "$1")
	[ "$none" -eq 1 ] && [ "$said" -eq 0 ] && printf 'none\n'; } | awk '!seen[$0]++'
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

# What the harness writes into a transcript where it compacted the context.
COMPACTED='"subtype":"compact_boundary"'

# $1 the transcript  $2 the state directory. Forgets every read that was noted, if the transcript
# has a compaction the last call did not see: the place up to which it was looked through is kept,
# so each call looks at what came since. A little of what was looked at is looked at again, for a
# line that was cut there.
forget_compacted() {
	local from size
	[ -r "$1" ] || return
	from=$(cat "$2/compacted-up-to" 2>/dev/null)
	size=$(wc -c < "$1" | tr -d ' ')
	case "$from" in
		''|*[!0-9]*) from=0 ;;
	esac
	[ "$from" -gt "$size" ] && from=0
	if [ -n "$(transcript_lines <(tail -c "+$((from + 1))" "$1") "$COMPACTED" | head -c 1)" ]; then
		find "$2" -name '*.read' -exec rm -f {} +
	fi
	size=$((size - ${#COMPACTED}))
	printf '%s\n' "$((size > 0 ? size : 0))" 2>/dev/null > "$2/compacted-up-to"
}

# $1 the transcript  $2 the item's name in the brief  $3 its file. Prints how the transcript shows it
# read, since the context was last compacted, as the file stands now: "read", "read in part, or
# changed since", "read only before the context was compacted" or "not read".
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
	transcript_lines "$1" "$COMPACTED" "${wanted_ids[@]}" | jq -nrR --arg item "$2" --rawfile now "$3" \
		--argjson written "$(file_mtime "$3")" "$item_calls"'
		def ended: gsub("\r"; "") | sub("\n+$"; "");
		def seconds: tostring | sub("\\.[0-9]+Z$"; "Z") | (fromdateiso8601? // 0);
		def shown: if type == "string" then . elif type == "array" then map(.text? // "") | join("\n") else "" end;
		[inputs | fromjson?] as $all
		| ([$all | to_entries[] | select(.value.type == "system" and .value.subtype == "compact_boundary") | .key + 1]
			| max // 0) as $compacted
		| $all[$compacted:] as $lines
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
		| if ($parts | length) == 0 then
			if any($all[:$compacted][]; [calls] != []) then "read only before the context was compacted" else "not read" end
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

# $1 the checkout  $2 an item that is no file there. Says where its words went, as far as git and the
# names in the queue tell: the files whose name is made of the words of its own for the most part, or
# has all of them (or, where there is none, those of its entry that share a word with it), those it
# was renamed to, and those that quote what it quoted when it was last there.
item_whereabouts() {
	local where="$1" item="$2" gone="" old="" found
	if [[ "$item" != /* ]]; then
		if git -C "$where" cat-file -e "HEAD:$item" 2>/dev/null; then
			gone=HEAD
		else
			gone=$(git -C "$where" log -1 --format=%H --diff-filter=D --no-renames HEAD -- "$item" 2>/dev/null)
			[ -n "$gone" ] && gone="$gone^"
		fi
		if [ -z "$gone" ] && git -C "$where" cat-file -e "origin/main:$item" 2>/dev/null; then
			printf 'it is on origin/main and not in this branch yet: merge main'
			return
		fi
	fi
	[ -n "$gone" ] && old=$(git -C "$where" show "$gone:$item" 2>/dev/null)
	found=$(cd "$where" 2>/dev/null && {
		find docs/todo -type f -name '*.md' 2>/dev/null | sort | awk -F/ -v item="$item" '
			function words(name, into, i, n, part, count) {
				for (i in into) delete into[i]
				sub(/\.md$/, "", name)
				n = split(name, part, "-")
				count = 0
				for (i = 1; i <= n; i++)
					if (part[i] !~ /^(the|a|an|and|of|in|at|on|its|with|to|for)$/) { into[part[i]] = 1; count++ }
				return count
			}
			BEGIN { depth = split(item, path, "/"); many = words(path[depth], want) }
			(size = words($NF, has)) {
				shared = 0
				for (word in has) if (word in want) shared++
				if (shared && (2 * shared > size || shared == many)) { print; found = 1 }
				else if (shared && $3 == path[3]) near = near $0 "\n"
			}
			END { if (!found) printf "%s", near }'
		[ "$gone" = HEAD ] || [ -z "$gone" ] || git diff -M --diff-filter=R --name-status "$gone" "${gone%^}" 2>/dev/null \
			| awk -F'\t' -v item="$item" '$2 == item { print $3 }'
		grep -roFf <(printf '%s\n' "$old" | grep -oE '"[^"]{12,}"') docs/todo docs/decisions 2>/dev/null \
			| sort -u | cut -d: -f1 | uniq -c | sort -rn | awk '{ print $2 }'
	} | awk '!seen[$0]++' | while IFS= read -r file; do [ -f "$file" ] && printf '%s\n' "$file"; done | head -n 10)
	if [ -n "$found" ]; then
		[ -z "$gone" ] && printf 'git knows no such file; '
		printf 'what it names may stand in %s' "$(printf '%s' "$found" | awk '{ printf "%s%s", (NR > 1 ? ", " : ""), $0 }')"
	elif [ -z "$gone" ]; then
		printf 'git knows no such file, and none here has a name like it'
	else
		printf 'no file here quotes what it quoted'
	fi
	[ -n "$gone" ] && printf '; git show %s:%s prints it as it last stood' "$(git -C "$where" rev-parse --short "$gone" 2>/dev/null)" "$item"
}

# Reads the state of the brief's items into $items_unread (the lines of the unread ones),
# $items_missing (the lines of those that are no file) and $items_note (what is let go, once), each
# "" where there is nothing.
#   $1 the checkout  $2 the state directory  $3 the transcript ("" where the payload has none)
#   the rest: the items
read_items() {
	local where="$1" keep="$2" transcript="$3" item file hash mark reading
	items_unread=""
	items_missing=""
	items_note=""
	shift 3
	[ "$#" -gt 0 ] && forget_compacted "$transcript" "$keep"
	for item in "$@"; do
		file="$where/$item"
		case "$item" in
			/*) file="$item" ;;
		esac
		mark="$keep/${item//\//+}"
		if [ ! -f "$file" ]; then
			items_missing+="- $item is no file here: $(item_whereabouts "$where" "$item")."$'\n'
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
