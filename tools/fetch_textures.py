"""Downloads the CC0 photo textures and sky from Poly Haven. Run: python tools/fetch_textures.py"""
import json
import urllib.request
from pathlib import Path

ART = Path(__file__).resolve().parent.parent / "game" / "art"
SURFACES = {"asphalt": "asphalt_04", "paver": "pavement_02", "verge": "leafy_grass"}
SKY = "kloofendal_48d_partly_cloudy_puresky"


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "game-asset-fetch"})
    with urllib.request.urlopen(request, timeout=60) as reply:
        return reply.read()


def files(asset):
    return json.loads(get(f"https://api.polyhaven.com/files/{asset}"))


for name, asset in SURFACES.items():
    entry = files(asset)
    for suffix, key in (("albedo", "Diffuse"), ("normal", "nor_gl"), ("rough", "Rough")):
        (ART / f"{name}_{suffix}.jpg").write_bytes(get(entry[key]["1k"]["jpg"]["url"]))
(ART / "sky.hdr").write_bytes(get(files(SKY)["hdri"]["1k"]["hdr"]["url"]))
