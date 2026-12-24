"""Convert Big_deepseek_unpacked.zip into the Hub's rigid part format. Requires Pillow."""
from collections import Counter
from io import BytesIO
import json
from pathlib import Path
import sys
from zipfile import ZipFile
from PIL import Image

with ZipFile(sys.argv[1]) as archive:
    def read(name):
        return archive.read("Big_deepseek/" + name)

    bones = json.loads(read("models/main.json"))["minecraft:geometry"][0]["bones"]
    texture = Image.open(BytesIO(read("textures/default.png"))).convert("RGBA")
    animations = {}
    for source in ("main", "extra"):
        animations.update(json.loads(read(f"animations/{source}.animation.json"))["animations"])

zero = [0, 0, 0]


def pixels(face):
    x, y = face["uv"]
    w, h = face["uv_size"]
    cols, rows = max(1, round(abs(w))), max(1, round(abs(h)))
    for j in range(rows):
        for i in range(cols):
            u, v = (i+.5)/cols, (j+.5)/rows
            color = texture.getpixel((min(511, int(x+u*w)), min(511, int(y+v*h))))
            if color[3] >= 128:
                yield u, v, cols, rows, color[:3]


def boxes(bone):
    for cube in bone.get("cubes", []):
        size = cube["size"]
        center = [p+d/2 for p, d in zip(cube["origin"], size)]
        size = [max(.01, d+2*cube.get("inflate", 0)) for d in size]
        q, r = cube.get("pivot", center), cube.get("rotation", zero)
        uv = cube["uv"]
        front = list(pixels(uv["north"])) if "north" in uv else []
        colors = Counter(p[-1] for p in front)
        if not colors:
            colors.update(p[-1] for f in uv.values() for p in pixels(f))
        if not colors:
            continue
        base = colors.most_common(1)[0][0]
        yield [center, size, q, r, base]
        if bone["name"] in ("Head", "UpperBody", "Skirt_Front_1", "BeforeHair", "LeftEyelid", "RightEyelid"):
            for u, v, cols, rows, color in front:
                if sum(abs(a-b) for a,b in zip(base, color)) > 45:
                    x, y, z = size
                    yield [center, [x/cols, y/rows, .012], q, r, color,
                           [(.5-u)*x, (.5-v)*y, -z/2-.008]]


def track(value):
    def vec(v):
        if isinstance(v, dict):
            v = v.get("post", v.get("pre", 0))
        if not isinstance(v, list):
            v = [v]*3
        return [x if isinstance(x, (float, int)) else 0 for x in v]

    if not isinstance(value, dict):
        value = {"0": value}
    keys = sorted([float(t), vec(v)] for t, v in value.items())
    return keys if any(v != zero for _, v in keys) else []


rig = []
for b in bones:
    name, parent = b["name"], b.get("parent", "")
    if name not in ("MRoot", "Root") and parent not in {row[0] for row in rig}:
        continue
    if name in ("Root2", "Pot3") or (name.startswith("Head_Mouth_") and name not in ("Head_Mouth_2","Head_Mouth_4")):
        continue
    rig.append([name, parent, b["pivot"], b.get("rotation", zero), list(boxes(b))])

clips = {}
for name, key in zip("idle walk run jump sit wave jacks dance".split(),
                     "idle walk run jump sit 挥手摇 开合跳 橙色正义".split()):
    clip = animations[key]
    rotations, positions = {}, {}
    for bone, *_ in rig:
        params = clip["bones"].get(bone, {})
        for channel, target in (("rotation", rotations), ("position", positions)):
            keys = track(params.get(channel))
            if keys:
                target[bone] = keys
    clips[name] = [clip["animation_length"], rotations, positions.pop("Root", []), positions]


def compact(obj):
    if isinstance(obj, dict):
        return {k: compact(v) for k, v in obj.items()}
    if isinstance(obj, (tuple, list)):
        return [compact(v) for v in obj]
    if isinstance(obj, float):
        return int(obj) if obj.is_integer() else round(obj, 5)
    return obj


out = Path(__file__).resolve().parents[2] / "Hub/characters/deepseek.json"
out.write_text(json.dumps(compact(dict(skin="deepseek1", bones=rig, clips=clips)), separators=(",", ":")))
print(len(rig), sum(len(row[-1]) for row in rig), out.stat().st_size)
