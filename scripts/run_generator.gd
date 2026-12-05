class_name RunGenerator

static func generate(rng: RandomNumberGenerator, cfg: RunConfig) -> Array[RoomData]:
	var seq: Array[RoomData] = [cfg.start_room]
	var available: Array[RoomData] = cfg.room_pool.duplicate()

	for i in cfg.room_count:
		
		var source: Array[RoomData] = cfg.room_pool if cfg.allow_repeats else available
		var room := _pick(rng, source)
		seq.append(room)
		if not cfg.allow_repeats:
			available.erase(room)
			
		if i == cfg.room_count-1:
			continue
		else:
			seq.append(_pick(rng, cfg.corridor_pool))

	seq.append(cfg.finish_room)
	return seq

static func _pick(rng: RandomNumberGenerator, pool: Array[RoomData]) -> RoomData:
	return pool[rng.randi_range(0, pool.size() - 1)]
