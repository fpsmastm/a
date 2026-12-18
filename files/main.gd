extends Node3D

class_name Main

@onready var ui = $UI

var player
var guards: Array = []
var cameras: Array = []
var buildings: Array = []
var weak_floors: Array = []

var game_state: String = "start"
var photos: Array = []
var explored: Dictionary = {}
var current_alert: float = 0.0
var capture_grace: float = 0.0

var city_size: int = 10
var block_size: float = 24.0
var spawn_point: Vector3 = Vector3(12, 0.2, 12)

func _ready():
    generate_city()
    spawn_player()
    spawn_security()
    ui.set_main(self)
    ui.show_start()

func is_running() -> bool:
    return game_state == "play" or game_state == "phone" or game_state == "camera"

# ---------- world building ----------

func make_mat(color: Color, glow: Color = Color(0, 0, 0)) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    if glow != Color(0, 0, 0):
        m.emission_enabled = true
        m.emission = glow
    return m

func add_box(size: Vector3, pos: Vector3, mat: Material, collide: bool = true) -> Node3D:
    var holder: Node3D
    if collide:
        holder = StaticBody3D.new()
    else:
        holder = Node3D.new()
    add_child(holder)
    holder.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = mat
    holder.add_child(mesh)
    if collide:
        var shape := CollisionShape3D.new()
        var bs := BoxShape3D.new()
        bs.size = size
        shape.shape = bs
        holder.add_child(shape)
    return holder

func build_abandoned(bx: float, bz: float, height: float, mat: Material):
    var t := 0.6
    # back wall, side walls, roof
    add_box(Vector3(16, height, t), Vector3(bx, height / 2, bz - 8 + t / 2), mat)
    add_box(Vector3(t, height, 16 - 2 * t), Vector3(bx - 8 + t / 2, height / 2, bz), mat)
    add_box(Vector3(t, height, 16 - 2 * t), Vector3(bx + 8 - t / 2, height / 2, bz), mat)
    add_box(Vector3(16, t, 16), Vector3(bx, height + t / 2, bz), mat)
    # front wall (+Z) with a 3 wide doorway
    add_box(Vector3(6.5, height, t), Vector3(bx - 4.75, height / 2, bz + 8 - t / 2), mat)
    add_box(Vector3(6.5, height, t), Vector3(bx + 4.75, height / 2, bz + 8 - t / 2), mat)
    add_box(Vector3(3, height - 3.2, t), Vector3(bx, 3.2 + (height - 3.2) / 2, bz + 8 - t / 2), mat)

func generate_city():
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    var half: float = city_size / 2.0
    var lamp_mat := make_mat(Color(0.1, 0.1, 0.1), Color(1.0, 0.8, 0.5))
    var pole_mat := make_mat(Color(0.08, 0.08, 0.09))

    for x in range(city_size):
        for z in range(city_size):
            var bx: float = (x - half) * block_size
            var bz: float = (z - half) * block_size

            var abandoned := rng.randf() < 0.35
            var risk := rng.randf()
            var police_risk := rng.randf()
            var b_id := str(x) + "," + str(z)
            explored[b_id] = false

            var height := rng.randf_range(12.0, 30.0)
            var mat: StandardMaterial3D
            if abandoned:
                mat = make_mat(Color(0.2, 0.18, 0.17))
            else:
                mat = make_mat(Color(0.24, 0.22, 0.21), Color(0.12, 0.09, 0.05))

            var doors: Array = []
            if abandoned:
                build_abandoned(bx, bz, height, mat)
                # rotten floor patch in the middle of the building
                var wm := make_mat(Color(0.35, 0.22, 0.12))
                var weak := add_box(Vector3(3, 0.1, 3), Vector3(bx, 0.05, bz), wm, false)
                weak.name = "WeakFloor"
                weak_floors.append({"node": weak, "pos": Vector3(bx, 0, bz)})
            else:
                add_box(Vector3(16, height, 16), Vector3(bx, height / 2, bz), mat)
                var dmat := make_mat(Color(0.05, 0.05, 0.06))
                var sides := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
                for s in sides:
                    var dsize := Vector3(0.3, 2.4, 1.4) if s.x != 0 else Vector3(1.4, 2.4, 0.3)
                    var dpos := Vector3(bx + s.x * 8.05, 1.2, bz + s.z * 8.05)
                    add_box(dsize, dpos, dmat, false)
                    doors.append({"pos": dpos, "side": s})

            buildings.append({
                "id": b_id,
                "abandoned": abandoned,
                "risk": risk,
                "police_risk": police_risk,
                "pos": Vector3(bx, 0, bz),
                "height": height,
                "doors": doors
            })

            if x % 2 == 0 and z % 2 == 0:
                var lx := bx + 12.0
                var lz := bz + 12.0
                add_box(Vector3(0.2, 5.0, 0.2), Vector3(lx, 2.5, lz), pole_mat, false)
                add_box(Vector3(0.5, 0.3, 0.5), Vector3(lx, 5.1, lz), lamp_mat, false)
                var light := OmniLight3D.new()
                light.name = "Streetlight_" + b_id
                light.light_energy = 2.0
                light.omni_range = 20.0
                light.light_color = Color(0.95, 0.78, 0.55)
                add_child(light)
                light.position = Vector3(lx, 5.0, lz)

func spawn_player():
    var p = load("res://player.gd").new()
    p.name = "Player"
    p.add_to_group("player")

    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.4
    cap.height = 1.8
    col.shape = cap
    col.position = Vector3(0, 0.9, 0)
    p.add_child(col)

    var visual := Node3D.new()
    visual.name = "Visual"
    p.add_child(visual)

    var body := MeshInstance3D.new()
    var cm := CapsuleMesh.new()
    cm.radius = 0.35
    cm.height = 1.7
    body.mesh = cm
    body.material_override = make_mat(Color(0.1, 0.1, 0.12))
    visual.add_child(body)
    body.position = Vector3(0, 0.85, 0)

    var hood := MeshInstance3D.new()
    var hm := CylinderMesh.new()
    hm.top_radius = 0.0
    hm.bottom_radius = 0.4
    hm.height = 0.5
    hood.mesh = hm
    hood.material_override = make_mat(Color(0.07, 0.07, 0.08))
    visual.add_child(hood)
    hood.position = Vector3(0, 1.8, 0)

    var face := MeshInstance3D.new()
    var fb := BoxMesh.new()
    fb.size = Vector3(0.45, 0.22, 0.05)
    face.mesh = fb
    face.material_override = make_mat(Color(0.01, 0.01, 0.015))
    visual.add_child(face)
    face.position = Vector3(0, 1.55, -0.33)

    var head := Node3D.new()
    head.name = "Head"
    p.add_child(head)
    head.position = Vector3(0, 1.55, 0)

    var cam1 := Camera3D.new()
    cam1.name = "Camera1st"
    cam1.far = 250.0
    head.add_child(cam1)

    var cam3 := Camera3D.new()
    cam3.name = "Camera3rd"
    cam3.far = 250.0
    head.add_child(cam3)
    cam3.position = Vector3(0, 0.5, 3.8)

    var light := SpotLight3D.new()
    light.name = "Flashlight"
    light.light_energy = 4.0
    light.spot_range = 28.0
    light.spot_angle = 38.0
    light.light_color = Color(1.0, 0.95, 0.85)
    head.add_child(light)

    add_child(p)
    p.position = spawn_point
    player = p

func spawn_security():
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    for b in buildings:
        if not b["abandoned"]:
            continue
        var guard_count := 1
        if b["risk"] > 0.7:
            guard_count = 2

        for i in range(guard_count):
            var g := CharacterBody3D.new()
            g.set_script(load("res://guard.gd"))
            g.name = "Guard"
            var spawn: Vector3 = b["pos"] + Vector3(rng.randf_range(-4, 4), 0.2, rng.randf_range(-4, 4))
            if Vector2(spawn.x - b["pos"].x, spawn.z - b["pos"].z).length() < 2.5:
                spawn.x += 3.5
            g.set_meta("center", b["pos"])
            g.set_meta("spawn", spawn)
            g.set_meta("building", b["id"])

            var col := CollisionShape3D.new()
            var cap := CapsuleShape3D.new()
            cap.radius = 0.4
            cap.height = 1.8
            col.shape = cap
            col.position = Vector3(0, 0.9, 0)
            g.add_child(col)

            var body := MeshInstance3D.new()
            var cm := CapsuleMesh.new()
            cm.radius = 0.38
            cm.height = 1.8
            body.mesh = cm
            body.material_override = make_mat(Color(0.12, 0.2, 0.35), Color(0.02, 0.04, 0.08))
            g.add_child(body)
            body.position = Vector3(0, 0.9, 0)

            add_child(g)
            g.position = spawn
            guards.append(g)

        var cam := Node3D.new()
        cam.set_script(load("res://sec_cam.gd"))
        cam.name = "SecCam"
        cam.set_meta("building", b["id"])
        var cm2 := MeshInstance3D.new()
        var cb := BoxMesh.new()
        cb.size = Vector3(0.5, 0.3, 0.7)
        cm2.mesh = cb
        cm2.material_override = make_mat(Color(0.1, 0.1, 0.1), Color(0.9, 0.05, 0.05))
        cam.add_child(cm2)
        add_child(cam)
        cam.position = Vector3(b["pos"].x + 8.4, 4.0, b["pos"].z)
        cam.rotation.y = -PI / 2.0   # faces outward (+X)
        cameras.append(cam)

# ---------- game flow ----------

func capture_mouse():
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    capture_grace = 0.6

func release_mouse():
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func start_game():
    game_state = "play"
    player.active = true
    ui.show_hud(true)
    capture_mouse()

func reset_game():
    current_alert = 0.0
    player.position = spawn_point
    player.velocity = Vector3.ZERO
    for g in guards:
        g.reset_guard()
    ui.hide_all()
    start_game()

func set_alert(val: float):
    current_alert = clamp(val + current_alert, 0.0, 1.0)
    ui.set_alert(current_alert)

func caught_player():
    game_state = "caught"
    player.active = false
    release_mouse()
    ui.show_caught()

func take_photo():
    if not is_running():
        return
    var forward: Vector3 = -player.global_transform.basis.z
    var entry := {
        "time": Time.get_unix_time_from_system(),
        "desc": "Urban exploration photo at night",
        "dir": forward
    }
    photos.append(entry)
    ui.add_photo(entry, photos.size())

func toggle_phone():
    if game_state == "phone":
        ui.hide_phone()
        game_state = "play"
    elif is_running():
        ui.show_phone()
        game_state = "phone"

func toggle_camera_app():
    if game_state == "camera":
        ui.hide_camera_app()
        game_state = "play"
    elif is_running():
        ui.show_camera_app(photos.size())
        game_state = "camera"

func pause_game():
    if game_state == "pause":
        game_state = "play"
        player.active = true
        ui.hide_pause()
        capture_mouse()
        return
    if not is_running():
        return
    game_state = "pause"
    player.active = false
    release_mouse()
    ui.show_pause()

func _input(event: InputEvent):
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if game_state == "camera":
            take_photo()
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE and (is_running() or game_state == "pause"):
            pause_game()
            return
        if not is_running():
            return
        if event.keycode == KEY_F:
            player.set_view("first" if player.view_mode == "third" else "third")
        elif event.keycode == KEY_P:
            toggle_phone()
        elif event.keycode == KEY_K:
            toggle_camera_app()
        elif event.keycode == KEY_L:
            player.flashlight.visible = not player.flashlight.visible

func _process(delta: float):
    if capture_grace > 0.0:
        capture_grace -= delta
    if not is_running():
        return

    # browsers release the mouse when Esc is pressed: treat that as pause
    if capture_grace <= 0.0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        pause_game()
        return

    current_alert = lerp(current_alert, 0.0, clamp(delta * 0.5, 0.0, 1.0))
    ui.set_alert(current_alert)

    var total := 0
    var done := 0
    for b in buildings:
        if not b["abandoned"]:
            continue
        total += 1
        var pp: Vector3 = player.global_position
        if not explored[b["id"]] and abs(pp.x - b["pos"].x) < 7.0 and abs(pp.z - b["pos"].z) < 7.0 and pp.y < 3.0:
            explored[b["id"]] = true
        if explored[b["id"]]:
            done += 1
    ui.set_hud(photos.size(), done, total)
    if game_state == "phone":
        ui.update_phone(buildings, player.global_position, explored)

    for w in weak_floors:
        var d := Vector2(player.global_position.x - w["pos"].x, player.global_position.z - w["pos"].z).length()
        if d < 1.5 and player.global_position.y < 0.8:
            caught_player()
            return

    for g in guards:
        if g.alerted and g.global_position.distance_to(player.global_position) < 1.8:
            caught_player()
            return
