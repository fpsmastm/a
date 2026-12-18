extends Node3D

class_name SecCam

var rotation_speed: float = 0.8
var angle: float = 0.0
var range: float = 14.0
var cone_angle: float = 45.0
var detect_timer: float = 0.0
var building_id: String = ""

func _ready():
	building_id = get_meta("building", "")

func _process(delta: float):
	angle += rotation_speed * delta
	if angle > PI * 2:
		angle -= PI * 2
	rotation = Vector3(0, angle, 0)

	var player = get_node("/root/Main/Player")
	if not player:
		return

	var to_player = player.global_position - global_position
	var dist = to_player.length()
	if dist < range:
		var forward = -global_transform.basis.z
		var dot = forward.dot(to_player.normalized())
		var cos_limit = cos(deg_to_rad(cone_angle / 2))
		if dot > cos_limit:
			var space_state = get_world_3d().direct_space_state
			var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), player.global_position + Vector3(0, 1.0, 0))
			var result = space_state.intersect_ray(query)
			if not result.has("collider"):
				detect_timer += delta
				if detect_timer > 1.0:
					var main = get_node("/root/Main")
					main.set_alert(0.3)
					main.game_state = "play"
					for g in main.guards:
						var gs = g.get_script()
						if gs:
							gs.alert_at(player.global_position)
					detect_timer = 0.0
		else:
			detect_timer = lerp(detect_timer, 0.0, delta)
	else:
		detect_timer = lerp(detect_timer, 0.0, delta)