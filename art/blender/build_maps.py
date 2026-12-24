# Builds the Deadlands map kit (meshes, tileable PBR textures and collision shapes) and lays out both maps.
# Run: blender --background --factory-startup --python build_maps.py -- <output folder> [render] [blend]
# Game space: +X right, +Y up, 1 unit = 1 stud, the ground is y = 0. Red's side is -X and Blue's is +X.
# Each piece becomes one mesh per surface, <Piece>__<Surface>. Pieces are placed many times, so the game loads each mesh once.
# Maps are laid out for Red only. Blue's half is the same half turned by 180 degrees, so the sides are always fair.
import bpy, bmesh, math, sys, os, random, json
import numpy as np
from mathutils import Vector, Matrix, Euler

args = sys.argv[sys.argv.index("--") + 1:]
OUT, RENDER = args[0], "render" in args
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ------------------------------------------------------------- tileable textures, 512 pixels

N = 512
rng = np.random.default_rng(23)
V, U = np.mgrid[0:N, 0:N] / N


def noise(fu, fv=None):
    fv = fv or fu
    grid = rng.random((fv, fu))
    x, y = U * fu, V * fv
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    i2, j2 = (i + 1) % fu, (j + 1) % fv  # wraps round, so the edges meet
    return (grid[j, i] * (1 - fx) + grid[j, i2] * fx) * (1 - fy) + (grid[j2, i] * (1 - fx) + grid[j2, i2] * fx) * fy


def cloud(start=4):
    return (noise(start) * 8 + noise(start * 2) * 4 + noise(start * 4) * 2 + noise(start * 8)) / 15


def cells(count):
    """Distance to the nearest and second nearest of some scattered points, wrapping round. Also which one is nearest."""
    pts = rng.random((count, 2))
    best, second, who = np.full((N, N), 9.0), np.full((N, N), 9.0), np.zeros((N, N), int)
    for k, (px, py) in enumerate(pts):
        dx, dy = np.abs(U - px), np.abs(V - py)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
        near = d < best
        second = np.where(near, best, np.minimum(second, d))
        who = np.where(near, k, who)
        best = np.where(near, d, best)
    return best, second, rng.random(count)[who]


def rgb(r, g, b):
    return np.array([r, g, b]) / 255


def tint(color, shade):
    return np.clip(color[None, None, :] * shade[..., None], 0, 1)


def mix(a, b, k):
    return a * (1 - k[..., None]) + b * k[..., None]


def flat(value):
    return np.full((N, N), float(value))


# each returns colour, height, metalness, roughness
def dirt():
    c, (d, e, w) = cloud(3), cells(90)
    stone = np.clip((0.022 - d) * 90, 0, 1) * (w > 0.55)
    col = mix(tint(rgb(176, 128, 92), 0.78 + c * 0.44), tint(rgb(150, 128, 122), 0.8 + w * 0.4), stone)
    return col, c * 5 + stone * 4 + noise(64) * 0.8, flat(0), 0.93 - stone * 0.2


def grass():
    c, blades = cloud(3), noise(128, 32) * 0.6 + noise(90, 90) * 0.4
    return tint(rgb(104, 164, 84), 0.66 + c * 0.42 + blades * 0.26), blades * 3 + c * 3, flat(0), flat(0.92)


def road():
    c, grit = cloud(3), noise(170)
    d, e, _ = cells(9)
    crack = np.clip(1 - (e - d) * 190, 0, 1) * (noise(5) > 0.52)
    col = tint(rgb(132, 104, 110), 0.76 + c * 0.32 + (grit - 0.5) * 0.24)
    return mix(col, tint(rgb(54, 42, 58), flat(1)), crack * 0.8), grit * 1.4 + c * 2 - crack * 4, flat(0), 0.88 - c * 0.1


def slabs(k, gap):
    fx, fy = U * k % 1, V * k % 1
    edge = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) / k * N
    tone = rng.random((k, k))[(V * k).astype(int), (U * k).astype(int)]
    return np.clip(1 - edge / gap, 0, 1), tone


def pave():
    seam, tone = slabs(4, 3)
    c = cloud(5)
    return mix(tint(rgb(196, 192, 204), 0.74 + c * 0.28 + tone * 0.14), tint(rgb(84, 78, 96), flat(1)), seam * 0.8), c * 2 - seam * 5 + noise(100) * 0.6, flat(0), 0.8 + c * 0.1


def rock():
    d, e, w = cells(34)
    c = cloud(4)
    ridge = np.clip(1 - (e - d) * 90, 0, 1) * np.clip((noise(6) - 0.45) * 4, 0, 1)
    return tint(rgb(160, 134, 138), 0.74 + w * 0.1 + c * 0.36 - ridge * 0.1), w * 2.5 + c * 7 - ridge * 2, flat(0), 0.86 - c * 0.12


def plaster():
    c = cloud(3)
    patch = np.clip((cloud(4) - 0.6) * 14, 0, 1)
    streak = np.clip((noise(48, 3) - 0.62) * 2, 0, 1)
    return tint(rgb(232, 230, 236), 0.86 + c * 0.2 - patch * 0.16 - streak * 0.1), c * 2 + noise(110) * 1.2 - patch * 2.5, flat(0), 0.82 + patch * 0.1


def paint():
    c = cloud(3)
    chips = np.clip((cloud(14) - 0.735) * 40, 0, 1)
    grime = np.clip((cloud(4) - 0.54) * 2.6, 0, 0.35)
    col = mix(tint(rgb(236, 234, 242), 0.86 + c * 0.2 - grime), tint(rgb(150, 142, 160), 0.8 + c * 0.4), chips)
    return col, 1.5 - chips * 2.5 + noise(70) * 0.3, chips * 0.9, np.clip(0.42 + c * 0.2 + grime * 0.6, 0, 1)


def dark():
    seam, tone = slabs(2, 2.5)
    c, brushed = cloud(3), noise(6, 200)
    bolt = np.zeros((N, N))
    for x in (0.06, 0.44, 0.56, 0.94):
        for y in (0.06, 0.44, 0.56, 0.94):
            bolt = np.maximum(bolt, np.clip((0.013 - np.hypot(U - x, V - y)) * 260, 0, 1))
    col = mix(tint(rgb(92, 88, 118), 0.74 + c * 0.34 + brushed * 0.12 + tone * 0.1), tint(rgb(26, 22, 40), flat(1)), seam * 0.9)
    return mix(col, tint(rgb(160, 156, 190), flat(1)), bolt * 0.6), brushed * 0.5 - seam * 5 + bolt * 3, 0.85 - seam * 0.6, 0.42 + c * 0.22


def wood():
    board = np.floor(V * 5)
    seam = np.clip(1 - np.minimum(V * 5 % 1, 1 - V * 5 % 1) / 5 * N / 2.5, 0, 1)
    grain = noise(5, 128) * 0.6 + noise(9, 200) * 0.4
    tone = rng.random(5)[board.astype(int) % 5]
    return mix(tint(rgb(206, 142, 86), 0.62 + grain * 0.42 + tone * 0.22), tint(rgb(60, 34, 30), flat(1)), seam * 0.85), grain * 2 - seam * 5, flat(0), 0.74 + grain * 0.14


def leaf():
    d, e, w = cells(150)
    c = cloud(3)
    return tint(rgb(214, 236, 206), 0.66 + w * 0.26 + c * 0.2), w * 4 + (e - d) * 40, flat(0), flat(0.86)


def cloth():
    weave = (np.sin(U * math.tau * 64) * np.sin(V * math.tau * 64)) * 0.5 + 0.5
    c = cloud(4)
    return tint(rgb(222, 196, 146), 0.74 + c * 0.3 + weave * 0.08), weave * 1.2 + c * 3, flat(0), flat(0.94)


# name: (maker, studs covered by one repeat, bump strength)
SURFACES = {"Dirt": (dirt, 18, 1.0), "Grass": (grass, 16, 0.8), "Road": (road, 18, 1.0), "Pave": (pave, 16, 1.0), "Rock": (rock, 24, 1.1), "Plaster": (plaster, 14, 0.9),
            "Paint": (paint, 12, 0.8), "Dark": (dark, 8, 0.9), "Wood": (wood, 6, 1.0), "Leaf": (leaf, 10, 1.0), "Cloth": (cloth, 6, 1.0)}
materials = {}


def image(name, data, is_color):
    img = bpy.data.images.new(name, N, N, alpha=False)
    if not is_color:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.concatenate([np.clip(data, 0, 1), np.ones((N, N, 1))], -1).astype(np.float32).ravel())
    img.filepath_raw, img.file_format = os.path.join(OUT, name + ".png"), "PNG"
    img.save()
    return img


for name, (maker, _, bump) in SURFACES.items():
    c, h, m, r = maker()
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    nx, ny = -dx * bump, -dy * bump
    size = np.sqrt(nx * nx + ny * ny + 1)
    sheets = [image(f"map_{name}_color", c, True), image(f"map_{name}_normal", np.stack([nx / size, ny / size, 1 / size], -1) * 0.5 + 0.5, False),
              image(f"map_{name}_orm", np.stack([np.ones((N, N)), np.clip(r, 0, 1), np.clip(m, 0, 1)], -1), False)]
    mat = bpy.data.materials.new("Map" + name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    tex = []
    for sheet in sheets:
        node = nodes.new("ShaderNodeTexImage")
        node.image = sheet
        tex.append(node)
    links.new(tex[0].outputs["Color"], shader.inputs["Base Color"])
    normal, split = nodes.new("ShaderNodeNormalMap"), nodes.new("ShaderNodeSeparateColor")
    links.new(tex[1].outputs["Color"], normal.inputs["Color"])
    links.new(normal.outputs["Normal"], shader.inputs["Normal"])
    links.new(tex[2].outputs["Color"], split.inputs["Color"])
    links.new(split.outputs["Green"], shader.inputs["Roughness"])
    links.new(split.outputs["Blue"], shader.inputs["Metallic"])
    materials[name] = mat
glow = bpy.data.materials.new("MapNeon")
glow.use_nodes = True
materials["Neon"] = glow

# ------------------------------------------------------------- building blocks

pieces, solids, current = {}, {}, None
dice = random.Random(5)


def piece(name):
    global current
    current = name
    pieces[name], solids[name] = {}, []


def turn(rot):
    return Matrix.Rotation(math.radians(rot[0]), 4, "X") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[2]), 4, "Z")


def add(part, mat, pos=(0, 0, 0), rot=(0, 0, 0)):
    """Moves a part into place, lays the texture on by position, and adds it to the current piece."""
    part.transform(Matrix.Translation(pos) @ turn(rot))
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    part.normal_update()
    if mat != "Neon":
        layer = part.loops.layers.uv.new("UVMap")
        repeat = SURFACES[mat][1]
        for face in part.faces:
            n = face.normal
            axis = max(range(3), key=lambda i: abs(n[i]) + (0.01 if i == 1 else 0))
            for loop in face.loops:
                p = loop.vert.co
                uv = {0: (p.z, p.y), 1: (p.x, p.z), 2: (p.x, p.y)}[axis]
                loop[layer].uv = (uv[0] / repeat, uv[1] / repeat)
    if mat not in pieces[current]:
        pieces[current][mat] = bmesh.new()
        if mat != "Neon":
            pieces[current][mat].loops.layers.uv.new("UVMap")
    temp = bpy.data.meshes.new("temp")
    part.to_mesh(temp)
    part.free()
    pieces[current][mat].from_mesh(temp)
    bpy.data.meshes.remove(temp)


def solid(size, pos, rot=(0, 0, 0), wedge=False):
    solids[current].append(("W" if wedge else "B", size, pos, rot))


def box(size, pos, mat, rot=(0, 0, 0), b=None, hit=False):
    part = bmesh.new()
    bmesh.ops.create_cube(part, size=1)
    part.transform(Matrix.Diagonal((*size, 1)))
    b = min(0.18, min(size) * 0.15) if b is None else b
    if b and mat != "Neon":
        bmesh.ops.bevel(part, geom=part.edges[:], offset=b, segments=1, affect="EDGES", clamp_overlap=True)
    add(part, mat, pos, rot)
    if hit:
        solid(size, pos, rot)


def tube(radius, length, pos, mat, sides=8, axis="x", top=None, spin=0, rot=(0, 0, 0), b=0):
    part = bmesh.new()
    bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=radius, radius2=radius if top is None else top, depth=length)
    part.transform(Matrix.Rotation(math.radians(spin), 4, "Z"))
    if b:
        bmesh.ops.bevel(part, geom=[e for e in part.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], offset=b, segments=1, affect="EDGES")
    part.transform({"x": Matrix.Rotation(math.pi / 2, 4, "Y"), "y": Matrix.Rotation(-math.pi / 2, 4, "X"), "z": Matrix.Identity(4)}[axis])
    add(part, mat, pos, rot)


def prism(points, width, mat, pos=(0, 0, 0), rot=(0, 0, 0), b=0):
    """An outline of (z, y) points, given a width along x."""
    part = bmesh.new()
    face = part.faces.new([part.verts.new((-width / 2, y, z)) for z, y in points])
    out = bmesh.ops.extrude_face_region(part, geom=[face])
    for v in [g for g in out["geom"] if isinstance(g, bmesh.types.BMVert)]:
        v.co.x = width / 2
    if b:
        bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
        bmesh.ops.bevel(part, geom=part.edges[:], offset=b, segments=1, affect="EDGES", clamp_overlap=True)
    add(part, mat, pos, rot)


def blob(size, pos, mat, seed, detail=1, rough=0.16):
    r = random.Random(seed)
    part = bmesh.new()
    bmesh.ops.create_icosphere(part, subdivisions=detail, radius=0.5)
    for v in part.verts:
        v.co *= 1 + r.uniform(-rough, rough)
    part.transform(Matrix.Diagonal((*size, 1)))
    add(part, mat, pos)


def ramp(width, height, length, pos, mat, yaw=0):
    """Low at -z, high at +z before turning. pos is the middle of the bottom."""
    prism([(-length / 2, 0), (length / 2, 0), (length / 2, height)], width, mat, pos, (0, yaw, 0))
    solid((width, height, length), (pos[0], pos[1] + height / 2, pos[2]), (0, yaw, 0), wedge=True)


def wall(axis, at, a, b, y0, y1, mat, openings=(), thick=1.0, trim="Wood"):
    """A wall with doors and windows. axis is the direction it runs in. openings are (middle, width, bottom, top)."""
    def put(lo, hi, low, high):
        if hi - lo < 0.05 or high - low < 0.05:
            return
        size = (hi - lo, high - low, thick) if axis == "x" else (thick, high - low, hi - lo)
        mid = ((lo + hi) / 2, (low + high) / 2, at) if axis == "x" else (at, (low + high) / 2, (lo + hi) / 2)
        box(size, mid, mat, b=0, hit=True)
    x = a
    for mid, width, low, high in sorted(openings):
        put(x, mid - width / 2, y0, y1)
        put(mid - width / 2, mid + width / 2, y0, low)
        put(mid - width / 2, mid + width / 2, high, y1)
        x = mid + width / 2
        t = thick + 0.5
        for side in (-1, 1):
            c, h = mid + side * (width / 2 + 0.15), high - low
            box((0.6, h + 0.6, t) if axis == "x" else (t, h + 0.6, 0.6), (c, (low + high) / 2, at) if axis == "x" else (at, (low + high) / 2, c), trim, b=0.08)
        for y in ((high,) if low <= y0 + 0.1 else (low, high)):
            box((width + 1.2, 0.6, t + 0.3) if axis == "x" else (t + 0.3, 0.6, width + 1.2), (mid, y, at) if axis == "x" else (at, y, mid), trim, b=0.08)
    put(x, b, y0, y1)


# ------------------------------------------------------------- the kit: canyon

piece("HexContainer")  # 26 long, lying along x
R = 5.0
APO = R * math.cos(math.pi / 8)
tube(R - 0.25, 25, (0, APO, 0), "Paint", 8, spin=22.5)
for x in (-12.6, -6.4, 0, 6.4, 12.6):
    tube(R, 0.9 if abs(x) < 12 else 1.4, (x, APO, 0), "Paint", 8, spin=22.5, b=0.15)
for s in (-1, 1):
    tube(R * 0.78, 0.5, (s * 13.2, APO, 0), "Dark", 8, spin=22.5, b=0.1)
    box((0.4, 0.7, 4.6), (s * 13.5, APO, 0), "Paint")
    box((0.3, 0.35, 3.2), (s * 13.55, APO + 1.7, 0), "Neon")
SIDE = 2 * R * math.sin(math.pi / 8)
for a in (0, 45, 90, 135):
    solid((26.6, SIDE, APO * 2), (0, APO, 0), (a, 0, 0))

piece("LeanContainer")  # one end up on a block, so you can run up it
LEAN = 17
lift = Matrix.Translation((0, 8.2, 0)) @ turn((0, 0, LEAN))
for size, x, mat in ((R - 0.25, 25, "Paint"),):
    tube(size, x, (0, 8.2, 0), mat, 8, spin=22.5, rot=(0, 0, LEAN))
for x in (-12.6, -6.4, 0, 6.4, 12.6):
    tube(R, 0.9 if abs(x) < 12 else 1.4, tuple(lift @ Vector((x, 0, 0))), "Paint", 8, spin=22.5, rot=(0, 0, LEAN), b=0.15)
for s in (-1, 1):
    tube(R * 0.78, 0.5, tuple(lift @ Vector((s * 13.2, 0, 0))), "Dark", 8, spin=22.5, rot=(0, 0, LEAN))
for a in (0, 45, 90, 135):
    q = (Matrix.Rotation(math.radians(LEAN), 4, "Z") @ Matrix.Rotation(math.radians(a), 4, "X")).to_3x3()
    # written as X, Y, Z turns, the order Roblox uses
    y = math.asin(max(-1, min(1, q[0][2])))
    solid((26.6, SIDE, APO * 2), (0, 8.2, 0), (math.degrees(math.atan2(-q[1][2], q[2][2])), math.degrees(y), math.degrees(math.atan2(-q[0][1], q[0][0]))))
box((7, 7.2, 9), (9, 3.6, 0), "Dark", hit=True, b=0.5)
box((5, 2.2, 8), (-12.5, 1.1, 0), "Dark", hit=True, b=0.4)

piece("BoxContainer")  # 22 x 8.6 x 9
box((22, 8, 8.4), (0, 4.5, 0), "Paint", b=0.1)
solid((22.4, 8.8, 9), (0, 4.4, 0))
for x in range(-9, 10, 2):
    for s in (-1, 1):
        box((0.9, 7.2, 0.4), (x, 4.5, s * 4.3), "Paint", b=0.1)
for y in (0.35, 8.55):
    for s in (-1, 1):
        box((22.4, 0.7, 0.7), (0, y, s * 4.2), "Dark")
for x in (-11, 11):
    for s in (-1, 1):
        box((0.7, 8.8, 0.7), (x, 4.4, s * 4.2), "Dark")
for s in (-1, 1):
    box((0.25, 6.6, 0.25), (11.2, 4.4, s * 1.2), "Dark")
    box((0.2, 0.5, 2), (11.15, 6.6, s * 2.4), "Neon")

piece("Generator")  # 16 x 9 x 7, with a glowing maze on both faces
prism([(-3.5, 0), (3.5, 0), (3.5, 6.6), (2.2, 9), (-2.2, 9), (-3.5, 6.6)], 16, "Dark", b=0.25)
solid((16, 6.8, 7), (0, 3.4, 0))
solid((16, 9, 4.6), (0, 4.5, 0))
for s in (-1, 1):
    box((9.4, 4.8, 0.3), (-2, 3.5, s * 3.5), "Paint", b=0.08)
    maze = [((8.4, 0.28), (-2, 5.6)), ((8.4, 0.28), (-2, 1.4)), ((0.28, 4.2), (-6.1, 3.5)), ((0.28, 4.2), (2.1, 3.5)), ((3.4, 0.28), (-4.4, 4.2)), ((0.28, 1.5), (-2.7, 3.5)),
            ((2.8, 0.28), (-1.3, 2.8)), ((0.28, 1.4), (0.1, 4.9)), ((1.9, 0.28), (1.1, 4.2)), ((2.0, 0.28), (-5.1, 2.6)), ((0.28, 1.2), (-0.1, 2.0))]
    for (w, h), (x, y) in maze:
        box((w, h, 0.25), (x * s if s < 0 else x, y, s * 3.72), "Neon")
    for i in range(5):
        box((3.2, 0.4, 0.5), (5.4 if s > 0 else 5.4, 1.6 + i * 0.95, s * 3.5), "Paint", (20 * s, 0, 0), b=0.05)
for x in (-5, 0, 5):
    tube(1.1, 1.2, (x, 9.3, 0), "Dark", 8, "y", b=0.15)

piece("Cabinet")  # an arcade machine as big as a bus, fallen on its back along x
side = [(-13, 0), (13, 0), (13, 5), (9.5, 9.5), (3, 7.2), (-1.5, 10.5), (-13, 9)]
for s in (-1, 1):
    part_points = [(z, y) for z, y in side]
    prism(part_points, 1.1, "Paint", (0, 0, s * 6), (0, 90, 0), b=0.2)
prism([(-12.4, 0.4), (12.4, 0.4), (12.4, 4.6), (9.2, 8.8), (3, 6.4), (-1.5, 9.6), (-12.4, 8.2)], 11, "Dark", (0, 0, 0), (0, 90, 0))
# after the turn, z in the outline runs along +x
box((7.2, 0.35, 8.6), (6.1, 8.1, 0), "Neon", (0, 0, 20.5))
for x, z in ((-3.5, -2.6), (-3.5, 0), (-3.5, 2.6), (-6, 1.4)):
    tube(0.75, 0.9, (x, 9.6 if x > -5 else 9.3, z), "Neon", 8, "y")
tube(0.35, 4, (-6.5, 11, -2.8), "Dark", 6, "y", rot=(0, 0, 12))
blob((2.6, 2.6, 2.6), (-6.9, 13.2, -2.8), "Paint", 3, 1, 0)
box((0.5, 3, 9), (13, 2.6, 0), "Neon")
solid((26, 5, 13), (0, 2.5, 0))
solid((14.5, 5, 13), (-5.8, 7, 0), (0, 0, 6))
solid((9, 3.4, 13), (6.2, 6.2, 0), (0, 0, 19))

piece("Deck")  # 34 x 7 x 26 platform to fight over
box((34, 1, 26), (0, 6.5, 0), "Dark", b=0.1, hit=True)
for x in (-14.5, 0, 14.5):
    for z in (-10.5, 10.5):
        box((3, 6, 3), (x, 3, z), "Pave", b=0.3, hit=True)
        box((3.3, 0.35, 3.3), (x, 4.6, z), "Neon")
for s in (-1, 1):
    box((34.4, 0.5, 0.5), (0, 6.6, s * 13), "Neon")
    for x in (-11, 11):  # rails, with a gap to drop through
        box((12, 0.5, 0.5), (x, 10, s * 12.5), "Paint")
        box((12, 2.2, 0.35), (x, 8.3, s * 12.5), "Dark", hit=True)
        for q in (-5.7, 5.7):
            box((0.6, 3.2, 0.6), (x + q, 8.6, s * 12.5), "Paint")

piece("DeckRamp")  # 12 wide, 7 high, 15 long. Low end at -z
ramp(12, 7, 15, (0, 0, 0), "Pave")
for s in (-1, 1):
    prism([(-7.5, 0), (-7.5, 0.7), (7.5, 7.7), (7.5, 0)], 0.7, "Dark", (s * 6.2, 0, 0))
    solid((0.7, 7.4, 15), (s * 6.2, 3.8, 0), wedge=True)

for name, seed, high in (("CliffA", 1, 40), ("CliffB", 7, 52)):  # 44 wide, the flat side faces +z
    piece(name)
    r = random.Random(seed)
    for level, (w, d, h) in enumerate(((46, 20, 0.42), (42, 15, 0.74), (32, 10, 1.0))):
        part = bmesh.new()
        steps, tall = 6, high * h
        rows = []
        for y in (-1, tall * 0.55, tall):
            row = []
            for side_ in (1, -1):
                for i in range(steps + 1):
                    x = (i / steps - 0.5) * w * (1 - 0.12 * y / high) * side_
                    z = side_ * d / 2 * (1 - 0.35 * y / tall) + r.uniform(-1.7, 1.7) - 4 - level * 3
                    row.append(part.verts.new((x + r.uniform(-1.6, 1.6), y + (r.uniform(-3.4, 3.4) if y == tall else r.uniform(-1.5, 1.5) if y > 0 else 0), z)))
            rows.append(row)
        for lower, upper in zip(rows, rows[1:]):
            for i in range(len(lower)):
                k = (i + 1) % len(lower)
                part.faces.new((lower[i], lower[k], upper[k]))
                part.faces.new((lower[i], upper[k], upper[i]))
        bmesh.ops.triangulate(part, faces=[part.faces.new(rows[-1])])
        add(part, "Rock")
    solid((45, high * 0.42, 18), (0, high * 0.21, -4))
    solid((40, high * 0.8, 12), (0, high * 0.4, -8))

for name, size, seed in (("Boulder", (13, 10, 11), 4), ("Rocks", (7, 5, 6), 9)):
    piece(name)
    blob(size, (0, size[1] * 0.36, 0), "Rock", seed, 2, 0.13)
    solid((size[0] * 0.78, size[1] * 0.74, size[2] * 0.78), (0, size[1] * 0.37, 0))
    if name == "Rocks":
        blob((3.4, 2.6, 3), (4.6, 0.9, 1.6), "Rock", 12, 1)
        blob((2.6, 2, 2.4), (-4, 0.7, -1.8), "Rock", 13, 1)

piece("Coins")  # a drift of giant arcade tokens
for i, (x, z, y, tx, tz) in enumerate(((0, 0, 0.35, 0, 0), (0.6, 0.4, 1.05, 3, -2), (-0.3, -0.2, 1.75, -2, 3), (4.6, 1.2, 0.35, 0, 0), (4.1, 0.9, 1.05, -3, 0), (3.0, -2.0, 2.1, 52, 14), (-3.8, 2.6, 0.35, 0, 0))):
    tube(2.3, 0.62, (x, y, z), "Paint", 10, "y", rot=(tx, 0, tz), b=0.14)
    tube(1.35, 0.72, (x, y, z), "Dark", 6, "y", rot=(tx, 0, tz))
solid((4.4, 2.1, 4.4), (0.1, 1.05, 0))
solid((4, 1.5, 4), (4.4, 0.75, 1))

piece("Lamp")
tube(0.9, 1, (0, 0.5, 0), "Dark", 6, "y", top=0.6)
tube(0.32, 14, (0, 7.5, 0), "Dark", 6, "y", top=0.24)
box((4.4, 0.4, 0.5), (1.6, 14.4, 0), "Dark")
box((2.6, 0.35, 1.2), (2.8, 14.05, 0), "Neon")
box((3, 0.4, 1.6), (2.8, 14.4, 0), "Dark")
solid((0.9, 14, 0.9), (0, 7, 0))

piece("Tuft")  # spiky grass, only for looks
for i in range(7):
    a = i * 0.9
    tube(0.2, 1.6 + (i % 3) * 0.6, (math.cos(a) * 0.5, 0.8, math.sin(a) * 0.5), "Leaf", 3, "y", top=0.02, rot=(math.sin(a) * 24, 0, -math.cos(a) * 24))

# ------------------------------------------------------------- the kit: shared cover


def crate(s, pos, yaw=0):
    box((s * 0.94,) * 3, (pos[0], pos[1] + s / 2, pos[2]), "Wood", (0, yaw, 0), b=0.02)
    c = Matrix.Translation((pos[0], pos[1] + s / 2, pos[2])) @ turn((0, yaw, 0))
    e = s * 0.13
    for i in (-1, 1):
        for j in (-1, 1):
            k = (s - e) / 2
            for size, at in (((s, e, e), (0, i * k, j * k)), ((e, s, e), (i * k, 0, j * k)), ((e, e, s), (i * k, j * k, 0))):
                box(size, tuple(c @ Vector(at)), "Dark", (0, yaw, 0), b=0.04)
    solid((s, s, s), (pos[0], pos[1] + s / 2, pos[2]), (0, yaw, 0))


piece("Crate")
crate(4.6, (0, 0, 0))
piece("Crates")
crate(4.6, (-2.5, 0, 0), 4)
crate(4.6, (2.6, 0, 0.6), -9)
crate(4.2, (0.2, 4.6, 0.2), 14)
piece("Barrels")
for x, z in ((-1.5, 0), (1.4, 0.7), (0.2, -2.3)):
    tube(1.35, 4, (x, 2, z), "Paint", 8, "y", b=0.12)
    for y in (0.9, 3.1):
        tube(1.45, 0.3, (x, y, z), "Dark", 8, "y")
    solid((2.4, 4, 2.4), (x, 2, z))
piece("Barrier")  # 12 long
prism([(-1.5, 0), (1.5, 0), (0.6, 1.8), (0.45, 5), (-0.45, 5), (-0.6, 1.8)], 12, "Pave", b=0.1)
box((9, 0.35, 1.05), (0, 4.1, 0), "Neon")
solid((12, 5, 1.3), (0, 2.5, 0))
solid((12, 1.4, 2.4), (0, 0.7, 0))
piece("Sandbags")  # 11 long
for row, count in ((0, 5), (1, 4), (2, 3)):
    for i in range(count):
        for z in ((-0.95, 0.95) if row == 0 else (0,)):
            box((2.3, 1.25, 2.0 if row == 0 else 2.3), ((i - (count - 1) / 2) * 2.2, 0.6 + row * 1.15, z), "Cloth", (dice.uniform(-3, 3), dice.uniform(-7, 7), dice.uniform(-3, 3)), b=0.42)
solid((11, 1.3, 3.8), (0, 0.65, 0))
solid((8.8, 2.4, 2.2), (0, 1.2, 0))
solid((6.6, 3.5, 2.2), (0, 1.75, 0))

piece("Billboard")  # a sign with a pixel ghost, 20 wide, faces +z
for x in (-7, 7):
    box((0.9, 12, 0.9), (x, 6, 0), "Dark", hit=True)
box((21, 12, 1.2), (0, 17, 0), "Dark", b=0.2, hit=True)
for s in (-1, 1):
    box((20.4, 0.4, 0.3), (0, 17 + s * 5.5, 0.65), "Neon")
    box((0.4, 11, 0.3), (s * 10, 17, 0.65), "Neon")
GHOST = ["..####..", ".######.", "##.##.##", "##.##.##", "########", "########", "#.##.##.#"[:8]]
for j, row in enumerate(GHOST):
    for i, dot in enumerate(row):
        if dot == "#":
            box((1.05, 1.05, 0.3), (-6 + i * 1.12, 20.3 - j * 1.12, 0.65), "Neon", b=0)
for i, w in enumerate((5.4, 3.8, 4.6)):
    box((w, 0.8, 0.3), (3.4 + w / 2, 19.6 - i * 2.4, 0.65), "Neon")

# ------------------------------------------------------------- the kit: town

FLOOR_H = 10


def house_shell(w, d, floors, front, back, left, right, trim="Wood"):
    for f in range(floors):
        y = f * FLOOR_H
        up = lambda opens: [(m, ww, y + lo, y + hi) for m, ww, lo, hi in opens]
        wall("x", d / 2 - 0.5, -w / 2, w / 2, y, y + FLOOR_H, "Plaster", up(front[f]), trim=trim)
        wall("x", -d / 2 + 0.5, -w / 2, w / 2, y, y + FLOOR_H, "Plaster", up(back[f]), trim=trim)
        wall("z", -w / 2 + 0.5, -d / 2 + 1, d / 2 - 1, y, y + FLOOR_H, "Plaster", up(left[f]), trim=trim)
        wall("z", w / 2 - 0.5, -d / 2 + 1, d / 2 - 1, y, y + FLOOR_H, "Plaster", up(right[f]), trim=trim)
    top = floors * FLOOR_H
    for s in (-1, 1):  # the ledge round the roof
        box((w + 1.2, 1.4, 1.4), (0, top + 0.5, s * (d / 2 - 0.3)), trim, b=0.15)
        box((1.4, 1.4, d + 1.2), (s * (w / 2 - 0.3), top + 0.5, 0), trim, b=0.15)


DOOR, WIN, WIDE = lambda x: (x, 5.4, 0, 8), lambda x: (x, 4, 3.4, 7.4), lambda x: (x, 6.4, 3, 7.6)
piece("House")  # 28 x 22, two floors with a way up inside. The front is +z
house_shell(28, 22, 2, [[DOOR(3), WIN(-8), WIN(10)], [WIDE(-6), WIDE(6)]], [[DOOR(-3), WIN(7)], [WIN(-3), WIDE(7)]], [[WIN(5)], [WIN(6)]], [[WIN(-4), WIN(5)], [WIDE(0)]])
box((26, 0.3, 20), (0, 0.4, 0), "Wood", b=0)
# upper floor, with a hole on the left over the ramp
box((20, 0.8, 20), (3, FLOOR_H, 0), "Wood", b=0, hit=True)
box((6, 0.8, 4), (-10, FLOOR_H, -8), "Wood", b=0, hit=True)
ramp(5.6, FLOOR_H + 0.4, 14.5, (-10.1, 0, 1.2), "Wood", 180)
box((0.4, 2.6, 13), (-6.8, FLOOR_H + 1.7, 1.6), "Dark", b=0.05, hit=True)
box((28, 0.9, 22), (0, FLOOR_H * 2, 0), "Dark", b=0, hit=True)
box((5, 3, 4), (6, FLOOR_H * 2 + 1.8, -3), "Dark", b=0.3, hit=True)
box((9, 0.5, 3.4), (3, 8.9, 12.2), "Wood", (14, 0, 0))
box((5, 0.35, 0.35), (3, 8.6, 14), "Neon")

piece("Shop")  # 24 x 18, one floor. The ramp on the right leads to the roof
house_shell(24, 18, 1, [[(0, 13, 0, 7.6)]], [[DOOR(-5), WIN(5)]], [[WIDE(0)]], [[WIN(4)]], trim="Dark")
box((22, 0.3, 16), (0, 0.4, 0), "Pave", b=0)
box((24, 0.9, 18), (0, FLOOR_H - 0.1, 0), "Dark", b=0, hit=True)
box((11, 3.6, 2), (0, 1.8, -2.5), "Wood", hit=True)
ramp(5.4, FLOOR_H + 0.35, 12.5, (14.7, 0, 3.0), "Pave", 180)
box((5.4, FLOOR_H + 0.35, 5.6), (14.7, (FLOOR_H + 0.35) / 2, -6.05), "Pave", b=0, hit=True)
box((14, 3, 0.8), (0, FLOOR_H + 2.4, 8.8), "Dark", b=0.15, hit=True)
for i, w in enumerate((3, 2, 3.4)):
    box((w, 0.7, 0.3), (-4 + i * 4, FLOOR_H + 2.4, 9.3), "Neon")
box((14, 0.4, 0.3), (0, FLOOR_H + 1.1, 9.3), "Neon")
for i in range(7):
    box((2, 0.3, 4), (-6 + i * 2, 8.3, 10.6), "Paint" if i % 2 else "Cloth", (18, 0, 0), b=0.03)

piece("Tower")  # a tall block at the edge of town that you cannot enter. The front is +z
box((34, 34, 16), (0, 17, 0), "Plaster", b=0.2)
solid((34, 34, 16), (0, 17, 0))
box((35.4, 1.6, 17.4), (0, 34.4, 0), "Dark", b=0.2)
box((35, 0.8, 17), (0, 11, 0), "Dark", b=0.1)
r = random.Random(2)
for y in (4.6, 15.6, 22.6, 29):
    for x in (-13, -6.5, 0, 6.5, 13):
        box((3.8, 4.4, 0.6), (x, y, 8), "Dark", b=0.12)
        if r.random() < 0.45:
            box((2.8, 3.4, 0.3), (x, y, 8.25), "Neon")
box((8, 6, 7), (-8, 38, -2), "Dark", b=0.3)
tube(2.6, 6, (8, 38, 0), "Wood", 8, "y")
tube(3, 2.4, (8, 42.2, 0), "Dark", 8, "y", top=0.2)

for name, seed, tall in (("TreeA", 3, 10), ("TreeB", 8, 8)):
    piece(name)
    r = random.Random(seed)
    tube(1.15, tall, (0, tall / 2, 0), "Wood", 6, "y", top=0.8)
    for a in (0.6, 2.7, 4.6):
        tube(0.5, 4.4, (math.cos(a) * 1.4, tall - 0.6, math.sin(a) * 1.4), "Wood", 5, "y", top=0.3, rot=(math.sin(a) * 38, 0, -math.cos(a) * 38))
        blob((8, 6.8, 8), (math.cos(a) * 3.4, tall + 2.4 + r.uniform(-0.6, 1.4), math.sin(a) * 3.4), "Leaf", seed * 10 + int(a * 10), 1, 0.12)
    blob((9.5, 8, 9.5), (0, tall + 5, 0), "Leaf", seed + 50, 1, 0.12)
    solid((2, tall, 2), (0, tall / 2, 0))
piece("Bush")
blob((5.6, 4.6, 5.2), (0, 1.8, 0), "Leaf", 31, 1, 0.12)
blob((4, 3.4, 4), (3, 1.2, 1), "Leaf", 32, 1, 0.12)

piece("Fence")  # 14 long
for x in (-6.6, -2.2, 2.2, 6.6):
    box((0.8, 4.4, 0.8), (x, 2.2, 0), "Wood")
for y in (1.4, 3.3):
    box((14, 0.8, 0.35), (0, y, 0), "Wood", b=0.05)
solid((14, 4, 0.8), (0, 2, 0))

piece("Husk")  # a dead siege crawler, 22 x 12, the gun points along +x
prism([(-6, 3.2), (6, 3.2), (6, 4.6), (4.6, 7), (-4.6, 7), (-6, 4.6)], 18, "Paint", b=0.25)
prism([(-3, 3), (3, 3), (4, 5), (3, 7), (-3, 7), (-4, 5)], 3.4, "Paint", (10.2, 0, 0), b=0.2)
for s in (-1, 1):
    for x in (-7.2, -2.4, 2.4, 7.2):
        tube(2.3, 2.6, (x, 2.3, s * 5), "Dark", 8, "z", b=0.2)
        tube(1.1, 2.9, (x, 2.3, s * 5), "Paint", 6, "z")
    box((17, 0.7, 3.4), (0, 4.9, s * 5.4), "Paint", b=0.15)
tube(4.6, 3.2, (-1.5, 8.5, 0), "Paint", 6, "y", top=3.4, b=0.2)
tube(0.75, 12, (6.5, 8.8, 0), "Dark", 6, "x", rot=(0, 0, 4))
tube(1.1, 2, (12.4, 9.2, 0), "Dark", 6, "x", rot=(0, 0, 4))
box((0.3, 0.7, 5), (11.95, 5, 0), "Neon")
box((3, 0.4, 0.3), (-1.5, 8.4, 4.1), "Neon")
solid((21, 7, 12.4), (0.5, 3.5, 0))
solid((7.4, 3.2, 7.4), (-1.5, 8.5, 0))

piece("Wreck")  # a car, 13 x 6.4
prism([(-6.5, 1.2), (6.5, 1.2), (6.5, 3.2), (3, 3.6), (1.2, 5.6), (-3.4, 5.6), (-5, 3.8), (-6.5, 3.6)], 6, "Paint", (0, 0, 0), (0, 90, 0), b=0.18)
prism([(2.4, 3.7), (0.9, 5.3), (-3.1, 5.3), (-4.3, 3.9)], 6.2, "Dark", (0, 0, 0), (0, 90, 0))
for x in (-4, 4):
    for s in (-1, 1):
        tube(1.3, 1, (x, 1.3, s * 2.9), "Dark", 8, "z", b=0.12)
for s in (-1, 1):
    box((0.3, 0.5, 1.2), (6.55, 2.6, s * 2), "Neon")
solid((13, 3.6, 6.2), (0, 1.8, 0))
solid((5.6, 5.4, 6.2), (-1.2, 2.7, 0))

piece("Monument")  # the last token: a coin as tall as a house, in a dry fountain
tube(13, 2.2, (0, 1.1, 0), "Pave", 8, "y", spin=22.5, b=0.25)
tube(11.4, 0.3, (0, 2.25, 0), "Dark", 8, "y", spin=22.5)
tube(5, 3, (0, 3.4, 0), "Pave", 8, "y", top=4, spin=22.5, b=0.2)
tube(8.4, 2.2, (0, 13, 0), "Paint", 12, "z", b=0.35)
tube(6.6, 2.5, (0, 13, 0), "Dark", 12, "z")
for s in (-1, 1):
    for size, at in (((1.3, 7.2), (0, 0)), ((4.6, 1.3), (0, 3)), ((4.6, 1.3), (0, -3))):
        box((size[0], size[1], 0.4), (at[0], 13 + at[1], s * 1.35), "Neon")
for a in (0, 45):
    solid((24, 2.2, 10), (0, 1.1, 0), (0, a, 0))
    solid((10, 2.2, 24), (0, 1.1, 0), (0, a, 0))
solid((8, 5, 8), (0, 2.5, 0))
solid((15.5, 12, 2.4), (0, 13, 0))
solid((9, 16.4, 2.4), (0, 13, 0))

piece("Terrace")  # 56 x 5 x 40 of raised park
prism([(-20, 0), (20, 0), (20, 4.4), (-20, 4.4)], 56, "Rock")
box((56.6, 0.8, 40.6), (0, 4.6, 0), "Grass", b=0.2)
solid((56.4, 5, 40.4), (0, 2.5, 0))
piece("ParkRamp")  # 12 wide, 5 high, 13 long. Low end at -z
ramp(12, 5, 13, (0, 0, 0), "Pave")
for s in (-1, 1):
    prism([(-6.5, 0), (-6.5, 0.7), (6.5, 5.7), (6.5, 0)], 0.8, "Rock", (s * 6.3, 0, 0))
    solid((0.8, 5.4, 13), (s * 6.3, 2.8, 0), wedge=True)

piece("Ridge")  # a grassy hill at the edge of the map, 46 wide. The low side faces +z
r = random.Random(17)
part = bmesh.new()
rows = []
for j, (z, y) in enumerate(((7, -0.5), (3, 9), (-4, 17), (-13, 24), (-22, 26))):
    rows.append([part.verts.new((x * 8 - 24 + (r.uniform(-1.5, 1.5) if 0 < x < 6 else 0), y + (r.uniform(-2.2, 2.2) if j else 0), z + r.uniform(-1.4, 1.4))) for x in range(7)])
for a, b in zip(rows, rows[1:]):
    for i in range(6):
        part.faces.new((a[i], a[i + 1], b[i + 1]))
        part.faces.new((a[i], b[i + 1], b[i]))
add(part, "Grass")
solid((46, 12, 10), (0, 4, 0), (-50, 0, 0))
solid((46, 24, 14), (0, 12, -13))


def ground(name, sx, sz, base, plates):
    piece(name)
    part = bmesh.new()
    bmesh.ops.create_grid(part, x_segments=8, y_segments=8, size=0.5)
    part.transform(Matrix.Diagonal((sx + 80, sz + 80, 1, 1)))
    part.transform(Matrix.Rotation(-math.pi / 2, 4, "X"))
    add(part, base)
    for x0, x1, z0, z1, mat in plates:
        box((x1 - x0, 0.8, z1 - z0), ((x0 + x1) / 2, 0.0, (z0 + z1) / 2), mat, b=0.12)
        solid((x1 - x0, 0.8, z1 - z0), ((x0 + x1) / 2, 0.0, (z0 + z1) / 2))


def both(plates):
    return plates + [(-x1, -x0, -z1, -z0, m) for x0, x1, z0, z1, m in plates]


ground("CoinfallGround", 220, 160, "Dirt", both([(-92, -84, -58, 58, "Pave")]) + [(-26, 26, -20, 20, "Pave")])
# roads: along x in the middle, and along z at x = 0 and x = +-95
TOWN = both([(-86, -12, -130, -20, "Grass"), (-86, -12, 20, 130, "Grass"), (-170, -104, -130, -20, "Grass"), (-170, -104, 20, 130, "Grass"),
             (-86, -30, -20, -14, "Pave"), (-86, -30, 14, 20, "Pave"), (-170, -104, -20, -14, "Pave"), (-170, -104, 14, 20, "Pave")])
ground("HollowGround", 340, 260, "Road", TOWN + [(-24, 24, -22, -14, "Pave"), (-24, 24, 14, 22, "Pave"), (-30, -14, -14, 14, "Pave"), (14, 30, -14, 14, "Pave")])

# ------------------------------------------------------------- the maps

RED, ORANGE, GOLD, PINK, VIOLET = "e2475a", "f08a3c", "f0bc48", "e65aa8", "8a5ad6"
BLUE, TEAL, SKY, LIME, STEEL = "3f7fe0", "35b8b0", "6cc4ea", "8fce5a", "9a96b4"
CYAN_N, PINK_N, GOLD_N = "28ebff", "ff2daa", "ffe13c"
SWAP = {RED: BLUE, ORANGE: TEAL, GOLD: SKY, PINK: VIOLET, PINK_N: CYAN_N}  # a colour on Red's side, and what it becomes on Blue's
LEAF = ["7fc46a", "5fae74", "a6c85a"]


# (piece, x, z, turn, paint, glow, height). paint colours Plaster, Paint and Leaf.
def coinfall():
    half = []
    def p(name, x, z, yaw=0, color=STEEL, glow_=PINK_N, y=0):
        half.append((name, x, z, yaw, color, glow_, y))
    for i, x in enumerate((-98, -58, -18)):
        p("CliffA" if i % 2 else "CliffB", x, -85, 0)
        p("CliffB" if i % 2 else "CliffA", x - 2, 85, 180)
    for i, z in enumerate((-62, -21, 21, 62)):
        p("CliffB" if i % 2 else "CliffA", -116, z, 90)
    # the base: three ways out
    p("HexContainer", -78, 0, 90, GOLD)
    p("Generator", -76, -34, 90)
    p("Generator", -76, 34, -90)
    p("Barrels", -92, -18, 20, RED); p("Crates", -90, 20, 80); p("Lamp", -88, -52, 0); p("Lamp", -88, 52, 0)
    p("Billboard", -72, 74, 180)
    # the middle lane
    p("LeanContainer", -48, -14, 24, RED)
    p("BoxContainer", -51, 17, 72, ORANGE)
    p("Barrier", -36, 4, 90); p("Crate", -62, 2, 18)
    p("DeckRamp", -24.5, 0, 90)
    p("Coins", -28, -17, 30, GOLD)
    # the far lane (-z): containers
    p("BoxContainer", -58, -52, 4, VIOLET); p("BoxContainer", -55, -52, 12, PINK, y=8.8)
    p("HexContainer", -24, -56, -28, RED)
    p("Sandbags", -38, -34, 12); p("Crates", -8, -36, 34); p("Rocks", -40, -70, 0)
    # the near lane (+z): the fallen machine
    p("Cabinet", -10, 50, 14, VIOLET)
    p("Boulder", -46, 52, 40); p("Rocks", -62, 62, 90); p("Barrier", -33, 32, 16); p("Barrels", -26, 66, 0, ORANGE)
    p("Lamp", -30, -28, 200)
    for x, z in ((-68, -62), (-34, 60), (-54, 34), (-20, -70), (-98, 62), (-66, 18), (-42, -44), (-14, 30)):
        p("Tuft", x, z, x * 7 % 360, "c8c070")
    return {"size": (220, 160), "ground": "CoinfallGround", "half": half, "once": [("Deck", 0, 0, 0, STEEL, GOLD_N, 0), ("Crate", 0, 5.2, 20, STEEL, GOLD_N, 7), ("Crate", 0, -5.2, 20, STEEL, GOLD_N, 7)],
            "home": [(-101, z, -90) for z in (-46, -33, -20, -7, 7, 20, 33, 46)],
            "side": [(-64, -66, -135), (-66, 48, -45), (-40, -52, -90), (-34, 72, -60)]}


def hollow():
    half = []
    def p(name, x, z, yaw=0, color=STEEL, glow_=PINK_N, y=0):
        half.append((name, x, z, yaw, color, glow_, y))
    # the edge of town
    for x, k in ((-146, "Ridge"), (-104, "Tower"), (-64, "Tower"), (-24, "Ridge")):
        p(k, x, -137 if k == "Ridge" else -139, 0, ORANGE)
    for x, k in ((-148, "Tower"), (-106, "Ridge"), (-64, "Ridge"), (-22, "Tower")):
        p(k, x, 137 if k == "Ridge" else 139, 180, GOLD)
    for z, k in ((-108, "Ridge"), (-64, "Tower"), (-22, "Ridge"), (22, "Ridge"), (64, "Tower"), (108, "Ridge")):
        p(k, -177 if k == "Ridge" else -179, z, 90, RED)
    p("Ridge", -176, -136, 45); p("Ridge", -176, 136, 135)
    # the base
    p("House", -132, -52, 90, RED); p("Shop", -132, 46, 90, ORANGE)
    p("Husk", -128, -4, 14, RED)
    p("Sandbags", -112, 9, 90); p("Sandbags", -140, 22, 0); p("Crates", -140, -26, 10); p("Barrier", -116, -22, 90)
    p("House", -134, 96, 180, GOLD); p("Fence", -112, 74, 90); p("Fence", -112, 90, 90); p("Crates", -120, -98, 40); p("Wreck", -140, -100, 60, STEEL)
    # the north block: houses along the road, gardens behind
    p("House", -62, -36, 0, GOLD); p("Shop", -30, -34, 0, RED)
    p("House", -34, -88, 90, ORANGE); p("House", -72, -96, 180, PINK)
    p("Fence", -53, -66, 0); p("Fence", -69, -66, 0); p("Crates", -52, -58, 20); p("Barrels", -22, -62, 0, RED); p("Barrier", -53, -112, 90)
    # the south block: the raised park
    p("Terrace", -50, 70, 0)
    p("ParkRamp", -58, 43.5, 0); p("ParkRamp", -15.6, 72, -90); p("ParkRamp", -44, 96.5, 180)
    p("Sandbags", -52, 60, 10, y=5); p("Rocks", -36, 80, 0, y=5); p("Crate", -68, 76, 30, y=5)
    p("Shop", -72, 34, 180, PINK); p("House", -28, 114, 180, RED); p("Crates", -76, 104, 15); p("Barrier", -58, 110, 0)
    # the roads
    p("Wreck", -64, 7, 24, GOLD); p("Barrier", -42, -6, 90); p("Barrier", -84, -4, 90); p("Crates", -96, 34, 0); p("Wreck", -95, -48, 82, ORANGE)
    p("Husk", -3, -62, 74, STEEL); p("Sandbags", 2, -34, 8); p("Barrier", -5, 96, 12); p("Crates", -94, 96, 0); p("Barrier", -95, -88, 8); p("Barrier", -95, 64, 0)
    p("Billboard", -108, -14, -90)
    for x, z, k in ((-46, -52, "TreeB"), (-50, -80, "TreeA"), (-16, -112, "TreeB"), (-68, 62, "TreeA"), (-40, 58, "TreeB"), (-30, 84, "TreeA"), (-58, 82, "TreeB"), (-152, -84, "TreeA"), (-110, -76, "TreeB"),
                    (-152, 70, "TreeB"), (-112, 112, "TreeA"), (-84, 60, "TreeB"), (-84, -80, "TreeA"), (-156, 26, "TreeA"), (-84, -118, "TreeB")):
        p(k, x, z, x * 13 % 360, LEAF[int(abs(x + z)) % 3], y=5 if (x > -78 and x < -22 and 50 < z < 90) else 0)
    for x, z in ((-44, -22.5), (-78, -23), (-46, -100), (-80, 48), (-110, 24), (-148, -24), (-20, 100), (-118, 122), (-46, 26)):
        p("Bush", x, z, x * 7 % 360, LEAF[int(abs(x)) % 3])
    for x, z, yaw in ((-78, -16.5, 90), (-40, 16.5, -90), (-116, 16.5, -90), (-84, -108, 0), (-14.5, -50, 180), (-14.5, 50, 180)):
        p("Lamp", x, z, yaw)
    return {"size": (340, 260), "ground": "HollowGround", "half": half, "once": [("Monument", 0, 0, 90, GOLD, GOLD_N, 0)],
            "home": [(-160, z, -90) for z in (-34, -20, -6, 8, 22, 38, 56, 72)],
            "side": [(-122, -118, -45), (-150, -112, -45), (-96, 114, -120), (-122, 78, -90), (-42, -117, -160), (-80, 118, -30)]}


MAPS = {"Coinfall": coinfall(), "HollowRow": hollow()}
for name, m in MAPS.items():
    def flip(item):
        piece_, x, z, yaw, color, glow_, y = item
        return (piece_, -x, -z, (yaw + 180) % 360, SWAP.get(color, color), SWAP.get(glow_, glow_), y)
    m["items"] = [(m["ground"], 0, 0, 0, STEEL, GOLD_N, 0)] + m["half"] + [flip(i) for i in m["half"]] + m["once"]
    m["spawns"] = [(x, z, yaw, "Red", kind) for kind in ("home", "side") for x, z, yaw in m[kind]] + [(-x, -z, (yaw + 180) % 360, "Blue", kind) for kind in ("home", "side") for x, z, yaw in m[kind]]

# ------------------------------------------------------------- checks: can everyone get everywhere, and is every spawn clear?


def blocked_grid(m, step=1.0, radius=1.6):
    sx, sz = m["size"]
    nx, nz = int(sx / step), int(sz / step)
    xs, zs = np.meshgrid(np.arange(nx) * step - sx / 2 + step / 2, np.arange(nz) * step - sz / 2 + step / 2, indexing="ij")
    grid = np.zeros((nx, nz), bool)
    for item in m["items"]:
        name, x, z, yaw, _, _, y = item
        base = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Y")
        for kind, size, pos, rot in solids[name]:
            if kind == "W":
                continue
            box_ = base @ Matrix.Translation(pos) @ turn(rot)
            corners = [box_ @ Vector((a * size[0] / 2, b * size[1] / 2, c * size[2] / 2)) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
            if min(c.y for c in corners) > 4.8 or max(c.y for c in corners) < 1.5:
                continue
            inv = box_.inverted()
            # slice through the box at waist height
            local = [inv[i][0] * xs + inv[i][1] * 2.4 + inv[i][2] * zs + inv[i][3] for i in range(3)]
            grid |= (np.abs(local[0]) < size[0] / 2 + radius) & (np.abs(local[1]) < size[1] / 2 + 0.6) & (np.abs(local[2]) < size[2] / 2 + radius)
    return grid, step


problems = []
for name, m in MAPS.items():
    grid, step = blocked_grid(m)
    sx, sz = m["size"]
    cell = lambda x, z: (min(grid.shape[0] - 1, int((x + sx / 2) / step)), min(grid.shape[1] - 1, int((z + sz / 2) / step)))
    seen = np.zeros_like(grid)
    start = cell(*m["spawns"][0][:2])
    stack = [start]
    seen[start] = True
    while stack:
        i, j = stack.pop()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < grid.shape[0] and 0 <= b < grid.shape[1] and not grid[a, b] and not seen[a, b]:
                seen[a, b] = True
                stack.append((a, b))
    for s in m["spawns"]:
        if grid[cell(s[0], s[1])]:
            problems.append(f"{name}: spawn {s[:2]} is blocked")
        elif not seen[cell(s[0], s[1])]:
            problems.append(f"{name}: spawn {s[:2]} is cut off")
    print("MAP", name, "pieces", len(m["items"]), "open", round(float((~grid).mean()), 2), "reached", round(float(seen.sum() / max((~grid).sum(), 1)), 3))
print("PROBLEMS", problems)

# ------------------------------------------------------------- write out

TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
kit, total = {}, 0
meshes = {}
for name, roles in pieces.items():
    kit[name] = {"meshes": {}, "solids": [[k] + [round(v, 3) for v in (*s, *p, *r_)] for k, s, p, r_ in solids[name]]}
    for role, bm in roles.items():
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-7], context="FACES")
        xs, ys, zs = zip(*[v.co for v in bm.verts])
        low, high = (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))
        bm.transform(TO_BLENDER)
        data = bpy.data.meshes.new(f"{name}__{role}")
        bm.to_mesh(data)
        bm.free()
        data.materials.append(materials[role])
        meshes[data.name] = data
        obj = bpy.data.objects.new(data.name, data)
        scene.collection.objects.link(obj)
        total += len(data.polygons)
        kit[name]["meshes"][role] = {"tris": len(data.polygons), "size": [round(high[i] - low[i], 3) for i in range(3)], "center": [round((high[i] + low[i]) / 2, 3) for i in range(3)]}
        if len(data.polygons) > 18000:
            problems.append(data.name + " has too many triangles")
json.dump({"kit": kit, "maps": {n: {"size": m["size"], "items": m["items"], "spawns": m["spawns"]} for n, m in MAPS.items()}}, open(os.path.join(OUT, "maps.json"), "w"), separators=(",", ":"))
glb = os.path.join(OUT, "deadlands_maps.glb")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_yup=True, export_cameras=False, export_lights=False, export_image_format="JPEG", export_image_quality=90)
print("KIT", len(kit), "MESHES", len(meshes), "TRIS", total, "KB", os.path.getsize(glb) // 1024)
print("DRAWN", {n: sum(sum(r["tris"] for r in kit[i[0]]["meshes"].values()) for i in m["items"]) for n, m in MAPS.items()}, "PARTS", {n: sum(len(kit[i[0]]["meshes"]) for i in m["items"]) for n, m in MAPS.items()},
      "SOLIDS", {n: sum(len(kit[i[0]]["solids"]) for i in m["items"]) for n, m in MAPS.items()})

if RENDER or "blend" in args:
    for obj in list(scene.collection.objects):
        bpy.data.objects.remove(obj)
    for role, mat in materials.items():  # each placed piece carries its own tint
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        shader, info = nodes["Principled BSDF"], nodes.new("ShaderNodeObjectInfo")
        if role == "Neon":
            links.new(info.outputs["Color"], shader.inputs["Emission Color"])
            links.new(info.outputs["Color"], shader.inputs["Base Color"])
            shader.inputs["Emission Strength"].default_value = 1.5
        else:
            blend = nodes.new("ShaderNodeMix")
            blend.data_type, blend.blend_type = "RGBA", "MULTIPLY"
            blend.inputs["Factor"].default_value = 1
            links.new(shader.inputs["Base Color"].links[0].from_socket, blend.inputs[6])
            links.new(info.outputs["Color"], blend.inputs[7])
            links.new(blend.outputs[2], shader.inputs["Base Color"])
    linear = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)) + (1,)
    groups = {}
    for name, m in MAPS.items():
        groups[name] = bpy.data.collections.new(name)
        scene.collection.children.link(groups[name])
        for piece_, x, z, yaw, color, glow_, y in m["items"]:
            for role in kit[piece_]["meshes"]:
                o = bpy.data.objects.new(piece_, meshes[f"{piece_}__{role}"])
                o.matrix_world = TO_BLENDER @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ TO_BLENDER.inverted()
                o.color = linear(glow_) if role == "Neon" else linear(color) if role in ("Plaster", "Paint", "Leaf") else (1, 1, 1, 1)
                groups[name].objects.link(o)
    if "blend" in args:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "deadlands_maps.blend"))
if RENDER:
    engines = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items}
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 8
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    scene.render.image_settings.file_format = "JPEG"
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.2, 0.42, 0.62, 1)
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.data.color, sun.data.angle = 2.6, (1, 0.9, 0.78), 0.02
    sun.rotation_euler = (math.radians(42), math.radians(18), math.radians(35))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.clip_end = 2000
    # camera and target in game space
    SHOTS = {"coinfall_top": ("Coinfall", (-60, 190, 150), (0, 0, 6), 26), "coinfall_street": ("Coinfall", (-94, 12, 30), (-10, 5, -4), 20),
             "hollowrow_top": ("HollowRow", (-90, 290, 235), (0, 0, 12), 26), "hollowrow_street": ("HollowRow", (-104, 11, 8), (0, 9, -4), 20)}
    for title, (which, eye, look, lens) in SHOTS.items():
        for n, g in groups.items():
            g.hide_render = n != which
        cam.data.lens = lens
        eye, look = TO_BLENDER @ Vector(eye), TO_BLENDER @ Vector(look)
        cam.location = eye
        cam.rotation_euler = (look - eye).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, f"map_{title}.jpg")
        bpy.ops.render.render(write_still=True)
print("DONE")
