extends TileMapLayer

@export var source_id: int = 0

# Atlas coordinates for items
const TEXTURE_TILES = {
	"FLOOR": [
		Vector2i(8,6),
		Vector2i(7, 7),
		Vector2i(9,5),
		Vector2i(9,4),
		Vector2i(5,8)
	],
	"TOP_WALL": [
		Vector2i(0,9),
		Vector2i(2,9)
	],
	"LEFT_FLOOR": [
		Vector2i(1,9)
	],
	"TOP_LEFT_FLOOR": [
		Vector2i(4,6)
	]
}


# Creates and returns the room's decorative objects.
# Dictionary keys are local room coordinates.
# Dictionary values are exact atlas coordinates.
func generate_objects( layout: Array, rng: RandomNumberGenerator ) -> Dictionary:
	var objects: Dictionary = {}

	for y in range(layout.size()):
		for x in range(layout[y].size()):
			var tile_type: int = layout[y][x]
			var item = null

			match tile_type:
				1: # Interior floor
					if rng.randf() < 0.04:
						item = TEXTURE_TILES["FLOOR"][
							rng.randi_range(
								0,
								TEXTURE_TILES["FLOOR"].size() - 1
							)
						]

				6: # Top-left floor corner
					if rng.randf() < 0.04:
						item = TEXTURE_TILES["TOP_LEFT_FLOOR"][0]

				10: # Top wall
					if rng.randf() < 0.04:
						item = TEXTURE_TILES["TOP_WALL"][
							rng.randi_range(
								0,
								TEXTURE_TILES["TOP_WALL"].size() - 1
							)
						]

				4, 5: # Left or right floor edge
					if rng.randf() < 0.04:
						item = TEXTURE_TILES["LEFT_FLOOR"][0]

			if item != null:
				objects[Vector2i(x, y)] = item

	return objects


# Renders previously generated objects.
# No random choices are made here.
func render_objects(
	objects: Dictionary,
	origin: Vector2i
) -> void:
	for local_position in objects:
		var atlas_coord: Vector2i = objects[local_position]

		set_cell(
			origin + local_position,
			source_id,
			atlas_coord
		)
