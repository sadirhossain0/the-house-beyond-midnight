"""UI frames for The House Beyond Midnight: gilt, lacquer and engraved brass, drawn to match the house.

Every frame is a 9-slice texture (the corners keep their ornament; the edges and middle stretch),
written to assets/ui/frames/. Drawn at 3x and downsampled, so the fine rules stay crisp.

  panel     menus and the dialogue box: ink-black lacquer, a double gilt rule, filigree corners
            with a small gem, a soft drop shadow
  card      toasts and small popups: one gilt rule with bracketed corners
  button / button_hover / button_pressed / button_disabled: lacquered bevel with a gilt edge
  plate     the speaker's nameplate: a pointed brass plaque
  pill      the interaction prompt: a rounded lozenge with gem ends
  ribbon    the objective in the top corner: a dark band that fades out, over a gilt rule
  crest     sits on the dialogue box's top edge: a small clock face at 11:59 between two scrolls
  paper     documents: aged laid paper with foxing and deckled, darkened edges

Run: python3 tools/textures/ui_frames.py
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'ui', 'frames')
S = 3   # supersampling

GOLD = (224, 184, 108)
GOLD_HI = (252, 228, 170)
GOLD_DIM = (150, 117, 68)
INK_TOP = (24, 23, 31)
INK_BOT = (9, 9, 13)
GEM = (120, 236, 206)

def canvas(w, h):
    return Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))

def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    w, h = img.size
    img.resize((w // S, h // S), Image.LANCZOS).save(os.path.join(OUT, name + '.png'), optimize=True)
    print('wrote', name)

def gradient_fill(size, top, bottom, alpha):
    w, h = size
    g = Image.new('RGBA', (1, h))
    for y in range(h):
        t = y / max(h - 1, 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (alpha,))
    return g.resize((w, h))

def rounded_mask(size, box, r):
    m = Image.new('L', size, 0)
    ImageDraw.Draw(m).rounded_rectangle(box, r, fill=255)
    return m

def shadow(img, box, r, blur, alpha):
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(box, r, fill=(0, 0, 0, alpha))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(blur)))

def body(img, box, r, top=INK_TOP, bottom=INK_BOT, alpha=238):
    x0, y0, x1, y1 = box
    fill = gradient_fill((x1 - x0, y1 - y0), top, bottom, alpha)
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    layer.paste(fill, (x0, y0))
    mask = rounded_mask(img.size, box, r)
    img.alpha_composite(Image.composite(layer, Image.new('RGBA', img.size, (0, 0, 0, 0)), mask))
    # a faint warm sheen along the top, as if lamplight catches the lacquer
    sheen = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sheen).rounded_rectangle((x0 + 3 * S, y0 + 2 * S, x1 - 3 * S, y0 + 10 * S), r, fill=(255, 210, 150, 22))
    img.alpha_composite(Image.composite(sheen.filter(ImageFilter.GaussianBlur(3 * S)), Image.new('RGBA', img.size, (0, 0, 0, 0)), mask))

def outline(img, box, r, color, width):
    ImageDraw.Draw(img).rounded_rectangle(box, r, outline=color + (255,), width=width)

def gem(d, cx, cy, rad):
    d.polygon([(cx, cy - rad), (cx + rad, cy), (cx, cy + rad), (cx - rad, cy)], fill=GOLD + (255,))
    r2 = rad * 0.55
    d.polygon([(cx, cy - r2), (cx + r2, cy), (cx, cy + r2), (cx - r2, cy)], fill=GEM + (255,))
    d.ellipse([cx - r2 * 0.35, cy - r2 * 0.6, cx + r2 * 0.05, cy - r2 * 0.2], fill=(235, 255, 248, 220))

def filigree_corner(size):
    """Top-left corner ornament: a quarter scroll joining the rules, a curl along each edge, a gem."""
    c = Image.new('RGBA', (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(c)
    w = max(1, int(2.2 * S))
    o = 12 * S        # where the outer rule runs
    # the quarter scroll, bowing into the panel
    d.arc([o + 5 * S, o + 5 * S, o + 34 * S, o + 34 * S], 180, 270, fill=GOLD + (255,), width=w)
    # curls along the top and left edges
    for horiz in (True, False):
        for k in range(26):
            t = k / 25.0
            a = math.pi * (0.5 + 1.6 * t)
            rr = (8 - 4.5 * t) * S
            cx, cy = (o + 30 * S, o + 7 * S) if horiz else (o + 7 * S, o + 30 * S)
            x = cx + math.cos(a) * rr * (1 if horiz else -1)
            y = cy + math.sin(a) * rr * (-1 if horiz else 1)
            if k: d.line([px, py, x, y], fill=GOLD + (255,), width=w)
            px, py = x, y
        # a tapering leaf beyond the curl
        if horiz: d.polygon([(o + 37 * S, o + 6 * S), (o + 48 * S, o + 5 * S), (o + 37 * S, o + 8 * S)], fill=GOLD_DIM + (255,))
        else: d.polygon([(o + 6 * S, o + 37 * S), (o + 5 * S, o + 48 * S), (o + 8 * S, o + 37 * S)], fill=GOLD_DIM + (255,))
    gem(d, o, o, 6 * S)
    return c

def place_corners(img, corner, inset=0):
    w, h = img.size
    cw = corner.size[0]
    img.alpha_composite(corner, (inset, inset))
    img.alpha_composite(corner.transpose(Image.FLIP_LEFT_RIGHT), (w - cw - inset, inset))
    img.alpha_composite(corner.transpose(Image.FLIP_TOP_BOTTOM), (inset, h - cw - inset))
    img.alpha_composite(corner.transpose(Image.ROTATE_180), (w - cw - inset, h - cw - inset))

def panel():
    W = H = 200
    img = canvas(W, H)
    box = (12 * S, 12 * S, (W - 12) * S, (H - 12) * S)
    shadow(img, (box[0] + 2 * S, box[1] + 5 * S, box[2] + 2 * S, box[3] + 6 * S), 10 * S, 7 * S, 170)
    body(img, box, 9 * S)
    outline(img, box, 9 * S, GOLD, int(2 * S))
    outline(img, (box[0] + 5 * S, box[1] + 5 * S, box[2] - 5 * S, box[3] - 5 * S), 6 * S, GOLD_DIM, max(1, int(1 * S)))
    place_corners(img, filigree_corner(60))
    save(img, 'panel')

def card():
    W, H = 140, 100
    img = canvas(W, H)
    box = (8 * S, 8 * S, (W - 8) * S, (H - 8) * S)
    shadow(img, (box[0] + 1 * S, box[1] + 4 * S, box[2] + 1 * S, box[3] + 5 * S), 7 * S, 5 * S, 150)
    body(img, box, 6 * S, alpha=228)
    outline(img, box, 6 * S, GOLD_DIM, max(1, int(1.2 * S)))
    d = ImageDraw.Draw(img)
    L = 14 * S; w = int(1.8 * S)
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        x = box[0] + 4 * S if sx == 0 else box[2] - 4 * S
        y = box[1] + 4 * S if sy == 0 else box[3] - 4 * S
        dx = L if sx == 0 else -L; dy = L if sy == 0 else -L
        d.line([x, y, x + dx, y], fill=GOLD + (255,), width=w)
        d.line([x, y, x, y + dy], fill=GOLD + (255,), width=w)
        d.ellipse([x - 2 * S, y - 2 * S, x + 2 * S, y + 2 * S], fill=GOLD_HI + (255,))
    save(img, 'card')

def button(name, top, bottom, border, bw, glow=0, inset_shadow=False, alpha=245):
    W, H = 110, 56
    img = canvas(W, H)
    box = (4 * S, 4 * S, (W - 4) * S, (H - 5) * S)
    shadow(img, (box[0], box[1] + 3 * S, box[2], box[3] + 3 * S), 6 * S, 3 * S, 120)
    body(img, box, 6 * S, top, bottom, alpha)
    if glow:
        g = Image.new('RGBA', img.size, (0, 0, 0, 0))
        ImageDraw.Draw(g).rounded_rectangle(box, 6 * S, outline=GOLD + (glow,), width=6 * S)
        mask = rounded_mask(img.size, box, 6 * S)
        img.alpha_composite(Image.composite(g.filter(ImageFilter.GaussianBlur(4 * S)), Image.new('RGBA', img.size, (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(img)
    if inset_shadow:
        d.line([box[0] + 6 * S, box[1] + 2 * S, box[2] - 6 * S, box[1] + 2 * S], fill=(0, 0, 0, 160), width=2 * S)
    else:   # bevel: a fine highlight under the top edge
        d.line([box[0] + 7 * S, box[1] + 2 * S, box[2] - 7 * S, box[1] + 2 * S], fill=GOLD_HI + (70,), width=S)
    outline(img, box, 6 * S, border, int(bw * S))
    save(img, name)

def plate():
    W, H = 120, 44
    img = canvas(W, H)
    pts = [(4, 22), (18, 5), (W - 18, 5), (W - 4, 22), (W - 18, 39), (18, 39)]
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon([(x * S, (y + 3) * S) for x, y in pts], fill=(0, 0, 0, 150))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3 * S)))
    mask = Image.new('L', img.size, 0); ImageDraw.Draw(mask).polygon([(x * S, y * S) for x, y in pts], fill=255)
    fill = gradient_fill(img.size, (44, 36, 28), (16, 13, 12), 250)
    img.alpha_composite(Image.composite(fill, Image.new('RGBA', img.size, (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(img)
    d.polygon([(x * S, y * S) for x, y in pts], outline=GOLD + (255,), width=int(1.6 * S))
    inner = [(9, 22), (20, 9), (W - 20, 9), (W - 9, 22), (W - 20, 35), (20, 35)]
    d.polygon([(x * S, y * S) for x, y in inner], outline=GOLD_DIM + (200,), width=S)
    for cx in (12, W - 12):
        d.ellipse([(cx - 2) * S, 20 * S, (cx + 2) * S, 24 * S], fill=GOLD_HI + (255,))
    save(img, 'plate')

def pill():
    W, H = 120, 60
    img = canvas(W, H)
    box = (6 * S, 7 * S, (W - 6) * S, (H - 9) * S)
    shadow(img, (box[0], box[1] + 3 * S, box[2], box[3] + 3 * S), 22 * S, 4 * S, 150)
    body(img, box, 22 * S, (20, 19, 26), (8, 8, 11), 225)
    outline(img, box, 22 * S, GOLD_DIM, int(1.3 * S))
    d = ImageDraw.Draw(img)
    cy = (box[1] + box[3]) // 2
    for cx in (box[0], box[2]): gem(d, cx, cy, 5 * S)
    save(img, 'pill')

def ribbon():
    W, H = 300, 90
    img = canvas(W, H)
    band = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
    for x in range(W * S):
        t = x / (W * S)
        a = int(190 * (1.0 - max(0.0, (t - 0.45) / 0.55)) ** 1.6)
        ImageDraw.Draw(band).line([x, 6 * S, x, (H - 14) * S], fill=(8, 8, 12, a))
    img.alpha_composite(band.filter(ImageFilter.GaussianBlur(4 * S)))
    d = ImageDraw.Draw(img)
    y = (H - 10) * S
    for x in range(14 * S, W * S, S):
        t = (x - 14 * S) / ((W - 14) * S)
        d.point((x, y), fill=GOLD + (int(255 * (1 - t) ** 1.3),))
        d.point((x, y + S), fill=GOLD_DIM + (int(160 * (1 - t) ** 1.3),))
    gem(d, 10 * S, y, 5 * S)
    save(img, 'ribbon')

def crest():
    W, H = 150, 44
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    cx, cy, r = W * S // 2, H * S // 2, 15 * S
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - r - 2 * S, cy - r + 1 * S, cx + r + 2 * S, cy + r + 4 * S], fill=(0, 0, 0, 170))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3 * S)))
    # scrolls either side
    w = int(1.6 * S)
    for side in (-1, 1):
        prev = None
        for k in range(40):
            t = k / 39.0
            x = cx + side * (r + 4 * S + t * 42 * S)
            yy = cy + math.sin(t * math.pi * 1.6) * 6 * S * (1 - t * 0.6)
            if prev: d.line([prev, (x, yy)], fill=GOLD + (255,), width=w)
            prev = (x, yy)
        ex, ey = prev
        d.arc([ex - 6 * S if side > 0 else ex - 6 * S, ey - 6 * S, ex + 6 * S, ey + 6 * S], 0, 360, fill=GOLD + (255,), width=w)
        d.ellipse([ex - 1.5 * S, ey - 1.5 * S, ex + 1.5 * S, ey + 1.5 * S], fill=GOLD_HI + (255,))
    # the clock face, stopped at 11:59
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(26, 22, 18, 255), outline=GOLD + (255,), width=int(2 * S))
    d.ellipse([cx - r + 4 * S, cy - r + 4 * S, cx + r - 4 * S, cy + r - 4 * S], outline=GOLD_DIM + (255,), width=S)
    for i in range(12):
        a = i / 12 * math.tau
        r0 = r - 3.5 * S; r1 = r - (6 if i % 3 == 0 else 5) * S
        d.line([cx + math.sin(a) * r0, cy - math.cos(a) * r0, cx + math.sin(a) * r1, cy - math.cos(a) * r1], fill=GOLD_HI + (255,), width=S)
    for a, ln, wd in ((-0.5236 + (59 / 60) * 0.5236 - 0.02, 0.5, 2), (-0.0175 * 1, 0.72, 1.3)):
        d.line([cx, cy, cx + math.sin(a) * r * ln, cy - math.cos(a) * r * ln], fill=GEM + (255,), width=int(wd * S))
    d.ellipse([cx - 2 * S, cy - 2 * S, cx + 2 * S, cy + 2 * S], fill=GOLD_HI + (255,))
    save(img, 'crest')

def paper():
    """Documents: laid paper gone the colour of weak tea, foxed, with deckled and darkened edges."""
    import numpy as np
    W = H = 420
    rng = np.random.default_rng(1891)
    def noise(scale, seed):
        g = np.random.default_rng(seed).random((scale, scale)).astype(np.float32)
        return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((W * S, H * S), Image.BICUBIC), np.float32) / 255.0
    n = noise(6, 1) * 0.5 + noise(18, 2) * 0.3 + noise(60, 3) * 0.2
    y, x = np.mgrid[0:H * S, 0:W * S].astype(np.float32)
    # the deckled edge: an irregular border, a little inside the image so the shadow fits
    edge = 14 * S + (noise(40, 4) - 0.5) * 9 * S
    d = np.minimum(np.minimum(x, W * S - 1 - x), np.minimum(y, H * S - 1 - y))
    inside = np.clip((d - edge) / (1.5 * S), 0, 1)
    burn = np.clip(1.0 - (d - edge) / (34 * S), 0, 1) ** 1.6          # darker towards the edges
    fox = np.clip((noise(90, 5) - 0.86) * 7, 0, 1) * 0.22 * np.clip(burn * 1.6 + 0.25, 0, 1)   # a few faint foxing spots, more near the edges
    base = np.array([232, 218, 188], np.float32)
    col = base[None, None, :] * (0.9 + 0.1 * n[..., None]) * (1 - 0.32 * burn[..., None])
    col = col * (1 - fox[..., None] * np.array([0.25, 0.35, 0.5]))
    # laid lines: the faint ribbing of handmade paper
    col *= (0.985 + 0.015 * np.sin(y / (2.2 * S)))[..., None]
    rgba = np.dstack([np.clip(col, 0, 255), inside * 255]).astype(np.uint8)
    sheet = Image.fromarray(rgba, 'RGBA')
    img = canvas(W, H)
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    sh.putalpha(Image.fromarray((inside * 150).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6 * S)))
    img.alpha_composite(sh, (3 * S, 6 * S))
    img.alpha_composite(sheet)
    save(img, 'paper')

if __name__ == '__main__':
    panel(); card(); plate(); pill(); ribbon(); crest(); paper()
    button('button', (36, 31, 32), (17, 15, 18), GOLD_DIM, 1.3)
    button('button_hover', (58, 47, 38), (26, 21, 20), GOLD, 1.8, glow=70)
    button('button_pressed', (20, 17, 16), (34, 28, 24), GOLD, 1.8, inset_shadow=True)
    button('button_disabled', (22, 21, 24), (14, 14, 16), (70, 64, 58), 1.0, alpha=170)
