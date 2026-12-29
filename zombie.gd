extends CharacterBody2D
# Lang thang, nghe tiếng chân thì mò tới. Chạm vào người chơi là cắn.

signal bitten

var player: CharacterBody2D
var target := Vector2.ZERO
var alert := false
var wait := 0.0

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	shape.shape = circle
	add_child(shape)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(12, 0), Vector2(4, 10), Vector2(-10, 8), Vector2(-10, -8), Vector2(4, -10)])
	body.color = Color(0.45, 0.8, 0.35)
	add_child(body)
	target = position

func _physics_process(delta: float) -> void:
	if position.distance_to(player.position) < 23.0:
		bitten.emit()
		return
	if position.distance_to(player.position) < player.noise:
		target = player.position
		alert = true
	wait -= delta
	if position.distance_to(target) < 8.0 or (not alert and wait <= 0.0):
		alert = false
		wait = randf_range(1.5, 4.0)
		target = position + Vector2.from_angle(randf() * TAU) * randf_range(30, 120)
	velocity = position.direction_to(target) * (125.0 if alert else 30.0)
	rotation = velocity.angle()
	move_and_slide()
	if get_slide_collision_count() > 0 and wait <= 0.0:
		alert = false
