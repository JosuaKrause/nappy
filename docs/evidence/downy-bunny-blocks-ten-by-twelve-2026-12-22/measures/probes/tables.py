#!/usr/bin/env python3
"""The tables of the downy-bunny measures, from the part files under the folder given.

    python3 -I tables.py <measures-folder> <m1|m2|m3|decay|m4|m5|m6>
"""

import collections
import glob
import os
import re
import statistics
import sys

ARMS = ("before", "now")


def lines(root, pattern, start):
    for path in sorted(glob.glob(os.path.join(root, pattern))):
        with open(path, errors="replace") as handle:
            for line in handle:
                if line.startswith(start):
                    yield line.split()


def m1(root):
    print("| | 10x10, 2 rows (before) | 10x12, 4 rows (now) |\n|---|---|---|")
    table = collections.defaultdict(dict)
    for arm in ARMS:
        cities = list(lines(root, f"m1/{arm}-*.txt", "DB_CITY "))
        days = list(lines(root, f"m1/{arm}-*.txt", "DB_DAY "))
        walk = [int(c[7]) for c in cities if c[4] == "attempts"]
        areas = [int(d[10]) for d in days]
        reached = [int(d[12]) for d in days]
        table["cities made / asked"][arm] = f"{len(walk)} / {len(cities)}"
        table["cities that needed a second seed"][arm] = sum(int(c[5]) > 1 for c in cities)
        table["planned days"][arm] = len(days)
        table["days that cut off a calm area"][arm] = sum(r < a for a, r in zip(areas, reached))
        table["calm areas a day: mean, least"][arm] = f"{statistics.mean(reached):.2f}, {min(reached)}"
        table["door to calm, tiles: min, median, mean, max"][arm] = (
            f"{min(walk)}, {statistics.median(walk):.0f}, {statistics.mean(walk):.1f}, {max(walk)}")
        table["day plan, ms: median, max"][arm] = (
            f"{statistics.median([int(d[14]) for d in days]):.0f}, {max(int(d[14]) for d in days)}")
    for name, row in table.items():
        print(f"| {name} | {row['before']} | {row['now']} |")


def run_of(path):
    """One walked day, read from its run log."""
    got = {"outcome": "none", "cause": "", "end": None, "calm": None, "asleep": None, "home": None,
           "sleep": None, "exc": None, "in": None, "crowd": None, "events": None, "mark": None,
           "task": None, "contacts": 0, "freezes": 0, "px": None, "stuck": 0}
    meters = re.compile(r"exc (\d+), in ([\d.]+)/s \(crowd ([\d.]+), events ([\d.]+)\), sleep (\d+)")
    with open(path, errors="replace") as handle:
        for line in handle:
            parts = line.split(None, 2)
            if len(parts) < 3:
                continue
            kind, text = parts[1], parts[2].strip()
            time = re.search(r"at ([\d.]+)s \(day time\)", text)
            if kind == "route":
                leg = re.search(r"reached '(\w+)'", text)
                if leg and time:
                    got[leg.group(1)] = float(time.group(1))
                    if leg.group(1) == "home":
                        got["end"] = float(time.group(1))
                    if leg.group(1) == "calm":
                        got["px"] = int(re.search(r"(\d+)px walked", text).group(1))
                if "baby settled at" in text:
                    got["asleep"] = float(re.search(r"calm', ([\d.]+)s", text).group(1))
                if "day won at" in text:
                    got["home"] = got["end"] = float(time.group(1))
                if "ran out before" in text:
                    got["outcome"], got["cause"] = "out of day", text.split("reaching")[1].split(",")[0].strip()
                if "stuck fast" in text:
                    got["stuck"] += 1
                if "route done" in text and got["outcome"] == "none":
                    got["outcome"] = "route done"
                    got["end"] = float(re.search(r"done, ([\d.]+)s", text).group(1))
            elif kind == "contact":
                got["contacts"] += 1
            elif kind == "freeze":
                got["freezes"] += 1
            elif kind == "home" and "WON" in text:
                got["outcome"] = "won"
            elif kind == "lost":
                got["outcome"] = text.split()[0]
                got["end"] = float(re.search(r"after ([\d.]+)s", text).group(1))
                cause = re.search(r" to ([\w-]+) —", text)
                got["cause"] = cause.group(1) if cause else "clock"
            found = meters.search(text)
            if found and kind in ("lost", "asleep"):
                got["exc"], got["in"], got["crowd"], got["events"], got["sleep"] = (
                    float(x) for x in found.groups())
    return got


def m2(root):
    runs = {}
    for path in glob.glob(os.path.join(root, "m2", "*.log")):
        name = re.match(r"(live|invincible)-(before|now)-d(\d+)-s(\d+)\.log$", os.path.basename(path))
        if name:
            runs[(name[1], name[2], int(name[3]), int(name[4]))] = run_of(path)
    fmt = lambda v, p="{:.0f}": "-" if v is None else p.format(v)
    for mode in ("live", "invincible"):
        keys = sorted({k[2:] for k in runs if k[0] == mode})
        print(f"\n### {mode}: every run (before / now)\n")
        print("| day | seed | outcome | by | day-s at end | calm at | asleep at | home at | sleep at end | crowd / events in per s | contacts |\n|---|---|---|---|---|---|---|---|---|---|---|")
        for day, seed in keys:
            pair = [runs.get((mode, arm, day, seed)) for arm in ARMS]
            if None in pair:
                continue
            both = lambda f: " / ".join(f(r) for r in pair)
            print(f"| {day} | {seed} | {both(lambda r: r['outcome'])} | {both(lambda r: r['cause'] or '-')} | "
                  f"{both(lambda r: fmt(r['end']))} | {both(lambda r: fmt(r['calm']))} | {both(lambda r: fmt(r['asleep']))} | "
                  f"{both(lambda r: fmt(r['home']))} | {both(lambda r: fmt(r['sleep']))} | "
                  f"{both(lambda r: fmt(r['crowd']) + '+' + fmt(r['events']))} | {both(lambda r: str(r['contacts']))} |")
        print(f"\n### {mode}: totals\n")
        print("| | before | now |\n|---|---|---|")
        table = collections.defaultdict(dict)
        for arm in ARMS:
            got = [runs[k] for k in sorted(runs) if k[0] == mode and k[1] == arm
                   and (mode, "before" if arm == "now" else "now", k[2], k[3]) in runs]
            table["days walked"][arm] = len(got)
            table["won"][arm] = sum(r["outcome"] == "won" or (r["outcome"] == "route done" and r["home"] is not None) for r in got)
            table["route done with the baby asleep and home"][arm] = sum(r["asleep"] is not None and r["home"] is not None for r in got)
            table["reached calm"][arm] = sum(r["calm"] is not None for r in got)
            table["baby asleep"][arm] = sum(r["asleep"] is not None for r in got)
            causes = collections.Counter(r["cause"] for r in got if r["outcome"].startswith("lost"))
            table["lost, by what"][arm] = ", ".join(f"{c} {n}" for c, n in causes.most_common()) or "none"
            table["out of day"][arm] = sum(r["outcome"] == "out of day" for r in got)
            table["legs stuck"][arm] = sum(r["stuck"] for r in got)
            for key, label in (("end", "day-s when home (won days), median"),):
                values = [r["home"] for r in got if r["home"] is not None and r["asleep"] is not None]
                table[label][arm] = fmt(statistics.median(values) if values else None)
            for key, label in (("calm", "day-s at calm, median"), ("asleep", "day-s asleep, median")):
                values = [r[key] for r in got if r[key] is not None]
                table[label][arm] = fmt(statistics.median(values) if values else None)
        for name, row in table.items():
            print(f"| {name} | {row['before']} | {row['now']} |")
        both = [(k[2], k[3]) for k in runs if k[0] == mode and k[1] == "before" and (mode, "now", k[2], k[3]) in runs]
        for key in ("calm", "asleep", "home"):
            diffs = [runs[(mode, "now", d, s)][key] - runs[(mode, "before", d, s)][key] for d, s in both
                     if runs[(mode, "now", d, s)][key] is not None and runs[(mode, "before", d, s)][key] is not None]
            if diffs:
                print(f"\nSame seed and day, now less before, {key}: median {statistics.median(diffs):+.1f} s, "
                      f"range {min(diffs):+.1f} to {max(diffs):+.1f}, {sum(d > 0 for d in diffs)} of {len(diffs)} later now.")


def m3(root):
    print("| per act (before / now) | act I | act II | act III | act IV |\n|---|---|---|---|---|")
    rows = collections.defaultdict(lambda: collections.defaultdict(dict))
    for arm in ARMS:
        found = list(lines(root, f"m3/zz_db_density-{arm}-*.txt", "DN "))
        streets = list(lines(root, f"m3/zz_db_density-{arm}-*.txt", "DS "))
        for act in (1, 2, 3, 4):
            days = [dict(zip(d[1::2], map(float, d[2::2]))) for d in found if int(d[6]) == act]
            if not days:
                continue
            total = lambda k: sum(d[k] for d in days)
            put = lambda name, value: rows[name][act].__setitem__(arm, value)
            put("city-days", f"{len(days)}")
            put("events placed a day", f"{total('placed') / len(days):.0f}")
            put("placed per 10k tiles of map", f"{total('placed') / total('tiles') * 1e4:.1f}")
            put("moments owed a day", f"{total('moments') / len(days):.1f}")
            put("live within 900 px of her on route", f"{total('stream') / total('cells'):.1f}")
            put("on screen at once, mean on route", f"{total('screen') / total('cells'):.2f}")
            put("on screen at once, most (mean of days)", f"{total('most') / len(days):.1f}")
            put("share of route places with none on screen", f"{total('empty') / total('cells'):.0%}")
            put("events on her route a day", f"{total('route') / len(days):.0f}")
            put("their price a day, meter points", f"{total('price') / len(days):.0f}")
            for way in ("up", "across"):
                part = [s for s in streets if int(s[6]) == act and s[7] == way]
                n = sum(int(s[9]) for s in part)
                px = sum(float(s[11]) for s in part)
                ev = sum(int(s[13]) for s in part)
                price = sum(float(s[15]) for s in part)
                put(f"street {way}: length px", f"{px / n:.0f}")
                put(f"street {way}: events on it", f"{ev / n:.2f}")
                put(f"street {way}: events per 1000 px", f"{ev / px * 1000:.2f}")
                put(f"street {way}: price of passing them", f"{price / n:.1f}")
                put(f"street {way}: price per 1000 px", f"{price / px * 1000:.1f}")
    for name, acts in rows.items():
        cells = [" / ".join(str(acts[a].get(arm, "-")) for arm in ARMS) for a in (1, 2, 3, 4)]
        print(f"| {name} | " + " | ".join(cells) + " |")


def decay(root):
    print("| day | ground | crowd/s before | crowd/s now | net/s before | net/s now |\n|---|---|---|---|---|---|")
    got = collections.defaultdict(dict)
    pattern = re.compile(r"^  (quiet pavement|main road|precinct|calm|alley) +([\d.]+) +([\d.]+) +(-?[\d.]+) .* (\d+)\s*$")
    for arm in ARMS:
        for day in (2, 5, 9, 13):
            found = collections.defaultdict(list)
            with open(os.path.join(root, "m3", f"decay-{arm}-d{day}.txt"), errors="replace") as handle:
                for line in handle:
                    match = pattern.match(line)
                    if match:
                        found[match[1]].append((float(match[2]), float(match[4])))
            for ground, values in found.items():
                got[(day, ground)][arm] = (statistics.mean(v[0] for v in values), statistics.mean(v[1] for v in values))
    for (day, ground), row in sorted(got.items()):
        b, n = row.get("before"), row.get("now")
        print(f"| {day} | {ground} | {b[0]:.2f} | {n[0]:.2f} | {b[1]:+.2f} | {n[1]:+.2f} |")


def m4(root):
    print("| | before | now |\n|---|---|---|")
    table = collections.defaultdict(dict)
    for arm in ARMS:
        walks = list(lines(root, f"m4/way-{arm}.txt", "WB city "))
        for way, label in (("up", "one block and its street, walking up the screen"), ("across", "the same, walking across")):
            values = [(float(w[9]), int(w[7])) for w in walks if w[3] == way]
            table[label][arm] = f"{statistics.median(v[0] for v in values):.2f} s ({values[0][1]} px), n {len(values)}"
        cities = list(lines(root, f"m1/{arm}-*.txt", "DB_CITY "))
        tiles = [int(c[7]) for c in cities]
        table["door to the nearest calm, walk field, 40 cities: median tiles"][arm] = f"{statistics.median(tiles):.0f} (mean {statistics.mean(tiles):.1f}, max {max(tiles)})"
        walked = list(lines(root, "m4/door/progress.txt", f"{arm} day "))
        for day, label in (("1", "day 1, the lesson walk: door to the tutorial park"), ("3", "day 3: door to the nearest calm")):
            seconds = [float(w[8].rstrip("s")) for w in walked if w[2] == day and len(w) > 8]
            px = [int(w[11].rstrip("px")) for w in walked if w[2] == day and len(w) > 8]
            table[label + ", day-s (median, range)"][arm] = f"{statistics.median(seconds):.1f} ({min(seconds):.1f} to {max(seconds):.1f}), n {len(seconds)}"
            table[label + ", px walked (median)"][arm] = f"{statistics.median(px):.0f} (mean {statistics.mean(px):.0f})"
    for name, row in table.items():
        print(f"| {name} | {row['before']} | {row['now']} |")
    by = {}
    for w in lines(root, "m4/door/progress.txt", ""):
        if len(w) > 11:
            by[(w[0], w[2], w[4])] = (float(w[8].rstrip("s")), int(w[11].rstrip("px")))
    for day in ("1", "3"):
        pairs = [(by[("now", d, s)], by[("before", d, s)]) for (a, d, s) in by if a == "before" and d == day and ("now", d, s) in by]
        for k, unit in ((0, "s"), (1, "px")):
            diff = [n[k] - b[k] for n, b in pairs]
            print(f"\nDay {day}, same seed, now less before, {unit}: median {statistics.median(diff):+.1f}, mean {statistics.mean(diff):+.1f}, range {min(diff):+.1f} to {max(diff):+.1f}.")


def m5(root):
    print("| day | before: dawn ms median (min-max) | now: dawn ms median (min-max) | before events | now events |\n|---|---|---|---|---|")
    data = list(lines(root, "m5/dawn.txt", ""))
    days = sorted({int(d[2]) for d in data})
    for day in days + ["all"]:
        cells, events = [], []
        for arm in ARMS:
            part = [d for d in data if d[0] == arm and (day == "all" or int(d[2]) == day) and d[6] != "-"]
            ms = [int(d[6]) for d in part]
            cells.append(f"{statistics.median(ms):.0f} ({min(ms)}-{max(ms)}), n {len(ms)}")
            events.append(f"{statistics.median([int(d[10]) for d in part]):.0f}")
        print(f"| {day} | {cells[0]} | {cells[1]} | {events[0]} | {events[1]} |")
    loads = [float(d[-1]) for d in data]
    for arm in ARMS:
        city = [int(d[8]) for d in data if d[0] == arm and d[8] != "-"]
        print(f"\n{arm}: city generated, median {statistics.median(city):.0f} ms.")
    print(f"\nLoad beside the runs: {min(loads):.1f} to {max(loads):.1f} on {os.cpu_count()} cores, median {statistics.median(loads):.1f}.")


def m6(root):
    """What stands at the curb: the room each row leaves (sidewalk_room.gd) and where it stands on real days."""
    room = {}
    for arm in ARMS:
        for d in lines(root, f"m6/sidewalk-{arm}.txt", "SW game "):
            room.setdefault((d[4], arm), {}).setdefault(d[2], []).extend([f"{float(d[5]):.0f}", f"{float(d[6]):.0f}"])
    got = collections.defaultdict(lambda: {arm: [] for arm in ARMS})
    for arm in ARMS:
        for d in lines(root, f"m6/zz_db_curb-{arm}-*.txt", "CB "):
            got[d[6]][arm].append((d[7], d[8], int(d[10])))
    print("| row | stood on a sidewalk, before / now | places across the street, px (before and now) | a place seen in one arm only | free px beside it, street up: low/high of each sidewalk | street across | room same |\n|---|---|---|---|---|---|---|")
    for row in sorted(got):
        places = {arm: {(r[0], r[2]) for r in got[row][arm]} for arm in ARMS}
        def said(way):
            found = sorted({r[1] for r in places["before"] | places["now"] if r[0] == way})
            return "/".join(map(str, found)) or "-"
        only = sorted(f"{a} {w} {p}" for a, b in (("before", "now"), ("now", "before")) for w, p in places[a] - places[b])
        cells = []
        for way in ("up", "across"):
            values = room.get((row, "now"), {}).get(way, [])
            cells.append(" ".join(f"{values[k]}/{values[k + 1]}" for k in range(0, len(values) - 1, 2)) or "-")
        same = "-" if (row, "now") not in room else ("yes" if room.get((row, "before")) == room[(row, "now")] else "NO")
        print(f"| {row} | {len(got[row]['before'])} / {len(got[row]['now'])} | up {said('up')}; across {said('across')} | "
              f"{', '.join(only) or 'none'} | {cells[0]} | {cells[1]} | {same} |")


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        sys.exit(2)
    {"m1": m1, "m2": m2, "m3": m3, "m4": m4, "decay": decay, "m5": m5, "m6": m6}[sys.argv[2]](sys.argv[1])
