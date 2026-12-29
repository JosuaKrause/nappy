# The fire of day 3, met on her way

**What it shows:** on day 3 the next house she comes to burns as it comes into her picture, and the fire engine arrives and parks
across from it. She walks west along one street, on no route chosen for the picture. It answers "I cannot find the fire in
day 3" (inbox #3108).

**What it does not show:** how often she meets it. That is counted over 100 cities in the pull request's description, not
from pictures.

- **Where:** commit `cc014b356ad8260949fd953974b286404eb64481` of the game in Rust, its page built with no channel.
- **How:** `RESOLUTION=640x360 tools/game.sh burst fire 8 --from 18.5 --rate 4 seed=21 day=3 tile=150,90 --invincible --walk 28w`,
  in a headless Chrome that draws by software, then `tools/clip.sh --crop 60,0,530,310 fire`. The still is one picture of the same burst.
- **What is kept:** `met.clip.webp`, the burst at the game's own pace, four pictures a second; `met.webp`, the still.
