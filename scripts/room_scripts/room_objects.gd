extends TileMapLayer

@export var source_id: int = 0

const tile_chance = 0.03

#Atlas coordinates for decorative objects
const TEXTURE_TILES = {
	"FLOOR": [
		Vector2i(8, 6),
		Vector2i(7, 7),
		Vector2i(9, 5),
		Vector2i(9, 4),
		Vector2i(5, 8)
	],
	"TOP_WALL": [
		Vector2i(0, 9),
		Vector2i(2, 9)
	],
	"LEFT_FLOOR": [
		Vector2i(1, 9)
	],
	"TOP_LEFT_FLOOR": [
		Vector2i(4, 6)
	],
	"BOTTOM_FLOOR": [
		Vector2i(3,9),
		Vector2i(4,9),
		Vector2i(5,9),
		Vector2i(6,9)
	]
}


#creates an object entry containing its atlas coordinate and optional flip transformations
func create_object(
	atlas_coord: Vector2i,
	flip_h: bool = false,
	flip_v: bool = false
) -> Dictionary:

	return {
		"atlas": atlas_coord,
		"flip_h": flip_h,
		"flip_v": flip_v
	}


#returns a random atlas coordinate from an array
func get_random_tile_coord( coords: Array, rng: RandomNumberGenerator ) -> Vector2i:
	return coords[rng.randi_range(0, coords.size() - 1)]


#creates and returns the room's decorative objects
#dictionary keys are local room coordinates
#dictionary values contain atlas coordinates and flip flags
func generate_objects( layout: Array, rng: RandomNumberGenerator ) -> Dictionary:
	var objects: Dictionary = {}

	for y in range(layout.size()):
		for x in range(layout[y].size()):

			var tile_type: int = layout[y][x]
			var item: Dictionary = {}

			match tile_type:

				1: #floor
					if rng.randf() < tile_chance:
						var atlas_coord = get_random_tile_coord(
							TEXTURE_TILES["FLOOR"],
							rng
						)
						item = create_object(atlas_coord)

				6: # Top left floor corner
					if rng.randf() < tile_chance:
						item = create_object(
							TEXTURE_TILES["TOP_LEFT_FLOOR"][0]
						)

				7: # Top right floor corner
					if rng.randf() < tile_chance:
						item = create_object(
							TEXTURE_TILES["TOP_LEFT_FLOOR"][0],
							true
						)

				10: # Top wall
					if rng.randf() < tile_chance:
						var atlas_coord = get_random_tile_coord(
							TEXTURE_TILES["TOP_WALL"],
							rng
						)
						item = create_object(atlas_coord)

				4: # Left floor edge
					if rng.randf() < tile_chance:
						item = create_object(
							TEXTURE_TILES["LEFT_FLOOR"][0]
						)

				5: # Right floor edge
					if rng.randf() < tile_chance:
						item = create_object(
							TEXTURE_TILES["LEFT_FLOOR"][0],
							true
						)

			if not item.is_empty():
				objects[Vector2i(x, y)] = item

	return objects


#renders previously generated objects given tile atlas array
#no random choices are made here
func render_objects( objects: Dictionary, origin: Vector2i ) -> void:
	for local_position in objects:
		var item: Dictionary = objects[local_position]
		var atlas_coord: Vector2i = item["atlas"]
		var flip_h: bool = item.get("flip_h", false)
		var flip_v: bool = item.get("flip_v", false)

		var alternative_tile: int = 0

		if flip_h:
			alternative_tile |= TileSetAtlasSource.TRANSFORM_FLIP_H

		if flip_v:
			alternative_tile |= TileSetAtlasSource.TRANSFORM_FLIP_V

		set_cell(
			origin + local_position,
			source_id,
			atlas_coord,
			alternative_tile
		)
