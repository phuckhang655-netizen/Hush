extends Node2D
# Sống qua 7 ngày: mỗi ngày gom đủ đồ ăn rồi về chỗ xuất phát.

const Player := preload("res://player.gd")
const Zombie := preload("res://zombie.gd")
const Hud := preload("res://hud.gd")
const Iso := preload("res://iso.gd")
const WALL_HEIGHT := 44.0
const HALF := Vector2(800, 600)
const LAST_DAY := 7

static var day := 1
static var playing := false

var player: CharacterBody2D
var hud: CanvasLayer
var foods: Array[Sprite2D] = []
var planks_on_ground: Array[Sprite2D] = []
var zombies: Array = []
var got := 0
var need := 1
var planks := 1
var over := false
var nav := AStarGrid2D.new()

const CELL := 20.0

func _ready() -> void:
	_tiled(Vector2.ZERO, HALF * 2, "ground", self).z_index = -1000
	var dark := CanvasModulate.new()
	dark.color = Color(0.16, 0.16, 0.23).darkened(0.08 * (day - 1))
	add_child(dark)

	_wall(Vector2(0, -HALF.y), Vector2(HALF.x * 2 + 40, 40))
	_wall(Vector2(0, HALF.y), Vector2(HALF.x * 2 + 40, 40))
	_wall(Vector2(-HALF.x, 0), Vector2(40, HALF.y * 2))
	_wall(Vector2(HALF.x, 0), Vector2(40, HALF.y * 2))

	var houses: Array[Vector2] = []
	for x in [-500, 0, 500]:
		for y in [-340, 340]:
			houses.append(Vector2(x, y))
	for h in houses:
		_house(h, randi() % 4)
	houses.shuffle()
	_build_nav()

	need = mini(1 + day / 2, 4)
	for i in need:
		foods.append(_item("food", houses[i] + Vector2(randf_range(-60, 60), randf_range(-40, 40))))
	for i in 3:
		planks_on_ground.append(_item("plank", houses[5 - i] + Vector2(randf_range(-60, 60), randf_range(-40, 40))))

	# Ô an toàn: nơi xuất phát và cũng là đích
	var home := Polygon2D.new()
	home.polygon = _box(Vector2(70, 70))
	home.color = Color(0.3, 0.9, 0.4, 0.5)
	_unshaded(home)
	home.z_index = -998
	add_child(home)

	player = Player.new()
	add_child(player)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	player.hud = hud

	for i in 3 + day * 2:
		var z := Zombie.new()
		var pos := Vector2.ZERO
		while pos.length() < 380.0:
			pos = Vector2(randf_range(-750, 750), randf_range(-550, 550))
			if houses.any(func(h: Vector2) -> bool: return Rect2(h - Vector2(150, 120), Vector2(300, 240)).has_point(pos)):
				pos = Vector2.ZERO
		z.position = pos
		z.player = player
		z.speed = 108.0 + day * 6.0
		z.bitten.connect(_die)
		add_child(z)
		zombies.append(z)

	var amb := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://sfx/ambient.wav")
	amb.stream = stream
	amb.finished.connect(amb.play)
	add_child(amb)
	amb.play()

	if playing:
		_refresh()
		hud.say("Ngày %d: tìm %d hộp đồ ăn rồi về ô xanh." % [day, need])
	else:
		hud.show_menu("HUSH\nSống qua %d ngày. Đi chậm thì zombie khó nghe.\nKỷ lục: ngày %d" % [LAST_DAY, _best()], "Bắt đầu")
		get_tree().paused = true

func _process(_delta: float) -> void:
	# Máy quay đi theo người chơi qua phép chiếu nghiêng
	var view := Iso.BASIS
	view.origin = get_viewport_rect().size / 2.0 - Iso.BASIS * player.position
	get_viewport().canvas_transform = view
	# Tường đứng trước che mất người thì làm mờ đi
	var me: Vector2 = Iso.BASIS * player.position
	for piece in get_tree().get_nodes_in_group("piece"):
		var d: Vector2 = Iso.BASIS * piece.get_meta("center") - me
		var hides: bool = piece.z_index > Iso.depth(player.position) and absf(d.x) < 60 and d.y > -20 and d.y < 90
		piece.modulate.a = 0.3 if hides else 1.0

func _physics_process(_delta: float) -> void:
	if over:
		return
	for f in foods:
		if f.visible and player.position.distance_to(f.position) < 28:
			f.hide()
			got += 1
			sound("pickup")
			_refresh()
			hud.say("Đủ rồi! Về ô xanh." if got == need else "Còn %d hộp." % (need - got))
	for p in planks_on_ground:
		if p.visible and player.position.distance_to(p.position) < 28:
			p.hide()
			planks += 1
			sound("pickup")
			_refresh()
	if got == need and player.position.length() < 40:
		_win_day()

# Lưới tìm đường cho zombie. Ván không tính là tường, nên chúng vẫn lao vào phá.
func _build_nav() -> void:
	nav.region = Rect2i(-40, -30, 80, 60)
	nav.cell_size = Vector2(CELL, CELL)
	nav.offset = Vector2(CELL, CELL) / 2.0
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	var walls: Array[Rect2] = []
	for child in get_children():
		if child is StaticBody2D:
			var size: Vector2 = (child.get_child(0).shape as RectangleShape2D).size
			walls.append(Rect2(child.position - size / 2.0, size).grow(11.0))
	for x in range(-40, 40):
		for y in range(-30, 30):
			var center := Vector2(x, y) * CELL + nav.offset
			if walls.any(func(w: Rect2) -> bool: return w.has_point(center)):
				nav.set_point_solid(Vector2i(x, y))

# Điểm kế tiếp cần đi tới trên đường từ "from" đến "to"
func next_step(from: Vector2, to: Vector2) -> Vector2:
	var a := Vector2i((from / CELL).floor()).clamp(nav.region.position, nav.region.end - Vector2i.ONE)
	var b := Vector2i((to / CELL).floor()).clamp(nav.region.position, nav.region.end - Vector2i.ONE)
	var path := nav.get_point_path(a, b, true)
	return path[1] if path.size() > 2 else to

func place_board() -> void:
	if over or planks <= 0:
		return
	planks -= 1
	var ahead := Vector2.from_angle(player.rotation)
	var body := _wall(player.position + ahead * 30.0, Vector2(14, 84), "plank")
	body.rotation = player.rotation
	body.add_to_group("board")
	body.set_meta("hp", 4.0)
	sound("board")
	_refresh()

func sound(name: String, volume := 0.0) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = load("res://sfx/%s.wav" % name)
	s.volume_db = volume
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.finished.connect(s.queue_free)
	add_child(s)
	s.play()

func _refresh() -> void:
	hud.status("Ngày %d/%d   Đồ ăn %d/%d   Ván %d" % [day, LAST_DAY, got, need, planks])

func _best() -> int:
	var c := ConfigFile.new()
	c.load("user://save.cfg")
	return c.get_value("game", "best", 1)

func _save_best() -> void:
	var c := ConfigFile.new()
	c.set_value("game", "best", maxi(day, _best()))
	c.save("user://save.cfg")

func _die() -> void:
	if over:
		return
	sound("bite")
	_finish("Bạn đã bị cắn ở ngày %d." % day, "Chơi lại từ đầu", 1)

func _win_day() -> void:
	sound("win")
	if day >= LAST_DAY:
		_finish("Bạn đã sống sót qua %d ngày!" % LAST_DAY, "Chơi lại", 1)
	else:
		_finish("Qua ngày %d. Đêm nay đông hơn đấy." % day, "Ngày tiếp theo", day + 1)

func _finish(text: String, button: String, next_day: int) -> void:
	over = true
	_save_best()
	day = next_day
	hud.show_menu(text, button)
	get_tree().paused = true

# Nhà 260x200, chừa một cửa ở cạnh "door"
func _house(c: Vector2, door: int) -> void:
	_tiled(c, Vector2(260, 200), "floor", self).z_index = -999
	var sides := [[Vector2(0, -100), 260.0, true], [Vector2(130, 0), 200.0, false],
		[Vector2(0, 100), 260.0, true], [Vector2(-130, 0), 200.0, false]]
	for i in 4:
		var mid: Vector2 = c + sides[i][0]
		var length: float = sides[i][1]
		var flat: bool = sides[i][2]
		var axis := Vector2.RIGHT if flat else Vector2.DOWN
		if i == door:
			var part := (length - 70.0) / 2.0
			for dir in [-1.0, 1.0]:
				_wall(mid + axis * dir * (35.0 + part / 2.0), Vector2(part, 20) if flat else Vector2(20, part))
		else:
			_wall(mid, Vector2(length + 20, 20) if flat else Vector2(20, length + 20))

func _box(size: Vector2) -> PackedVector2Array:
	var h := size / 2.0
	return PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])

func _tiled(pos: Vector2, size: Vector2, tex: String, parent: Node) -> Polygon2D:
	var p := Polygon2D.new()
	p.position = pos
	p.polygon = _box(size)
	p.texture = load("res://art/%s.png" % tex)
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.uv = _box(size)
	p.texture_scale = Vector2(0.5, 0.5)
	parent.add_child(p)
	return p

func _wall(pos: Vector2, size: Vector2, tex := "wall") -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	var occluder := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.polygon = _box(size)
	poly.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE  # mặt tường quay về đèn vẫn sáng
	occluder.occluder = poly
	body.add_child(occluder)
	add_child(body)
	_extrude(body, size, tex)
	return body

func _extrude(body: StaticBody2D, size: Vector2, tex: String) -> void:
	var flat := size.x >= size.y
	var length := maxf(size.x, size.y)
	var count := ceili(length / 40.0)
	var step := length / count
	var piece_size := Vector2(step, size.y) if flat else Vector2(size.x, step)
	var up := Iso.to_world(Vector2(0, -WALL_HEIGHT)).rotated(-body.rotation)
	for i in count:
		var off := -length / 2.0 + step * (i + 0.5)
		var local := Vector2(off, 0) if flat else Vector2(0, off)
		var center: Vector2 = body.position + local.rotated(body.rotation)
		var piece := Node2D.new()
		piece.position = local
		piece.z_as_relative = false
		piece.z_index = Iso.depth(center)
		piece.set_meta("center", center)
		piece.add_to_group("piece")
		body.add_child(piece)
		var base := _box(piece_size)
		# Chỉ vẽ các mặt bên quay về phía người xem
		for e in 4:
			var a := base[e]
			var b := base[(e + 1) % 4]
			var normal := ((a + b) / 2.0).normalized().rotated(body.rotation)
			if normal.x + normal.y <= 0.01:
				continue
			var shade := 0.75 if normal.x > normal.y else 0.55
			_face(piece, PackedVector2Array([a, b, b + up, a + up]), tex,
				PackedVector2Array([Vector2(0, 0), Vector2(a.distance_to(b), 0), Vector2(a.distance_to(b), 32), Vector2(0, 32)]), shade)
		var top := PackedVector2Array()
		for p in base:
			top.append(p + up)
		_face(piece, top, tex, base, 1.0)

func _face(parent: Node2D, points: PackedVector2Array, tex: String, uv: PackedVector2Array, shade: float) -> void:
	var p := Polygon2D.new()
	p.polygon = points
	p.uv = uv
	p.texture = load("res://art/%s.png" % tex)
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_scale = Vector2(0.5, 0.5)
	p.color = Color(shade, shade, shade)
	parent.add_child(p)

func _unshaded(node: CanvasItem) -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	node.material = mat

func _item(tex: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/%s.png" % tex)
	add_child(s)
	Iso.stand(s, pos, 1.6)
	return s
