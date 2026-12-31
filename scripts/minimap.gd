extends Control
## A small map in the top right corner. It shows where you have been, with you in the middle.

const SIDE := 230.0
const SCALE := 5.0             # pixels for one cell of the map (2 metres)
const SEEN := 9                # cells around the hero that become visible

var hero: Node3D
var map: Node3D
var _image: Image
var _texture: ImageTexture
var _corner := Vector2i.ZERO   # the map cell in the top left of the picture
var _last_cell := Vector2i(99999, 0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -SIDE - 24
	offset_right = -24
	offset_top = 44          # the name of the map is above it
	offset_bottom = 44 + SIDE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area: Rect2i = map.area()
	_corner = area.position
	_image = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)


func _process(_delta: float) -> void:
	visible = Net.menu_open == ""
	if not visible:
		return
	var cell: Vector2i = map.cell_of(hero.global_position)
	if cell != _last_cell:
		_last_cell = cell
		_uncover(cell)
	queue_redraw()


func _uncover(middle: Vector2i) -> void:
	var size_of := _image.get_size()
	for x in range(-SEEN, SEEN + 1):
		for y in range(-SEEN, SEEN + 1):
			if x * x + y * y > SEEN * SEEN:
				continue
			var cell := middle + Vector2i(x, y)
			var pixel := cell - _corner
			if map.is_floor(cell) and pixel.x >= 0 and pixel.y >= 0 and pixel.x < size_of.x and pixel.y < size_of.y:
				_image.set_pixelv(pixel, Color(0.62, 0.62, 0.72, 0.75))
	_texture.update(_image)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05, 0.72))
	var here := _spot(hero.global_position)
	var shift := size / 2.0 - here
	draw_texture_rect(_texture, Rect2(shift, Vector2(_image.get_size()) * SCALE), false)
	for chest: Node3D in get_tree().get_nodes_in_group("chests"):
		_dot(chest.global_position, shift, Color(1.0, 0.8, 0.3), 4.0, true)
	for shrine: Node3D in get_tree().get_nodes_in_group("shrines"):
		_dot(shrine.global_position, shift, Color(0.55, 0.85, 1.0), 5.0, true)
	for loot: Node3D in get_tree().get_nodes_in_group("loot"):
		var orb: bool = loot.item.kind == "orb" or loot.item.get("rarity", 0) == 3
		_dot(loot.global_position, shift, Gems.LEGENDARY if orb else Color(0.6, 0.95, 1.0), 6.0 if orb else 2.5, not orb)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
		if not enemy.is_chasing():
			continue
		var big: float = 6.0 if enemy.is_in_group("boss") else (4.0 if enemy.rank == "rare" else 2.5)
		_dot(enemy.global_position, shift, Color(1.0, 0.3, 0.25), big, false)
	for event: Node3D in get_tree().get_nodes_in_group("events"):
		_dot(event.spot(), shift, event.color.lightened(0.2), 6.5, event.state == "waiting")
		_dot(event.spot(), shift, Color(0.05, 0.03, 0.06), 3.0, event.state == "waiting")
	for device: Node3D in get_tree().get_nodes_in_group("devices"):
		_dot(device.global_position, shift, Color(0.8, 0.6, 1.0), 6.0, false)
	for portal: Node3D in get_tree().get_nodes_in_group("portal"):
		_dot(portal.global_position, shift, portal.color, 6.0, false)
	for friend in Net.heroes():
		if friend != hero:
			_dot(friend.global_position, shift, Color(0.45, 1.0, 0.45), 4.5, false)
	draw_circle(size / 2.0, 4.0, Color(0.4, 0.75, 1.0))
	draw_arc(size / 2.0, 5.0, 0.0, TAU, 16, Color.WHITE, 1.5, true)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color(0.45, 0.4, 0.3), false, 2.0)


## Position on the picture, in pixels.
func _spot(place: Vector3) -> Vector2:
	return (Vector2(place.x, place.z) / 2.0 - Vector2(_corner) + Vector2(0.5, 0.5)) * SCALE


func _dot(place: Vector3, shift: Vector2, color: Color, radius: float, only_seen: bool) -> void:
	if only_seen:
		var pixel: Vector2i = map.cell_of(place) - _corner
		if not Rect2i(Vector2i.ZERO, _image.get_size()).has_point(pixel) or _image.get_pixelv(pixel).a == 0.0:
			return
	draw_circle(_spot(place) + shift, radius, color)
