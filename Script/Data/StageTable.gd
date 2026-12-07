class_name StageTable
extends Resource

@export var stages: Array[StageData] = []

@export_group("Fall Speed")
@export var base_fall_speed := 260.0
@export var fall_speed_step := 40.0
@export var max_fall_speed := 720.0

@export_group("Spawn Density")
@export var base_spawn_interval := 0.4
@export var spawn_interval_step := 0.025
@export var min_spawn_interval := 0.16

@export_group("Endless")
@export var endless_target_base := 1000
@export var endless_target_growth := 150
@export var endless_bomb_step := 0.01
@export var endless_max_bomb := 0.35
@export var endless_rare_step := 0.15
@export var endless_max_rare := 2.5

func get_stage(index: int) -> StageData:
	if stages.is_empty():
		var empty := StageData.new()
		empty.fall_speed = speed_for_index(index)
		empty.spawn_interval = interval_for_index(index)
		return empty
	if index < stages.size():
		var staged := stages[maxi(index, 0)]
		staged.fall_speed = speed_for_index(index)
		staged.spawn_interval = interval_for_index(index)
		return staged
	var base := stages[stages.size() - 1]
	var steps := index - (stages.size() - 1)
	var data := StageData.new()
	var target := base.target_score
	for i in range(1, steps + 1):
		target += endless_target_base + endless_target_growth * i
	data.target_score = target
	data.bomb_chance = minf(endless_max_bomb, base.bomb_chance + endless_bomb_step * steps)
	data.rare_multiplier = minf(endless_max_rare, base.rare_multiplier + endless_rare_step * steps)
	data.fall_speed = speed_for_index(index)
	data.spawn_interval = interval_for_index(index)
	return data

func speed_for_index(index: int) -> float:
	return minf(max_fall_speed, base_fall_speed + fall_speed_step * index)

func interval_for_index(index: int) -> float:
	return maxf(min_spawn_interval, base_spawn_interval - spawn_interval_step * index)
