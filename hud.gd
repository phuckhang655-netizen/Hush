extends CanvasLayer
# Cần điều khiển cảm ứng, lời nhắc và màn kết thúc.

const RADIUS := 80.0

var stick := Vector2.ZERO
var finger := -1
var origin := Vector2.ZERO
var label: Label
var button: Button
var base: Polygon2D
var knob: Polygon2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	base = _circle(RADIUS, Color(1, 1, 1, 0.15))
	knob = _circle(30.0, Color(1, 1, 1, 0.4))
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 16
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	add_child(label)
	button = Button.new()
	button.text = "Chơi lại"
	button.add_theme_font_size_override("font_size", 32)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.grow_vertical = Control.GROW_DIRECTION_BOTH
	button.hide()
	button.pressed.connect(_restart)
	add_child(button)

func say(text: String) -> void:
	label.text = text

func finish(text: String) -> void:
	say(text)
	button.show()
	_release()

func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _circle(r: float, color: Color) -> Polygon2D:
	var c := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 32:
		pts.append(Vector2.from_angle(TAU * i / 32.0) * r)
	c.polygon = pts
	c.color = color
	c.hide()
	add_child(c)
	return c

func _release() -> void:
	finger = -1
	stick = Vector2.ZERO
	base.hide()
	knob.hide()

# Chạm nửa trái màn hình ở đâu thì cần điều khiển hiện ở đó
func _input(event: InputEvent) -> void:
	if button.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.x < get_viewport().get_visible_rect().size.x / 2:
			finger = event.index
			origin = event.position
			base.position = origin
			knob.position = origin
			base.show()
			knob.show()
		elif not event.pressed and event.index == finger:
			_release()
	elif event is InputEventScreenDrag and event.index == finger:
		stick = ((event.position - origin) / RADIUS).limit_length(1.0)
		knob.position = origin + stick * RADIUS
