extends CanvasLayer

signal opened_changed(opened: bool)

const POTION_HEAL := 35
const BOMB_DAMAGE := 50
const STAKE_DAMAGE := 20
const STAKE_BOSS_MULTIPLIER := 3
var quantities := {"Health Potion": 0, "Bomb": 0, "Wooden Stake": 0, "Magic Compass": 0}

# Description: Display the initial item counts.
# Input: Inventory counts
# Output: Initial labels
func _ready() -> void:
	_refresh()

# Description: Add one of item_name to the inventory and refresh its display.
# Input: Item name
# Output: Increased count and refreshed labels
func add_item(item_name: String) -> void:
	quantities[item_name] += 1
	_refresh()

# Description: Update item labels and compass visibility from the inventory counts.
# Input: Inventory counts
# Output: Updated labels and compass visibility
func _refresh() -> void:
	%Compass.visible = quantities["Magic Compass"] > 0
	%Potion.text = "Health Potion × %d    ·    Restores %d HP" % [quantities["Health Potion"], POTION_HEAL]
	%Bomb.text = "Bomb × %d    ·    Deals %d damage" % [quantities["Bomb"], BOMB_DAMAGE]
	%Stake.text = "Wooden Stake × %d    ·    %d damage (%d vs. vampire)" % [quantities["Wooden Stake"], STAKE_DAMAGE, STAKE_DAMAGE * STAKE_BOSS_MULTIPLIER]

# Description: Spend one of item_name and return true, or return false if none are available.
# Input: Item name
# Output: True if spent, false if unavailable
func consume(item_name: String) -> bool:
	if quantities.get(item_name, 0) <= 0:
		return false
	quantities[item_name] -= 1
	_refresh()
	return true

# Description: Handle a non-repeated I key event by toggling the inventory and consuming the input.
# Input: Input event
# Output: Toggled panel and handled input on an I press
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		# Use the button's toggled signal for both keyboard and mouse input.
		$Toggle.button_pressed = not $Toggle.button_pressed
		get_viewport().set_input_as_handled()

# Description: Use opened to show or hide the panel and emit opened_changed.
# Input: Whether the panel opened
# Output: Panel visibility and opened_changed signal
func _on_toggled(opened: bool) -> void:
	$Panel.visible = opened
	opened_changed.emit(opened)
