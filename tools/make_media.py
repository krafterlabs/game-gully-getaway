"""Synthesises the sounds, surface bump and icon. Run: python tools/make_media.py (needs numpy)."""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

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


def surfaces():
    """The fine bump shared by plaster and bark. Road and ground are photos: tools/fetch_textures.py."""
    rng = np.random.default_rng(7)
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


def emblem(size, background=True, car=True):
    """The logo: an auto rickshaw head-on under police lights. Drawn large and shrunk, so edges stay smooth."""
    big = 1024
    image = Image.new("RGBA", (big, big), (255, 194, 28, 255) if background else (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    ink, green, cream = (29, 31, 46), (22, 154, 71), (255, 248, 236)
    if background:
        draw.polygon([(392, 0), (632, 0), (1024, 1024), (0, 1024)], fill=(58, 61, 78))
        for y, h, w in ((40, 90, 14), (210, 130, 20)):
            draw.rectangle((512 - w, y, 512 + w, y + h), fill=cream)
    if car:
        draw.pieslice((262, 190, 502, 430), 180, 360, fill=(224, 57, 47), outline=ink, width=18)
        draw.pieslice((522, 190, 762, 430), 180, 360, fill=(43, 92, 255), outline=ink, width=18)
        for x in (232, 676):
            draw.rounded_rectangle((x, 710, x + 116, 850), radius=44, fill=ink)
        draw.rounded_rectangle((226, 420, 798, 780), radius=110, fill=green, outline=ink, width=26)
        draw.rounded_rectangle((200, 300, 824, 480), radius=90, fill=(255, 214, 60), outline=ink, width=26)
        draw.rounded_rectangle((306, 450, 718, 610), radius=44, fill=(170, 220, 255), outline=ink, width=22)
        for x in (330, 694):
            draw.ellipse((x - 56, 640, x + 56, 752), fill=cream, outline=ink, width=18)
        draw.rounded_rectangle((440, 668, 584, 730), radius=20, fill=cream, outline=ink, width=14)
    return image.resize((size, size), Image.LANCZOS)


def splash():
    """The screen shown while the engine loads: logo, name and maker."""
    image = Image.new("RGB", (720, 720), (29, 31, 46))
    mask = Image.new("L", (300, 300), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 299, 299), radius=66, fill=255)
    image.paste(emblem(300).convert("RGB"), (210, 90), mask)
    draw = ImageDraw.Draw(image)
    font = GAME / "fonts" / "baloo-latin-800.woff2"
    for text, size, y, colour in (("Gully Getaway", 82, 480, (255, 248, 236)), ("Krafter Labs", 40, 580, (255, 194, 28))):
        draw.text((360, y), text, font=ImageFont.truetype(str(font), size), fill=colour, anchor="mm")
    image.save(GAME / "art" / "splash.png")
    badge = emblem(192)
    badge.putalpha(mask.resize((192, 192), Image.LANCZOS))
    badge.save(GAME / "art" / "icon.png")
    # Android crops an adaptive icon to its middle two thirds, so the car is drawn smaller
    front = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    car = emblem(360, background=False)
    front.paste(car, (36, 36), car)
    front.save(GAME / "art" / "icon_fg.png")
    emblem(432, car=False).save(GAME / "art" / "icon_bg.png")


# One icon family: 64 units, white, 7-unit round strokes. The game tints them.
ICONS = {
    "gear": '<circle cx="32" cy="32" r="10"/><path d="M32 6v9M32 49v9M6 32h9M49 32h9M13.6 13.6l6.4 6.4M44 44l6.4 6.4M50.4 13.6L44 20M20 44l-6.4 6.4"/><circle cx="32" cy="32" r="18"/>',
    "trophy": '<path d="M20 10h24v14a12 12 0 0 1-24 0zM20 14H9v4a11 11 0 0 0 12 11M44 14h11v4a11 11 0 0 1-12 11M32 37v12M22 55h20"/>',
    "flag": '<path d="M15 57V8M15 11h35l-9 11 9 11H15"/>',
    "pause": '<path d="M23 14v36M41 14v36"/>',
    "play": '<path d="M19 11l34 21-34 21z" fill="#fff"/>',
    "left": '<path d="M40 12L19 32l21 20"/>',
    "right": '<path d="M24 12l21 20-21 20"/>',
    "up": '<path d="M12 40l20-21 20 21"/>',
    "down": '<path d="M12 24l20 21 20-21"/>',
    "sides": '<path d="M22 18L8 32l14 14M42 18l14 14-14 14M8 32h48"/>',
    "close": '<path d="M16 16l32 32M48 16L16 48"/>',
    "lock": '<rect x="14" y="28" width="36" height="28" rx="6"/><path d="M21 28v-8a11 11 0 0 1 22 0v8"/>',
    "music": '<path d="M24 46V14l28-6v32"/><circle cx="17" cy="46" r="7" fill="#fff"/><circle cx="45" cy="40" r="7" fill="#fff"/>',
    "sound": '<path d="M10 25h10l13-11v36L20 39H10z"/><path d="M42 23a13 13 0 0 1 0 18M49 15a24 24 0 0 1 0 34"/>',
    "globe": '<circle cx="32" cy="32" r="24"/><path d="M8 32h48M32 8c-16 14-16 34 0 48M32 8c16 14 16 34 0 48"/>',
    "page": '<path d="M16 7h22l12 12v38H16zM37 8v12h12M24 32h18M24 43h18"/>',
    "home": '<path d="M9 31L32 11l23 20M16 27v28h32V27"/>',
    "retry": '<path d="M50 24a20 20 0 1 0 2 14M52 9v16H36"/>',
}


def icons():
    (GAME / "art" / "icons").mkdir(exist_ok=True)
    for name, body in ICONS.items():
        (GAME / "art" / "icons" / f"{name}.svg").write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 64 64" fill="none" '
            f'stroke="#fff" stroke-width="7" stroke-linecap="round" stroke-linejoin="round">{body}</svg>\n')
    # the coin keeps its own colours
    (GAME / "art" / "icons" / "coin.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 64 64">'
        '<circle cx="32" cy="32" r="28" fill="#ffc21c" stroke="#b97800" stroke-width="6"/>'
        '<path d="M32 18v28" stroke="#fff3c4" stroke-width="9" stroke-linecap="round"/></svg>\n')


if __name__ == "__main__":
    sounds()
    art()
    splash()
    icons()
    surfaces()
