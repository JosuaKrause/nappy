#!/usr/bin/env python3
"""`tools/game.sh serve` and `tools/game.sh shot`: the new game played in a browser, and photographed.

Both build the page where what it is made of has changed, and serve a copy of their own of it, so that a
second start never takes the files away under a first. The old game's flags are turned into the words
of the page's address, which `game/crates/the-game/src/words.rs` reads back as flags.

**The list of flags is the rows'** (the `DEV_FLAG_TABLE` and `DEV_FLAG_VALUES` of
`game/crates/rows/src/dev_flags.rs`, read live). Which of them the new page does nothing with yet is
`NOT_YET`, here: whoever has the root act on one takes its name out.

`--help` is answered under the machine's own `python3` too, which `tools/game.sh` asks where uv is missing:
what it reaches stays 3.9's.
"""

from __future__ import annotations

import fcntl
import hashlib
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from collections.abc import Iterator
from contextlib import contextmanager
from dataclasses import dataclass, field
from pathlib import Path
from types import FrameType

ROOT = Path(__file__).resolve().parent.parent
DEV_FLAGS = "game/crates/rows/src/dev_flags.rs"
PAGE_SCRIPTS = "game/crates/the-game/page"
# Asked for first, so that the address, and with it the run the browser keeps for it, is the same from one start to
# the next. Where it is taken the system gives another.
PORT = 8737
DEFAULT_SECONDS = 1.5
NODE_FOR_A_PICTURE = 22

# Flags of the table that the new page takes and then does nothing with: a run started with one would not be the run
# that was asked for. `--walk` is `shot`'s own, which walks her by the page's keys.
NOT_YET = (
    "--spawn",
    "--follow",
    "--route",
    "--overview",
    "--zoom",
    "--ground-mode",
    "--ending",
    "--reloaded",
    "--polygon-shadows",
    "--screenshot",
    "--after",
    "--walk",
    "--smooth-walk",
    "--flee",
    "--press",
    "--tap",
    "--web",
    "--quit-when-still",
    "--zoom-out",
    "--caption",
    "--title-card",
    "--recipe",
    "--recipe-mode",
    "--recipe-validate",
    "--recipe-manifest",
    "--recipe-draft",
)
# Values of `--skip` the new game does not leave out yet.
SKIPS_NOT_YET = ("shadows", "motion")
# The names the old page's address has for a flag, where they are not the flag's own.
ADDRESS_NAMES = {
    "daylength": "--day-length",
    "escapebag": "--escape-bag",
    "buildingflashgap": "--building-flash-gap",
    "groundmode": "--ground-mode",
    "framerecord": "--frame-record",
    "polygonshadows": "--polygon-shadows",
    "steprate": "--step-rate",
    "escape": "--start-escape",
    "nofocuspause": "--no-focus-pause",
    "nosave": "--no-save",
}
# Words the new page reads that are no flag: a place she is put down at, and the seconds of its start.
PAGE_WORDS = ("at", "tile", "starttimes")

# `--walk`'s four words and the letters of its scripts, as the page's keys.
WAYS = {"north": "ArrowUp", "south": "ArrowDown", "east": "ArrowRight", "west": "ArrowLeft"}
LETTERS = {"n": "north", "s": "south", "e": "east", "w": "west"}
BEARINGS = {
    0: "ArrowUp",
    45: "ArrowUp+ArrowRight",
    90: "ArrowRight",
    135: "ArrowDown+ArrowRight",
    180: "ArrowDown",
    225: "ArrowDown+ArrowLeft",
    270: "ArrowLeft",
    315: "ArrowUp+ArrowLeft",
}
STEP = re.compile(r"(\d+(?:\.\d*)?|\.\d+)(?:@(\d+)@|([nsewNSEWp]))")

# What `tools/game.sh page` hands the compiler and `tools/page-files.py` reads, besides the files.
BUILD_WORDS = ("NAPPY_BUILD", "NAPPY_COMMIT", "NAPPY_CHANNEL")

CHROMES = ("google-chrome", "chromium", "chromium-browser", "chrome")
MAC_CHROMES = (
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Chromium.app/Contents/MacOS/Chromium",
)


class Refused(Exception):
    """What was asked is not understood, or cannot be done: said with the usage, before any work."""


class Failed(Exception):
    """The work was begun and did not come through."""


@dataclass
class Asked:
    """One command line, understood."""

    command: str
    words: list[str] = field(default_factory=list)
    walk: str | None = None
    build: bool = True
    opens: bool = False
    png: bool = False
    browser: str | None = None
    out: Path | None = None
    seconds: float = DEFAULT_SECONDS


def doc_comment(root: Path) -> str:
    """The rows' doc comments as one line, which is how the table of flags reads however it is wrapped."""
    lines = (root / DEV_FLAGS).read_text().splitlines()
    return " ".join(line.strip()[3:].strip() for line in lines if line.strip().startswith("///"))


def between(text: str, marker: str) -> str:
    found = re.search(rf"\b{marker} (--.*?) END_{marker}\b", text)
    if not found:
        raise Failed(f"no {marker} in {DEV_FLAGS}: the list of flags is read from it")
    return found.group(1)


def known_flags(root: Path = ROOT) -> dict[str, str]:
    """Every flag of the game with its arity code: the count of words it takes, `?`, `w?` or `*` behind it."""
    words = between(doc_comment(root), "DEV_FLAG_TABLE").split()
    return dict(zip(words[::2], words[1::2]))


def value_forms(root: Path = ROOT) -> dict[str, tuple[str, str]]:
    """For each setting, the form a value of it has and what it is, in words."""
    forms = {}
    for setting in between(doc_comment(root), "DEV_FLAG_VALUES").split(" --"):
        flag, form, note = setting.removeprefix("--").split(" ", 2)
        forms[f"--{flag}"] = (form, note)
    return forms


def words_taken(arity: str) -> int:
    """How many words a flag of this arity always takes."""
    return int(arity.rstrip("w?*") or 0)


def has_the_form(value: str, form: str) -> bool:
    """As many numbers, parted by the same `x` or `,`, each within its own range, whole where both ends are."""
    parted = "x" if "x" in form else ","
    ranges, numbers = form.split(parted), value.split(parted)
    if len(ranges) != len(numbers):
        return False
    for bounds, number in zip(ranges, numbers):
        least, most = bounds.split("..")
        written = r"[0-9]*\.?[0-9]+" if "." in least + most else r"[0-9]+"
        if not re.fullmatch(written, number) or not float(least) <= float(number) <= float(most):
            return False
    return True


def check_values(flag: str, values: list[str], forms: dict[str, tuple[str, str]]) -> None:
    for value in values:
        if not value or any(sign in value for sign in "&#=?% \t\n"):
            raise Refused(f"{flag}: {value!r} cannot stand in a page's address")
    if flag == "--skip" and any(word in SKIPS_NOT_YET for value in values for word in value.split(",")):
        raise Refused(f"--skip: the new game does not leave out {' or '.join(SKIPS_NOT_YET)} yet")
    if flag not in forms:
        return
    form, note = forms[flag]
    # A number that is taken only if it is there has its form after a slash.
    first, _, after = form.partition("/")
    for at, value in enumerate(values):
        if not has_the_form(value, after if at and after else first):
            raise Refused(f"{flag} {' '.join(values)} is refused. It takes {note}")


def refusal_of(flag: str, command: str) -> str:
    own = {
        "--walk": "serve is played by hand; shot walks her",
        "--screenshot": "shot takes the picture's path as its first word",
        "--after": "shot takes the seconds as its second word",
    }
    why = own.get(flag, "the new game does not do this yet, so the run would not be the one asked for")
    return f"{flag}: {why}"


def word_of_the_address(word: str, command: str, flags: dict[str, str], forms: dict[str, tuple[str, str]]) -> str:
    """One `name=value` (or a bare switch) as it was given, after it is known to mean something."""
    name, is_valued, value = word.partition("=")
    if name in PAGE_WORDS:
        if not value:
            raise Refused(f"{name} needs a value: {name}=...")
        return word
    flag = ADDRESS_NAMES.get(name, f"--{name}")
    if flag not in flags:
        raise Refused(f"not understood: {word}")
    if flag in NOT_YET:
        raise Refused(refusal_of(flag, command))
    if not is_valued:
        # A switch stands bare under its own name; under the old address's name for it the root hears its value alone.
        if flags[flag] not in ("0", "0w?") or flag != f"--{name}":
            raise Refused(f"{name} needs a value: {name}=...")
        return word
    if name == "escape" and value != "1":
        raise Refused(f"{word}: escape=1 starts in the escape, and where in it is start-escape=WORD")
    # A list, and a value whose own form has commas, is one value; else a comma parts two.
    is_one = name in ("layers", "skip") or "," in forms.get(flag, ("", ""))[0]
    check_values(flag, [value] if is_one else value.split(","), forms)
    return word


def read_flags(asked: Asked, rest: list[str], root: Path = ROOT) -> None:
    """Reads the old game's flags and the words of the address into `asked`."""
    flags, forms = known_flags(root), value_forms(root)
    at = 0
    while at < len(rest):
        token = rest[at]
        at += 1
        if not token.startswith("-"):
            for word in token.removeprefix("?").split("&"):
                if word:
                    asked.words.append(word_of_the_address(word, asked.command, flags, forms))
            continue
        if token == "--walk" and asked.command == "shot":
            if at >= len(rest) or rest[at].startswith("--"):
                raise Refused("--walk is missing its value")
            asked.walk = rest[at]
            at += 1
            continue
        if token not in flags:
            raise Refused(f"unknown flag: {token}")
        if token in NOT_YET:
            raise Refused(refusal_of(token, asked.command))
        needed = words_taken(flags[token])
        values = rest[at : at + needed]
        if len(values) < needed or any(value.startswith("--") for value in values):
            raise Refused(f"{token} is missing its value")
        at += needed
        is_a_word = "w?" in flags[token]
        if at < len(rest) and "?" in flags[token]:
            # A word that may follow is the next one unless it is a flag, or a word of the address; else a number.
            if is_a_word:
                is_its_own = not rest[at].startswith("-") and "=" not in rest[at]
            else:
                is_its_own = re.fullmatch(r"-?\d+(\.\d+)?", rest[at]) is not None
            if is_its_own:
                values = [*values, rest[at]]
                at += 1
        check_values(token, values, forms)
        name = token.removeprefix("--")
        # Where its word may be left out, the bare name says so: `=1` would be read as that word.
        asked.words.append(f"{name}={','.join(values)}" if values else name if is_a_word else f"{name}=1")


def read_command(argv: list[str], root: Path = ROOT) -> Asked:
    """The whole command line, or `Refused`."""
    if not argv or argv[0] not in ("serve", "shot"):
        raise Refused("the first word is serve or shot")
    asked = Asked(argv[0])
    rest: list[str] = []
    words = iter(argv[1:])
    for token in words:
        if token == "--no-build":
            asked.build = False
        elif token == "--open" and asked.command == "serve":
            asked.opens = True
        elif token == "--png" and asked.command == "shot":
            asked.png = True
        elif token == "--browser" and asked.command == "shot":
            asked.browser = next(words, "")
            if not asked.browser or asked.browser.startswith("-"):
                raise Refused("--browser is missing its value")
        else:
            rest.append(token)
    if asked.command == "shot":
        if not rest or rest[0].startswith("-"):
            raise Refused("shot needs the picture's path first")
        asked.out = Path(rest.pop(0))
        ending = ".png" if asked.png else ".webp"
        if asked.out.suffix != ending:
            raise Refused(f"the picture's name ends {ending}{'' if asked.png else ' (--png keeps a PNG)'}: {asked.out}")
        if rest and re.fullmatch(r"\d+(\.\d+)?|\.\d+", rest[0]):
            asked.seconds = float(rest.pop(0))
    # The end-of-options mark of the old commands, at the front of the flags alone.
    if rest[:1] == ["--"]:
        rest = rest[1:]
    read_flags(asked, rest, root)
    if asked.walk is not None:
        walk_legs(asked.walk, asked.seconds)
    return asked


def steps_of(walk: str, seconds: float) -> list[tuple[str, float]]:
    """`--walk`'s value as keys, each with its seconds: a word holds its way for the whole time."""
    if walk in WAYS:
        return [(WAYS[walk], seconds)]
    steps, at = [], 0
    while at < len(walk):
        found = STEP.match(walk, at)
        if not found or float(found[1]) <= 0:
            raise Refused(f"--walk {walk}: not north, south, east, west or a script like 2s3e, 1.5p or 3@45@")
        length, bearing, letter = found.groups()
        if bearing is not None:
            if int(bearing) % 360 not in BEARINGS:
                raise Refused(f"--walk {walk}: the page's keys walk eight ways, and {bearing} is none of them")
            keys = BEARINGS[int(bearing) % 360]
        elif letter == "p":
            keys = "Stand"
        else:
            keys = WAYS[LETTERS[letter.lower()]] + ("+ShiftLeft" if letter.isupper() else "")
        steps.append((keys, float(length)))
        at = found.end()
    return steps


def walk_legs(walk: str | None, seconds: float) -> list[tuple[str, int]]:
    """The keys held one after another, each with its milliseconds, `seconds` long in all: a script is cut where
    the time ends, and she stands once it is over."""
    total = round(seconds * 1000)
    legs: list[tuple[str, int]] = []
    gone, past = 0, 0.0
    for keys, length in steps_of(walk, seconds) if walk is not None else []:
        past += length
        until = min(round(past * 1000), total)
        if until > gone:
            legs.append((keys, until - gone))
            gone = until
    if total > gone:
        legs.append(("Stand", total - gone))
    return legs


def query_of(asked: Asked) -> str:
    """The words behind `?`. A picture is of her walk unless the title is asked for, as the old game's was."""
    words = list(asked.words)
    names = {word.partition("=")[0] for word in words}
    if asked.command == "shot" and not names & {"title", "no-title"}:
        words.append("no-title=1")
    return "&".join(words)


def usage(command: str, root: Path = ROOT) -> str:
    takes = []
    for flag, arity in known_flags(root).items():
        if flag not in NOT_YET:
            may = " [word]" if "w?" in arity else " [number]" if "?" in arity else ""
            takes.append(flag + " <value>" * words_taken(arity) + may)
    listed = "\n".join(f"  {one}" for one in takes)
    both = f"""
The flags are the old game's and become words of the page's address; the words themselves are taken too
("day=6&seed=4711", at=700,1000, tile=97,107, starttimes=1). Taken:
{listed}
--start-escape takes where to begin: city, lobby, basement, stairwell:left, stairwell:right or floor:1.
A flag of the old game that the new one does not act on yet is refused."""
    served = f"""usage: tools/game.sh serve [--help|-h] [--no-build] [--open] [flags or words of the address...]

Builds the new game's page where what it is made of has changed, serves it to this machine alone and prints
the address, until Ctrl-C. A run is kept at the plain address alone: any word makes it a day tried out.

  --no-build  serves the page as it was last built
  --open      opens the address in the browser

  tools/game.sh serve --open
  tools/game.sh serve --day 6 --seed 4711 --invincible
{both}"""
    shot_of = f"""usage: RESOLUTION=WxH tools/game.sh shot [--help|-h] [--png] [--no-build] [--browser PATH]
                          OUT.webp [seconds] [flags or words of the address...]

Plays the new game in a headless Chrome and keeps one still, `seconds` of the game after she can walk (default
{DEFAULT_SECONDS}), as a WebP of quality 90; with --png as a PNG, for where pixels are compared.
Needs a Chrome and Node {NODE_FOR_A_PICTURE} or later. RESOLUTION defaults to 1280x720.

  --png           keeps a PNG, at a name ending .png
  --no-build      plays the page as it was last built
  --browser PATH  the Chrome; else NAPPY_CHROME, else google-chrome or chromium, else the Mac's applications
  --walk SCRIPT   north, south, east or west for the whole time, or timed steps: 2s3e, 1.5p (stands), 2S (runs),
                  3@45@ (a bearing, in eighths of a turn)

  tools/game.sh shot door.webp 4 --seed 4242 --walk 2s3e
  RESOLUTION=720x1280 tools/game.sh shot phone.webp 4 --touch --walk south
{both}"""
    return {"serve": served, "shot": shot_of}.get(command, f"{served}\n\n{shot_of}")


def node(least: int | None = None) -> str:
    found = shutil.which("node")
    if not found:
        raise Failed("node is not on the PATH, and it serves the page (on a Mac: brew install node)")
    if least is not None:
        said = subprocess.run([found, "--version"], capture_output=True, text=True, check=False).stdout.strip()
        version = re.match(r"v(\d+)", said)
        if not version or int(version[1]) < least:
            raise Failed(f"a picture needs Node {least} or later, and {found} says {said or 'nothing'}")
    return found


def chrome(given: str | None) -> str:
    named = given or os.environ.get("NAPPY_CHROME")
    if named:
        found = shutil.which(named)
        if not found:
            raise Failed(f"no browser to run at {named}")
        return found
    import lib_platform

    mac: tuple[str, ...] = MAC_CHROMES if lib_platform.platform_name() == "darwin" else ()
    for candidate in (*CHROMES, *mac):
        found = shutil.which(candidate)
        if found:
            return found
    raise Failed(
        "no Chrome on this machine (on a Mac: brew install --cask google-chrome); or name one with --browser PATH "
        "or NAPPY_CHROME"
    )


def fingerprint(root: Path) -> str:
    """What the page is made of: the words the build is handed (`BUILD_WORDS`), and, as `tools/ci_classify.py`
    lists them for CI, each file's name, size and time."""
    import ci_classify

    digest = hashlib.sha256()
    for word in BUILD_WORDS:
        # A word that is not set and one that is empty build two pages.
        digest.update(f"{word}={os.environ.get(word)!r}\n".encode())
    for part in sorted({*ci_classify.PAGE_INPUTS, *ci_classify.PAGE_PARTS}):
        top = root / part
        paths = [top] if top.is_file() else []
        for folder, folders, files in os.walk(top):
            folders[:] = sorted(name for name in folders if name not in ("target", "__pycache__"))
            paths += [Path(folder) / name for name in sorted(files) if not name.endswith(".md")]
        for path in paths:
            status = path.stat()
            digest.update(f"{path.relative_to(root)}\0{status.st_size}\0{status.st_mtime_ns}\n".encode())
    return digest.hexdigest()


def build_if_stale(root: Path) -> None:
    page = root / "game" / "target" / "page" / "game"
    stamp = page.parent / "game.stamp"
    index = page / "index.html"
    made_of = fingerprint(root)
    if index.is_file() and stamp.is_file() and stamp.read_text() == f"{made_of} {index.stat().st_mtime_ns}":
        return
    print("building the page (tools/game.sh page)", file=sys.stderr, flush=True)
    stamp.unlink(missing_ok=True)
    # What it lists of the built files is for whoever runs it by hand.
    build = ["bash", str(root / "tools" / "game.sh"), "page"]
    if subprocess.run(build, stdout=subprocess.DEVNULL, check=False).returncode:
        raise Failed("the page was not built")
    stamp.write_text(f"{made_of} {index.stat().st_mtime_ns}")


@contextmanager
def built_page(build: bool, root: Path = ROOT) -> Iterator[Path]:
    """A copy of the built page, for this run alone. One at a time builds and copies; the kernel's lock goes with
    whoever holds it, however they end."""
    target = root / "game" / "target"
    target.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="nappy-page-") as work:
        copy = Path(work) / "page"
        with (target / "page.lock").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            if build:
                build_if_stale(root)
            page = target / "page" / "game"
            if not (page / "index.html").is_file():
                raise Failed("no page has been built (leave --no-build out)")
            shutil.copytree(page, copy)
        yield copy


def open_in_the_browser(address: str) -> None:
    import lib_platform

    opener = "open" if lib_platform.platform_name() == "darwin" else "xdg-open"
    try:
        subprocess.Popen([opener, address], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        print(f"no `{opener}` here to open it with: open the address yourself", file=sys.stderr)


def serve(asked: Asked, root: Path = ROOT) -> None:
    program = node()
    with built_page(asked.build, root) as page:
        script = root / PAGE_SCRIPTS / "serve.mjs"
        command = [program, str(script), str(page), "--port", str(PORT), "--until-stdin-closes"]
        # It ends when the pipe to it closes, so it never outlives this command.
        server = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        try:
            assert server.stdout is not None
            origin = server.stdout.readline().strip()
            if not origin:
                raise Failed("the server did not start")
            query = query_of(asked)
            address = f"{origin}/{'?' if query else ''}{query}"
            print(f"The new game is at {address}\nCtrl-C stops it.", flush=True)
            if asked.opens:
                open_in_the_browser(address)
            status = server.wait()
            # Ctrl-C reaches the server too, which may end first: this command's own stop comes within the second.
            time.sleep(1)
            raise Failed(f"the server ended by itself (status {status})")
        finally:
            server.kill()
            server.wait()


def shot(asked: Asked, root: Path = ROOT) -> None:
    assert asked.out is not None
    out = asked.out.resolve()
    if not out.parent.is_dir():
        raise Failed(f"no folder to write the picture into: {out.parent}")
    size = os.environ.get("RESOLUTION") or "1280x720"
    if not re.fullmatch(r"[1-9]\d*x[1-9]\d*", size):
        raise Failed(f"RESOLUTION is WIDTHxHEIGHT in px: {size}")
    program, browser = node(NODE_FOR_A_PICTURE), chrome(asked.browser)
    with built_page(asked.build, root) as page:
        raw = page.parent / "shot.png"
        command = [program, str(root / PAGE_SCRIPTS / "look.mjs"), "--browser", browser, "--page", str(page)]
        command += ["--size", size, "--query", query_of(asked), "--game-time", "--bare", "--picture", str(raw)]
        if any(word.partition("=")[0] == "touch" for word in asked.words):
            command.append("--touch")
        legs = walk_legs(asked.walk, asked.seconds)
        if legs:
            command += ["--walk", ",".join(f"{keys}:{ms}" for keys, ms in legs)]
        out.unlink(missing_ok=True)
        # A session of its own, so that the browser is ended with the script that started it.
        look = subprocess.Popen(
            command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, start_new_session=True
        )
        try:
            said, _ = look.communicate(timeout=600 + 10 * asked.seconds)
        except subprocess.TimeoutExpired as why:
            raise Failed("the browser did not finish in time") from why
        finally:
            if look.poll() is None:
                os.killpg(look.pid, signal.SIGKILL)
                look.wait()
        if look.returncode or not raw.is_file():
            raise Failed(f"no picture was taken:\n{said}")
        if asked.png:
            shutil.copyfile(raw, out)
            print(f"wrote {out}")
            # What writes a WebP below names them itself.
            print("The rules for a frame kept as evidence: .claude/skills/session-captures/SKILL.md", file=sys.stderr)
        else:
            convert = [sys.executable, str(root / "tools" / "evidence_picture.py"), str(raw), str(out)]
            if subprocess.run(convert, check=False).returncode:
                raise Failed("the picture could not be written")


ENDINGS = (signal.SIGTERM, signal.SIGHUP, signal.SIGINT)


def stop(_signal: int, _frame: FrameType | None) -> None:
    # A second signal, as a launcher that passes on its own sends, must not cut the tidying up short.
    for number in ENDINGS:
        signal.signal(number, signal.SIG_IGN)
    raise KeyboardInterrupt


def main(argv: list[str]) -> int:
    command = argv[0] if argv else ""
    if "--help" in argv or "-h" in argv:
        print(usage(command))
        return 0
    try:
        asked = read_command(argv)
    except Refused as why:
        print(f"tools/game.sh: {why}\n\n{usage(command)}", file=sys.stderr)
        return 2
    # Ended from outside, it still takes its copy of the page and what it started with it.
    for number in ENDINGS:
        signal.signal(number, stop)
    try:
        (serve if asked.command == "serve" else shot)(asked)
    except Failed as why:
        print(f"tools/game.sh: {why}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 0 if asked.command == "serve" else 130
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
