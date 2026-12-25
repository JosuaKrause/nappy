# brisk-gecko — New evidence is small, the page's pictures stay off main, and a check holds it · 2026-12-25

Entry: "The evidence gets small", item "New evidence is small, and the page's pictures stay off main". The entry stays open for its second item, the deletion of old evidence that can be made again.

## What the player said

Said when told how large the repository is and that most of it is evidence (inbox #2834 in bouncy-bunny):

- "let's also make evidence pictures smaller, and in better formats." Met: WebP by default from the tools that write evidence, a cap for each kind, and a check.
- "the evidence you create for 2231 could live in that branch so it doesn't go into main" Met as the place for them: `tools/page-branch.py` puts them on `art-brisk-toad-every-new-model`, and session-captures says so.
- "so I would be for deleting old evidence especially if it can easily be regenerated if needed (by going to the commit at the time and doing it or even from main)." · "for now it's okay if the history isn't rewritten since subagents only check out shallow anyway." Open: the entry's second item.

**Everything else here is a pick, open to the player's overturn**: the orchestrating session's (WebP, the sizes, the date 2026-12-27, that no picture carries more than shows it, the page's branch), or the builder's where it says so.

## What is built

- **The rules, stated once** in session-captures ("What a new picture or clip is", "The page of pictures' branch"); verify, illustrated-png, the agent contract, visual-attempts, writing-a-brief and worktrees-and-disk point to it. The picks stand under "Proposed, not asked for" there.
- **The check**, `tools/check_evidence_folders.py`, for folders dated 2026-12-27 or later (`FORMAT_RULE_DATE`, so that the pull requests open on 2026-12-25 land under the old rules): a picture or clip that is no WebP (PNG, GIF, APNG, JPEG, AVIF, BMP, TIFF, MP4, MOV, WEBM) fails unless the folder's README names it with its reason; a still is at most 300 KB and a clip at most 1 MB. It reads names and sizes, never a picture, and a pull request sizes the files it moved into a swept folder too, so that it fails there as `main` would.
- **The tools**: `tools/shot.sh`, `tools/scene-recipes.sh` and the ruled sheets of `tools/svg-preview.sh` write WebP of quality 90, with `--png` for where pixels are compared; `tools/clip.sh` writes an animated WebP with the recorded frame times, and `--mp4` a video to watch; `tools/evidence_picture.py` converts and crops any other picture, writing a moving one as a clip with all its frames and their times or refusing it. No old evidence is converted.
- **What a picture carries**: what the tools write holds its pixels, its times and a color profile only where the colors need it; `tools/lib_picture_metadata.py` reads a PNG, JPEG, GIF or WebP part by part, and the page tool refuses one that carries more, a picture or video it cannot read through, and a file that is neither a picture nor text. The repository is public.
- **The page's branch**, `tools/page-branch.py`: the files become objects, the branch's tree is read into a temporary index, one commit is made on its head and pushed without force, the commit and the push as the role given, under a lock in the clone's git folder, and made again on the new head when the branch has moved. It refuses to replace a file the branch holds with other content, except a README, `GENERATION.md` or manifest with `--replace`, and never creates the branch.

## The builder's choices, and why

- **A clip is told from a still by its name, `.clip.webp`.** The item asks for a cap for each kind and for a check that reads names and sizes; both kinds are `.webp`, and telling them apart from the bytes reads the picture and needs the blob, which a sparse, blobless checkout does not hold.
- **A reason is the word `because` in the paragraph, list item or table row that names the file.** "The README names it with its reason" cannot be judged, and a name alone would let every README that lists its files pass.
- **`tools/shot.sh out.png` without `--png` is refused**, before the game starts. Writing `out.webp` in its place would leave a caller looking for a file that is not there, and writing the PNG would make PNG the habit's default again.
- **Animated WebP is written by Pillow**, a dependency the tools already have, so a clip needs no ffmpeg.
- **The overlay of `tools/art-defect-check.py`, the pictures beside the sound auditions and the browser check's screenshots stay PNG**: they are read in scratch or build folders and are not evidence that gets committed.

- **The page tool refuses rather than rewrites** a picture that carries more than shows it: a rewritten picture is not the file its sender looked at, and `tools/evidence_picture.py` writes the clean one. Text is taken as it is, an SVG with it.
- **A clip whose near-identical frames the lossy writer folds into one is written lossless**, since every frame keeps its time; frames that are the same picture in a row are one frame shown as long as them all.

## Rejected

- **Lossless WebP for stills.** On a sample of recent evidence pictures quality 90 was smaller than lossless for most small stills and larger for one large sheet (56 KB against 41 KB); both are far under the cap, and the pick names quality 90.
- **Reading the WebP header to find an animation**: see the first choice above.
- **Converting the evidence already there**: each rewritten file is a new blob beside the old one in history.

## What this replaces

- **golden-owl-olive-bison** (no new evidence file over 1 MB as stored): its cap stands, and the kind caps stand beside it from 2026-12-27. Its premise that the evidence already in the repository is left as it is (inbox #2137 in azure-kestrel) is replaced by the player's newer words: old evidence that can be made again is deleted from `main`, without rewriting the history. Its rejection of shrinking the old files stands.
- **golden-owl-mossy-walrus** (an evidence README names its commit in full): the rule stands whole. Only the same premise about the old evidence, which it cites, is replaced.

## What the first run against the real branch should be

The tool has been run against throwaway repositories alone. The first real run puts one small file that nothing depends on yet, then reads the branch's head and the printed link before a builder is told to use it.
