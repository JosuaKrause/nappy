"""Where the rows of the Opus table really stand: the protest and the firefight in the middle of a junction, the street
musician in a park. Over the Opus plan's own noise.py. Usage: places.py <checkout>"""
import math, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import noise as N
R = {r.n: r for r in N.rows}
K = dict(protest=.89, firefight=.894, busker=.870, homeless_yeller=.869, schoolchildren=.842, cat_dash=.85, street_chase=.861)
print("1. a pass along a street running across, the row standing in the middle of a junction (her line 20 px and 128 px across from it)")
for n in ("protest", "firefight"):
    r = R[n]
    t20, t128 = N.passing(r, 20, N.TODAY, 1, 6, 256 + 96), N.passing(r, 128, N.TODAY, 1, 6, 256 + 96)
    s20, s128 = N.passing(r, 20, N.ACROSS, K[n], 5.4, 320 + 112), N.passing(r, 128, N.ACROSS, K[n], 5.4, 320 + 112)
    m20, m128 = N.avg(r, 20, N.ACROSS, K[n], 5.4)[0], N.avg(r, 128, N.ACROSS, K[n], 5.4)[0]
    print("   %-10s today %5.1f %5.1f | shape, in the junction %5.1f %5.1f | the plan's table (on a block's sidewalk) %5.1f %5.1f" % (n, t20, t128, s20, s128, m20, m128))
print("\n2. the street musician in a park, her on the near sidewalk's middle (32 px out of the block) and the far one's (160 px)")
r = R["busker"]
def park_pass(g, inset_px, out_px, k, fr, share):
    off = inset_px * share + out_px          # across: block px count `share`, street px count 1
    return N.avg(r, off, g, k, fr)[0]
for label, g, inset, k, fr, share in (("today, 80 px into his park", N.TODAY, 80, 1, 6, 1.0),
                                      ("shape, 100 px in (the same share of the block)", N.ACROSS, 100, K["busker"], 5.4, .8),
                                      ("shape, 80 px in (the same px)", N.ACROSS, 80, K["busker"], 5.4, .8)):
    print("   %-48s near %5.1f  far %5.1f" % (label, park_pass(g, inset, 32, k, fr, share), park_pass(g, inset, 160, k, fr, share)))
