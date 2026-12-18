extends CharacterBody3D

class_name Guard

var patrol_points: Array = []
var current_point: int = 0
var state: String = "patrol"
var speed: float = 3.5
var chase_speed: float = 6.0
var velocity: Vector3 = Vector3.ZERO
var alerted: bool = false
var alert_timer: float = 0.0
var search_pos: Vector3 = Vector3.ZERO
var flashlight: SpotLight3D

func _ready():
	var home = get_meta("home", global_position)
	patrol_points = [
		home,
		home + Vector3(5, 0, 0),
		home + Vector3(5, 0, 5),
		home + Vector3(0, 0, 5),
		home
	]
	var light = SpotLight3D.new()
	light.name = "GuardLight"
	light.global_position = Vector3(0, 1.2, 0)
	light.energy = 1.8
	light.range = 12.0
	light.cone = 50.0
	add_child(light)
	flashlight = light

func _physics_process(delta: float):
	var target = Vector3.ZERO

	if state == "patrol":
		target = patrol_points[current_point]
		if global_position.distance_to(target) < 1.0:
			current_point = (current_point + 1) % patrol_points.size()
		velocity.x = lerp(velocity.x, 0, 6.0 * delta)
		velocity.z = lerp(velocity.z, 0, 6.0 * delta)
		var dir = (target - global_position).normalized()
		velocity.x = lerp(velocity.x, dir.x * speed, 6.0 * delta)
		velocity.z = lerp(velocity.z, dir.z * speed, 6.0 * delta)
		look_at(target)
		alerted = false

	elif state == "chase":
		var player = get_node("/root/Main/Player")
		if player:
			target = player.global_position
			search_pos = target
			velocity = (target - global_position).normalized() * chase_speed
			look_at(target)
			alerted = true

	elif state == "search":
		alert_timer -= delta
		if alert_timer <= 0:
			state = "return"
		else:
			velocity = Vector3.ZERO
			look_at(search_pos)
			alerted = true

	elif state == "return":
		var home = get_meta("home", global_position)
		if global_position.distance_to(home) < 1.0:
			state = "patrol"
			alerted = false
		else:
			velocity = (home - global_position).normalized() * speed
			look_at(home)

	move_and_slide()

func alert_at(pos: Vector3):
	state = "chase"
	search_pos = pos
	alert_timer = 3.0