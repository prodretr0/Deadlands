# Deadlands map skies: three low-poly cube-map skies, six 1024 px faces each.
# Run: blender --background --factory-startup --python build_skies.py -- <output folder> [size]
#
# Everything is unlit: each face of a shape gets its colour here from the sky's own sun,
# so the seams match and the sky agrees with the light the map uses in Roblox (MapConfig).
# Directions are Roblox ones: x right, y up, -z front.

import bpy, math, os, random, sys
from mathutils import Vector, Matrix, noise

args = sys.argv[sys.argv.index("--") + 1:]
OUT, SIZE = args[0], int(args[1]) if len(args) > 1 else 1024
os.makedirs(OUT, exist_ok=True)
FAR = 1000.0


def blender(v):
    return Vector((v[0], -v[2], v[1]))


def rgb(text):
    # sRGB hex to linear
    out = []
    for i in (0, 2, 4):
        c = int(text[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return Vector(out)


def mix(a, b, k):
    return a.lerp(b, max(0.0, min(1.0, k)))


def toward(azimuth, elevation, distance):
    a, e = math.radians(azimuth), math.radians(elevation)
    return Vector((math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e))) * distance


class Sky:
    def __init__(self, name, sun, stops, glow, seed):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.name, self.sun, self.random = name, Vector(sun).normalized(), random.Random(seed)
        self.verts, self.faces, self.colors = [], [], []
        scene = self.scene = bpy.context.scene
        scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items} else "BLENDER_EEVEE_NEXT"
        scene.eevee.taa_render_samples = 16
        scene.render.resolution_x = scene.render.resolution_y = SIZE
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGB"
        scene.view_settings.view_transform = "Standard"
        self.world(stops, glow)

    def world(self, stops, glow):
        world = bpy.data.worlds.new("Sky")
        self.scene.world = world
        world.use_nodes = True
        tree = world.node_tree
        new, link = tree.nodes.new, tree.links.new
        coord, split, ramp = new("ShaderNodeTexCoord"), new("ShaderNodeSeparateXYZ"), new("ShaderNodeValToRGB")
        link(coord.outputs["Generated"], split.inputs[0])
        lift = new("ShaderNodeMath")
        lift.operation, lift.inputs[1].default_value, lift.inputs[2].default_value = "MULTIPLY_ADD", 0.5, 0.5
        link(split.outputs[2], lift.inputs[0])
        link(lift.outputs[0], ramp.inputs[0])
        ramp.color_ramp.interpolation = "EASE"
        elements = ramp.color_ramp.elements
        while len(elements) < len(stops):
            elements.new(0.5)
        for element, (height, color) in zip(elements, stops):
            element.position = height * 0.5 + 0.5
            element.color = (*rgb(color), 1)
        dot, power, screen = new("ShaderNodeVectorMath"), new("ShaderNodeMath"), new("ShaderNodeMix")
        dot.operation, dot.inputs[1].default_value = "DOT_PRODUCT", blender(self.sun)
        link(coord.outputs["Generated"], dot.inputs[0])
        color, tight, amount = glow
        power.operation, power.inputs[1].default_value, power.use_clamp = "POWER", tight, True
        floor = new("ShaderNodeMath")
        floor.operation, floor.inputs[1].default_value = "MAXIMUM", 0
        link(dot.outputs["Value"], floor.inputs[0])
        link(floor.outputs[0], power.inputs[0])
        scale = new("ShaderNodeMath")
        scale.operation, scale.inputs[1].default_value = "MULTIPLY", amount
        link(power.outputs[0], scale.inputs[0])
        screen.data_type = "RGBA"
        link(scale.outputs[0], screen.inputs["Factor"])
        link(ramp.outputs[0], screen.inputs[6])
        screen.inputs[7].default_value = (*rgb(color), 1)
        link(screen.outputs[2], tree.nodes["Background"].inputs[0])

    def face(self, points, color):
        start = len(self.verts)
        self.verts.extend(blender(p) for p in points)
        self.faces.append(tuple(range(start, start + len(points))))
        self.colors.append(color)

    def lit(self, points, center, light, shade):
        normal = (points[1] - points[0]).cross(points[2] - points[0])
        middle = sum(points, Vector()) / len(points)
        if normal.dot(middle - center) < 0:
            normal = -normal
        amount = normal.normalized().dot(self.sun) * 0.5 + 0.5
        return mix(shade, light, amount * 1.15 - 0.08 + self.random.uniform(-0.05, 0.05))

    def disc(self, direction, radius, color, distance, sides=40, stripes=None):
        # a flat disc facing the middle; stripes cuts bands out of the lower half
        out = Vector(direction).normalized()
        right = out.cross(Vector((0, 1, 0))).normalized()
        up = right.cross(out)
        size = math.tan(math.radians(radius)) * distance
        center = out * distance
        bands = [(-1.0, 1.0)]
        if stripes:
            bands, low = [], -1.0
            for i in range(stripes):
                gap = 0.09 - i * 0.012
                top = low + 0.055 + i * 0.03
                bands.append((low, top))
                low = top + gap
            bands.append((low, 1.0))
        for low, high in bands:
            steps = max(2, int((high - low) * 24))
            for i in range(steps):
                a, b = low + (high - low) * i / steps, low + (high - low) * (i + 1) / steps
                wa, wb = math.sqrt(max(0, 1 - a * a)), math.sqrt(max(0, 1 - b * b))
                shade = color((a + b) / 2)
                self.face([center + (right * x + up * y) * size for x, y in ((-wa, a), (wa, a), (wb, b), (-wb, b))], shade)

    def blob(self, center, size, light, shade, detail=2, rough=0.12, flat=None):
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        seed = Vector((self.random.random() * 50, self.random.random() * 50, 0))
        out = Vector(center).normalized()
        right = out.cross(Vector((0, 1, 0))).normalized()
        up = Vector((0, 1, 0))
        for v in bm.verts:
            v.co *= 1 + noise.noise(v.co * 1.7 + seed) * rough * 2
            if flat is not None and v.co.y < flat:
                v.co.y = flat + (v.co.y - flat) * 0.15
        for f in bm.faces:
            points = [center + right * v.co.x * size[0] + up * v.co.y * size[1] + out * v.co.z * size[2] for v in f.verts]
            self.face(points, self.lit(points, center, light, shade))
        bm.free()

    def cloud(self, azimuth, elevation, width, light, shade, distance=600, puffs=6):
        # puffs side by side on one flat base, tallest in the middle
        center = toward(azimuth, elevation, distance)
        right = Vector((math.cos(math.radians(azimuth)), 0, math.sin(math.radians(azimuth))))
        for i in range(puffs):
            along = (i + 0.5) / puffs * 2 - 1
            size = width * (0.25 - 0.13 * abs(along)) * self.random.uniform(0.8, 1.25)
            at = center + right * along * width * 0.46 + center.normalized() * self.random.uniform(-0.1, 0.1) * width
            self.blob(at + Vector((0, size * 0.35, 0)), (size, size, size), light, shade, 2, 0.07, -0.35)

    def ridge(self, distance, low, high, light, shade, steps, wide=0.35, flat=0.0, base=-60):
        # a closed ring of hills, or of flat-topped mesas when flat is above 0
        seed = self.random.random() * 90
        ring = []
        for i in range(steps):
            a = i / steps * math.tau
            n = noise.noise(Vector((math.cos(a) * 3.1 + seed, math.sin(a) * 3.1, 0))) + 0.45 * noise.noise(Vector((math.cos(a) * 9 + seed, math.sin(a) * 9, 5)))
            k = max(0, min(1, n * 0.9 + 0.42))
            if flat:
                # four points share one height, so tops are level and the sides drop steeply
                block = noise.noise(Vector((i // 4 * 7.3 + seed, seed, 2)))
                k = (0.08 if block < -0.12 else 0.55 if block < 0.15 else 1.0) * flat + k * (1 - flat)
                if i % 4 == 3:
                    k *= 0.75
            jitter = (self.random.random() - 0.5) * 0.35 * math.tau / steps
            ring.append((a + jitter, low + (high - low) * k + self.random.uniform(-1, 1) * (high - low) * 0.05))
        for i in range(steps):
            (a0, h0), (a1, h1) = ring[i], ring[(i + 1) % steps]
            d0 = Vector((math.sin(a0), 0, -math.cos(a0)))
            d1 = Vector((math.sin(a1), 0, -math.cos(a1)))
            near = 1 - wide
            up = Vector((0, 1, 0))
            crest = [d0 * distance + up * h0, d1 * distance + up * h1]
            foot0, foot1 = d0 * distance * near + up * base, d1 * distance * near + up * base
            shoulder = (crest[0] + crest[1]) / 2 * 0.62 + (foot0 + foot1) / 2 * 0.38
            shoulder += up * self.random.uniform(-0.1, 0.12) * (high - low)
            inside = (crest[0] + crest[1]) * 0.55 - up * 400
            for tri in ((crest[0], crest[1], shoulder), (crest[1], foot1, shoulder), (foot1, foot0, shoulder), (foot0, crest[0], shoulder)):
                self.face(list(tri), self.lit(list(tri), inside, light, shade))

    def city(self, distance, count, low, high, wall, roof, lamps, lit=0.3, base=-200):
        for i in range(count):
            a = (i + self.random.uniform(-0.3, 0.3)) / count * 360
            wide, tall = distance * self.random.uniform(0.035, 0.075), self.random.uniform(low, high)
            out = toward(a, 0, 1)
            right = Vector((-out.z, 0, out.x))
            d = distance * self.random.uniform(0.92, 1.08)
            front = out * d

            def quad(x0, x1, y0, y1, color, near=0.0):
                self.face([front - out * near + right * x + Vector((0, y, 0)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))], color)

            body = mix(wall, roof, self.random.random() * 0.5)
            quad(-wide / 2, wide / 2, base, tall, body)
            quad(-wide / 2, -wide * 0.22, base, tall, mix(body, roof, 0.6), 0.5)
            quad(-wide * 0.2, wide * 0.2, tall, tall + wide * self.random.uniform(0.1, 0.5), roof)
            cell = wide / 6
            lamp = self.random.choice(lamps)
            for r in range(int((tall - 2) / (cell * 1.5))):
                for c in range(5):
                    if self.random.random() < lit:
                        x, y = -wide / 2 + cell * (c + 0.75), tall - cell * 1.5 * (r + 1)
                        quad(x, x + cell * 0.55, y, y + cell * 0.8, lamp, 1.0)

    def stars(self, count, colors, low=8):
        # little square pixels, like an old game screen
        for _ in range(count):
            out = toward(self.random.uniform(0, 360), math.degrees(math.asin(self.random.uniform(math.sin(math.radians(low)), 1))), 900)
            size = self.random.choice((0.9, 0.9, 1.3, 2.0))
            d = out.normalized()
            side = Vector((1, 0, 0)) if abs(d.y) > 0.98 else d.cross(Vector((0, 1, 0))).normalized()
            up = side.cross(d)
            self.face([out + side * x * size + up * y * size for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], self.random.choice(colors))

    def finish(self):
        mesh = bpy.data.meshes.new("Sky")
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.color_attributes.new("Tint", "FLOAT_COLOR", "CORNER")
        for polygon, color in zip(mesh.polygons, self.colors):
            for loop in polygon.loop_indices:
                layer.data[loop].color = (*color, 1)
        material = bpy.data.materials.new("Sky")
        material.use_nodes = True
        tree = material.node_tree
        tree.nodes.clear()
        tint, emit, out = tree.nodes.new("ShaderNodeVertexColor"), tree.nodes.new("ShaderNodeEmission"), tree.nodes.new("ShaderNodeOutputMaterial")
        tint.layer_name = "Tint"
        tree.links.new(tint.outputs[0], emit.inputs[0])
        tree.links.new(emit.outputs[0], out.inputs[0])
        mesh.materials.append(material)
        self.scene.collection.objects.link(bpy.data.objects.new("Sky", mesh))

        data = bpy.data.cameras.new("Eye")
        data.angle, data.clip_end = math.radians(90), 5000
        eye = bpy.data.objects.new("Eye", data)
        self.scene.collection.objects.link(eye)
        self.scene.camera = eye
        # which way each Roblox sky face looks, and which way is up in its picture
        X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
        for face, (look, up) in {"Ft": (-Z, Y), "Lf": (X, Y), "Bk": (Z, Y), "Rt": (-X, Y), "Up": (Y, X), "Dn": (-Y, -X)}.items():
            look, up = blender(look), blender(up)
            right = look.cross(up)
            eye.matrix_world = Matrix((right, up, -look)).transposed().to_4x4()
            self.scene.render.filepath = os.path.join(OUT, f"sky_{self.name}_{face}.png")
            bpy.ops.render.render(write_still=True)
        print("SKY", self.name, len(self.faces), "faces")


def coinfall():
    # desert sunset: a striped arcade sun over mesas, pink clouds, violet overhead
    s = Sky("coinfall", (0, 0.47, -0.883), [(-0.25, "8a4f7a"), (-0.02, "ff9d6b"), (0.1, "ffb877"), (0.3, "f78fa0"), (0.58, "a26fd0"), (1.0, "4f4bb0")], ("ffe2a0", 14, 0.75), 11)
    top, low = rgb("fff3b8"), rgb("ffb14d")
    s.disc(s.sun, 9.5, lambda y: mix(low, top, y * 0.5 + 0.5), 850, stripes=5)
    s.ridge(900, 20, 170, rgb("f0a08c"), rgb("c0739a"), 64, flat=0.75)
    s.ridge(640, 5, 100, rgb("e08a6e"), rgb("8f5590"), 52, flat=0.8)
    s.ridge(420, -20, 34, rgb("c9785e"), rgb("6d4279"), 44)
    light, shade = rgb("ffe0c4"), rgb("d583b4")
    for a, e, w in ((38, 24, 210), (74, 38, 150), (112, 19, 240), (150, 33, 170), (196, 22, 220), (232, 42, 150), (262, 20, 230), (300, 30, 180), (334, 16, 170), (15, 58, 140), (170, 62, 150), (285, 60, 130)):
        s.cloud(a, e, w, light, shade)
    s.finish()


def hollow():
    # clear morning over the town: green hills, far rooftops, chunky white clouds, a pale day moon
    s = Sky("hollow", (0, 0.766, 0.643), [(-0.25, "6fae8c"), (-0.02, "d8f3ee"), (0.08, "b9ecf2"), (0.3, "6fd0f0"), (0.62, "3a9ae6"), (1.0, "2a6fce")], ("fff8d8", 30, 0.8), 23)
    s.disc(s.sun, 4.2, lambda y: rgb("fffbe0"), 880)
    moon = toward(305, 34, 880)
    s.blob(moon, (92, 92, 92), rgb("d9f0fb"), rgb("7fc3ea"), 3, 0.03)
    s.ridge(920, 40, 190, rgb("a8dfe0"), rgb("7cbcd8"), 60)
    s.city(700, 46, 20, 88, rgb("8fc7da"), rgb("6fa6cc"), [rgb("d9f6f4"), rgb("ffe9b0")], 0.35, -60)
    s.ridge(600, 0, 82, rgb("8fd68c"), rgb("4f9f92"), 56)
    s.ridge(400, -18, 30, rgb("7fcf62"), rgb("3f9470"), 48)
    light, shade = rgb("ffffff"), rgb("a9d3f0")
    for a, e, w in ((20, 22, 240), (58, 36, 170), (92, 20, 260), (128, 44, 150), (150, 18, 200), (214, 21, 250), (246, 38, 170), (272, 19, 210), (338, 40, 180), (352, 17, 160), (70, 62, 150), (210, 64, 140), (330, 66, 130)):
        s.cloud(a, e, w, light, shade)
    s.finish()


def arena():
    # arcade night: neon city, square stars, a big moon where the light comes from
    s = Sky("arena", (0, 0.643, -0.766), [(-0.25, "1a1240"), (-0.02, "ff5fb0"), (0.09, "a548c8"), (0.3, "4a35a8"), (0.6, "261d78"), (1.0, "140f4c")], ("a9c8ff", 26, 0.55), 37)
    s.stars(420, [rgb("ffffff"), rgb("8ff4ff"), rgb("ffb3e6"), rgb("ffe98a")])
    s.blob(s.sun * 860, (105, 105, 105), rgb("fffbe8"), rgb("cfd8ff"), 3, 0.03)
    s.ridge(940, 20, 130, rgb("7a45b8"), rgb("4b2d92"), 58)
    s.city(780, 70, 30, 175, rgb("3d2b86"), rgb("2c1f68"), [rgb("ff6fc4"), rgb("5fe9ff"), rgb("ffd75f")], 0.4)
    s.city(560, 52, 5, 92, rgb("241a5c"), rgb("1a1346"), [rgb("ff2daa"), rgb("28ebff"), rgb("ffe13c")], 0.45)
    s.ridge(430, -30, 6, rgb("2a1f66"), rgb("1a1240"), 40, base=-200)
    light, shade = rgb("9a78e0"), rgb("4a3398")
    for a, e, w in ((48, 24, 220), (98, 34, 170), (146, 23, 240), (205, 30, 190), (250, 22, 220), (298, 36, 170), (330, 23, 190), (180, 60, 150)):
        s.cloud(a, e, w, light, shade)
    s.finish()


for build in (coinfall, hollow, arena):
    if len(args) < 3 or build.__name__ in args[2:]:
        build()
