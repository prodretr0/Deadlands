# Builds the 24 Deadlands guns and the PBR texture sheet they share.
# Run: blender --background --factory-startup --python build_guns.py -- <output folder> [render]
# Everything is written in gun space, the same as in the game: +X right, +Y up, forward is -Z, the grip is at 0,0,0.
# 1 unit = 1 stud. Each gun becomes two meshes: <Gun>__Body (textured) and <Gun>__Neon (the glowing pieces).
import bpy, bmesh, math, sys, os, random, json
import numpy as np
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
OUT, RENDER = args[0], "render" in args
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ------------------------------------------------------------- the texture sheet: 4 x 4 surfaces of 512 pixels

N, GRID = 512, 4
CELLS = ["steel", "dark", "pale", "edge", "grip", "carbon", "vent", "panel",
         "cyan", "pink", "yellow", "orange", "lime", "violet", "hazard", "pixel"]
rng = np.random.default_rng(11)
V, U = np.mgrid[0:N, 0:N] / N


def noise(freq_u, freq_v=None):
    freq_v = freq_v or freq_u
    grid = rng.random((freq_v + 1, freq_u + 1))
    x, y = U * freq_u, V * freq_v
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (grid[j, i] * (1 - fx) + grid[j, i + 1] * fx) * (1 - fy) + (grid[j + 1, i] * (1 - fx) + grid[j + 1, i + 1] * fx) * fy


def cloud(start=4):
    return (noise(start) * 8 + noise(start * 2) * 4 + noise(start * 4) * 2 + noise(start * 8)) / 15


def scratches(count, length=0.25):
    out = np.zeros((N, N))
    for _ in range(count):
        x, y, a = rng.random() * N, rng.random() * N, rng.normal(0, 0.5) + (math.pi / 2 if rng.random() < 0.2 else 0)
        steps = int(N * length * rng.random()) + 8
        t = np.arange(steps)
        i, j = (x + t * math.cos(a)).astype(int), (y + t * math.sin(a)).astype(int)
        ok = (i >= 0) & (i < N) & (j >= 0) & (j < N)
        out[j[ok], i[ok]] = np.maximum(out[j[ok], i[ok]], np.sin(t[ok] / steps * math.pi) * (0.4 + 0.6 * rng.random()))
    return out


def rgb(r, g, b):
    return np.array([r, g, b]) / 255


def tint(color, shade):
    return np.clip(color[None, None, :] * shade[..., None], 0, 1)


def mix(a, b, k):
    return a * (1 - k[..., None]) + b * k[..., None]


def metal(color, rough, wear=30, streak=0.12):
    brushed = noise(6, 256) * 0.6 + noise(12, 128) * 0.4
    dirt, scratch = cloud(3), scratches(wear)
    shade = 1 + (brushed - 0.5) * streak * 2 + (dirt - 0.5) * 0.5
    color_map = mix(tint(color, shade), np.ones((N, N, 3)) * 0.8, scratch * 0.5)
    return color_map, brushed * 0.25 - scratch * 0.8, np.ones((N, N)), np.clip(rough + (dirt - 0.5) * 0.35 + (brushed - 0.5) * 0.1 - scratch * 0.1, 0.08, 1)


def paint(color, base=None):
    """Enamel over metal: chipped down to bare steel in places, with scratches."""
    dirt, scratch = cloud(3), scratches(26, 0.18)
    chips = np.clip((cloud(9) - 0.655) * 40, 0, 1)
    bare = np.maximum(chips, scratch * 0.9)
    coat = base if base is not None else np.ones((N, N, 3)) * color
    coat = coat * (0.82 + dirt * 0.36)[..., None]
    grime = np.clip((cloud(4) - 0.52) * 3, 0, 0.45)
    coat = mix(coat, np.ones((N, N, 3)) * rgb(18, 14, 34), grime)
    return mix(coat, tint(rgb(150, 150, 170), 0.8 + dirt * 0.4), bare), 1 - bare * 0.9 + noise(64) * 0.05, bare * 0.95, np.clip(0.3 + dirt * 0.18 + grime * 0.5 - bare * 0.05, 0, 1)


def grip():
    a, b = (U + V) * 28, (U - V) * 28
    knurl = np.minimum(np.abs(a % 1 - 0.5), np.abs(b % 1 - 0.5)) * 2
    knurl = np.clip(knurl * 2.2, 0, 1)
    return tint(rgb(40, 36, 60), 0.55 + knurl * 0.6 + (cloud() - 0.5) * 0.4), knurl * 2.2, np.zeros((N, N)), 0.72 + cloud() * 0.2


def carbon():
    k = 30
    i, j = (U * k).astype(int), (V * k).astype(int)
    over = ((i + j) // 2) % 2
    fu, fv = np.abs(U * k % 1 - 0.5) * 2, np.abs(V * k % 1 - 0.5) * 2
    weave = np.where(over == 0, 1 - fu ** 2, 1 - fv ** 2)
    return tint(rgb(46, 44, 66), np.where(over == 0, 0.75, 1.15) * (0.6 + weave * 0.5)), weave * 0.8, np.full((N, N), 0.25), 0.28 + (1 - weave) * 0.2


def vent():
    k = 14
    y = V * k * 1.1547
    row = np.floor(y)
    x = U * k + (row % 2) * 0.5
    d = np.hypot(x % 1 - 0.5, (y % 1 - 0.5))
    hole = np.clip((0.40 - d) * 14, 0, 1)
    c, h, m, r = metal(rgb(92, 86, 140), 0.38, 10)
    return mix(c, np.ones((N, N, 3)) * 0.012, hole), h - hole * 5, m * (1 - hole), r * (1 - hole) + hole


def panel():
    """Machined plates: seams, bolts and small recesses."""
    c, h, m, r = metal(rgb(100, 90, 160), 0.36, 24)
    seam = np.zeros((N, N))
    for at in (0.0, 0.31, 0.62, 0.8, 1.0):
        seam = np.maximum(seam, np.clip(1 - np.abs(U - at) * N / 2.5, 0, 1))
    for at in (0.0, 0.27, 0.55, 0.77, 1.0):
        seam = np.maximum(seam, np.clip(1 - np.abs(V - at) * N / 2.5, 0, 1))
    bolt = np.zeros((N, N))
    for x in (0.05, 0.26, 0.36, 0.57, 0.67, 0.75, 0.85, 0.95):
        for y in (0.05, 0.22, 0.32, 0.5, 0.6, 0.72, 0.82, 0.95):
            bolt = np.maximum(bolt, np.clip((0.011 - np.hypot(U - x, V - y)) * 300, 0, 1))
    slot = np.zeros((N, N))
    for x, y in ((0.12, 0.38), (0.42, 0.10), (0.42, 0.64), (0.12, 0.86)):
        for i in range(4):
            slot[(np.abs(U - x - i * 0.03) < 0.008) & (np.abs(V - y) < 0.05)] = 1
    dark = np.maximum(seam, slot) * 0.85
    return mix(mix(c, np.ones((N, N, 3)) * 0.02, dark), np.ones((N, N, 3)) * rgb(190, 186, 220), bolt * 0.7), h - seam * 2 - slot * 4 + bolt * 2, m, np.clip(r + dark * 0.4, 0, 1)


def hazard():
    stripe = (((U + V) * 9) % 1 < 0.5)[..., None]
    return paint(None, np.where(stripe, rgb(255, 205, 40), rgb(20, 16, 34)))


def pixels():
    """Arcade camouflage: blocks of violet, pink and cyan."""
    k = 20
    grid = rng.random((k, k)) * 0.5 + rng.random((k // 4, k // 4)).repeat(4, 0).repeat(4, 1) * 0.5
    value = grid[(V * k).astype(int), (U * k).astype(int)]
    colors = [rgb(34, 24, 74), rgb(84, 40, 160), rgb(255, 45, 170), rgb(40, 215, 240)]
    out = np.zeros((N, N, 3))
    for low, color in zip((0, 0.38, 0.56, 0.68), colors):
        out[value >= low] = color
    return paint(None, out)


MAKERS = {
    "steel": lambda: metal(rgb(128, 122, 176), 0.34), "dark": lambda: metal(rgb(60, 55, 90), 0.42, 18), "pale": lambda: metal(rgb(222, 220, 238), 0.27),
    "edge": lambda: metal(rgb(206, 206, 226), 0.22, 60), "grip": grip, "carbon": carbon, "vent": vent, "panel": panel,
    "cyan": lambda: paint(rgb(24, 178, 214)), "pink": lambda: paint(rgb(232, 36, 146)), "yellow": lambda: paint(rgb(250, 196, 36)),
    "orange": lambda: paint(rgb(250, 112, 30)), "lime": lambda: paint(rgb(98, 214, 84)), "violet": lambda: paint(rgb(112, 62, 214)), "hazard": hazard, "pixel": pixels,
}
SIZE = N * GRID
color_sheet, normal_sheet, orm_sheet = np.ones((SIZE, SIZE, 4), np.float32), np.ones((SIZE, SIZE, 4), np.float32), np.ones((SIZE, SIZE, 4), np.float32)
for index, name in enumerate(CELLS):
    c, h, m, r = MAKERS[name]()
    dy, dx = np.gradient(h)
    nx, ny = -dx * 1.3, -dy * 1.3
    size = np.sqrt(nx * nx + ny * ny + 1)
    at = (slice(index // GRID * N, (index // GRID + 1) * N), slice(index % GRID * N, (index % GRID + 1) * N))
    color_sheet[at][..., :3] = c
    normal_sheet[at][..., :3] = np.stack([nx / size, ny / size, 1 / size], -1) * 0.5 + 0.5
    orm_sheet[at][..., 1], orm_sheet[at][..., 2] = r, m


def image(name, data, is_color):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    if not is_color:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.clip(data, 0, 1).astype(np.float32).ravel())
    img.filepath_raw, img.file_format = os.path.join(OUT, name + ".png"), "PNG"
    img.save()
    return img


sheets = [image("guns_color", color_sheet, True), image("guns_normal", normal_sheet, False), image("guns_orm", orm_sheet, False)]
del color_sheet, normal_sheet, orm_sheet

# ------------------------------------------------------------- building blocks

DENSITY, MARGIN = 1 / 2.4, 0.025  # cells per stud, and the part of a cell left unused so that surfaces do not bleed
body = neon = muzzle = None
dice = random.Random(3)


def finish(part, mat, matrix, round_=False):
    """Lays the part out on its surface in the texture sheet, then adds it to the gun."""
    if mat == "neon":
        target = neon
    else:
        target = body
        layer = part.loops.layers.uv.new("UVMap")
        part.normal_update()
        spans = {}
        for face in part.faces:
            n = face.normal
            axis = max(range(3), key=lambda i: abs(n[i]) + (0.001 if i == 0 else 0))
            if round_ and axis != 2:
                axis = 3
            cell = "edge" if face.material_index == 1 and mat not in ("grip", "edge") else mat
            base = None
            for loop in face.loops:
                p = loop.vert.co
                if axis == 3:
                    angle = math.atan2(p.y, p.x)
                    if base is None:
                        base = math.atan2(face.calc_center_median().y, face.calc_center_median().x)
                    angle = base + (angle - base + math.pi) % (2 * math.pi) - math.pi
                    uv = (p.z, angle * math.hypot(p.x, p.y))
                else:
                    uv = {0: (p.z, p.y), 1: (p.z, p.x), 2: (p.x, p.y)}[axis]
                loop[layer].uv = uv
                low, high = spans.setdefault((axis, cell), ([9e9, 9e9], [-9e9, -9e9]))
                for i in (0, 1):
                    low[i], high[i] = min(low[i], uv[i]), max(high[i], uv[i])
            face.tag = True
            face.material_index = axis * 2 + (1 if cell == "edge" and mat != "edge" else 0)
        places = {}
        for key, (low, high) in spans.items():
            usable = 1 - MARGIN * 2
            k = min(DENSITY, usable / max(high[0] - low[0], 1e-6), usable / max(high[1] - low[1], 1e-6))
            free = [usable - (high[i] - low[i]) * k for i in (0, 1)]
            index = CELLS.index(key[1])
            places[key] = (k, [(index % GRID, index // GRID)[i] + MARGIN + dice.random() * free[i] - low[i] * k for i in (0, 1)])
        for face in part.faces:
            axis, worn = face.material_index // 2, face.material_index % 2
            k, shift = places[(axis, "edge" if worn else mat)]
            for loop in face.loops:
                uv = loop[layer].uv
                loop[layer].uv = ((uv[0] * k + shift[0]) / GRID, (uv[1] * k + shift[1]) / GRID)
            face.material_index = 0
    part.transform(matrix)
    temp = bpy.data.meshes.new("temp")
    part.to_mesh(temp)
    part.free()
    target.from_mesh(temp)
    bpy.data.meshes.remove(temp)


def at(pos, tilt=0, roll=0, yaw=0):
    return Matrix.Translation(pos) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z")


def bevel(part, edges, width):
    if width:
        bmesh.ops.bevel(part, geom=edges, offset=width, segments=1, affect="EDGES", clamp_overlap=True, material=1)


def B(size, pos, mat, tilt=0, roll=0, b=None):
    """Box."""
    part = bmesh.new()
    bmesh.ops.create_cube(part, size=1)
    part.transform(Matrix.Diagonal((*size, 1)))
    if mat != "neon":
        bevel(part, part.edges[:], min(0.028, min(size) * 0.22) if b is None else b)
    finish(part, mat, at(pos, tilt, roll))


def BB(size, pos, mat, tilt=0, roll=0, b=None):
    """A box on both sides."""
    for s in (-1, 1):
        B(size, (s * pos[0], pos[1], pos[2]), mat, tilt, s * roll, b)


def C(radius, length, pos, mat, axis="z", sides=14, front=None, tilt=0, b=0.015):
    """Cylinder. front is the radius at the muzzle end."""
    part = bmesh.new()
    bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=radius if front is None else front, radius2=radius, depth=length)
    if mat != "neon":
        bevel(part, [e for e in part.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], min(b, length * 0.2))
    turn = {"z": Matrix.Identity(4), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X")}[axis]
    finish(part, mat, at(pos, tilt) @ turn, True)


def T(outer, inner, length, pos, mat, axis="z", sides=14):
    """Tube: a hollow muzzle, a band or a ring."""
    part = bmesh.new()
    loops = []
    for i in range(sides):
        a = 2 * math.pi * i / sides
        loops.append([part.verts.new((r * math.cos(a), r * math.sin(a), z)) for r, z in ((inner, -length / 2), (outer, -length / 2), (outer, length / 2), (inner, length / 2))])
    for i in range(sides):
        a, c = loops[i], loops[(i + 1) % sides]
        for j in range(4):
            part.faces.new((a[j], c[j], c[(j + 1) % 4], a[(j + 1) % 4]))
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    turn = {"z": Matrix.Identity(4), "x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X")}[axis]
    finish(part, mat, at(pos) @ turn, True)


def P(points, width, mat, x=0, b=0.03):
    """A side view outline, as (z, y) points, given a width."""
    part = bmesh.new()
    face = part.faces.new([part.verts.new((-width / 2, y, z)) for z, y in points])
    out = bmesh.ops.extrude_face_region(part, geom=[face])
    for v in [g for g in out["geom"] if isinstance(g, bmesh.types.BMVert)]:
        v.co.x = width / 2
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    if mat != "neon":
        bevel(part, part.edges[:], b)
    finish(part, mat, Matrix.Translation((x, 0, 0)))


def PP(points, width, mat, x, b=0.012):
    for s in (-1, 1):
        P(points, width, mat, s * x, b)


# ------------------------------------------------------------- shared gun parts

def handle(mat="grip", size=1.0, tilt=0.16, plate="steel"):
    s = size
    P([(-0.13 * s, 0.05), (0.2 * s, 0.05), (0.2 * s + tilt * 0.6, -0.3 * s), (0.2 * s + tilt, -0.68 * s), (-0.1 * s + tilt, -0.7 * s), (-0.09 * s + tilt * 0.4, -0.32 * s)], 0.26 * s, mat, b=0.045)
    B((0.29 * s, 0.07, 0.36 * s), (0, -0.71 * s, 0.05 * s + tilt), plate, tilt=2)


def guard(y=-0.3, z=-0.14, length=0.42):
    B((0.09, 0.045, length), (0, y, z - length / 2), "dark")
    B((0.09, 0.045, 0.28), (0, y + 0.1, z - length - 0.05), "dark", tilt=52)
    P([(z - 0.12, -0.02), (z - 0.04, -0.02), (z - 0.07, y + 0.1), (z - 0.15, y + 0.06)], 0.05, "pale", b=0.01)


def rail(z0, z1, y, width=0.24):
    count = max(2, int(abs(z1 - z0) / 0.15))
    B((width * 0.8, 0.05, abs(z1 - z0)), (0, y, (z0 + z1) / 2), "dark")
    for i in range(count):
        B((width, 0.045, 0.075), (0, y + 0.035, z0 + (z1 - z0) * (i + 0.5) / count), "steel", b=0.008)


def barrel(z0, z1, y, radius=0.09, mat="dark", x=0, bore=True):
    C(radius, abs(z1 - z0), (x, y, (z0 + z1) / 2), mat)
    if bore:
        T(radius * 1.25, radius * 0.6, 0.14, (x, y, z1), "pale")


def brake(z, y, radius=0.15, length=0.34, mat="steel"):
    global muzzle
    T(radius, radius * 0.5, length, (0, y, z - length / 2), mat)
    for i in range(2):
        BB((0.03, radius * 0.7, 0.05), (radius * 0.92, y, z - length * (0.35 + i * 0.32)), "dark", b=0)
    muzzle = (0, y, z - length)


def scope(z, y, length=0.9, radius=0.13, bell=0.19, mat="dark", band="pink", lens=True):
    C(radius, length, (0, y, z), mat, sides=16)
    C(radius * 1.02, 0.12, (0, y, z - length / 2 - 0.05), mat, sides=16, front=bell)
    C(bell, 0.26, (0, y, z - length / 2 - 0.22), mat, sides=16)
    C(bell * 0.86, 0.2, (0, y, z + length / 2 + 0.05), mat, sides=16)
    T(radius * 1.12, radius * 0.9, 0.08, (0, y, z - length * 0.32), band, sides=16)
    C(0.065, 0.13, (0, y + radius + 0.04, z), "steel", "y", 10)
    C(0.065, 0.13, (radius + 0.04, y, z), "steel", "x", 10)
    for s in (-1, 1):
        B((0.13, 0.17, 0.12), (0, y - radius - 0.04, z + s * length * 0.3), "steel")
    if lens:
        C(bell * 0.8, 0.03, (0, y, z - length / 2 - 0.355), "neon", sides=16)
        C(bell * 0.62, 0.02, (0, y, z + length / 2 + 0.155), "neon", sides=16)


def sights(rear, front, y, front_y=None):
    BB((0.05, 0.1, 0.09), (0.06, y + 0.04, rear), "dark")
    y = front_y or y
    B((0.05, 0.12, 0.08), (0, y + 0.05, front), "dark")
    B((0.03, 0.035, 0.02), (0, y + 0.095, front + 0.045), "neon")


def clip(z, y, height, mat="dark", depth=0.36, width=0.25, curve=0.0, base="steel"):
    """A magazine; curve pushes its foot forward."""
    steps = 4 if curve else 1
    front, back = [], []
    for i in range(steps + 1):
        t = i / steps
        push = -curve * t * t
        front.append((z - depth / 2 + push, y - height * t))
        back.append((z + depth / 2 + push, y - height * t + (curve * 0.25 * t)))
    P(front + back[::-1], width, mat, b=0.025)
    B((width + 0.04, 0.08, depth + 0.05), (0, y - height + curve * 0.1, z - curve), base, tilt=math.degrees(-curve * 0.7))
    BB((0.015, height * 0.55, 0.05), (width / 2 + 0.004, y - height * 0.45, z - curve * 0.25), "steel", b=0)


def drum(z, y, radius, width=0.42, mat="dark", face="steel"):
    C(radius, width, (0, y, z), mat, "x", 18, b=0.04)
    for s in (-1, 1):
        C(radius * 0.72, 0.05, (s * (width / 2 + 0.015), y, z), face, "x", 18)
        T(radius * 0.86, radius * 0.76, 0.03, (s * (width / 2 + 0.01), y, z), "neon", "x", 18)
        C(radius * 0.2, 0.06, (s * (width / 2 + 0.05), y, z), "pale", "x", 8)


def strip(z0, z1, y, x, height=0.05, tilt=0):
    BB((0.03, height, abs(z1 - z0)), (x, y, (z0 + z1) / 2), "neon", tilt)


def solid_stock(z0, z1, top, mat, drop=0.62, width=0.28, pad="grip"):
    P([(z0, top), (z1, top + 0.03), (z1, top - drop), (z1 - 0.28, top - drop * 0.92), (z0 + 0.3, top - drop * 0.52), (z0, top - drop * 0.5)], width, mat, b=0.04)
    B((width * 0.96, drop * 1.02, 0.1), (0, top - drop * 0.49, z1 + 0.05), pad)


def frame_stock(z0, z1, top, mat, drop=0.66, width=0.2):
    middle = z1 - 0.13
    B((width, 0.13, z1 - z0), (0, top - 0.06, (z0 + z1) / 2), "steel")
    P([(z0, top - 0.24), (z0 + 0.14, top - 0.13), (z1 - 0.1, top - drop + 0.02), (z1 - 0.24, top - drop)], width * 0.8, mat, b=0.02)
    P([(middle, top + 0.02), (z1, top + 0.02), (z1, top - drop), (middle, top - drop)], width * 1.35, mat, b=0.03)
    B((width * 1.3, drop * 1.03, 0.08), (0, top - drop * 0.48, z1 + 0.04), "grip")


def wire_stock(z0, z1, y, spread=0.14, mat="steel"):
    for s in (-1, 1):
        C(0.04, z1 - z0, (s * spread, y, (z0 + z1) / 2), mat, sides=8)
    P([(z1 - 0.06, y + 0.1), (z1 + 0.06, y + 0.1), (z1 + 0.08, y - 0.52), (z1 - 0.02, y - 0.52)], spread * 2 + 0.12, "grip", b=0.03)


def fins(z0, z1, y, x, count, size, mat="dark", tilt=0):
    for i in range(count):
        BB((0.03, size, 0.055), (x, y, z0 + (z1 - z0) * (i + 0.5) / count), mat, tilt, b=0)


# ------------------------------------------------------------- the guns

def ashwrit():  # rifle, all-rounder: slotted hot-pink furniture and a short scope
    P([(0.22, 0.02), (0.22, 0.5), (0.05, 0.6), (-1.12, 0.6), (-1.28, 0.48), (-1.28, 0.02), (-1.1, -0.1), (-0.05, -0.1)], 0.44, "panel")
    PP([(0.1, 0.12), (0.1, 0.42), (-0.55, 0.46), (-0.7, 0.3), (-0.6, 0.12)], 0.05, "steel", 0.23)
    strip(-0.52, 0.04, 0.3, 0.262, 0.07)
    P([(-1.25, 0.5), (-2.3, 0.44), (-2.42, 0.32), (-2.42, 0.1), (-1.25, -0.04)], 0.36, "pink")
    fins(-1.4, -2.3, 0.27, 0.185, 5, 0.2, "dark", 18)
    barrel(-2.3, -2.85, 0.28, 0.085)
    brake(-2.8, 0.28, 0.13, 0.34)
    C(0.055, 0.6, (0, 0.1, -2.5), "pale", sides=10)
    handle(); guard()
    clip(-0.78, -0.08, 0.86, "dark", 0.4, 0.26, 0.2, "pink")
    frame_stock(0.2, 1.45, 0.46, "pink", 0.74)
    rail(0.1, -1.05, 0.63)
    scope(-0.42, 0.92, 0.7, 0.11, 0.155, band="pink")
    return "pink", None


def duskrattle():  # light and fast: carbon, short, wire stock
    P([(0.2, 0.0), (0.2, 0.44), (-0.95, 0.52), (-1.1, 0.4), (-1.1, 0.02), (-0.9, -0.08)], 0.36, "carbon")
    B((0.38, 0.1, 0.7), (0, 0.02, -0.5), "violet")
    strip(-0.95, -0.15, 0.42, 0.185, 0.035)
    P([(-1.08, 0.42), (-1.95, 0.36), (-2.05, 0.22), (-1.9, 0.02), (-1.08, 0.0)], 0.3, "vent")
    B((0.32, 0.08, 0.86), (0, 0.42, -1.5), "violet", tilt=4)
    barrel(-1.95, -2.4, 0.22, 0.075)
    brake(-2.34, 0.22, 0.11, 0.26, "violet")
    handle(tilt=0.2); guard(-0.28)
    clip(-0.68, -0.05, 0.95, "carbon", 0.3, 0.2, 0.34, "violet")
    wire_stock(0.18, 1.12, 0.3, 0.12)
    P([(-1.4, 0.02), (-1.62, 0.02), (-1.72, -0.4), (-1.52, -0.42)], 0.18, "grip", b=0.03)
    rail(0.05, -0.9, 0.53, 0.2)
    sights(-0.05, -1.75, 0.6, 0.47)
    return "orange", None


def thornvolt():  # slow and exact: glowing coils round an open barrel
    P([(0.24, -0.02), (0.24, 0.42), (-0.1, 0.62), (-0.95, 0.62), (-1.2, 0.36), (-1.2, -0.02), (-1.0, -0.14), (-0.1, -0.1)], 0.46, "steel")
    PP([(0.05, 0.1), (-0.1, 0.46), (-0.85, 0.48), (-1.05, 0.3), (-1.0, 0.08)], 0.05, "cyan", 0.24)
    barrel(-1.2, -2.8, 0.28, 0.075, "pale", bore=False)
    for i in range(6):
        z = -1.35 - i * 0.24
        T(0.2, 0.1, 0.07, (0, 0.28, z), "dark")
        T(0.165, 0.1, 0.09, (0, 0.28, z - 0.11), "neon")
    BB((0.07, 0.1, 1.6), (0.2, 0.05, -1.95), "cyan", roll=20)
    B((0.1, 0.07, 1.6), (0, 0.52, -1.95), "steel")
    for i in range(3):  # thorns
        P([(-1.4 - i * 0.5, 0.54), (-1.22 - i * 0.5, 0.54), (-1.46 - i * 0.5, 0.76)], 0.06, "pale", b=0.01)
    brake(-2.72, 0.28, 0.17, 0.3, "cyan")
    handle(tilt=0.12, plate="cyan"); guard()
    clip(-0.7, -0.1, 0.5, "panel", 0.5, 0.3, 0, "cyan")
    BB((0.02, 0.28, 0.08), (0.16, -0.32, -0.7), "neon")
    solid_stock(0.22, 1.4, 0.42, "panel", 0.72)
    P([(0.5, 0.45), (1.25, 0.48), (1.2, 0.58), (0.6, 0.55)], 0.2, "cyan", b=0.02)
    scope(-0.42, 0.88, 0.5, 0.12, 0.15, band="cyan")
    return "cyan", None


def marrowhymn():  # heavy: drum magazine, carry handle, bipod legs folded under
    P([(0.25, -0.05), (0.25, 0.52), (-1.3, 0.56), (-1.45, 0.42), (-1.45, -0.1), (-0.2, -0.14)], 0.52, "panel")
    P([(-0.1, 0.55), (-1.25, 0.58), (-1.2, 0.68), (-0.2, 0.66)], 0.42, "orange", b=0.02)
    PP([(-0.95, 0.05), (-0.95, 0.4), (-1.4, 0.4), (-1.4, 0.0)], 0.05, "hazard", 0.265)
    C(0.2, 1.05, (0, 0.24, -1.95), "vent", sides=16)
    for z in (-1.5, -2.42):
        T(0.235, 0.17, 0.12, (0, 0.24, z), "orange", sides=16)
    barrel(-2.4, -2.9, 0.24, 0.1)
    brake(-2.82, 0.24, 0.17, 0.36)
    drum(-0.78, -0.38, 0.42, 0.44, "dark", "orange")
    B((0.24, 0.2, 0.34), (0, -0.06, -0.78), "steel")
    handle(); guard(length=0.3)
    P([(-0.35, 0.66), (-0.48, 0.92), (-1.0, 0.92), (-1.12, 0.66), (-0.98, 0.66), (-0.92, 0.82), (-0.55, 0.82), (-0.48, 0.66)], 0.14, "steel", b=0.02)
    BB((0.07, 0.09, 0.9), (0.13, -0.02, -1.9), "steel", tilt=-4)
    solid_stock(0.23, 1.4, 0.48, "orange", 0.76, 0.32)
    B((0.33, 0.12, 0.3), (0, 0.1, 0.9), "dark")
    sights(-0.02, -2.42, 0.55, 0.46)
    strip(-0.75, -0.05, 0.34, 0.27, 0.05)
    return "orange", None


def lastcoin():  # the starter pistol: a coin set in each side
    P([(0.25, 0.14), (0.27, 0.42), (-1.0, 0.44), (-1.12, 0.34), (-1.12, 0.14)], 0.33, "steel")
    P([(0.2, -0.06), (0.24, 0.15), (-1.0, 0.15), (-1.0, 0.0), (-0.6, -0.08)], 0.28, "yellow", b=0.02)
    fins(0.2, -0.12, 0.29, 0.168, 4, 0.2)
    for s in (-1, 1):
        C(0.13, 0.05, (s * 0.175, 0.27, -0.42), "yellow", "x", 18)
        T(0.165, 0.135, 0.035, (s * 0.175, 0.27, -0.42), "neon", "x", 18)
        B((0.02, 0.12, 0.04), (s * 0.205, 0.27, -0.42), "edge", b=0)
    barrel(-1.0, -1.22, 0.3, 0.09)
    brake(-1.14, 0.29, 0.15, 0.2, "pale")
    handle("grip", 1.0, 0.18, "yellow"); guard(-0.26, -0.14, 0.34)
    B((0.18, 0.08, 0.36), (0, -0.09, -0.72), "dark")
    P([(0.2, 0.42), (0.34, 0.5), (0.3, 0.36)], 0.08, "dark", b=0.01)
    sights(0.12, -0.96, 0.44)
    return "cyan", None


def bonedial():  # heavy revolver with a dial for a cylinder
    P([(0.26, 0.1), (0.2, 0.5), (-0.62, 0.52), (-0.62, 0.42), (-0.12, 0.42), (-0.12, 0.02), (-0.62, 0.02), (-0.62, -0.1), (0.1, -0.1)], 0.26, "pale")
    C(0.235, 0.46, (0, 0.22, -0.37), "steel", sides=12, b=0.03)
    for i in range(6):
        a = math.radians(i * 60 + 30)
        C(0.05, 0.48, (math.cos(a) * 0.15, 0.22 + math.sin(a) * 0.15, -0.37), "dark", sides=8, b=0)
        B((0.05, 0.05, 0.24), (math.cos(a) * 0.232, 0.22 + math.sin(a) * 0.232, -0.36), "neon", roll=i * 60 + 30)
    P([(-0.6, 0.5), (-1.55, 0.48), (-1.55, 0.18), (-0.95, 0.1), (-0.6, -0.08)], 0.22, "pale")
    P([(-0.62, 0.5), (-1.5, 0.48), (-1.44, 0.58), (-0.7, 0.6)], 0.1, "pink", b=0.015)
    fins(-0.78, -1.4, 0.24, 0.115, 4, 0.12, "dark", 20)
    barrel(-1.5, -1.64, 0.36, 0.095, "steel")
    global muzzle
    muzzle = (0, 0.36, -1.7)
    handle("grip", 1.08, 0.24, "pink"); guard(-0.27, -0.12, 0.34)
    P([(0.18, 0.42), (0.38, 0.58), (0.4, 0.48), (0.26, 0.3)], 0.09, "dark", b=0.015)
    sights(0.02, -1.4, 0.56)
    return "pink", None


def pixelfang():  # machine pistol in arcade camouflage, long magazine
    P([(0.26, 0.06), (0.26, 0.46), (-0.78, 0.5), (-0.98, 0.36), (-0.98, 0.06)], 0.36, "pixel")
    P([(0.2, -0.06), (0.24, 0.08), (-0.9, 0.08), (-0.78, -0.08)], 0.3, "dark", b=0.02)
    for i in range(3):  # pixel steps on the nose
        B((0.38, 0.13, 0.13), (0, 0.4 - i * 0.13, -0.98 - i * 0.07), ("lime", "violet", "lime")[i], b=0.012)
    barrel(-0.95, -1.28, 0.26, 0.075)
    brake(-1.2, 0.26, 0.12, 0.16, "lime")
    strip(-0.7, -0.1, 0.3, 0.186, 0.06)
    handle("grip", 0.95, 0.14, "lime"); guard(-0.26, -0.13, 0.32)
    clip(0.15, -0.6, 0.62, "dark", 0.26, 0.2, 0, "lime")
    rail(0.15, -0.65, 0.51, 0.18)
    sights(0.14, -0.72, 0.52)
    P([(-0.62, -0.05), (-0.82, -0.05), (-0.86, -0.36), (-0.7, -0.38)], 0.16, "grip", b=0.025)
    return "lime", None


def hushpenny():  # silenced and exact
    P([(0.24, 0.12), (0.28, 0.4), (-0.92, 0.4), (-0.98, 0.12)], 0.29, "dark")
    P([(0.2, -0.05), (0.22, 0.13), (-0.9, 0.13), (-0.8, -0.03)], 0.25, "steel", b=0.02)
    BB((0.03, 0.06, 0.9), (0.146, 0.2, -0.36), "violet", b=0.006)
    C(0.155, 1.05, (0, 0.27, -1.5), "carbon", sides=16, b=0.03)
    for z in (-1.02, -1.98):
        T(0.172, 0.06, 0.09, (0, 0.27, z), "violet", sides=16)
    T(0.162, 0.13, 0.03, (0, 0.27, -1.22), "neon", sides=16)
    global muzzle
    muzzle = (0, 0.27, -2.04)
    handle("grip", 0.96, 0.17, "violet"); guard(-0.25, -0.13, 0.32)
    B((0.13, 0.13, 0.4), (0, -0.1, -0.66), "steel")
    C(0.05, 0.04, (0, -0.1, -0.88), "neon", sides=10)
    P([(0.05, 0.4), (0.0, 0.58), (-0.3, 0.58), (-0.36, 0.4)], 0.2, "dark", b=0.025)
    B((0.13, 0.1, 0.02), (0, 0.5, 0.03), "neon")
    B((0.04, 0.08, 0.06), (0, 0.44, -0.88), "pale")
    return "violet", None


def gutterbloom():  # three barrels that open like petals
    P([(0.22, -0.02), (0.18, 0.44), (-0.1, 0.56), (-0.95, 0.56), (-1.08, 0.4), (-1.08, -0.06), (-0.1, -0.1)], 0.48, "panel")
    PP([(-0.08, 0.12), (-0.12, 0.42), (-0.82, 0.42), (-0.86, 0.12)], 0.05, "orange", 0.245)
    for i in range(3):
        BB((0.06, 0.22, 0.1), (0.285, 0.27, -0.24 - i * 0.2), "pink")
        BB((0.065, 0.05, 0.105), (0.286, 0.18, -0.24 - i * 0.2), "neon")
    for i in range(3):
        a = math.radians(90 + i * 120)
        x, y = math.cos(a) * 0.125, 0.3 + math.sin(a) * 0.125
        C(0.1, 1.6, (x, y, -1.8), "dark")
        T(0.15, 0.075, 0.2, (x * 1.12, 0.3 + (y - 0.3) * 1.12, -2.62), "orange")
    T(0.27, 0.2, 0.12, (0, 0.3, -1.2), "pale", sides=18)
    T(0.27, 0.2, 0.12, (0, 0.3, -2.3), "pale", sides=18)
    P([(-1.35, 0.12), (-2.1, 0.12), (-2.16, -0.02), (-2.0, -0.16), (-1.42, -0.16), (-1.3, -0.02)], 0.42, "orange", b=0.045)
    for i in range(4):
        B((0.44, 0.3, 0.055), (0, -0.03, -1.5 - i * 0.15), "dark")
    handle(tilt=0.2); guard()
    solid_stock(0.18, 1.35, 0.36, "orange", 0.72, 0.32)
    B((0.24, 0.09, 0.6), (0, 0.42, 0.88), "grip")
    sights(-0.1, -2.3, 0.55)
    global muzzle
    muzzle = (0, 0.3, -2.74)
    return "orange", None


def tombspray():  # automatic: big drum, squared shroud
    P([(0.24, -0.04), (0.24, 0.5), (-1.05, 0.54), (-1.15, 0.4), (-1.15, -0.08)], 0.48, "steel")
    B((0.42, 0.42, 1.1), (0, 0.28, -1.68), "vent")
    B((0.46, 0.1, 1.16), (0, 0.5, -1.68), "lime")
    BB((0.05, 0.1, 1.16), (0.215, 0.07, -1.68), "lime", b=0.01)
    barrel(-2.2, -2.42, 0.28, 0.14)
    brake(-2.3, 0.28, 0.2, 0.26, "dark")
    drum(-0.72, -0.42, 0.47, 0.5, "lime", "dark")
    B((0.3, 0.2, 0.4), (0, -0.06, -0.72), "dark")
    handle(plate="lime"); guard(length=0.2)
    P([(-1.4, 0.05), (-1.64, 0.05), (-1.72, -0.42), (-1.5, -0.44)], 0.22, "grip", b=0.035)
    frame_stock(0.22, 1.2, 0.44, "dark", 0.66, 0.24)
    strip(-0.95, -0.05, 0.36, 0.25, 0.06)
    rail(0.12, -1.0, 0.55)
    sights(0.05, -2.1, 0.56)
    return "lime", None


def rustchoir():  # long organ-pipe gun, tight spread
    P([(0.22, 0.0), (0.16, 0.42), (-0.2, 0.54), (-1.0, 0.54), (-1.1, 0.4), (-1.1, -0.05), (-0.1, -0.1)], 0.42, "panel")
    PP([(0.0, 0.1), (-0.15, 0.42), (-0.95, 0.44), (-0.95, 0.1)], 0.04, "cyan", 0.215)
    strip(-0.8, -0.2, 0.26, 0.24, 0.05)
    C(0.14, 2.1, (0, 0.36, -2.1), "steel", sides=16)
    T(0.2, 0.1, 0.32, (0, 0.36, -3.12), "cyan", sides=16)
    for i, length in enumerate((1.75, 1.35)):  # pipes that end one after the other
        for s in (-1, 1):
            C(0.065, length, (s * (0.17 - i * 0.05), 0.2 - i * 0.13, -1.05 - length / 2), "pale", sides=10)
            T(0.08, 0.04, 0.07, (s * (0.17 - i * 0.05), 0.2 - i * 0.13, -1.05 - length), "neon", sides=10)
    for z in (-1.3, -2.05):
        T(0.27, 0.2, 0.1, (0, 0.27, z), "dark", sides=16)
    P([(-1.42, 0.0), (-1.95, 0.0), (-1.9, -0.18), (-1.48, -0.18)], 0.34, "cyan", b=0.04)
    handle(tilt=0.2, plate="cyan"); guard()
    solid_stock(0.16, 1.42, 0.36, "carbon", 0.72, 0.28)
    B((0.29, 0.5, 0.1), (0, 0.04, 1.18), "cyan")
    sights(-0.15, -2.95, 0.54)
    global muzzle
    muzzle = (0, 0.36, -3.3)
    return "cyan", None


def slagknuckle():  # short double barrel, hazard stripes, knuckle guard
    P([(0.24, -0.04), (0.18, 0.42), (-0.12, 0.54), (-0.62, 0.52), (-0.7, 0.36), (-0.66, -0.1), (-0.1, -0.12)], 0.56, "steel")
    PP([(-0.08, 0.05), (-0.1, 0.4), (-0.56, 0.4), (-0.56, 0.02)], 0.05, "hazard", 0.285)
    for s in (-1, 1):
        C(0.155, 1.25, (s * 0.165, 0.32, -1.3), "dark", sides=16)
        T(0.195, 0.115, 0.22, (s * 0.165, 0.32, -1.92), "yellow", sides=16)
        T(0.12, 0.09, 0.03, (s * 0.165, 0.32, -1.82), "neon", sides=16)
    B((0.1, 0.07, 1.2), (0, 0.46, -1.3), "pale")
    for z in (-0.8, -1.5):
        B((0.7, 0.4, 0.12), (0, 0.32, z), "steel")
    P([(-0.85, 0.16), (-1.6, 0.16), (-1.66, 0.02), (-1.5, -0.14), (-0.9, -0.14)], 0.5, "hazard", b=0.045)
    handle("grip", 1.05, 0.22, "yellow")
    P([(-0.12, -0.12), (-0.24, -0.12), (-0.3, -0.62), (0.05, -0.82), (0.1, -0.72), (-0.18, -0.55)], 0.16, "yellow", b=0.02)
    for i in range(3):
        B((0.18, 0.12, 0.1), (0, -0.24 - i * 0.16, -0.28), "pale", tilt=6)
    P([(0.18, 0.32), (0.55, 0.2), (0.62, -0.08), (0.5, -0.12), (0.2, 0.02)], 0.3, "grip", b=0.05)
    sights(-0.12, -1.85, 0.5)
    strip(-0.52, -0.14, 0.46, 0.29, 0.04)
    global muzzle
    muzzle = (0, 0.32, -2.04)
    return "yellow", None


def mournline():  # the classic long bolt-action
    P([(0.26, 0.02), (0.22, 0.46), (-1.05, 0.52), (-1.2, 0.42), (-1.2, 0.04)], 0.38, "steel")
    P([(0.3, -0.02), (0.26, 0.1), (-2.0, 0.12), (-2.1, 0.0), (-1.7, -0.14), (-0.2, -0.14)], 0.32, "violet", b=0.035)
    strip(-0.95, -0.15, 0.32, 0.195, 0.05)
    C(0.15, 0.9, (0, 0.32, -1.6), "vent", sides=16)
    barrel(-1.9, -3.55, 0.32, 0.078, bore=False)
    for i in range(3):
        T(0.11, 0.07, 0.06, (0, 0.32, -2.25 - i * 0.4), "pale")
    brake(-3.45, 0.32, 0.15, 0.42, "violet")
    C(0.045, 0.36, (0.33, 0.32, 0.02), "pale", "x", 10)
    C(0.085, 0.12, (0.54, 0.32, 0.02), "dark", "x", 12)
    clip(-0.7, -0.1, 0.42, "dark", 0.42, 0.24, 0, "violet")
    handle(tilt=0.2, plate="violet"); guard(-0.32)
    P([(0.24, 0.36), (0.9, 0.46), (1.4, 0.44), (1.4, -0.36), (1.18, -0.36), (0.9, -0.04), (0.28, -0.02)], 0.26, "violet", b=0.045)
    P([(0.62, 0.02), (0.92, 0.1), (1.12, -0.12), (1.08, 0.24), (0.66, 0.26)], 0.28, "dark", b=0.015)
    B((0.26, 0.82, 0.1), (0, 0.04, 1.45), "grip")
    BB((0.06, 0.07, 0.85), (0.15, -0.06, -1.95), "steel", tilt=-6)
    rail(0.1, -1.05, 0.53, 0.2)
    scope(-0.42, 0.9, 1.15, 0.12, 0.2, band="violet")
    return "violet", None


def needlemoon():  # slim semi-automatic with a crescent stock
    P([(0.2, 0.04), (0.2, 0.42), (-1.1, 0.46), (-1.35, 0.32), (-1.25, 0.04)], 0.32, "pale")
    P([(-0.2, 0.05), (-1.25, 0.05), (-1.9, 0.12), (-1.9, 0.02), (-1.15, -0.1), (-0.2, -0.1)], 0.26, "cyan", b=0.025)
    barrel(-1.3, -3.7, 0.27, 0.055, "steel", bore=False)
    C(0.11, 0.7, (0, 0.27, -1.65), "carbon", sides=14)
    C(0.055, 0.5, (0, 0.27, -3.85), "pale", sides=12, front=0.03)
    for i in range(4):
        T(0.09, 0.05, 0.04, (0, 0.27, -2.3 - i * 0.3), "neon")
    moon = [(0.55 + math.cos(math.radians(a)) * 0.62, -0.02 + math.sin(math.radians(a)) * 0.56) for a in range(-100, 101, 25)]
    inner = [(0.40 + math.cos(math.radians(a)) * 0.50, -0.02 + math.sin(math.radians(a)) * 0.43) for a in range(85, -86, -25)]
    P(moon + inner, 0.2, "cyan", b=0.02)
    P([(0.18, 0.4), (0.18, 0.2), (0.5, 0.36), (0.5, 0.5)], 0.18, "pale", b=0.02)
    P([(1.12, 0.3), (1.24, 0.3), (1.24, -0.36), (1.12, -0.36)], 0.22, "grip", b=0.02)
    handle(size=0.94, tilt=0.18, plate="cyan"); guard(-0.27)
    clip(-0.62, -0.05, 0.56, "steel", 0.34, 0.2, 0.08, "cyan")
    strip(-0.9, -0.1, 0.26, 0.165, 0.04)
    rail(0.05, -0.95, 0.47, 0.18)
    scope(-0.4, 0.8, 0.8, 0.1, 0.15, "pale", "cyan")
    global muzzle
    muzzle = (0, 0.27, -4.1)
    return "cyan", None


def coldparish():  # anti-everything: huge square barrel and frost vents
    P([(0.3, -0.05), (0.24, 0.52), (-0.1, 0.62), (-1.3, 0.62), (-1.5, 0.45), (-1.5, -0.1), (-0.2, -0.14)], 0.54, "panel")
    PP([(-0.25, 0.08), (-0.25, 0.48), (-1.3, 0.48), (-1.38, 0.3), (-1.38, 0.0)], 0.05, "pale", 0.275)
    B((0.34, 0.36, 1.3), (0, 0.3, -2.1), "steel", b=0.05)
    B((0.24, 0.26, 1.0), (0, 0.3, -3.15), "dark", b=0.04)
    for i in range(6):
        BB((0.04, 0.22, 0.07), (0.172, 0.3, -1.65 - i * 0.18), "neon", tilt=22)
    B((0.44, 0.38, 0.2), (0, 0.3, -3.62), "pale", b=0.04)
    B((0.5, 0.42, 0.2), (0, 0.3, -3.9), "pale", b=0.04)
    B((0.26, 0.26, 0.5), (0, 0.3, -3.75), "dark")
    C(0.09, 0.04, (0, 0.3, -4.01), "dark")
    C(0.05, 0.42, (0.42, 0.34, 0.0), "pale", "x", 10)
    C(0.1, 0.14, (0.66, 0.34, 0.0), "cyan", "x", 12)
    clip(-0.85, -0.1, 0.5, "steel", 0.62, 0.34, 0, "cyan")
    handle(size=1.05, tilt=0.16, plate="cyan"); guard(-0.34, -0.16, 0.36)
    P([(0.26, 0.46), (1.5, 0.5), (1.5, -0.42), (1.1, -0.42), (0.95, -0.1), (0.28, -0.02)], 0.36, "steel", b=0.05)
    B((0.3, 0.14, 0.7), (0, 0.54, 0.95), "grip")
    B((0.38, 0.95, 0.14), (0, 0.04, 1.56), "grip")
    BB((0.07, 0.09, 1.0), (0.2, 0.0, -2.2), "cyan", tilt=-5)
    rail(0.1, -1.2, 0.64)
    scope(-0.5, 1.04, 1.2, 0.145, 0.24, band="cyan")
    global muzzle
    muzzle = (0, 0.3, -4.03)
    return "cyan", None


def farlantern():  # light marksman gun with a lantern hung under the barrel
    P([(0.22, 0.0), (0.18, 0.42), (-0.9, 0.5), (-1.1, 0.4), (-1.1, 0.0), (-0.2, -0.1)], 0.4, "carbon")
    P([(0.1, 0.42), (-0.95, 0.5), (-1.0, 0.58), (0.0, 0.54)], 0.3, "yellow", b=0.02)
    barrel(-1.05, -2.75, 0.28, 0.08, bore=False)
    P([(-1.08, 0.44), (-1.85, 0.4), (-1.95, 0.24), (-1.85, 0.1), (-1.08, 0.02)], 0.28, "yellow")
    fins(-1.2, -1.8, 0.25, 0.145, 4, 0.16)
    brake(-2.65, 0.28, 0.13, 0.3)
    # the lantern
    B((0.07, 0.12, 0.07), (0, 0.16, -2.22), "dark")
    C(0.19, 0.06, (0, 0.08, -2.22), "yellow", "y", 8)
    C(0.12, 0.3, (0, -0.1, -2.22), "neon", "y", 8)
    for i in range(4):
        a = math.radians(45 + i * 90)
        B((0.03, 0.34, 0.03), (math.cos(a) * 0.15, -0.1, -2.22 + math.sin(a) * 0.15), "dark", b=0)
    C(0.19, 0.06, (0, -0.29, -2.22), "yellow", "y", 8)
    handle(tilt=0.18, plate="yellow"); guard()
    clip(-0.68, -0.06, 0.6, "dark", 0.36, 0.22, 0.1, "yellow")
    frame_stock(0.18, 1.38, 0.42, "yellow", 0.72)
    strip(-0.9, -0.2, 0.24, 0.205, 0.05)
    rail(0.05, -0.85, 0.57, 0.2)
    scope(-0.4, 0.9, 0.55, 0.12, 0.21, band="yellow")
    return "yellow", None


def buzzgrave():  # the all-round SMG
    P([(0.24, -0.02), (0.24, 0.5), (-0.92, 0.54), (-1.05, 0.4), (-1.05, 0.02), (-0.85, -0.1)], 0.42, "steel")
    PP([(0.1, 0.1), (0.1, 0.42), (-0.4, 0.44), (-0.52, 0.28), (-0.46, 0.1)], 0.04, "pink", 0.215)
    strip(-0.36, 0.02, 0.27, 0.242, 0.06)
    fins(-0.58, -0.95, 0.24, 0.215, 3, 0.3, "dark", 25)
    C(0.17, 0.6, (0, 0.29, -1.32), "vent", sides=16)
    T(0.2, 0.14, 0.1, (0, 0.29, -1.08), "pink", sides=16)
    barrel(-1.55, -1.75, 0.29, 0.085)
    brake(-1.66, 0.29, 0.14, 0.22)
    P([(-0.9, -0.04), (-1.12, -0.04), (-1.22, -0.46), (-1.02, -0.5)], 0.2, "grip", b=0.035)
    clip(-0.46, -0.08, 0.92, "dark", 0.3, 0.22, 0.24, "pink")
    handle(plate="pink"); guard(length=0.16)
    wire_stock(0.22, 1.06, 0.32, 0.14)
    rail(0.1, -0.88, 0.56)
    sights(0.02, -0.82, 0.6)
    return "pink", None


def hexwasp():  # tiny and fastest: striped tail, wing sights
    P([(0.3, 0.02), (0.24, 0.42), (-0.6, 0.5), (-0.85, 0.34), (-0.85, 0.04), (-0.5, -0.08)], 0.4, "hazard")
    C(0.2, 0.42, (0, 0.24, -0.98), "vent", sides=6, b=0.02)
    T(0.23, 0.17, 0.08, (0, 0.24, -0.82), "yellow", sides=6)
    barrel(-1.15, -1.4, 0.24, 0.065)
    C(0.13, 0.3, (0, 0.24, -1.36), "yellow", sides=6, front=0.07)
    PP([(0.05, 0.44), (-0.2, 0.86), (-0.62, 0.92), (-0.5, 0.52)], 0.03, "carbon", 0.13, 0.008)
    PP([(-0.04, 0.5), (-0.24, 0.8), (-0.5, 0.84), (-0.42, 0.55)], 0.045, "neon", 0.13)
    P([(0.28, 0.4), (0.62, 0.34), (0.98, 0.16), (1.12, -0.02), (0.72, 0.04), (0.28, 0.08)], 0.26, "hazard", b=0.04)
    C(0.05, 0.3, (0, 0.0, 1.1), "pale", sides=8, front=0.05, tilt=-38)
    handle(size=0.95, plate="yellow"); guard(-0.26, -0.13, 0.26)
    clip(0.14, -0.62, 0.55, "dark", 0.26, 0.2, 0, "yellow")
    P([(-0.6, -0.04), (-0.8, 0.0), (-0.9, -0.36), (-0.72, -0.4)], 0.18, "grip", b=0.03)
    strip(-0.5, 0.0, 0.26, 0.205, 0.04)
    global muzzle
    muzzle = (0, 0.24, -1.55)
    return "yellow", None


def cindertick():  # slower, harder hitting: side magazine and a hot barrel jacket
    P([(0.22, 0.0), (0.22, 0.44), (-0.7, 0.48), (-0.86, 0.38), (-0.86, 0.0)], 0.38, "dark")
    B((0.3, 0.09, 0.9), (0, 0.49, -0.3), "orange")
    C(0.16, 1.05, (0, 0.25, -1.36), "vent", sides=16)
    C(0.115, 1.0, (0, 0.25, -1.36), "neon", sides=10)
    for z in (-0.92, -1.36, -1.82):
        T(0.195, 0.15, 0.09, (0, 0.25, z), "orange", sides=16)
    barrel(-1.85, -2.0, 0.25, 0.085)
    brake(-1.92, 0.25, 0.13, 0.2)
    B((0.3, 0.22, 0.36), (-0.24, 0.2, -0.6), "steel")
    B((0.85, 0.17, 0.26), (-0.72, 0.18, -0.6), "carbon", roll=4)
    B((0.07, 0.21, 0.3), (-1.14, 0.15, -0.6), "orange", roll=4)
    handle(plate="orange"); guard()
    solid_stock(0.2, 1.1, 0.4, "orange", 0.6, 0.24)
    B((0.26, 0.1, 0.36), (0, 0.12, 0.62), "dark")
    BB((0.04, 0.09, 0.3), (0.195, 0.3, -0.12), "steel", b=0.01)
    strip(-0.75, -0.05, 0.12, 0.196, 0.035)
    sights(0.05, -1.82, 0.52, 0.43)
    return "orange", None


def mudvesper():  # big magazine lying along the top
    P([(0.26, -0.02), (0.26, 0.38), (-1.05, 0.42), (-1.18, 0.3), (-1.18, 0.0), (-0.9, -0.1)], 0.42, "panel")
    C(0.19, 1.3, (0, 0.6, -0.5), "lime", sides=18, b=0.04)
    for i in range(5):
        T(0.205, 0.18, 0.05, (0, 0.6, -0.05 - i * 0.22), "dark", sides=18)
    C(0.13, 0.04, (0, 0.6, 0.165), "neon", sides=14)
    B((0.3, 0.12, 0.2), (0, 0.44, 0.02), "steel")
    B((0.3, 0.12, 0.2), (0, 0.44, -1.0), "steel")
    P([(-1.15, 0.32), (-1.6, 0.3), (-1.68, 0.16), (-1.15, -0.02)], 0.32, "lime")
    fins(-1.2, -1.55, 0.16, 0.165, 3, 0.18)
    barrel(-1.6, -1.9, 0.2, 0.08)
    brake(-1.8, 0.2, 0.13, 0.22)
    P([(-0.7, -0.05), (-1.05, -0.05), (-1.12, -0.4), (-0.95, -0.46), (-0.72, -0.2)], 0.2, "grip", b=0.035)
    handle(plate="lime"); guard()
    frame_stock(0.24, 1.15, 0.34, "lime", 0.6)
    strip(-1.0, -0.1, 0.2, 0.216, 0.06)
    B((0.05, 0.12, 0.08), (0, 0.86, -1.0), "dark")
    return "lime", None


def salt_and_cinder():  # a clean pair: pale slide, one cool light and one warm
    P([(0.25, 0.14), (0.27, 0.4), (-0.9, 0.44), (-1.08, 0.32), (-1.08, 0.14)], 0.31, "pale")
    P([(0.2, -0.06), (0.24, 0.15), (-0.96, 0.15), (-0.96, 0.02), (-0.5, -0.08)], 0.27, "dark", b=0.02)
    PP([(-0.18, 0.2), (-0.26, 0.36), (-0.72, 0.38), (-0.82, 0.22)], 0.03, "dark", 0.155)
    strip(-0.72, -0.3, 0.29, 0.172, 0.05)
    fins(0.2, -0.08, 0.27, 0.16, 3, 0.18)
    barrel(-1.0, -1.2, 0.28, 0.08)
    brake(-1.1, 0.28, 0.125, 0.2, "steel")
    handle("grip", 0.98, 0.18, "pale"); guard(-0.26, -0.14, 0.32)
    P([(-0.52, -0.04), (-0.96, 0.02), (-0.96, -0.08), (-0.62, -0.18)], 0.16, "steel", b=0.02)
    sights(0.12, -0.9, 0.43)
    return "cyan", "orange"


def moth_and_ember():  # machine pistols with folded wings
    P([(0.24, 0.02), (0.24, 0.42), (-0.72, 0.46), (-0.86, 0.34), (-0.86, 0.02)], 0.33, "violet")
    PP([(0.42, 0.62), (0.05, 0.5), (-0.5, 0.34), (-0.55, 0.2), (-0.1, 0.18), (0.26, 0.3)], 0.035, "pale", 0.195, 0.01)
    for s in (-1, 1):
        T(0.085, 0.05, 0.03, (s * 0.218, 0.32, -0.02), "neon", "x", 12)
    strip(-0.46, -0.16, 0.27, 0.216, 0.035)
    C(0.11, 0.42, (0, 0.24, -1.05), "vent", sides=12)
    brake(-1.2, 0.24, 0.12, 0.2, "orange")
    handle("grip", 0.94, 0.14, "orange"); guard(-0.24, -0.13, 0.3)
    clip(0.15, -0.6, 0.5, "dark", 0.25, 0.19, 0, "orange")
    B((0.2, 0.1, 0.5), (0, -0.02, -0.58), "orange")
    sights(0.1, -0.76, 0.45)
    return "violet", "orange"


def twin_tokens():  # hand cannons: octagonal barrels and a token slot
    P([(0.28, 0.08), (0.22, 0.52), (-0.55, 0.56), (-0.62, 0.02), (0.05, -0.1)], 0.36, "yellow")
    C(0.17, 1.0, (0, 0.34, -1.05), "steel", sides=8, b=0.025)
    T(0.215, 0.11, 0.2, (0, 0.34, -1.55), "yellow", sides=8)
    T(0.205, 0.16, 0.08, (0, 0.34, -0.7), "pale", sides=8)
    B((0.1, 0.08, 0.95), (0, 0.52, -1.05), "dark")
    B((0.2, 0.16, 0.7), (0, 0.1, -0.9), "dark")
    for s in (-1, 1):
        C(0.17, 0.05, (s * 0.19, 0.28, -0.24), "dark", "x", 18)
        T(0.17, 0.135, 0.06, (s * 0.195, 0.28, -0.24), "pale", "x", 18)
        B((0.03, 0.2, 0.05), (s * 0.215, 0.28, -0.24), "neon")
    P([(0.18, 0.44), (0.4, 0.64), (0.42, 0.52), (0.28, 0.32)], 0.1, "dark", b=0.015)
    handle("grip", 1.08, 0.24, "pale"); guard(-0.27, -0.13, 0.34)
    sights(0.0, -1.45, 0.57)
    global muzzle
    muzzle = (0, 0.34, -1.66)
    return "yellow", "pink"


def crook_and_candle():  # sawn-off shotgun pistols
    P([(0.26, 0.04), (0.18, 0.44), (-0.42, 0.5), (-0.52, 0.36), (-0.5, -0.08), (0.05, -0.1)], 0.4, "steel")
    PP([(0.08, 0.1), (0.04, 0.36), (-0.36, 0.38), (-0.36, 0.06)], 0.04, "violet", 0.205)
    for y in (0.36, 0.13):  # over and under
        C(0.12, 0.8, (0, y, -0.88), "dark", sides=14)
        T(0.15, 0.09, 0.16, (0, y, -1.28), "violet", sides=14)
    B((0.3, 0.46, 0.12), (0, 0.24, -0.62), "pale")
    BB((0.05, 0.16, 0.5), (0.13, 0.24, -0.9), "violet", b=0.012)
    BB((0.03, 0.06, 0.4), (0.16, 0.24, -0.9), "neon")
    # the crook: a hooked butt
    P([(-0.13, 0.05), (0.24, 0.12), (0.42, -0.2), (0.5, -0.56), (0.4, -0.78), (0.18, -0.8), (0.2, -0.64), (0.3, -0.56), (0.2, -0.36), (0.0, -0.3)], 0.27, "grip", b=0.045)
    B((0.29, 0.08, 0.16), (0, -0.74, 0.18), "violet", tilt=-10)
    guard(-0.27, -0.1, 0.3)
    P([(0.16, 0.38), (0.36, 0.5), (0.36, 0.4), (0.24, 0.28)], 0.16, "dark", b=0.015)
    # the candle: a little flame for a front sight
    C(0.035, 0.09, (0, 0.5, -1.22), "pale", "y", 8)
    C(0.008, 0.11, (0, 0.595, -1.22), "neon", "y", 6, front=0.034)
    global muzzle
    muzzle = (0, 0.25, -1.38)
    return "violet", "yellow"


# (name, function, size). The order is the weapon number in the game, so new guns go at the end.
GUNS = [
    ("Ashwrit", ashwrit, 1.0), ("Lastcoin", lastcoin, 1.15), ("Gutterbloom", gutterbloom, 1.0), ("Mournline", mournline, 0.95), ("Buzzgrave", buzzgrave, 1.05), ("SaltAndCinder", salt_and_cinder, 1.15),
    ("Duskrattle", duskrattle, 1.0), ("Thornvolt", thornvolt, 1.0), ("Marrowhymn", marrowhymn, 1.0),
    ("Bonedial", bonedial, 1.05), ("Pixelfang", pixelfang, 1.12), ("Hushpenny", hushpenny, 1.1),
    ("Tombspray", tombspray, 0.98), ("Rustchoir", rustchoir, 0.95), ("Slagknuckle", slagknuckle, 1.0),
    ("Needlemoon", needlemoon, 0.92), ("Coldparish", coldparish, 0.92), ("Farlantern", farlantern, 0.98),
    ("Hexwasp", hexwasp, 1.1), ("Cindertick", cindertick, 1.0), ("Mudvesper", mudvesper, 1.05),
    ("MothAndEmber", moth_and_ember, 1.12), ("TwinTokens", twin_tokens, 1.02), ("CrookAndCandle", crook_and_candle, 1.1),
]
GLOW = {"cyan": (40, 235, 255), "pink": (255, 45, 170), "yellow": (255, 225, 60), "orange": (255, 130, 40), "lime": (120, 255, 120), "violet": (165, 95, 255)}

# ------------------------------------------------------------- materials

pbr = bpy.data.materials.new("GunMetal")
pbr.use_nodes = True
nodes, links = pbr.node_tree.nodes, pbr.node_tree.links
shader = nodes["Principled BSDF"]
textures = []
for sheet in sheets:
    node = nodes.new("ShaderNodeTexImage")
    node.image = sheet
    textures.append(node)
links.new(textures[0].outputs["Color"], shader.inputs["Base Color"])
normal = nodes.new("ShaderNodeNormalMap")
links.new(textures[1].outputs["Color"], normal.inputs["Color"])
links.new(normal.outputs["Normal"], shader.inputs["Normal"])
split = nodes.new("ShaderNodeSeparateColor")
links.new(textures[2].outputs["Color"], split.inputs["Color"])
links.new(split.outputs["Green"], shader.inputs["Roughness"])
links.new(split.outputs["Blue"], shader.inputs["Metallic"])
glows = {}
for name, color in GLOW.items():
    m = bpy.data.materials.new("Glow_" + name)
    m.use_nodes = True
    linear = [(c / 255) ** 2.2 for c in color] + [1]
    s = m.node_tree.nodes["Principled BSDF"]
    s.inputs["Base Color"].default_value, s.inputs["Emission Color"].default_value, s.inputs["Emission Strength"].default_value = linear, linear, 1.6
    glows[name] = m

# ------------------------------------------------------------- build and write out

TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
report, objects, problems = {}, {}, []
for gun, build, size in GUNS:
    body, neon, muzzle = bmesh.new(), bmesh.new(), None
    body.loops.layers.uv.new("UVMap")
    glow, second = build()
    entry = {"glow": GLOW[glow], "glow2": GLOW[second or glow], "muzzle": [round(v * size, 4) for v in muzzle]}
    for role, bm, material in (("Body", body, pbr), ("Neon", neon, glows[glow])):
        bm.transform(Matrix.Scale(size, 4))
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        loose = [f for f in bm.faces if f.calc_area() < 1e-9]
        bmesh.ops.delete(bm, geom=loose, context="FACES")
        xs, ys, zs = zip(*[v.co for v in bm.verts])
        low, high = (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))
        bm.transform(TO_BLENDER)
        data = bpy.data.meshes.new(f"{gun}__{role}")
        bm.to_mesh(data)
        bm.free()
        data.materials.append(material)
        data.shade_smooth()
        data.set_sharp_from_angle(angle=math.radians(35))
        obj = bpy.data.objects.new(data.name, data)
        scene.collection.objects.link(obj)
        objects[data.name] = obj
        entry[role] = {"tris": len(data.polygons), "size": [round(high[i] - low[i], 4) for i in range(3)], "center": [round((high[i] + low[i]) / 2, 4) for i in range(3)]}
        if len(data.polygons) > 10000:
            problems.append(data.name)
    report[gun] = entry
json.dump(report, open(os.path.join(OUT, "guns.json"), "w"), indent=1)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "deadlands_guns.glb"), export_format="GLB", export_yup=True, export_apply=True, export_cameras=False, export_lights=False, export_image_format="JPEG", export_image_quality=92)
if "blend" in args:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "deadlands_guns.blend"))
print("GUNS", len(report), "TRIS", {g: r["Body"]["tris"] + r["Neon"]["tris"] for g, r in report.items()}, "OVER", problems, "KB", os.path.getsize(os.path.join(OUT, "deadlands_guns.glb")) // 1024)

if RENDER:
    engines = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items}
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 8
    scene.render.resolution_x, scene.render.resolution_y = 1280, 860
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.09, 0.07, 0.17, 1)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type, cam.data.ortho_scale = "ORTHO", 11
    cam.location = (30, 0, 0)
    cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)
    for where, color, power, wide in (((10, -9, 9), (1, 0.95, 0.9), 2600, 5), ((9, 10, 3), (0.3, 0.8, 1), 1900, 6), ((8, 0, -10), (1, 0.25, 0.65), 1500, 6), ((4, 3, 12), (0.8, 0.8, 1), 1500, 8)):
        data = bpy.data.lights.new("L", "AREA")
        data.color, data.energy, data.size = color, power, wide
        o = bpy.data.objects.new("L", data)
        o.location = where
        o.rotation_euler = (-Vector(where)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(o)
    SHEETS = {"rifles": [0, 6, 7, 8], "pistols": [1, 9, 10, 11], "shotguns": [2, 12, 13, 14], "snipers": [3, 15, 16, 17], "smgs": [4, 18, 19, 20], "duals": [5, 21, 22, 23]}
    for title, picks in SHEETS.items():
        for o in objects.values():
            o.hide_render = True
        longest = max(report[GUNS[i][0]]["Body"]["size"][2] for i in picks)
        zoom = min(4.75 / longest, 3.0 / max(report[GUNS[i][0]]["Body"]["size"][1] for i in picks))
        for slot, i in enumerate(picks):
            gun = GUNS[i][0]
            center = report[gun]["Body"]["center"]
            for role in ("Body", "Neon"):
                o = objects[f"{gun}__{role}"]
                o.hide_render = False
                middle = Matrix.Translation(-(TO_BLENDER @ Vector(center)))
                o.matrix_world = Matrix.Translation((0, -2.7 + (slot % 2) * 5.4, 1.75 - (slot // 2) * 3.5)) @ Matrix.Rotation(math.radians(9), 4, "Y") @ Matrix.Rotation(math.radians(-24), 4, "Z") @ Matrix.Scale(zoom, 4) @ middle
        scene.render.filepath = os.path.join(OUT, f"preview_{title}.png")
        bpy.ops.render.render(write_still=True)
