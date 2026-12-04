extends Button

const mainScenePath = "res://main.tscn"

@onready var button_sound: AudioStreamPlayer = $ButtonSound

func _on_start_button_press() -> void: #load main scene, play button sound, and pass seed for rng
	button_sound.play()
	var seed_value = $"../TextureRect/SeedInput".get_seed()

	var main_scene = load(mainScenePath).instantiate()

	main_scene.dungeon_seed = seed_value

	get_tree().root.add_child(main_scene)
	get_tree().current_scene.queue_free()
	get_tree().current_scene = main_scene
	

#called when the node enters the scene tree for the first time
func _ready() -> void:
	pressed.connect(_on_start_button_press)
	pass
