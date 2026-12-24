"""Convert one pinned YSM Rabbit archive into local, data-only preview geometry."""
import hashlib
import io
import json
import sys
import zipfile
from collections import Counter
from pathlib import Path

from PIL import Image

DIGEST = "824c183880866fb23b69f304df2b5057410f1aed486b69d2eccbec7abfa8ec5b"


def convert(path):
    raw = Path(path).read_bytes()
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        raise ValueError("Expected the pinned _Rabbit_1.zip archive")
    with zipfile.ZipFile(io.BytesIO(raw)) as pack:
        geometry = json.loads(pack.read("main.json"))["minecraft:geometry"][0]
        texture = Image.open(io.BytesIO(pack.read("rabbit1.png"))).convert("RGBA")
        animations = json.loads(pack.read("main.animation.json"))["animations"]
    bones, included = [], set()
    for bone in geometry["bones"]:
        name, parent = bone["name"], bone.get("parent", "")
        if parent and parent not in included:
            continue
        if name in ("weapon", "group48") or name.startswith("Mouth") and name not in ("Mouth", "Mouth1", "Mouth2"):
            continue
        included.add(name)
        boxes = []
        for cube in bone.get("cubes", []):
            u, v = cube["uv"]
            x, y, z = cube["size"]
            left, top = int(u + z), int(v + z)
            pixels = texture.crop((left, top, left + max(1, int(x)), top + max(1, int(y))))
            colors = Counter(p[:3] for p in pixels.getdata() if p[3])
            if not colors:
                colors = Counter(p[:3] for p in texture.crop((int(u), int(v), int(u)+2, int(v)+2)).getdata() if p[3])
            if not colors:
                continue
            size = [max(0.01, n + 2*cube.get("inflate", 0)) for n in cube["size"]]
            center = [a+b/2 for a,b in zip(cube["origin"],cube["size"])]
            boxes.append([center, size, cube.get("pivot",center), cube.get("rotation",[0]*3), colors.most_common(1)[0][0]])
        bones.append([name, parent, bone["pivot"], bone.get("rotation",[0]*3), boxes])
    clips = {}
    for key in ("idle", "walk"):
        clip = animations[key]
        tracks = {}
        for name, props in clip["bones"].items():
            rot = props.get("rotation")
            if name not in included or not rot:
                continue
            if isinstance(rot, list):
                rot = {"0":rot}
            tracks[name] = sorted([float(t),r] for t,r in rot.items() if isinstance(r,list) and all(isinstance(n,(float,int)) for n in r))
        clips[key] = [clip["animation_length"], tracks]
    return {"skin":"rabbit1", "bones":bones, "clips":clips}


if __name__ == "__main__":
    data = convert(sys.argv[1])
    Path(sys.argv[2]).write_text(json.dumps(data,separators=(",",":")))
    print(len(data["bones"]), "bones,", sum(len(b[4]) for b in data["bones"]), "boxes")
