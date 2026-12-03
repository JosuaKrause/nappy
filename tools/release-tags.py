#!/usr/bin/env python3
"""Answer questions about this repository's version tags and what the site serves, through one grammar.

    tools/release-tags.py latest          # the newest release tag
    tools/release-tags.py next minor      # the release `tools/release.sh minor` cuts
    tools/release-tags.py root            # the release the site's root serves (tools/root-release.txt)
    tools/release-tags.py site            # what a deploy publishes, for $GITHUB_OUTPUT

A release is `vX.Y.Z`; `tools/lib_release_tags.py` holds the grammar, which also reads the
`vX.Y.Z-rc.N` candidate tags cut before `/rc/` served `main`, so none is taken for a release.
`tools/release.sh` reads `latest`, `next` and `root`, and `.github/workflows/deploy.yml` reads
`site`. Every answer is read from the local git repository and `tools/root-release.txt` alone.

**`site` prints four lines**: `release=` the release `tools/root-release.txt` names, for the root;
`release_commit=` the full hash of the commit its tag points at, which the deploy exports and keys
its cached export by; `main=` the name of the build of HEAD (or `--main COMMIT`) for `/rc/`,
`git describe`'s form against the newest release reachable from it, never a candidate; and
`root_moved=` `true` when that commit names another release than the commit the site was last published
from did (or that commit had no such file), which is when a failed build of main still publishes the
root alone. The commit compared against is `--since COMMIT`, which the deploy fills with the commit of
Pages' last successful deployment, since a push whose deploy failed, was skipped or was replaced by
a newer push's run published nothing, so a root it moved is still unpublished; with no `--since` it
is the first parent. **`root` and
`site` refuse rather than print an empty or unknown release**: a file that names no release, or a
release whose tag does not exist here, would have a deploy build the wrong tree for the root.

Run through the locked environment: `uv run python tools/release-tags.py <question>`.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_release_tags as tags

ROOT = Path(__file__).resolve().parent.parent


def root_release(cwd: Path) -> str:
    """The release the root serves, checked to be a release tag that exists in `cwd`."""
    path = cwd / tags.ROOT_RELEASE_FILE
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as error:
        raise tags.TagError(f"cannot read {tags.ROOT_RELEASE_FILE}: {error}") from error
    release = tags.read_root_release(text)
    tags.tag_commit(cwd, release)
    return release


def answer(args: argparse.Namespace, cwd: Path) -> str:
    """The text a question prints, newline-terminated, or "" for none."""
    if args.question == "latest":
        latest = tags.latest_release(tags.tag_names(cwd))
        return f"{tags.release_name(latest)}\n" if latest else ""
    if args.question == "next":
        return f"{tags.release_name(tags.next_release(tags.tag_names(cwd), args.part))}\n"
    if args.question == "root":
        return f"{root_release(cwd)}\n"
    release = root_release(cwd)
    commit = tags.tag_commit(cwd, release)
    main = tags.describe_past_release(cwd, args.main)
    moved = tags.root_release_at(cwd, args.since or f"{args.main}^1") != release
    return f"release={release}\nrelease_commit={commit}\nmain={main}\nroot_moved={'true' if moved else 'false'}\n"


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/release-tags.py",
        description=(
            "Answers questions about the version tags (a release is vX.Y.Z) and what the site"
            " serves: the release tools/root-release.txt names at the root, the build of main at"
            " /rc/. Read from the local git repository alone."
        ),
        epilog=(
            "  tools/release-tags.py latest\n"
            "  tools/release-tags.py next minor\n"
            "  tools/release-tags.py root\n"
            "  tools/release-tags.py site --main HEAD\n"
            "  tools/release-tags.py site --main HEAD --since <last published commit>\n"
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("-C", dest="repo", metavar="DIR", help="the git repository to read (default: this one)")
    questions = parser.add_subparsers(dest="question", required=True, metavar="QUESTION")
    questions.add_parser("latest", help="print the newest release tag, or nothing when there is none")
    nxt = questions.add_parser("next", help="print the next release tag")
    nxt.add_argument("part", choices=tags.PARTS, help="the part of the latest release to bump")
    questions.add_parser("root", help="print the release the site's root serves, from tools/root-release.txt")
    st = questions.add_parser(
        "site",
        help="print release=, release_commit=, main= and root_moved=: what a deploy serves at / and /rc/",
    )
    st.add_argument(
        "--main", default="HEAD", metavar="COMMIT", help="the commit of main the deploy builds for /rc/ (default: HEAD)"
    )
    st.add_argument(
        "--since",
        metavar="COMMIT",
        help=(
            "the commit the site was last published from, which root_moved= is read against"
            " (default: the first parent of --main)"
        ),
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    cwd = Path(args.repo) if args.repo else ROOT
    try:
        text = answer(args, cwd)
    except tags.TagError as error:
        print(f"refusing: {error}", file=sys.stderr)
        return 1
    sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
