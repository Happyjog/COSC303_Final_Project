extends Node

const Generator = preload("res://scripts/init_dungeon.gd")
const Direction = Generator.Direction
const ENEMY_SCENE := preload("res://scenes/entities/static_enemy.tscn")
const ITEM_SCENE := preload("res://scenes/entities/item_pickup.tscn")
const STAKE_DROP_CHANCE := 0.10

var rooms: Array
var room_items: Dictionary
var transitioning := false
@onready var player: CharacterBody2D = get_parent().get_parent()
@onready var dungeon = player.get_parent()
@onready var tiles := dungeon.get_node_or_null("Room") as TileMapLayer
@onready var curtain: ColorRect = $"../RoomFade/Curtain"

func _ready() -> void:
	if dungeon is Generator:
		_prepare_rooms.call_deferred()

func _prepare_rooms() -> void:
	# The generator's matrix is local to its startup routine. Replay its seed for travel.
	var rng := RandomNumberGenerator.new()
	rng.seed = dungeon.dungeon_seed
	var layout: Dictionary = dungeon.place_rooms(10, 10, rng)
	rooms = dungeon.generate_dungeon_matrix(10, 10, layout, rng)
	for row in rooms:
		for room in row:
			_populate_room(room, rng)
	for row in rooms.size():
		for column in rooms[row].size():
			room_items[Vector2i(row, column)] = _plan_items(rooms[row][column], rng)
	_update_encounters()

func _populate_room(room: Generator.Room, rng: RandomNumberGenerator) -> void:
	if room.type in [Generator.RoomType.START, Generator.RoomType.TREASURE]:
		return
	var cells := _interior_floor(room)
	var count := 2 if room.type == Generator.RoomType.FIGHT else 1
	for i in mini(count, cells.size()):
		var kind := DungeonEnemy.Kind.VAMPIRE
		if room.type != Generator.RoomType.END:
			kind = DungeonEnemy.Kind.SKELETON if rng.randf() < 0.5 else DungeonEnemy.Kind.BLUE_SKELETON
		var cell: Vector2i = cells.pop_at(rng.randi_range(0, cells.size() - 1))
		room.entities.append({"kind": kind, "cell": cell, "stats": null})

func _interior_floor(room: Generator.Room) -> Array[Vector2i]:
	# Keep doorways and decorated tiles clear.
	var cells: Array[Vector2i] = []
	for y in range(3, 9):
		for x in range(4, 12):
			var cell := Vector2i(x, y)
			if room.tile_types[y][x] == 1 and not room.objects.has(cell):
				cells.append(cell)
	return cells

func _plan_items(room: Generator.Room, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var names: Array[String] = []
	match room.type:
		Generator.RoomType.START:
			names = ["Health Potion"]
		Generator.RoomType.TREASURE:
			names = ["Bomb"]
			if rng.randf() < STAKE_DROP_CHANCE:
				names.append("Wooden Stake")
		Generator.RoomType.FIGHT:
			names = ["Health Potion" if rng.randf() < 0.5 else "Bomb"]
		Generator.RoomType.BASIC:
			if rng.randf() < 0.25:
				names = ["Health Potion" if rng.randf() < 0.5 else "Bomb"]
	var cells := _interior_floor(room)
	for enemy in room.entities:
		cells.erase(enemy.cell)
	cells.erase(tiles.local_to_map(tiles.to_local(player.global_position)))
	var entries: Array[Dictionary] = []
	for index in mini(names.size(), cells.size()):
		var cell: Vector2i = cells.pop_at(rng.randi_range(0, cells.size() - 1))
		entries.append({"item": names[index], "cell": cell, "collected": false})
	return entries

func _update_encounters() -> void:
	var room_position := Generator.current_room_vector
	var room: Generator.Room = rooms[room_position.x][room_position.y]
	_load_items(room_items[room_position])
	var enemies := $"../RoomEnemies"
	for old_enemy in enemies.get_children():
		enemies.remove_child(old_enemy)
		old_enemy.queue_free()
	for entry in room.entities:
		var saved_stats: EntityData = entry.stats
		if saved_stats and saved_stats.health == 0:
			continue
		var enemy := ENEMY_SCENE.instantiate() as DungeonEnemy
		enemy.kind = entry.kind
		enemies.add_child(enemy)
		enemy.global_position = tiles.to_global(tiles.map_to_local(entry.cell))
		# The battle updates this same stats object, including when the player flees.
		if saved_stats:
			enemy.stats = saved_stats
		else:
			entry.stats = enemy.stats

func _load_items(entries: Array[Dictionary]) -> void:
	var items := $"../RoomItems"
	for old_item in items.get_children():
		items.remove_child(old_item)
		old_item.queue_free()
	for entry in entries:
		if entry.collected:
			continue
		var pickup := ITEM_SCENE.instantiate()
		pickup.item_name = entry.item
		pickup.collected.connect(func(item_name: String) -> void:
			entry.collected = true
			$"../Inventory".add_item(item_name)
		)
		items.add_child(pickup)
		pickup.global_position = tiles.to_global(tiles.map_to_local(entry.cell))

func _physics_process(_delta: float) -> void:
	if transitioning or rooms.is_empty() or not player.is_physics_processing():
		return
	var pos := player.position
	var door := -1
	if pos.x >= 112 and pos.x <= 144:
		if pos.y <= 32 and player.velocity.y < 0:
			door = Direction.NORTH
		elif pos.y >= 160 and player.velocity.y > 0:
			door = Direction.SOUTH
	if pos.y >= 80 and pos.y <= 112:
		if pos.x <= 32 and player.velocity.x < 0:
			door = Direction.WEST
		elif pos.x >= 224 and player.velocity.x > 0:
			door = Direction.EAST
	var current := Generator.current_room_vector
	if rooms[current.x][current.y].connections.has(door):
		_cross_door(door)

func _cross_door(door: int) -> void:
	transitioning = true
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var inventory = $"../Inventory"
	inventory.process_mode = Node.PROCESS_MODE_DISABLED
	curtain.show()
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 1.0, 0.16)
	await fade.finished
	dungeon.load_room_direction(rooms, door)
	_update_encounters()
	# Room offsets use (row, column). Enter on the opposite side in (x, y).
	var offset: Vector2i = dungeon.get_neighbor_offset(door)
	player.position = Vector2(128 - offset.y * 88, 96 - offset.x * 56)
	player.set("last_enemy", null)
	fade = create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 0.16)
	await fade.finished
	curtain.hide()
	inventory.process_mode = Node.PROCESS_MODE_INHERIT
	player.set_physics_process(true)
	transitioning = false
