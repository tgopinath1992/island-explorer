#!/usr/bin/env python3
"""Makes every sound in the game. Original work, no samples used."""
import math, random, struct, wave, pathlib
R = 22050; OUT = pathlib.Path(__file__).resolve().parent.parent / "audio"; random.seed(15)
def write(name, s, peak=0.8):
    m = max(abs(x) for x in s) or 1
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in s))
def noise(n, cut):
    y = 0; o = []
    for _ in range(n): y += cut * (random.uniform(-1, 1) - y); o.append(y)
    return o
def bells(notes, d, gap, parts=((1,1),(2.01,.4),(3.9,.15))):
    n = int((d+gap*len(notes))*R); o = [0.0]*n
    for k, f in enumerate(notes):
        st = int(k*gap*R)
        for i in range(int(d*R)):
            if st+i < n: o[st+i] += sum(a*math.sin(2*math.pi*f*m*i/R) for m, a in parts)*math.exp(-i/R*(5/d))*min(1, i/80)
    return o
def sweep(d, f0, f1, hiss=0.3):
    n = int(d*R); ns = noise(n, .2); ph = 0; o = []
    for i in range(n):
        t = i/n; ph += 2*math.pi*f0*(f1/f0)**t/R
        o.append((math.sin(ph)*.6 + ns[i]*hiss*3)*math.sin(math.pi*t)**1.5)
    return o
def pad(name, chord, bells_at, secs=16, level=.5):
    """A quiet loop. Whole-number cycles keep the join silent."""
    L = secs*R; o = [0.0]*L
    for k, f in enumerate(chord):
        f = round(f*secs)/secs; lfo = k % 3 + 1
        for i in range(L): o[i] += (.5/(k+1))*math.sin(2*math.pi*f*i/R)*(.6+.4*math.sin(2*math.pi*lfo*i/L + k))
    for _ in range(12):
        st = random.randrange(L); f = random.choice(bells_at)
        for i in range(int(2.2*R)): o[(st+i) % L] += .08*math.sin(2*math.pi*f*i/R)*math.exp(-i/R*2.4)*min(1, i/300)
    write(name, o, level)

n = int(.34*R); ns = noise(n, .2)
write("oar", [ns[i]*3*math.sin(math.pi*i/n)**1.3*(1+.5*math.sin(i*.01)) + .25*math.sin(2*math.pi*(210+500*(i/n)**2)*i/R)*math.exp(-i/n*7) for i in range(n)], .42)
write("bell", bells([988], 1.0, .1, ((1,1),(2.76,.5),(5.4,.2))), .4)
write("found", bells([587, 740, 880, 1175], .7, .08), .55)
write("sea", bells([392, 523, 659, 784, 1047], 1.4, .14), .6)
n = int(.5*R); k = [0.0]*n
for st in (0, .14, .28):
    for i in range(int(.09*R)): k[int(st*R)+i] += random.uniform(-1, 1)*math.exp(-i/R*70) + .8*math.sin(2*math.pi*180*i/R)*math.exp(-i/R*50)
b = bells([659, 880], .5, .12); write("settle", [k[i] + (b[i]*.5 if i < len(b) else 0) for i in range(n)], .55)
n = int(1.4*R); ns = noise(n, .05)
write("storm", [ns[i]*6*math.exp(-i/n*2.6)*min(1, i/300)*(.6+.4*math.sin(i*.0021)) for i in range(n)], .6)
write("buy", bells([587, 880], .25, .06), .5)
write("good", bells([523, 659, 784, 1047], .9, .1), .6)
write("no", bells([220, 185], .25, .1, ((1,1),(2,.3))), .45)
L = 18*R; ns = noise(L+R, .06); o = []
for i in range(L):
    f = min(1, i/R); v = ns[i]*f + ns[L+i]*(1-f) if i < R else ns[i]
    o.append(v*(.45 + .55*(.5+.5*math.sin(2*math.pi*3*i/L))**2)*3)
for i in range(L):
    for h, a in ((98, .07), (147, .05), (196, .04)): o[i] += a*math.sin(2*math.pi*round(h*18)/18*i/R)*(.6+.4*math.sin(2*math.pi*2*i/L))
write("waves", o, .4)
