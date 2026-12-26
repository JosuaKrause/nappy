"""Peaks set over a whole period (block and junction box), over the Opus plan's noise.py: the near pass (20 px) and the far
pass (128 px) by where along a street running across the two pass. Usage: period_peaks.py <checkout>"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import noise as N
R = {r.n: r for r in N.rows}
G = N.ACROSS                                    # block 0..320, then a box of 224
PER = G.b + G.s
PLACES = [PER * (i + .5) / 17 for i in range(17)]   # 10 in the block, 7 in the box
def over(r, off, k, places): return [N.passing(r, off, G, k, 5.4, x) for x in places]
def solve(r, want, places):
    lo, hi = .5, 1.3
    for _ in range(18):
        m = (lo + hi) / 2
        v = over(r, 20, m, places)
        if sum(v) / len(v) < want: lo = m
        else: hi = m
    return (lo + hi) / 2
block = [x for x in PLACES if x < G.b]; box = [x for x in PLACES if x >= G.b]
print("row               today near far | peak set over the block: k, near in block, near in box, far block, far box | over the period: k, near block, box, far block, far box | over the box: k, near box, far box")
for n in "homeless_yeller loudspeaker curfew_announce leaf_blower dog_walker schoolchildren police_patrol night_raid protest".split():
    r = R[n]
    t20, t128 = N.avg(r, 20, N.TODAY, 1, 6)[0], N.avg(r, 128, N.TODAY, 1, 6)[0]
    out = "%-16s %6.1f %6.1f |" % (n, t20, t128)
    for places in (block, PLACES, box):
        k = solve(r, t20, places)
        m = lambda off, pl: sum(over(r, off, k, pl)) / len(pl)
        out += " k %.3f near %5.1f %5.1f far %5.1f %5.1f |" % (k, m(20, block), m(20, box), m(128, block), m(128, box))
    print(out)
