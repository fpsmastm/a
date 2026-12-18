extends Node3D

class_name Main

@onready var ui: CanvasLayer = $UI

var player
var guards: Array = []
var cameras: Array = []
var buildings: Array = []
var weak_floors: Array = []

var game_state: String = "start"
var photos: Array = []
var explored: Dictionary = {}
var current_alert: float = 0.0

var city_size: int = 10
var block_size: float = 24.0

func _ready():
	generate_city()
	spawn_player()
	spawn_security()
	ui.set_main(get_node("/root/Main"))
	ui.show_start()

func setup_environment():
	pass

func generate_city():
	var random = RandomNumberGenerator.new()
	random.randomize()

	for x in range(city_size):
		for z in range(city_size):
			var bx = (x - city_size / 2) * block_size
			var bz = (z - city_size / 2) * block_size

			var abandoned = random.randf_range(0.0, 1.0) < 0.35
			var risk = random.randf_range(0.0, 1.0)
			var police_risk = random.randf_range(0.0, 1.0)

			var b_id = str(x) + "," + str(z)
			explored[b_id] = false

			var height = random.randf_range(12.0, 30.0)
			var b = MeshInstance3D.new()
			b.name = "Building_" + b_id
			b.mesh = BoxMesh.new()
			b.mesh.size = Vector3(16.0, height, 16.0)
			b.global_position = Vector3(bx, height / 2, bz)

			var mat = StandardMaterial3D.new()
			if abandoned:
				mat.albedo_color = Color(0.12, 0.11, 0.10)
				mat.emissive_color = Color(0.0, 0.0, 0.0)
			else:
				mat.albedo_color = Color(0.15, 0.14, 0.13)
				mat.emissive_color = Color(0.12, 0.09, 0.05)
			mat.roughness = 0.85
			b.material = mat
			add_child(b)

			buildings.append({
				"node": b,
				"id": b_id,
				"abandoned": abandoned,
				"risk": risk,
				"police_risk": police_risk,
				"pos": Vector3(bx, 0, bz),
				"height": height,
				"doors": []
			})

			if x % 2 == 0 and z % 2 == 0:
				var light = OmniLight3D.new()
				light.name = "Streetlight_" + b_id
				light.global_position = Vector3(bx, 6.0, bz)
				light.energy = 1.2
				light.range = 14.0
				light.color = Color(0.9, 0.75, 0.55)
				add_child(light)

			var sides = [Vector3(1,0,0), Vector3(-1,0,0), Vector3(0,0,1), Vector3(0,0,-1)]
			for s in sides:
				var door = MeshInstance3D.new()
				door.mesh = BoxMesh.new()
				door.mesh.size = Vector3(0.2, 2.4, 1.2)
				door.global_position = Vector3(bx + s.x * 8.2, 1.2, bz + s.z * 8.2)
				door.look_at(b.global_position)
				var dm = StandardMaterial3D.new()
				dm.albedo_color = Color(0.05, 0.05, 0.06)
				door.material = dm
				add_child(door)
				buildings[buildings.size() - 1]["doors"].append({"pos": door.global_position, "side": s})

			if abandoned:
				var weak = MeshInstance3D.new()
				weak.mesh = BoxMesh.new()
				weak.mesh.size = Vector3(3.0, 0.2, 3.0)
				weak.global_position = Vector3(bx, 0.1, bz)
				var wm = StandardMaterial3D.new()
				wm.albedo_color = Color(0.18, 0.12, 0.08)
				weak.material = wm
				weak.name = "WeakFloor"
				add_child(weak)
				weak_floors.append({"node": weak, "pos": weak.global_position})

func spawn_player():
	var p = CharacterBody3D.new()
	p.name = "Player"
	p.global_position = Vector3(0, 2, 0)
	p.set_script(load("res://player.gd"))

	var cam1 = Camera3D.new()
	cam1.name = "Camera1st"
	cam1.global_position = Vector3(0, 1.6, 0)
	cam1.rotation = Vector3(0, 0, 0)
	p.add_child(cam1)

	var cam3 = Camera3D.new()
	cam3.name = "Camera3rd"
	cam3.global_position = Vector3(0, 1.8, 5.0)
	cam3.rotation = Vector3(-0.35, 0, 0)
	p.add_child(cam3)

	var head = Node3D.new()
	head.name = "Head"
	head.global_position = Vector3(0, 1.55, 0)
	p.add_child(head)

	var light = SpotLight3D.new()
	light.name = "Flashlight"
	light.global_position = Vector3(0, 1.6, 0)
	light.energy = 2.0
	light.range = 16.0
	light.cone = 35.0
	light.enabled = false
	p.add_child(light)

	var body = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = CapsuleMesh.new()
	body.mesh.radius = 0.35
	body.mesh.height = 1.7
	body.global_position = Vector3(0, 0.85, 0)
	var bm = StandardMaterial3D.new()
	bm.albedo_color = Color(0.06, 0.06, 0.07)
	body.material = bm
	p.add_child(body)

	var hood = MeshInstance3D.new()
	hood.name = "Hood"
	hood.mesh = ConeMesh.new()
	hood.mesh.radius = 0.4
	hood.mesh.height = 0.5
	hood.global_position = Vector3(0, 1.55, 0)
	var hm = StandardMaterial3D.new()
	hm.albedo_color = Color(0.04, 0.04, 0.05)
	hood.material = hm
	p.add_child(hood)

	var face = MeshInstance3D.new()
	face.name = "FaceShadow"
	face.mesh = BoxMesh.new()
	face.mesh.size = Vector3(0.5, 0.25, 0.05)
	face.global_position = Vector3(0, 1.55, 0.31)
	var fm = StandardMaterial3D.new()
	fm.albedo_color = Color(0.01, 0.01, 0.015)
	face.material = fm
	p.add_child(face)

	add_child(p)
	player = p

func spawn_security():
	var random = RandomNumberGenerator.new()
	random.randomize()

	for b in buildings:
		if not b["abandoned"]:
			continue
			var guard_count = 1
			if b["risk"] > 0.6:
				guard_count = 2
			if b["police_risk"] > 0.7:
				guard_count += 1

			for i in range(guard_count):
				var g = CharacterBody3D.new()
				g.name = "Guard"
				g.global_position = Vector3(b["pos"].x + random.randf_range(-6, 6), 0.5, b["pos"].z + random.randf_range(-6, 6))
				g.set_script(load("res://guard.gd"))
				g.set_meta("building", b["id"])
				g.set_meta("home", g.global_position)
				add_child(g)
				guards.append(g)

			var cam = Node3D.new()
				cam.name = "SecCam"
				cam.global_position = Vector3(b["pos"].x + 7.5, 4.0, b["pos"].z)
				cam.look_at(b["pos"])
				cam.set_script(load("res://sec_cam.gd"))
				cam.set_meta("building", b["id"])
				add_child(cam)
				cameras.append(cam)

func set_alert(val: float):
	current_alert = clamp(val + current_alert, 0.0, 1.0)
	ui.set_alert(current_alert)

func caught_player():
	game_state = "caught"
	ui.show_caught()

func take_photo():
	if game_state != "play":
		return
	var forward = -player.global_transform.basis.z
	var entry = {
		"time": Time.get_unix_time_from_system(),
		"desc": "Urban exploration photo at night",
		"dir": forward
	}
	photos.append(entry)
	ui.add_photo(entry)

func toggle_phone():
	if game_state == "phone":
		ui.hide_phone()
		game_state = "play"
	else:
		ui.show_phone(buildings, player.global_position)
		game_state = "phone"

func toggle_camera_app():
	if game_state == "camera":
		ui.hide_camera_app()
		game_state = "play"
	else:
		ui.show_camera_app()
		game_state = "camera"

func pause_game():
	if game_state == "pause":
		game_state = "play"
		ui.hide_pause()
		return
	game_state = "pause"
	ui.show_pause()

func _input(event: InputEvent):
	if game_state != "play" and game_state != "phone" and game_state != "camera":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			player.set_view("first" if player.view_mode == "third" else "third")
		if event.keycode == KEY_ESCAPE:
			pause_game()
		if event.keycode == KEY_P:
			toggle_phone()
		if event.keycode == KEY_K:
			toggle_camera_app()
		if event.keycode == KEY_L:
			player.flashlight.enabled = not player.flashlight.enabled
		if event.keycode == KEY_SPACE:
			player.jump_pressed = true
		if event.keycode == KEY_C:
			player.crouch_pressed = true
	if event is InputEventKey and event.pressed == false:
		if event.keycode == KEY_SPACE:
			player.jump_pressed = false
		if event.keycode == KEY_C:
			player.crouch_pressed = false

func _process(delta: float):
	if game_state == "play":
		current_alert = lerp(current_alert, 0.0, delta * 0.5)
		ui.set_alert(current_alert)

		for w in weak_floors:
			if player.global_position.distance_to(w["pos"]) < 1.5:
				caught_player()
				return

		for g in guards:
			var g_script = g.get_script()
			if g_script and g_script.alerted and g.global_position.distance_to(player.global_position) < 2.0:
				caught_player()
				return