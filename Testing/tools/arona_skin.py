"""Convert BA_Arona_0.zip locally. No model scripts are run."""
import io
import json
import sys
import zipfile
from collections import Counter
from pathlib import Path
from PIL import Image


def track(value):
    if isinstance(value, list):
        value = {"0": value}
    return sorted([float(t), xyz] for t, xyz in value.items())


def boxes(cube, atlas, mirror):
    size = cube["size"]
    center = [a + b / 2 for a, b in zip(cube["origin"], size)]
    pivot = cube.get("pivot", center)
    rotation = cube.get("rotation", [0, 0, 0])
    size = [max(0.015, n + 2 * cube.get("inflate", 0)) for n in size]
    u, v = cube["uv"]
    x, y, z = [int(n + 0.00001) for n in cube["size"]]
    w, h = max(1, x), max(1, y)
    colors = []
    for j in range(h):
        for i in range(w):
            pixel = atlas.getpixel((int(u + z) + (i if mirror else w-1-i), int(v + z) + j))
            colors.append(pixel[:3] if pixel[3] >= 128 else None)
    count = Counter(c for c in colors if c)
    if not count:
        return []
    base = count.most_common(1)[0][0]
    result = [[center, size, pivot, rotation, base]]
    for j in range(h):
        i = 0
        while i < w:
            start = i
            color = colors[j*w+i]
            while i < w and colors[j*w+i] == color:
                i += 1
            if not color or color == base:
                continue
            offset = [((start+i)/w-1)*size[0]/2, (0.5-(j+0.5)/h)*size[1], -size[2]/2-0.012]
            result.append([center, [(i-start)*size[0]/w, size[1]/h, 0.024], pivot, rotation, color, offset])
    return result


def convert(path):
    with zipfile.ZipFile(path) as archive:
        if any(archive.getinfo(name).file_size > 1000000 for name in ("main.json","main.animation.json","aln.png")):
            raise ValueError("Unexpected Arona file size")
        raw = json.loads(archive.read("main.json"))["minecraft:geometry"][0]["bones"]
        atlas = Image.open(io.BytesIO(archive.read("aln.png"))).convert("RGBA")
        animations = json.loads(archive.read("main.animation.json"))["animations"]
    assert len(raw) == 97 and atlas.size == (256,128)
    bones, kept = [], set()
    skip = {"BOOK3", "pen", "book", "bone13", "Mouth3", "Mouth4"}
    for b in raw:
        name, parent = b["name"], b.get("parent","")
        if parent and parent not in kept or name in skip:
            continue
        if name.startswith("Head_Mouth") and name not in ("Head_Mouth_5", "Head_Mouth_8"):
            continue
        kept.add(name)
        parts = []
        for cube in b.get("cubes", []):
            parts.extend(boxes(cube, atlas, cube.get("mirror", b.get("mirror", False))))
        bones.append([name, parent, b["pivot"], b.get("rotation",[0,0,0]), parts])
    clips = {}
    for key in ("idle","walk","run","jump"):
        clip = animations[key]
        tracks = {n:track(b["rotation"]) for n,b in clip["bones"].items() if "rotation" in b}
        clips[key] = [clip["animation_length"],tracks,track(clip["bones"].get("Root",{}).get("position",[0,0,0]))]
    return {"skin":"arona1", "bones":bones, "clips":clips}


if __name__ == "__main__":
    data = convert(sys.argv[1])
    raw = json.dumps(data, separators=(",",":"), allow_nan=False)
    Path(sys.argv[2]).write_text(raw)
    print(len(raw), len(data["bones"]), sum(len(b[4]) for b in data["bones"]))
