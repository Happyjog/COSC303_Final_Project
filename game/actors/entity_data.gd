# Each combatant owns its stats so damage carries over when a battle ends early.
class_name EntityData
extends RefCounted

var max_health: int
var health: int
var attack: int

# Description: Initialize current and maximum HP from hp, and set attack power.
# Input: Starting HP and attack power
# Output: Initialized combat stats
func _init(hp: int = 100, power: int = 15) -> void:
	max_health = hp
	health = hp
	attack = power

# Description: Subtract amount from current HP, stopping at zero.
# Input: Damage amount
# Output: Reduced current HP
func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)

# Description: Restore amount to current HP, capped at maximum HP.
# Input: Healing amount
# Output: Restored current HP
func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
