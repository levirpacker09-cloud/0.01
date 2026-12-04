class_name WandMaterial
extends Resource

enum Stat { DAMAGE, COOLDOWN, LENGTH }
enum Tier { NONE, COMMON, UNCOMMON, RARE, LEGENDARY }

const TIER_BOOST := {
	Tier.NONE: 1.0,
	Tier.COMMON: 1.15,
	Tier.UNCOMMON: 1.3,
	Tier.RARE: 1.5,
	Tier.LEGENDARY: 2.0,
}
const RANGE_PER_LENGTH := 20.0 ## Meters of reach per 1.0 of wand length
const MIN_LENGTH := 0.3
const MAX_LENGTH := 3.0

@export var display_name := "Birch"
@export var is_wood := true ## Wood can be carved to any length, stone can't
@export var base_damage := 10.0
@export var base_cooldown := 0.5
@export var base_length := 1.0 ## Stone is always this length
@export var affinity: Stat = Stat.LENGTH ## Stat that infusion boosts
@export var drawback: Stat = Stat.COOLDOWN ## Stat this material is worse at
@export_range(0.3, 1.0, 0.05) var drawback_strength := 0.8 ## Lower = harsher


static func _apply(stats: Dictionary, stat: Stat, mult: float) -> void:
	match stat:
		Stat.DAMAGE:
			stats.damage *= mult
		Stat.COOLDOWN:
			stats.cooldown /= mult # lower cooldown is better
		Stat.LENGTH:
			stats.reach *= mult


static func combine(wood: WandMaterial, stone: WandMaterial, carve_length: float, tier: Tier) -> Dictionary:
	var parts: Array[WandMaterial] = []
	if wood:
		parts.append(wood)
	if stone:
		parts.append(stone)
	if parts.is_empty():
		return {}

	# Base stats are the average of both materials
	var damage := 0.0
	var cooldown := 0.0
	var base_len := 0.0
	for p in parts:
		damage += p.base_damage
		cooldown += p.base_cooldown
		base_len += p.base_length
	damage /= parts.size()
	cooldown /= parts.size()
	base_len /= parts.size()

	# Length: wood is carved, stone is fixed, a combined wand averages the two
	var length := 0.0
	if wood and stone:
		length = (clampf(carve_length, MIN_LENGTH, MAX_LENGTH) + stone.base_length) / 2.0
	elif wood:
		length = clampf(carve_length, MIN_LENGTH, MAX_LENGTH)
	else:
		length = stone.base_length

	damage /= pow(length / base_len, 0.7)
	var stats := {"damage": damage, "cooldown": cooldown, "reach": length * RANGE_PER_LENGTH}

	# Infusion boosts every affinity, and every drawback still applies
	var boost: float = TIER_BOOST[tier]
	for p in parts:
		_apply(stats, p.affinity, boost)
		_apply(stats, p.drawback, p.drawback_strength)

	return {
		"damage": stats.damage,
		"cooldown": stats.cooldown,
		"range": stats.reach,
		"length": length,
	}
