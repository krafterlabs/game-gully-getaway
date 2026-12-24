"""Synthesises the sounds, road texture, icon and house ad. Run: python tools/make_media.py (needs numpy)."""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

GAME = Path(__file__).resolve().parent.parent / "game"
RATE = 22050
rng = np.random.default_rng(3)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def save(name, samples, peak):
    data = (samples / np.abs(samples).max() * peak * 32767).astype(np.int16)
    with wave.open(str(GAME / "audio" / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def tone(freq, seconds, decay):
    x = t(seconds)
    return np.sin(2 * np.pi * freq * x) * np.exp(-decay * x)


def noise(n, smooth):
    x = rng.normal(0, 1, n)
    return np.convolve(x, np.ones(smooth) / smooth, mode="same")


def pluck(freq, seconds):
    x = t(seconds)
    body = sum(np.sin(2 * np.pi * freq * k * x) * np.exp(-(5 + 4 * k) * x) / k for k in range(1, 6))
    return body * np.minimum(1, x * 300)


def mix(length, hits):
    out = np.zeros(int(RATE * length))
    for start, clip, gain in hits:
        i = int(RATE * start)
        n = min(len(clip), len(out) - i)
        out[i:i + n] += clip[:n] * gain
    return out


def engine():
    # a two-stroke putter: 22 firing pulses a second, whole cycles so it loops cleanly
    x = t(1.0)
    fire = np.exp(-((x * 22) % 1) * 7)
    body = sum(np.sin(2 * np.pi * f * x) / n for n, f in enumerate((66, 132, 198, 264, 330), 1))
    return fire * (body + noise(len(x), 6) * 1.6) + 0.15 * body


def music():
    beat = 0.25
    scale = [293.7, 311.1, 370.0, 392.0, 440.0, 466.2, 554.4, 587.3]  # raga Bhairav on D
    phrases = [0, 2, 3, 4, None, 4, 5, 4, 3, 2, 3, None, 2, 1, 0, None,
               4, 4, 5, 6, 7, None, 6, 5, 4, 3, 4, 2, 3, 2, 1, 0]
    dha = tone(95, 0.3, 14) + tone(190, 0.3, 30) * 0.4
    na = tone(420, 0.12, 45) + noise(int(RATE * 0.12), 2) * np.exp(-60 * t(0.12))
    shaker = noise(int(RATE * 0.06), 1) * np.exp(-70 * t(0.06))
    hits = []
    for i, note in enumerate(phrases * 2):
        at = i * beat
        if note is not None:
            hits.append((at, pluck(scale[note], 0.6), 0.55))
        hits.append((at, shaker, 0.08 if i % 2 else 0.04))
        if i % 8 in (0, 3, 6):
            hits.append((at, dha, 0.8))
        if i % 8 in (2, 4, 7):
            hits.append((at, na, 0.3))
        if i % 16 == 0:
            hits += [(at, tone(f, 4.0, 0.6), 0.12) for f in (146.8, 220.0)]
    return mix(len(phrases) * 2 * beat, hits)


def horn():
    x = t(0.18)
    blast = sum(np.sign(np.sin(2 * np.pi * f * x)) for f in (415, 523)) * np.minimum(1, (0.18 - x) * 60)
    return mix(0.46, [(0, blast, 1), (0.24, blast, 1)])


def sounds():
    save("engine", engine(), 0.55)
    save("music", music(), 0.7)
    save("coin", mix(0.4, [(0, tone(1318, 0.2, 16), 1), (0.06, tone(1760, 0.3, 12), 1), (0.06, tone(3520, 0.2, 25), 0.3)]), 0.6)
    x = t(0.25)
    save("jump", np.sin(2 * np.pi * (240 * x + 900 * x * x)) * np.exp(-7 * x), 0.5)
    x = t(0.2)
    save("land", tone(80, 0.2, 22) + noise(len(x), 8) * np.exp(-35 * x), 0.6)
    x = t(0.18)
    save("swerve", noise(len(x), 3) * np.sin(np.pi * x / 0.18), 0.25)
    x = t(1.1)
    glass = sum(tone(f, 1.1, 9) for f in (2093, 2637, 3322)) * 0.2
    save("crash", noise(len(x), 3) * np.exp(-5 * x) * 2 + tone(48, 1.1, 4) * 2 + glass, 0.85)
    save("splash", noise(int(RATE * 0.7), 5) * np.exp(-6 * t(0.7)) * np.minimum(1, t(0.7) * 40) + tone(60, 0.7, 9), 0.8)
    save("horn", horn(), 0.4)
    save("click", tone(900, 0.06, 60), 0.4)
    save("record", mix(1.2, [(i * 0.12, pluck(f, 0.7), 1) for i, f in enumerate((587, 740, 880, 1175, 1175))]), 0.7)
    x = t(1.6)
    save("siren", np.sin(2 * np.pi * np.cumsum(760 + 260 * np.sin(2 * np.pi * 1.25 * x)) / RATE) * np.minimum(1, (1.6 - x) * 8), 0.35)
    x = t(0.14)
    bark = (np.sign(np.sin(2 * np.pi * (520 * x - 900 * x * x))) * 0.6 + noise(len(x), 3)) * np.sin(np.pi * x / 0.14)
    save("bark", mix(0.45, [(0, bark, 1), (0.22, bark, 0.8)]), 0.5)
    x = t(0.9)
    save("moo", sum(np.sin(2 * np.pi * f * np.cumsum(1 - 0.18 * x) / RATE) / n for n, f in enumerate((150, 300, 450, 600), 1))
         * np.sin(np.pi * x / 0.9), 0.6)
    x = t(0.5)
    save("brake", (np.sin(2 * np.pi * 2300 * x) * 0.3 + noise(len(x), 4)) * np.sin(np.pi * x / 0.5), 0.3)
    save("power", mix(0.6, [(i * 0.07, tone(f, 0.3, 10), 1) for i, f in enumerate((523, 659, 784, 1047, 1319))]), 0.55)
    x = t(0.5)
    save("shield", noise(len(x), 2) * np.exp(-9 * x) + tone(620, 0.5, 8), 0.6)
    save("bell", mix(1.0, [(0, tone(880, 1.0, 4), 1), (0, tone(1760, 0.6, 7), 0.4), (0.25, tone(660, 0.7, 4), 1)]), 0.5)
    x = t(2.0)
    save("rain", noise(len(x), 3) * (0.9 + 0.1 * rng.random(len(x))), 0.35)
    x = t(3.0)
    city = noise(len(x), 40) * (0.8 + 0.2 * np.sin(2 * np.pi * x / 3))
    save("city", city, 0.35)


def normal_map(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def fbm(size, octaves=6):
    """Tileable noise in 0..1."""
    fx = np.fft.fftfreq(size)[None, :]
    fy = np.fft.fftfreq(size)[:, None]
    falloff = 1 / np.maximum(np.hypot(fx, fy), 1 / size) ** (octaves / 4)
    out = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(0, 1, (size, size))) * falloff))
    return (out - out.min()) / (out.max() - out.min())


def surface(name, colour, height, rough, strength):
    from PIL import Image
    art = GAME / "art"
    Image.fromarray(np.clip(colour, 0, 255).astype(np.uint8)).save(art / f"{name}_albedo.png")
    Image.fromarray(normal_map(height, strength)).save(art / f"{name}_normal.png")
    Image.fromarray(np.clip(rough * 255, 0, 255).astype(np.uint8)).save(art / f"{name}_rough.png")


def surfaces():
    size = 512
    grain, patches = rng.random((size, size)), fbm(size)
    # asphalt: aggregate stones, worn smoother in places
    stones = np.clip(fbm(size, 2) * 1.6 - 0.3, 0, 1)
    grey = 52 + stones * 46 + (patches - 0.5) * 34 + (grain > 0.985) * 60
    surface("asphalt", np.dstack([grey, grey, grey + 5]), stones + grain * 0.35, 0.95 - patches * 0.35, 2.2)
    # pavers: staggered interlocking blocks
    y, x = np.mgrid[0:size, 0:size]
    row = y // 64
    joint = (y % 64 < 4) | ((x + row * 64) % 128 < 4)
    shade = rng.uniform(-18, 18, (8, 5))[row, ((x + row * 64) // 128) % 4]
    stone = 150 + shade + (patches - 0.5) * 40 + (grain - 0.5) * 18 - joint * 55
    surface("paver", np.dstack([stone + 8, stone - 2, stone - 14]), np.where(joint, 0.0, 1.0) + patches * 0.3, 0.9 - patches * 0.15, 3.0)
    # dirt and grass verge
    green = np.clip((fbm(size) - 0.45) * 4, 0, 1)[..., None]
    soil = np.array([137, 111, 78]) + ((grain - 0.5) * 36)[..., None]
    grass = np.array([104, 139, 62]) + ((grain - 0.5) * 50)[..., None]
    surface("verge", soil * (1 - green) + grass * green, fbm(size, 3) + grain * 0.3, np.ones((size, size)), 2.0)
    # detail normal shared by painted walls, bark, cloth and leaves
    from PIL import Image
    Image.fromarray(normal_map(fbm(256, 3) + rng.random((256, 256)) * 0.2, 2.5)).save(GAME / "art" / "rough_normal.png")


def png(name, svg):
    source = GAME / "art" / f"{name}.svg"
    source.write_text(svg)


def art():
    png("icon", '<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512">'
        '<rect width="512" height="512" fill="#ffc21c"/><path d="M180 0h152l120 512H60z" fill="#3b3e46"/>'
        '<path d="M250 20h12v90h-12zM248 170h16v120h-16z" fill="#fff"/>'
        '<ellipse cx="256" cy="400" rx="150" ry="62" fill="#55463a"/><ellipse cx="256" cy="405" rx="105" ry="40" fill="#14100d"/>'
        '<g transform="translate(166 130)"><rect x="10" y="60" width="160" height="110" rx="34" fill="#0f8a4b"/>'
        '<rect x="0" y="20" width="180" height="52" rx="24" fill="#ffc21c" stroke="#1b1d22" stroke-width="8"/>'
        '<rect x="40" y="80" width="100" height="42" rx="8" fill="#8fd3ff"/>'
        '<circle cx="35" cy="176" r="28" fill="#1b1d22"/><circle cx="145" cy="176" r="28" fill="#1b1d22"/></g></svg>')
    house_ad()


def house_ad():
    """A raster image because Godot does not draw text inside SVG."""
    from PIL import Image, ImageDraw, ImageFont
    image = Image.new("RGBA", (640, 100), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.rounded_rectangle((0, 0, 639, 99), 18, "#0b6e4f", "#fff8e7", 4)
    d.ellipse((26, 20, 86, 80), "#ffc400", "#c8222c", 4)
    d.polygon([(46, 34), (72, 50), (46, 66)], "#23242a")
    d.text((108, 18), "More games are coming", "#fff8e7", ImageFont.load_default(30))
    d.text((108, 60), "From the makers of Gaddha Rush", "#ffc400", ImageFont.load_default(21))
    image.save(GAME / "art" / "house_ad.png")


if __name__ == "__main__":
    sounds()
    art()
    surfaces()
