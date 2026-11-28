# Race-Against-Time

A small, asset-free 3D time-trial world prototype. The scene is built from procedural primitives so you can run it now and replace the placeholder car and scenery with your own 3D files as you import them.

## Run the game world

1. Install [Godot 4](https://godotengine.org/download/).
2. Import this repository's `project.godot` in Godot.
3. Press **F6** (or **F5** to run the project).

The prototype includes a closed oval circuit, shoulders and road markings, a start/finish gantry, a placeholder car, trees, hills, daylight, an overview camera, and a title overlay. This is a world/visual prototype; driving physics and race timing are not implemented yet.

## Export the same world as GLB

A binary `.glb` is generated with Blender's exporter. The source script is `blender/export_world.py`; Blender 3.6 or newer is required. From the repository root, run:

```bash
blender -b --python blender/export_world.py
```

This creates `Race-Against-Time-World.glb` in the repository root. To choose another output path:

```bash
blender -b --python blender/export_world.py -- /path/to/Race-Against-Time-World.glb
```

The GLB contains the circuit, scenery, placeholder car, camera, and sun. Import your own models into the Blender script or Godot project as they become available.
