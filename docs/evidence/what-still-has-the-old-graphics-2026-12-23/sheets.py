"""The five contact sheets: each old picture cut from the game's baked pages, twice as large as in the file, which is
its size on the screen (the camera's zoom is 2);
the escape's three times as large. Run from the repository's root after a bake: `uv run python <this file>`.
A: modelled, waiting to go in. B: being built now. C: agreed or planned, not modelled. D: in no entry of the queue by name until now. S: a sign or symbol."""
import json
import pathlib

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = pathlib.Path(__file__).parent
BAKED = pathlib.Path("assets/atlases/baked")
REGIONS = json.loads((BAKED / "regions.json").read_text())["regions"]
COLORS = {"A": "#2fa84f", "B": "#2f7fe0", "C": "#f0b400", "D": "#d8352a", "S": "#8a8a8a"}
KEY = {"A": "modelled, waiting to go in", "B": "being built now", "C": "agreed, not modelled yet",
       "D": "in no plan until now", "S": "a sign or symbol"}
WIDTH, PAD, SCALE = 1500, 14, 2
E, C, P, I, U, B, K = "events/", "closures/", "props/", "interior/", "ui/", "buildings/", "checkpoints/"
VIEWS = ("front", "front_diagonal", "side", "back_diagonal", "back")
STAIRS = ("upper_e", "lower_e", "continue_e", "upper_w", "lower_w", "continue_w", "block")

SHEETS = {
    "1-street": {
        "Street furniture": [
            ("street trees", "A", [P + "tree_a", P + "tree_b"]), ("bed under a street tree", "A", [P + "tree_pit"]),
            ("post at a pedestrian street", "D", [P + "bollard"]),
            ("garbage sacks", "D", [P + "garbage_sack", P + "garbage_sacks_pile"]),
            ("litter", "D", [P + "litter_apple", P + "litter_can", P + "litter_cup", P + "litter_newspaper", P + "litter_bag"]),
            ("loudspeaker mast", "D", [E + "mast"])],
        "Streets that are shut, and works": [
            ("barrier and sign", "D", [C + "barrier_across", C + "sign_closed", C + "barrier_along"]),
            ("roadworks", "D", [C + "roadworks"]), ("fallen tree (street shut)", "D", [C + "fallen_tree"]),
            ("crashed cars (street shut)", "A", [C + "crashed_car"]), ("fallen wall", "D", [C + "rubble"]),
            ("construction barrier", "B", [E + "barrier_segment"]),
            ("fence round works", "C", [E + "works_fence"]), ("scaffolding", "B", [E + "scaffolding"]),
            ("dumpster", "B", [E + "skip"]), ("burst water main", "D", [E + "burst_water_main"]),
            ("fallen tree (sidewalk)", "D", [E + "fallen_tree"]), ("fallen house front", "D", [E + "collapsed_frontage"]),
            ("rubble of a burnt house", "D", [E + "rubble"]),
            ("crane (its top cut here)", "C", [C + "crane_vertical", C + "crane_tower"])],
        "Stalls and tables": [
            ("market stall", "B", [E + "stall"]), ("food cart", "C", [E + "food_cart", E + "food_cart_end"]),
            ("restaurant table", "B", [E + "cafe_table"])],
    },
    "2-vehicles-and-army": {
        "Vehicles": [
            ("delivery van", "A", [E + "delivery_van"]), ("ice cream truck", "A", [E + "ice_cream_van"]),
            ("moving van", "A", [E + "moving_van"]), ("truck backing in", "A", [E + "lorry"]),
            ("repair van, sewer", "A", [E + "repair_van_sewer"]), ("its work site", "A", [E + "repair_site"]),
            ("repair van, cable", "B", [E + "repair_van_cable"]), ("repair van, power", "B", [E + "repair_van_power"]),
            ("burnt-out car", "A", [E + "burnt_out_car"]), ("crash with its people", "A", [E + "car_accident"]),
            ("fire truck", "A", [E + "fire_engine"]), ("unmarked van", "A", [E + "unmarked_van"])],
        "Checkpoints and army": [
            ("riot van", "A", [E + "riot_van"]), ("army truck", "A", [E + "army_truck"]),
            ("checkpoint hut", "C", [K + "hut_south", K + "hut_east"]),
            ("boom, down and up", "D", [K + "boom_gate_ns_lowered", K + "boom_gate_ns_raised"]),
            ("roadblock (edge badge)", "S", [E + "checkpoint_block"]),
            ("roadblock", "D", [E + "roadblock_segment", E + "roadblock_end"]),
            ("roadblock that closes", "D", [E + "closing_roadblock_segment", E + "closing_roadblock_end"]),
            ("barricade", "D", [E + "barricade_pile"]), ("gunman", "D", [E + "gunman"]),
            ("police tape round the park", "D", [C + "cordon_post", C + "cordon_tape_across"])],
    },
    "3-people-and-animals": {
        "People": [
            ("neighbor", "C", [E + "neighbor_front", E + "neighbor_side"]),
            ("dog walker", "C", [E + "person_front", E + "person_side"]),
            ("schoolchildren", "C", [E + "schoolchild_a", E + "schoolchild_b"]),
            ("mother who chats", "C", [E + "chatting_mother_walking", E + "chatting_mother_talking"]),
            ("passer-by held by a man", "C", [E + "held_passer_by_side_*", E + "held_passer_by_front_*"]),
            ("shouting man", "D", [E + "yeller_front", E + "yeller_side"]),
            ("musician", "D", [E + "busker_front", E + "busker_side"]),
            ("restaurant guests", "B", [E + "cafe_sitter_front", E + "cafe_sitter_side"]),
            ("man with a leaf blower", "D", [E + "leaf_blower_front", E + "leaf_blower_side"]),
            ("poster crew", "D", [E + "poster_crew_side", E + "poster_crew_square_front"]),
            ("protester", "D", [E + "protester_front", E + "protester_side"]),
            ("cyclist", "D", [E + "cyclist", E + "cyclist_front"])],
        "Animals": [
            ("the walked dog", "D", [E + "dog", E + "dog_front"]), ("loose dog", "D", [E + "charging_dog", E + "charging_dog_front"]),
            ("cat", "D", [E + "cat_crouched", E + "cat_running"]), ("squirrel", "D", [E + "squirrel_sitting", E + "squirrel_running"]),
            ("pigeons", "D", [E + "pigeon", E + "pigeon_down"]), ("mouse", "D", [E + "mouse"])],
    },
    "4-parks-city-screens": {
        "Parks": [
            ("playground", "A", [P + "swing_frame"]), ("fountain (paved square)", "A", [P + "fountain"]),
            ("statue (paved square)", "A", [P + "statue"]),
            ("fence of a shut park", "D", [C + "park_post", C + "park_rail_along", C + "park_sign"])],
        "Ground, water, roofs and the city's edge": [
            ("grass", "C", ["tiles/grass"]), ("forest floor", "C", ["tiles/forest"]), ("spoiled park", "C", ["tiles/spoiled"]),
            ("mountain and scree", "C", ["tiles/mountain", "tiles/scree"]), ("roof", "A", [B + "roof"]),
            ("on the roofs", "A", []),
            ("fence at the west and east edge", "C", ["tiles/fence"]),
            ("sea wall, rail, lantern", "C", ["tiles/bulkhead", P + "quay_rail", P + "quay_lantern"]),
            ("power station", "C", [B + "power_station_wall", B + "power_station_door", B + "power_station_stack"])],
        "Screens": [
            ("signs over her and the baby", "S", [P + "alert", P + "baby_zzz", P + "baby_fuss", P + "baby_cry"]),
            ("buttons", "S", [U + "pause", U + "run", U + "restart", U + "continue", U + "joystick"]),
            ("thought and its signs", "S", [U + "thought_bubble", U + "hint_sign_turn", U + "hint_sign_question"]),
            ("chalk mark of the resistance", "S", [P + "chalk_mark"])],
    },
    "5-escape": {
        "The parent carrying the baby": [
            ("mother, every view", "C", [f"rig/mother_carrying_{v}_a" for v in VIEWS]),
            ("father, every view", "C", [f"rig/father_carrying_{v}_a" for v in VIEWS])],
        "Hallways and lobby": [
            ("wall", "D", [I + "hallway_wall"]),
            ("window, and lit by a flash", "D", [I + "hallway_wall_window", I + "hallway_wall_window_flash"]),
            ("floor and its edges", "D", [I + "hallway_floor_edge_n", I + "hallway_floor_edge_s"]),
            ("wall lamp", "D", [I + "wall_lamp"]), ("chandelier", "D", [I + "chandelier"]),
            ("dead elevator", "D", [I + "lift_door_dead"]),
            ("apartment door, open doorway", "D", [I + "apartment_threshold", I + "open_threshold"]),
            ("entrance door", "D", [I + "entrance_door"]), ("furniture before it", "D", [I + "entrance_barricade"]),
            ("fallen ceiling", "D", [I + "hallway_rubble"])],
        "Stairwell": [
            ("door", "D", [I + "stairwell_door"]),
            ("flights", "D", [I + f"m158_stair_side_{n}" for n in STAIRS] + [I + "stair_down"]),
            ("landing", "D", [I + "stairwell_floor"]),
            ("shaft and its top (cut here)", "D", [I + "stairwell_segment_backdrop", I + "stairwell_shaft_cap_top"]),
            ("fire", "D", [E + "flame"])],
        "Basement": [
            ("brick wall", "D", [I + "basement_wall_brick"]),
            ("floor and its edges", "D", [I + "basement_floor", I + "basement_floor_edge_n", I + "basement_floor_edge_s"]),
            ("debris, puddle, rat", "D", [I + "basement_debris", I + "puddle", I + "rat"]),
            ("steam from a grate", "D", [E + "steam_grate", E + "steam"]), ("mouse", "D", [E + "mouse"]),
            ("emergency exit", "D", [I + "emergency_exit_door"])],
        "Outside": [
            ("craters", "D", [P + "impact_crater_1x1", P + "impact_crater_2x2"]),
            ("barricade", "D", [E + "barricade_pile"]), ("fallen house front", "D", [E + "collapsed_frontage"]),
            ("explosion (edge badge only)", "S", [E + "explosion"]),
            ("tunnel", "D", [P + "tunnel_mouth"]), ("bridge (cut here)", "D", [P + "bridge_deck"])],
    },
}


def font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for name in ("DejaVuSans-Bold.ttf", "DejaVuSans.ttf", "LiberationSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default(size)


PAGES: dict[str, Image.Image] = {}
LABEL, HEAD, TITLE = font(17), font(24), font(20)


def cut(name: str) -> Image.Image:
    if name.endswith("_*"):  # A coat, tinted in the game, and what lies over it.
        out = Image.new("RGBA", tuple(v * SCALE for v in REGIONS[name[:-1] + "trim"]["size"]))
        for part in ("body", "trim"):
            x, y = REGIONS[name[:-1] + part].get("at", (0, 0))
            piece = cut(name[:-1] + part)
            if part == "body":
                tinted = ImageChops.multiply(piece, Image.new("RGBA", piece.size, "#5f7896"))
                tinted.putalpha(piece.getchannel("A"))
                piece = tinted
            out.alpha_composite(piece, (x * SCALE, y * SCALE))
        return out
    if name not in REGIONS:  # The grass and the forest floor are put together from layers on the page.
        whole = Image.open(f"art/illustrated/svg-transfer/{name}.png").convert("RGBA")
        return whole.resize((whole.width * SCALE, whole.height * SCALE), Image.Resampling.NEAREST)
    found = REGIONS[name]
    group = found["group"]
    if group not in PAGES:
        PAGES[group] = Image.open(BAKED / f"{group}.png").convert("RGBA")
    x, y, w, h = (int(v) for v in found["rect"])
    picture = PAGES[group].crop((x, y, x + w, y + h))
    if name.endswith("crane_tower"):
        picture, h = picture.crop((0, 0, w, 125)), 125
    if name.endswith("bridge_deck"):
        picture, h = picture.crop((0, 0, w, 90)), 90
    if "stairwell_s" in name and w > 100:
        picture, w, h = picture.crop((0, 0, 100, min(h, 90))), 100, min(h, 90)
    if group == "ui" and w > 60:
        return picture.resize((w // 2, h // 2), Image.Resampling.LANCZOS)
    return picture.resize((w * SCALE, h * SCALE), Image.Resampling.NEAREST)


def card(label: str, state: str, names: list[str]) -> Image.Image:
    pictures = [cut(n) for n in names]
    wide = sum(p.width for p in pictures) + 8 * (len(pictures) - 1)
    tall = max(p.height for p in pictures)
    text = int(LABEL.getlength(label)) + 26
    out = Image.new("RGBA", (max(wide, text) + 16, tall + 42), "#a9a69c")
    x = 8
    for picture in pictures:
        out.alpha_composite(picture, (x, 8 + tall - picture.height))
        x += picture.width + 8
    draw = ImageDraw.Draw(out)
    draw.ellipse((8, tall + 17, 24, tall + 33), fill=COLORS[state], outline="black", width=2)
    draw.text((30, tall + 15), label, fill="black", font=LABEL)
    return out


def scaled(name: str) -> int:
    return 3 if "escape" in name else 2


def sheet(name: str, groups: dict[str, list[tuple[str, str, list[str]]]]) -> None:
    global SCALE
    SCALE = scaled(name)
    out = Image.new("RGBA", (WIDTH, 6000), "#f4f2ec")
    draw = ImageDraw.Draw(out)
    x = PAD
    for state, words in KEY.items():
        draw.ellipse((x, 14, x + 18, 32), fill=COLORS[state], outline="black", width=2)
        draw.text((x + 25, 11), words, fill="black", font=TITLE)
        x += int(TITLE.getlength(words)) + 52
    y = 48
    for group, rows in groups.items():
        draw.text((PAD, y), group, fill="black", font=HEAD)
        y += 36
        x, line = PAD, 0
        for label, state, names in rows:
            if label == "on the roofs":
                names = sorted(n for n in REGIONS if "roof-equipment/" in n)[::3]
            made = card(label, state, names)
            if x + made.width > WIDTH - PAD and x > PAD:
                x, y, line = PAD, y + line + 10, 0
            out.alpha_composite(made, (x, y))
            x, line = x + made.width + 10, max(line, made.height)
        y += line + 18
    path = HERE / f"old-graphics-{name}.png"
    out.crop((0, 0, WIDTH, y)).convert("RGB").save(path, optimize=True)
    print(path, WIDTH, y, path.stat().st_size)


for title, content in SHEETS.items():
    sheet(title, content)
