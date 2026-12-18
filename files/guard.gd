extends CharacterBody3D

class_name Guard

var patrol_points: Array = []
var current_point: int = 0
var state: String = "patrol"
var speed: float = 3.0
var chase_speed: float = 5.5
var alerted: bool = false
var alert_timer: float = 0.0
var lost_timer: float = 0.0
var search_pos: Vector3 = Vector3.ZERO
var vision_range: float = 13.0
var flashlight: SpotLight3D
var player = null
var main = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
    player = get_tree().get_first_node_in_group("player")
    main = get_parent()
    var c: Vector3 = get_meta("center", global_position)
    var r := 4.5
    patrol_points = [
        c + Vector3(-r, 0, -r),
        c + Vector3(r, 0, -r),
        c + Vector3(r, 0, r),
        c + Vector3(-r, 0, r)
    ]
    current_point = randi() % 4
    var light := SpotLight3D.new()
    light.name = "GuardLight"
    light.light_energy = 2.5
    light.spot_range = 14.0
    light.spot_angle = 35.0
    light.light_color = Color(1.0, 0.85, 0.6)
    add_child(light)
    light.position = Vector3(0, 1.4, 0)
    flashlight = light

func reset_guard():
    state = "patrol"
    alerted = false
    lost_timer = 0.0
    velocity = Vector3.ZERO
    position = get_meta("spawn", position)

func face(target: Vector3):
    var flat := Vector3(target.x, global_position.y, target.z)
    if flat.distance_to(global_position) > 0.1:
        look_at(flat, Vector3.UP)

func move_toward_pos(target: Vector3, spd: float, delta: float):
    var dir := target - global_position
    dir.y = 0.0
    dir = dir.normalized()
    var k: float = clamp(8.0 * delta, 0.0, 1.0)
    velocity.x = lerp(velocity.x, dir.x * spd, k)
    velocity.z = lerp(velocity.z, dir.z * spd, k)
    face(target)

func can_see_player() -> bool:
    var to_p: Vector3 = player.global_position - global_position
    var d := to_p.length()
    var rng := vision_range * (0.55 if player.crouching else 1.0)
    if d > rng:
        return false
    var fwd := -global_transform.basis.z
    var flat := Vector3(to_p.x, 0, to_p.z).normalized()
    if d > 3.0 and fwd.dot(flat) < 0.45:
        return false
    var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), player.global_position + Vector3(0, 1.2, 0))
    q.exclude = [get_rid(), player.get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta: float):
    if player == null or main == null:
        return
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0

    if not main.is_running():
        velocity.x = 0.0
        velocity.z = 0.0
        move_and_slide()
        return

    var dist := global_position.distance_to(player.global_position)
    flashlight.visible = dist < 50.0
    if dist > 90.0:
        velocity.x = 0.0
        velocity.z = 0.0
        return

    var sees := can_see_player()
    if sees:
        main.set_alert(0.5 * delta)
        if state != "chase":
            alert_at(player.global_position)

    if state == "patrol":
        alerted = false
        var target: Vector3 = patrol_points[current_point]
        if global_position.distance_to(target) < 1.2:
            current_point = (current_point + 1) % patrol_points.size()
        move_toward_pos(target, speed, delta)

    elif state == "chase":
        alerted = true
        if sees:
            lost_timer = 0.0
            search_pos = player.global_position
        else:
            lost_timer += delta
            if lost_timer > 3.0:
                state = "search"
                alert_timer = 3.0
                alerted = false
        move_toward_pos(search_pos, chase_speed, delta)

    elif state == "search":
        alerted = false
        alert_timer -= delta
        velocity.x = 0.0
        velocity.z = 0.0
        face(search_pos)
        if alert_timer <= 0.0:
            state = "return"

    elif state == "return":
        alerted = false
        var home: Vector3 = patrol_points[current_point]
        if global_position.distance_to(home) < 1.5:
            state = "patrol"
        else:
            move_toward_pos(home, speed, delta)

    move_and_slide()

func alert_at(pos: Vector3):
    state = "chase"
    search_pos = pos
    lost_timer = 0.0
    alerted = true
