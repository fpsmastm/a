extends CanvasLayer

class_name UI

var main_node = null

var start_panel: Control
var pause_panel: Control
var caught_panel: Control
var phone_panel: Control
var camera_panel: Control
var phone_label: Label
var camera_label: Label
var hud: Control
var hud_label: Label
var alert_box: Control
var alert_fill: ColorRect
var flash_rect: ColorRect

func set_main(m):
    main_node = m

func _ready():
    layer = 10
    build_ui()
    hide_all()

# ---------- building blocks ----------

func make_label(text: String, size: int, width: float = 0.0) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if width > 0.0:
        l.custom_minimum_size = Vector2(width, 0)
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return l

func make_button(text: String, size: int) -> Button:
    var b := Button.new()
    b.text = text
    b.add_theme_font_size_override("font_size", size)
    b.custom_minimum_size = Vector2(240, 54)
    return b

func make_menu(title_text: String, sub_text: String, button_text: String, callback: Callable) -> Control:
    var root := Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_STOP

    var bg := ColorRect.new()
    bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    var sm := ShaderMaterial.new()
    sm.shader = load("res://backdrop.gdshader")
    bg.material = sm
    root.add_child(bg)

    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.add_child(center)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 22)
    center.add_child(box)

    box.add_child(make_label(title_text, 56, 700.0))
    if sub_text != "":
        box.add_child(make_label(sub_text, 18, 700.0))
    var btn := make_button(button_text, 24)
    btn.pressed.connect(callback)
    var row := CenterContainer.new()
    row.add_child(btn)
    box.add_child(row)

    add_child(root)
    return root

func make_side_panel(top: float, label_out: Array) -> Control:
    var pc := PanelContainer.new()
    pc.anchor_left = 1.0
    pc.anchor_right = 1.0
    pc.offset_left = -300.0
    pc.offset_right = -20.0
    pc.offset_top = top
    pc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var l := Label.new()
    l.add_theme_font_size_override("font_size", 18)
    l.custom_minimum_size = Vector2(260, 0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    pc.add_child(l)
    label_out.append(l)
    add_child(pc)
    return pc

func build_ui():
    # HUD (top left)
    hud = Control.new()
    hud.set_anchors_preset(Control.PRESET_FULL_RECT)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(hud)

    hud_label = Label.new()
    hud_label.position = Vector2(20, 14)
    hud_label.add_theme_font_size_override("font_size", 16)
    hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    hud_label.add_theme_constant_override("outline_size", 6)
    hud.add_child(hud_label)

    alert_box = Control.new()
    alert_box.position = Vector2(20, 70)
    alert_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(alert_box)
    var bar_bg := ColorRect.new()
    bar_bg.color = Color(0, 0, 0, 0.6)
    bar_bg.size = Vector2(204, 16)
    alert_box.add_child(bar_bg)
    alert_fill = ColorRect.new()
    alert_fill.color = Color(0.85, 0.15, 0.15)
    alert_fill.position = Vector2(2, 2)
    alert_fill.size = Vector2(0, 12)
    alert_box.add_child(alert_fill)
    var al := Label.new()
    al.text = "ALERT"
    al.position = Vector2(212, -4)
    al.add_theme_font_size_override("font_size", 14)
    alert_box.add_child(al)
    alert_box.visible = false

    # menus
    start_panel = make_menu("Concrete Echoes",
        "Night urbex. Explore the abandoned buildings (open doorways) and avoid security.\n\nWASD move  |  Shift run  |  C crouch  |  Space jump  |  Mouse look\nF switch view  |  L flashlight  |  P phone  |  K camera app (click = photo)  |  Esc pause\n\nWatch your step: rotten floors inside will give way.",
        "Start Night", _on_start)
    pause_panel = make_menu("Paused", "", "Resume", _on_resume)
    caught_panel = make_menu("Caught!", "You were spotted. Try to stay out of sight.", "Try Again", _on_try_again)

    # side panels
    var out: Array = []
    phone_panel = make_side_panel(90.0, out)
    phone_label = out[0]
    out = []
    camera_panel = make_side_panel(90.0, out)
    camera_label = out[0]

    # photo flash
    flash_rect = ColorRect.new()
    flash_rect.color = Color(1, 1, 1, 1)
    flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    flash_rect.modulate.a = 0.0
    add_child(flash_rect)

# ---------- button handlers ----------

func _on_start():
    start_panel.hide()
    main_node.start_game()

func _on_resume():
    main_node.pause_game()

func _on_try_again():
    main_node.reset_game()

# ---------- show / hide ----------

func hide_all():
    start_panel.hide()
    pause_panel.hide()
    caught_panel.hide()
    phone_panel.hide()
    camera_panel.hide()
    alert_box.visible = false
    hud.visible = false

func show_hud(v: bool):
    hud.visible = v

func show_start():
    hide_all()
    start_panel.show()

func show_pause():
    pause_panel.show()

func hide_pause():
    pause_panel.hide()

func show_caught():
    caught_panel.show()
    alert_box.visible = false

func show_phone():
    camera_panel.hide()
    phone_panel.show()

func hide_phone():
    phone_panel.hide()

func show_camera_app(count: int):
    phone_panel.hide()
    camera_label.text = "Camera app\nClick to take a photo\nPhotos: %d\n(K to close)" % count
    camera_panel.show()

func hide_camera_app():
    camera_panel.hide()

# ---------- live updates ----------

func set_alert(val: float):
    alert_box.visible = val > 0.02 and hud.visible
    alert_fill.size = Vector2(200.0 * clamp(val, 0.0, 1.0), 12)

func set_hud(photo_count: int, explored_count: int, total: int):
    hud_label.text = "Photos: %d     Explored: %d / %d\nWASD move  Shift run  C crouch  F view  L light  P phone  K camera  Esc pause" % [photo_count, explored_count, total]

func compass(dx: float, dz: float) -> String:
    var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    var ang := atan2(dx, -dz)   # 0 = north (-Z)
    var idx := int(round(ang / (PI / 4.0))) % 8
    if idx < 0:
        idx += 8
    return names[idx]

func update_phone(buildings: Array, pos: Vector3, explored: Dictionary):
    var best = null
    var best_d := 1e9
    for b in buildings:
        if not b["abandoned"] or explored.get(b["id"], false):
            continue
        var d := Vector2(b["pos"].x - pos.x, b["pos"].z - pos.z).length()
        if d < best_d:
            best_d = d
            best = b
    if best == null:
        phone_label.text = "Phone\nYou've explored every abandoned building!"
        return
    var risk: float = best["risk"]
    var risk_text := "Low"
    if risk > 0.7:
        risk_text = "High (extra guard)"
    elif risk > 0.35:
        risk_text = "Medium"
    phone_label.text = "Phone\nNearest unexplored building:\n%d m to the %s\nSecurity risk: %s\n(P to close)" % [int(best_d), compass(best["pos"].x - pos.x, best["pos"].z - pos.z), risk_text]

func add_photo(entry: Dictionary, count: int):
    camera_label.text = "Camera app\nClick to take a photo\nPhotos: %d\n(K to close)" % count
    flash_rect.modulate.a = 0.8
    var tw := create_tween()
    tw.tween_property(flash_rect, "modulate:a", 0.0, 0.3)
