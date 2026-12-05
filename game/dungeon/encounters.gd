extends Node2D

const RUN_RESULT := preload("res://game/dungeon/run_result.tscn")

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

# Description: Resume exploration after a normal fight or open the result screen.
# Input: Combatants’ remaining HP
# Output: Resumed exploration or a Victory or Defeat screen
func _end_battle() -> void:
	if hero.health == 0:
		_show_result(false)
		return
	if player.last_enemy.stats.health == 0:
		var won: bool = player.last_enemy.kind == DungeonEnemy.Kind.VAMPIRE
		$Travel.drop_enemy_item(player.last_enemy)
		player.last_enemy.queue_free()
		player.last_enemy = null
		if won:
			_show_result(true)
			return
	$Battle.hide()
	player.set_physics_process(not $Inventory/Toggle.button_pressed)

# Description: Open the result screen with the original dungeon seed.
# Input: Whether the player won
# Output: Result scene configured for this run
func _show_result(won: bool) -> void:
	var result = RUN_RESULT.instantiate()
	result.won = won
	result.run_seed = player.get_parent().get("dungeon_seed")
	get_tree().change_scene_to_node(result)

# Description: Use opened to update movement and lock battle controls while the inventory is open.
# Input: Whether the inventory is open
# Output: Updated movement and battle controls
func _inventory_toggled(opened: bool) -> void:
	# Closing the bag during combat must keep dungeon movement paused.
	player.set_physics_process(not opened and not $Battle.visible)
	$Battle.set_inventory_open(opened)
