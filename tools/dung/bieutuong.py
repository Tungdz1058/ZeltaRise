"""Hoàn thiện biểu tượng: làm sáng súng và đồ chụp từ mô hình, vẽ biểu tượng kỹ năng và chữ tên game."""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
IN, OUT = sys.argv[1], sys.argv[2]
def lift(im, g, k=1.0, edge=0):
    a = np.asarray(im.convert('RGBA')).astype(float) / 255
    a[..., :3] = np.clip(a[..., :3] ** g * k, 0, 1)
    im = Image.fromarray((a * 255).astype('uint8'), 'RGBA')
    if edge:
        m = im.split()[3].filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: min(255, v * 2))
        b = Image.new('RGBA', im.size, (150, 165, 180, 0)); b.putalpha(m.point(lambda v: int(v * edge)))
        b.alpha_composite(im); im = b
    return im
lift(Image.open(IN + '/guns.png'), .62, 1.12, .55).save(OUT + '/guns.png')
for n in ['items', 'items6', 'items7', 'items8', 'items9', 'bag']:
    lift(Image.open(IN + f'/{n}.png'), .74, 1.0, .25).save(OUT + f'/{n}.png')
# kỹ năng: khiên, nhím điện, máy gây nhiễu, tia chớp, lửa, chạy
Z = 512
def cell(f):
    im = Image.new('RGBA', (Z, Z), (0, 0, 0, 0)); d = ImageDraw.Draw(im); f(d); return im.resize((128, 128), 3)
P = lambda l: [(x * Z, y * Z) for x, y in l]
def shield(d):
    o = [(.5, .06), (.86, .18), (.84, .56), (.70, .80), (.5, .95), (.30, .80), (.16, .56), (.14, .18)]
    d.polygon(P(o), fill=(240, 138, 60, 255))
    d.polygon(P([(.5 + (x - .5) * .80, .5 + (y - .5) * .80) for x, y in o]), fill=(38, 30, 24, 255))
    d.rectangle([.44 * Z, .24 * Z, .56 * Z, .74 * Z], fill=(255, 224, 190, 255)); d.rectangle([.28 * Z, .38 * Z, .72 * Z, .50 * Z], fill=(255, 224, 190, 255))
def spikes(d):
    for i in range(6):
        x = .10 + i * .137
        d.polygon(P([(x, .74), (x + .06, .28 + (i % 2) * .08), (x + .12, .74)]), fill=(200, 212, 222, 255))
    d.rounded_rectangle([.06 * Z, .72 * Z, .94 * Z, .86 * Z], 18, fill=(90, 104, 116, 255)); d.rectangle([.2 * Z, .77 * Z, .8 * Z, .81 * Z], fill=(63, 220, 230, 255))
def box(d):
    d.rounded_rectangle([.28 * Z, .38 * Z, .72 * Z, .94 * Z], 26, fill=(63, 193, 184, 255)); d.rounded_rectangle([.35 * Z, .46 * Z, .65 * Z, .64 * Z], 10, fill=(14, 34, 36, 255))
    d.line(P([(.5, .38), (.5, .18)]), fill=(200, 240, 238, 255), width=22); d.ellipse([.45 * Z, .10 * Z, .55 * Z, .20 * Z], fill=(255, 110, 90, 255))
    for r in (.17, .27):
        for a0 in (200, 300): d.arc([(.5 - r) * Z, (.15 - r) * Z, (.5 + r) * Z, (.15 + r) * Z], a0 if a0 > 250 else 180, (a0 + 60) if a0 > 250 else 240, fill=(200, 240, 238, 220), width=18)
    for i in range(3): d.ellipse([(.38 + i * .1) * Z, .74 * Z, (.43 + i * .1) * Z, .79 * Z], fill=(14, 34, 36, 255))
def bolt(d): d.polygon(P([(.60, .04), (.20, .56), (.46, .56), (.36, .96), (.82, .40), (.55, .40), (.74, .04)]), fill=(150, 232, 255, 255))
def flame(d):
    d.polygon(P([(.52, .03), (.60, .24), (.72, .16), (.74, .34), (.88, .50), (.84, .78), (.66, .96), (.34, .96), (.16, .78), (.14, .54), (.28, .38), (.32, .50), (.42, .34)]), fill=(224, 74, 52, 255))
    d.polygon(P([(.52, .42), (.68, .66), (.62, .90), (.40, .90), (.32, .72)]), fill=(255, 196, 96, 255))
def run(d):
    c = (240, 207, 74, 255)
    d.ellipse([.56 * Z, .06 * Z, .74 * Z, .24 * Z], fill=c)
    L = lambda p, w: d.line(P(p), fill=c, width=w, joint='curve')
    L([(.60, .28), (.46, .56)], 66); L([(.58, .32), (.76, .46), (.90, .40)], 34); L([(.56, .30), (.36, .32), (.28, .46)], 34)
    L([(.46, .56), (.66, .70), (.62, .94)], 42); L([(.46, .56), (.38, .78), (.16, .82)], 42)
    for y, w in ((.22, .16), (.40, .10), (.60, .18)): d.line(P([(.04, y), (.04 + w, y)]), fill=(240, 207, 74, 150), width=16)
o = Image.new('RGBA', (768, 128), (0, 0, 0, 0))
for i, f in enumerate([shield, spikes, box, bolt, flame, run]): o.paste(cell(f), (i * 128, 0))
o.save(OUT + '/skills.png')
# hàng ở xưởng: hộp cứu thương, giáp, lựu đạn, súng, máy phát, chữ thập, tiền, hòm tiền đội, lựu đạn lửa
bag = Image.open(OUT + '/bag.png'); it = Image.open(OUT + '/items.png'); g = Image.open(OUT + '/guns.png'); th = lift(Image.open(IN + '/them.png'), .7, 1.05, .25)
def cross(d): d.rounded_rectangle([.38 * Z, .12 * Z, .62 * Z, .88 * Z], 24, fill=(96, 220, 140, 255)); d.rounded_rectangle([.12 * Z, .38 * Z, .88 * Z, .62 * Z], 24, fill=(96, 220, 140, 255))
def coin(d):
    d.ellipse([.06 * Z, .06 * Z, .94 * Z, .94 * Z], fill=(150, 98, 28, 255)); d.ellipse([.10 * Z, .08 * Z, .90 * Z, .88 * Z], fill=(236, 178, 66, 255)); d.ellipse([.18 * Z, .16 * Z, .82 * Z, .80 * Z], fill=(190, 130, 40, 255))
    f = ImageFont.truetype('assets/font/ui.ttf', 300); d.text((.5 * Z, .47 * Z), 'P', font=f, fill=(255, 224, 140, 255), anchor='mm')
sq = lambda im, i: im.crop((i * 128, 0, i * 128 + 128, 128))
ak = Image.new('RGBA', (128, 128), (0, 0, 0, 0)); ak.alpha_composite(g.crop((0, 0, 360, 120)).resize((128, 43), 3), (0, 42))
o = Image.new('RGBA', (1152, 128), (0, 0, 0, 0))
for i, c in enumerate([sq(it, 1), sq(bag, 11), sq(bag, 8), ak, sq(th, 0), cell(cross), cell(coin), sq(th, 1), sq(bag, 18)]): o.paste(c, (i * 128, 0))
o.save(OUT + '/shop.png')
# tên game: chữ thép gỉ xước, chân chữ dính máu khô
W, H = 1476, 340
rng = np.random.default_rng(7)
def nz(sx, sy, seed):
    r = np.random.default_rng(seed).random((max(2, H // sy + 2), max(2, W // sx + 2)))
    return np.asarray(Image.fromarray((r * 255).astype('uint8')).resize((W, H), 3)).astype(float) / 255
ft = ImageFont.truetype('assets/font/ui.ttf', 318)
try: ft.set_variation_by_axes([700])
except Exception: pass
m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m); t = 'ZELTARISE'
w = [ft.getlength(c) for c in t]; gap = 22; x = (W - sum(w) - gap * (len(t) - 1)) / 2
for c, q in zip(t, w): d.text((x, -14), c, font=ft, fill=255); x += q + gap
a = np.asarray(m).astype(float) / 255
rust = np.asarray(Image.open(sys.argv[3]).convert('RGB').resize((W, W))).astype(float)[:H] / 255
n = nz(60, 60, 1) * .5 + nz(20, 20, 2) * .3 + nz(5, 5, 3) * .2
yy = np.linspace(0, 1, H)[:, None]
steel = np.stack([np.full_like(a, .66), np.full_like(a, .64), np.full_like(a, .60)], -1) * (.72 + .36 * nz(240, 3, 4))[..., None]
k = np.clip((n - .47) * 7, 0, 1)[..., None]
c = steel * (1 - k) + rust * 1.05 * k
bl = np.clip((yy * 1.6 - 1.05 + (n - .5) * 1.4) * 5, 0, 1)[..., None]
c = c * (1 - bl) + np.array([.34, .018, .014]) * (.6 + .8 * nz(9, 9, 5))[..., None] * bl
hole = np.clip((nz(7, 7, 6) * .6 + nz(24, 24, 8) * .4 - .69) * 14, 0, 1)
al = a * (1 - hole * .85)
em = np.asarray(m.filter(ImageFilter.GaussianBlur(2.2))).astype(float) / 255
gy = np.roll(em, 2, 0) - np.roll(em, -2, 0); c = np.clip(c - gy[..., None] * .55, 0, 1)
im = Image.fromarray((np.dstack([c, al]) * 255).astype('uint8'), 'RGBA')
sh = Image.new('RGBA', (W, H), (0, 0, 0, 0)); sh.putalpha(m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .8)))
sh.alpha_composite(im); sh.save(OUT + '/title.png')
