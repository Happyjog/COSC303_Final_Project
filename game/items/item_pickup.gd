extends Area2D

signal collected(item_name: String)

@export_enum("Health Potion", "Bomb", "Wooden Stake", "Magic Compass") var item_name: String = "Health Potion"

# Description: Choose a sprite and connects the overlap signal.
# Input: Configured item name
# Output: Pickup sprite and signal connection
func _ready() -> void:
	if item_name in ["Bomb", "Wooden Stake", "Magic Compass"]:
		$Sprite.texture = preload("res://assets/2D Pixel Dungeon Asset Pack/items and trap_animation/mini_chest/mini_chest_1.png")
	body_entered.connect(_on_body_entered)

# Description: If body is the player, emit collected with the item name and queue the pickup for removal.
# Input: Overlapping body
# Output: Collection signal and queued removal on player contact
func _on_body_entered(body: Node2D) -> void:
	# Godot removes the pickup at frame end. Only the first overlap should award it.
	if body.is_in_group("player") and not is_queued_for_deletion():
		queue_free()
		collected.emit(item_name)
