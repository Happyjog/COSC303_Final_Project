extends Node2D

var hero := EntityData.new()
@onready var player = get_parent()

# Description: Set up the encounter container and connect the player's enemy contact signal.
# Input: Player and contact signal
# Output: Positioned container and connected signal
func _ready() -> void:
	# The top-level encounter node uses room coordinates even though it belongs to the player.
	global_position = Vector2.ZERO
	player.skeleton_touched.connect(_enter_battle)

# Description: Pause movement and starts a battle with the last enemy touched.
# Input: Last enemy touched, player stats, and inventory
# Output: Started battle and paused movement
func _enter_battle() -> void:
	player.set_physics_process(false)
	$Battle.begin(hero, player.last_enemy, $Inventory)

# Description: Resume exploration, remove a defeated enemy, or reload the scene after player defeat.
# Input: Combatants’ remaining HP
# Output: Resumed exploration or reloaded the scene
func _end_battle() -> void:
	if hero.health == 0:
		get_tree().reload_current_scene()
		return
	if player.last_enemy.stats.health == 0:
		player.last_enemy.queue_free()
		player.last_enemy = null
	$Battle.hide()
	player.set_physics_process(true)

# Description: Use opened to update movement and lock battle controls while the inventory is open.
# Input: Whether the inventory is open
# Output: Updated movement and battle controls
func _inventory_toggled(opened: bool) -> void:
	# Closing the bag during combat must keep dungeon movement paused.
	player.set_physics_process(not opened and not $Battle.visible)
	$Battle.set_inventory_open(opened)
