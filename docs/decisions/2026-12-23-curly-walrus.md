# curly-walrus — Her building's lobby stands behind her street door · 2026-12-24

**What the player said** (inbox #2763, on the clips of her coming out of her door), direct quote: "so the entrance the player is walking out of doesn't make sense. what model is used for the lobby? (we could actually just use the real escape lobby)."

**What was wrong.** `HomeDoor` of `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/houses.py` is a house's front door and took over that door's hall: coats, an umbrella stand, the post of a staircase in the middle of the way, checkered tiles. She lives in an apartment building, and the escape shows its lobby.

**What was built.** The lobby as one Blender model with the layout of the escape's plan (`_build_lobby()` in `src/interior/interior_map.gd`), `lobby.py` in `docs/evidence/her-lobby-behind-the-door-2026-12-23/`: 15 columns of 32 units, 100 units deep, which is the two tiles of floor the escape's screen shows; the brown double door, the elevator, the lamps and the windows on the street's wall, the three open passages across from it. The eight pictures of her door (`her_door_{shut,open,sealed,sealed_open}{,_dark}`) have it behind them, on the same canvas and ground point, so nothing under `src/` changed. The ordinary houses' doors keep their halls. The escape draws its lobby as before; its own step takes the model over.

**What one sees through the door** is what lies opposite it in the plan: the floor of gray stone, clear to the sill, and the open passage to the basement's stairs in a cream wall over a dark wooden base. The elevator is on the street's own wall there, so it is not seen from outside.

**Choices of the builder, open to overturn:**

- **An eye of its own looks into the lobby.** The game's camera looks down 40 degrees, and through the door that is 54 rows of floor and nothing else. So the room is seen level, from 90 units before the door and 60 over its floor, and what is far is smaller; at the sill the floor meets the step where it did. The rooms behind the windows are seen by an eye of their own for the same reason. Rejected: an eye 130 units away, for which the passage filled the door and the walls showed as two strips.
- **Two round lamps beside the basement's passage.** The escape's lamps hang on the street's wall, which nobody sees from the street, and it never shows the wall opposite. They are the same lamp.
- **The passage is a cased opening with the stairs behind it**, since the escape's plan has an open threshold there and no door.

**What is not done:** the escape's room itself, its night, its barricade and the notice on its dead elevator.
