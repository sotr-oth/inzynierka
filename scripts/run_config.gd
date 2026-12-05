class_name RunConfig
extends Resource

@export var start_room: RoomData
@export var finish_room: RoomData
@export var room_pool: Array[RoomData] = []
@export var corridor_pool: Array[RoomData] = []
@export_range(1, 100) var room_count: int = 4
@export var allow_repeats: bool = false

func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if start_room == null or start_room.scene == null:
		errors.append("brak pokoju startowego lub jego sceny")
	elif start_room.room_type != RoomData.RoomType.START:
		errors.append("start_room ma typ inny niż Start")
	if finish_room == null or finish_room.scene == null:
		errors.append("brak pokoju końcowego lub jego sceny")
	elif finish_room.room_type != RoomData.RoomType.FINISH:
		errors.append("finish_room ma typ inny niż Finish")
	if corridor_pool.is_empty():
		errors.append("pula korytarzy jest pusta")
	errors.append_array(_check_pool(room_pool, RoomData.RoomType.ROOM, "pula pokoi"))
	errors.append_array(_check_pool(corridor_pool, RoomData.RoomType.CORRIDOR, "pula korytarzy"))
	if not allow_repeats and room_pool.size() < room_count:
		errors.append("pula pokoi mniejsza niż room_count a powtórzenia wyłączone" % [room_pool.size(), room_count])
	return errors

func _check_pool(pool: Array[RoomData], expected: RoomData.RoomType, label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for i in pool.size():
		var r := pool[i]
		if r == null or r.scene == null:
			errors.append("%s: pusty wpis lub brak sceny (indeks %d)" % [label, i])
		elif r.room_type != expected:
			errors.append("%s: wpis %d ma niewłaściwy typ" % [label, i])
	return errors
