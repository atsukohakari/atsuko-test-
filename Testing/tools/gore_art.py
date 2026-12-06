import math
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "Scripts", "_data", "gore")


def rng_for(seed):
    return np.random.default_rng(seed)


def grid_noise(n, cy, cx, rng):
    g = rng.random((cy, cx)).astype(np.float32)
    big = np.tile(g, (3, 3))
    img = Image.fromarray(big, mode="F").resize((n * 3, n * 3), Image.BICUBIC)
    a = np.asarray(img)[n:2 * n, n:2 * n]
    return a


def fbm(n, cells, octaves, rng, aspect=(1, 1), gain=0.5):
    total = np.zeros((n, n), np.float32)
    amp, norm = 1.0, 0.0
    for i in range(octaves):
        c = cells * (2 ** i)
        cy = max(1, int(c * aspect[0]))
        cx = max(1, int(c * aspect[1]))
        total += grid_noise(n, cy, cx, rng) * amp
        norm += amp
        amp *= gain
    total /= norm
    lo, hi = np.percentile(total, 1), np.percentile(total, 99)
    return np.clip((total - lo) / (hi - lo + 1e-6), 0, 1)


def sample(img, y, x):
    n0, n1 = img.shape
    y = np.mod(y, n0)
    x = np.mod(x, n1)
    y0 = np.floor(y).astype(int)
    x0 = np.floor(x).astype(int)
    fy = y - y0
    fx = x - x0
    y1 = (y0 + 1) % n0
    x1 = (x0 + 1) % n1
    a = img[y0, x0] * (1 - fx) + img[y0, x1] * fx
    b = img[y1, x0] * (1 - fx) + img[y1, x1] * fx
    return a * (1 - fy) + b * fy


def warp(img, wy, wx, strength):
    n = img.shape[0]
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    return sample(img, yy + (wy - 0.5) * strength, xx + (wx - 0.5) * strength)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(v, stops):
    v = np.clip(v, 0, 1)
    out = np.zeros(v.shape + (3,), np.float32)
    xs = [s[0] for s in stops]
    for ch in range(3):
        out[..., ch] = np.interp(v, xs, [s[1][ch] for s in stops])
    return out


def light(height, strength, spec_power, spec_amt, wet=None, tile=True):
    if tile:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5
    else:
        dy, dx = np.gradient(height)
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(height)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx, ny, nz = nx / ln, ny / ln, nz / ln
    L = np.array([-0.45, -0.55, 0.7])
    L = L / np.linalg.norm(L)
    H = L + np.array([0, 0, 1.0])
    H = H / np.linalg.norm(H)
    diff = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
    spec = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1) ** spec_power
    if wet is not None:
        spec = spec * wet
    return diff, spec * spec_amt


def voronoi(n, count, rng, tile=True):
    pts = rng.random((count, 2)) * n
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    f1 = np.full((n, n), 1e9, np.float32)
    f2 = np.full((n, n), 1e9, np.float32)
    idx = np.zeros((n, n), np.int32)
    offs = [(oy, ox) for oy in (-n, 0, n) for ox in (-n, 0, n)] if tile else [(0, 0)]
    for i, (py, px) in enumerate(pts):
        for oy, ox in offs:
            d = np.sqrt((yy - py - oy) ** 2 + (xx - px - ox) ** 2)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            idx = np.where(closer, i, idx)
            f1 = np.where(closer, d, f1)
    return f1, f2, idx


def blur(a, k):
    for _ in range(2):
        acc = np.zeros_like(a)
        for d in range(-k, k + 1):
            acc += np.roll(a, d, 0)
        a = acc / (2 * k + 1)
        acc = np.zeros_like(a)
        for d in range(-k, k + 1):
            acc += np.roll(a, d, 1)
        a = acc / (2 * k + 1)
    return a


def save_rgb(name, rgb):
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    img.save(os.path.join(OUT, name), optimize=True)


def save_rgba(name, rgb, alpha):
    a = np.clip(alpha * 255, 0, 255)
    arr = np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT, name), optimize=True)


def flesh():
    n = 256
    r = rng_for(11)
    wy = fbm(n, 3, 3, r)
    wx = fbm(n, 3, 3, r)
    fine = warp(fbm(n, 2, 4, r, aspect=(16, 1), gain=0.6), wy, wx, 26)
    mid = warp(fbm(n, 2, 3, r, aspect=(6, 1)), wy, wx, 30)
    lumps = fbm(n, 4, 4, r)
    height = 0.5 * fine + 0.3 * mid + 0.35 * lumps
    height = (height - height.min()) / (height.max() - height.min())
    base = ramp(height, [(0.0, (48, 2, 6)), (0.35, (96, 10, 16)), (0.6, (138, 22, 28)), (0.85, (172, 44, 48)), (1.0, (196, 72, 70))])
    fat = warp(fbm(n, 3, 4, r), wy, wx, 40)
    fm = smoothstep(0.74, 0.8, fat)
    fat_col = ramp(fbm(n, 8, 3, r), [(0, (196, 150, 96)), (1, (236, 206, 150))])
    base = base * (1 - fm[..., None]) + fat_col * fm[..., None]
    fasc = np.abs(mid - 0.5)
    fs = (1 - smoothstep(0.0, 0.025, fasc)) * smoothstep(0.55, 0.7, lumps) * 0.45
    base = base * (1 - fs[..., None]) + np.array([214, 190, 188]) * fs[..., None]
    crev = 1 - smoothstep(0.08, 0.3, height)
    base = base * (1 - 0.55 * crev[..., None]) + np.array([30, 0, 2]) * (0.55 * crev[..., None])
    wet = smoothstep(0.35, 0.75, fbm(n, 5, 3, r))
    diff, spec = light(height * 2.5, 6.0, 26, 150, wet)
    rgb = base * (0.62 + 0.5 * diff[..., None]) + spec[..., None] * np.array([1.0, 0.86, 0.86])
    save_rgb("flesh.png", rgb)


def bone():
    n = 128
    r = rng_for(23)
    low = fbm(n, 3, 3, r)
    streak = fbm(n, 2, 3, r, aspect=(1, 10))
    base = ramp(0.6 * low + 0.4 * streak, [(0, (196, 178, 146)), (0.5, (226, 214, 188)), (1, (242, 236, 220))])
    pores = fbm(n, 24, 2, r)
    pm = smoothstep(0.7, 0.85, pores) * 0.5
    base = base * (1 - pm[..., None]) + np.array([150, 128, 98]) * pm[..., None]
    v = np.linspace(0, 1, n)[:, None] * np.ones((1, n))
    ends = np.maximum(1 - smoothstep(0.0, 0.22, v), smoothstep(0.78, 1.0, v))
    blot = fbm(n, 5, 3, r)
    bm = np.clip(ends * (0.4 + 0.9 * blot) - 0.15, 0, 1)
    base = base * (1 - bm[..., None]) + np.array([118, 14, 18]) * bm[..., None]
    smear = smoothstep(0.86, 0.95, fbm(n, 6, 3, r)) * 0.5
    base = base * (1 - smear[..., None]) + np.array([132, 22, 24]) * smear[..., None]
    marrow = np.zeros((n, n), bool)
    marrow[:, int(n * 0.88):] = True
    mcol = ramp(fbm(n, 10, 3, r), [(0, (96, 10, 16)), (0.6, (150, 34, 34)), (1, (196, 96, 70))])
    base = np.where(marrow[..., None], mcol, base)
    height = 0.5 * low + 0.3 * pores + 0.3 * streak
    diff, spec = light(height, 3.0, 18, 70, smoothstep(0.3, 0.8, blot))
    rgb = base * (0.72 + 0.36 * diff[..., None]) + spec[..., None]
    save_rgb("bone.png", rgb)


def fat():
    n = 128
    r = rng_for(37)
    f1, f2, idx = voronoi(n, 46, r)
    edge = f2 - f1
    s_cell = np.clip(f1 / (0.5 * (f1 + f2) + 1e-6), 0, 1)
    dome = np.sqrt(np.clip(1 - s_cell ** 2, 0, 1))
    tint = fbm(n, 6, 3, r)
    base = ramp(tint, [(0, (214, 170, 104)), (0.5, (232, 196, 128)), (1, (244, 220, 164))])
    mem = 1 - smoothstep(0.0, 2.2, edge)
    base = base * (1 - mem[..., None]) + np.array([170, 70, 58]) * mem[..., None]
    blood = smoothstep(0.72, 0.86, fbm(n, 4, 3, r)) * 0.65
    base = base * (1 - blood[..., None]) + np.array([120, 10, 16]) * blood[..., None]
    height = dome * 0.8 + 0.2 * tint
    height = blur(height, 2)
    diff, spec = light(height * 2.2, 3.0, 16, 90)
    rgb = base * (0.66 + 0.42 * diff[..., None]) + spec[..., None]
    save_rgb("fat.png", rgb)


def gut():
    n = 128
    r = rng_for(41)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    folds = 0.5 + 0.5 * np.sin(xx * math.pi * 2 * 6 + (fbm(n, 3, 3, r) - 0.5) * 3)
    base = ramp(0.5 * folds + 0.5 * fbm(n, 4, 3, r), [(0, (176, 92, 92)), (0.5, (212, 136, 130)), (1, (236, 176, 166))])
    ves = np.abs(warp(fbm(n, 3, 4, r), fbm(n, 2, 2, r), fbm(n, 2, 2, r), 30) - 0.5)
    vm = (1 - smoothstep(0.0, 0.03, ves)) * 0.7
    base = base * (1 - vm[..., None]) + np.array([150, 24, 40]) * vm[..., None]
    blood = smoothstep(0.75, 0.88, fbm(n, 4, 3, r)) * 0.55
    base = base * (1 - blood[..., None]) + np.array([110, 6, 12]) * blood[..., None]
    diff, spec = light(folds * 1.2 + 0.2 * fbm(n, 8, 2, r), 4.0, 34, 170)
    rgb = base * (0.64 + 0.42 * diff[..., None]) + spec[..., None]
    save_rgb("gut.png", rgb)


def stump():
    n = 256
    r = rng_for(53)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    u = (xx + 0.5) / n - 0.5
    v = (yy + 0.5) / n - 0.5
    rad = np.maximum(np.abs(u), np.abs(v)) * 0.55 + np.sqrt(u * u + v * v) * 0.45
    jitter = (fbm(n, 5, 3, r) - 0.5) * 0.05
    rr = rad + jitter
    f1, f2, idx = voronoi(n, 70, r, tile=False)
    edge = f2 - f1
    cell = r.random(80)[np.clip(idx, 0, 79)]
    musc = ramp(0.55 * cell + 0.45 * fbm(n, 16, 2, r), [(0, (70, 4, 10)), (0.5, (118, 14, 22)), (1, (160, 34, 38))])
    peri = 1 - smoothstep(0.0, 2.0, edge)
    musc = musc * (1 - 0.7 * peri[..., None]) + np.array([196, 120, 118]) * (0.7 * peri[..., None])
    fat_col = ramp(fbm(n, 12, 3, r), [(0, (206, 160, 98)), (1, (240, 212, 150))])
    derm = np.array([230, 186, 170])
    fat_m = smoothstep(0.36, 0.385, rr)
    derm_m = smoothstep(0.445, 0.46, rr)
    rgb = musc * (1 - fat_m[..., None]) + fat_col * fat_m[..., None]
    rgb = rgb * (1 - derm_m[..., None]) + derm * derm_m[..., None]
    pool = smoothstep(0.6, 0.75, fbm(n, 4, 3, r)) * (1 - fat_m) * 0.7
    rgb = rgb * (1 - pool[..., None]) + np.array([70, 0, 5]) * pool[..., None]
    centre = (1 - smoothstep(0.05, 0.2, rr)) * 0.35
    rgb = rgb * (1 - centre[..., None])
    s_cell = np.clip(f1 / (0.5 * (f1 + f2) + 1e-6), 0, 1)
    fib = fbm(n, 24, 2, r)
    height = 0.35 * np.sqrt(np.clip(1 - s_cell ** 2, 0, 1)) * (1 - fat_m) + fib * 0.25 + fbm(n, 4, 3, r) * 0.4
    rgb = rgb * (0.85 + 0.3 * fib[..., None])
    wet = smoothstep(0.3, 0.7, fbm(n, 5, 2, r))
    diff, spec = light(height * 1.6, 3.0, 14, 95, wet, tile=False)
    rgb = rgb * (0.62 + 0.45 * diff[..., None]) + spec[..., None] * np.array([1.0, 0.85, 0.85])
    save_rgb("stump.png", rgb)


def blob_sdf(n, r, base_r, warp_amt, cells, sharp=1.0):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (xx + 0.5) / n * 2 - 1
    y = (yy + 0.5) / n * 2 - 1
    ang = np.arctan2(y, x)
    d = np.sqrt(x * x + y * y)
    wv = fbm(n, cells, 4, r)
    lobes = np.zeros_like(d)
    for _ in range(5):
        a0 = r.random() * math.pi * 2
        lobes += np.maximum(0, np.cos(ang - a0)) ** (6 * sharp) * r.uniform(0.04, 0.16)
    return base_r + lobes + (wv - 0.5) * warp_amt - d, x, y


def spines(n, r, x, y, count, r0, center_dir=None, spread=math.pi):
    field = np.full((n, n), -1.0, np.float32)
    for _ in range(count):
        a = r.random() * math.pi * 2 if center_dir is None else center_dir + r.uniform(-spread, spread)
        length = r.uniform(0.08, 0.42)
        width = r.uniform(0.008, 0.03)
        along = x * math.cos(a) + y * math.sin(a) - r0 * r.uniform(0.7, 1.0)
        across = -x * math.sin(a) + y * math.cos(a)
        t = np.clip(along / length, 0, 1)
        f = np.where((along > -0.05) & (along < length), width * (1 - t) ** 1.4 - np.abs(across), -1)
        field = np.maximum(field, f)
    return field


def mist(n, r, x, y, count, r0, r1):
    field = np.full((n, n), -1.0, np.float32)
    for _ in range(count):
        a = r.random() * math.pi * 2
        dist = r.uniform(r0, r1)
        size = r.uniform(0.003, 0.012)
        field = np.maximum(field, size - np.sqrt((x - math.cos(a) * dist) ** 2 + (y - math.sin(a) * dist) ** 2))
    return field


def droplets(n, r, x, y, count, center_dir=None, spread=math.pi):
    field = np.full((n, n), -1.0, np.float32)
    for _ in range(count):
        if center_dir is None:
            a = r.random() * math.pi * 2
        else:
            a = center_dir + r.uniform(-spread, spread)
        dist = r.uniform(0.35, 0.95) ** 0.8
        size = r.uniform(0.008, 0.055) * (1.15 - dist)
        cx, cy = math.cos(a) * dist, math.sin(a) * dist
        stretch = 1 + dist * r.uniform(0.5, 3.0)
        dx, dy = x - cx, y - cy
        along = dx * math.cos(a) + dy * math.sin(a)
        across = -dx * math.sin(a) + dy * math.cos(a)
        e = np.sqrt((along / stretch) ** 2 + across ** 2)
        field = np.maximum(field, size - e)
        if r.random() < 0.45:
            tail = size * 0.45
            t_along = along - size * stretch
            tm = (t_along > 0) & (t_along < size * stretch * 3)
            width = tail * (1 - np.clip(t_along / (size * stretch * 3 + 1e-6), 0, 1))
            field = np.maximum(field, np.where(tm, width - np.abs(across), -1))
    return field


def blood_color(n, r, sdf, depth_scale):
    inner = np.clip(sdf * depth_scale, 0, 1)
    tone = fbm(n, 6, 3, r)
    rgb = ramp(0.6 * inner + 0.4 * tone, [(0, (74, 0, 5)), (0.4, (108, 2, 9)), (0.8, (128, 6, 12)), (1, (140, 12, 16))])
    rim = (1 - smoothstep(0.0, 0.035, sdf)) * smoothstep(-0.01, 0.0, sdf)
    rgb = rgb * (1 - 0.45 * rim[..., None]) + np.array([46, 0, 3]) * (0.45 * rim[..., None])
    return rgb, inner


def splat(name, seed, directional=False):
    n = 256
    r = rng_for(seed)
    sdf, x, y = blob_sdf(n, r, 0.36, 0.22, 3)
    d = None
    if directional:
        d = r.random() * math.pi * 2
        ang = np.arctan2(y, x)
        sdf = sdf + np.maximum(0, np.cos(ang - d)) ** 3 * 0.22 - 0.05
    drops = droplets(n, r, x, y, 70 if directional else 46, d, 0.7 if directional else math.pi)
    sp = spines(n, r, x, y, 34 if directional else 26, 0.34, d, 0.6 if directional else math.pi)
    fine = mist(n, r, x, y, 160, 0.3, 0.98)
    field = np.maximum(np.maximum(sdf, drops), np.maximum(sp, fine))
    alpha = smoothstep(-0.004, 0.004, field) * 0.95
    rgb, inner = blood_color(n, r, field, 9)
    diff, spec = light(np.clip(field, 0, 0.015) * 60, 1.2, 60, 60, smoothstep(0.3, 0.7, fbm(n, 5, 2, r)), tile=False)
    rgb = rgb * (0.86 + 0.16 * diff[..., None]) + spec[..., None] * np.array([1.0, 0.8, 0.8]) * smoothstep(0.0, 0.02, field)[..., None]
    save_rgba(name, rgb, alpha)


def pool():
    n = 256
    r = rng_for(71)
    sdf, x, y = blob_sdf(n, r, 0.6, 0.2, 2, sharp=0.6)
    drops = droplets(n, r, x, y, 18)
    field = np.maximum(sdf, drops)
    edge = smoothstep(0.0, 0.05, field)
    alpha = smoothstep(-0.006, 0.006, field) * (0.78 + 0.2 * edge)
    tone = fbm(n, 4, 3, r)
    rgb = ramp(0.7 * edge + 0.3 * tone, [(0, (104, 4, 10)), (0.5, (62, 0, 5)), (1, (44, 0, 3))])
    rim = (1 - smoothstep(0.0, 0.02, field)) * smoothstep(-0.004, 0.0, field)
    rgb = rgb * (1 - 0.4 * rim[..., None]) + np.array([30, 0, 2]) * (0.4 * rim[..., None])
    gloss = np.exp(-(((x + 0.2) / 0.38) ** 2 + ((y + 0.25) / 0.12) ** 2)) * edge
    gloss2 = np.exp(-(((x - 0.15) / 0.16) ** 2 + ((y + 0.05) / 0.05) ** 2)) * edge
    rgb = rgb + gloss[..., None] * np.array([70, 44, 46]) + gloss2[..., None] * np.array([60, 40, 40])
    save_rgba("pool.png", rgb, alpha)


def wound():
    n = 128
    r = rng_for(83)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (xx + 0.5) / n * 2 - 1
    y = (yy + 0.5) / n * 2 - 1
    jag = (fbm(n, 6, 3, r) - 0.5) * 0.06
    env_s = np.sqrt(np.clip(1 - (y / 0.62) ** 2, 0, 1))
    env_l = np.sqrt(np.clip(1 - (y / 0.72) ** 2, 0, 1))
    slit = 0.07 * env_s + jag * env_s - np.abs(x) - (env_s <= 0) * 0.2
    lips = 0.16 * env_l + jag * 1.5 * env_l - np.abs(x) - (env_l <= 0) * 0.2
    halo = np.clip(1 - np.sqrt((x / 0.85) ** 2 + (y / 0.95) ** 2), 0, 1)
    tone = fbm(n, 5, 3, r)
    bruise = ramp(tone, [(0, (90, 30, 70)), (1, (130, 40, 60))])
    lipc = ramp(fbm(n, 10, 2, r), [(0, (120, 14, 22)), (1, (170, 40, 44))])
    dark = np.array([22, 0, 3])
    lm = smoothstep(-0.01, 0.01, lips)
    sm = smoothstep(-0.008, 0.008, slit)
    rgb = bruise * (1 - lm[..., None]) + lipc * lm[..., None]
    rgb = rgb * (1 - sm[..., None]) + dark * sm[..., None]
    alpha = np.maximum(halo ** 1.6 * 0.55 * (0.7 + 0.3 * tone), lm * 0.97)
    diff, spec = light(np.clip(lips, 0, 0.1) * 20 - sm * 1.5, 3.0, 30, 120, None, tile=False)
    rgb = rgb * (0.75 + 0.3 * diff[..., None]) + spec[..., None] * lm[..., None]
    save_rgba("wound.png", rgb, alpha)


def gash():
    n = 128
    r = rng_for(97)
    sdf, x, y = blob_sdf(n, r, 0.42, 0.3, 4, sharp=1.4)
    tone = fbm(n, 8, 3, r)
    flesh_c = ramp(tone, [(0, (64, 2, 8)), (0.5, (120, 16, 22)), (1, (168, 44, 44))])
    torn = smoothstep(-0.07, -0.0, sdf) * (1 - smoothstep(0.0, 0.05, sdf))
    skin = np.array([220, 170, 150])
    hole = smoothstep(-0.005, 0.005, sdf)
    rgb = skin * (1 - hole[..., None]) + flesh_c * hole[..., None]
    edge = (1 - smoothstep(0.0, 0.04, np.abs(sdf + 0.01)))
    rgb = rgb * (1 - 0.5 * edge[..., None]) + np.array([196, 90, 90]) * (0.5 * edge[..., None])
    deep = smoothstep(0.08, 0.3, sdf) * 0.55
    rgb = rgb * (1 - deep[..., None])
    halo = np.clip(1 - np.sqrt(x * x + y * y), 0, 1)
    bru = ramp(fbm(n, 5, 2, r), [(0, (96, 36, 80)), (1, (120, 50, 60))])
    outside = 1 - smoothstep(-0.07, -0.0, sdf)
    rgb = rgb * (1 - outside[..., None]) + bru * outside[..., None]
    alpha = np.maximum(smoothstep(-0.07, -0.02, sdf) * 0.98, halo ** 1.5 * 0.5 * outside)
    diff, spec = light(np.clip(sdf, -0.05, 0.2) * 15 + tone * 0.3, 3.0, 28, 130, None, tile=False)
    rgb = rgb * (0.7 + 0.35 * diff[..., None]) + spec[..., None] * hole[..., None]
    save_rgba("gash.png", rgb, alpha)


def bruise_tex():
    n = 128
    r = rng_for(101)
    sdf, x, y = blob_sdf(n, r, 0.55, 0.35, 3, sharp=0.5)
    core = np.clip(sdf * 2.2, 0, 1)
    tone = fbm(n, 6, 3, r)
    rgb = ramp(core * 0.8 + tone * 0.2, [(0, (140, 128, 64)), (0.25, (128, 70, 80)), (0.6, (88, 32, 92)), (1, (58, 18, 64))])
    alpha = smoothstep(-0.05, 0.25, sdf) * (0.45 + 0.4 * core) * (0.75 + 0.25 * tone)
    save_rgba("bruise.png", rgb, alpha)


def drip():
    w, h = 64, 256
    r = rng_for(113)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    field = np.full((h, w), -1.0, np.float32)
    shine = np.zeros((h, w), np.float32)
    for i in range(4):
        cx = r.uniform(10, w - 10)
        width = r.uniform(3.5, 8.5)
        length = r.uniform(0.45, 0.95) * h
        sway = r.uniform(-4, 4)
        path = cx + sway * np.sin(yy / h * r.uniform(2, 5))
        taper = width * (1 - 0.45 * np.clip(yy / length, 0, 1))
        body = np.where(yy < length, taper - np.abs(xx - path), -1)
        ty = yy - length
        bulb = width * 1.25 - np.sqrt((xx - path) ** 2 + (np.where(ty < 0, ty * 0.6, ty)) ** 2)
        field = np.maximum(field, np.maximum(body, bulb))
        shine = np.maximum(shine, 0.6 * np.exp(-((xx - path + taper * 0.35) ** 2) / 1.5) * (yy < length + width))
    edge_y = 10 + 8 * fbm(64, 4, 2, r)[0][np.clip((xx / w * 63).astype(int), 0, 63)]
    field = np.maximum(field, (edge_y - yy) * 0.8)
    alpha = smoothstep(-0.8, 0.8, field) * 0.97
    tone = np.clip(field / 8, 0, 1)
    rgb = ramp(tone, [(0, (60, 0, 4)), (1, (122, 4, 12))])
    rgb = rgb + shine[..., None] * np.array([70, 40, 40])
    save_rgba("drip.png", rgb, alpha)


def fmt(v):
    s = "%.3f" % v
    if s in ("-0.000", "0.000"):
        return "0"
    s = s.rstrip("0").rstrip(".")
    return s


def write_mesh(name, verts, normals, uvs, faces):
    lines = []
    for f in faces:
        for i in f:
            p, nn, t = verts[i], normals[i], uvs[i]
            lines.append("[%s,%s,%s][%s,%s,%s][%s,%s,0]" % (fmt(p[0]), fmt(p[1]), fmt(p[2]), fmt(nn[0]), fmt(nn[1]), fmt(nn[2]), fmt(t[0]), fmt(1 - t[1])))
    data = "version 1.01\n%d\n%s\n" % (len(faces), "".join(lines))
    with open(os.path.join(OUT, name), "w", newline="\n") as fh:
        fh.write(data)


def normalize(verts):
    lo = verts.min(0)
    hi = verts.max(0)
    return (verts - (lo + hi) / 2) / np.maximum(hi - lo, 1e-6)


def smooth_normals(verts, faces):
    nrm = np.zeros_like(verts)
    for a, b, c in faces:
        fnm = np.cross(verts[b] - verts[a], verts[c] - verts[a])
        nrm[a] += fnm
        nrm[b] += fnm
        nrm[c] += fnm
    ln = np.linalg.norm(nrm, axis=1, keepdims=True)
    return nrm / np.maximum(ln, 1e-9)


def icosphere(level):
    t = (1 + 5 ** 0.5) / 2
    v = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    v = [np.array(p, float) / np.linalg.norm(p) for p in v]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(level):
        cache = {}
        nf = []

        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in cache:
                m = v[a] + v[b]
                v.append(m / np.linalg.norm(m))
                cache[k] = len(v) - 1
            return cache[k]
        for a, b, c in f:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        f = nf
    return np.array(v), f


def noise3(p, seed, freq):
    r = rng_for(seed)
    total = np.zeros(len(p))
    amp = 1.0
    for o in range(4):
        k = r.normal(size=(6, 3)) * freq * (2 ** o)
        ph = r.random(6) * math.pi * 2
        total += amp * np.sin(p @ k.T + ph).sum(1) / 6
        amp *= 0.5
    return total


def fix_winding(verts, faces):
    c = verts.mean(0)
    out = []
    for a, b, cc in faces:
        nrm = np.cross(verts[b] - verts[a], verts[cc] - verts[a])
        if np.dot(nrm, (verts[a] + verts[b] + verts[cc]) / 3 - c) < 0:
            out.append((a, cc, b))
        else:
            out.append((a, b, cc))
    return out


def sphere_uv(v):
    u = 0.5 + np.arctan2(v[:, 2], v[:, 0]) / (2 * math.pi)
    w = 0.5 - np.arcsin(np.clip(v[:, 1], -1, 1)) / math.pi
    return np.stack([u, w], 1)


def lump(name, seed, flat):
    base, faces = icosphere(2)
    d = noise3(base, seed, 2.2)
    v = base * (1 + 0.32 * d)[:, None]
    v[:, 1] = np.where(v[:, 1] < -flat, -flat - (v[:, 1] + flat) * 0.15, v[:, 1])
    r = rng_for(seed + 1)
    v = v * np.array([r.uniform(1.0, 1.4), r.uniform(0.6, 0.85), r.uniform(0.85, 1.15)])
    faces = fix_winding(v, faces)
    uv = sphere_uv(base)
    v = normalize(v)
    write_mesh(name, v, smooth_normals(v, faces), uv, faces)


def ball(name):
    base, faces = icosphere(2)
    d = noise3(base, 7, 1.5)
    v = base * (1 + 0.04 * d)[:, None]
    faces = fix_winding(v, faces)
    uv = sphere_uv(base) * np.array([0.85, 0.7]) + np.array([0, 0.15])
    v = normalize(v)
    write_mesh(name, v, smooth_normals(v, faces), uv, faces)


def shard(name, seed):
    r = rng_for(seed)
    seg, rings = 14, 7
    verts, uvs = [], []
    tops = []
    for i in range(seg):
        a = i / seg * math.pi * 2
        tops.append(0.55 + r.uniform(-0.25, 0.45) * (1 if i % 2 else 0.6))
    for j in range(rings + 1):
        h = j / rings
        for i in range(seg + 1):
            a = i / seg * math.pi * 2
            top = tops[i % seg]
            y = -1 + (1 + top) * h
            rad = 0.5 * (1 - 0.12 * h) * (1 + 0.05 * math.sin(a * 3 + seed))
            if j == rings:
                rad *= 0.9
            verts.append((math.cos(a) * rad, y, math.sin(a) * rad))
            uvs.append((i / seg * 0.86, 0.06 + h * 0.8))
    faces = []
    row = seg + 1
    for j in range(rings):
        for i in range(seg):
            a = j * row + i
            b = a + 1
            c = a + row
            d = c + 1
            faces += [(a, c, b), (b, c, d)]
    inner_start = len(verts)
    for i in range(seg + 1):
        a = i / seg * math.pi * 2
        top = tops[i % seg]
        verts.append((math.cos(a) * 0.3, top - 0.04, math.sin(a) * 0.3))
        uvs.append((i / seg * 0.86, 0.9))
    rim = rings * row
    for i in range(seg):
        a, b = rim + i, rim + i + 1
        c, d = inner_start + i, inner_start + i + 1
        faces += [(a, b, c), (b, d, c)]
    mid_y = min(tops) - 0.08
    centre = len(verts)
    verts.append((0, mid_y, 0))
    uvs.append((0.94, 0.5))
    for i in range(seg):
        faces.append((inner_start + i, inner_start + i + 1, centre))
    bot = len(verts)
    verts.append((0, -1, 0))
    uvs.append((0.4, 0.05))
    for i in range(seg):
        faces.append((i + 1, i, bot))
    for i in range(seg + 1):
        uvs[inner_start + i] = (0.94, 0.5)
    v = np.array(verts, float)
    v = normalize(v)
    n = smooth_normals(v, faces)
    write_mesh(name, v, n, np.array(uvs), faces)


def cap(name):
    r = rng_for(131)
    seg, rings = 28, 7
    verts, uvs, faces = [], [], []
    edge = [1 + r.uniform(-0.06, 0.04) for _ in range(seg)]
    bumps = [(r.uniform(-0.6, 0.6), r.uniform(-0.6, 0.6), r.uniform(0.15, 0.35), r.uniform(0.1, 0.28)) for _ in range(9)]

    def height(x, z):
        h = 0.0
        for bx, bz, rad, amp in bumps:
            h += amp * math.exp(-((x - bx) ** 2 + (z - bz) ** 2) / (rad * rad))
        return h
    verts.append((0, height(0, 0) + 0.05, 0))
    uvs.append((0.5, 0.5))
    for j in range(1, rings + 1):
        f = j / rings
        for i in range(seg):
            a = i / seg * math.pi * 2
            e = edge[i] if j == rings else 1 + (edge[i] - 1) * f
            x, z = math.cos(a) * f * e, math.sin(a) * f * e
            sq = max(abs(math.cos(a)), abs(math.sin(a)))
            x, z = x / (0.55 + 0.45 * sq) * 0.82, z / (0.55 + 0.45 * sq) * 0.82
            y = height(x, z) * (1 - f ** 4) + r.uniform(-0.03, 0.03)
            verts.append((x, y, z))
            uvs.append((0.5 + x * 0.5, 0.5 + z * 0.5))
    for i in range(seg):
        faces.append((0, 1 + (i + 1) % seg, 1 + i))
    for j in range(1, rings):
        for i in range(seg):
            a = 1 + (j - 1) * seg + i
            b = 1 + (j - 1) * seg + (i + 1) % seg
            c = 1 + j * seg + i
            d = 1 + j * seg + (i + 1) % seg
            faces += [(a, b, c), (b, d, c)]
    outer = 1 + (rings - 1) * seg
    skirt = len(verts)
    for i in range(seg):
        x, y, z = verts[outer + i]
        verts.append((x * 1.02, -0.35, z * 1.02))
        uvs.append(uvs[outer + i])
    for i in range(seg):
        a = outer + i
        b = outer + (i + 1) % seg
        c = skirt + i
        d = skirt + (i + 1) % seg
        faces += [(a, b, c), (b, d, c)]
    v = np.array(verts, float)
    v = normalize(v)
    n = smooth_normals(v, faces)
    if n[0][1] < 0:
        faces = [(a, c, b) for a, b, c in faces]
        n = smooth_normals(v, faces)
    write_mesh(name, v, n, np.array(uvs), faces)


def gut_mesh(name):
    r = rng_for(151)
    pts = []
    p = np.array([0.0, 0.0, 0.0])
    d = np.array([1.0, 0.2, 0.0])
    for i in range(46):
        pts.append(p.copy())
        d = d + r.normal(size=3) * 0.55 - p * 0.35
        d = d / np.linalg.norm(d)
        p = p + d * 0.22
    pts = np.array(pts)
    sides = 7
    rad = 0.16
    verts, uvs, faces = [], [], []
    up = np.array([0.0, 1.0, 0.0])
    for i, c in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        t = t / np.linalg.norm(t)
        side = np.cross(t, up)
        if np.linalg.norm(side) < 1e-3:
            side = np.cross(t, np.array([1.0, 0, 0]))
        side /= np.linalg.norm(side)
        up = np.cross(side, t)
        bulge = 1 + 0.12 * math.sin(i * 1.7)
        for k in range(sides):
            a = k / sides * math.pi * 2
            off = (side * math.cos(a) + up * math.sin(a)) * rad * bulge
            verts.append(c + off)
            uvs.append((k / sides, i / len(pts) * 6 % 1))
    for i in range(len(pts) - 1):
        for k in range(sides):
            a = i * sides + k
            b = i * sides + (k + 1) % sides
            c = a + sides
            dd = b + sides
            faces += [(a, b, c), (b, dd, c)]
    v = np.array(verts, float)
    n = smooth_normals(v, faces)
    centres = np.repeat(pts, sides, 0)
    if np.mean(np.sum(n * (v - centres), 1)) < 0:
        faces = [(a, c, b) for a, b, c in faces]
        n = smooth_normals(v, faces)
    v = normalize(v)
    n = smooth_normals(v, faces)
    write_mesh(name, v, n, np.array(uvs), faces)


def main():
    os.makedirs(OUT, exist_ok=True)
    flesh()
    bone()
    fat()
    gut()
    stump()
    splat("splat1.png", 201)
    splat("splat2.png", 202)
    splat("splat3.png", 203, True)
    pool()
    wound()
    gash()
    bruise_tex()
    drip()
    lump("lump1.mesh", 301, 0.45)
    lump("lump2.mesh", 302, 0.3)
    lump("lump3.mesh", 303, 0.6)
    shard("shard1.mesh", 401)
    shard("shard2.mesh", 402)
    ball("ball.mesh")
    cap("cap.mesh")
    gut_mesh("gut.mesh")
    for f in sorted(os.listdir(OUT)):
        sys.stdout.write("%s %d\n" % (f, os.path.getsize(os.path.join(OUT, f))))


if __name__ == "__main__":
    main()
