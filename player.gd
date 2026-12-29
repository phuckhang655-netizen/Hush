extends CharacterBody2D
# Cần điều khiển cảm ứng (hoặc WASD + Shift). Nhìn theo hướng đang đi.

const WALK_SPEED := 90.0
const RUN_SPEED := 180.0
const FOV_DEGREES := 80.0
const VIEW_RADIUS := 320

var hud: CanvasLayer
var noise := 0.0  # bán kính zombie nghe được
var step_time := 0.0
var body: Sprite2D

const Iso := preload("res://iso.gd")

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	add_child(shape)

	body = Sprite2D.new()
	body.texture = load("res://art/player.png")
	body.top_level = true
	Iso.unlit(body)
	add_child(body)
	Iso.stand(body, position)

	# Đèn hình nón: phần nhìn thấy phía trước
	var cone := PointLight2D.new()
	cone.texture = _make_light(FOV_DEGREES)
	cone.energy = 1.4
	cone.shadow_enabled = true
	add_child(cone)

	# Quầng sáng nhỏ quanh người
	var aura := PointLight2D.new()
	aura.texture = _make_light(360.0)
	aura.texture_scale = 0.18
	aura.energy = 0.6
	aura.shadow_enabled = true
	add_child(aura)


func _physics_process(delta: float) -> void:
	var dir := Vector2(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)
	).limit_length(1.0)
	if hud.stick != Vector2.ZERO:
		dir = hud.stick
	# Đẩy cần nhẹ là đi, đẩy hết cỡ là chạy
	var running: bool = Input.is_physical_key_pressed(KEY_SHIFT) or hud.stick.length() > 0.85
	var push := dir.length()
	dir = Iso.to_world(dir).normalized() * push
	var speed: float = RUN_SPEED if running else WALK_SPEED
	velocity = dir.normalized() * speed if dir.length() > 0.15 else Vector2.ZERO
	move_and_slide()
	if velocity != Vector2.ZERO:
		rotation = velocity.angle()
		var on_screen: Vector2 = Iso.BASIS * velocity
		body.texture = load("res://art/player_back.png" if on_screen.y < -1.0 else "res://art/player.png")
		body.flip_h = on_screen.x < 0.0
	Iso.stand(body, position)
	noise = 0.0 if velocity == Vector2.ZERO else (260.0 if running else 60.0)
	step_time -= delta
	if velocity != Vector2.ZERO and step_time <= 0.0:
		step_time = 0.26 if running else 0.5
		get_parent().sound("step", 0.0 if running else -12.0)
	if Input.is_action_just_pressed("ui_accept"):
		get_parent().place_board()

func _axis(neg_a: Key, neg_b: Key, pos_a: Key, pos_b: Key) -> float:
	var v := 0.0
	if Input.is_physical_key_pressed(neg_a) or Input.is_physical_key_pressed(neg_b):
		v -= 1.0
	if Input.is_physical_key_pressed(pos_a) or Input.is_physical_key_pressed(pos_b):
		v += 1.0
	return v

# Tự vẽ ảnh ánh sáng, khỏi cần file hình
func _make_light(fov: float) -> ImageTexture:
	var size := VIEW_RADIUS * 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := deg_to_rad(fov) / 2.0
	for y in size:
		for x in size:
			var p := Vector2(x - VIEW_RADIUS, y - VIEW_RADIUS)
			var fade := clampf((1.0 - p.length() / VIEW_RADIUS) * 2.0, 0.0, 1.0)
			if absf(p.angle()) > half:
				fade = 0.0
			img.set_pixel(x, y, Color(1, 1, 1, fade))
	return ImageTexture.create_from_image(img)
