"""Round 2: the margins behind three rulings, over noise.py beside this file. Usage: margins.py <checkout>"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import noise as N
A, U = N.ACROSS, N.UP
R = {r.n: r for r in N.rows}
def dearest(r): return max(A.furthest(2 * r.b), U.furthest(2 * r.b)) / (2 * r.b)
def k_at(r, want):
    lo, hi = .5, 1.5
    for _ in range(30):
        m = (lo + hi) / 2
        if r.through(m, 5.4, dearest(r)) < want: lo = m
        else: hi = m
    return (lo + hi) / 2
for n in ("dog_walker", "protest", "leaf_blower", "cyclist", "homeless_yeller", "loudspeaker"):
    r = R[n]
    print(f"{n:16s} outer {r.b:5.0f} dearest line x{dearest(r):.3f} (mean line x{(A.b+A.s)/(A.b*.8+A.s):.3f} across, x{(U.b+U.s)/(U.b*.8+U.s):.3f} up)"
          f" | through today {r.through(1, 6):5.1f} | factor at which it is 48.0: {k_at(r, 48):.3f}; 16.0: {k_at(r, 16):.3f}")
d = R["dog_walker"]
for k in (.85, .882, .884, .89, .899, .90):
    mean_line = d.through(k, 5.4, (U.b + U.s) / (U.b * .8 + U.s))
    print(f"dog walker k {k:.3f}: through on the dearest line {d.through(k, 5.4, dearest(d)):5.1f}, on the mean line of a street up {mean_line:5.1f}")
l = R["leaf_blower"]
print("leaf blower at 0.884: through", round(l.through(.884, 5.4, dearest(l)), 1), "(wall line 48)")
ld = R["loose_dog"]; m = ld.through(1, 6) / (2 * ld.b / 92.0) + 6
print("loose dog mean emission a second: today %.1f, at 0.878 %.1f (runs past at 28.3)" % (m, m * .878))
