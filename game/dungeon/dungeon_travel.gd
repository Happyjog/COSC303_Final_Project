extends Node

const Generator = preload("res://scripts/init_dungeon.gd")
const Direction = Generator.Direction
const ENEMY_SCENE := preload("res://game/actors/dungeon_enemy.tscn")
const ITEM_SCENE := preload("res://game/items/item_pickup.tscn")

var rooms: Array
var exit_room := Vector2i(-1, -1)
var room_items: Dictionary
var transitioning := false
@onready var player: CharacterBody2D = get_parent().get_parent()
@onready var dungeon = player.get_parent()
@onready var tiles := dungeon.get_node_or_null("Room") as TileMapLayer
@onready var curtain: ColorRect = $"../RoomFade/Curtain"

# Description: Schedule room preparation when the player belongs to a generated dungeon.
# Input: Parent dungeon node
# Output: Deferred room setup
func _ready() -> void:
	if dungeon is Generator:
		# The parent dungeon finishes its own setup after the player is ready.
		_prepare_rooms.call_deferred()

# Description: Recreate the seeded room matrix and fill it with encounter and item plans.
# Input: Dungeon seed
# Output: Room matrix and encounter plans
func _prepare_rooms() -> void:
	# The generator's matrix is local to its startup routine. Replay its seed for travel.
	var rng := RandomNumberGenerator.new()
	rng.seed = dungeon.dungeon_seed
	var layout: Dictionary = dungeon.place_rooms(10, 10, rng)
	rooms = dungeon.generate_dungeon_matrix(10, 10, layout, rng)
	for row in rooms:
		for room in row:
			_populate_room(room, rng)
	# Plan loot after enemies so pickups can avoid occupied tiles.
	for row in rooms.size():
		for column in rooms[row].size():
			if rooms[row][column].type == Generator.RoomType.END:
				exit_room = Vector2i(row, column)
			room_items[Vector2i(row, column)] = _plan_items(rooms[row][column], rng)
	_update_encounters()

# Description: Use the seeded rng to add enemy records to room.
# Input: Room and seeded random generator
# Output: Enemy records added to the room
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

# Description: Return the undecorated interior floor cells of room for spawn placement.
# Input: Room tiles and decorations
# Output: Array of eligible floor cells
func _interior_floor(room: Generator.Room) -> Array[Vector2i]:
	# Keep doorways and decorated tiles clear.
	var cells: Array[Vector2i] = []
	for y in range(3, 9):
		for x in range(4, 12):
			var cell := Vector2i(x, y)
			if room.tile_types[y][x] == 1 and not room.objects.has(cell):
				cells.append(cell)
	return cells

# Description: Use room and the seeded rng to return pickup records with positions and collection state.
# Input: Room and seeded random generator
# Output: Array of pickup records
func _plan_items(room: Generator.Room, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var names: Array[String] = []
	match room.type:
		Generator.RoomType.START:
			names = ["Health Potion", "Magic Compass", "Wooden Stake"]
		Generator.RoomType.TREASURE:
			names = ["Bomb"]
		Generator.RoomType.FIGHT:
			names = ["Health Potion" if rng.randf() < 0.5 else "Bomb"]
		Generator.RoomType.BASIC:
			if rng.randf() < 0.25:
				names = ["Health Potion" if rng.randf() < 0.5 else "Bomb"]
	var cells := _interior_floor(room)
	for enemy in room.entities:
		cells.erase(enemy.cell)
	# Exclude the player's starting tile so a pickup requires stepping onto it.
	cells.erase(tiles.local_to_map(tiles.to_local(player.global_position)))
	var entries: Array[Dictionary] = []
	for index in mini(names.size(), cells.size()):
		var cell: Vector2i = cells.pop_at(rng.randi_range(0, cells.size() - 1))
		entries.append({"item": names[index], "cell": cell, "collected": false})
	return entries

# Description: Replace the active room's pickups and enemies and refresh the compass.
# Input: Current room and saved encounter state
# Output: Active pickups, enemies, and compass arrow
func _update_encounters() -> void:
	var room_position := Generator.current_room_vector
	var room: Generator.Room = rooms[room_position.x][room_position.y]
	_load_items(room_items[room_position])
	_update_compass()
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

# Description: Create pickups for uncollected entries and connect them to the inventory.
# Input: Pickup records
# Output: Pickup nodes wired to the inventory
func _load_items(entries: Array[Dictionary]) -> void:
	var items := $"../RoomItems"
	for old_item in items.get_children():
		items.remove_child(old_item)
		old_item.queue_free()
	for entry in entries:
		if entry.collected:
			continue
		_spawn_item(entry)

# Description: Leave a potion or bomb on the defeated enemy's tile.
# Input: Defeated enemy node
# Output: Pickup saved in the current room and placed on its floor
func drop_enemy_item(enemy: DungeonEnemy) -> void:
	if rooms.is_empty():
		return
	var cell := tiles.local_to_map(tiles.to_local(enemy.global_position))
	var item_name := "Health Potion" if randf() < 0.5 else "Bomb"
	var entry := {"item": item_name, "cell": cell, "collected": false}
	# Save the drop with the room so leaving before collecting it does not erase it.
	room_items[Generator.current_room_vector].append(entry)
	_spawn_item(entry)

# Description: Place a pickup and link its collection to the saved room entry.
# Input: Pickup record with an item name, tile, and collection state
# Output: Pickup node that adds the item to inventory when collected
func _spawn_item(entry: Dictionary) -> void:
	var pickup := ITEM_SCENE.instantiate()
	pickup.item_name = entry.item
	pickup.collected.connect(func(item_name: String) -> void:
		# Keep collection state in the room plan after the pickup node disappears.
		entry.collected = true
		$"../Inventory".add_item(item_name)
		if item_name == "Magic Compass":
			_update_compass()
	)
	$"../RoomItems".add_child(pickup)
	pickup.global_position = tiles.to_global(tiles.map_to_local(entry.cell))

# Description: Use the current room and exit to position the arrow, if the player has the compass and a route exists.
# Input: Compass ownership, current room, and exit
# Output: Positioned arrow or hidden arrow
func _update_compass() -> void:
	var arrow: Polygon2D = $"../CompassArrow"
	arrow.hide()
	if $"../Inventory".quantities["Magic Compass"] == 0:
		return
	var current := Generator.current_room_vector
	var path: Array[Vector2i] = dungeon.bfs_search(rooms, current, exit_room)
	# BFS returns an empty path if unreachable, or just this room at the exit.
	if path.size() < 2:
		return
	# The matrix uses (row, column), while the doorway uses (x, y).
	var step := path[1] - current
	var heading := Vector2(step.y, step.x)
	arrow.position = Vector2(128, 96) + heading * Vector2(96, 64)
	arrow.rotation = heading.angle()
	arrow.show()

# Description: Check movement and room connections for a doorway crossing. The frame delta is unused.
# Input: Player position, velocity, and room connections
# Output: Started transition if a door was crossed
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
	# Crossing the edge only counts when the room graph has a door on that side.
	if rooms[current.x][current.y].connections.has(door):
		_cross_door(door)

# Description: Fade out, load the room in door direction, and fade in at the opposite entrance.
# Input: Door direction
# Output: Loaded room and repositioned player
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
	# Swap the tiles and encounters while the screen is fully dark.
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
