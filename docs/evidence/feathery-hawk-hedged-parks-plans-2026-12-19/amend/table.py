#!/usr/bin/env python3
"""Reads a probe's printed log (a1, a2, a4) and prints one row a measure, one column a city configuration.
   usage: table.py LOG PREFIX [mean|median|p90|max]..."""
import re, sys
log, prefix = sys.argv[1], sys.argv[2]
stats = sys.argv[3:] or ["mean"]
configs, rows, order = [], {}, []
cur = None
for line in open(log, errors="replace"):
    line = line.rstrip("\n")
    if not line.startswith(prefix + " "):
        continue
    m = re.match(prefix + r" block (\d+), city \((\d+), (\d+)\) blocks, parks option '([^']*)'(.*)", line)
    if m:
        cur = "%sx%s%s" % (m.group(2), m.group(3), ("+" + m.group(4)) if m.group(4) else "")
        if cur in configs:
            cur += "'"
        configs.append(cur)
        rows.setdefault("(header)", {})[cur] = m.group(5).strip(", ")
        continue
    if line.strip() == prefix + " ==":
        continue
    m = re.match(prefix + r" (.*?): (n \d+ mean .*|none)$", line)
    if m:
        key, val = m.group(1), m.group(2)
        vals = dict(re.findall(r"(n|mean|median|p90|max) (-?[\d.]+)", val))
        extra = re.search(r"cities with none (\d+)", line)
        cell = "/".join(vals.get(s, "-") for s in stats)
        m2 = re.match(r"(.*?); cities with none (\d+)", val)
        if extra:
            cell += " (none in %s)" % extra.group(1)
    else:
        m = re.match(prefix + r" (census \S+ \S+)\s+(\d+)\s+\(([\d.]+) a city\)", line)
        if m:
            key, cell = m.group(1), m.group(3)
        else:
            m = re.match(prefix + r" (.*?): (.*)$", line)
            if not m:
                continue
            key, cell = m.group(1), m.group(2)
    if key not in rows:
        order.append(key)
    rows.setdefault(key, {})[cur] = cell
# when the log is still being written the header of a config comes AFTER its rows: a1 prints the header first, so fine.
print("| measure (%s) | %s |" % ("/".join(stats), " | ".join(configs)))
print("|---|%s|" % "|".join(["---"] * len(configs)))
for key in order:
    print("| %s | %s |" % (key, " | ".join(rows[key].get(c, "") for c in configs)))
