#!/usr/bin/env python3
"""Lay out the Pages site a deploy publishes: the root's release at the root, the build of main under `rc/`,
the old game under `old/`.

    tools/assemble-site.py --release build/release --main build/main --old build/old \\
        --social-card art/social-card.png --out build/site
    tools/assemble-site.py --release build/release --social-card art/social-card.png --out build/site

GitHub Pages keeps nothing between deploys, so every deploy publishes the whole site in one artifact.
Each build is a folder with an `index.html` at its top that names its files by relative paths, so it
works unchanged wherever it is laid out. All three are what the recipe of their own commit leaves in
`build/web/` (`.github/actions/web-browser-check`, as that commit has it):

- the release `tools/root-release.txt` names, at the root;
- `main`, the release candidate, under `rc/`;
- the old game, from the tag `tools/old-game.txt` names, under `old/`.

(`.claude/skills/committing/references/releasing.md`; `tools/release-tags.py site` names the three.) All
of them share the site's one origin, and so the browser's storage. The old game is built as a candidate, so
it keeps the candidate's save (`save-rc.json`) and never writes over the run a release of the game in Godot
keeps at the root (`save.json`).

Small pages tie them together, written here rather than in a build, since the release at the root may
be older than any of them:

- **The root page forwards `?rc=1` to `rc/`**, its query kept, by a script put at the top of its
  `<head>` before the build's own scripts.
- **`rc/next/` forwards to `rc/`**, its query kept: links and bookmarks to it reach the same game.
- **With no build of main laid out, `rc/` holds a page that forwards to the root**, its query kept
  but for `rc`, so a link to the candidate plays the release (the title screen's version says
  which build it is) and the two forwards can never send a page back and forth.

The social card the root page's `og:image` names is copied beside it.

**A build of main that failed never holds the root back, and never takes a working `/rc/` down for
nothing.** The deploy hands in what its build of main came to (`--main-build`) and whether the push
moved the root (`--root-moved`, `tools/release-tags.py site`'s `root_moved=`). On a push that moved
the root, anything but a success lays the root's release out without it, `rc/` forwarding to the root,
and the notice printed says so (the deploy puts it in the job's summary). On any other push the root
is the one already live, so the assembly refuses, nothing new is published, and the live site,
its `/rc/` the last build of main that worked, stays as it was.

**The old game and a trial's pages hold nothing back**: the old game's build under `old/` (`--old`) and a
trial's under `rc/trial/` (`--trial`, `trials/rust-and-typescript/built`) are left out with a notice when
they are missing or cannot be laid out. The old game is laid out with no build of main too; the trial's
pages go only beside a build of main.
"""

from __future__ import annotations

import argparse
import re
import shutil
import sys
from pathlib import Path

MAIN_DIR = "rc"
TRIAL_DIR = "trial"
FORWARDED_DIR = "next"
OLD_DIR = "old"

# Put first in the root page's <head>: a page asked for ?rc=1 goes to the candidate at once.
ROOT_FORWARD = (
    "<script>if (new URLSearchParams(location.search).get('rc') === '1') "
    "{ location.replace('rc/' + location.search + location.hash) }</script>"
)

# rc/index.html when no build of main is laid out: back to the root, without the rc parameter that
# would send it straight here again.
EMPTY_CANDIDATE_PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Nappy</title>
<meta name="robots" content="noindex">
<script>var query = new URLSearchParams(location.search); query.delete('rc');
var rest = query.toString();
location.replace('../' + (rest ? '?' + rest : '') + location.hash)</script>
</head>
<body><p>The release candidate is not online right now. <a href="../">Play the release.</a></p></body>
</html>
"""

# rc/next/index.html: on to rc/, the query and the hash kept.
FORWARD_TO_CANDIDATE_PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Nappy</title>
<meta name="robots" content="noindex">
<script>location.replace('../' + location.search + location.hash)</script>
</head>
<body><p>The game is <a href="../">one address up</a>.</p></body>
</html>
"""

HEAD_RE = re.compile(r"<head(\s[^>]*)?>", re.IGNORECASE)

# What a GitHub Actions job's result can be (`needs.<job>.result`); only the first is a build.
BUILD_RESULTS = ("success", "failure", "cancelled", "skipped")


class AssembleError(RuntimeError):
    """A refusal that should print a message and exit non-zero rather than a traceback."""


def check_export(directory: Path, label: str) -> None:
    if not (directory / "index.html").is_file():
        raise AssembleError(f"the {label} build {directory} has no index.html")


def add_root_forward(page: Path) -> None:
    html = page.read_text(encoding="utf-8")
    heads = HEAD_RE.findall(html)
    if len(heads) != 1:
        raise AssembleError(f"expected exactly one <head> in {page}, found {len(heads)}")
    html = HEAD_RE.sub(lambda match: match.group(0) + ROOT_FORWARD, html, count=1)
    page.write_text(html, encoding="utf-8")


def main_to_lay_out(main: Path | None, build: str, root_moved: bool) -> tuple[Path | None, str | None]:
    """The build of main to lay out under `rc/` and a notice for the deploy's summary, given what
    the build of main came to and whether the push moved the root (the module's docstring says why)."""
    if main is None or build == "success":
        return main, None
    if not root_moved:
        raise AssembleError(
            f"the build of main came to '{build}' and the root did not move, so nothing new is published"
            " and the live site stays as it was"
        )
    return None, (
        f"The build of main came to '{build}', so the root's release is published without it: {MAIN_DIR}/"
        " forwards to the root until main builds."
    )


def assemble(release: Path, main: Path | None, social_card: Path, out: Path) -> None:
    check_export(release, "release")
    if main is not None:
        check_export(main, "main")
    if not social_card.is_file():
        raise AssembleError(f"no social card at {social_card}")
    if (release / MAIN_DIR).exists():
        raise AssembleError(f"the release's build already has a {MAIN_DIR}/ of its own")
    if main is not None and (main / FORWARDED_DIR).exists():
        raise AssembleError(f"the build of main already has a {FORWARDED_DIR}/ of its own")
    if out.exists() and any(out.iterdir()):
        raise AssembleError(f"{out} is not empty")

    shutil.copytree(release, out, dirs_exist_ok=True)
    add_root_forward(out / "index.html")
    shutil.copy2(social_card, out / "social-card.png")
    if main is not None:
        shutil.copytree(main, out / MAIN_DIR)
    else:
        (out / MAIN_DIR).mkdir()
        (out / MAIN_DIR / "index.html").write_text(EMPTY_CANDIDATE_PAGE, encoding="utf-8")
    (out / MAIN_DIR / FORWARDED_DIR).mkdir()
    (out / MAIN_DIR / FORWARDED_DIR / "index.html").write_text(FORWARD_TO_CANDIDATE_PAGE, encoding="utf-8")


def lay_out_beside(pages: Path, folder: str, called: str, out: Path) -> str | None:
    """Lays these pages under `folder` of the site, or says why not; nothing here stops the deploy."""
    target = out / folder
    if not (pages / "index.html").is_file():
        return f"{called} left out: {pages} has no index.html."
    if target.exists():
        return f"{called} left out: the site has a {folder}/ already."
    try:
        shutil.copytree(pages, target)
    except (OSError, shutil.Error) as error:
        shutil.rmtree(target, ignore_errors=True)
        return f"{called} left out: {error}"
    return None


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/assemble-site.py",
        description=(
            "Lays out the Pages site a deploy publishes: the root's release at the root with a forward"
            " of ?rc=1 to rc/; the build of main under rc/, or a page there that forwards to the root when"
            " no build of main is given or it did not build; a forward of rc/next/ to rc/; and the old"
            " game under old/."
        ),
        epilog=(
            "  tools/assemble-site.py --release build/release --main build/main --old build/old \\\n"
            "      --social-card art/social-card.png --out build/site\n"
            "  tools/assemble-site.py --release build/release --main build/main \\\n"
            "      --main-build failure --root-moved --social-card art/social-card.png --out build/site\n"
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("--release", required=True, type=Path, metavar="DIR", help="the root's release's build")
    parser.add_argument("--main", type=Path, metavar="DIR", help="the build of main, for rc/")
    parser.add_argument(
        "--old",
        type=Path,
        metavar="DIR",
        help=f"the old game's build, for {OLD_DIR}/; left out with a notice when it cannot be laid out",
    )
    parser.add_argument(
        "--social-card", required=True, type=Path, metavar="PNG", help="the image the root page's og:image names"
    )
    parser.add_argument("--out", required=True, type=Path, metavar="DIR", help="where the site goes (empty or new)")
    parser.add_argument(
        "--main-build",
        choices=BUILD_RESULTS,
        default="success",
        help="what the build of main came to (default: success); anything else lays out no build of main",
    )
    parser.add_argument(
        "--root-moved",
        action="store_true",
        help="this push changed the root's release; a failed build of main then publishes without it"
        " rather than refusing",
    )
    parser.add_argument(
        "--trial",
        type=Path,
        metavar="DIR",
        help=f"a trial's built pages, for {MAIN_DIR}/{TRIAL_DIR}/; left out with a notice when they cannot be laid out",
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    try:
        main_export, notice = main_to_lay_out(args.main, args.main_build, args.root_moved)
        assemble(args.release, main_export, args.social_card, args.out)
    except AssembleError as error:
        print(f"refusing: {error}", file=sys.stderr)
        return 1
    beside = (
        (args.old, OLD_DIR, "The old game is"),
        (args.trial if main_export else None, f"{MAIN_DIR}/{TRIAL_DIR}", "The trial's pages are"),
    )
    for pages, folder, called in beside:
        if pages is not None:
            left_out = lay_out_beside(pages, folder, called, args.out)
            if left_out:
                print(left_out)
    published = f"{main_export} under {MAIN_DIR}/" if main_export else f"no build of main ({MAIN_DIR}/ forwards)"
    print(f"assembled {args.out}: {args.release} at the root, {published}")
    if notice:
        print(notice)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
