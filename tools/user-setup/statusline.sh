#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
printf '%s' "$INPUT" > "${TMPDIR:-/tmp}/statusline_input.json"

# folder
CWD_RAW=$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)
[ -z "$CWD_RAW" ] && CWD_RAW="$PWD"
CWD=$(basename "$CWD_RAW")

# git branch
WORKTREE_BRANCH=$(printf '%s' "$INPUT" | jq -r '.worktree.branch // empty' 2>/dev/null)
if [ -n "$WORKTREE_BRANCH" ]; then
    BRANCH="$WORKTREE_BRANCH"
else
    BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "no-git")
fi
[ "${#BRANCH}" -gt 30 ] && BRANCH="${BRANCH:0:27}..."

# model
MODEL=$(printf '%s' "$INPUT" | jq -r '(if (.model | type) == "object" then .model.display_name // .model.id else .model end) // "unknown" | ltrimstr("claude-") | ltrimstr("Claude ")')
EFFORT=$(printf '%s' "$INPUT" | jq -r 'if .effort | type == "object" then .effort.level // "" else .effort // "" end')
if [ -n "$EFFORT" ]; then
    MODEL_STR="${MODEL} (${EFFORT})"
else
    MODEL_STR="${MODEL}"
fi

# context percentage
CTX_RAW=$(printf '%s' "$INPUT" | jq -r '.context_window.used_percentage // 0')
CTX=$(printf '%s' "$CTX_RAW" | awk '{printf "%d", int($1 + 0.5)}')
CTX=$(( CTX < 0 ? 0 : CTX > 100 ? 100 : CTX ))

# quota percentage
QUOTA_RAW=$(printf '%s' "$INPUT" | jq -r '.quota_usage.percentage // .quota.used_percentage // .usage.quota_percentage // empty' 2>/dev/null)
if [ -n "$QUOTA_RAW" ]; then
    QUOTA=$(printf '%s' "$QUOTA_RAW" | awk '{printf "%d", int($1 + 0.5)}')
    QUOTA=$(( QUOTA < 0 ? 0 : QUOTA > 100 ? QUOTA : QUOTA ))
    QUOTA_STR=" quota ${QUOTA}%"
else
    QUOTA_STR=""
fi

# raw token count: used tokens in whole thousands (the percentage gives the share)
TOK_USED=$(printf '%s' "$INPUT" | jq -r '.context_window.total_input_tokens // empty' 2>/dev/null)
if [ -n "$TOK_USED" ]; then
    TOK_STR=$(awk -v u="$TOK_USED" 'BEGIN{printf " %.0fk", u/1000}')
else
    TOK_STR=""
fi

RESET="\033[0m"; BOLD="\033[1m"; DIM="\033[2m"
GREEN="\033[32m"; YELLOW="\033[33m"; RED="\033[31m"

pct_color() {
    local p=$1
    if   (( p < 50 )); then printf '%s' "$GREEN"
    elif (( p < 80 )); then printf '%s' "$YELLOW"
    else                    printf '%s' "$RED"
    fi
}

BAR_WIDTH=15
filled=$(( CTX * BAR_WIDTH / 100 ))
empty=$(( BAR_WIDTH - filled ))
bar=""
for (( i=0; i<filled; i++ )); do bar+="█"; done
for (( i=0; i<empty;  i++ )); do bar+="░"; done

CC=$(pct_color "$CTX")

printf " ${DIM}📁${RESET} ${CWD}  ${DIM}⎇${RESET} ${BRANCH}  ${DIM}◈${RESET} ${BOLD}${MODEL_STR}${RESET}  ${DIM}ctx${RESET} ${CC}[${bar}]${RESET} ${CC}${CTX}%%${RESET}${DIM}${TOK_STR}${RESET}${QUOTA_STR}\n"
