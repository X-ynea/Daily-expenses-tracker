"""Génère l'icône de l'app (adaptative Android + anciennes tailles)."""
# Usage : python3 tool/make_icon.py android/app/src/main/res apercu.png
import os, sys
from PIL import Image, ImageDraw

CREAM = (247, 236, 220, 255)
FACE = (234, 226, 184, 255)      # smiley « content »
INK = (74, 59, 50, 255)
SAGE = (86, 99, 63, 255)
ON_SAGE = (247, 236, 220, 255)

S = 4  # sur-échantillonnage pour l'anticrénelage

def foreground(size, mono=False):
    """Calque avant sur une toile de 108 dp ; le dessin tient dans les 66 dp centraux."""
    W = size * S
    im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    u = W / 108  # 1 dp
    cx, cy, r = 54 * u, 53 * u, 25 * u
    ink = (0, 0, 0, 0) if mono else INK
    face = (255, 255, 255, 255) if mono else FACE
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=face)
    # yeux
    er = 2.6 * u
    for ex in (cx - 8.5 * u, cx + 8.5 * u):
        d.ellipse([ex - er, cy - 6 * u - er, ex + er, cy - 6 * u + er], fill=ink)
    # bouche : arc
    mw = 9.5 * u
    d.arc([cx - mw, cy - 6 * u, cx + mw, cy + 9 * u], start=25, end=155, fill=ink, width=int(3.2 * u))
    # pastille +
    bx, by, br = cx + 16 * u, cy + 16 * u, 9 * u
    ring = (0, 0, 0, 0) if mono else CREAM
    d.ellipse([bx - br - 2.5 * u, by - br - 2.5 * u, bx + br + 2.5 * u, by + br + 2.5 * u], fill=ring)
    d.ellipse([bx - br, by - br, bx + br, by + br], fill=(255, 255, 255, 255) if mono else SAGE)
    pw, pt = 4.8 * u, 1.45 * u
    plus = (0, 0, 0, 0) if mono else ON_SAGE
    d.rounded_rectangle([bx - pw, by - pt, bx + pw, by + pt], radius=pt, fill=plus)
    d.rounded_rectangle([bx - pt, by - pw, bx + pt, by + pw], radius=pt, fill=plus)
    return im.resize((size, size), Image.LANCZOS)

def legacy(size):
    """Icône classique : carré arrondi crème + dessin (zoomé un peu)."""
    W = size * S
    im = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle([0, 0, W - 1, W - 1], radius=W * 0.22, fill=CREAM)
    fg = foreground(int(size * 108 / 72) * S // S * S)
    fg = fg.resize((int(W * 108 / 72),) * 2, Image.LANCZOS)
    off = (W - fg.width) // 2
    im.alpha_composite(fg, (off, off))
    return im.resize((size, size), Image.LANCZOS)

res = sys.argv[1]
dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for name, f in dens.items():
    d = os.path.join(res, f'mipmap-{name}')
    os.makedirs(d, exist_ok=True)
    legacy(int(48 * f)).save(os.path.join(d, 'ic_launcher.png'))
    foreground(int(108 * f)).save(os.path.join(d, 'ic_launcher_foreground.png'))
    foreground(int(108 * f), mono=True).save(os.path.join(d, 'ic_launcher_monochrome.png'))
os.makedirs(os.path.join(res, 'mipmap-anydpi-v26'), exist_ok=True)
open(os.path.join(res, 'mipmap-anydpi-v26', 'ic_launcher.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
''')
open(os.path.join(res, 'values', 'ic_launcher_background.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#F7ECDC</color>
</resources>
''')

# Aperçu : icône ronde (masque adaptatif) et classique, sur fond de téléphone.
prev = Image.new('RGBA', (760, 360), (102, 116, 79, 255))
big = foreground(432).copy()
bg = Image.new('RGBA', (432, 432), CREAM); bg.alpha_composite(big)
mask = Image.new('L', (432, 432), 0); ImageDraw.Draw(mask).ellipse([0, 0, 431, 431], fill=255)
crop = bg.crop((72, 72, 360, 360)); m = mask.resize((432, 432)).crop((72, 72, 360, 360))
circle = Image.new('L', (288, 288), 0); ImageDraw.Draw(circle).ellipse([0, 0, 287, 287], fill=255)
prev.paste(crop, (40, 36), circle)
prev.alpha_composite(legacy(288), (432, 36))
prev.save(sys.argv[2])
