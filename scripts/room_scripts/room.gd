extends TileMapLayer

@export var source_id: int = 1

#Atlas coordinates for floor and wall tile components
const TILE_COORDS = {
	"OUTSIDE": Vector2i(8,7),
	"WALL": {
		"TOP_LEFT": [Vector2i(0, 0)],
		"TOP_RIGHT": [Vector2i(5, 0)],
		"BOTTOM_LEFT": [Vector2i(0, 4)],
		"BOTTOM_RIGHT": [Vector2i(5, 4)],
		"TOP": [
			Vector2i(1, 0),
			Vector2i(2, 0),
			Vector2i(3, 0),
			Vector2i(4, 0)
		],
		"BOTTOM": [
			Vector2i(1, 4),
			Vector2i(2, 4),
			Vector2i(3, 4),
			Vector2i(4, 4)
		],
		"LEFT": [
			Vector2i(0, 1),
			Vector2i(0, 2),
			Vector2i(0, 3)
		],
		"RIGHT": [
			Vector2i(5, 1),
			Vector2i(5, 2),
			Vector2i(5, 3)
		],
		"CORNER_RIGHT": [Vector2i(3,5)],
		"CORNER_LEFT": [Vector2i(0,5)],
		"CORNER_BOTTOM_LEFT": [Vector2i(4,5)],
		"CORNER_BOTTOM_RIGHT": [Vector2i(5,5)]
	},
	"FLOOR": {
		"TILE": [
			Vector2i(6,0),
			Vector2i(7,0),
			Vector2i(8,0),
			Vector2i(9,0),
			Vector2i(6,1),
			Vector2i(7,1),
			Vector2i(8,1),
			Vector2i(9,1),
			Vector2i(6,2),
			Vector2i(7,2),
			Vector2i(8,2),
			Vector2i(9,2)
		],
		"TOP_LEFT": [Vector2i(1,1)],
		"TOP_RIGHT": [Vector2i(4,1)],
		"BOTTOM_LEFT": [Vector2i(1,3)],
		"BOTTOM_RIGHT": [Vector2i(4,3)],
		"TOP": [Vector2i(2,1), Vector2i(3,1)],
		"BOTTOM": [Vector2i(2,3), Vector2i(3,3)],
		"LEFT": [Vector2i(1,2)],
		"RIGHT": [Vector2i(4,2)]
	}
}

# Returns a random atlas coordinate from a list.
func get_random_tile_coord(coords: Array, rng: RandomNumberGenerator) -> Vector2i:
	return coords[rng.randi_range(0, coords.size() - 1)]

# randomly chooses a room tile type from its atlas coordinate.
func get_tile_coord( tile_type: int, rng: RandomNumberGenerator) -> Vector2i:
	match tile_type:
		0: return TILE_COORDS["OUTSIDE"]

		1: return get_random_tile_coord(TILE_COORDS["FLOOR"]["TILE"], rng)
		2: return get_random_tile_coord(TILE_COORDS["FLOOR"]["TOP"], rng)
		3: return get_random_tile_coord(TILE_COORDS["FLOOR"]["BOTTOM"], rng)
		4: return TILE_COORDS["FLOOR"]["LEFT"][0]
		5: return TILE_COORDS["FLOOR"]["RIGHT"][0]
		6: return TILE_COORDS["FLOOR"]["TOP_LEFT"][0]
		7: return TILE_COORDS["FLOOR"]["TOP_RIGHT"][0]
		8: return TILE_COORDS["FLOOR"]["BOTTOM_LEFT"][0]
		9: return TILE_COORDS["FLOOR"]["BOTTOM_RIGHT"][0]

		10: return get_random_tile_coord(TILE_COORDS["WALL"]["TOP"], rng)
		11: return get_random_tile_coord(TILE_COORDS["WALL"]["BOTTOM"], rng)
		12: return get_random_tile_coord(TILE_COORDS["WALL"]["LEFT"], rng)
		13: return get_random_tile_coord(TILE_COORDS["WALL"]["RIGHT"], rng)

		14: return TILE_COORDS["WALL"]["TOP_LEFT"][0]
		15: return TILE_COORDS["WALL"]["TOP_RIGHT"][0]
		16: return TILE_COORDS["WALL"]["BOTTOM_LEFT"][0]
		17: return TILE_COORDS["WALL"]["BOTTOM_RIGHT"][0]
		18: return TILE_COORDS["WALL"]["CORNER_RIGHT"][0]
		19: return TILE_COORDS["WALL"]["CORNER_BOTTOM_RIGHT"][0]
		20: return TILE_COORDS["WALL"]["CORNER_LEFT"][0]
		21: return TILE_COORDS["WALL"]["CORNER_BOTTOM_LEFT"][0]

	push_error("Invalid room tile type: " + str(tile_type))
	return TILE_COORDS["OUTSIDE"]


# Converts an abstract room layout into exact atlas coordinates.
# The returned array is stored in the Room object.
func resolve_layout(
	layout: Array,
	rng: RandomNumberGenerator
) -> Array:
	var resolved_layout: Array = []

	for row in layout:
		var resolved_row: Array = []

		for tile_type in row:
			resolved_row.append(
				get_tile_coord(tile_type, rng)
			)

		resolved_layout.append(resolved_row)

	return resolved_layout


# Renders a room using already-selected atlas coordinates.
# This function does not use randomness.
func render_room(
	layout: Array,
	origin: Vector2i
) -> void:
	for y in range(layout.size()):
		for x in range(layout[y].size()):
			var atlas_coord: Vector2i = layout[y][x]

			set_cell(
				origin + Vector2i(x, y),
				source_id,
				atlas_coord
			)
