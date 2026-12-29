#!/usr/bin/env bash
# The gate for the Python under tools/: lint, format, types, and the unittest files, in that
# order of cost. Everything runs through uv's locked environment (pyproject.toml, uv.lock,
# .python-version), so the answer is the same on a laptop and in CI.
#
#   tools/pycheck.sh          # everything
#   tools/pycheck.sh --fix    # let ruff rewrite what it can (imports, formatting) first
#
# One script the hook adapter is a partial exception to: tools/codex-hooks.py is checked here like
# everything else, but Codex runs it with the host's own `python3`, so it stays 3.9-compatible and
# pyproject.toml pins ruff's per-file target for it. Nothing here proves that compatibility; running
# the hook once under an older interpreter does.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 1

usage() {
    cat <<'EOF'
usage: tools/pycheck.sh [--help|-h] [--fix]

The gate for the Python under tools/: ruff check, ruff format --check, mypy (strict), then the
unittest files, in that order. --fix lets ruff rewrite imports and formatting first.

  tools/pycheck.sh
  tools/pycheck.sh --fix
EOF
}

case "${1:-}" in
    --help|-h) usage; exit 0 ;;
esac

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--fix" ) ]]; then
    echo "unrecognized argument(s): $*" >&2
    echo >&2
    usage >&2
    exit 2
fi

if ! command -v uv >/dev/null 2>&1; then
    echo "uv is not on PATH; see .claude/skills/python-tooling/SKILL.md" >&2
    exit 127
fi

if [[ "${1:-}" == "--fix" ]]; then
    uv run ruff check --fix tools
    uv run ruff format tools
fi

status=0
run() {
    echo "== $*"
    if ! "$@"; then
        status=1
    fi
}

run uv run ruff check tools
run uv run ruff format --check tools
run uv run mypy
run uv run python tools/test_codex_hooks.py
run uv run python tools/test_resume_guard.py
run uv run python tools/test_clip.py
run uv run python tools/test_evidence_picture.py
run uv run python tools/test_glance_sheet.py
run uv run python tools/test_picture_metadata.py
run uv run python tools/test_page_branch.py
run uv run python tools/test_reference.py
run uv run python tools/test_goatcounter.py
run uv run python tools/test_agent_identity.py
run uv run python tools/test_agent_stats.py
run uv run python tools/test_usage_report.py
run uv run python tools/test_agents_to_reassess.py
run uv run python tools/test_test_churn.py
run uv run python tools/test_mutation_run.py
run uv run python tools/test_compare_placement_rows.py
run uv run python tools/test_synthesize_sfx.py
run uv run python tools/test_guess_the_sound.py
run uv run python tools/test_ci_workflow.py
run uv run python tools/test_cli_help.py
run uv run python tools/test_bake_atlases.py
run uv run python tools/test_machine_quiet.py
run uv run python tools/test_lib_platform.py
run uv run python tools/test_lib_machine_setup.py
run uv run python tools/test_experiment_preflight.py
run uv run python tools/test_entity_frame_profile_analyze.py
run uv run python tools/test_prune_merged.py
run uv run python tools/test_sweep_agent_leftovers.py
run uv run python tools/test_disk_headroom.py
run uv run python tools/test_migrate_queue.py
run uv run python tools/test_convert_queue_edits.py
run uv run python tools/test_release_notes.py
run uv run python tools/test_release_tags.py
run uv run python tools/test_release_sh.py
run uv run python tools/test_rollup.py
run uv run python tools/test_assemble_site.py
run uv run python tools/test_inbox.py
run uv run python tools/test_reddit.py
run uv run python tools/test_check_citations.py
run uv run python tools/test_ci_checks.py
run uv run python tools/test_check_layers.py
run uv run python tools/test_check_overrides.py
run uv run python tools/test_check_closure_writers.py
run uv run python tools/test_check_lattice_readers.py
run uv run python tools/test_check_tile_arithmetic.py
run uv run python tools/test_check_ground_lengths.py
run uv run python tools/test_check_test_paths.py
run uv run python tools/test_check_doc_paths.py
run uv run python tools/test_check_queue_layout.py
run uv run python tools/test_check_evidence_folders.py
run uv run python tools/test_check_local_paths.py
run uv run python tools/test_check_test_only_members.py
run uv run python tools/test_merge_test_only_members.py
run uv run python tools/test_check_field_reads.py
run uv run python tools/test_art_defect_check.py
run uv run python tools/test_art_rulers.py
run uv run python tools/test_field_answers.py
run uv run python tools/test_field_to_method.py
run uv run python tools/test_dead_code.py
run uv run python tools/test_music_theory.py
run uv run python tools/test_swap_street_picks.py
run uv run python tools/test_render_models.py
run uv run python tools/test_suites_table.py
run uv run python tools/test_lib_game_crates.py
run uv run python tools/test_lib_game_members.py
run uv run python tools/test_game_contracts.py
run uv run python tools/test_lib_old_game_calls.py
run uv run python tools/test_page_files.py
run uv run python tools/test_game_run.py

if [[ $status -ne 0 ]]; then
    echo
    echo "FAILED: see above" >&2
    exit 1
fi

echo
echo "OK"
