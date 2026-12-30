"""Chỉnh màu tranh truyện chụp từ soi/tranh.tscn: bớt rực, tối viền, hạt phim. python3 tranh.py vao ra"""
import sys, glob, os, numpy as np
from PIL import Image, ImageFilter
rng = np.random.default_rng(3)
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    im = Image.open(f).convert('RGB').resize((1280, 720), 3); a = np.asarray(im).astype('f4') / 255
    glow = np.asarray(im.filter(ImageFilter.GaussianBlur(18))).astype('f4') / 255
    l = a @ np.array([.3, .59, .11], 'f4'); a = l[..., None] * .36 + a * .64
    a = 1 - (1 - a) * (1 - np.clip(glow - .35, 0, 1) * .35)
    a = np.clip(a, 0, 1) ** .92; a = a * a * (3 - 2 * a) * .45 + a * .55
    y, x = np.mgrid[-1:1:720j, -1:1:1280j]; v = 1 - .55 * np.clip((x * x * .7 + y * y * .8) - .25, 0, 1)
    g = rng.normal(0, 1, (720, 1280)); a = a * v[..., None] + (g * .012)[..., None]
    Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(sys.argv[2] + '/' + os.path.basename(f)[:-4] + '.jpg', quality=88)
