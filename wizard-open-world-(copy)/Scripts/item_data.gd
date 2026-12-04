class_name ItemData
extends Resource

enum Kind { WOOD, STONE, CRYSTAL, HEALTH, MISC }

@export var display_name := "Item"
@export var kind: Kind = Kind.MISC
@export var color := Color.WHITE ## Tint of the pickup in the world
@export var wand_material: WandMaterial ## Wood and stone items only
@export var crystal_tier: WandMaterial.Tier = WandMaterial.Tier.COMMON ## Crystals only
@export var heal_amount := 25.0 ## Health items only
