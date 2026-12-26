"""What the words about an evidence folder say of it: whose it is, and whether it can be made again.

`tools/evidence_deletion.py` judges files by their names and by what names them. This module reads the
sentences: the folder's own papers (its Markdown files) and the paragraphs of the records that name it.
A sentence with a word of `DOUBTS` is a passage, and a folder with a passage stays until somebody has
read all of them. What was read is a line of `tools/evidence-deletion-read.tsv`: the folder, the digest
of its passages, `goes` or `stays`, the patterns of the files that stay all the same, and what was
found. The digest makes a line hold only for the very passages read, so a README or a record that says
something new puts the folder back in doubt.
"""

from __future__ import annotations

import fnmatch
import hashlib
import re
from collections.abc import Iterable
from dataclasses import dataclass
from pathlib import Path

READ = Path(__file__).resolve().parent / "evidence-deletion-read.tsv"

# A thing the player made or handed over, in the words the papers use for it.
THEIRS = re.compile(
    r"the player(?:'s|\u2019s)? (?:own |phone |two |three |four |five )*(?:phone|run|walk|screenshot|photo|picture"
    r"|record|play|log|save|sent|took|gave|supplied|annotat|drew|drawing|sketch|attach|correct)\w*"
    r"|(?:sent|given|supplied|taken|recorded|drawn|attached|provided|annotated) by the player"
    r"|from the player|(?:player|user)[- ](?:supplied|provided)|supplied (?:photo|picture|reference|image)",
    re.I,
)

# The words that put a folder in doubt, by what they may mean.
DOUBTS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "made again",
        re.compile(
            r"\b(?:not|never|nor|[a-z]+n't)\s+(?:been |themselves )?(?:committed|checked in|kept|retained|stored|here"
            r"|in the repo\w*|on the branch|recorded|reproduc\w+)\b"
            r"|throwaway|\bscratch\b|temporar|\bdirty\b|uncommitted"
            r"|working tree|before (?:its|the) first commit|edited for|capture-only|outside the repo|byte-identical"
            r"|\b(?:records?|names?|says?|has|with|gives?) no\b[^.]{0,40}\b(?:commands?|commits?|scripts?|recipes?)\b"
            r"|cannot (?:be (?:made|re\w+)|re(?:produc|creat|gener)\w*)|\bby hand\b|hand-(?:made|edited|patched|placed)"
            r"|\blocal(?:ly)? (?:changed?|edit(?:ed)?|patch(?:ed)?)\b|\b(?:is|are|was|were) (?:gone|lost|deleted)\b",
            re.I,
        ),
    ),
    ("the player's", re.compile(THEIRS.pattern + r"|\bphones?\b|(?<!-)\bscreenshots\b", re.I)),
    (
        "a candidate",
        re.compile(
            r"turned (?:it |them |this |that )?down|\breject|\bcandidates?\b|\bmock-?ups?\b|\boptions?\b"
            r"|the player (?:chose|picked|preferred|approved|judge|decid|is asked)\w*"
            r"|(?:put|shown|sent|offered) (?:before |to )?the player|\bfor the player\b"
            r"|\bfor (?:his|her|their) (?:review|answer)\b"
            r"|\breview[- ](?:stills?|pictures?|sheets?|clips?|items?)\b"
            r"|\bfor review\b|\bsource review\b|\bdrafts?\b|\bproposals?\b|\bdelivered\b"
            r"|\bjudged? (?:it|them|this|these) (?:by|from)\b|\bjudges? .{0,60}\b(?:by|on|from)\b|\bquestion sheet\b",
            re.I,
        ),
    ),
    ("an image model's", re.compile(r"image[- ](?:model|generat\w+|tool)|imagegen|gpt-image|generated image", re.I)),
)

BLOCK = re.compile(r"\n\s*\n|\n(?=\s*(?:[-*]|\d+\.)\s|\s*\||#)")
SENTENCE = re.compile(r"(?<=[.!?:])\s+(?=[A-Z`\"“(*\[])")


@dataclass(frozen=True)
class Passage:
    where: str
    about: str
    text: str


@dataclass(frozen=True)
class Settled:
    digest: str
    goes: bool
    stays: tuple[str, ...]  # patterns on the path inside the folder
    found: str

    def keeps(self, inside: str) -> bool:
        return any(fnmatch.fnmatchcase(inside, pattern) for pattern in self.stays)


def sentences(text: str) -> list[str]:
    """The text cut at paragraphs, list items, table rows and full stops, each on one line."""
    found = []
    for block in BLOCK.split(text):
        found.extend(SENTENCE.split(re.sub(r"\s+", " ", block).strip()))
    return [sentence for sentence in found if sentence]


def passages(where: str, text: str) -> list[Passage]:
    """The sentences of a text that put a folder in doubt, each once, under the first doubt it raises."""
    found = []
    for sentence in dict.fromkeys(sentences(text)):
        for about, words in DOUBTS:
            if words.search(sentence):
                found.append(Passage(where, about, sentence))
                break
    return found


def called_theirs(text: str, names: Iterable[str]) -> set[str]:
    """The files among `names` (paths inside the folder), by path or by file name, that a paragraph, a list
    item or a table row names where it speaks of something of the player's: "`way.json`: where she is at each
    tick. Made from the player's phone frame record." It takes in too many rather than too few."""
    found = set()
    for block in BLOCK.split(text):
        if THEIRS.search(re.sub(r"\s+", " ", block)):
            words = set(re.findall(r"[A-Za-z0-9_][A-Za-z0-9_./-]*[A-Za-z0-9]", block))
            found |= {name for name in names if name in words or name.rsplit("/", 1)[-1] in words}
    return found


def digest(held: Iterable[Passage]) -> str:
    return hashlib.sha256("\n".join(sorted(p.text for p in held)).encode()).hexdigest()[:12]


def read_settled(path: Path = READ) -> dict[str, Settled]:
    settled = {}
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) != 5 or cells[2] not in ("goes", "stays"):
            raise ValueError(f"{path.name}:{number}: not a folder, a digest, goes or stays, patterns and words")
        folder, stamp, verdict, patterns, found = cells
        stays = () if patterns == "-" else tuple(patterns.split(","))
        settled[folder] = Settled(stamp, verdict == "goes", stays, found)
    return settled
