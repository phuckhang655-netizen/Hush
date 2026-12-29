extends CanvasLayer
# Cần điều khiển cảm ứng, lời nhắc và màn kết thúc.

const RADIUS := 80.0

var stick := Vector2.ZERO
var finger := -1
var origin := Vector2.ZERO
var label: Label
var button: Button
var title: Label
var stats: Label
var board: Button
var shade: ColorRect
var game: Node2D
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
	label.offset_top = 48
	stats = Label.new()
	stats.position = Vector2(16, 12)
	stats.add_theme_font_size_override("font_size", 22)
	add_child(stats)
	board = Button.new()
	board.text = "ĐÓNG VÁN"
	board.add_theme_font_size_override("font_size", 22)
	board.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	board.offset_left = -200
	board.offset_top = -130
	board.offset_right = -30
	board.offset_bottom = -40
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.focus_mode = Control.FOCUS_NONE
	add_child(board)
	shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	add_child(shade)
	title = Label.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.offset_bottom = -160
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	add_child(title)
	button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 32)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.grow_vertical = Control.GROW_DIRECTION_BOTH
	button.hide()
	button.pressed.connect(_restart)
	add_child(button)

func say(text: String) -> void:
	label.text = text

func status(text: String) -> void:
	stats.text = text

func show_menu(text: String, action: String) -> void:
	say("")
	title.text = text
	title.show()
	shade.show()
	board.hide()
	button.text = action
	button.offset_top = 60
	button.show()
	_release()

func _restart() -> void:
	game.get_script().playing = true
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
	if event is InputEventScreenTouch and event.pressed and board.get_global_rect().has_point(event.position):
		game.place_board()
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
