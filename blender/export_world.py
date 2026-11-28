"""Create and export a matching stylized racing environment as a GLB.

Run with Blender 3.6+ in background mode:
  blender -b --python blender/export_world.py

The output is Race-Against-Time-World.glb in the repository root (or pass an
output path as the first argument after `--`). All geometry is generated here;
no external assets are required.
"""
import math
import os
import sys
import bpy
from mathutils import Vector

RX, RY = 90.0, 55.0
SEGMENTS = 160


def material(name, color, metallic=0.0, roughness=0.8):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat


def assign(obj, mat):
    obj.data.materials.append(mat)
    return obj


def cube(name, location, scale, mat, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Soft edges", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    return assign(obj, mat)


def ribbon(name, width, z, mat):
    verts, faces = [], []
    points = [(RX * math.cos(2 * math.pi * i / SEGMENTS),
               RY * math.sin(2 * math.pi * i / SEGMENTS)) for i in range(SEGMENTS)]
    for i, (x, y) in enumerate(points):
        nx, ny = points[(i + 1) % SEGMENTS]
        tx, ty = nx - x, ny - y
        length = math.hypot(tx, ty)
        sx, sy = -ty / length * width / 2, tx / length * width / 2
        verts.extend([(x - sx, y - sy, z), (x + sx, y + sy, z)])
        faces.append((2 * i, 2 * i + 1, 2 * ((i + 1) % SEGMENTS) + 1, 2 * ((i + 1) % SEGMENTS)))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def tree(x, y, scale, trunk_mat, leaf_mats):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.35 * scale,
                                         depth=3.2 * scale, location=(x, y, 1.6 * scale))
    assign(bpy.context.object, trunk_mat).name = "Pine trunk"
    for layer in range(3):
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=(2.1 - layer * 0.42) * scale,
                                        radius2=0, depth=3.0 * scale,
                                        location=(x, y, (3.3 + layer * 1.55) * scale))
        assign(bpy.context.object, leaf_mats[layer % len(leaf_mats)]).name = "Pine crown"


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)

    grass = material("Meadow green", (0.25, 0.48, 0.18))
    shoulder = material("Warm concrete", (0.78, 0.75, 0.66))
    asphalt = material("Graphite asphalt", (0.075, 0.09, 0.12), roughness=0.92)
    white = material("Ivory markings", (0.95, 0.92, 0.82))
    red = material("Racing red", (0.78, 0.09, 0.06))
    trunk = material("Pine bark", (0.30, 0.18, 0.10))
    leaves = [material("Pine green %d" % i, c) for i, c in enumerate(
        [(0.08, 0.28, 0.14), (0.12, 0.36, 0.18), (0.16, 0.42, 0.21)])]
    blue = material("Electric blue car", (0.02, 0.42, 0.75), metallic=0.35, roughness=0.35)
    glass = material("Pale blue glass", (0.40, 0.78, 0.86), metallic=0.1, roughness=0.22)
    tire = material("Rubber", (0.025, 0.03, 0.04))

    bpy.ops.mesh.primitive_plane_add(size=420, location=(0, 0, -0.2))
    ground = bpy.context.object
    ground.name = "World ground"
    ground.scale.y = 320 / 420
    assign(ground, grass)
    ribbon("Continuous pale track shoulder", 17.0, 0.0, shoulder)
    ribbon("Closed asphalt racing circuit", 12.0, 0.08, asphalt)

    # Center-line dashes and start/finish tiles.
    for i in range(0, SEGMENTS, 8):
        a, b = 2 * math.pi * i / SEGMENTS, 2 * math.pi * (i + 3) / SEGMENTS
        x, y = RX * math.cos((a + b) / 2), RY * math.sin((a + b) / 2)
        dash = cube("Center line dash", (x, y, 0.19), (3.0, 0.28, 0.035), white)
        dash.rotation_euler.z = math.atan2(RY * (math.sin(b) - math.sin(a)), RX * (math.cos(b) - math.cos(a)))
    for j in range(11):
        if j % 2 == 0:
            cube("Start finish checker", (j - 5, -RY, 0.22), (1.0, 1.2, 0.05), tire)

    # Low, soft green mounds frame the circuit.
    for i in range(22):
        angle = 2 * math.pi * i / 22
        radius = 112 + (i * 13) % 18
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8,
            location=(math.cos(angle) * radius, math.sin(angle) * radius * 0.72, 3.0))
        hill = bpy.context.object
        hill.name = "Rolling green hill"
        hill.scale = (15 + (i % 4) * 2, 12, 5 + i % 3)
        assign(hill, grass)

    for i in range(44):
        angle = 2 * math.pi * i / 44 + 0.07
        x = math.cos(angle) * (108 + (i * 17) % 27)
        y = math.sin(angle) * (69 + (i * 11) % 20)
        tree(x, y, 0.8 + (i % 5) * 0.1, trunk, leaves)

    # A red gantry marks the start line.
    cube("Start gantry crossbeam", (0, -RY, 7.8), (15.2, 0.8, 0.8), red)
    for x in (-7.3, 7.3):
        cube("Start gantry pillar", (x, -RY, 4.0), (0.6, 0.6, 8.0), white)
    for x in range(-6, 7, 2):
        cube("Start light", (x, -RY - 0.48, 7.75), (0.75, 0.2, 0.35), white)

    # Simple placeholder racer, intentionally easy to replace with an imported model.
    car_x, car_y = 0, -RY + 4
    cube("Placeholder car body", (car_x, car_y, 0.85), (2.2, 4.1, 0.65), blue, 0.12)
    cube("Placeholder car cabin", (car_x, car_y - 0.15, 1.48), (1.65, 1.8, 0.72), glass, 0.12)
    cube("Placeholder rear spoiler", (car_x, car_y + 1.72, 1.42), (2.5, 0.42, 0.16), white)
    for x in (-1.12, 1.12):
        for y in (car_y - 1.35, car_y + 1.35):
            bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.48, depth=0.32,
                                                 location=(x, y, 0.5), rotation=(0, math.pi / 2, 0))
            assign(bpy.context.object, tire).name = "Car tire"

    # A clean hero camera and sun make the exported file useful as a standalone scene.
    bpy.ops.object.camera_add(location=(0, -178, 142))
    camera = bpy.context.object
    camera.name = "Circuit overview camera"
    direction = Vector((0, 0, 0)) - camera.location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 48
    bpy.context.scene.camera = camera
    bpy.ops.object.light_add(type="SUN", location=(0, 0, 100))
    sun = bpy.context.object
    sun.name = "Warm daylight"
    sun.rotation_euler = (math.radians(28), math.radians(-18), math.radians(-25))
    sun.data.energy = 2.0
    sun.data.angle = math.radians(18)

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if bpy.app.version >= (4, 2, 0) else "BLENDER_EEVEE"
    scene.world.color = (0.28, 0.42, 0.58)
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 1000
    scene.render.resolution_percentage = 100

    output = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else "Race-Against-Time-World.glb"
    output = os.path.abspath(output)
    bpy.ops.export_scene.gltf(filepath=output, export_format="GLB", export_apply=True)
    print("Exported racing world to:", output)


if __name__ == "__main__":
    main()
