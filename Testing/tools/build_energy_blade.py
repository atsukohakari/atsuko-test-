import json
import math
import os
import struct
import sys


def lz4_block(src, size):
    out = bytearray()
    i = 0
    n = len(src)
    while i < n:
        token = src[i]
        i += 1
        lit = token >> 4
        if lit == 15:
            while True:
                b = src[i]
                i += 1
                lit += b
                if b != 255:
                    break
        out += src[i:i + lit]
        i += lit
        if i >= n:
            break
        off = src[i] | (src[i + 1] << 8)
        i += 2
        ml = token & 15
        if ml == 15:
            while True:
                b = src[i]
                i += 1
                ml += b
                if b != 255:
                    break
        ml += 4
        start = len(out) - off
        for k in range(ml):
            out.append(out[start + k])
    if len(out) != size:
        raise ValueError("lz4 size mismatch %d != %d" % (len(out), size))
    return bytes(out)


class R:
    def __init__(self, b):
        self.b = b
        self.p = 0

    def take(self, n):
        v = self.b[self.p:self.p + n]
        if len(v) != n:
            raise ValueError("short read")
        self.p += n
        return v

    def u8(self):
        return self.take(1)[0]

    def u16(self):
        return struct.unpack("<H", self.take(2))[0]

    def u32(self):
        return struct.unpack("<I", self.take(4))[0]

    def i32(self):
        return struct.unpack("<i", self.take(4))[0]

    def f32(self):
        return struct.unpack("<f", self.take(4))[0]

    def string(self):
        n = self.u32()
        return self.take(n)

    def planes(self, count, width):
        raw = self.take(count * width)
        out = []
        for i in range(count):
            v = bytes(raw[k * count + i] for k in range(width))
            out.append(v)
        return out

    def ints(self, count):
        out = []
        for v in self.planes(count, 4):
            x = int.from_bytes(v, "big")
            out.append((x >> 1) ^ -(x & 1))
        return out

    def uints(self, count):
        return [int.from_bytes(v, "big") for v in self.planes(count, 4)]

    def floats(self, count):
        out = []
        for v in self.planes(count, 4):
            x = int.from_bytes(v, "big")
            x = ((x >> 1) | ((x & 1) << 31)) & 0xFFFFFFFF
            out.append(struct.unpack(">f", x.to_bytes(4, "big"))[0])
        return out

    def refs(self, count):
        out = []
        acc = 0
        for d in self.ints(count):
            acc += d
            out.append(acc)
        return out

    def i64s(self, count):
        out = []
        for v in self.planes(count, 8):
            x = int.from_bytes(v, "big")
            out.append((x >> 1) ^ -(x & 1))
        return out


def num(x):
    if isinstance(x, float):
        if math.isnan(x) or math.isinf(x):
            return str(x)
        return round(x, 5)
    return x


def text(b):
    try:
        return b.decode("utf-8")
    except UnicodeDecodeError:
        return {"bytes_hex": b[:64].hex(), "len": len(b)}


ROTS = {}


def build_rots():
    axes = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0, -1, 0), (0, 0, -1)]
    ids = [0x02, 0x03, 0x05, 0x06, 0x07, 0x09, 0x0a, 0x0c, 0x0d, 0x0e, 0x10, 0x11, 0x14, 0x15, 0x17, 0x18, 0x19, 0x1b, 0x1c, 0x1e, 0x1f, 0x20, 0x22, 0x23]
    for i in ids:
        xi = (i - 1) // 6
        yi = (i - 1) % 6
        x = axes[xi]
        y = axes[yi]
        z = (x[1] * y[2] - x[2] * y[1], x[2] * y[0] - x[0] * y[2], x[0] * y[1] - x[1] * y[0])
        ROTS[i] = [x[0], x[1], x[2], y[0], y[1], y[2], z[0], z[1], z[2]]


build_rots()


def read_cframes(r, n):
    rots = []
    for _ in range(n):
        k = r.u8()
        if k == 0:
            rots.append([r.f32() for _ in range(9)])
        else:
            rots.append(ROTS.get(k, ["rot", k]))
    xs = r.floats(n)
    ys = r.floats(n)
    zs = r.floats(n)
    return [{"pos": [num(xs[i]), num(ys[i]), num(zs[i])], "rot": [num(v) for v in rots[i]]} for i in range(n)]


def read_values(r, t, n, sstr):
    if t in (0x01, 0x1D):
        return [text(r.string()) for _ in range(n)]
    if t == 0x02:
        return [bool(b) for b in r.take(n)]
    if t == 0x03:
        return r.ints(n)
    if t == 0x04:
        return [num(v) for v in r.floats(n)]
    if t == 0x05:
        return [num(struct.unpack("<d", r.take(8))[0]) for _ in range(n)]
    if t == 0x06:
        s = r.floats(n)
        o = r.ints(n)
        return [[num(s[i]), o[i]] for i in range(n)]
    if t == 0x07:
        sx = r.floats(n)
        sy = r.floats(n)
        ox = r.ints(n)
        oy = r.ints(n)
        return [[num(sx[i]), ox[i], num(sy[i]), oy[i]] for i in range(n)]
    if t == 0x08:
        return [[num(r.f32()) for _ in range(6)] for _ in range(n)]
    if t in (0x09, 0x0A):
        return list(r.take(n))
    if t == 0x0B:
        return r.uints(n)
    if t == 0x0C:
        a = r.floats(n)
        b = r.floats(n)
        c = r.floats(n)
        return [[num(a[i]), num(b[i]), num(c[i])] for i in range(n)]
    if t == 0x0D:
        a = r.floats(n)
        b = r.floats(n)
        return [[num(a[i]), num(b[i])] for i in range(n)]
    if t == 0x0E:
        a = r.floats(n)
        b = r.floats(n)
        c = r.floats(n)
        return [[num(a[i]), num(b[i]), num(c[i])] for i in range(n)]
    if t == 0x10:
        return read_cframes(r, n)
    if t == 0x12:
        return r.uints(n)
    if t == 0x13:
        return r.refs(n)
    if t == 0x14:
        return [list(struct.unpack("<hhh", r.take(6))) for _ in range(n)]
    if t == 0x15:
        out = []
        for _ in range(n):
            k = r.u32()
            out.append([[num(r.f32()), num(r.f32()), num(r.f32())] for _ in range(k)])
        return out
    if t == 0x16:
        out = []
        for _ in range(n):
            k = r.u32()
            out.append([[num(r.f32()) for _ in range(5)] for _ in range(k)])
        return out
    if t == 0x17:
        return [[num(r.f32()), num(r.f32())] for _ in range(n)]
    if t == 0x18:
        a = r.floats(n)
        b = r.floats(n)
        c = r.floats(n)
        d = r.floats(n)
        return [[num(a[i]), num(b[i]), num(c[i]), num(d[i])] for i in range(n)]
    if t == 0x19:
        out = []
        for _ in range(n):
            k = r.u8()
            if k & 1:
                vals = [num(r.f32()) for _ in range(5)]
                if k & 2:
                    vals.append(num(r.f32()))
                out.append(vals)
            else:
                out.append(None)
        return out
    if t == 0x1A:
        a = r.take(n)
        b = r.take(n)
        c = r.take(n)
        return [[a[i], b[i], c[i]] for i in range(n)]
    if t == 0x1B:
        return r.i64s(n)
    if t == 0x1C:
        return [{"sstr": i, "len": len(sstr[i]) if i < len(sstr) else None} for i in r.uints(n)]
    if t == 0x1E:
        k = r.u8()
        cfs = read_cframes(r, n) if k == 0x10 else []
        r.u8()
        flags = [bool(b) for b in r.take(n)]
        return [cfs[i] if flags[i] and cfs else None for i in range(n)]
    if t == 0x1F:
        return [v.hex() for v in r.planes(n, 16)]
    if t == 0x20:
        out = []
        for _ in range(n):
            fam = text(r.string())
            weight = r.u16()
            style = r.u8()
            face = text(r.string())
            out.append({"family": fam, "weight": weight, "style": style, "face": face})
        return out
    if t == 0x21:
        return [int.from_bytes(v, "big") for v in r.planes(n, 8)]
    if t == 0x22:
        kinds = r.ints(n)
        uris = [text(r.string()) for _ in range(r.u32())]
        out = []
        k = 0
        for kind in kinds:
            if kind == 1 and k < len(uris):
                out.append(uris[k])
                k += 1
            else:
                out.append(None)
        return out
    raise ValueError("unknown type 0x%02x" % t)


def attrs(blob):
    if not blob:
        return {}
    r = R(blob)
    out = {}
    def value(t):
        if t == 0x02:
            return text(r.string())
        if t == 0x03:
            return bool(r.u8())
        if t == 0x05:
            return num(r.f32())
        if t == 0x06:
            return num(struct.unpack("<d", r.take(8))[0])
        if t == 0x09:
            return {"UDim": [num(r.f32()), r.i32()]}
        if t == 0x0A:
            return {"UDim2": [num(r.f32()), r.i32(), num(r.f32()), r.i32()]}
        if t == 0x0E:
            return {"BrickColor": r.u32()}
        if t == 0x0F:
            return {"Color3": [num(r.f32()), num(r.f32()), num(r.f32())]}
        if t == 0x10:
            return {"Vector2": [num(r.f32()), num(r.f32())]}
        if t == 0x11:
            return {"Vector3": [num(r.f32()), num(r.f32()), num(r.f32())]}
        if t == 0x14:
            pos = [num(r.f32()), num(r.f32()), num(r.f32())]
            k = r.u8()
            rot = [num(r.f32()) for _ in range(9)] if k == 0 else ROTS.get(k)
            return {"CFrame": {"pos": pos, "rot": rot}}
        if t == 0x15:
            return {"Enum": [text(r.string()), r.u32()]}
        if t == 0x17:
            return {"NumberSequence": [[num(r.f32()), num(r.f32()), num(r.f32())] for _ in range(r.u32())]}
        if t == 0x19:
            return {"ColorSequence": [[num(r.f32()) for _ in range(5)] for _ in range(r.u32())]}
        if t == 0x1B:
            return {"NumberRange": [num(r.f32()), num(r.f32())]}
        if t == 0x1C:
            return {"Rect": [num(r.f32()) for _ in range(4)]}
        if t == 0x21:
            w = r.u16(); st = r.u8()
            return {"Font": [text(r.string()), w, st, text(r.string())]}
        raise ValueError("attribute type %d" % t)
    for _ in range(r.u32()):
        k = text(r.string())
        out[k] = value(r.u8())
    return out


def parse(path):
    d = open(path, "rb").read()
    if d[:8] != b"<roblox!":
        raise ValueError("not a binary roblox file")
    pos = 32
    classes = {}
    insts = {}
    sstr = []
    meta = {}
    errors = []
    parents = {}
    ptypes = {}
    while pos < len(d):
        name = d[pos:pos + 4].rstrip(b"\x00").decode()
        comp, unc, _ = struct.unpack("<III", d[pos + 4:pos + 16])
        pos += 16
        raw = d[pos:pos + (comp or unc)]
        pos += comp or unc
        body = lz4_block(raw, unc) if comp else raw
        r = R(body)
        if name == "META":
            for _ in range(r.u32()):
                k = text(r.string())
                meta[k] = text(r.string())
        elif name == "SSTR":
            r.u32()
            for _ in range(r.u32()):
                r.take(16)
                sstr.append(r.string())
        elif name == "INST":
            cid = r.u32()
            cname = r.string().decode()
            r.u8()
            cnt = r.u32()
            refs = r.refs(cnt)
            classes[cid] = {"name": cname, "refs": refs}
            for ref in refs:
                insts[ref] = {"ClassName": cname, "props": {}}
        elif name == "PROP":
            cid = r.u32()
            pname = r.string().decode()
            t = r.u8()
            refs = classes[cid]["refs"]
            ptypes[(classes[cid]["name"], pname)] = t
            try:
                if pname == "AttributesSerialize":
                    vals = [attrs(r.string()) for _ in refs]
                    pname = "Attributes"
                else:
                    vals = read_values(r, t, len(refs), sstr)
                for ref, v in zip(refs, vals):
                    insts[ref]["props"][pname] = v
            except Exception as e:
                errors.append("%s.%s type 0x%02x: %s" % (classes[cid]["name"], pname, t, e))
        elif name == "PRNT":
            r.u8()
            cnt = r.u32()
            kids = r.refs(cnt)
            pars = r.refs(cnt)
            for k, p in zip(kids, pars):
                parents[k] = p
        elif name == "END":
            break
    return insts, parents, ptypes, errors


ANIM_SETS = [
    ("MainModule/EnergyBlade/EBAnims/", "EB.", ["Equip", "Flourish", "Idle", "IdlePose", "IdlePoseTransition", "Slash1", "Slash2", "Slash3", "GKAttacker", "Finish", "Parry"]),
    ("MainModule/RSAssets/ENERGYBLADEVFXLOL/EnergyBlade/BallShot/", "BallShot.", ["IdleAnim", "StartAnim", "ShootAnim"]),
    ("MainModule/RSAssets/ENERGYBLADEVFXLOL/EnergyBlade/ThunderStrikes/", "ThunderStrikes.", ["IdleAnim", "StartAnim", "ShootAnim", "EndAnim"]),
    ("MainModule/RSAssets/ENERGYBLADEVFXLOL/EnergyBlade/ZigZag/", "ZigZag.", ["StartAnim", "JumpAnim", "WallHitAnim"]),
    ("MainModule/RSAssets/ENERGYBLADEVFXLOL/EnergyBlade/BallSlam/", "BallSlam.", ["SlamAnim"]),
    ("MainModule/CustomMovement/Anims/", "Move.", ["Idle", "Jump", "Sprint", "Walk", "Falling", "Land", "Sliding", "Stomp"]),
    ("MainModule/CustomMovement/Anims/Dash/", "Move.", ["FDash", "BDash", "LDash", "RDash"]),
    ("MainModule/CustomMovement/Anims/Crouched/", "Move.", ["CrouchedIdle", "CrouchedWalk", "CrouchedLand"]),
    ("MainModule/CustomMovement/Anims/Parkour/", "Move.", ["ParkourIdle", "ParkourLeft", "ParkourRight", "ParkourPullUp"]),
]
JOINTS = ["Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Handle"]
POS_EPS = 0.005
ROT_EPS = 0.007

TEMPLATES = [
    ("Blade", "MainModule/EnergyBlade/Energy Blade", ["EBClient", "Event", "Motor6Ds"]),
    ("EBSounds", "MainModule/EnergyBlade/EBSounds", []),
    ("StompSounds", "MainModule/Stomp/Sounds", []),
    ("GeneralSounds", "MainModule/GeneralSounds", ["KillSound", "Heal", "Footstep"]),
    ("Footsteps", "MainModule/GeneralSounds/Footstep/Sounds", []),
    ("EB", "MainModule/RSAssets/ENERGYBLADEVFXLOL/EnergyBlade", []),
    ("Blood", "MainModule/RSAssets/COMBATGENERALVFXLOL/Blood", []),
    ("LimbDismemberment", "MainModule/RSAssets/COMBATGENERALVFXLOL/LimbDismemberment", []),
    ("BodyFlicker", "MainModule/RSAssets/COMBATGENERALVFXLOL/BodyFlicker", []),
    ("Crater", "MainModule/RSAssets/COMBATGENERALVFXLOL/Crater", []),
    ("Parry", "MainModule/RSAssets/COMBATGENERALVFXLOL/Parry", []),
    ("DashLinesContainer", "MainModule/RSAssets/COMBATGENERALVFXLOL/DashLinesContainer", []),
    ("LungeVFXPart", "MainModule/RSAssets/COMBATGENERALVFXLOL/LungeVFXPart", []),
    ("MeleeBasePartHitEffect", "MainModule/RSAssets/COMBATGENERALVFXLOL/MeleeBasePartHitEffect", []),
    ("IFrameLandedVfx", "MainModule/RSAssets/COMBATGENERALVFXLOL/IFrameLandedVfx", []),
    ("LandVisuals", "MainModule/RSAssets/COMBATGENERALVFXLOL/LandVisuals", []),
    ("RunVisuals", "MainModule/RSAssets/COMBATGENERALVFXLOL/RunVisuals", []),
]
SKIP_CLASSES = {"ModuleScript", "Script", "LocalScript", "KeyframeSequence", "Keyframe", "Pose", "KeyframeMarker", "SurfaceAppearance", "RemoteEvent", "Motor6D"}
DROP = {
    "Capabilities", "DefinesCapabilities", "SourceAssetId", "Tags", "SerializedOverrides", "Locked", "CollisionGroupId", "CollisionGroup",
    "RootPriority", "Velocity", "RotVelocity", "AudioCanCollide", "EnableFluidForces", "MaterialVariantSerialized", "AeroMeshData",
    "PhysicsData", "PhysicalConfigData", "InertiaMigrated", "UnscaledCofm", "UnscaledVolInertiaDiags", "UnscaledVolInertiaOffDiags",
    "UnscaledVolume", "VertexCount", "HasJointOffset", "HasSkinnedMesh", "JointOffset", "FluidFidelityInternal", "RenderFidelity",
    "DoubleSided", "TexturePackMetadata", "FlipbookIncompatible", "ExplorerIconContent", "TexturePackContent", "AcousticSimulationEnabled",
    "SoundGroup", "TimePosition", "formFactorRaw", "CustomPhysicalProperties", "PivotOffset", "InitialSize", "Archivable",
    "EmissiveMaskContent", "MetalnessMapContent", "NormalMapContent", "RoughnessMapContent", "ColorMapContent", "Attributes",
    "ScriptGuid", "LinkedSource", "Source", "AutoLocalize", "Playing", "LoopRegion", "PlaybackRegion", "PlaybackRegionsEnabled",
    "ModelMeshCFrame", "ModelMeshData", "ModelMeshSize", "ModelStreamingMode", "NeedsPivotMigration", "LevelOfDetail", "ScaleFactor",
    "IconTint", "SimulationRadius", "Sandboxed",
}
SURFACES = ("Back", "Bottom", "Front", "Left", "Right", "Top")
for side in SURFACES:
    DROP.update({side + "Surface", side + "ParamA", side + "ParamB", side + "SurfaceInput"})
RENAME = {"size": "Size", "shape": "Shape", "Color3uint8": "Color", "WorldPivotData": "WorldPivot"}
CONTENT = {
    ("MeshContent", "MeshPart"): "MeshId",
    ("TextureContent", "MeshPart"): "TextureID",
    ("MeshContent", "SpecialMesh"): "MeshId",
    ("TextureContent", "SpecialMesh"): "TextureId",
    ("AudioContent", "Sound"): "SoundId",
    ("ImageContent", "ImageLabel"): "Image",
    ("ImageContent", "ImageButton"): "Image",
}
REFS = {"Part0", "Part1", "Attachment0", "Attachment1", "PrimaryPart", "Value", "Adornee"}
DEFAULTS = {
    "ParticleEmitter": {
        "Acceleration": '{"v",0,0,0}', "Brightness": "1", "Drag": "0", "EmissionDirection": '{"e",1}', "Enabled": "true",
        "FlipbookFramerate": '{"nr",1,1}', "FlipbookLayout": '{"e",0}', "FlipbookMode": '{"e",0}', "FlipbookStartRandom": "false",
        "LightEmission": "0", "LightInfluence": "0", "LockedToPart": "false", "Orientation": '{"e",0}', "Rate": "20",
        "RotSpeed": '{"nr",0,0}', "Rotation": '{"nr",0,0}', "Shape": '{"e",0}', "ShapeInOut": '{"e",0}', "ShapePartial": "1",
        "ShapeStyle": '{"e",0}', "SpreadAngle": '{"v2",0,0}', "Squash": '{"ns",0,0,0,1,0,0}', "TimeScale": "1",
        "VelocityInheritance": "0", "WindAffectsDrag": "false", "ZOffset": "0", "Speed": '{"nr",5,5}',
        "Transparency": '{"ns",0,0,0,1,0,0}', "Size": '{"ns",0,1,0,1,1,0}',
    },
    "Attachment": {"CFrame": '{"cf",0,0,0}', "Visible": "false"},
    "Sound": {"Looped": "false", "PlayOnRemove": "false", "PlaybackSpeed": "1", "RollOffMaxDistance": "10000", "RollOffMinDistance": "10", "RollOffMode": '{"e",0}', "Volume": "0.5"},
    "Part": {"Anchored": "false", "CanCollide": "true", "CanQuery": "true", "CanTouch": "true", "CastShadow": "true", "Massless": "false", "Material": '{"e",256}', "Reflectance": "0", "Transparency": "0", "Shape": '{"e",1}'},
    "MeshPart": {"Anchored": "false", "CanCollide": "true", "CanQuery": "true", "CanTouch": "true", "CastShadow": "true", "Massless": "false", "Material": '{"e",256}', "Reflectance": "0", "Transparency": "0"},
    "Weld": {"Enabled": "true"},
}


def fmt(x):
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, int):
        return str(x)
    if isinstance(x, float):
        if math.isnan(x) or math.isinf(x):
            return "0"
        s = "%.4f" % x
        s = s.rstrip("0").rstrip(".")
        if s in ("-0", ""):
            s = "0"
        return s
    return lua_str(x)


def lua_str(s):
    out = []
    for ch in str(s):
        o = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif o < 32:
            out.append("\\%03d" % o)
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def nums(tag, values):
    return "{" + ",".join([lua_str(tag)] + [fmt(float(v)) for v in values]) + "}"


def is_identity(rot):
    return isinstance(rot, list) and len(rot) == 9 and all(abs(a - b) < 1e-6 for a, b in zip(rot, [1, 0, 0, 0, 1, 0, 0, 0, 1]))


def cf_value(cf):
    if not isinstance(cf, dict):
        return None
    rot = cf.get("rot")
    pos = cf.get("pos")
    if not isinstance(rot, list) or len(rot) != 9 or any(not isinstance(v, (int, float)) for v in rot):
        return None
    if is_identity(rot):
        return nums("cf", pos)
    return nums("cf", list(pos) + list(rot))


def value_of(t, v, refs):
    if v is None:
        return None
    if t in (0x01, 0x1D):
        return lua_str(v) if isinstance(v, str) else None
    if t == 0x02:
        return fmt(bool(v))
    if t in (0x03, 0x04, 0x05, 0x1B):
        return fmt(v)
    if t == 0x06:
        return nums("u", v)
    if t == 0x07:
        return nums("u2", v)
    if t == 0x0B:
        return nums("bc", [v])
    if t == 0x0C:
        return nums("c", v)
    if t == 0x0D:
        return nums("v2", v)
    if t == 0x0E:
        return nums("v", v)
    if t in (0x10, 0x1E):
        return cf_value(v)
    if t == 0x12:
        return nums("e", [v])
    if t == 0x13:
        return nums("ref", [refs[v]]) if v in refs else None
    if t == 0x15:
        return nums("ns", [x for k in v for x in k])
    if t == 0x16:
        return nums("cs", [x for k in v for x in k[:4]])
    if t == 0x17:
        return nums("nr", v)
    if t == 0x18:
        return nums("r", v)
    if t == 0x1A:
        return nums("c8", v)
    if t == 0x20:
        return "{" + ",".join([lua_str("f"), lua_str(v["family"]), fmt(v["weight"]), fmt(v["style"])]) + "}"
    if t == 0x22:
        return lua_str(v) if isinstance(v, str) else None
    return None


def attr_value(v):
    if isinstance(v, bool):
        return fmt(v)
    if isinstance(v, (int, float)):
        return fmt(v)
    if isinstance(v, str):
        return lua_str(v)
    if isinstance(v, dict) and len(v) == 1:
        k, x = list(v.items())[0]
        if k == "Vector3":
            return nums("v", x)
        if k == "Vector2":
            return nums("v2", x)
        if k == "Color3":
            return nums("c", x)
        if k == "NumberRange":
            return nums("nr", x)
        if k == "NumberSequence":
            return nums("ns", [a for p in x for a in p])
        if k == "ColorSequence":
            return nums("cs", [a for p in x for a in p[:4]])
        if k == "CFrame":
            return cf_value(x)
    return None


class World:
    def __init__(self, path):
        self.insts, self.parents, self.ptypes, self.errors = parse(path)
        self.kids = {}
        for ref in sorted(self.insts):
            p = self.parents.get(ref, -1)
            self.kids.setdefault(p, []).append(ref)
        self.paths = {}
        for ref in self.insts:
            self.paths[ref] = self.path_of(ref)
        self.by_path = {}
        for ref, p in self.paths.items():
            self.by_path.setdefault(p, ref)

    def path_of(self, ref):
        parts = []
        while ref in self.insts:
            parts.append(str(self.insts[ref]["props"].get("Name", "?")))
            ref = self.parents.get(ref, -1)
        return "/".join(reversed(parts))

    def cls(self, ref):
        return self.insts[ref]["ClassName"]

    def props(self, ref):
        return self.insts[ref]["props"]


def quat(m):
    r00, r01, r02, r10, r11, r12, r20, r21, r22 = m
    tr = r00 + r11 + r22
    if tr > 0:
        s = math.sqrt(tr + 1.0) * 2
        w = 0.25 * s
        x = (r21 - r12) / s
        y = (r02 - r20) / s
        z = (r10 - r01) / s
    elif r00 > r11 and r00 > r22:
        s = math.sqrt(1.0 + r00 - r11 - r22) * 2
        w = (r21 - r12) / s
        x = 0.25 * s
        y = (r01 + r10) / s
        z = (r02 + r20) / s
    elif r11 > r22:
        s = math.sqrt(1.0 + r11 - r00 - r22) * 2
        w = (r02 - r20) / s
        x = (r01 + r10) / s
        y = 0.25 * s
        z = (r12 + r21) / s
    else:
        s = math.sqrt(1.0 + r22 - r00 - r11) * 2
        w = (r10 - r01) / s
        x = (r02 + r20) / s
        y = (r12 + r21) / s
        z = 0.25 * s
    n = math.sqrt(w * w + x * x + y * y + z * z) or 1
    return (x / n, y / n, z / n, w / n)


def slerp(a, b, t):
    dot = sum(p * q for p, q in zip(a, b))
    if dot < 0:
        b = tuple(-q for q in b)
        dot = -dot
    if dot > 0.9995:
        out = tuple(p + (q - p) * t for p, q in zip(a, b))
    else:
        th = math.acos(min(1.0, dot))
        s = math.sin(th)
        wa = math.sin((1 - t) * th) / s
        wb = math.sin(t * th) / s
        out = tuple(p * wa + q * wb for p, q in zip(a, b))
    n = math.sqrt(sum(v * v for v in out)) or 1
    return tuple(v / n for v in out)


def angle(a, b):
    dot = abs(sum(p * q for p, q in zip(a, b)))
    return 2 * math.acos(min(1.0, dot))


def reduce_keys(keys):
    if len(keys) <= 2:
        return keys
    keep = [False] * len(keys)
    keep[0] = keep[-1] = True
    stack = [(0, len(keys) - 1)]
    while stack:
        i, j = stack.pop()
        if j - i < 2:
            continue
        ti, pi, qi = keys[i]
        tj, pj, qj = keys[j]
        worst, at = 0.0, -1
        for k in range(i + 1, j):
            tk, pk, qk = keys[k]
            a = 0.0 if tj == ti else (tk - ti) / (tj - ti)
            pp = tuple(x + (y - x) * a for x, y in zip(pi, pj))
            qq = slerp(qi, qj, a)
            err = max(math.dist(pp, pk) / POS_EPS, angle(qq, qk) / ROT_EPS)
            if err > worst:
                worst, at = err, k
        if worst > 1.0:
            keep[at] = True
            stack.append((i, at))
            stack.append((at, j))
    return [k for k, w in zip(keys, keep) if w]


def anim_of(world, ref):
    props = world.props(ref)
    frames = [k for k in world.kids.get(ref, []) if world.cls(k) == "Keyframe"]
    frames.sort(key=lambda k: world.props(k).get("Time", 0))
    joints = {}
    marks = []
    length = 0.0
    for kf in frames:
        t = float(world.props(kf).get("Time", 0))
        length = max(length, t)
        name = world.props(kf).get("Name")
        if isinstance(name, str) and name != "Keyframe":
            marks.append((t, name))
        stack = list(world.kids.get(kf, []))
        while stack:
            c = stack.pop()
            if world.cls(c) != "Pose":
                continue
            stack.extend(world.kids.get(c, []))
            pp = world.props(c)
            pname = pp.get("Name")
            if pname not in JOINTS or float(pp.get("Weight", 1)) <= 0:
                continue
            cf = pp.get("CFrame")
            rot = cf.get("rot") if isinstance(cf, dict) else None
            if not isinstance(rot, list) or len(rot) != 9:
                continue
            lst = joints.setdefault(pname, [])
            entry = (t, tuple(cf["pos"]), quat(rot))
            if lst and lst[-1][0] == t:
                lst[-1] = entry
            else:
                lst.append(entry)
    out = {}
    raw = 0
    for name, keys in joints.items():
        raw += len(keys)
        out[name] = reduce_keys(keys)
    return {"len": length, "loop": bool(props.get("Loop")), "prio": props.get("Priority", 0), "marks": marks, "joints": out}, raw


def emit_anims(world):
    lines = []
    total_raw, total_kept = 0, 0
    for prefix, key, names in ANIM_SETS:
        for name in names:
            ref = world.by_path.get(prefix + name)
            if ref is None or world.cls(ref) != "KeyframeSequence":
                raise SystemExit("missing animation " + prefix + name)
            a, raw = anim_of(world, ref)
            total_raw += raw
            parts = []
            for jname in JOINTS:
                keys = a["joints"].get(jname)
                if not keys:
                    continue
                total_kept += len(keys)
                flat = []
                for t, p, q in keys:
                    flat.extend([t, p[0], p[1], p[2], q[0], q[1], q[2], q[3]])
                parts.append("[" + lua_str(jname) + "]={" + ",".join(fmt(float(v)) for v in flat) + "}")
            marks = ",".join("{" + fmt(float(t)) + "," + lua_str(n) + "}" for t, n in a["marks"])
            lines.append("\t[" + lua_str(key + name) + "] = { len = " + fmt(float(a["len"])) + ", loop = " + fmt(a["loop"]) + ", prio = " + fmt(a["prio"]) + ", marks = {" + marks + "}, joints = {" + ",".join(parts) + "} },")
    return lines, total_raw, total_kept


def mesh_texture(world, ref):
    for c in world.kids.get(ref, []):
        if world.cls(c) == "SurfaceAppearance":
            v = world.props(c).get("ColorMapContent")
            if isinstance(v, str):
                return v
    return None


def emit_node(world, ref, refs, skip_names, depth):
    cls = world.cls(ref)
    if cls in SKIP_CLASSES:
        return None
    props = world.props(ref)
    name = props.get("Name", cls)
    if depth > 0 and name in skip_names:
        return None
    out_cls = "Part" if cls == "MeshPart" else cls
    fields = []
    for k in sorted(props):
        if k in DROP or k == "Name":
            continue
        v = props[k]
        t = world.ptypes.get((cls, k))
        if t is None:
            continue
        if t == 0x22:
            pname = CONTENT.get((k, cls))
            if pname is None:
                if k == "TextureContent" and cls in ("ParticleEmitter", "Trail", "Beam", "Decal", "Texture"):
                    pname = "Texture"
                else:
                    continue
            if cls == "MeshPart":
                continue
            k = pname
        elif k in REFS and t == 0x13:
            if v not in refs:
                continue
        k2 = RENAME.get(k, k)
        if cls == "MeshPart" and k2 in ("MeshId", "TextureID"):
            continue
        lv = value_of(t, v, refs)
        if lv is None:
            continue
        if DEFAULTS.get(cls, {}).get(k2) == lv:
            continue
        fields.append(lua_ident(k2) + "=" + lv)
    extra = []
    if cls == "MeshPart":
        mesh = props.get("MeshContent")
        tex = props.get("TextureContent") or mesh_texture(world, ref)
        size = props.get("size") or [1, 1, 1]
        init = props.get("InitialSize") or size
        scale = [s / i if i else 1 for s, i in zip(size, init)]
        bits = []
        if isinstance(mesh, str):
            bits.append("id=" + lua_str(mesh))
        if isinstance(tex, str):
            bits.append("tex=" + lua_str(tex))
        bits.append("scale=" + nums("v", scale))
        bits.append("init=" + nums("v", init))
        extra.append("mesh={" + ",".join(bits) + "}")
    attrs_in = props.get("Attributes") or {}
    abits = []
    for k in sorted(attrs_in):
        if k.startswith("Rojo_"):
            continue
        av = attr_value(attrs_in[k])
        if av is not None:
            abits.append(lua_ident(k) + "=" + av)
    if abits:
        extra.append("attrs={" + ",".join(abits) + "}")
    if ref in refs:
        extra.append("id=" + str(refs[ref]))
    kids = []
    for c in world.kids.get(ref, []):
        node = emit_node(world, c, refs, skip_names, depth + 1)
        if node:
            kids.append(node)
    body = [lua_str(out_cls), lua_str(name), "{" + ",".join(fields) + "}"]
    if kids or extra:
        body.append("{" + ",".join(kids) + "}")
    s = "{" + ",".join(body)
    if extra:
        s += "," + ",".join(extra)
    return s + "}"


IDENT = __import__("re").compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue"}


def lua_ident(k):
    if IDENT.match(k) and k not in KEYWORDS:
        return k
    return "[" + lua_str(k) + "]"


def collect_refs(world, root, skip_names):
    inside = set()
    stack = [(root, 0)]
    while stack:
        r, d = stack.pop()
        if world.cls(r) in SKIP_CLASSES:
            continue
        if d > 0 and world.props(r).get("Name") in skip_names:
            continue
        inside.add(r)
        for c in world.kids.get(r, []):
            stack.append((c, d + 1))
    wanted = set()
    for r in inside:
        for k in REFS:
            v = world.props(r).get(k)
            if isinstance(v, int) and v in inside and world.ptypes.get((world.cls(r), k)) == 0x13:
                wanted.add(v)
    return {r: i + 1 for i, r in enumerate(sorted(wanted))}


def emit_templates(world):
    lines = []
    for key, path, skip in TEMPLATES:
        ref = world.by_path.get(path)
        if ref is None:
            raise SystemExit("missing template " + path)
        refs = collect_refs(world, ref, set(skip))
        node = emit_node(world, ref, refs, set(skip), 0)
        lines.append("\t" + lua_ident(key) + " = " + node + ",")
    return lines


def clean_rbxm(src_path, out_path):
    d = open(src_path, "rb").read()
    out = bytearray(d[:32])
    pos = 32
    classes = {}
    scripts = ("Script", "LocalScript", "ModuleScript")
    while pos < len(d):
        name = d[pos:pos + 4]
        comp, unc, _ = struct.unpack("<III", d[pos + 4:pos + 16])
        end = pos + 16 + (comp or unc)
        label = name.rstrip(b"\x00").decode()
        if label in ("INST", "PROP"):
            raw = d[pos + 16:end]
            body = lz4_block(raw, unc) if comp else raw
            r = R(body)
            cid = r.u32()
            cname = r.string().decode()
            if label == "INST":
                r.u8()
                classes[cid] = (cname, r.u32())
            else:
                t = r.u8()
                owner, count = classes[cid]
                if cname == "Source" and owner in scripts:
                    new = struct.pack("<I", cid) + struct.pack("<I", len(cname)) + cname.encode() + bytes([t]) + b"\x00\x00\x00\x00" * count
                    out += name + struct.pack("<III", 0, len(new), 0) + new
                    pos = end
                    continue
        out += d[pos:end]
        pos = end
        if label == "END":
            break
    out += d[pos:]
    open(out_path, "wb").write(bytes(out))
    return len(out)


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: build_energy_blade.py MainModule.rbxm Scripts/_data")
    world = World(sys.argv[1])
    out_dir = sys.argv[2]
    anim_lines, raw, kept = emit_anims(world)
    tpl_lines = emit_templates(world)
    anims = os.path.join(out_dir, "EnergyBlade.lua")
    tree = os.path.join(out_dir, "EnergyBladeTree.lua")
    model = os.path.join(out_dir, "EnergyBlade.rbxm")
    open(anims, "w", encoding="utf-8").write("\n".join(["return {", "version = 2,", "anims = {"] + anim_lines + ["},", "}", ""]))
    open(tree, "w", encoding="utf-8").write("\n".join(["return {", "version = 2,", "tree = {"] + tpl_lines + ["},", "}", ""]))
    size = clean_rbxm(sys.argv[1], model)
    print("animation keys", raw, "kept", kept)
    for path in (anims, tree):
        print("wrote", path, os.path.getsize(path), "bytes")
    print("wrote", model, size, "bytes")

main()
