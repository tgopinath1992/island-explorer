"""The 3D models of Island Explorer.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../addons/bt_engine/tools")
from models_common import *

bit(); star()
C, Si = math.cos, math.sin
free = lambda n, ao=.6: Model(n, ground=False, ao=ao)
mix = lambda a, b, t: tuple(x + (y - x) * min(max(t, 0), 1) for x, y in zip(lin(a), lin(b)))

# ---- six people, each one different ----
def human(name, skin, hair, top, pants, tall=1.0, wide=1.0, style='short', skirt=None, belt='#6a4428', shoes='#5a3a24', sleeve=None, extra=None):
    """A person about 1.55 high. Right hand is at (0.4, 0.62, 0.16)."""
    m = Model(name); w = wide
    for k in (-1, 1):
        j = leg(k, .56); m.tube([(.12 * k * w, .58, 0), (.125 * k * w, .32, .01), (.125 * k * w, .1, 0)], [.115 * w, .095, .08], pants, n=10, joint=j); m.ball((.095, .075, .16), (.13 * k * w, .07, .05), shoes, joint=j)
        a = leg(-k * .8, .98); m.tube([(.24 * k * w, 1.0, 0), (.35 * k * w, .82, .03), (.39 * k * w, .66, .12)], [.085, .075, .06], sleeve or top, n=9, joint=a); m.ball((.07, .075, .075), (.4 * k * w, .6, .16), skin, joint=a)
    m.blob([((0, .62, 0), (.22 * w, .14, .17 * w), pants), ((0, .8, .01), (.22 * w, .2, .17 * w), top), ((0, .97, 0), (.24 * w, .12, .15), top)], voxel=.04, ratio=.5, edge=.15); m.cyl(.225 * w, .05, (0, .64, 0), belt, n=18, sz=.82, bevel=.01); m.ball((.04, .035, .02), (0, .665, .19 * w), '#ffd24a', mat=METAL)
    if skirt: m.cyl(.34 * w, .42, (0, .26, 0), skirt, top=.21 * w, n=20, sz=.9)
    m.cyl(.07, .12, (0, 1.05, 0), skin, n=10); h = 1.32
    m.ball((.235, .25, .235), (0, h, 0), skin, n=3); m.ball((.035, .035, .04), (0, h - .02, .235), skin, n=2); [m.ball((.03, .05, .04), (.235 * k, h - .01, 0), skin, n=1) for k in (-1, 1)]
    for k in (-1, 1): m.ball((.04, .048, .02), (.085 * k, h + .035, .205), '#ffffff', mat=SHINY); m.ball((.027, .035, .02), (.083 * k, h + .033, .217), '#2a1a14', mat=SHINY); m.ball(.009, (.092 * k, h + .047, .236), '#ffffff', mat=GLOW, n=1); m.ball((.04, .01, .015), (.085 * k, h + .105, .212), hair, r=(0, 0, -10 * k), n=1); m.ball((.04, .03, .02), (.13 * k, h - .06, .185), mix(skin, '#ff6a5a', .35), n=1)
    m.tube([(-.055, h - .095, .212), (0, h - .115, .22), (.055, h - .095, .212)], .011, '#8a2a24', n=5)
    if style != 'bald': m.ball((.25, .22, .25), (0, h + .055, -.03), hair, n=3, cut=.12); m.ball((.243, .25, .15), (0, h + .0, -.115), hair, n=2)
    if style in ('short', 'boy'): [m.ball((.07, .05, .06), (x, h + .2, .15), hair, r=(20, 0, x * 120), n=1) for x in (-.12, -.04, .04, .12)]
    if style == 'braid': m.ball((.23, .06, .1), (0, h + .17, .15), hair, r=(24, 0, 8)); [m.ball((.075 - .006 * i, .08, .07), (.03 * Si(i * 3), h - .1 - i * .11, -.24 - .02 * i), hair) for i in range(5)]; m.ring(.045, .02, (0, h - .62, -.33), '#ff5a4a', r=(90, 0, 0), n=10, m=5)
    if style == 'bun': m.ball(.13, (0, h + .2, -.2), hair); m.ball((.23, .07, .12), (0, h + .16, .13), hair, r=(28, 0, 0)); m.ring(.07, .02, (0, h + .16, -.15), '#ffd24a', r=(50, 0, 0), n=12, m=5)
    if style == 'curly': [m.ball(.1, (.21 * C(i * 2.4) * q, h + .2 - .02 * i * (1 - q), .2 * Si(i * 2.4) * q - .04), hair, n=2) for i in range(14) for q in (.55 + .035 * i,)]
    if style == 'long': m.ball((.23, .07, .1), (0, h + .17, .14), hair, r=(24, 0, -8)); m.blob([((0, h - .1, -.16), (.24, .3, .12), hair), ((0, h - .32, -.17), (.2, .2, .09), hair)], voxel=.04, ratio=.5)
    extra and extra(m, h)
    for i, (pv, pf, col, mat, j, sh) in enumerate(m.parts):
        for v in pv: v.y *= tall
        m.parts[i] = (pv, pf, col, mat, (j[0], j[1], j[2] * tall, j[3]) if j else None, sh)
    return m
def captain(m, h):
    m.ball((.27, .1, .25), (0, h + .17, -.01), '#1f4a6a', cut=-.1); [m.poly([(-.3, 0), (0, .17), (.3, 0), (0, -.02)], .04, (0, h + .2, 0), '#1f4a6a', r=(a[0], a[1], 0), bevel=.015) or 1 for a in ((-16, 0), (-16, 130), (-16, 230))]; m.ball((.05, .05, .02), (0, h + .27, .1), '#ffd24a', mat=METAL)
    for k in (-1, 1): m.box((.07, .34, .03), (.1 * k, .64, .165), '#ffd88a', bevel=.01, r=(-4, 0, 0))
    m.tube([(.38, .6, .18), (.38, .62, .36)], [.035, .045], '#c8963a', n=10, mat=METAL, joint=leg(-.8, .98))
human('captain', '#c98a5a', '#3a1a10', '#1f9a98', '#3a3a5a', style='braid', shoes='#3a241a', extra=captain)
def old(m, h):
    m.blob([((0, h - .16, .15), (.17, .12, .09), '#f4f2ec'), ((0, h - .3, .15), (.12, .14, .08), '#f4f2ec'), ((0, h - .42, .14), (.06, .08, .05), '#f4f2ec')], voxel=.035, ratio=.5); [m.ring(.062, .012, (.085 * k, h + .035, .235), '#c8963a', n=14, m=5, mat=METAL) for k in (-1, 1)]
    m.ball((.26, .13, .26), (0, h + .17, -.02), '#a83a2a', cut=-.1); m.ball(.05, (0, h + .31, -.02), '#ffd88a'); m.box((.3, .2, .02), (.2, .56, .22), '#f2e2b8', bevel=.01, r=(-30, 0, 0)); m.cyl(.03, .32, (.36, .58, .2), '#e8cf98', r=(0, 0, 90), n=8)
human('navigator', '#f0c8a4', '#e8e6e0', '#6a4a8a', '#5a5048', tall=.96, wide=1.05, style='short', extra=old)
def cook(m, h):
    m.box((.34, .44, .04), (0, .4, .2), '#ffffff', bevel=.03); m.cyl(.2, .14, (0, h + .17, 0), '#ffffff', n=16); m.ball((.25, .13, .25), (0, h + .36, 0), '#ffffff', lumps=.14)
    [m.ball((.08, .03, .03), (.06 * k, h - .06, .235), '#2a1a14', r=(0, 0, -14 * k)) for k in (-1, 1)]; j = leg(-.8, .98); m.cyl(.02, .4, (.47, .5, .2), '#8a5a34', n=6, joint=j); m.ball((.07, .05, .07), (.47, .92, .2), '#9aa4b0', mat=METAL, joint=j)
human('cook', '#8a5432', '#1f1410', '#e8903a', '#4a5a6a', tall=.97, wide=1.32, style='short', extra=cook)
def builder(m, h):
    m.ring(.235, .03, (0, h + .12, -.01), '#ffb02a', r=(80, 0, 0), n=20, m=6); j = leg(-.8, .98); m.cyl(.022, .42, (.44, .48, .18), '#a87440', n=7, joint=j); m.box((.24, .1, .1), (.44, .88, .18), '#8a94a4', bevel=.02, mat=METAL, joint=j); m.box((.14, .1, .05), (-.16, .58, .18), '#8a5a2e', bevel=.02)
human('builder', '#5a3420', '#1a100c', '#d84a3a', '#3a5a8a', tall=1.1, wide=1.08, style='curly', extra=builder)
def boy(m, h): straw2(m, h); j = leg(-.8, .98); m.tube([(.4, .5, .1), (.42, .9, .3), (.44, 1.5, .6)], [.018, .014, .006], '#8a5a2e', n=6, joint=j); m.tube([(.44, 1.5, .6), (.44, 1.0, .72)], .004, '#ffffff', n=3, joint=j); m.ball((.04, .07, .025), (.44, .95, .72), '#ff8a3a', joint=j)
def straw2(m, h): m.cyl(.38, .035, (0, h + .13, -.01), '#e8c66a', n=22, bevel=.015, r=(-6, 0, 0)); m.ball((.24, .17, .24), (0, h + .14, -.02), '#f0d684', cut=0.0); m.ring(.235, .022, (0, h + .17, -.02), '#2f9a8a', r=(84, 0, 0), n=20, m=6)
human('fisher', '#e0a878', '#8a4a1e', '#ffe06a', '#3a9ac0', tall=.76, wide=.95, style='boy', shoes='#e0a878', extra=boy)
def trader(m, h): m.tube([(.2, 1.06, .1), (-.02, .86, .2), (-.22, .66, .14)], [.07, .09, .08], '#ffc03a', n=8); m.ball((.02, .02, .01), (0, h + .09, .225), '#d8201a', n=1); [m.ball(.022, (.245 * k, h - .08, .02), '#ffd24a', mat=METAL, n=1) for k in (-1, 1)]; j = leg(-.8, .98); m.cyl(.14, .15, (.46, .56, .2), '#c8934a', top=.19, n=14, joint=j); [m.ball(.07, (.46 + .08 * C(i * 2.1), .74, .2 + .08 * Si(i * 2.1)), c, joint=j, mat=SHINY) for i, c in enumerate(('#ff5a3a', '#ffb02a', '#8ad03a'))]
human('trader', '#a8683e', '#140c0a', '#b8286a', '#b8286a', style='bun', skirt=('#8a1a50', '#e04a8a'), belt='#ffc03a', extra=trader)

# ---- islands: a height for every point, painted by height ----
def isle(name, seed, sand, low, high, peak, tall=1.5, rock='#8a8078', wide=1.75, holes=0, bump=.22, ledge=None):
    m = Model(name, ground=False, ao=.7); R = random.Random(seed); f = [R.uniform(0, 6.28) for _ in range(6)]; cx, cz = R.uniform(-.3, .3), R.uniform(-.55, -.15)
    def coast(a): return wide * (1 + bump * .5 * Si(a * 2 + f[0]) + bump * .4 * Si(a * 3 + f[1]) + bump * .16 * Si(a * 7 + f[2]))
    def height(x, z):
        r = math.hypot(x, z); d = r / coast(math.atan2(x, z)); y = .34 * (1 - d ** 3) if d < 1 else -.5 * (d - 1)
        q = math.hypot(x - cx, z - cz) / (wide * .62); hill = max(0, 1 - q) ** 1.25 * tall * (1 + .16 * Si(x * 7 + f[3]) * C(z * 6 + f[4]))
        if holes and q < .2: hill = min(hill, tall * .68 - (.2 - q) * 2.2)
        return y + (hill if d < 1 else 0), d, q
    N, M = 72, 30; bm = bmesh.new(); rows, cols = [], []
    for j in range(M + 1):
        row = []; t = (j / M) * 1.5
        for i in range(N if j else 1):
            a = math.tau * i / N; c = coast(a); x, z = Si(a) * c * t, C(a) * c * t; y, d, q = height(x, z); row.append(bm.verts.new((x, y, z))); n = .07 * Si(x * 9 + f[5]) * C(z * 8)
            if y < .13 + n: k = mix('#7ae8dc', sand, (y + .28) * 4.5) if y < -.03 else lin(sand)
            elif y < .5 + n: k = mix(low, high, (y - .13) * 2.2)
            else: k = mix(high, rock, (y - .5 - n) * 2.6) if y < tall * .74 + n else lin(peak)
            if holes and q < .17: k = lin('#ff6a1a')
            cols.append(k)
        rows.append(row)
    for p, q in zip(rows, rows[1:]):
        for i in range(N):
            if len(p) == 1: bm.faces.new((p[0], q[i], q[(i + 1) % N]))
            else: bm.faces.new((p[i], q[i], q[(i + 1) % N], p[(i + 1) % N]))
    m._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), cols, MATTE, None, 44, raw=True); m.h = lambda x, z: height(x, z)[0]; m.peak = (cx, cz); return m
def green(m, pts, kind, s=1.0):
    for i, (x, z) in enumerate(pts):
        y = m.h(x, z) - .03; k = s * (.8 + .35 * ((i * 7) % 5) / 5)
        if kind == 'palm':
            a = i * 2.3; l = .12 * k; top = Vector((x + C(a) * l, y + .62 * k, z + Si(a) * l)); m.tube([(x, y, z), (x + C(a) * l * .3, y + .3 * k, z + Si(a) * l * .3), top], [.05 * k, .035 * k, .028 * k], '#9a7248', n=6)
            for j in range(7): b = j * .9 + i; q = lambda d, e: top + Vector((C(b) * d, e, Si(b) * d)) * k; m.tube([q(0, 0), q(.15, .07), q(.3, 0), q(.4, -.13)], [.02, .055 * k, .045 * k, .004], ('#2f8f3a', '#8ad04a'), n=5, joint=sway(1.5, y + .5 * k))
        if kind == 'pine': m.cyl(.03, .2 * k, (x, y, z), '#6a4a30', n=5, bevel=0); [m.cyl(r * k, .3 * k, (x, y + h * k, z), ('#1f5a44', '#4a9a6a'), top=.005, n=8, bevel=0) for r, h in ((.19, .12), (.14, .28), (.09, .43))]
        if kind == 'snow': m.cyl(.03, .2 * k, (x, y, z), '#6a4a40', n=5, bevel=0); [m.cyl(r * k, .3 * k, (x, y + h * k, z), ('#4a8a9a', '#ffffff'), top=.005, n=8, bevel=0) for r, h in ((.19, .12), (.14, .28), (.09, .43))]
        if kind == 'bush': m.ball((.16 * k, .14 * k, .16 * k), (x, y + .09 * k, z), ('#3a8a34', '#8ace5a'), lumps=.2, seed=i)
        if kind == 'tree': m.cyl(.035, .3 * k, (x, y, z), '#7a5132', n=6, bevel=0); m.ball((.22 * k, .2 * k, .22 * k), (x, y + .42 * k, z), ('#2f7a3a', '#7ac250'), lumps=.2, seed=i, joint=sway(.8, y + .2))
        if kind == 'shroom': m.tube([(x, y, z), (x + .03, y + .3 * k, z)], [.05 * k, .035 * k], '#e0d0ff', n=7); m.ball((.2 * k, .13 * k, .2 * k), (x + .03, y + .29 * k, z), (('#7a2ad8', '#ff8af0'), ('#2a5ad8', '#7af0ff'))[i % 2], cut=-.05, mat=SHINY); [m.ball(.025, (x + .03 + .13 * k * C(b), y + .36 * k, z + .13 * k * Si(b)), '#fff2a0', mat=GLOW, n=1) for b in (0, 2, 4)]
        if kind == 'rock': m.ball((.17 * k, .15 * k, .15 * k), (x, y + .04, z), s_rock, lumps=.3, seed=i)
        if kind == 'ice': m.cyl(.1 * k, .5 * k, (x, y - .05, z), ('#7ad0f0', '#f4ffff'), top=.01, n=5, bevel=0, r=(Si(i * 2) * 14, i * 50, C(i) * 14), mat=SHINY)
def ringed(n, r0, r1, seed, skip=(-.5, .5)):
    """Places round the island; the front stays free for houses and the pier."""
    R = random.Random(seed); o = []
    while len(o) < n:
        a = R.uniform(0, 6.28); r = R.uniform(r0, r1); d = (a + math.pi) % math.tau - math.pi
        if not skip[0] * 1.6 < d < skip[1] * 1.6 and all(math.hypot(Si(a) * r - x, C(a) * r - z) > .26 for x, z in o): o.append((Si(a) * r, C(a) * r))
    return o
s_rock = ('#77716c', '#aaa39a')
W1, W2 = ('#ffe6a8', '#3f9a3a', '#86c850'), ('#ffe0a0', '#58a83a', '#a8d85a')
m = isle('warm0', 1, *W1, '#b8b0a0', tall=1.75); green(m, ringed(10, .95, 1.4, 1), 'palm'); green(m, ringed(7, .7, 1.2, 2), 'bush')
px, pz = m.peak; P = [Vector((px + d * .12, m.h(px + d * .12, pz + d * .95) + .035, pz + d * .95)) for d in [i * .1 for i in range(1, 15)]]; m.tube(P, [.05] + [.085] * 12 + [.14], ('#4ac8f0', '#e8fbff'), n=6, mat=SHINY); m.ball((.3, .06, .2), P[-1], '#8ae4f8', mat=SHINY)
m = isle('warm1', 4, *W2, '#a8d85a', tall=.8, bump=.34); green(m, ringed(13, .5, 1.45, 5), 'palm', 1.1); green(m, ringed(8, .4, 1.3, 6), 'bush')
m = isle('mist0', 8, '#c8c0a8', '#2f6a4a', '#5a9a62', '#8a9aa0', tall=2.1, rock='#5f6e78'); green(m, ringed(16, .7, 1.35, 7), 'pine', 1.15); green(m, ringed(4, 1.2, 1.5, 8), 'rock')
m = isle('mist1', 11, '#c8c0a8', '#3a7a4a', '#6aa86a', '#7a8a90', tall=1.1, rock='#5f6e78', bump=.34); green(m, ringed(13, .4, 1.3, 9), 'pine', 1.2); green(m, ringed(4, .8, 1.3, 10), 'tree')
s_rock = ('#2a2428', '#5a4a4a')
m = isle('fire0', 15, '#4a4248', '#4a5a3a', '#6a5a4a', '#3a2c30', tall=2.3, rock='#4a383a', holes=1); green(m, ringed(7, 1.0, 1.4, 11), 'rock', 1.2); green(m, ringed(6, .9, 1.35, 12), 'palm', .9)
px, pz = m.peak; [m.tube([Vector((px + Si(a) * d, m.h(px + Si(a) * d, pz + C(a) * d) + .03, pz + C(a) * d)) for d in [.2 + i * .1 for i in range(n)]], [.05] * (n - 1) + [.02], '#ff7a1a', n=6, mat=GLOW) for a, n in ((.2, 8), (1.9, 5), (4.2, 6))]
m = isle('fire1', 19, '#5a5058', '#5a7a3a', '#8a9a4a', '#4a383a', tall=1.0, rock='#4a383a', bump=.34); green(m, ringed(8, .7, 1.4, 13), 'rock', 1.3); green(m, ringed(7, .6, 1.3, 14), 'tree')
m = isle('ice0', 23, '#dff2fa', '#eefaff', '#ffffff', '#ffffff', tall=2.0, rock='#8ac0dc'); green(m, ringed(9, .9, 1.4, 15), 'ice', 1.3); green(m, ringed(8, .7, 1.3, 16), 'snow')
m = isle('ice1', 27, '#dff2fa', '#eefaff', '#ffffff', '#c8ecfa', tall=.9, rock='#8ac0dc', bump=.34); green(m, ringed(12, .5, 1.35, 17), 'snow', 1.1); green(m, ringed(4, .9, 1.4, 18), 'ice', 1.1)
m = isle('moon0', 31, '#e8d8ff', '#4a3a8a', '#7a5ac8', '#c8a8ff', tall=1.8, rock='#4a4a8a'); green(m, ringed(12, .8, 1.4, 19), 'shroom', 1.25)
m = isle('moon1', 35, '#e8d8ff', '#3a5a9a', '#5a9ac8', '#a8e0ff', tall=.9, rock='#4a4a8a', bump=.34); green(m, ringed(14, .5, 1.4, 20), 'shroom', 1.1)
m = isle('home', 40, *W1, '#86c850', tall=.55, wide=1.5); green(m, ringed(7, .7, 1.2, 21), 'palm', 1.15); m.cyl(.22, .05, (.1, .5, .1), '#6a5a50', n=12); [m.tube([(.1 + .14 * C(a), .52, .1 + .14 * Si(a)), (.1 - .05 * C(a), .68, .1 - .05 * Si(a))], .025, '#8a5a34', n=5) for a in (0, 2.1, 4.2)]; m.cyl(.07, .2, (.1, .56, .1), '#ff8a2a', top=.005, n=7, mat=GLOW, bevel=0); m.roof((.62, .42, .7), (-.45, .36, -.05), ('#d8b06a', '#f0d28a')); m.tube([(.6, .3, -.3), (.6, 1.5, -.3)], .025, '#8a5a34', n=6); m.poly([(0, 0), (.5, -.12), (0, -.28)][::-1], .02, (.61, 1.47, -.3), '#ff5a4a', joint=sway(5, 1.2))
m = Model('arch', ground=False, ao=.8); G = [(-1.35, -.4, 0), (-1.3, .6, .05), (-1.05, 1.5, 0), (-.4, 2.15, 0), (.4, 2.15, 0), (1.05, 1.5, 0), (1.3, .6, .05), (1.35, -.4, 0)]
m.blob([(Vector(G[i]).lerp(Vector(G[i + 1]), f / 3), (.36 + .07 * Si(i * 3 + f * 2), .36, .4), '#8a8494' if (i + f) % 2 else '#a29aa8') for i in range(7) for f in range(3)] + [((1.35 * k, -.1, .1), (.6, .3, .55), '#6a6474') for k in (-1, 1)], voxel=.09, ratio=.4, edge=.8)
for i in range(7): a = math.radians(20 + i * 23.3); m.box((.16, .2, .05), (1.28 * C(a), 1.0 + 1.12 * Si(a) - .1, .42), '#6ff0ff', bevel=.03, mat=GLOW, r=(0, 0, math.degrees(a) - 90))
for i in range(8): a = math.radians(15 + i * 21); m.tube([(1.3 * C(a), 1.1 + 1.3 * Si(a), -.1), (1.32 * C(a) + .05, .7 + 1.3 * Si(a), .1)], [.06, .02], ('#3f8a3a', '#8aca5a'), n=5, joint=sway(1, .5))
m = free('gate', 0); m.cyl(1.0, .02, (0, 0, 0), '#9af4ff', r=(90, 0, 0), n=40, mat=GLOW, bevel=0)

# ---- boats: the front is +z, the water line y = 0 ----
def hull(m, long, wide, deep, color, rail, deck='#d8a868', bow=.4):
    N = 14; bm = bmesh.new(); rows = []
    for i in range(N + 1):
        t = i / N; z = -long / 2 + long * t; w = wide / 2 * (1 - max(0, (t - .45) / .55) ** 2.2) * (.78 + .22 * min(t / .25, 1)); up = deep * .55 + bow * max(0, t - .5) ** 2 * 2 + .12 * max(0, .3 - t); w = max(w, .015)
        rows.append([bm.verts.new(p) for p in ((w, up, z), (w * .96, 0, z), (w * .55, -deep * .42, z * .96), (0, -deep * .5, z * .94), (-w * .55, -deep * .42, z * .96), (-w * .96, 0, z), (-w, up, z))])
    for p, q in zip(rows, rows[1:]):
        for j in range(6): bm.faces.new((p[j], p[j + 1], q[j + 1], q[j]))
    bm.faces.new(rows[0][::-1]); bm.faces.new(rows[-1])
    P = [Vector(r[0].co) for r in rows]; Q = [Vector((-v.x, v.y, v.z)) for v in P]
    for p, q in zip(rows, rows[1:]): bm.faces.new((p[6], p[0], q[0], q[6]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); m._put(bm, (0, 0, 0), (0, 0, 0), (1, 1, 1), color, MATTE, None, 40, raw=True)
    for L in (P, Q): m.tube([v + Vector((0, .03, 0)) for v in L], .035, rail, n=6)
    m.poly([(v.x * .92, -v.z * .97) for v in P] + [(v.x * .92, -v.z * .97) for v in Q[::-1]], .02, (0, deep * .55 + .012, 0), deck, r=(90, 0, 0)); return deep * .55
def sail(m, w, h, at, color, belly=.22, stripe=None, top=.8):
    bm = bmesh.new(); g = []; cols = []; A, B = 8, 8
    for j in range(B + 1):
        v = j / B; row = []
        for i in range(A + 1): u = i / A * 2 - 1; row.append(bm.verts.new((u * w / 2 * (1 + (top - 1) * v), h * v, belly * (1 - u * u * .7) * math.sin(math.pi * (v * .85 + .1))))); cols.append(lin(stripe) if stripe and j in (3, 4) else lin(color))
        g.append(row)
    for p, q in zip(g, g[1:]):
        for i in range(A): bm.faces.new((p[i], p[i + 1], q[i + 1], q[i]))
    k = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:]); bmesh.ops.reverse_faces(bm, faces=[f for f in k['geom'] if isinstance(f, bmesh.types.BMFace)]); [setattr(v, 'co', v.co - Vector((0, 0, .02))) for v in k['geom'] if isinstance(v, bmesh.types.BMVert)]
    m._put(bm, at, (0, 0, 0), (1, 1, 1), cols + cols, MATTE, None, 180, raw=True)
def mast(m, x, z, y, h, r=.04): m.cyl(r, h, (x, y, z), '#8a5a34', top=r * .6, n=8)
def yard(m, z, y, w): m.tube([(-w / 2, y, z), (w / 2, y, z)], .025, '#8a5a34', n=6)
m = Model('boat0', ground=False); [m.cyl(.13, 1.9 - .1 * abs(i), (i * .24, .02, -.95 + .05 * abs(i)), ('#9a6a3a', '#c89a5a'), r=(90, 0, 0), n=10, bevel=.03) for i in range(-2, 3)]; [m.box((1.25, .07, .12), (0, .12, z), '#7a5230', bevel=.02) for z in (-.6, .6)]; mast(m, 0, .1, .15, 1.75); yard(m, .1, 1.75, 1.15); yard(m, .1, .68, 1.2); sail(m, 1.15, 1.07, (0, .68, .12), '#f4e6c0'); [m.box((.26, .24, .02), (x, y, .31), c, bevel=.02, r=(0, 0, r)) for x, y, c, r in ((.24, .95, '#d8a868', 12), (-.2, 1.25, '#c88a5a', -9))]; m.box((.3, .24, .3), (-.3, .15, -.55), '#b8803a', bevel=.03); m.cyl(.13, .26, (.3, .15, -.55), '#8a5a34', n=12)
m = Model('boat1', ground=False); y = hull(m, 2.1, .9, .5, ('#1f7a7a', '#3fc0b0'), '#f0d8a8'); mast(m, 0, .2, y, 1.75); yard(m, .2, 1.95, 1.0); yard(m, .2, .75, 1.1); sail(m, 1.1, 1.2, (0, .75, .22), '#fff4dc', stripe='#ff7a4a'); m.box((.7, .06, .2), (0, y + .08, -.35), '#b8803a', bevel=.02); m.box((.26, .2, .26), (0, y, -.8), '#b8803a', bevel=.03)
m = Model('boat2', ground=False); y = hull(m, 2.7, 1.05, .62, ('#8a3a2a', '#d8703a'), '#ffe0a0', bow=.55); mast(m, 0, .25, y, 2.2, .05); yard(m, .25, 2.4, 1.1); yard(m, .25, 1.0, 1.3); sail(m, 1.3, 1.4, (0, 1.0, .28), '#fff4dc', stripe='#2f9ac0', belly=.28); m.box((.62, .42, .6), (0, y, -.75), '#e8c890', bevel=.05); m.box((.74, .07, .72), (0, y + .42, -.75), '#a8482a', bevel=.03); [m.box((.02, .16, .18), (.32 * k, y + .14, -.75), '#8ae4ff', bevel=0, mat=WINDOW) for k in (-1, 1)]; m.tube([(0, y + .25, 1.25), (0, y + .5, 1.75)], [.04, .02], '#8a5a34', n=6)
m = Model('boat3', ground=False); y = hull(m, 3.3, 1.2, .78, ('#1f3f7a', '#3a7ac8'), '#ffd88a', bow=.7)
for z, h, w in ((.55, 2.2, 1.25), (-.6, 1.9, 1.05)): mast(m, 0, z, y, h + .3, .055); yard(m, z, y + h + .2, w * .8); yard(m, z, y + .75, w); sail(m, w, h - .55, (0, y + .75, z + .03), '#fff8e8', stripe='#ffb02a', belly=.3)
m.box((.8, .5, .6), (0, y, -1.2), '#e8c890', bevel=.05); m.box((.92, .08, .72), (0, y + .5, -1.2), '#8a3a2a', bevel=.03); [m.ball(.07, (.35 * k, y + .68, -1.45), '#ffe08a', mat=GLOW) for k in (-1, 1)]; m.tube([(0, y + .35, 1.5), (0, y + .7, 2.15)], [.05, .02], '#8a5a34', n=6)
m = Model('boat4', ground=False); y = hull(m, 4.1, 1.4, .95, ('#5a1f3a', '#b83a5a'), '#ffd24a', bow=.9); [m.box((.03, .14, .16), (k * .69, .18, z), '#ffd24a', bevel=.01) for k in (-1, 1) for z in (-1.1, -.6, -.1, .4)]
for z, h, w in ((1.05, 2.0, 1.2), (0, 2.7, 1.5), (-1.1, 2.0, 1.2)):
    mast(m, 0, z, y, h + .35, .06)
    for a, b, s in ((.65, .5, 1), (.65 + (h - .65) * .55, .38, .78)): yard(m, z, y + a, w * s); sail(m, w * s, (h - .65) * b + .05, (0, y + a, z + .03), '#fffaf0', stripe='#d8305a' if s == 1 else None, belly=.3)
    m.poly([(0, 0), (.45, -.1), (0, -.22)][::-1], .02, (0, y + h + .33, z), '#ffd24a', joint=sway(4, y + h))
m.box((1.0, .6, .8), (0, y, -1.55), '#f0d8a8', bevel=.05); m.box((1.12, .09, .95), (0, y + .6, -1.55), '#3a2a5a', bevel=.03); [m.ball(.08, (.42 * k, y + .8, -1.9), '#ffe08a', mat=GLOW) for k in (-1, 1)]; m.tube([(0, y + .5, 1.9), (0, y + .95, 2.7)], [.06, .02], '#8a5a34', n=6); m.blob([((0, y + .2, 2.0), (.1, .16, .12), '#ffd24a'), ((0, y + .4, 2.12), (.08, .09, .09), '#ffd24a')], voxel=.035, ratio=.5)
m = Model('trade', ground=False); y = hull(m, 1.1, .5, .3, ('#a8682a', '#e8a84a'), '#fff0c8'); mast(m, 0, .05, y, .95, .025); sail(m, .62, .6, (0, y + .25, .07), '#ffffff', belly=.12); m.box((.2, .16, .2), (0, y, -.3), '#b8803a', bevel=.02)

# ---- houses of the settlements ----
m = Model('hut'); m.cyl(.24, .3, (0, 0, 0), ('#c8985a', '#f0d09a'), n=12); m.cyl(.36, .34, (0, .27, 0), ('#a8742a', '#f0cc7a'), top=.02, n=12, bevel=.03); m.box((.13, .2, .04), (0, 0, .225), '#6a4024', bevel=.02)
m = Model('house'); m.box((.46, .34, .4), (0, 0, 0), '#fff0d8', bevel=.03); m.roof((.5, .28, .44), (0, .33, 0), ('#c83a2a', '#ff7a4a'), over=.05); m.box((.11, .2, .03), (.08, 0, .2), '#6a4024', bevel=.01); m.box((.11, .11, .03), (-.11, .13, .2), '#ffe08a', bevel=.01, mat=WINDOW); m.cyl(.04, .2, (.14, .45, -.08), '#a89a90', n=8)
m = Model('market'); m.box((.9, .22, .36), (0, 0, 0), '#c8934a', bevel=.03); [m.cyl(.025, .7, (.42 * k, 0, .2 * q), '#8a5a34', n=6) for k in (-1, 1) for q in (-1, 1)]; [m.box((.16, .04, .62), (-.4 + i * .16, .7 - .0, 0), ('#ff5a4a', '#ffffff')[i % 2], bevel=.01, r=(12, 0, 0)) for i in range(6)]; [m.ball(.075, (-.36 + i * .12, .28, .06 * (-1) ** i), c, mat=SHINY) for i, c in enumerate(('#ff8a2a', '#ffcf3a', '#8ad03a', '#e8403a', '#ffcf3a', '#a84ad8', '#ff8a2a'))]
m = Model('light'); m.cyl(.3, .14, (0, 0, 0), '#a8a0a0', n=18); [m.cyl(.24 - i * .025, .25, (0, .12 + i * .25, 0), ('#e83a3a', '#ffffff')[i % 2], top=.218 - i * .025, n=18, bevel=0) for i in range(5)]; m.cyl(.2, .05, (0, 1.36, 0), '#3a3a4a', n=16); m.cyl(.1, .2, (0, 1.41, 0), '#fff2a0', n=12, mat=GLOW); m.cyl(.17, .16, (0, 1.6, 0), '#c8282a', top=.01, n=14)
m = free('beam', 0); [m.poly([(0, -.03), (2.6 * k, -.26), (2.6 * k, .26), (0, .03)][::k], .02, (0, 0, 0), '#fff6c0', joint=rotor(0, 0, .5), mat=GLOW) for k in (-1, 1)]
m = Model('harbour', ground=False); m.box((.5, .07, 1.5), (0, .2, .75), ('#a8743a', '#d8a868'), bevel=.02); [m.cyl(.05, .6, (.22 * k, -.3, z), '#7a5230', n=8) for k in (-1, 1) for z in (.3, .85, 1.4)]; m.tube([(.2, .25, 1.2), (.2, .95, 1.2), (-.25, 1.1, 1.2)], [.05, .04, .03], '#e8a83a', n=6); m.tube([(-.25, 1.1, 1.2), (-.25, .7, 1.2)], .01, '#ffffff', n=3); m.box((.2, .18, .2), (-.25, .52, 1.2), '#b8803a', bevel=.02); m.box((.24, .2, .24), (-.1, .27, .5), '#c8934a', bevel=.02)
m = Model('pier', ground=False); m.box((.36, .05, .95), (0, .16, .48), ('#a8743a', '#d8a868'), bevel=.02); [m.cyl(.035, .5, (.16 * k, -.25, z), '#7a5230', n=7) for k in (-1, 1) for z in (.3, .85)]

# ---- what lies in the sea ----
m = free('reef', .6); [m.ball((.3, .1, .26), (.75 * C(i * 2.4) * (.3 + .1 * i), -.12, .75 * Si(i * 2.4) * (.3 + .1 * i)), c, lumps=.25, seed=i) for i, c in enumerate(('#ff7a9a', '#ffb04a', '#b85ae8', '#4ae0c0', '#ff6a5a', '#ffe06a', '#6a9aff'))]; [m.tube([(x, -.1, z), (x + .05, .15, z), (x - .03, .32, z + .03)], [.05, .04, .015], c, n=6, joint=sway(2, 0)) for x, z, c in ((.1, .1, '#ff5a7a'), (-.35, .2, '#ffa03a'), (.4, -.3, '#d86af0'), (-.1, -.4, '#ff8a6a'))]
m = free('rocks', .8); [m.ball((.3 * s, .5 * s, .28 * s), (x, .05, z), ('#5a5a66', '#a8a8b0'), lumps=.3, seed=i) for i, (x, z, s) in enumerate(((0, 0, 1.3), (.6, .2, .8), (-.5, .35, .9), (.2, -.55, .7), (-.6, -.35, .5)))]; [m.ring(.42 * s + .05, .03, (x, .02, z), '#ffffff', r=(90, 0, 0), n=20, m=5) for x, z, s in ((0, 0, 1.1), (.6, .2, .7), (-.5, .35, .75))]
m = free('wreck', .8); m.base = Matrix.Rotation(math.radians(24), 4, 'Z') @ Matrix.Rotation(math.radians(-16), 4, 'X'); hull(m, 2.0, .9, .6, ('#4a3a30', '#8a6a4a'), '#6a4a34', deck='#5a4434'); m.cyl(.05, 1.1, (0, .3, .1), '#6a4a34', top=.04, n=7); m.tube([(-.4, 1.1, .1), (.4, 1.0, .1)], .025, '#6a4a34', n=6); m.poly([(-.35, 0), (.3, .05), (.1, -.35), (-.02, -.2), (-.2, -.5)], .02, (0, 1.05, .12), '#d8ccb0', joint=sway(3, .5)); m.base = Matrix()
def swimmer(name, c, d, s, blow=False):
    m = free(name); m.blob([((0, 0, .3 * s), (.24 * s, .22 * s, .42 * s), c), ((0, 0, -.25 * s), (.18 * s, .17 * s, .4 * s), c), ((0, -.09 * s, .25 * s), (.19 * s, .15 * s, .4 * s), d)], voxel=.05 * s, ratio=.5, edge=.3); m.tube([(0, 0, -.5 * s), (0, .02, -.85 * s)], [.1 * s, .05 * s], c, joint=tail(.4, 0, -.3)); [m.ball((.2 * s, .025 * s, .1 * s), (.16 * s * k, .03, -.92 * s), c, r=(0, 30 * k, 0), joint=tail(.4, 0, -.3)) for k in (-1, 1)]; m.ball((.03 * s, .12 * s, .1 * s), (0, .24 * s, -.05 * s), c, r=(-35, 0, 0)); m.eyes(.17 * s, .04 * s, .52 * s, .03 * s); return m
m = swimmer('dolphin', '#5a8ab8', '#e8f4fa', 1.0); m.ball((.07, .05, .14), (0, -.02, .74), '#5a8ab8')
swimmer('whale', '#2f5a9a', '#dce8f0', 2.1)
m = free('turtle', .8); m.ball((.42, .22, .5), (0, 0, 0), ('#4a7a2a', '#a8c850'), cut=-.3, mat=SHINY); [m.cyl(.11, .04, (x, .22 * math.sqrt(1 - (x / .42) ** 2 - (z / .5) ** 2) - .01, z), ('#6a8a2a', '#d8d070'), n=6, r=(z * 40, 0, -x * 50), bevel=.01) for x, z in ((0, 0), (0, .25), (0, -.25), (.2, .1), (-.2, .1), (.2, -.16), (-.2, -.16))]; m.ball((.13, .12, .16), (0, .04, .6), '#9ac05a'); m.eyes(.08, .09, .69, .03); [m.ball((.3, .03, .12), (.48 * k, -.04, z), '#8ab04a', r=(0, r * k, -8 * k), joint=wing(k * .7, .3 * k, 0)) for k in (-1, 1) for z, r in ((.25, 30), (-.35, 50))]
m = free('bottle', .4); m.base = Matrix.Rotation(math.radians(-55), 4, 'Z'); m.lathe([(0, -.4), (.2, -.4), (.22, -.3), (.22, .15), (.08, .35), (.08, .6), (0, .6)], (0, 0, 0), ('#3a9a6a', '#a8f0c8'), n=18, mat=SHINY); m.cyl(.07, .16, (0, .55, 0), '#c8934a', n=10); m.cyl(.09, .42, (0, -.3, .15), '#fff2c8', n=10); m.base = Matrix()
m = free('buoy', .6); m.cyl(.42, .22, (0, -.1, 0), ('#c8281f', '#ff5a3a'), n=20, mat=SHINY); m.cyl(.26, .75, (0, .1, 0), '#ffffff', top=.1, n=12); m.cyl(.23, .2, (0, .28, 0), '#ff4a34', top=.18, n=12, bevel=0); m.ball(.12, (0, .95, 0), '#ffe06a', mat=GLOW)
m = free('chest', .8); m.ball((.75, .2, .62), (0, -.1, 0), '#ffe6a8', cut=-.3); m.box((.62, .32, .42), (0, .08, 0), ('#7a4a24', '#b8743a'), bevel=.03); m.box((.64, .05, .44), (0, .2, 0), '#ffd24a', bevel=.01, mat=METAL); m.cyl(.22, .62, (-.31, .42, -.16), ('#8a5428', '#c8843a'), r=(0, 0, -90), n=16); [m.ball(.06, (.22 * C(i * 2.4), .43, .05 + .12 * Si(i * 2.4)), '#ffd24a', mat=METAL, n=1) for i in range(8)]; m.box((.1, .12, .05), (0, .26, .21), '#ffe89a', bevel=.02, mat=METAL)
m = free('gull', .4); m.ball((.1, .1, .24), (0, 0, 0), '#ffffff'); m.ball(.085, (0, .07, .22), '#ffffff'); m.cyl(.03, .12, (0, .06, .29), '#ffb02a', r=(90, 0, 0), top=.004, n=6); m.eyes(.055, .1, .28, .014); [m.poly([(0, .08), (.5 * k, .05), (.78 * k, -.08), (.4 * k, -.1), (0, -.1)][::k], .025, (.07 * k, .04, 0), ('#ffffff', '#c8d4e0'), r=(90, 0, 0), joint=wing(k, .07 * k, .04)) for k in (-1, 1)]
m = free('puff', .35); m.blob([((0, 0, 0), (1.0, .62, .85), '#ffffff'), ((.85, -.08, .2), (.72, .45, .6), '#ffffff'), ((-.8, -.06, -.1), (.75, .48, .65), '#ffffff'), ((.1, .0, -.8), (.75, .46, .6), '#ffffff'), ((-.1, -.05, .8), (.7, .44, .55), '#ffffff')], voxel=.11, ratio=.35)
m = free('foam', 0); m.ball((.14, .03, .14), (0, 0, 0), '#ffffff', n=1)
m = free('berg', .4); m.ball((.5, .45, .42), (0, .1, 0), ('#7ad0f0', '#ffffff'), lumps=.35, seed=4, mat=SHINY)

# ---- goods: one small heap each ----
def goods(n, f): m = Model('g_' + n); f(m)
goods('coconut', lambda m: [m.ball(.24, p, ('#5a3a20', '#9a6a3a'), lumps=.05) for p in ((-.24, .22, 0), (.24, .22, .05), (0, .22, -.3), (0, .58, -.05))] + [m.ball((.25, .14, .25), (.1, .2, .5), '#7a4f2a', cut=-.9, r=(50, 0, 0)), m.ball((.2, .03, .2), (.1, .29, .58), '#ffffff', r=(50, 0, 0))])
goods('banana', lambda m: [m.tube([(x, .62, -.1), (x * 1.9, .42, .2), (x * 2.2, .12, .22), (x * 2.0, -.0, .1)], [.05, .12, .11, .02], ('#e8a81e', '#ffe45a'), n=8) for x in (-.2, -.07, .07, .2)] + [m.cyl(.07, .16, (0, .58, -.12), '#7a6a2a', n=8)])
goods('pepper', lambda m: [m.ball((.44, .34, .44), (0, .3, 0), ('#a87a44', '#e0b878')), m.ring(.25, .05, (0, .58, 0), '#c8965a', r=(90, 0, 0), n=18), m.ball((.24, .1, .24), (0, .58, 0), '#2a201c')] + [m.ball(.05, (.16 * C(i * 2.4), .66, .16 * Si(i * 2.4)), ('#3a2c24', '#c83a2a')[i % 3 == 0], n=1) for i in range(9)])
goods('pearl', lambda m: [m.ball((.5, .14, .42), (0, .14, 0), ('#c87aa8', '#ffd0e0'), lumps=.08), m.ball((.5, .1, .42), (0, .46, -.28), ('#ffd0e0', '#c87aa8'), r=(-62, 0, 0), lumps=.08), m.ball(.19, (0, .36, .08), ('#e0e8ff', '#ffffff'), n=3, mat=SHINY)])
goods('timber', lambda m: [(m.cyl(.15, 1.0, (x, y, -.5), ('#7a4f2a', '#a8743a'), r=(90, 0, 0), n=12), m.cyl(.11, .02, (x, y, .5), '#f0cf98', r=(90, 0, 0), n=12, bevel=0)) for x, y in ((-.3, .15), (0, .15), (.3, .15), (-.15, .41), (.15, .41), (0, .67))])
goods('salt', lambda m: [m.cyl(.46, .55, (0, 0, 0), ('#d8e4f0', '#ffffff'), top=.04, n=18, bevel=.04)] + [m.box((.13, .13, .13), (.42 * C(i * 2.1), 0, .42 * Si(i * 2.1)), '#eaf6ff', bevel=.02, r=(0, i * 40, 0), mat=SHINY) for i in range(6)])
goods('cocoa', lambda m: [m.ball((.17, .36, .17), (x, .3, z), c, r=(r, 0, q), lumps=.06) for x, z, r, q, c in ((-.2, 0, 20, 25, ('#a8481e', '#f0903a')), (.22, .05, -10, -30, ('#8a2a1a', '#d8602a')))] + [m.ball((.07, .05, .05), (.3 * C(i * 2.2), .05, .35 + .1 * Si(i * 2)), '#4a2414', n=1) for i in range(6)])
goods('clay', lambda m: [m.lathe([(0, 0), (.2, 0), (.36, .3), (.3, .55), (.17, .64), (.24, .74), (.17, .74), (.1, .62), (0, .6)], (0, 0, 0), ('#a8482a', '#f0905a'), n=20), m.ring(.365, .03, (0, .31, 0), '#fff0d0', r=(90, 0, 0), n=24, m=5)])
goods('wool', lambda m: [m.ball(.36, (0, .36, 0), ('#e8e0d0', '#ffffff'), lumps=.25, seed=3), m.ball(.24, (.42, .24, .1), ('#8ac8e8', '#d0f0ff'), lumps=.1, seed=2), m.ball(.22, (-.38, .22, .2), ('#e88aa8', '#ffd0dc'), lumps=.1, seed=5)])
goods('tea', lambda m: [m.ball((.34, .3, .34), (0, .3, 0), ('#2a7a5a', '#8ae0a8'), mat=SHINY), m.tube([(.3, .28, 0), (.48, .38, 0), (.56, .54, 0)], [.07, .05, .04], '#4aa87a', n=8), m.ring(.17, .035, (-.38, .34, 0), '#4aa87a', n=16), m.cyl(.16, .04, (0, .57, 0), '#4aa87a', n=14), m.ball(.05, (0, .65, 0), '#ffd24a')] + [m.ball((.12, .02, .05), (.15 * k, .04, .42), '#5aba4a', r=(0, 40 * k, 10)) for k in (-1, 1)])
goods('iron', lambda m: [m.box((.24, .17, .62), (x, y, 0), ('#5a6678', '#b8c4d4'), bevel=.03, taper=.8, mat=METAL, r=(0, r, 0)) for x, y, r in ((-.28, 0, 0), (0, 0, 0), (.28, 0, 0), (-.14, .18, 0), (.14, .18, 0), (0, .36, 8))])
goods('amber', lambda m: [m.ball((.3, .36, .26), (0, .34, 0), ('#d8680a', '#ffc84a'), n=1, mat=SHINY), m.ball((.17, .2, .16), (.38, .18, .1), ('#e8780a', '#ffd86a'), n=1, mat=SHINY), m.ball((.14, .16, .14), (-.34, .15, .15), ('#c8580a', '#ffb83a'), n=1, mat=SHINY), m.ball((.03, .05, .02), (.02, .4, .25), '#4a2410', n=1)])
goods('honey', lambda m: [m.lathe([(0, 0), (.3, 0), (.38, .12), (.38, .42), (.26, .56), (.28, .62), (0, .62)], (0, 0, 0), ('#e8900a', '#ffc83a'), n=20, mat=SHINY), m.cyl(.3, .08, (0, .61, 0), '#fff0c8', n=18), m.box((.34, .2, .02), (0, .16, .375), '#fff6e0', bevel=.02), m.cyl(.03, .5, (.1, .6, 0), '#a8743a', r=(0, 0, -25), n=6)])
goods('coin', lambda m: [m.cyl(.34, .1, (.03 * Si(i * 2), i * .1, .03 * C(i * 3)), '#ffc62e', n=22, mat=METAL, bevel=.025) for i in range(4)] + [m.cyl(.34, .1, (.3, .28, .33), '#ffd24a', r=(66, 20, 0), n=22, mat=METAL, bevel=.025)])

# ---- things for the cards ----
m = Model('c_oars'); [(m.tube([(-.55 * k, 0, 0), (.45 * k, 1.1, 0)], .045, '#c8934a', n=8), m.ball((.12, .3, .035), (.6 * k, 1.27, 0), '#ff6a4a', r=(0, 0, -42 * k))) for k in (-1, 1)]
m = Model('c_sail'); mast(m, 0, 0, 0, 1.5, .05); yard(m, 0, 1.4, 1.1); yard(m, 0, .35, 1.2); sail(m, 1.15, 1.05, (0, .35, .03), '#fff4dc', stripe='#ff7a4a', belly=.3)
m = Model('c_compass'); m.cyl(.6, .2, (0, 0, 0), ('#a8701e', '#ffd86a'), n=30, mat=METAL); m.cyl(.5, .03, (0, .19, 0), '#fff6e0', n=30, bevel=0); m.poly([(-.09, 0), (0, .42), (.09, 0)][::-1], .04, (0, .25, 0), '#e8302a', r=(-90, 20, 0)); m.poly([(-.09, 0), (0, -.42), (.09, 0)], .04, (0, .25, 0), '#2a4a7a', r=(-90, 20, 0)); m.ball(.05, (0, .27, 0), '#ffd24a', mat=METAL); m.ring(.13, .04, (0, .12, -.7), '#ffd86a', r=(90, 0, 0), n=16, mat=METAL)
m = Model('c_stars'); m.ball(.5, (0, .6, 0), ('#1a2a6a', '#4a5ad0'), n=3, mat=SHINY); [m.ball(.045, (.5 * C(a) * C(b), .6 + .5 * Si(b), .5 * Si(a) * C(b)), '#fff6b0', mat=GLOW, n=1) for a, b in ((1.5, .3), (1.1, .7), (1.9, .8), (1.3, -.2), (2.2, .1), (.8, .1), (1.7, 1.2), (.5, .6), (2.6, .6), (1.6, -.6))]; m.ring(.62, .035, (0, .6, 0), '#ffd24a', r=(70, 0, 20), n=32, mat=METAL); m.cyl(.3, .1, (0, 0, 0), '#8a5a34', n=18)
m = Model('c_wind'); m.blob([((0, .5, 0), (.45, .36, .35), '#ffffff'), ((.38, .42, 0), (.3, .24, .26), '#ffffff'), ((-.4, .42, 0), (.3, .25, .26), '#ffffff')], voxel=.05, ratio=.5); [m.tube([(-.5, y, .36), (.1, y + .03, .42), (.5, y, .4), (.62, y + .13, .38), (.5, y + .2, .36)], [.02, .045, .045, .04, .015], '#6ad0ff', n=7) for y in (.12, .34)]
m = Model('c_map'); m.box((1.1, .04, .8), (0, .0, 0), '#f2dca8', bevel=.02); [m.cyl(.07, .84, (.56 * k, .05, -.42), '#e0c080', r=(90, 0, 0), n=12) for k in (-1, 1)]; m.ball((.22, .03, .16), (-.15, .05, -.08), '#7ab84a', lumps=.3); m.ball((.13, .03, .1), (.28, .05, .18), '#7ab84a', lumps=.3); [m.box((.07, .02, .03), (-.05 + i * .1, .05, .05 + .05 * i), '#c8402a', bevel=0, r=(0, -25, 0)) for i in range(3)]; m.cyl(.1, .22, (.3, .06, -.2), ('#a8701e', '#ffd86a'), r=(0, 30, 70), n=12, mat=METAL); m.cyl(.13, .2, (.12, .12, -.1), '#ffd86a', r=(0, 30, 70), n=12, mat=METAL)
save(HERE + '/../assets/models.bin')
