extends Node2D

var dungeon_seed: int = 0

enum RoomType { START, BASIC, END, FIGHT, TREASURE }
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

#BFS search algorithm to find the fastest route to the exit, and returns the first move to be made or -1 if the player is already in the end 
func get_fastest_direction_to_end( dungeon: Array, start_position: Vector2i ) -> int:
	var rows: int = dungeon.size()

	if rows == 0:
		return -1

	var cols: int = dungeon[0].size()

	# Find the END room.
	var end_position := Vector2i(-1, -1)

	for r in range(rows):
		for c in range(cols):
			var room: Room = dungeon[r][c]

			if room.type == RoomType.END:
				end_position = Vector2i(r, c)
				break

		if end_position != Vector2i(-1, -1):
			break

	if end_position == Vector2i(-1, -1):
		push_error("No END room found!")
		return -1

	# Already at the end.
	if start_position == end_position:
		return -1

	# BFS queue.
	var queue: Array[Vector2i] = []
	var queue_index := 0

	# Stores the previous room visited for each position.
	var parent: Dictionary = {}

	queue.append(start_position)

	# Mark the starting room as visited.
	parent[start_position] = start_position

	var found_end := false

	# BFS traversal.
	while queue_index < queue.size():

		var current: Vector2i = queue[queue_index]
		queue_index += 1

		# Stop once the end room is reached.
		if current == end_position:
			found_end = true
			break

		var current_room: Room = dungeon[current.x][current.y]

		# Explore connected rooms.
		for direction in current_room.connections:

			var neighbor: Vector2i = (
				current + get_neighbor_offset(direction)
			)

			# Check dungeon boundaries.
			if neighbor.x < 0 or neighbor.x >= rows:
				continue

			if neighbor.y < 0 or neighbor.y >= cols:
				continue

			# Skip already visited rooms.
			if parent.has(neighbor):
				continue

			# Record how we reached this room.
			parent[neighbor] = current

			queue.append(neighbor)

	if not found_end:
		print("No route to the END room found.")
		return -1

	# Reconstruct the shortest path backwards.
	var path: Array[Vector2i] = []
	var current_position := end_position

	while current_position != start_position:
		path.push_front(current_position)

		current_position = parent[current_position]

	# The first room in the path is the next room to enter.
	var next_position: Vector2i = path[0]

	# Convert the next position into a direction.
	for direction in range(4):

		if start_position + get_neighbor_offset(direction) == next_position:
			return direction

	return -1

#Direction helpers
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

#Connecting two rooms together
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
	# Room-specific layouts.
	match room_type:
		RoomType.BASIC:
			pass
		
		RoomType.START, RoomType.END:		# Decorative pattern around the center.
			for x in range(5, 11):
				room_map[4][x] = 10
				room_map[5][x] = 2
				room_map[8][x] = 10
				room_map[9][x] = 2

		RoomType.END:	# Create a special central chamber.
			pass

		RoomType.FIGHT:
			# Create four stone pillars in the arena.
			room_map[4][5] = 10
			room_map[5][5] = 2
			room_map[4][10] = 10
			room_map[5][10] = 2
			room_map[8][5] = 10
			room_map[9][5] = 2
			room_map[8][10] = 10
			room_map[9][10] = 2


		RoomType.TREASURE:
			# Clear the entire room.
			for y in range(12):
				for x in range(16):
					room_map[y][x] = 0

			var vertical := (
				paths.has(Direction.NORTH)
				or paths.has(Direction.SOUTH)
			)

			var horizontal := (
				paths.has(Direction.EAST)
				or paths.has(Direction.WEST)
			)

			# Vertical hallway.
			if vertical:
				for y in range(12):
					for x in range(6, 10):
						room_map[y][x] = 1

				for y in range(1, 11):
					room_map[y][5] = 12
					room_map[y][10] = 13

			# Horizontal hallway.
			if horizontal:
				for y in range(4, 8):
					for x in range(16):
						room_map[y][x] = 1

				for x in range(1, 15):
					room_map[3][x] = 10
					room_map[8][x] = 11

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

func load_room_direction ( dungeon: Array, direction: Direction ) -> void:
	var direction_correction: Vector2i
	match direction:
		Direction.NORTH:	direction_correction = Vector2i(0,-1)
		Direction.EAST:		direction_correction = Vector2i(1,0)
		Direction.SOUTH:	direction_correction = Vector2i(0,1)
		Direction.WEST:		direction_correction = Vector2i(-1,0)
		
	current_room_vector += direction_correction
	load_room(dungeon, current_room_vector)

func place_rooms(rows: int, cols: int, rng: RandomNumberGenerator) -> Dictionary:
	var room_map := {}

	#create every possible grid position
	var available_positions: Array[Vector2i] = []

	for r in range(rows):
		for c in range(cols):
			available_positions.append(Vector2i(r, c))

	#pick a random starting room
	var start_position: Vector2i = available_positions[
		rng.randi_range(0, available_positions.size() - 1)
	]

	room_map[start_position] = RoomType.START
	available_positions.erase(start_position)

	#pick a finish room at least 8 grid steps away
	var finish_candidates: Array[Vector2i] = []

	for position in available_positions:
		var distance: int = (
			abs(position.x - start_position.x)
			+ abs(position.y - start_position.y)
		)

		if distance >= 8:
			finish_candidates.append(position)

	var finish_position: Vector2i = finish_candidates[
		rng.randi_range(0, finish_candidates.size() - 1)
	]

	room_map[finish_position] = RoomType.END
	available_positions.erase(finish_position)

	# Randomly place the treasure room.
	var treasure_position: Vector2i = available_positions[
		rng.randi_range(0, available_positions.size() - 1)
	]

	room_map[treasure_position] = RoomType.TREASURE
	available_positions.erase(treasure_position)

	# Randomly place two fight rooms.
	for i in range(2):
		var fight_position: Vector2i = available_positions[
			rng.randi_range(0, available_positions.size() - 1)
		]

		room_map[fight_position] = RoomType.FIGHT
		available_positions.erase(fight_position)
		
	return room_map


#--------------------------------------------------
#main initialization
#--------------------------------------------------
func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dungeon_seed

	print("Dungeon seed: ", rng.seed)

	var rows := 3
	var cols := 10

	var room_map = place_rooms(rows, cols, rng)
	
	# Generate the dungeon.
	var dungeon := generate_dungeon_matrix(
		rows,
		cols,
		room_map,
		rng
	)
	
	#find start room
	var start_pos : Vector2i
	for r in range(0,rows):
		for c in range(0,cols):
			if dungeon[r][c].type == RoomType.START:
				start_pos = Vector2i(r,c)
				break

	#Start the player in the randomized start room
	current_room_vector = start_pos
	load_room(dungeon, start_pos)

	print("Dungeon generated successfully!")

	for r in range(dungeon.size()):
		for c in range(dungeon[r].size()):
			var room: Room = dungeon[r][c]

			print(
				"Room [", r, ", ", c, "] ",
				"Type: ", room.type,
				" Connections: ", room.connections
			)
