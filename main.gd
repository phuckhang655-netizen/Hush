extends Node2D
# Dựng màn thử: nền, vài bức tường, bóng tối và người chơi.

const Player := preload("res://player.gd")
const Zombie := preload("res://zombie.gd")
const Hud := preload("res://hud.gd")

const HALF := Vector2(800, 600)
const EXIT_POS := Vector2(-700, -500)

var player: CharacterBody2D
var hud: CanvasLayer
var has_food := false
var over := false

func _ready() -> void:
	var floor_rect := Polygon2D.new()
	floor_rect.polygon = _box(Vector2(1600, 1200))
	floor_rect.color = Color(0.35, 0.32, 0.28)
	add_child(floor_rect)

	# Làm tối cả màn, chỉ vùng có đèn mới thấy rõ
	var dark := CanvasModulate.new()
	dark.color = Color(0.05, 0.05, 0.08)
	add_child(dark)

	# Tường bao quanh khu phố
	_wall(Vector2(0, -HALF.y), Vector2(HALF.x * 2 + 40, 40))
	_wall(Vector2(0, HALF.y), Vector2(HALF.x * 2 + 40, 40))
	_wall(Vector2(-HALF.x, 0), Vector2(40, HALF.y * 2))
	_wall(Vector2(HALF.x, 0), Vector2(40, HALF.y * 2))

	for w in [[150, -60, 40, 220], [-180, 100, 240, 40], [-100, -160, 80, 80], [320, 180, 200, 40],
			[-450, -250, 40, 300], [450, -250, 300, 40], [-400, 320, 300, 40], [200, 380, 40, 200],
			[550, 100, 40, 260], [-560, 60, 160, 40], [0, -380, 260, 40]]:
		_wall(Vector2(w[0], w[1]), Vector2(w[2], w[3]))

	var exit_mark := _marker(EXIT_POS, Color(0.3, 0.9, 0.4), 36)
	var food := _marker(Vector2(650, 450), Color(1.0, 0.8, 0.2), 14)

	player = Player.new()
	add_child(player)

	hud = Hud.new()
	add_child(hud)
	player.hud = hud
	hud.say("Tìm hộp đồ ăn (vàng), rồi về cửa thoát (xanh). Đi chậm thôi.")

	for pos in [Vector2(400, -100), Vector2(-300, 220), Vector2(100, 250), Vector2(600, 350),
			Vector2(-550, -150), Vector2(350, -420)]:
		var z := Zombie.new()
		z.position = pos
		z.player = player
		z.bitten.connect(_end.bind("Bạn đã bị cắn."))
		add_child(z)

	set_meta("food", food)
	set_meta("exit", exit_mark)

func _physics_process(_delta: float) -> void:
	if over:
		return
	if not has_food and player.position.distance_to(get_meta("food").position) < 28:
		has_food = true
		get_meta("food").hide()
		hud.say("Lấy được rồi! Giờ về cửa thoát màu xanh.")
	elif has_food and player.position.distance_to(EXIT_POS) < 40:
		_end("Bạn sống sót!")

func _end(text: String) -> void:
	if over:
		return
	over = true
	hud.finish(text)
	get_tree().paused = true

func _marker(pos: Vector2, color: Color, r: float) -> Polygon2D:
	var m := Polygon2D.new()
	m.polygon = _box(Vector2(r, r) * 2)
	m.color = color
	m.position = pos
	# Không bị bóng tối che, để còn tìm được đường
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	m.material = mat
	add_child(m)
	return m

func _box(size: Vector2) -> PackedVector2Array:
	var h := size / 2.0
	return PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])

func _wall(pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)

	var visual := Polygon2D.new()
	visual.polygon = _box(size)
	visual.color = Color(0.6, 0.45, 0.35)
	body.add_child(visual)

	# Vật cản ánh sáng để tường che tầm nhìn
	var occluder := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.polygon = _box(size)
	occluder.occluder = poly
	body.add_child(occluder)

	add_child(body)
