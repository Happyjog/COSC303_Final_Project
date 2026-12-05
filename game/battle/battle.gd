extends CanvasLayer

signal finished

const IMPACT_TIME := 0.10
var hero: EntityData
var enemy: EntityData
var opponent: DungeonEnemy
var inventory
var busy := false
var inventory_open := false

# Description: Connect the battle buttons to their action and exit handlers.
# Input: Battle buttons
# Output: Signal connections
func _ready() -> void:
	%Attack.pressed.connect(_take_turn.bind("Attack"))
	%Potion.pressed.connect(_take_turn.bind("Health Potion"))
	%Bomb.pressed.connect(_take_turn.bind("Bomb"))
	%Stake.pressed.connect(_take_turn.bind("Wooden Stake"))
	# Testing only: bypass the fight to check the return to the dungeon.
	# $Backdrop/EndBattle.pressed.connect(_leave)
	$Backdrop/EndBattle.hide()

# Description: Use player_stats, encounter, and bag to initialize and display a battle.
# Input: Player stats, enemy, and inventory
# Output: Initialized battle screen
func begin(player_stats: EntityData, encounter: DungeonEnemy, bag) -> void:
	hero = player_stats
	opponent = encounter
	enemy = opponent.stats
	$Backdrop/Skeleton.texture = opponent.sprite.texture
	$Backdrop/Skeleton.self_modulate = opponent.sprite.self_modulate
	inventory = bag
	busy = false
	for sprite: TextureRect in [$Backdrop/Player, $Backdrop/Skeleton]:
		sprite.rotation = 0.0
		sprite.pivot_offset = sprite.size * 0.5
	$Backdrop/Skeleton.scale = opponent.sprite.scale
	show()
	%Message.text = "A %s blocks your path." % opponent.display_name.to_lower()
	_refresh()
	%Attack.grab_focus()

# Description: Record whether the inventory is opened and refresh the active battle controls.
# Input: Whether the inventory is open
# Output: Refreshed battle controls
func set_inventory_open(opened: bool) -> void:
	inventory_open = opened
	if visible and hero:
		_refresh()

# Description: Update HP, item counts, action availability, and the battle result message.
# Input: Combat stats, item counts, and battle state
# Output: Updated labels, buttons, and result message
func _refresh() -> void:
	var over := hero.health == 0 or enemy.health == 0
	var locked := busy or inventory_open or over
	%Health.text = "Player  %d/%d HP     %s  %d/%d HP" % [hero.health, hero.max_health, opponent.display_name, enemy.health, enemy.max_health]
	%Attack.disabled = locked
	%Potion.text = "Health Potion × %d" % inventory.quantities["Health Potion"]
	%Bomb.text = "Bomb × %d" % inventory.quantities["Bomb"]
	%Potion.disabled = locked or hero.health == hero.max_health or inventory.quantities["Health Potion"] == 0
	%Bomb.disabled = locked or inventory.quantities["Bomb"] == 0
	%Stake.text = "Wooden Stake × %d" % inventory.quantities["Wooden Stake"]
	%Stake.disabled = locked or inventory.quantities["Wooden Stake"] == 0
	if over and not busy:
		%Message.text = "You were defeated." if hero.health == 0 else "%s defeated!" % opponent.display_name

# Description: End an unfinished fight early for testing.
# Input: Battle lock state
# Output: finished signal if leaving is allowed
# func _leave() -> void:
# 	if not busy and not inventory_open and hero.health > 0 and enemy.health > 0:
# 		finished.emit()

# Description: Resolve the chosen action and any enemy reply, updating HP, inventory, and the UI.
# Input: Selected action and current combat state
# Output: Updated HP, inventory, and interface
func _take_turn(action: String) -> void:
	if busy or inventory_open or hero.health == 0 or enemy.health == 0:
		return
	if action == "Health Potion" and hero.health == hero.max_health:
		return
	if action != "Attack" and not inventory.consume(action):
		return
	# Lock input for the whole exchange, including the enemy's reply.
	busy = true
	_refresh()
	if action == "Health Potion":
		var before := hero.health
		hero.heal(inventory.POTION_HEAL)
		%Message.text = "Recovered %d HP." % (hero.health - before)
		_refresh()
	else:
		var damage := hero.attack
		var message := "You hit for %d." % damage
		if action == "Bomb":
			damage = inventory.BOMB_DAMAGE
			message = "Bomb hits for %d." % damage
		elif action == "Wooden Stake":
			damage = inventory.STAKE_DAMAGE
			if opponent.kind == DungeonEnemy.Kind.VAMPIRE:
				damage *= inventory.STAKE_BOSS_MULTIPLIER
			message = "Wooden Stake hits for %d." % damage
		elif randf() < 0.10:
			# Only the basic attack can crit. Bombs and stakes use fixed damage.
			damage *= 2
			message = "Critical hit for %d!" % damage
		await _strike($Backdrop/Player, $Backdrop/Skeleton, enemy, damage, message, action)
	if enemy.health > 0:
		await get_tree().create_timer(0.38).timeout
		var damage := 0 if randf() < 0.17 else enemy.attack
		var message := "%s misses!" % opponent.display_name if damage == 0 else "%s hits for %d." % [opponent.display_name, damage]
		await _strike($Backdrop/Skeleton, $Backdrop/Player, hero, damage, message)
		# Vampires recover after their turn, even when their attack misses.
		if opponent.regeneration > 0:
			var before := enemy.health
			enemy.heal(opponent.regeneration)
			%Message.text = "%s  %s recovers %d HP." % [message, opponent.display_name, enemy.health - before]
	busy = false
	_refresh()
	if hero.health == 0 or enemy.health == 0:
		# Leave the result visible briefly before returning or showing the ending.
		await get_tree().create_timer(0.55).timeout
		finished.emit()

# Description: Play the slash animation with a direction and palette based on attacker.
# Input: Attacker node
# Output: Animated slash
func _play_slash(attacker: Control) -> void:
	var slash: ColorRect = $Backdrop/Slash
	var screen_size: Vector2 = $Backdrop.size
	var side := minf(screen_size.x, screen_size.y) * 1.02
	slash.size = Vector2.ONE * side
	slash.pivot_offset = slash.size * 0.5
	slash.position = screen_size * 0.5 - slash.pivot_offset
	var player_attack := attacker == $Backdrop/Player
	# Rotate the arc half a turn for enemy attacks so the sweep faces the player.
	slash.rotation_degrees = 45.0 if player_attack else 225.0
	var material := slash.material as ShaderMaterial
	material.set_shader_parameter("edge_color", null if player_attack else Color(1.0, 0.12, 0.18))
	material.set_shader_parameter("core_color", null if player_attack else Color.WHITE)
	material.set_shader_parameter("progress", 0.0)
	slash.show()
	var sweep := create_tween()
	sweep.tween_property(material, "shader_parameter/progress", 1.0, 0.30)
	sweep.tween_callback(slash.hide)

# Description: Animate the stake from start to impact and back.
# Input: Start and impact coordinates
# Output: Animated stake thrust
func _play_stake_thrust(start: Vector2, impact: Vector2) -> void:
	var stake: Node2D = $Backdrop/StakeThrust
	stake.position = start
	stake.rotation = start.direction_to(impact).angle()
	stake.show()
	var thrust := create_tween()
	thrust.tween_property(stake, "position", impact, IMPACT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	thrust.tween_property(stake, "position", start, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	thrust.tween_callback(stake.hide)

# Description: Animate a bomb burst over the enemy sprite.
# Input: Enemy sprite and explosion material
# Output: Animated blast
func _play_explosion() -> void:
	var blast: ColorRect = $Backdrop/Skeleton/Explosion
	var material := blast.material as ShaderMaterial
	material.set_shader_parameter("progress", 0.0)
	blast.show()
	var burst := create_tween()
	# The shader uses this value to grow the blast and clear its center.
	burst.tween_property(material, "shader_parameter/progress", 1.0, 0.32)
	burst.tween_callback(blast.hide)

# Description: Animate attacker and victim, apply damage to target, and display message at impact using the chosen action's effect.
# Input: Attacker and victim nodes, target stats, damage, message, and action
# Output: Updated target HP and played hit animation
func _strike(attacker: Control, victim: TextureRect, target: EntityData, damage: int, message: String, action: String = "Attack") -> void:
	var origin := attacker.position
	var resting := victim.position
	var direction := attacker.get_rect().get_center().direction_to(victim.get_rect().get_center())
	victim.pivot_offset = victim.size * 0.5
	var lethal := damage >= target.health
	var original_tint := victim.self_modulate
	
	if lethal:
		# Keep the far bottom corner of the centered, aspect-fitted texture fixed.
		var native_size := victim.texture.get_size()
		var drawn_size := native_size * minf(victim.size.x / native_size.x, victim.size.y / native_size.y)
		victim.pivot_offset += Vector2(signf(direction.x) * drawn_size.x, drawn_size.y) * 0.5
	var motion := create_tween()
	if action == "Wooden Stake":
		_play_stake_thrust(attacker.get_rect().get_center() + direction * 32.0, victim.get_rect().get_center())
	motion.tween_property(attacker, "position", origin + direction * 18.0, IMPACT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Apply damage at the end of the lunge so the HP change and hit effect land together.
	motion.tween_callback(func():
		target.take_damage(damage)
		if damage > 0:
			victim.self_modulate = Color(1.0,0.25,0.25)
			if action == "Attack":
				_play_slash(attacker)
			elif action == "Bomb":
				_play_explosion()
		%Message.text = message
		_refresh()
	)
	motion.tween_property(attacker, "position", origin, 0.14)
	if lethal:
		motion.parallel().tween_property(victim, "rotation", signf(direction.x) * PI / 2.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	elif damage > 0:
		motion.parallel().tween_property(victim, "position", resting + direction * 10.0 + Vector2.UP * 7.0, 0.07)
		motion.parallel().tween_property(victim, "rotation", signf(direction.x) * deg_to_rad(6.0), 0.07)
		motion.tween_property(victim, "position", resting, 0.17).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(victim, "rotation", 0.0, 0.15)
	if damage > 0:
		motion.tween_property(victim, "self_modulate", original_tint, 0.12)
	await motion.finished
