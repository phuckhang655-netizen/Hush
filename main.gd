extends Node2D
# Dựng màn thử: nền, vài bức tường, bóng tối và người chơi.

const Player := preload("res://player.gd")

func _ready() -> void:
	var floor_rect := Polygon2D.new()
	floor_rect.polygon = _box(Vector2(1600, 1200))
	floor_rect.color = Color(0.35, 0.32, 0.28)
	add_child(floor_rect)

	# Làm tối cả màn, chỉ vùng có đèn mới thấy rõ
	var dark := CanvasModulate.new()
	dark.color = Color(0.05, 0.05, 0.08)
	add_child(dark)

	_wall(Vector2(150, -60), Vector2(40, 220))
	_wall(Vector2(-180, 100), Vector2(240, 40))
	_wall(Vector2(-100, -160), Vector2(80, 80))
	_wall(Vector2(320, 180), Vector2(200, 40))

	add_child(Player.new())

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
