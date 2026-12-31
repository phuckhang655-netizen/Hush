extends CharacterBody2D
# Lang thang, nghe tiếng chân thì mò tới. Chạm vào người chơi là cắn.

signal bitten

var player: CharacterBody2D
var target := Vector2.ZERO
var alert := false
var wait := 0.0
var speed := 120.0
var body: Sprite2D
var voice: AudioStreamPlayer2D
var groan_in := 3.0
var anim := 0.0

const Iso := preload("res://iso.gd")

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	shape.shape = circle
	add_child(shape)
	body = Sprite2D.new()
	body.texture = load("res://art/zombie.png")
	body.top_level = true
	Iso.unlit(body)
	add_child(body)
	Iso.stand(body, position)
	voice = AudioStreamPlayer2D.new()
	voice.stream = load("res://sfx/groan.wav")
	voice.max_distance = 420.0
	voice.pitch_scale = randf_range(0.8, 1.25)
	add_child(voice)
	groan_in = randf_range(1.0, 7.0)
	target = position

func _physics_process(delta: float) -> void:
	if position.distance_to(player.position) < 23.0:
		bitten.emit()
		return
	if position.distance_to(player.position) < player.noise:
		target = player.position
		if not alert:
			voice.play()
		alert = true
	groan_in -= delta
	if groan_in <= 0.0:
		groan_in = randf_range(4.0, 9.0)
		voice.play()
	anim += delta * (6.0 if alert else 2.0)
	wait -= delta
	if position.distance_to(target) < 8.0 or (not alert and wait <= 0.0):
		alert = false
		wait = randf_range(1.5, 4.0)
		target = position + Vector2.from_angle(randf() * TAU) * randf_range(30, 120)
	var goal: Vector2 = get_parent().next_step(position, target) if alert else target
	velocity = position.direction_to(goal) * (speed if alert else 30.0)
	rotation = velocity.angle()
	move_and_slide()
	var on_screen: Vector2 = Iso.BASIS * velocity
	body.texture = load("res://art/zombie_back.png" if on_screen.y < -1.0 else "res://art/zombie.png")
	body.flip_h = on_screen.x < 0.0
	Iso.stand(body, position)
	body.offset.y -= float(int(anim) % 2)  # nhấp nhô khi lê bước
	body.visible = _seen()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i).get_collider() as Node
		if alert and hit and hit.is_in_group("board"):
			var hp: float = hit.get_meta("hp") - delta
			hit.set_meta("hp", hp)
			if hp <= 0.0:
				hit.queue_free()
	if not alert and get_slide_collision_count() > 0 and wait <= 0.0:
		alert = false

# Chỉ hiện khi ở sát bên, hoặc nằm trong hình nón và không bị tường che
func _seen() -> bool:
	var to := position - player.position
	if to.length() < 70.0:
		return true
	if to.length() > 320.0 or absf(angle_difference(player.rotation, to.angle())) > deg_to_rad(42.0):
		return false
	var ray := PhysicsRayQueryParameters2D.create(player.position, position)
	ray.exclude = [player.get_rid(), get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return hit.is_empty() or not hit.collider is StaticBody2D
