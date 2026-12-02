"""Texturas procedurais da Cena 1 (geradas com numpy + Pillow, sem fotos).
Cada função devolve um caminho de PNG. Tudo é determinístico (sementes fixas)."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_texturas")
os.makedirs(OUT, exist_ok=True)


def _noise(n, base, octaves=5, seed=0, aspect=(1, 1)):
    """Ruído fractal aproximadamente repetível (tileable)."""
    r = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        sx = max(2, int(base * aspect[0] * 2 ** o))
        sy = max(2, int(base * aspect[1] * 2 ** o))
        g = r.random((sy + 1, sx + 1)).astype(np.float32)
        g[-1, :] = g[0, :]
        g[:, -1] = g[:, 0]
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
        out += np.asarray(img, np.float32) / 255.0 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def _save(name, arr):
    arr = np.clip(arr, 0, 1)
    p = os.path.join(OUT, name + ".png")
    Image.fromarray((arr * 255).astype(np.uint8)).save(p)
    return p


def _rgb(c):
    return np.array(c, np.float32) / 255.0


def tacos_madeira(name="madeira_piso", base=(58, 32, 20), seed=1, n=1024, rows=8):
    """Assoalho de tacos compridos, com veios e juntas escuras."""
    r = np.random.default_rng(seed)
    img = np.zeros((n, n, 3), np.float32)
    grain = _noise(n, 3, 5, seed, aspect=(0.25, 6))
    fine = _noise(n, 40, 3, seed + 9)
    h = n // rows
    y = np.arange(n)[:, None]
    for row in range(rows):
        x0 = r.integers(0, n)
        cuts = sorted(r.choice(np.arange(n // 6, n), size=2, replace=False).tolist())
        bounds = [0] + [(c + x0) % n for c in cuts] + [n]
        bounds = sorted(set(bounds))
        for a, b in zip(bounds[:-1], bounds[1:]):
            tone = _rgb(base) * r.uniform(0.75, 1.25)
            sl = img[row * h:(row + 1) * h, a:b]
            g = grain[row * h:(row + 1) * h, a:b]
            veio = 0.5 + 0.5 * np.sin((g * 18 + y[row * h:(row + 1) * h] / h * 2.0) * np.pi)
            sl[:] = tone * (0.7 + 0.35 * veio[..., None]) * (0.9 + 0.2 * fine[row * h:(row + 1) * h, a:b, None])
            img[row * h:(row + 1) * h, max(0, a - 1):a + 1] *= 0.35
        img[row * h:row * h + 2] *= 0.3
    return _save(name, img)


def marmore(name="marmore", base=(205, 200, 194), veia=(95, 92, 90), seed=2, n=1024):
    t = _noise(n, 2, 6, seed)
    x = np.linspace(0, 1, n)[None, :]
    yy = np.linspace(0, 1, n)[:, None]
    v = np.abs(np.sin((x * 3 + yy * 2 + t * 4.5) * np.pi))
    veins = np.clip(1 - v * 14, 0, 1) ** 2
    soft = _noise(n, 6, 4, seed + 3)
    img = _rgb(base) * (0.92 + 0.12 * soft[..., None])
    img = img * (1 - veins[..., None] * 0.4) + _rgb(veia) * veins[..., None] * 0.4
    return _save(name, img)


def ladrilho(name="ladrilho_banho", base=(212, 214, 216), rejunte=(70, 72, 74), tiles=8, seed=3, n=1024):
    r = np.random.default_rng(seed)
    img = np.zeros((n, n, 3), np.float32)
    s = n // tiles
    nz = _noise(n, 8, 3, seed)
    for i in range(tiles):
        for j in range(tiles):
            img[i * s:(i + 1) * s, j * s:(j + 1) * s] = _rgb(base) * r.uniform(0.93, 1.04)
    img *= (0.95 + 0.08 * nz[..., None])
    for k in range(tiles):
        img[k * s:k * s + 4] = _rgb(rejunte)
        img[:, k * s:k * s + 4] = _rgb(rejunte)
    return _save(name, img)


def ardosia(name="ardosia_sacada", seed=4, n=1024):
    img = ladrilho(name + "_tmp", base=(48, 50, 56), rejunte=(18, 18, 20), tiles=4, seed=seed, n=n)
    a = np.asarray(Image.open(img), np.float32) / 255
    a *= (0.75 + 0.4 * _noise(n, 10, 5, seed + 1)[..., None])
    os.remove(img)
    return _save(name, a)


def papel_parede(name="papel_suite", base=(62, 20, 28), seed=5, n=1024):
    """Papel de parede adamascado, vinho escuro."""
    im = Image.new("RGB", (n, n), tuple(base))
    d = ImageDraw.Draw(im)
    light = tuple(int(c * 1.35) for c in base)
    step = n // 4
    for i in range(5):
        for j in range(5):
            cx = i * step + (step // 2 if j % 2 else 0)
            cy = j * step
            for k, s in enumerate((70, 48, 24)):
                col = light if k % 2 == 0 else tuple(base)
                d.polygon([(cx, cy - s * 1.6), (cx + s, cy), (cx, cy + s * 1.6), (cx - s, cy)], fill=col)
            d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=light)
    for x in range(0, n, step // 2):
        d.line([(x, 0), (x, n)], fill=tuple(int(c * 0.85) for c in base), width=3)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    a *= (0.88 + 0.2 * _noise(n, 12, 4, seed)[..., None])
    return _save(name, a)


def reboco(name, base, seed, n=512):
    a = _rgb(base) * (0.85 + 0.25 * _noise(n, 6, 5, seed)[..., None])
    return _save(name, a)


def painel_madeira(name="painel_escritorio", base=(45, 27, 16), seed=6, n=1024):
    r = np.random.default_rng(seed)
    g = _noise(n, 3, 5, seed, aspect=(6, 0.25))
    img = np.zeros((n, n, 3), np.float32)
    w = n // 6
    for k in range(6):
        tone = _rgb(base) * r.uniform(0.85, 1.15)
        sl = g[:, k * w:(k + 1) * w]
        veio = 0.5 + 0.5 * np.sin(sl * 22 * np.pi)
        img[:, k * w:(k + 1) * w] = tone * (0.75 + 0.3 * veio[..., None])
        img[:, k * w:k * w + 3] *= 0.4
    return _save(name, img)


def tapete_persa(name="tapete_persa", seed=7, n=1024):
    im = Image.new("RGB", (n, int(n * 0.7)), (95, 14, 18))
    d = ImageDraw.Draw(im)
    W, H = im.size
    navy, gold, cream = (22, 26, 52), (168, 120, 52), (196, 170, 130)
    for k, (m, col) in enumerate([(10, navy), (40, gold), (52, navy), (110, (95, 14, 18)), (120, gold)]):
        d.rectangle([m, m, W - m, H - m], outline=col, width=12 if k != 3 else 2)
    r = np.random.default_rng(seed)
    for i in range(70, W - 70, 34):
        d.ellipse([i, 22, i + 14, 36], fill=cream)
        d.ellipse([i, H - 36, i + 14, H - 22], fill=cream)
    cx, cy = W // 2, H // 2
    for s, col in [(230, navy), (180, gold), (140, (95, 14, 18)), (90, navy), (40, gold)]:
        d.polygon([(cx, cy - s * 0.8), (cx + s * 1.3, cy), (cx, cy + s * 0.8), (cx - s * 1.3, cy)], fill=col)
    for _ in range(300):
        x, y = r.integers(130, W - 130), r.integers(130, H - 130)
        d.ellipse([x, y, x + 6, y + 6], fill=[gold, cream, navy][r.integers(0, 3)])
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255
    a *= (0.75 + 0.3 * _noise(a.shape[1], 30, 3, seed)[: a.shape[0], :, None])
    return _save(name, a)


def aco_escovado(name="aco_escovado", seed=8, n=512):
    g = _noise(n, 2, 4, seed, aspect=(0.05, 40))
    a = np.stack([g * 0.25 + 0.55] * 3, -1)
    return _save(name, a)


def tela_cftv(name="tela_cftv", n=512):
    im = Image.new("RGB", (n, int(n * 0.62)), (10, 14, 16))
    d = ImageDraw.Draw(im)
    W, H = im.size
    r = np.random.default_rng(11)
    for i, (txt, cam) in enumerate([("CAM 1  HALL", "22:40:13"), ("CAM 2  SALA", "03:11:58"), ("CAM 3  ELEV", "03:12:04"), ("CAM 4  GAR", "03:12:04")]):
        x0, y0 = (i % 2) * W // 2, (i // 2) * H // 2
        base = r.integers(40, 70)
        for y in range(y0 + 2, y0 + H // 2 - 2):
            d.line([(x0 + 2, y), (x0 + W // 2 - 2, y)], fill=(base + r.integers(0, 15),) * 3)
        d.rectangle([x0 + 40, y0 + 40, x0 + 90, y0 + 140], fill=(25, 25, 25))
        if i == 0:
            d.ellipse([x0 + 120, y0 + 45, x0 + 140, y0 + 65], fill=(110, 105, 100))
            d.polygon([(x0 + 115, y0 + 140), (x0 + 145, y0 + 140), (x0 + 138, y0 + 66), (x0 + 122, y0 + 66)], fill=(80, 20, 28))
        d.text((x0 + 8, y0 + 6), txt, fill=(220, 220, 220))
        d.text((x0 + 8, y0 + H // 2 - 18), cam, fill=(220, 220, 220))
        d.rectangle([x0, y0, x0 + W // 2, y0 + H // 2], outline=(0, 0, 0), width=3)
    return _save(name, np.asarray(im, np.float32) / 255)


def quadro_elodie(name="quadro_elodie", seed=12):
    """Retrato de Élodie: uma mulher de costas, na chuva, com vestido vinho."""
    W, H = 600, 780
    r = np.random.default_rng(seed)
    yy = np.linspace(0, 1, H)[:, None, None]
    a = _rgb((22, 28, 52)) * (1 - yy) + _rgb((8, 9, 16)) * yy
    a = np.broadcast_to(a, (H, W, 3)).copy()
    gx, gy = np.meshgrid(np.arange(W), np.arange(H))
    glow = np.clip(1 - np.hypot(gx - 470, gy - 150) / 220, 0, 1) ** 2
    a += _rgb((210, 150, 80)) * glow[..., None] * 0.8
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    pal = [(35, 45, 80), (18, 22, 40), (60, 60, 90), (120, 95, 70), (12, 12, 20)]
    for _ in range(1200):  # pinceladas
        x, y = r.integers(0, W), r.integers(0, H)
        L = r.integers(8, 30)
        c = pal[r.integers(0, len(pal))]
        if np.hypot(x - 470, y - 150) < 160 and r.random() < 0.6:
            c = (190, 140, 80)
        d.line([(x, y), (x + r.integers(-10, 11), y + L)], fill=c, width=int(r.integers(5, 12)))
    d.rectangle([463, 150, 477, 780], fill=(20, 20, 24))  # poste
    d.polygon([(450, 140), (490, 140), (482, 165), (458, 165)], fill=(240, 200, 130))
    wine = (98, 12, 26)
    d.polygon([(255, 360), (345, 360), (395, 720), (205, 720)], fill=wine)  # vestido
    d.polygon([(262, 300), (338, 300), (348, 380), (252, 380)], fill=(85, 10, 22))
    d.ellipse([270, 215, 330, 290], fill=(14, 10, 10))  # cabeça e cabelo
    d.polygon([(268, 255), (332, 255), (342, 400), (258, 400)], fill=(14, 10, 10))
    d.line([(252, 320), (232, 470)], fill=(200, 180, 170), width=12)
    d.line([(348, 320), (368, 470)], fill=(200, 180, 170), width=12)
    for _ in range(500):  # reflexos na rua molhada e chuva
        x = r.integers(0, W)
        y = r.integers(690, H)
        d.line([(x, y), (x + r.integers(-20, 20), y)], fill=(r.integers(60, 200), r.integers(40, 140), r.integers(30, 90)), width=2)
    for _ in range(160):
        x, y = r.integers(0, W), r.integers(0, H)
        d.line([(x, y), (x - 4, y + 26)], fill=(150, 160, 190), width=1)
    im = im.filter(ImageFilter.GaussianBlur(2.2))
    d = ImageDraw.Draw(im)
    d.text((W - 110, H - 34), "Elodie  N.O.", fill=(150, 110, 70))
    return _save(name, np.asarray(im, np.float32) / 255)


def quadro_abstrato(name, seed):
    W, H = 400, 320
    r = np.random.default_rng(seed)
    base = tuple(int(v) for v in r.integers(10, 70, 3))
    im = Image.new("RGB", (W, H), base)
    d = ImageDraw.Draw(im)
    pal = [tuple(int(v) for v in r.integers(30, 220, 3)) for _ in range(4)]
    for _ in range(7):
        x, y = r.integers(0, W), r.integers(0, H)
        w, h = r.integers(60, 220), r.integers(40, 160)
        d.rectangle([x - w // 2, y - h // 2, x + w // 2, y + h // 2], fill=pal[r.integers(0, 4)])
    for _ in range(140):
        x, y = r.integers(0, W), r.integers(0, H)
        d.line([(x, y), (x + r.integers(-60, 60), y + r.integers(-12, 12))], fill=pal[r.integers(0, 4)], width=int(r.integers(6, 18)))
    im = im.filter(ImageFilter.GaussianBlur(3.0))
    return _save(name, np.asarray(im, np.float32) / 255)


def todas():
    return {
        "piso_suite": tacos_madeira("piso_suite", (60, 34, 22), 1),
        "piso_sala": tacos_madeira("piso_sala", (52, 30, 19), 2),
        "piso_escritorio": tacos_madeira("piso_escritorio", (44, 26, 16), 3, rows=10),
        "piso_hall": marmore("piso_hall"),
        "piso_banho": ladrilho("piso_banho"),
        "piso_sacada": ardosia("piso_sacada"),
        "parede_suite": papel_parede("parede_suite"),
        "parede_sala": reboco("parede_sala", (40, 52, 52), 21),
        "parede_escritorio": painel_madeira("parede_escritorio"),
        "parede_hall": marmore("parede_hall", (150, 145, 138), (70, 68, 66), 31),
        "parede_banho": marmore("parede_banho", (215, 212, 208), (120, 118, 116), 32),
        "parede_ext": reboco("parede_ext", (55, 52, 50), 22),
        "teto": reboco("teto", (32, 30, 32), 23),
        "tapete": tapete_persa(),
        "aco": aco_escovado(),
        "cftv": tela_cftv(),
        "elodie": quadro_elodie(),
        "abstrato": [quadro_abstrato("abstrato_%d" % i, 40 + i) for i in range(5)],
    }


if __name__ == "__main__":
    print(todas())
