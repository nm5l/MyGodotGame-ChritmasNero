class_name SfxLibrary
extends Resource

@export var volume_db := -4.0

@export_group("Single")
@export var catch_common: AudioStream
@export var catch_rare: AudioStream
@export var catch_epic: AudioStream
@export var bomb: AudioStream
@export var shield: AudioStream
@export var ultimate: AudioStream
@export var stage_clear: AudioStream
@export var milestone: AudioStream
@export var star: AudioStream
@export var grail: AudioStream
@export var miss: AudioStream
@export var energy_empty: AudioStream
@export var game_over: AudioStream
@export var ui: AudioStream
@export var add_score: AudioStream
@export var mumu: AudioStream

@export_group("Random Pools")
@export var item_drops: Array[AudioStream] = []
@export var stage_up_drops: Array[AudioStream] = []
@export var hit_drops: Array[AudioStream] = []
@export var result_drops: Array[AudioStream] = []

func get_stream(kind: String) -> AudioStream:
	match kind:
		"catch_common":
			return catch_common
		"catch_rare":
			return catch_rare
		"catch_epic":
			return catch_epic
		"bomb":
			return bomb
		"shield":
			return shield
		"ultimate":
			return ultimate
		"stage_clear":
			return stage_clear
		"milestone":
			return milestone
		"star":
			return star
		"grail":
			return grail
		"miss":
			return miss
		"energy_empty":
			return energy_empty
		"game_over":
			return game_over
		"ui":
			return ui
		"add_score":
			return add_score
		"mumu":
			return mumu
	return null

func get_random_stream(kind: String) -> AudioStream:
	var pool: Array[AudioStream] = []
	match kind:
		"item":
			pool = item_drops
		"stage_up":
			pool = stage_up_drops
		"hit":
			pool = hit_drops
		"result":
			pool = result_drops
	if pool.is_empty():
		return null
	return pool[randi_range(0, pool.size() - 1)]
