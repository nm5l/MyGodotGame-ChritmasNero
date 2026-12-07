class_name ItemTable
extends Resource

@export var gifts: Array[ItemData] = []
@export var bomb: ItemData
@export var special_drops: Array[ItemData] = []

func roll_gift(rng: RandomNumberGenerator, rare_multiplier: float) -> ItemData:
	if gifts.is_empty():
		return null
	var total := 0.0
	var weights: PackedFloat32Array = []
	for gift in gifts:
		var weight := gift.weight
		if gift.rarity != ItemData.RARITY_COMMON:
			weight *= rare_multiplier
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return gifts[0]
	var pick := rng.randf() * total
	for i in range(gifts.size()):
		pick -= weights[i]
		if pick <= 0.0:
			return gifts[i]
	return gifts[gifts.size() - 1]
