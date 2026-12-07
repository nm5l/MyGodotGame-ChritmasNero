extends Node2D

@export_group("Dim")
@export var dim_color := Color(0.02, 0.05, 0.1, 0.35)

@export_group("Stage Tint")
@export var mid_stage_tint := Color(0.94, 0.98, 1.06)
@export var late_stage_tint := Color(0.9, 0.94, 1.1)
@export var final_stage_tint := Color(1.03, 1.0, 0.95)

@onready var dim_overlay: ColorRect = $DimOverlay

func _ready() -> void:
	z_index = -100
	dim_overlay.color = dim_color

func set_stage(index: int) -> void:
	var tint := Color(1, 1, 1)
	if index >= 3:
		tint = mid_stage_tint
	if index >= 6:
		tint = late_stage_tint
	if index >= 8:
		tint = final_stage_tint
	modulate = tint
