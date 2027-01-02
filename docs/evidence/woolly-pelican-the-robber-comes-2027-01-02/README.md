# The robber comes at who reads the chalk mark

**What it shows:** she walks in from the street to the mark of day 6, reads it and stands on it for half a second, and the robber
who guards it, 155 px on in the alley, notices her and warns; she walks back out into the street before he runs at her.
`reads-the-mark.clip.webp` is the whole of it, 3.5 seconds of the game, `on-the-mark.webp` the moment she stands on the mark. It
shows one mark of one city, in an alley that runs up the screen, where he never came before. How often he comes is counted in
`docs/decisions/2027-01-02-woolly-pelican.md`.

**How:** the built page in a headless Chrome, drawn by the processor, at commit 7082c077d6c6daf43379a0b0d9dbe60960437f18 (pull request's branch), by

```sh
tools/game.sh burst FOLDER 3.5 --rate 10 --seed 4242 --day 6 --invincible tile=97,4 --walk 0.9s0.5p2.1n
tools/clip.sh --crop 450,60,380,660 FOLDER reads-the-mark.clip.webp
```

`tile` puts her on the sidewalk before the alley. Nothing can end the day (`--invincible`), and he did not reach her.
