extends Node3D
## A self-contained, stylized time-trial racing environment built from primitives.
## Replace the placeholder car/props with imported models as they become available.

const TRACK_SEGMENTS := 160
const TRACK_RADIUS_X := 90.0
const TRACK_RADIUS_Z := 55.0
const ROAD_WIDTH := 12.0

var _road_material: StandardMaterial3D
var _ground_material: StandardMaterial3D

func _ready() -> void:
	_build_materials()
	_build_lighting()
	_build_ground()
	_build_track()
	_build_scenery()
	_build_start_finish()
	_build_car()
	_build_camera()
	_build_hud()

func _build_materials() -> void:
	_road_material = _material(Color("252b35"), 0.05, 0.75)
	_ground_material = _material(Color("5d9348"), 0.0, 0.95)

func _material(color: Color, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func _build_lighting() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3989c9")
	sky_mat.sky_horizon_color = Color("b8d7e8")
	sky_mat.ground_bottom_color = Color("475344")
	sky_mat.ground_horizon_color = Color("9eaa8f")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d6e5f2")
	environment.ambient_light_energy = 0.65
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("fff1d2")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(420.0, 320.0)
	ground.mesh = mesh
	ground.material_override = _ground_material
	ground.position.y = -0.15
	add_child(ground)

func _build_track() -> void:
	var points := _track_points()
	# A broad lighter shoulder beneath the asphalt gives the circuit a clear silhouette.
	var shoulder := _make_track_ribbon(points, ROAD_WIDTH + 5.0, 0.0)
	shoulder.material_override = _material(Color("d9d4c3"), 0.0, 0.9)
	add_child(shoulder)
	var road := _make_track_ribbon(points, ROAD_WIDTH, 0.08)
	road.material_override = _road_material
	add_child(road)

	# Short, regularly spaced center dashes make the loop legible from a distance.
	for i in range(0, TRACK_SEGMENTS, 8):
		var a := points[i]
		var b := points[(i + 3) % TRACK_SEGMENTS]
		var mid := (a + b) * 0.5
		var dash := _box(Vector3(3.0, 0.035, 0.28), Color("f6e8aa"))
		dash.position = Vector3(mid.x, 0.19, mid.z)
		dash.rotation.y = atan2(b.x - a.x, b.z - a.z)
		add_child(dash)

func _track_points() -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in range(TRACK_SEGMENTS):
		var angle := TAU * float(i) / float(TRACK_SEGMENTS)
		points.append(Vector3(TRACK_RADIUS_X * cos(angle), 0.0, TRACK_RADIUS_Z * sin(angle)))
	return points

func _make_track_ribbon(points: PackedVector3Array, width: float, height: float) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(points.size()):
		var current := points[i]
		var next := points[(i + 1) % points.size()]
		var tangent := (next - current).normalized()
		var side := Vector3(-tangent.z, 0.0, tangent.x) * width * 0.5
		var base := vertices.size()
		vertices.append(current - side + Vector3.UP * height)
		vertices.append(current + side + Vector3.UP * height)
		vertices.append(next - side + Vector3.UP * height)
		vertices.append(next + side + Vector3.UP * height)
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _road_material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance

func _build_scenery() -> void:
	# Low rolling hills around the circuit.
	for i in range(22):
		var angle := TAU * float(i) / 22.0
		var hill := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		hill.mesh = sphere
		hill.material_override = _material(Color("71985b" if i % 2 == 0 else "7da363"))
		var radius := 112.0 + float((i * 13) % 18)
		hill.position = Vector3(cos(angle) * radius, -2.0, sin(angle) * radius * 0.72)
		hill.scale = Vector3(15.0 + float(i % 4) * 2.0, 5.0 + float(i % 3), 12.0)
		add_child(hill)

	# Stylized pines, placed outside the racing surface.
	for i in range(44):
		var angle := TAU * float(i) / 44.0 + 0.07
		var radius_x := 108.0 + float((i * 17) % 27)
		var radius_z := 69.0 + float((i * 11) % 20)
		var pos := Vector3(cos(angle) * radius_x, 0.0, sin(angle) * radius_z)
		_add_tree(pos, 0.8 + float(i % 5) * 0.1)

	# Red-and-white safety blocks on the outside of selected bends.
	for i in range(0, TRACK_SEGMENTS, 4):
		var angle := TAU * float(i) / TRACK_SEGMENTS
		if i % 8 == 0:
			var barrier := _box(Vector3(2.4, 0.8, 1.1), Color("e8e4d8") if i % 16 == 0 else Color("d94437"))
			barrier.position = Vector3(cos(angle) * (TRACK_RADIUS_X + 9.0), 0.4, sin(angle) * (TRACK_RADIUS_Z + 9.0))
			barrier.rotation.y = angle
			add_child(barrier)

func _add_tree(pos: Vector3, size: float) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.35 * size
	trunk_mesh.bottom_radius = 0.5 * size
	trunk_mesh.height = 3.2 * size
	trunk.mesh = trunk_mesh
	trunk.material_override = _material(Color("76533a"))
	trunk.position = pos + Vector3(0.0, 1.6 * size, 0.0)
	add_child(trunk)
	for layer in range(3):
		var crown := MeshInstance3D.new()
		var cone := ConeMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = (2.1 - float(layer) * 0.42) * size
		cone.height = 3.0 * size
		crown.mesh = cone
		crown.material_override = _material(Color("276744") if layer != 1 else Color("34784c"))
		crown.position = pos + Vector3(0.0, (3.3 + float(layer) * 1.55) * size, 0.0)
		add_child(crown)

func _build_start_finish() -> void:
	# Start line crosses the southern straight of the oval.
	var stripe := _box(Vector3(ROAD_WIDTH, 0.035, 1.2), Color("f6f6f2"))
	stripe.position = Vector3(0.0, 0.2, -TRACK_RADIUS_Z)
	add_child(stripe)
	for x in range(-5, 6):
		if abs(x) % 2 == 0:
			var tile := _box(Vector3(1.0, 0.045, 1.2), Color("20242a"))
			tile.position = Vector3(float(x), 0.225, -TRACK_RADIUS_Z)
			add_child(tile)

	# Simple overhead gantry on the start line.
	var post_left := _box(Vector3(0.6, 8.0, 0.6), Color("e9edf0"))
	post_left.position = Vector3(-7.3, 4.0, -TRACK_RADIUS_Z)
	add_child(post_left)
	var post_right := _box(Vector3(0.6, 8.0, 0.6), Color("e9edf0"))
	post_right.position = Vector3(7.3, 4.0, -TRACK_RADIUS_Z)
	add_child(post_right)
	var beam := _box(Vector3(15.2, 0.8, 0.8), Color("ed4b3b"))
	beam.position = Vector3(0.0, 7.8, -TRACK_RADIUS_Z)
	add_child(beam)
	for x in range(-6, 7, 2):
		var lamp := _box(Vector3(0.75, 0.35, 0.2), Color("fff2b0"))
		lamp.position = Vector3(float(x), 7.75, -TRACK_RADIUS_Z - 0.48)
		add_child(lamp)

func _build_car() -> void:
	var car := Node3D.new()
	car.name = "PlaceholderRaceCar"
	car.position = Vector3(0.0, 0.0, -TRACK_RADIUS_Z + 4.0)
	add_child(car)
	var body := _box(Vector3(2.2, 0.65, 4.1), Color("18a9e0"), 0.25)
	body.position.y = 0.85
	car.add_child(body)
	var cabin := _box(Vector3(1.65, 0.72, 1.8), Color("b9e8f4"), 0.15)
	cabin.position = Vector3(0.0, 1.48, -0.15)
	car.add_child(cabin)
	for x in [-1.12, 1.12]:
		for z in [-1.35, 1.35]:
			var wheel := _cylinder(0.48, 0.32, Color("171b20"))
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, 0.5, z)
			car.add_child(wheel)
	var spoiler := _box(Vector3(2.5, 0.16, 0.42), Color("f2f2ef"))
	spoiler.position = Vector3(0.0, 1.42, 1.72)
	car.add_child(spoiler)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 142.0, 178.0)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	camera.fov = 52.0
	add_child(camera)
	camera.current = true

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "RACE AGAINST TIME  •  TIME TRIAL WORLD"
	title.position = Vector2(24.0, 20.0)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("ffffff"))
	layer.add_child(title)
	var hint := Label.new()
	hint.text = "PROTOTYPE CIRCUIT  |  Import your car and environment models as they are ready"
	hint.position = Vector2(24.0, 52.0)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("e5eff5"))
	layer.add_child(hint)

func _box(size: Vector3, color: Color, metallic := 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = _material(color, metallic)
	return instance

func _cylinder(radius: float, height: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.material_override = _material(color)
	return instance
