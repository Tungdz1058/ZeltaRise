# Vẽ mọi bề mặt của bản thử FPS bằng nhiễu lặp được (không dùng ảnh ngoài).
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as nd
R = np.random.default_rng(3067)
OUT = "tex/"

def noise(h, w, scale, seed=None, octv=5, gain=.55):
    r = np.random.default_rng(seed) if seed is not None else R
    out = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octv):
        s = max(1, scale / 2 ** o)
        n = r.standard_normal((h, w))
        n = nd.gaussian_filter(n, s, mode="wrap"); n /= n.std() + 1e-9
        out += n * amp; tot += amp; amp *= gain
    out /= tot
    return np.clip(out * .5 / 1.6 + .5, 0, 1)

def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, k): k = k[..., None] if np.ndim(k) == 2 else k; return a * (1 - k) + b * k
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.
def flat(h, w, c): return np.ones((h, w, 3)) * rgb(c)
def save(n, a): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(OUT + n + ".png")
def normal(n, hgt, k=4.0):
    dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * k; dy = (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)) * k
    v = np.dstack([-dx, dy, np.ones_like(hgt)]); v /= np.linalg.norm(v, axis=2, keepdims=True)
    save(n + "_n", v * .5 + .5)
def cracks(h, w, n, seed, width=1.2):
    r = np.random.default_rng(seed); im = Image.new("L", (w * 3, h * 3)); d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y, a = r.uniform(0, w), r.uniform(0, h), r.uniform(0, 6.28)
        pts = [(x, y)]
        for _ in range(int(r.integers(10, 40))):
            a += r.normal(0, .45); x += np.cos(a) * 9; y += np.sin(a) * 9; pts.append((x, y))
        for ox in (0, w, 2 * w):
            for oy in (0, h, 2 * h): d.line([(p[0] + ox, p[1] + oy) for p in pts], fill=255, width=int(max(1, width)))
    return np.asarray(im.crop((w, h, 2 * w, 2 * h)), float) / 255
def splat(h, w, n, seed, rmin, rmax, drip=False):
    r = np.random.default_rng(seed); m = np.zeros((h, w)); yy, xx = np.mgrid[0:h, 0:w]
    for _ in range(n):
        x, y, q = r.uniform(0, w), r.uniform(0, h), r.uniform(rmin, rmax)
        dx = (xx - x + w / 2) % w - w / 2; dy = (yy - y + h / 2) % h - h / 2
        m = np.maximum(m, 1 - np.hypot(dx, dy) / q)
    return np.clip(m, 0, 1)

def floor():
    n = 1024; big = noise(n, n, 120, 1); mid = noise(n, n, 24, 2); fine = noise(n, n, 2, 3, 3)
    c = mix(flat(n, n, "4a4844"), flat(n, n, "6d6860"), big) * (.78 + .44 * fine[..., None])
    c = mix(c, flat(n, n, "2c2a28"), step(.55, .8, mid) * .6)
    rust = step(.6, .78, noise(n, n, 50, 4)); c = mix(c, flat(n, n, "5a3a24") * (.7 + .6 * mid[..., None]), rust * .5)
    oil = step(.1, .4, splat(n, n, 9, 5, 40, 150) + (mid - .5) * .5); c = mix(c, flat(n, n, "17161a"), oil * .75)
    cr = nd.gaussian_filter(cracks(n, n, 16, 6, 2), .7); c *= 1 - cr[..., None] * .8
    seam = np.zeros((n, n)); seam[:5] = seam[-5:] = 1; seam[:, :5] = seam[:, -5:] = 1; seam[n // 2 - 4:n // 2 + 4] = 1; seam[:, n // 2 - 4:n // 2 + 4] = 1
    c *= 1 - seam[..., None] * .65
    blood = step(.15, .5, splat(n, n, 5, 7, 30, 120) + (noise(n, n, 10, 8) - .5) * .9); c = mix(c, flat(n, n, "2c0806"), blood * .8)
    save("floor", c)
    wet = np.maximum(step(.52, .62, noise(n, n, 90, 9)), oil); save("floor_r", np.repeat((.92 - .72 * wet - .1 * blood + .06 * fine)[..., None], 3, 2))
    normal("floor", (fine * .5 + mid * .6) * (1 - wet * .85) - cr * 1.2 - seam * 1.5, 1.6)

def wall():
    h, w = 1024, 1024; fine = noise(h, w, 2, 11, 3); mid = noise(h, w, 30, 12); yy = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    c = mix(flat(h, w, "5b5a55"), flat(h, w, "77736a"), noise(h, w, 100, 13)) * (.8 + .4 * fine[..., None])
    low = (yy > .68); edge = noise(h, w, 8, 14); paint = low & (edge > .36)
    c = np.where(paint[..., None], mix(flat(h, w, "3c4a41"), flat(h, w, "2b352f"), mid) * (.85 + .3 * fine[..., None]), c)
    st = noise(h, w, 3, 15, 2); st = nd.uniform_filter1d(st, 260, axis=0, mode="wrap"); st = (st - st.min()) / np.ptp(st)
    c = mix(c, flat(h, w, "1b1917"), step(.5, .95, st) * .75 * (.4 + .6 * yy)); c = mix(c, flat(h, w, "4a2a18"), step(.62, 1, np.roll(st, 300, 1)) * .55)
    cr = nd.gaussian_filter(cracks(h, w, 14, 16, 2), .6); c *= 1 - cr[..., None] * .75
    seam = np.zeros((h, w)); seam[:, :6] = seam[:, w // 2 - 3:w // 2 + 3] = 1; seam[int(h * .33) - 3:int(h * .33) + 3] = 1; c *= 1 - seam[..., None] * .6
    save("wall", c); normal("wall", fine * .5 + mid * .5 - cr - seam * 1.5 + paint * .25, 1.8)

def container(name, base, dark, seed, label):
    h, w = 640, 1024; x = np.arange(w); p = (x % 64) / 64.
    rib = step(.08, .22, p) - step(.58, .72, p); rib = np.ones((h, 1)) * rib; yy = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    fr = np.zeros((h, w)); fr[:44] = 1; fr[-52:] = 1; fr[:, :26] = 1; fr[:, -26:] = 1; rib = np.where(fr > 0, 1.15, rib)
    fine = noise(h, w, 2, seed, 3); mid = noise(h, w, 26, seed + 1); big = noise(h, w, 90, seed + 2)
    c = mix(flat(h, w, dark), flat(h, w, base), big) * (.8 + .35 * fine[..., None]) * (.72 + .3 * rib[..., None])
    im = Image.new("L", (w, h)); d = ImageDraw.Draw(im); f = ImageFont.truetype("/home/claude/zeltarise/tools/art2/vt.ttf", 150); g = ImageFont.truetype("/home/claude/zeltarise/tools/art2/vt.ttf", 64)
    d.text((90, 120), label[0], font=f, fill=255); d.text((720, 470), label[1], font=g, fill=255); d.rectangle((90, 285, 520, 300), fill=255)
    t = np.asarray(im, float) / 255 * step(.35, .5, noise(h, w, 7, seed + 3)); c = mix(c, flat(h, w, "b9b2a0") * (.6 + .4 * rib[..., None]), t * .62)
    ru = mid * .55 + noise(h, w, 8, seed + 4) * .3 + yy ** 3 * .28 + (1 - np.abs(rib - .5)) * .04; m = step(.5, .62, ru)
    st = nd.uniform_filter1d(m, 150, axis=0, origin=-70, mode="nearest"); c = mix(c, flat(h, w, "40210f"), step(.15, .9, st) * .55)
    c = mix(c, mix(flat(h, w, "38200f"), flat(h, w, "7a3f1a"), noise(h, w, 5, seed + 5)), m)
    b = step(.25, .6, splat(h, w, 2, seed + 6, 30, 90) + (noise(h, w, 9, seed + 7) - .5) * .8); bd = nd.uniform_filter1d(b, 120, axis=0, origin=-55, mode="nearest") * (noise(h, w, 3, seed + 8, 1) > .5)
    c = mix(c, flat(h, w, "33070a"), np.clip(b + bd * 1.2, 0, 1) * .85); save(name, c)
    save(name + "_r", np.repeat((.55 + .35 * m + .08 * fine)[..., None], 3, 2)); normal(name, rib * 5 + fine * .35 + m * .5 * noise(h, w, 3, seed + 9, 2), 1.5)

def door():
    h, w = 640, 512; fine = noise(h, w, 2, 61, 3); mid = noise(h, w, 26, 62); yy = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    H = np.zeros((h, w)); H[:40] = H[-40:] = 1; H[:, :26] = H[:, -26:] = 1; H[:, w // 2 - 5:w // 2 + 5] = -1
    for x in (110, 200, 312, 402): H[:, x - 7:x + 7] = 1.6
    for y in (150, 330, 500): H[y - 6:y + 6, 40:w - 40] += .6
    c = flat(h, w, "8a8a8a") * (.7 + .5 * fine[..., None]) * (.8 + .15 * np.clip(H, -1, 1.6)[..., None]); m = step(.5, .62, mid * .7 + yy ** 2 * .3)
    c = mix(c, mix(flat(h, w, "3c2413"), flat(h, w, "7c4a24"), noise(h, w, 5, 63)), m); save("door", c); normal("door", H * 3 + fine * .3 + m * .3, 1.4)

def wood():
    h, w = 512, 512; g = nd.gaussian_filter(np.random.default_rng(71).standard_normal((h, w)), (1, 40), mode="wrap"); g = (g - g.min()) / np.ptp(g); fine = noise(h, w, 2, 72, 3)
    c = mix(flat(h, w, "3d2a19"), flat(h, w, "77583a"), g) * (.75 + .4 * fine[..., None]); H = g * .7
    for i in range(0, h, 102): c[i:i + 6] *= .18; H[i:i + 6] = -2
    fr = np.zeros((h, w), bool); fr[:52] = fr[-52:] = True; fr[:, :52] = fr[:, -52:] = True; yy, xx = np.mgrid[0:h, 0:w]; dg = np.abs(yy - xx) < 34; fr |= dg
    g2 = nd.gaussian_filter(np.random.default_rng(73).standard_normal((h, w)), (12, 2), mode="wrap"); g2 = (g2 - g2.min()) / np.ptp(g2)
    c = np.where(fr[..., None], mix(flat(h, w, "4a3420"), flat(h, w, "8a6845"), g2) * (.8 + .3 * fine[..., None]), c); ed = fr ^ nd.binary_erosion(fr, iterations=4); c[ed] *= .3; H = np.where(fr, 2 + g2 * .5, H)
    st = step(.5, .8, noise(h, w, 40, 74)); c = mix(c, flat(h, w, "17110c"), st * .6); im = Image.new("L", (w, h)); ImageDraw.Draw(im).text((250, 80), "MD-07", font=ImageFont.truetype("/home/claude/zeltarise/tools/art2/vt.ttf", 90), fill=255)
    c = mix(c, flat(h, w, "1a1512"), np.asarray(im, float) / 255 * .8); save("wood", c); normal("wood", H, 1.6)

def barrel():
    h, w = 512, 512; fine = noise(h, w, 2, 81, 3); mid = noise(h, w, 24, 82); H = np.zeros((h, w))
    for y in (6, 170, 340, 500): H[max(0, y - 8):y + 8] = 1
    c = flat(h, w, "7a1f14") * (.7 + .5 * fine[..., None]); c[200:310] = c[200:310] * .3 + rgb("c9a23a") * .55; m = step(.48, .6, mid); c = mix(c, mix(flat(h, w, "2c180c"), flat(h, w, "70401e"), noise(h, w, 5, 83)), m); c *= (.75 + .35 * H[..., None]); save("barrel", c); normal("barrel", H * 3 + fine * .3 + m * .4, 1.5)

def small():
    h = w = 256; fine = noise(h, w, 1.5, 91, 3); sc = nd.gaussian_filter(np.random.default_rng(92).standard_normal((h, w)), (.6, 14), mode="wrap"); sc = step(1.3, 2.4, sc / sc.std())
    c = flat(h, w, "2a2c30") * (.75 + .5 * fine[..., None]); c = mix(c, flat(h, w, "8d8f94"), sc * .5); save("steel", c); normal("steel", fine * .4 - sc * .4, 1.0); save("steel_r", np.repeat((.38 + .25 * fine)[..., None], 3, 2))
    g = nd.gaussian_filter(np.random.default_rng(93).standard_normal((h, w)), (1.5, 22), mode="wrap"); g = (g - g.min()) / np.ptp(g); save("stock", mix(flat(h, w, "3a1f10"), flat(h, w, "7d4a26"), g) * (.8 + .3 * fine[..., None]))
    yy, xx = np.mgrid[0:h, 0:w]; wv = (np.sin(xx * .8) * np.sin(yy * .8) * .5 + .5); save("cloth", flat(h, w, "b07a24") * (.55 + .3 * wv[..., None]) * (.7 + .6 * noise(h, w, 20, 94)[..., None])); normal("cloth", wv * .6 + noise(h, w, 12, 95) * 3, 1.6)
    save("glove", flat(h, w, "26221e") * (.6 + .8 * noise(h, w, 4, 96)[..., None])); normal("glove", noise(h, w, 5, 96) * 3, 2)
    n = 512; f1 = noise(n, n, 18, 97); f2 = noise(n, n, 5, 98); fib = nd.gaussian_filter(np.random.default_rng(99).standard_normal((n, n)), (16, 1.4), mode="wrap"); fib = (fib - fib.min()) / np.ptp(fib)
    c = mix(flat(n, n, "4a0f0c"), flat(n, n, "9a4a38"), fib); c = mix(c, flat(n, n, "1c0605"), step(.5, .7, f1)); c = mix(c, flat(n, n, "a88f6c"), step(.66, .76, f2) * .7); save("flesh", c); normal("flesh", fib * 2 + f2 * 2, 2.2)

def decals():
    n = 256; yy, xx = np.mgrid[0:n, 0:n]; r = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
    for i in range(4):
        q = noise(n, n, 14, 110 + i); s = splat(n, n, 26, 120 + i, 4, 16) * (r < .92); core = step(.12, .34, (1 - r * 1.25) + (q - .5) * 1.7); a = np.clip(np.maximum(core, step(.1, .4, s) * (r < .9)), 0, 1) * step(1, .86, r)
        c = mix(flat(n, n, "250304"), flat(n, n, "5a0a0a"), noise(n, n, 8, 130 + i)); save("blood%d" % i, np.dstack([c, a * .94]))
    a = step(1, .3, r * 2.6) * 1.; c = flat(n, n, "050505"); ring = step(.5, .3, np.abs(r - .32) * 5); save("hole", np.dstack([mix(c, flat(n, n, "8a857c"), ring * .6), np.clip(np.maximum(a, ring * .7 * noise(n, n, 5, 140)), 0, 1)]))
    for i in range(3):
        th = np.arctan2(yy - n / 2, xx - n / 2); rr = np.random.default_rng(150 + i); k = sum(rr.uniform(.3, 1) * np.abs(np.cos((th - rr.uniform(0, 6.28)) * m / 2)) ** 30 for m in (3, 5, 4)); f = np.clip(1.15 - r * (1.7 / (0.45 + k)), 0, 1)
        c = mix(flat(n, n, "ff8a20"), flat(n, n, "fff6d0"), step(.2, .8, f)); save("flash%d" % i, np.dstack([c, step(0, .5, f)]))
    q = noise(n, n, 26, 160); save("smoke", np.dstack([np.ones((n, n, 3)), step(1, .1, r) * q * .9]))
    save("dot", np.dstack([np.ones((n, n, 3)), step(1, 0, r)]))

floor(); wall(); container("c_blue", "2f5a6b", "1e3a48", 200, ("MERIDIAN", "MD 3067")); container("c_red", "7a3020", "4c1c14", 220, ("DIRECT.", "KHO 01")); container("c_green", "3e5a3c", "26382a", 240, ("MERIDIAN", "LO 0419")); container("c_sand", "8a7146", "574626", 260, ("HANG NGUY HIEM"[:4] + " 13", "CAM MO")); door(); wood(); barrel(); small(); decals()
