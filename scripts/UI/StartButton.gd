extends Button

const mainScenePath = "res://main.tscn"


func _on_start_button_press() -> void: #load main scene and pass the seed
	var seed_value = $"../TextureRect/SeedInput".get_seed()

	var main_scene = load(mainScenePath).instantiate()

	main_scene.dungeon_seed = seed_value

	get_tree().root.add_child(main_scene)
	get_tree().current_scene.queue_free()
	get_tree().current_scene = main_scene
	

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pressed.connect(_on_start_button_press)
	pass # Replace with function body.
