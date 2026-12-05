class_name RoomData
extends Resource

enum RoomType { ROOM, CORRIDOR, START, FINISH }

@export var scene: PackedScene
@export var room_type: RoomType = RoomType.ROOM
