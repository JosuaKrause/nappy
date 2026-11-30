# calm-penguin — What the baked atlas pages still cost: the release template, the events page · 2026-11-30


**Built.** A measurement and no code change (`docs/evidence/calm-penguin-atlas-still-costs-2026-11-30/`): the desktop web
boots of the custom threadless release template beside the debug template's, and a probe of what trimming and
deduplicating the events page's members would save, with its decode timed.

**The release template.** The startup's ten atlas pages (the parent page of the run is one) are held in 38-54 ms
(median 50.5, six boots) on the custom threadless release template and in 52-59 ms (median 58, six boots) on the stock
debug template, in boots interleaved over three rounds, in a desktop Chrome with ANGLE over Metal. The machine was busy
(1-minute load 11-26 on 8 cores, 1.4-3.0 per core against the 0.25 limit), the two sets overlap, and the 7 ms between
their means is a direction, not a figure. A release build writes no run log, so only the console line is read and no page
is timed on its own. The day starts 1.7-2.2 s after launch on the release build, so the pages are about 2.5 % of its boot.
These readings do not compare with gentle-goose's (36-48 ms, nine pages, load 0.4-0.6 per core): the tree has gained a
`shadows` page and a different `buildings` page, and the load is several times higher.

**The events page is left as it is.** It is 810 x 1127 (3.48 MiB) of 476 members at 84.9 % fill, packed by MaxRects over
every candidate width, and the room that is left is inside the members: 22.8 % of their area is transparent margin and
24 members repeat another's pixels exactly. Repacked with the game's own packer, trimming every member to its opaque box
gives 800 x 999 (3.05 MiB), storing identical members once gives 902 x 988 (3.40 MiB) and both give 1134 x 661
(2.86 MiB), 12 to 18 % fewer pixels. The decode, which is the whole of the CPU read (texture creation from the decoded
image is 0.00 ms in a headless engine), falls from a median 14.1 ms to 13.6 ms in one run and from 13.0 to 12.4 ms in
another (40 interleaved decodes each): 3.5-4.6 % for 18 % fewer pixels, because a lossless decoder's time follows the
coded content and a transparent margin codes to almost nothing. That is about 0.5-0.6 ms natively and, scaled by the
web's two to four times, 1-3 ms of a 1.7-2.2 s boot, below the 38-54 ms spread of the boots themselves. A trim also needs
`AtlasTexture.margin` through `AtlasLibrary.region()` and every reader of a region's rectangle, and an
`AtlasTexture`'s `get_image()` ignores its margin (a 20 x 20 image with a 10 x 10 region and a 6 x 6 margin: size
16 x 16, image 10 x 10), so a reader of it would change without a test noticing. The cost is a change across the bake, the
region records and their readers for a small, consistent gain (the interleaved decodes separate the same way in both runs) that sits below the boot-to-boot spread; nothing is built. No member is clearly unused: the 20 whose basename occurs in no `src/**/*.gd` (`probe/unnamed_members.py`) are all `_b` animation frames built by suffix.

**What would move the read.** The decode is the cost and the page's pixels are not: a different storage of the page is the
lever (an uncompressed import trades the CPU read for a download of 3.5 MiB against 0.23 MiB of lossless WebP), and it was
not tried. It would trade the number a player on a slow connection feels for the one nobody does.

**Not measured, still open.** The CPU read against GPU completion. The run log's page time stops before the first draw
uploads the texture, and what can show the upload is a windowed run whose window is in view for the whole interval (a
frame trace, **verify**'s windowed-capture reference). An agent raises no window on the player's screen, so it was not
taken; it is filed as the entry brisk-egret, "The atlas pages' GPU upload, read with a window in view", to be arranged for a time the player is away from the screen or run by the player. The phone timing and the older laptop hitch stay dropped.

**Picks, open to overturn.** The release and debug boots were three interleaved rounds of two each, six boots a template,
enough for a spread and no more. The decision to leave the events page rests on a decode of a lossless WebP buffer in a
headless engine as the stand-in for the game's own load path (the same pixels, a decoder of the same family, 13-14 ms
where the run log reads 11.6-11.9 ms), so the ratios carry the claim and the milliseconds do not.

**Leaving the events page is the pick most open to overturn.** The bar is PLAYTEST-86: the player wants the work to make things faster, and a gain this small may not meet it. If the page should be reduced anyway, the starting point is `probe/trim_probe.gd`'s repack (trim, deduplicate, or both), with `AtlasTexture.margin` carried through `AtlasLibrary.region()` and the readers of a region's rectangle.
