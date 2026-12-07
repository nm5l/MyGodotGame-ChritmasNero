class_name GameplayConfig
extends Resource

@export_group("Stats")
@export var max_hp := 5
@export var start_hp := 3
@export var max_energy := 3
@export var start_energy := 1

@export_group("Spawn")
@export var spawn_y := -72.0
@export var player_y := 920.0
@export var spawn_x_min := 84.0
@export var spawn_x_max := 564.0
@export var spawn_center_x := 324.0
@export var min_spawn_distance := 90.0
@export var force_gift_time := 2.0
@export var max_consecutive_bombs := 3

@export_group("Fall Speed Variation")
@export var fall_speed_jitter_min := 0.95
@export var fall_speed_jitter_max := 1.05

@export_group("Item Spin")
@export var spin_speed_min_deg := 45.0
@export var spin_speed_max_deg := 150.0
@export var spin_random_direction := true

@export_group("Special Drops")
@export var special_drop_interval_min := 8.0
@export var special_drop_interval_max := 14.0
@export var special_drop_first_delay := 6.0
@export var special_drop_speed_scale := 0.95

@export_group("Flow")
@export var countdown_labels: Array[String] = ["3", "2", "1", "开始！"]
@export var countdown_times: Array[float] = [0.7, 0.7, 0.7, 0.5]
@export var star_aps_thresholds: Array[float] = [8.0, 14.0, 22.0]

@export_group("Death")
@export var death_hold_time := 1.0
@export var death_slow_scale := 0.3

@export_group("Positions")
@export var miss_vfx_y := 1100.0
