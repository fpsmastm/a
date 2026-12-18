extends Node3D

class_name SecCam

var sweep_speed: float = 0.8
var sweep_angle: float = 1.1
var base_yaw: float = 0.0
var t: float = 0.0
var detect_range: float = 14.0
var cone_angle: float = 45.0
var detect_timer: float = 0.0
var building_id: String = ""
var main = null
var player = null

func _ready():
    building_id = get_meta("building", "")
    base_yaw = rotation.y
    main = get_parent()
    player = get_tree().get_first_node_in_group("player")

func _process(delta: float):
    if main == null or player == null or not main.is_running():
        return
    t += delta
    rotation.y = base_yaw + sin(t * sweep_speed) * sweep_angle

    var to_player: Vector3 = player.global_position - global_position
    var dist := to_player.length()
    if dist < detect_range:
        var forward := -global_transform.basis.z
        var dot := forward.dot(to_player.normalized())
        if dot > cos(deg_to_rad(cone_angle / 2.0)):
            var q := PhysicsRayQueryParameters3D.create(global_position, player.global_position + Vector3(0, 1.0, 0))
            q.exclude = [player.get_rid()]
            var result := get_world_3d().direct_space_state.intersect_ray(q)
            if result.is_empty():
                detect_timer += delta
                if detect_timer > 1.0:
                    main.set_alert(0.3)
                    for g in main.guards:
                        if g.get_meta("building", "") == building_id:
                            g.alert_at(player.global_position)
                    detect_timer = 0.0
                return
    detect_timer = lerp(detect_timer, 0.0, clamp(delta, 0.0, 1.0))
