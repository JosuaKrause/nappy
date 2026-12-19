"""Round 2: how a street row's peak is set, three rules side by side, over the Opus plan's noise.py (copied beside this file).
Usage: three_rules.py <checkout>
  A  the even period, on a street across and on one up, equal weight (16 places a period each)      [the Opus form]
  B  the even period, on a street across only (17 places)                                           [the Fable form]
  C  weighted by where the row really stands (critique/noise_critique.out.txt): masts 164 in a box to 70 on a street,
     the man who shouts 56% of his beat in a box; a row with no count keeps the even period
For each: the factor; the near pass (20 px) in a block and in a box; the far pass (128 px, a street across) in a block and in a
box; the near and far pass averaged by where the row really stands; the cost through its middle on the dearest line (wall line 48).
"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import noise as N
A, U, T = N.ACROSS, N.UP, N.TODAY
R = {r.n: r for r in N.rows}
FALL, WALL = 5.4, 48.0
def block(g, n=16): return [g.b * (i + .5) / n for i in range(n)]
def box(g, n=16): return [-g.s + g.s * (i + .5) / n for i in range(n)]
def period(g, n): per = g.b + g.s; return [-g.s + per * (i + .5) / n for i in range(n)]
mean = lambda v: sum(v) / len(v)
def p(r, off, k, g, xs): return mean([N.passing(r, off, g, k, FALL, x) for x in xs])
def both(r, off, k, where): return mean([p(r, off, k, g, where(g)) for g in (A, U)])
# the share of its places (or of its beat) a row has in a junction box; None = no count, the period's own share
BOX_SHARE = {"loudspeaker": 164 / 234, "curfew_announce": 164 / 234, "homeless_yeller": 0.56, "dog_walker": None, "protest": 1.0}
def real(r, off, k, gs=(A, U)):
    w = BOX_SHARE[r.n]
    out = []
    for g in gs:
        ww = g.s / (g.b + g.s) if w is None else w
        out.append(ww * p(r, off, k, g, box(g)) + (1 - ww) * p(r, off, k, g, block(g)))
    return mean(out)
RULES = (
    ("A even period, both streets", lambda r, k: mean([p(r, 20, k, g, period(g, 16)) for g in (A, U)])),
    ("B even period, street across", lambda r, k: p(r, 20, k, A, period(A, 17))),
    ("C by where it stands", lambda r, k: real(r, 20, k)),
)
def solve(r, want, f):
    lo, hi = .5, 1.3
    for _ in range(20):
        m = (lo + hi) / 2
        if f(r, m) < want: lo = m
        else: hi = m
    return (lo + hi) / 2
def line(r, k):
    st = max(A.furthest(2 * r.b), U.furthest(2 * r.b)) / (2 * r.b)
    far = lambda where: p(r, 128, k, A, where(A))
    th = r.through(k, FALL, st)
    return (f"k {k:.3f} | near: block {both(r, 20, k, block):5.1f} box {both(r, 20, k, box):5.1f} where it stands {real(r, 20, k):5.1f}"
            f" | far: block {far(block):5.1f} box {far(box):5.1f} where it stands {real(r, 128, k, (A,)):5.1f}"
            f" | through {th:5.1f} ({'OVER by %.1f' % (th - WALL) if th >= WALL else '%.1f under' % (WALL - th)})")
for n in ("curfew_announce", "loudspeaker", "homeless_yeller", "dog_walker", "protest"):
    r = R[n]; t20, t128 = N.passing(r, 20, T, 1, 6, 100), N.passing(r, 128, T, 1, 6, 100)
    w = BOX_SHARE[n]
    print(f"{n}: today near {t20:.1f} far {t128:.1f} through {r.through(1, 6):.1f}; in a box "
          + ("as the period has it (no count)" if w is None else f"{w:.0%} of where it stands"))
    for name, f in RULES:
        print(f"   {name:30s} {line(r, solve(r, t20, f))}")
    extra = {"dog_walker": (.85, .86, .87), "protest": (.87, .88, .89, .90)}.get(n, ())
    for k in extra:
        print(f"   {'by hand':30s} {line(r, k)}")
    print()
