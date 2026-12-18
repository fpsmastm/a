extends CharacterBody3D

class_name Player

var camera_1st: Camera3D
var camera_3rd: Camera3D
var flashlight: SpotLight3D
var head: Node3D

var view_mode: String = "third"
var base_speed: float = 5.0
var run_speed: float = 8.5
var jump_velocity: float = 7.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var acceleration: float = 14.0
var friction: float = 11.0

var velocity: Vector3 = Vector3.ZERO
var input_dir: Vector2 = Vector2.ZERO
var sprinting: bool = false
var crouching: bool = false
var jump_pressed: bool = false
var crouch_pressed: bool = false
var parkour_cooldown: float = 0.0

var floor_normal: Vector3 = Vector3.UP

func _ready():
	camera_1st = $Camera1st
	camera_3rd = $Camera3rd
	flashlight = $Flashlight
	head = $Head
	set_view("third")

func set_view(mode: String):
	view_mode = mode
	camera_1st.enabled = (mode == "first")
	camera_3rd.enabled = (mode == "third")
	camera_1st.current = (mode == "first")
	camera_3rd.current = (mode == "third")

func _input(event: InputEvent):
	if event is InputEventMouseMotion:
		var rot_y = deg_to_rad(-event.relative.x * 0.15)
		var rot_x = deg_to_rad(-event.relative.y * 0.15)
		rotate_y(rot_y)
		camera_1st.rotate_x(rot_x)
		camera_3rd.rotate_x(rot_x)
		camera_3rd.rotate_y(rot_y)
		camera_1st.rotation.x = clamp(camera_1st.rotation.x, deg_to_rad(-80), deg_to_rad(80))
		camera_3rd.rotation.x = clamp(camera_3rd.rotation.x, deg_to_rad(-80), deg_to_rad(80))

func _physics_process(delta: float):
	var target_velocity = velocity

	if not is_on_floor():
		target_velocity.y -= gravity * delta

	if parkour_cooldown > 0:
		parkour_cooldown -= delta

	var move_dir = Vector3(input_dir.x, 0, input_dir.y).normalized()
	var target_speed = base_speed
	if sprinting:
		target_speed = run_speed
	if crouching:
		target_speed = base_speed * 0.45

	if parkour_cooldown <= 0:
		var target_vel = move_dir * target_speed
		velocity.x = lerp(velocity.x, target_vel.x, acceleration * delta)
		velocity.z = lerp(velocity.z, target_vel.z, acceleration * delta)

	velocity.y = target_velocity.y
	move_and_slide()

	input_dir = input_dir.lerp(Vector2.ZERO, friction * delta)

	if view_mode == "third":
		var offset = -camera_3rd.global_basis.z * 5.5 + Vector3(0, 1.8, 0)
		var target_pos = global_position + offset
		camera_3rd.global_position = camera_3rd.global_position.lerp(target_pos, 10.0 * delta)
		camera_3rd.look_at(global_position + Vector3(0, 1.2, 0))

	if parkour_cooldown <= 0 and is_on_floor():
		var from_pos = global_position + Vector3(0, 0.6, 0)
		var to_pos = global_position + Vector3(0, 0.6, 0) + move_dir * 1.6
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(from_pos, to_pos)
		var result = space_state.intersect_ray(query)
		if result.has("collider"):
			var hit_up = result["normal"]
			if hit_up.y < 0.7 and input_dir.length() > 0.5:
				do_vault()

func do_vault():
	parkour_cooldown = 0.5
	velocity.y = 4.0
	velocity = velocity + -global_transform.basis.z * 3.0

func set_input(vec: Vector2):
	input_dir = vec

func look_touch(dx: float, dy: float):
	var rot_y = deg_to_rad(-dx * 0.15)
	var rot_x = deg_to_rad(-dy * 0.15)
	rotate_y(rot_y)
	camera_1st.rotate_x(rot_x)
	camera_3rd.rotate_x(rot_x)
	camera_3rd.rotate_y(rot_y)
	camera_1st.rotation.x = clamp(camera_1st.rotation.x, deg_to_rad(-80), deg_to_rad(80))
	camera_3rd.rotation.x = clamp(camera_3rd.rotation.x, deg_to_rad(-80), deg_to_rad(80))