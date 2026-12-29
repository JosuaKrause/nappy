---
name: python-tooling
description: Run, check or add repository Python tooling with uv and the project-local virtual environment — Python 3.14, ruff, mypy, and the one gate that runs them. Load this BEFORE touching tools/*.py, pyproject.toml or uv.lock.
---

# Python tooling

- **Run a script as `uv run python tools/<script>.py`**: no activated environment, no bare `pip`.
- **Run `tools/pycheck.sh` before committing a change to `tools/*.py`, `pyproject.toml` or `uv.lock`**; a hit is a stop.
- **`tools/codex-hooks.py`, `tools/lib_machine_setup.py` and the eleven checks `tools/lint.sh` runs (`tools/check_citations.py`, `tools/check_overrides.py`, `tools/check_closure_writers.py`, `tools/check_lattice_readers.py`, `tools/check_tile_arithmetic.py`, `tools/check_ground_lengths.py`, `tools/check_test_paths.py`, `tools/check_doc_paths.py`, `tools/check_queue_layout.py`, `tools/check_evidence_folders.py`, `tools/check_local_paths.py`) run on the host's own `python3`** and stay 3.9-compatible.
- **A dependency goes in with `uv add --group dev`**, with `pyproject.toml` and `uv.lock` in one commit; one nothing imports is removed.

Use `uv` and the repository's `pyproject.toml` for Python tooling dependencies. The lockfile is
the reproducible record; do not add a second dependency list such as `requirements.txt` unless a
consumer specifically requires that format.

**The interpreter is Python 3.14**, pinned by `.python-version` and `requires-python`. `uv` downloads
it on first use, so nothing about the host's own Python matters to the tooling.

## Run a script

Run repository Python scripts through the locked environment:

```sh
uv run python tools/<script>.py
```

`uv run` creates or updates `.venv` from `pyproject.toml` and `uv.lock` as needed. Do not activate
the environment manually or install packages with bare `pip`.

## Check it

`tools/pycheck.sh` is the gate for everything under `tools/*.py`, and CI runs it on pushes to
`main` and on a pull request whose tests are asked for. In order: `ruff check`, `ruff format --check`, `mypy` (strict), then
the `unittest` files listed in `pycheck.sh`; a new one is added there. `tools/pycheck.sh --fix`
lets ruff rewrite imports and formatting first.

**Run it before committing anything that touches `tools/*.py`, `pyproject.toml` or `uv.lock`.** A
hit is a stop, the same as `lint.sh`'s.

The configuration lives in `pyproject.toml` under `[tool.ruff]` and `[tool.mypy]`. `mypy` is strict
on purpose: a typed `tools/` is the only place in this repository where a wrong type is caught
before it runs, since GDScript's checks are the engine's and shell has none. Where a library's own
typing is the problem, say so beside the override rather than loosening the whole check.

## Thirteen scripts run on the host's own Python

`tools/codex-hooks.py`, `tools/lib_machine_setup.py`, `tools/check_citations.py`, `tools/check_overrides.py`,
`tools/check_closure_writers.py`, `tools/check_lattice_readers.py`, `tools/check_tile_arithmetic.py`, `tools/check_ground_lengths.py`, `tools/check_test_paths.py`, `tools/check_doc_paths.py`, `tools/check_queue_layout.py`, `tools/check_evidence_folders.py` and `tools/check_local_paths.py` are checked like everything else,
but none runs through `uv`: Codex runs the hook adapter with the host's own `python3` from
`.codex/hooks.json`, `tools/lint.sh` runs the citation, override, closure-writer, lattice-reader, tile-arithmetic, ground-length, test-path, doc-path, queue-layout
evidence-folder and local-path checks with it, since CI lints before it installs uv, and `tools/machine-setup.sh` runs
`tools/lib_machine_setup.py` (the settings merge) before it has installed uv or anything else. So all thirteen stay **3.9-compatible**, the version of the oldest host
`python3` they run on (macOS's own `/usr/bin/python3`). `X | None` is 3.10's, so it is `typing.Optional` instead, everywhere in a file
without `from __future__ import annotations` (`tools/codex-hooks.py`); only a file with that import
(`tools/lib_machine_setup.py`, `tools/check_citations.py`, `tools/check_overrides.py`, `tools/check_closure_writers.py`, `tools/check_lattice_readers.py`, `tools/check_tile_arithmetic.py`, `tools/check_ground_lengths.py`,
`tools/check_test_paths.py`, `tools/check_doc_paths.py`, `tools/check_queue_layout.py`, `tools/check_evidence_folders.py`, `tools/check_local_paths.py`) may write `X | None` in an annotation, which the import leaves
unevaluated, and never outside one. Builtin generics such as `dict[str, Any]` are 3.9's and fine
anywhere. And `pyproject.toml` pins ruff's per-file target for each so `UP` rules do not modernise
them past that. Nothing in the gate proves the compatibility; run each once under an older
interpreter when you change it (`/usr/bin/python3 tools/test_check_citations.py` for the citation
check):

```sh
echo '{"hook_event_name":"SessionStart","session_id":"x","cwd":"'"$PWD"'"}' | /usr/bin/python3 tools/codex-hooks.py
```

**A change to a hook does not update the Codex adapter while Codex support is frozen** (inbox #901 in freckled-moose).
The rule that a hook change checks `tools/codex-hooks.py`, `.codex/hooks.json` and
`tools/test_codex_hooks.py` and updates them in the same PR (brisk-heron 6) is lifted until Codex
works here again, so the adapter may lag; the pull request that brings Codex back brings them up to
date (`CLAUDE.md`, "Codex integration is frozen").

**`tools/game_run.py` answers `--help` under the host's `python3` too**, which `tools/game.sh` asks where
uv is missing, so what that path reaches stays 3.9-compatible; everything else of it runs through `uv`.

## Add a tooling dependency

Add development-only tooling with `uv add --group dev <package>`, then commit both
`pyproject.toml` and `uv.lock`. Keep the runtime dependency list empty unless the game itself begins
to import Python at runtime. **A dependency nothing imports is removed**, since the lockfile is the
list a fresh checkout installs and every unused package there is a download nobody asked for.

**PyYAML has a second user outside the repository.** `tools/test_ci_workflow.py` imports it, and Codex's external
`skill-creator/scripts/quick_validate.py` imports it when validating `.claude/skills/`. Keep it in
the development group so that validator runs through the locked Python 3.14 environment rather
than depending on whichever packages the host Python happens to have.

If an external tool needs a requirements-format export, generate it from the lockfile for that
consumer instead of making it the hand-maintained source of truth.
