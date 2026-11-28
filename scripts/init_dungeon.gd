extends Node2D

var dungeon_seed: int = 0

enum RoomType { START, BASIC, END, FIGHT }
enum Direction { NORTH, EAST, SOUTH, WEST }

const EXTRA_CONNECTION_CHANCE := 0.6

static var current_room_vector: Vector2i

class Room:
	var type: int
	var tile_types: Array
	var array: Array
	var connections: Array[int]
	var entities: Array
	var objects: Dictionary

	func _init(p_type: int) -> void:
		type = p_type
		tile_types = []
		array = []
		connections = []
		entities = []
		objects = {}
		

#--------------------------------------------------
#Direction helpers
#-------------------------------------------------
func get_neighbor_offset(direction: int) -> Vector2i:
	match direction:
		Direction.NORTH:
			return Vector2i(-1, 0)
		Direction.EAST:
			return Vector2i(0, 1)
		Direction.SOUTH:
			return Vector2i(1, 0)
		Direction.WEST:
			return Vector2i(0, -1)

	return Vector2i.ZERO

func get_opposite_direction(direction: int) -> int:
	match direction:
		Direction.NORTH:
			return Direction.SOUTH
		Direction.EAST:
			return Direction.WEST
		Direction.SOUTH:
			return Direction.NORTH
		Direction.WEST:
			return Direction.EAST

	return -1



func connect_rooms(room_a: Room, room_b: Room, direction: int) -> void:
	var opposite := get_opposite_direction(direction)

	if not room_a.connections.has(direction):
		room_a.connections.append(direction)

	if not room_b.connections.has(opposite):
		room_b.connections.append(opposite)

# --------------------------------------------------
# Room generation
# --------------------------------------------------
func generate_room(room_type: int, paths: Array) -> Array:
	var room_map := [
		[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
		[14, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 15],
		[12, 6, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 7, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 5, 13],
		[12, 8, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 9, 13],
		[16, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 17]
	]

	# Add doorways based on room connections.
	for direction in paths:
		match direction:
			Direction.NORTH:
				room_map[2][7] = 1
				room_map[2][8] = 1
				
				room_map[1][7] = 4
				room_map[1][8] = 5
				
				room_map[0][6] = 14
				room_map[0][7] = 4
				room_map[0][8] = 5
				room_map[0][9] = 13
				
			Direction.EAST:
				room_map[5][14] = 1
				room_map[6][14] = 1
				
				room_map[4][15] = 10
				room_map[5][15] = 2
				room_map[6][15] = 3
				room_map[7][15] = 20

			Direction.SOUTH:
				room_map[10][7] = 1
				room_map[10][8] = 1
				
				room_map[11][6] = 18
				room_map[11][7] = 4
				room_map[11][8] = 5
				room_map[11][9] = 20

			Direction.WEST:
				room_map[5][1] = 1
				room_map[6][1] = 1
				
				room_map[4][0] = 10
				room_map[5][0] = 2
				room_map[6][0] = 3
				room_map[7][0] = 18

	# Room-specific modifications.
	match room_type:
		RoomType.START:
			pass
		RoomType.BASIC:
			pass
		RoomType.END:
			pass
		RoomType.FIGHT:
			pass

	return room_map


#Dungeon path generation
func generate_paths( dungeon: Array, rows: int, cols: int, rng: RandomNumberGenerator ) -> void:
	var visited := {}
	var stack: Array[Vector2i] = []
	var start := Vector2i.ZERO

	# Find the starting room.
	for r in range(rows):
		for c in range(cols):
			if dungeon[r][c].type == RoomType.START:
				start = Vector2i(r, c)

	visited[start] = true
	stack.append(start)

	# Randomized depth-first search.
	while not stack.is_empty():
		var current: Vector2i = stack[-1]
		var options: Array[Dictionary] = []

		for direction in range(4):
			var neighbor := current + get_neighbor_offset(direction)

			if neighbor.x < 0 or neighbor.x >= rows:
				continue

			if neighbor.y < 0 or neighbor.y >= cols:
				continue

			if visited.has(neighbor):
				continue

			options.append({
				"position": neighbor,
				"direction": direction
			})

		if options.is_empty():
			stack.pop_back()
			continue

		var choice: Dictionary = options[rng.randi_range(0, options.size() - 1)]
		var next_position: Vector2i = choice["position"]
		var direction: int = choice["direction"]

		connect_rooms(
			dungeon[current.x][current.y],
			dungeon[next_position.x][next_position.y],
			direction
		)

		visited[next_position] = true
		stack.append(next_position)

	# Add optional connections.
	for r in range(rows):
		for c in range(cols):
			var current_room: Room = dungeon[r][c]
			#if current_room.type == RoomType.FIGHT: pass

			if c + 1 < cols:
				if not current_room.connections.has(Direction.EAST):
					if rng.randf() < EXTRA_CONNECTION_CHANCE:
						connect_rooms(
							current_room,
							dungeon[r][c + 1],
							Direction.EAST
						)

			if r + 1 < rows:
				if not current_room.connections.has(Direction.SOUTH):
					if rng.randf() < EXTRA_CONNECTION_CHANCE:
						connect_rooms(
							current_room,
							dungeon[r + 1][c],
							Direction.SOUTH
						)


#--------------------------------------------------
#Dungeon matrix generation
#-------------------------------------------------
func generate_dungeon_matrix( rows: int, cols: int, room_map: Dictionary, rng: RandomNumberGenerator) -> Array:
	var dungeon: Array = []

	# Create rooms.
	for r in range(rows):
		var row: Array = []
		for c in range(cols):
			var room_type: int = room_map.get(
				Vector2i(r, c),
				RoomType.BASIC
			)
			row.append(Room.new(room_type))
		dungeon.append(row)

	# Generate connections.
	generate_paths(dungeon, rows, cols, rng)

	
	# Generate room layouts, then get their exact tiles and store in room object
	for r in range(rows):
		for c in range(cols):
			var room: Room = dungeon[r][c]

			room.tile_types = generate_room(
				room.type,
				room.connections
			)

			# Store exact atlas coordinates.
			room.array = $Room.resolve_layout(
				room.tile_types,
				rng
			)

			# Store exact decorative objects.
			room.objects = $Room/RoomObjects.generate_objects(
				room.tile_types,
				rng
			)
	return dungeon


#--------------------------------------------------
#dungeon rendering
#--------------------------------------------------
func load_room( dungeon: Array, room_position: Vector2i ) -> void:
	var row: int = room_position.x
	var col: int = room_position.y

	# Check that the requested room exists.
	if row < 0 or row >= dungeon.size():
		push_error("Invalid room row: " + str(row))
		return

	if col < 0 or col >= dungeon[row].size():
		push_error("Invalid room column: " + str(col))
		return

	# Get the requested room from the dungeon array.
	var room: Room = dungeon[row][col]

	# Clear the currently displayed room.
	$Room.clear()
	$Room/RoomObjects.clear()

	# Render the new room at the same fixed position.
	$Room.render_room(
		room.array,
		Vector2i.ZERO
	)

	$Room/RoomObjects.render_objects(
		room.objects,
		Vector2i.ZERO
	)

	print("Loaded room: ", room_position)

func load_room_direction ( dungeon: Array, direction : Direction ) -> void:
	var direction_correction: Vector2i
	match direction:
		Direction.NORTH:	direction_correction = Vector2i(0,-1)
		Direction.EAST:		direction_correction = Vector2i(1,0)
		Direction.SOUTH:	direction_correction = Vector2i(0,1)
		Direction.WEST:		direction_correction = Vector2i(-1,0)
		
	current_room_vector += direction_correction
	load_room(dungeon, current_room_vector)

#--------------------------------------------------
#main initialization
#--------------------------------------------------
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dungeon_seed

	print("Dungeon seed: ", rng.seed)

	var room_map := {
		Vector2i(2, 2): RoomType.START,
		Vector2i(0, 0): RoomType.END,
		Vector2i(0, 2): RoomType.FIGHT,
		Vector2i(4, 2): RoomType.FIGHT
	}

	var dungeon := generate_dungeon_matrix(
		10,
		10,
		room_map,
		rng
	)
	
	load_room(dungeon, Vector2i(5,5))

	print("Dungeon generated successfully!")

		
	for r in range(dungeon.size()):
		for c in range(dungeon[r].size()):
			var room: Room = dungeon[r][c]

			print(
				"Room [", r, ", ", c, "] ",
				"Type: ", room.type,
				" Connections: ", room.connections
			)
	
