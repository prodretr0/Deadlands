# Builds every 3D piece of the Deadlands lobby, menu and intro.
# Run: blender --background --factory-startup --python build_ui.py -- <output folder> [render]
# 1 Blender unit = 1 stud. Front is -Y here, which becomes +Z in Roblox. Objects are named <Asset>__<Role>;
# the game picks the Roblox material and colour from the role.
import bpy, bmesh, math, sys, os, random, json
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
RENDER = "render" in args
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(7)
scene = bpy.context.scene
bag = {}  # (asset, role) -> bmesh


def mesh(asset, role):
    key = (asset, role)
    if key not in bag:
        bag[key] = bmesh.new()
    return bag[key]


def merge(target, part, matrix=None):
    if matrix:
        part.transform(matrix)
    temp = bpy.data.meshes.new("temp")
    part.to_mesh(temp)
    part.free()
    target.from_mesh(temp)
    bpy.data.meshes.remove(temp)


def place(x=0, y=0, z=0, rx=0, ry=0, rz=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z") @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rx), 4, "X")


def box(target, size, matrix, bevel=0.0, segments=1):
    part = bmesh.new()
    bmesh.ops.create_cube(part, size=1)
    part.transform(Matrix.Diagonal((*size, 1)))
    if bevel:
        bmesh.ops.bevel(part, geom=part.edges[:], offset=bevel, segments=segments, affect="EDGES", clamp_overlap=True)
    merge(target, part, matrix)


def prism(target, points, depth, matrix, bevel=0.0, inset=None):
    """Extrudes an outline in the XZ plane. inset = (border, how far the middle is pushed in) on the front."""
    part = bmesh.new()
    face = part.faces.new([part.verts.new((x, -depth / 2, z)) for x, z in points])
    part.normal_update()
    if face.normal.y > 0:
        face.normal_flip()
    out = bmesh.ops.extrude_face_region(part, geom=[face])
    for v in [g for g in out["geom"] if isinstance(g, bmesh.types.BMVert)]:
        v.co.y = depth / 2
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    part.normal_update()
    if bevel:
        front = min(part.faces, key=lambda f: f.calc_center_median().y)
        bmesh.ops.bevel(part, geom=front.edges[:], offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
        part.normal_update()
    if inset:
        front = min((f for f in part.faces if f.normal.y < -0.99), key=lambda f: (round(f.calc_center_median().y, 4), -f.calc_area()))
        bmesh.ops.inset_region(part, faces=[front], thickness=inset[0], depth=0)
        bmesh.ops.inset_region(part, faces=[front], thickness=abs(inset[1]) * 1.2, depth=inset[1])
    merge(target, part, matrix)


def cylinder(target, radius, height, sides, matrix, bevel=0.0, top=None):
    part = bmesh.new()
    bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=radius, radius2=radius if top is None else top, depth=height)
    if bevel:
        edges = [e for e in part.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5]
        bmesh.ops.bevel(part, geom=edges, offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    merge(target, part, matrix)


def ring(target, inner, outer, height, sides, matrix, start=0.0, sweep=360.0):
    part = bmesh.new()
    closed = sweep >= 360
    count = sides if closed else sides + 1
    loops = []
    for i in range(count):
        a = math.radians(start + sweep * i / sides)
        c, s = math.cos(a), math.sin(a)
        loops.append([part.verts.new((r * c, r * s, z)) for r, z in ((inner, 0), (outer, 0), (outer, height), (inner, height))])
    for i in range(sides):
        a, b = loops[i], loops[(i + 1) % count]
        for j in range(4):
            part.faces.new((a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]))
    if not closed:
        part.faces.new(loops[0])
        part.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    merge(target, part, matrix)


# ------------------------------------------------------------- menu plates: one shape per width-to-height ratio

def chamfer(w, h, cut, small):
    x, z = w / 2, h / 2  # big cuts top left and bottom right, small ones elsewhere
    return [(-x + cut, z), (x - small, z), (x, z - small), (x, -z + cut), (x - cut, -z), (-x + small, -z), (-x, -z + small), (-x, z - cut)]


ASPECTS = {"A06": 0.6, "A10": 1.0, "A20": 2.0, "A32": 3.2, "A45": 4.5, "A75": 7.5}
for name, aspect in ASPECTS.items():
    h = 4.0 if aspect >= 1 else 8.0
    w = h * aspect
    short = min(w, h)
    big = 0.2 if aspect >= 3 else 0.09 if aspect >= 1.5 else 0.08
    cut, small = short * big, short * big * 0.3
    metal, neon = mesh("Plate" + name, "Metal"), mesh("Plate" + name, "Neon")
    edge = short * (0.05 if aspect >= 3 else 0.028)
    prism(metal, chamfer(w, h, cut, small), 0.6, None, bevel=edge * 0.6, inset=(edge, -0.12))
    # reinforcement: a raised bar on the two short sides, and bolts
    for side in (-1, 1):
        x = side * (w / 2 - edge * 2.6)
        box(metal, (edge * 1.5, 0.2, h * 0.36), place(x, -0.26, 0), edge * 0.25)
        cylinder(metal, edge * 0.85, 0.16, 6, place(x, -0.24, side * h * 0.33, rx=90), edge * 0.2)
    prism(neon, chamfer(w, h, cut, small), 0.3, None)

# ------------------------------------------------------------- the logo: one block letter each

LETTERS = {  # only the ones in DEADLANDS
    "D": ["####.", "#...#", "#...#", "#...#", "####."], "E": ["#####", "#....", "####.", "#....", "#####"],
    "A": [".###.", "#...#", "#####", "#...#", "#...#"], "L": ["#....", "#....", "#....", "#....", "#####"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#"], "S": [".####", "#....", ".###.", "....#", "####."],
}


def pixels(target, cells, size, depth, bevel, y=0):
    """cells is a set of (column, row); touching cells become one solid."""
    part = bmesh.new()
    verts = {}

    def vert(i, j):
        if (i, j) not in verts:
            verts[(i, j)] = part.verts.new((i * size, 0, j * size))
        return verts[(i, j)]
    for i, j in cells:
        part.faces.new((vert(i, j), vert(i + 1, j), vert(i + 1, j + 1), vert(i, j + 1)))
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    part.normal_update()
    if part.faces[:][0].normal.y > 0:
        bmesh.ops.reverse_faces(part, faces=part.faces[:])
    # diagonal cells share a corner point; split it so the solid stays closed
    bad = [v for v in part.verts if sum(1 for e in v.link_edges if e.is_boundary) > 2]
    for v in bad:
        faces = list(v.link_faces)
        for f in faces[1:]:
            bmesh.utils.face_vert_separate(f, v)
    front = part.faces[:]
    out = bmesh.ops.extrude_face_region(part, geom=front)
    for v in [g for g in out["geom"] if isinstance(g, bmesh.types.BMVert)]:
        v.co.y = depth
    bmesh.ops.recalc_face_normals(part, faces=part.faces[:])
    part.normal_update()
    if bevel:
        rim = [e for e in part.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1 and all(abs(v.co.y) < 1e-4 for v in e.verts)]
        bmesh.ops.bevel(part, geom=rim, offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    bmesh.ops.dissolve_limit(part, angle_limit=0.01, verts=part.verts[:], edges=part.edges[:])
    merge(target, part, place(-2.5 * PIXEL, y, -2.5 * PIXEL))


PIXEL = 1.0
for letter, rows in LETTERS.items():
    cells = {(c, 4 - r) for r, row in enumerate(rows) for c, mark in enumerate(row) if mark == "#"}
    pixels(mesh("Letter" + letter, "Metal"), cells, PIXEL, 1.4, 0.13)
    # the glow: the same letter, a third of a pixel fatter, sitting behind
    fine = set()
    for c, r in cells:
        for i in range(-1, 4):
            for j in range(-1, 4):
                fine.add((c * 3 + i, r * 3 + j))
    pixels(mesh("Letter" + letter, "Neon"), fine, PIXEL / 3, 0.5, 0, y=1.0)

# ------------------------------------------------------------- emblem: a block with a crosshair cut through it

for i in range(6):
    if i % 1 == 0:
        ring(mesh("Emblem", "Metal"), 3.7, 5.0, 1.2, 1, place(0, 0.6, 0, rx=90), start=30 + i * 60 + 5, sweep=50)
for i in range(3):
    a = math.radians(90 + i * 120)
    box(mesh("Emblem", "Metal"), (0.75, 1.0, 2.5), place(math.cos(a) * 1.95, 0, math.sin(a) * 1.95, ry=-(i * 120)), 0.12)
for i in range(6):
    a = math.radians(i * 60 + 30)
    box(mesh("Emblem", "Neon"), (0.28, 0.8, 1.7), place(math.cos(a) * 4.9, 0.1, math.sin(a) * 4.9, ry=-(i * 60 - 60)), 0.05)
prism(mesh("Emblem", "Neon"), [(0.8 * math.cos(math.radians(30 + 60 * i)), 0.8 * math.sin(math.radians(30 + 60 * i))) for i in range(6)], 1.3, None, 0.1)

# ------------------------------------------------------------- platform the player stands on

body, dark, neon = mesh("Platform", "Metal"), mesh("Platform", "Dark"), mesh("Platform", "Neon")
cylinder(dark, 6.6, 0.5, 24, place(0, 0, 0.25), 0.12)
cylinder(body, 5.7, 0.55, 24, place(0, 0, 0.72), 0.14)
cylinder(dark, 4.5, 0.12, 48, place(0, 0, 1.04), 0.04)
ring(neon, 4.6, 4.8, 0.08, 48, place(0, 0, 0.98))
ring(neon, 6.05, 6.25, 0.1, 48, place(0, 0, 0.47))
for i in range(12):
    box(body, (1.1, 0.5, 0.6), place(rz=i * 30) @ place(0, -6.35, 0.3), 0.1)
    if i % 2:
        box(neon, (0.55, 0.12, 0.1), place(rz=i * 30) @ place(0, -6.64, 0.32))
for i in range(8):
    box(body, (0.35, 1.5, 0.07), place(rz=i * 45 + 22.5) @ place(0, -3.4, 1.12), 0.03)

# ------------------------------------------------------------- arcade cabinet

SIDE = [(-3.0, 0), (2.6, 0), (2.6, 4.6), (4.0, 5.6), (4.0, 6.5), (1.7, 7.4), (0.9, 11.6), (3.2, 12.6), (3.2, 14.6), (2.2, 15.4), (-3.0, 15.4)]
side = [(-x, z) for x, z in SIDE]
body, dark, neon, screen = (mesh("Cabinet", r) for r in ("Metal", "Dark", "Neon", "Screen"))
turn = Matrix.Rotation(math.radians(90), 4, "Z")
for s in (-1, 1):
    prism(body, side, 0.4, place(s * 3.6, 0, 0) @ turn, 0)
    for (x1, z1), (x2, z2) in zip(SIDE[1:9], SIDE[2:10]):  # light strip along the front edge
        length = math.hypot(x2 - x1, z2 - z1)
        box(neon, (0.16, 0.12, length), place(s * 3.6, -(x1 + x2) / 2 - 0.03, (z1 + z2) / 2, rx=math.degrees(math.atan2(x2 - x1, z2 - z1))))
box(dark, (6.9, 5.0, 4.5), place(0, 0.4, 2.3), 0.05)
box(dark, (6.9, 4.4, 10.6), place(0, 0.75, 9.8), 0.05)
box(body, (6.9, 4.2, 0.5), place(0, -1.9, 6.45, rx=16), 0.08)
box(body, (6.9, 0.35, 4.6), place(0, -1.35, 9.35, rx=-10.5), 0.08)
box(screen, (5.7, 0.2, 3.7), place(0, -1.58, 9.35, rx=-10.5), 0.05)
box(dark, (6.9, 5.2, 0.6), place(0, -0.4, 12.4), 0.05)
box(screen, (6.7, 0.25, 1.8), place(0, -3.0, 13.6), 0.05)
box(body, (6.9, 5.4, 0.5), place(0, -0.2, 15.2), 0.08)
for x in (-1.9, 1.0):
    cylinder(dark, 0.42, 0.2, 10, place(x, -2.3, 6.68, rx=16), 0.05)
    cylinder(dark, 0.09, 0.9, 6, place(x, -2.45, 7.1, rx=16))
    part = bmesh.new()
    bmesh.ops.create_icosphere(part, subdivisions=1, radius=0.28)
    merge(neon, part, place(x, -2.6, 7.6))
    for i in range(3):
        cylinder(neon, 0.17, 0.16, 8, place(x + 0.75 + i * 0.42, -2.35 + (i % 2) * 0.3, 6.74 - (i % 2) * 0.08, rx=16))
box(body, (3.0, 0.3, 2.4), place(0, -2.2, 2.4), 0.08)
for x in (-0.7, 0.7):
    box(neon, (0.55, 0.1, 0.75), place(x, -2.38, 2.9), 0.03)

# ------------------------------------------------------------- console desk with slanted monitors

body, dark, neon, screen = (mesh("Console", r) for r in ("Metal", "Dark", "Neon", "Screen"))
box(dark, (15, 3.6, 0.6), place(0, 0, 0.3), 0.1)
for x in (-6.4, 0, 6.4):
    box(body, (1.2, 3.0, 3.6), place(x, 0.1, 2.1), 0.12)
box(body, (15, 4.4, 0.5), place(0, -0.2, 4.0, rx=8), 0.12)
box(neon, (14.4, 0.1, 0.12), place(0, -2.42, 3.74))
for i, x in enumerate((-4.9, 0, 4.9)):
    lean = place(x, 0.9, 5.9, rz=-(i - 1) * 14, rx=-14)
    prism(body, chamfer(4.5, 3.1, 0.45, 0.15), 0.35, lean, 0.06)
    prism(screen, chamfer(3.9, 2.5, 0.35, 0.1), 0.12, lean @ place(0, -0.2, 0))
    box(dark, (0.5, 0.5, 1.6), place(x, 1.2, 4.7), 0.05)
for i in range(18):
    box(neon if i % 5 == 0 else dark, (0.5, 0.42, 0.12), place(-6.0 + i * 0.7, -1.15 - (i % 2) * 0.55, 4.18 - (i % 2) * 0.08, rx=8), 0.03)

# ------------------------------------------------------------- hangar window: posts, beams and a sill

body, dark, neon = mesh("Window", "Metal"), mesh("Window", "Dark"), mesh("Window", "Neon")
box(dark, (132, 3, 5), place(0, 0, 2.5), 0.3)
box(body, (132, 3.6, 0.8), place(0, 0, 5.3), 0.2)
box(dark, (132, 4, 10), place(0, 0, 43), 0.3)
box(body, (132, 4.6, 1.2), place(0, 0, 37.6), 0.25)
box(neon, (128, 0.2, 0.3), place(0, -2.4, 37.0))
box(neon, (128, 0.2, 0.22), place(0, -1.9, 5.3))
for i in range(7):
    x = -60 + i * 20
    if i == 3:
        continue  # a wide opening behind the player
    prism(body, [(-1.5, 5), (1.5, 5), (1.0, 12), (1.0, 31), (2.6, 37.5), (-2.6, 37.5), (-1.0, 31), (-1.0, 12)], 3.4, place(x, 0, 0), 0.15)
    box(dark, (1.1, 0.5, 16), place(x, -1.8, 21), 0.1)
    box(neon, (0.22, 0.2, 14), place(x, -2.1, 21))
    for z in (9, 33):
        box(body, (2.7, 4, 0.9), place(x, 0, z), 0.12)

# ------------------------------------------------------------- floor: big worn tiles with lit gaps

body, dark, neon = mesh("Floor", "Metal"), mesh("Floor", "Dark"), mesh("Floor", "Neon")
box(dark, (132, 84, 0.6), place(0, 0, -0.6))
for i in range(11):
    for j in range(7):
        box(body, (11.4, 11.4, 0.5), place(-60 + i * 12, -36 + j * 12, -0.25), 0.16)
for i in range(1, 11, 3):
    box(neon, (0.22, 84, 0.06), place(-66 + i * 12, 0, -0.3))
for j in (2, 5):
    box(neon, (132, 0.22, 0.06), place(0, -42 + j * 12, -0.3))

# ------------------------------------------------------------- ceiling beam with lamps

body, dark, neon = mesh("Truss", "Metal"), mesh("Truss", "Dark"), mesh("Truss", "Neon")
for z in (0, 3):
    for y in (-1.3, 1.3):
        box(body, (90, 0.5, 0.5), place(0, y, z), 0.08)
for i in range(30):
    x = -43.5 + i * 3
    for y in (-1.3, 1.3):
        box(dark, (0.25, 0.25, 4.2), place(x, y, 1.5, ry=45 if i % 2 else -45))
for x in (-30, -10, 10, 30):
    prism(dark, [(-2.6, -0.4), (2.6, -0.4), (1.7, -1.6), (-1.7, -1.6)], 3, place(x, 0, 0), 0.08)
    box(neon, (3.0, 1.9, 0.15), place(x, 0, -1.66))

# ------------------------------------------------------------- the city outside

towers, cyan, pink = mesh("City", "Dark"), mesh("City", "NeonA"), mesh("City", "NeonB")
for row, (distance, count, low, high) in enumerate(((0, 22, 30, 52), (45, 24, 48, 100))):
    for i in range(count):
        w, d, h = random.uniform(9, 15), random.uniform(9, 14), random.uniform(low, high)
        x = (i - (count - 1) / 2) * (320 + row * 130) / count + random.uniform(-3, 3)
        y = distance + random.uniform(-8, 8)
        box(towers, (w, d, h), place(x, y, h / 2))
        if random.random() < 0.6:
            box(towers, (w * 0.6, d * 0.6, h * 0.22), place(x, y, h * 1.1))
        if random.random() < 0.4:
            box(towers, (0.5, 0.5, h * 0.35), place(x, y, h * 1.25))
        glow = cyan if random.random() < 0.55 else pink
        style = random.random()
        front = y - d / 2 - 0.12
        if style < 0.5:  # rows of windows, some dark
            for level in range(int(h / 2.3)):
                for half in (0, 1):
                    if random.random() < 0.7:
                        wide = random.uniform(w * 0.12, w * 0.4)
                        box(glow, (wide, 0.2, 0.6), place(x - w * 0.44 + half * w * 0.46 + wide / 2, front, 2 + level * 2.25))
        elif style < 0.8:  # vertical strips
            for s in (-0.36, 0, 0.36):
                box(glow, (0.45, 0.2, h * 0.82), place(x + s * w, front, h * 0.52))
        else:  # billboard
            box(glow, (w * 0.7, 0.3, w * 0.5), place(x, front, h * 0.75))
            box(glow, (w * 1.02, d * 1.02, 0.4), place(x, y, h))

# ------------------------------------------------------------- hologram of the arena, and traffic

neon = mesh("Hologram", "Neon")
for inner, outer in ((13.4, 13.8), (10.6, 10.75), (16.2, 16.5)):
    ring(neon, inner, outer, 0.12, 48, None)
for i in range(12):
    ring(neon, 14.4, 15.3, 0.12, 3, None, start=i * 30 + 6, sweep=18)
frame = mesh("HologramMap", "Neon")


def wire(x, y, w, d, h):
    t = 0.14
    for z in (0.1, h):
        for s in (-1, 1):
            box(frame, (w, t, t), place(x, y + s * d / 2, z))
            box(frame, (t, d, t), place(x + s * w / 2, y, z))
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(frame, (t, t, h), place(x + sx * w / 2, y + sy * d / 2, h / 2))


for x, y, w, d, h in ((0, 0, 4, 4, 5), (-6, 2, 3, 5, 2.4), (6, -2, 3, 5, 2.4), (-3, -6.5, 5, 2, 1.6), (3, 6.5, 5, 2, 1.6), (-6.5, -4, 2, 2, 3.4), (6.5, 4, 2, 2, 3.4)):
    wire(x, y, w, d, h)

body, neon = mesh("Flyer", "Metal"), mesh("Flyer", "Neon")
prism(body, [(-3, 0), (2.2, 0), (3.2, 0.5), (1.6, 1.3), (-1.8, 1.5), (-3, 1)], 2.2, None, 0.1)
for y in (-1.3, 1.3):
    box(body, (2.6, 0.5, 0.5), place(-1, y, 0.2), 0.1)
box(neon, (0.2, 1.8, 0.35), place(-3.05, 0, 0.55))
box(neon, (0.2, 1.4, 0.25), place(2.95, 0, 0.35))

# ------------------------------------------------------------- write everything out

ROLE_COLOR = {"Metal": (0.10, 0.08, 0.25, 1), "Dark": (0.025, 0.02, 0.06, 1), "Neon": (0.02, 0.8, 1, 1), "Screen": (0.9, 0.03, 0.4, 1), "NeonA": (0.02, 0.6, 1, 1), "NeonB": (1, 0.03, 0.4, 1)}
materials = {}
for role, color in ROLE_COLOR.items():
    m = bpy.data.materials.new(role)
    m.use_nodes = True
    shader = m.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = color
    if role in ("Metal", "Dark"):
        shader.inputs["Metallic"].default_value, shader.inputs["Roughness"].default_value = 0.8, 0.35
    else:
        shader.inputs["Emission Color"].default_value, shader.inputs["Emission Strength"].default_value = color, 2.5
    materials[role] = m

objects, report, problems = {}, {}, []
for (asset, role), bm in bag.items():
    name = f"{asset}__{role}"
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    data = bpy.data.meshes.new(name)
    bm.to_mesh(data)
    bm.free()
    data.materials.append(materials[role])
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    objects[name] = obj
    xs, ys, zs = zip(*[v.co for v in data.vertices])
    low, high = (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))
    report[name] = {"tris": len(data.polygons), "size": [round(high[i] - low[i], 3) for i in range(3)], "center": [round((high[i] + low[i]) / 2, 3) for i in range(3)]}
    if len(data.polygons) > 20000:
        problems.append(name)
json.dump(report, open(os.path.join(OUT, "ui_assets.json"), "w"), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "deadlands_ui.blend"))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "deadlands_ui.glb"), export_format="GLB", export_yup=True, export_apply=True, export_cameras=False, export_lights=False)
# the letters alone, for uploading them without the rest
for o in scene.objects:
    o.select_set(o.name.startswith(("LetterD__", "LetterN__")))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "deadlands_letters_DN.glb"), export_format="GLB", export_yup=True, export_apply=True, export_cameras=False, export_lights=False, use_selection=True)
print("ASSETS", len(report), "TRIS", sum(r["tris"] for r in report.values()), "OVER LIMIT", problems, "KB", os.path.getsize(os.path.join(OUT, "deadlands_ui.glb")) // 1024)

if RENDER:
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items} else "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 8
    scene.render.resolution_x, scene.render.resolution_y = 960, 540
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.03, 0.02, 0.08, 1)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam

    def lamp(at, color, power, size=6):
        data = bpy.data.lights.new("L", "AREA")
        data.color, data.energy, data.size = color, power, size
        o = bpy.data.objects.new("L", data)
        o.location = at
        o.rotation_euler = (-Vector(at) + Vector((0, 0, 6))).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(o)
        return o

    def shot(name, show, eye, look, lens, lights):
        for o in objects.values():
            o.hide_render = o.name not in show
            if o.name in show:
                o.matrix_world = show[o.name]
        copies = []
        made = [lamp(*l) for l in lights]
        cam.location, cam.data.lens = eye, lens
        cam.data.clip_end = 2000
        cam.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, name)
        bpy.ops.render.render(write_still=True)
        for o in made + copies:
            bpy.data.objects.remove(o)

    def every(asset, matrix):
        return {n: matrix for n in objects if n.split("__")[0] == asset}

    show = {}
    for asset, m in (("Floor", place()), ("Window", place(0, 30, 0)), ("City", place(0, 130, -30)), ("Platform", place()), ("Cabinet", place(-17, 9, 0, rz=38)), ("Console", place(17, 12, 0, rz=-28)), ("Truss", place(0, 4, 27)), ("Hologram", place(10, 62, 6)), ("HologramMap", place(10, 62, 6)), ("Flyer", place(-20, 70, 24))):
        show.update(every(asset, m))
    shot("preview_lobby.png", show, (0, -30, 8), (0, 0, 7), 30, [((-14, -16, 16), (0.2, 0.8, 1), 5000), ((14, -14, 14), (1, 0.2, 0.6), 4000), ((0, 10, 22), (0.7, 0.6, 1), 5000)])
    show, x = {}, -24
    spots = {"D": (0, 0), "E": (6.2, 0), "A": (12.4, 0), "L": (0, -6.6), "N": (6.2, -6.6), "S": (12.4, -6.6)}
    for letter, (x, z) in spots.items():
        show.update(every("Letter" + letter, place(x - 18, 0, z + 9)))
    show.update(every("Emblem", place(16, 0, 6)))
    for i, name in enumerate(ASPECTS):
        spot = [(-20, -9), (-13, -9), (-5, -9), (6, -9), (-12, -16), (12, -16)][i]
        show.update(every("Plate" + name, place(spot[0], 0, spot[1])))
    shot("preview_kit.png", show, (6, -62, -2), (-1, 0, -2.5), 42, [((-20, -30, 20), (0.5, 0.9, 1), 14000, 10), ((20, -30, -8), (1, 0.4, 0.8), 11000, 10)])
