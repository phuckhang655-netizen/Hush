# Phép chiếu nghiêng kiểu Project Zomboid. Logic và va chạm vẫn tính trên
# mặt phẳng nhìn từ trên; chỉ phần hiển thị được xoay 45 độ và ép dẹt một nửa.

const ZOOM := 1.25
const BASIS := Transform2D(Vector2(0.7071, 0.35355) * ZOOM, Vector2(-0.7071, 0.35355) * ZOOM, Vector2.ZERO)

# Độ lệch trên bản đồ tương ứng với một độ lệch trên màn hình
static func to_world(screen: Vector2) -> Vector2:
	return BASIS.affine_inverse() * screen

# Càng lớn thì càng gần người xem, vẽ sau
static func depth(pos: Vector2) -> int:
	return clampi(int((pos.x + pos.y) / 4.0), -900, 900)

# Đặt hình đứng thẳng tại một điểm trên bản đồ
static func stand(s: Sprite2D, pos: Vector2, scale := 2.0) -> void:
	var t := BASIS.affine_inverse()
	t.x *= scale
	t.y *= scale
	t.origin = pos
	s.global_transform = t
	s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 2.0)
	s.z_index = depth(pos)

# Người đứng thẳng không để ánh sáng mặt đất tô lên, việc thấy hay không tính riêng
static func unlit(s: CanvasItem) -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	s.material = mat
