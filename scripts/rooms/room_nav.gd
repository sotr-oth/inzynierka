class_name RoomNav
extends RefCounted

var _grid := AStarGrid2D.new()
var _floor: TileMapLayer
var _walls: TileMapLayer


func _init(floor_layer: TileMapLayer, walls_layer: TileMapLayer) -> void:
	_floor = floor_layer
	_walls = walls_layer
	var rect := _floor.get_used_rect()
	var tile_size := Vector2(_floor.tile_set.tile_size)

	_grid.region = rect
	_grid.cell_size = tile_size
	_grid.offset = tile_size * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()

	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var c := Vector2i(x, y)
			_grid.set_point_solid(c, not is_walkable(c))


func is_walkable(c: Vector2i) -> bool:
	return _floor.get_cell_source_id(c) != -1 and _walls.get_cell_source_id(c) == -1


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return _floor.local_to_map(_floor.to_local(world_pos))


func get_path_world(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	var a := _nearest_walkable(world_to_cell(from_world))
	var b := _nearest_walkable(world_to_cell(to_world))
	var result := PackedVector2Array()
	if not _grid.is_in_boundsv(a) or not _grid.is_in_boundsv(b):
		return result
	for p in _grid.get_point_path(a, b):
		result.append(_floor.to_global(p))
	return result


func _nearest_walkable(c: Vector2i) -> Vector2i:
	if _grid.is_in_boundsv(c) and not _grid.is_point_solid(c):
		return c
	for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		var n: Vector2i = c + d
		if _grid.is_in_boundsv(n) and not _grid.is_point_solid(n):
			return n
	return c
