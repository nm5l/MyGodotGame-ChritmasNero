class_name ItemData
extends Resource

const RARITY_COMMON := "common"
const RARITY_UNCOMMON := "uncommon"
const RARITY_RARE := "rare"
const RARITY_EPIC := "epic"

@export var id: StringName = &""
@export var display_name := ""
@export_enum("common", "uncommon", "rare", "epic") var rarity := "common"
@export var texture: Texture2D
@export var score := 0
@export var weight := 1.0
@export var target_size := Vector2(48, 48)
@export var color := Color.WHITE
@export var is_bomb := false
@export var heal_hp := 0
@export var grant_energy := 0
