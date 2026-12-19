# What the pass does to a file, and how it fails

Read this before changing `tools/reference.sh` or its Python, and when a run's output has to be
read: what happens to every file and why none of it has an opt-out, and what the script needs.

## The three things that happen to every file, and what a person adds

Each of them is a rule rather than a default, and none has an opt-out flag.

**1. It is shrunk to fit inside 1280x720, aspect ratio kept, never enlarged.** That is the game's
own design box — every screen is authored against it — so a reference can be held up beside a
screenshot at the same scale. A portrait phone photo comes out 540x720 rather than being cropped
or squashed, and a source already smaller than the box is left at its own size rather than blown
up to look like more detail than it has.

**2. Every scrap of metadata is dropped.** *This is the one that matters.* A phone photo carries
GPS coordinates, a device serial number, a capture timestamp and frequently an owner's name; a
PNG carries text chunks that survive every ordinary copy. **This repository is public** — it has a
released build on GitHub Pages — so committing an untouched phone photo publishes where its
photographer was standing and when. The script re-encodes through fresh pixel data, which is what
makes the strip total rather than a list of tags somebody remembered to clear.

**3. A video loses its audio track and drops to 15fps.** What a video is for here is *motion* — how
a pram turns, how a crowd parts — and the audio is the half most likely to have recorded somebody
who never agreed to be recorded. 15fps is enough to read a movement and roughly halves what the
repository has to carry.

**What the script cannot do is look.** A face and a license plate survive the pass, so the importer
looks at the committed size and covers, and a second agent looks again before the first push (SKILL.md, "What must not be committed at all"):

- `--cover X,Y,W,H` (a video's adds `@START-END`, and `:X2,Y2` moves it in a straight line) averages
  the rectangle down to 3x3 flat blocks in the output's own pixels. It is written once with the
  rest of the pass, and a video goes through a temporary folder, so nothing of the original stays.
- `--cut START-END` keeps one stretch of a video, and `--crop X,Y,W,H` keeps part of the source's
  pixels before the shrink (the cover's times count from the start of the stretch).
- A cover on a file already in the folder is applied in place, in one more encode, and the file
  keeps its name and its extension (`.jpg`, `.jpeg`, `.png` and `.mp4`; any other is refused).
- A video's cover is placed on the output's own frames, 15 to a second from the start of the cut,
  so a cover meant for frame `k` (counted from 0) has `k/15` inside its times, give or take a
  thousandth of a second, since a time is written with three decimals. The check that a cover
  meets a frame and the filter that draws it read the times the same way. A source whose picture
  starts late has its first frames filled in, so frame `k` is at `k/15` there too.
- **What could silently miss is refused**: a rectangle outside the output, a `--crop` outside the
  source, a cover whose times hold no frame of the output, and a cut that starts past the source's end. A cut that runs past the end
  keeps what there is and prints a note saying how much.

A photo comes out as JPEG, or as PNG if the source had an alpha channel, because a cut-out with a
transparent background is a different kind of thing from a photograph.

## Failure is loud, and that is the contract

The script exits non-zero and names every file it could not handle — a missing input, an
unreadable source, an ffmpeg or ffprobe that is not installed, a cover or a cut that misses, an output that did not appear or came out
empty, a name already taken without `--force`. **A pass that silently converted nothing looks
exactly like a pass that worked**. Read the output; a partial run is
a failure.

**Videos need `ffmpeg` and `ffprobe` on `PATH`**, which one install brings. Stills need only the locked Python environment, which
`uv run` builds from `pyproject.toml` on first use — see the **python-tooling** rule. The reading
of HEIC comes from `pillow-heif`, which is in that lockfile because an iPhone photo is HEIC and
Pillow cannot open one without it.
