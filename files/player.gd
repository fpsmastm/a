extends CharacterBody3D

class_name Player

var camera_1st: Camera3D
var camera_3rd: Camera3D
var flashlight: SpotLight3D
var head: Node3D
var visual: Node3D

var view_mode: String = "third"
var base_speed: float = 5.0
var run_speed: float = 8.5
var jump_velocity: float = 7.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var acceleration: float = 14.0

var input_dir: Vector2 = Vector2.ZERO   # extra input (touch controls)
var sprinting: bool = false
var crouching: bool = false
var jump_pressed: bool = false
var crouch_pressed: bool = false
var active: bool = false
var pitch: float = 0.0

func _ready():
    head = $Head
    camera_1st = $Head/Camera1st
    camera_3rd = $Head/Camera3rd
    flashlight = $Head/Flashlight
    visual = $Visual
    set_view("third")

func set_view(mode: String):
    view_mode = mode
    camera_1st.current = (mode == "first")
    camera_3rd.current = (mode == "third")
    visual.visible = (mode == "third")

func _input(event: InputEvent):
    if not active:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        look_touch(event.relative.x, event.relative.y)

func look_touch(dx: float, dy: float):
    rotate_y(-dx * 0.0025)
    pitch = clamp(pitch - dy * 0.0025, deg_to_rad(-75), deg_to_rad(75))
    head.rotation.x = pitch

func set_input(vec: Vector2):
    input_dir = vec

func _physics_process(delta: float):
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif velocity.y < 0.0:
        velocity.y = 0.0

    var d := Vector2.ZERO
    if active:
        if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
            d.y -= 1.0
        if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
            d.y += 1.0
        if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
            d.x -= 1.0
        if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
            d.x += 1.0
        d += input_dir
        d = d.limit_length(1.0)
        sprinting = Input.is_physical_key_pressed(KEY_SHIFT)
        crouching = Input.is_physical_key_pressed(KEY_C) or Input.is_physical_key_pressed(KEY_CTRL) or crouch_pressed
        if (Input.is_physical_key_pressed(KEY_SPACE) or jump_pressed) and is_on_floor():
            velocity.y = jump_velocity

    var move_dir := transform.basis * Vector3(d.x, 0.0, d.y)
    var target_speed := base_speed
    if sprinting and not crouching:
        target_speed = run_speed
    if crouching:
        target_speed = base_speed * 0.45

    velocity.x = lerp(velocity.x, move_dir.x * target_speed, clamp(acceleration * delta, 0.0, 1.0))
    velocity.z = lerp(velocity.z, move_dir.z * target_speed, clamp(acceleration * delta, 0.0, 1.0))
    move_and_slide()

    var head_y := 0.9 if crouching else 1.55
    head.position.y = lerp(head.position.y, head_y, clamp(10.0 * delta, 0.0, 1.0))

    # keep the third-person camera from poking through walls
    if view_mode == "third":
        var from_pos := head.global_position
        var to_pos := head.global_transform * Vector3(0, 0.5, 3.8)
        var q := PhysicsRayQueryParameters3D.create(from_pos, to_pos)
        q.exclude = [get_rid()]
        var hit := get_world_3d().direct_space_state.intersect_ray(q)
        if hit.is_empty():
            camera_3rd.position = Vector3(0, 0.5, 3.8)
        else:
            var p: Vector3 = hit["position"] + hit["normal"] * 0.25
            camera_3rd.global_position = p
