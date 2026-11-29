#!/usr/bin/env bash
# Print the nappy- GoatCounter event counts as a per-day funnel, for a date range. This is the
# only way anything in this repository talks to GoatCounter's API -- never a hand-written curl or
# web request against it; a question this cannot yet answer gets a new flag here instead.
#
#   tools/goatcounter.sh                              # last 30 days, plain text
#   tools/goatcounter.sh --days 7
#   tools/goatcounter.sh --start 2026-09-01 --end 2026-09-15
#   tools/goatcounter.sh --json
#   tools/goatcounter.sh --encounters                 # influenced / seen per event type, by day
#   tools/goatcounter.sh --by-release                 # one window per release (with --encounters too)
#   tools/goatcounter.sh --report                     # where players struggle, on one page
#   tools/goatcounter.sh --report --by-release        # the per-day win rates and causes per release
#   tools/goatcounter.sh --report --markdown          # the report as Markdown, to save as a stats file
#   tools/goatcounter.sh --raw                        # every path and count, unfiltered
#   tools/goatcounter.sh --check                      # does the key read statistics, and what else
#
# Needs GOATCOUNTER_TOKEN (a read-only API key from the GoatCounter site's own Settings -> API
# page), either exported in the environment or in a .env file at the repository root
# (GOATCOUNTER_TOKEN=...) -- never pass it as a flag, which would land in shell history and process
# listings. See tools/goatcounter.py for the .env format and the API details, and
# --help for what a cloud session needs allowed to reach it.
#
# --help/-h and rejection of anything this does not recognise happen here, before uv is needed --
# see .claude/skills/cli-tools.
set -euo pipefail

usage() {
	cat <<'EOF'
usage: tools/goatcounter.sh [--help|-h] [--days N] [--start DATE] [--end DATE]
                             [--prefix PREFIX] [--site URL] [--json]
                             [--by-release] [--markdown]
                             [--raw | --encounters | --report | --check]

Prints the nappy- GoatCounter event counts as a per-day funnel for a date range, reading the API
key from GOATCOUNTER_TOKEN (never accepted as a flag). The key is a read-only one from the
GoatCounter site's own Settings, API page. It comes from the environment or, when that is not set, a
git-ignored .env file at the repository root; from a linked worktree the main checkout's .env is read
after the worktree's own. A cloud session also needs the host nappy.goatcounter.com allowed and the
token set as an environment secret. The site read is the game's own,
nappy.goatcounter.com, which counts the page visit (sent as nappy.josuakrause.com/, stored as /nappy.josuakrause.com) with sessions, so
its count is visitors, and every event without them, so an event's count is attempts: every time
it was sent. --site reads another; josuakrause.goatcounter.com holds only the visits and events
from before the page counted everything on the game's site. Default range is the last 30 days;
--days, --start and --end (YYYY-MM-DD or RFC3339) narrow it. --json prints the result as JSON
instead of plain text. --encounters prints, in place of the funnel, each event type's encounters
seen, how many of those influenced her, influenced / seen (blank when nothing was seen) and the
influences from encounters she never saw, overall and per day. --raw prints every path and its count for the range, unfiltered by
--prefix -- events and the page visit alike. --by-release groups the funnel, or with --encounters the encounters, into one window per release
the site's root served: each first-parent commit on main that changed the release
tools/root-release.txt names opens a window (its UTC day), and before that file existed each v* tag's
date did, each window running to the next one's day, and a day with several releases is one mixed window naming them all; the days before
the first release form a window of their own. It cannot combine with --raw or --check. --report prints
one page on where players struggle: the visitors, runs, controls, mode, endings, escape and checkpoints; a per-day
table of attempts, wins, win rate, losses (crying / hard fail / timeout); every cause of each day's losses, biggest first; and the cause totals.
It describes and flags nothing: the reading is written by hand each time, from the report as a whole, with no
focus carried over from the previous read. A day under 20 attempts is marked low-sample (a note on how far its
numbers can be trusted; nothing is left out). A read worth keeping is saved as docs/stats/<end date>-goatcounter.md
from --report --markdown with that reading under it, which is compared by hand against the previous file
in that folder. With --by-release it prints each release's per-day win rates
and causes; with --json the same data; --markdown (with --report, not --json) prints it as Markdown to save as a stats file. A 404 from the hits endpoint is retried like a 429, and says so on stderr.
--check proves the key works with
GET /api/v0/stats/total (needs only "Read statistics", the one permission every read-only key
has) and reports its permissions too if GET /api/v0/me allows it -- GET /api/v0/me is optional
extra information, and a 403/404 from it does not fail the check, since the statistics call
already proved the key works; never prints the key. GoatCounter's API is reached only through
this script; a question it cannot yet answer gets a new flag here rather than a one-off curl or
web request.

  tools/goatcounter.sh
  tools/goatcounter.sh --days 7
  tools/goatcounter.sh --start 2026-09-01 --end 2026-09-15
  tools/goatcounter.sh --json
  tools/goatcounter.sh --encounters
  tools/goatcounter.sh --by-release
  tools/goatcounter.sh --by-release --encounters
  tools/goatcounter.sh --report
  tools/goatcounter.sh --report --by-release
  tools/goatcounter.sh --report --markdown
  tools/goatcounter.sh --raw
  tools/goatcounter.sh --check
EOF
}

for arg in "$@"; do
	case "$arg" in
		--help|-h) usage; exit 0 ;;
	esac
done

for arg in "$@"; do
	case "$arg" in
		--days|--start|--end|--prefix|--site|--json|--raw|--encounters|--report|--markdown|--check|--by-release) ;;
		-*)
			echo "unknown option: $arg" >&2
			echo >&2
			usage >&2
			exit 1
			;;
	esac
done

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v uv >/dev/null 2>&1; then
	echo "uv not found -- see .claude/skills/python-tooling/SKILL.md" >&2
	exit 127
fi

cd "$PROJECT_DIR"
exec uv run --quiet python tools/goatcounter.py "$@"
