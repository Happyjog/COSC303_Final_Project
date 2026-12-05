extends Control

const VICTORY_ART := preload("res://assets/UI/victory-screen.png")
const DEFEAT_ART := preload("res://assets/UI/defeat-screen.png")

var won := false
var run_seed: int

# Description: Display the outcome and fade from white for victory or black for defeat.
# Input: Outcome and seed for the finished run
# Output: Result artwork, seed label, and enabled navigation after the fade
func _ready() -> void:
	$Artwork.texture = VICTORY_ART if won else DEFEAT_ART
	%Seed.text = "Seed: %d" % run_seed
	%TryAgain.visible = not won
	$Fade.color = Color.WHITE if won else Color.BLACK
	%TryAgain.pressed.connect(_try_again)
	%MainMenu.pressed.connect(_main_menu)
	var fade := create_tween()
	fade.tween_property($Fade, "modulate:a", 0.0, 0.8)
	await fade.finished
	$Fade.hide()
	%TryAgain.disabled = won
	%MainMenu.disabled = false
	if won:
		%MainMenu.grab_focus()
	else:
		%TryAgain.grab_focus()

# Description: Start a fresh dungeon using the seed displayed on this screen.
# Input: Seed from the previous run
# Output: New dungeon scene with fresh player and room state
func _try_again() -> void:
	# Load at runtime because the dungeon also references this result scene.
	var dungeon = load("res://main.tscn").instantiate()
	dungeon.dungeon_seed = run_seed
	get_tree().change_scene_to_node(dungeon)

# Description: Return to the title screen to select a seed.
# Input: Main Menu button press
# Output: Title screen replaces this result scene
func _main_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/start_screen.tscn")
