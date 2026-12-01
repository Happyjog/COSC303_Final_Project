class_name DungeonEnemy
extends StaticBody2D

enum Kind { SKELETON, BLUE_SKELETON, VAMPIRE }
@export var kind := Kind.SKELETON
var display_name := "Skeleton"
var regeneration := 0
@onready var sprite: Sprite2D = $Sprite

var stats := EntityData.new(75, 15)

# Description: Use the configured enemy kind to set its sprite, combat stats, and regeneration.
# Input: Configured enemy kind
# Output: Sprite, stats, and regeneration settings
func _ready() -> void:
	match kind:
		Kind.BLUE_SKELETON:
			display_name = "Blue Skeleton"
			# Use the slime's stats from the original C++ game.
			stats = EntityData.new(30, 5)
			sprite.texture = preload("res://assets/2D Pixel Dungeon Asset Pack/Character_animation/monsters_idle/skull/v2/skull_v2_1.png")
		Kind.VAMPIRE:
			display_name = "Vampire"
			stats = EntityData.new(145, 23)
			regeneration = 5
			sprite.texture = preload("res://assets/2D Pixel Dungeon Asset Pack/Character_animation/monsters_idle/vampire/v1/vampire_v1_1.png")
			sprite.scale = Vector2.ONE * 1.55
