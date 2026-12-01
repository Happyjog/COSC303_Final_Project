extends Node2D

var hero := EntityData.new()
@onready var player = $Dungeon/Player

func _enter_battle() -> void:
	player.set_physics_process(false)
	$Battle.begin(hero, player.last_skeleton.stats, $Inventory)

func _end_battle() -> void:
	if hero.health == 0:
		get_tree().reload_current_scene()
		return
	if player.last_skeleton.stats.health == 0:
		player.last_skeleton.queue_free()
		player.last_skeleton = null
	$Battle.hide()
	player.set_physics_process(true)

func _inventory_toggled(opened: bool) -> void:
	player.set_physics_process(not opened and not $Battle.visible)
	$Battle.set_inventory_open(opened)
