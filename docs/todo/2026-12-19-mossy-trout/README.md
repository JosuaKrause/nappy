priority: later

# mossy-trout — The cover filter of a video doubles its time with each cover · filed 2026-12-19

The filer's own finding, made importing the player's photos and clips of December 18 (rosy-walrus, #2400 and #2401): a clip with many covers cannot be made with `tools/reference.py`, so a clip that needs many (a street musician filmed among people, each face covered one after another) is cut short or left out. No note of the player's asks for this; it is filed `later`, a band the player did not name, as the filer's proposal.

**Context.** The measure, on a synthetic 8-second clip with short timed covers laid one after another: 14 covers took 1.5 seconds, 18 about 6 to 12 seconds, 20 about 25 to 50 seconds, and a run of about 70 covers never ended. A rerun of 6 to 18 covers (0.6 s, 0.8 s, 1.0 s, 1.6 s, 4.0 s, 14.0 s) shows the same doubling from about 14 on.

**Where.** `cover_filters()` in `tools/reference.py` builds the ffmpeg filter graph. For each cover it splits the frame so far in two, cuts the rectangle out of one branch, flattens it (`scale` down to a few blocks, then back up with `flags=neighbor`) and overlays it on the other branch, and the overlay's output is the next cover's input. The graph is therefore a chain of N splits one inside the next, and what doubles the time is that chain: with no crop and no scaling in the branches 18 covers still took about 6 seconds, with them about 16. Neither `enable=`, `eval=frame` nor the filter threads change it. Splitting the source once into N+1 branches, each cover cut from the source and overlaid on the running result, took 1.6 seconds for 18 covers in the same test, which gives the same pictures wherever the covers do not overlap.
