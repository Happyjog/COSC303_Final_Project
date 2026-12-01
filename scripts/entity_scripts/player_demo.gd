extends Node2D

var hero := EntityData.new()
@onready var player = get_parent()

func _ready() -> void:
	# The top-level encounter node uses room coordinates even though it belongs to the player.
	global_position = Vector2.ZERO
	player.skeleton_touched.connect(_enter_battle)

func _enter_battle() -> void:
	player.set_physics_process(false)
	$Battle.begin(hero, player.last_enemy, $Inventory)

func _end_battle() -> void:
	if hero.health == 0:
		get_tree().reload_current_scene()
		return
	if player.last_enemy.stats.health == 0:
		player.last_enemy.queue_free()
		player.last_enemy = null
	$Battle.hide()
	player.set_physics_process(true)

func _inventory_toggled(opened: bool) -> void:
	# Closing the bag during combat must keep dungeon movement paused.
	player.set_physics_process(not opened and not $Battle.visible)
	$Battle.set_inventory_open(opened)
