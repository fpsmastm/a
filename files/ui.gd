extends CanvasLayer

class_name UI

var main_node

var start_panel
var pause_panel
var caught_panel
var phone_panel
var camera_panel
var alert_meter

func set_main(m):
	main_node = m

func _ready():
	build_ui()
	hide_all()

func build_ui():
	var viewport_size = get_viewport_rect().size

	# Start panel
	start_panel = Control.new()
	start_panel.custom_minimum_size = Vector2(300, 400)
	start_panel.position = Vector2(viewport_size.x / 2 - 150, 100)
	start_panel.hide()
	add_child(start_panel)

	var title = make_label("Concrete Echoes", 48)
	start_panel.add_child(title)
	var sub = make_label("Night urbex. F switches views. Explore abandoned buildings. Avoid security.", 16)
	start_panel.add_child(sub)
	var start_btn = make_button("Start Night", 24)
	start_btn.connect("pressed", Callable(main_node, "_start_game"))
	start_panel.add_child(start_btn)

	# Pause panel
	pause_panel = Control.new()
	pause_panel.custom_minimum_size = Vector2(320, 300)
	pause_panel.position = Vector2(viewport_size.x / 2 - 160, 100)
	pause_panel.hide()
	add_child(pause_panel)
	var resume_btn = make_button("Resume", 24)
	resume_btn.connect("pressed", Callable(main_node, "pause_game"))
	pause_panel.add_child(resume_btn)

	# Caught panel
	caught_panel = Control.new()
	caught_panel.custom_minimum_size = Vector2(320, 300)
	caught_panel.position = Vector2(viewport_size.x / 2 - 160, 100)
	caught_panel.hide()
	add_child(caught_panel)
	var try_btn = make_button("Try Again", 24)
	try_btn.connect("pressed", Callable(main_node, "_try_again"))
	caught_panel.add_child(try_btn)

	# Phone panel
	phone_panel = Control.new()
	phone_panel.custom_minimum_size = Vector2(200, 300)
	phone_panel.position = Vector2(viewport_size.x - 240, 80)
	phone_panel.hide()
	add_child(phone_panel)

	# Camera panel
	camera_panel = Control.new()
	camera_panel.custom_minimum_size = Vector2(200, 300)
	camera_panel.position = Vector2(viewport_size.x - 240, 80)
	camera_panel.hide()
	add_child(camera_panel)

	# Alert meter
	alert_meter = ColorRect.new()
	alert_meter.custom_color = Color(0.8, 0.15, 0.15)
	alert_meter.size = Vector2(200, 12)
	alert_meter.position = Vector2(20, 20)
	alert_meter.visible = false
	add_child(alert_meter)

func make_label(text: String, size: float):
	var l = Label.new()
	l.text = text
	l.custom_font_size = size
	l.horizontal_alignment = 1
	return l

func make_button(text: String, size: float):
	var b = Button.new()
	b.text = text
	b.custom_font_size = size
	b.custom_minimum_size = Vector2(200, 44)
	return b

func hide_all():
	start_panel.hide()
	pause_panel.hide()
	caught_panel.hide()
	phone_panel.hide()
	camera_panel.hide()
	alert_meter.visible = false

func show_start():
	hide_all()
	start_panel.show()

func _start_game():
	start_panel.hide()
	main_node.game_state = "play"

func show_pause():
	hide_all()
	pause_panel.show()

func hide_pause():
	pause_panel.hide()

func show_caught():
	hide_all()
	caught_panel.show()

func _try_again():
	caught_panel.hide()
	main_node.game_state = "play"
	var p = get_node("/root/Main/Player")
	if p:
		p.global_position = Vector3(0, 2, 0)

func set_alert(val: float):
	alert_meter.visible = val > 0.02
	if alert_meter.visible:
		alert_meter.size = Vector2(200 * clamp(val, 0, 1), 12)

func show_phone(buildings: Array, player_pos):
	hide_all()
	phone_panel.show()

func hide_phone():
	phone_panel.hide()

func show_camera_app():
	hide_all()
	camera_panel.show()

func hide_camera_app():
	camera_panel.hide()

func add_photo(entry: Dictionary):
	pass