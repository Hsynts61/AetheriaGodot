class_name PlayerController
extends CharacterBody3D
## AC II 3-Katmanlı Hareket Sistemi + Fener Parlaması + Yakın Kaçış Taklası
## 360° Mixamo iskeletli Hero_Lira.glb üzerinde çalışır.

signal flare_triggered(origin: Vector3, radius: float, stun_duration: float)
signal vault_triggered(origin: Vector3)
signal eagle_toggled(active: bool)

var anim_player: AnimationPlayer
var model_root: Node3D
var lantern_light: OmniLight3D

# Mobil & Klavye girdi durumu
var joystick_input := Vector2.ZERO
var mobile_stealth := false
var mobile_sprint := false
var eagle_vision := false

# Yetenek zamanlayıcıları
var vault_timer := 0.0
var vault_cooldown := 0.0
var vault_dir := Vector3.FORWARD
var invuln_timer := 0.0
var flare_cooldown := 0.0
var step_timer := 0.0

var stats: Dictionary = {}
var can_control := false

func _ready() -> void:
	# Fizik çarpışma kapsülü
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	var spawned := LiraDresser.spawn_lira(self)
	model_root = spawned["root"]
	anim_player = spawned["anim_player"]
	lantern_light = spawned["lantern_light"]

	refresh_stats()
	LiraDresser.play_matching_anim(anim_player, "idle", 1.0)

func refresh_stats() -> void:
	stats = EconomyManager.compute_player_stats()
	if lantern_light:
		lantern_light.omni_range = float(stats["lantern_range"])

func reset_state(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	vault_timer = 0.0
	vault_cooldown = 0.0
	invuln_timer = 0.0
	flare_cooldown = 0.0
	eagle_vision = false
	mobile_stealth = false
	mobile_sprint = false
	joystick_input = Vector2.ZERO
	refresh_stats()
	LiraDresser.play_matching_anim(anim_player, "idle", 1.0)

func trigger_vault() -> void:
	if not can_control or vault_cooldown > 0.0 or vault_timer > 0.0:
		return
	var dir := _get_move_vector()
	if dir.length_squared() < 0.01:
		dir = Vector3(sin(model_root.rotation.y), 0.0, cos(model_root.rotation.y))
	vault_dir = dir.normalized()
	vault_timer = 0.30
	vault_cooldown = float(stats.get("vault_cooldown", 1.35))
	invuln_timer = maxf(invuln_timer, 0.38)
	AudioManager.play_vault()
	vault_triggered.emit(global_position)

func trigger_flare() -> void:
	if not can_control or flare_cooldown > 0.0:
		return
	flare_cooldown = float(stats.get("flare_cooldown", 12.0))
	AudioManager.play_flare()
	flare_triggered.emit(
		global_position,
		float(stats.get("flare_radius", 5.6)),
		float(stats.get("flare_stun_duration", 3.0))
	)

func toggle_eagle_vision() -> void:
	if not can_control:
		return
	eagle_vision = not eagle_vision
	AudioManager.play_eagle(eagle_vision)
	eagle_toggled.emit(eagle_vision)

func is_invulnerable() -> bool:
	return invuln_timer > 0.0 or vault_timer > 0.0

func is_stealthing() -> bool:
	return mobile_stealth or Input.is_action_pressed("stealth")

func is_sprinting() -> bool:
	return (mobile_sprint or Input.is_action_pressed("sprint")) and not is_stealthing()

func _get_move_vector() -> Vector3:
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var combined := kb + joystick_input
	if combined.length() > 1.0:
		combined = combined.normalized()
	return Vector3(combined.x, 0.0, combined.y)

func _physics_process(delta: float) -> void:
	if vault_cooldown > 0.0:
		vault_cooldown = maxf(0.0, vault_cooldown - delta)
	if flare_cooldown > 0.0:
		flare_cooldown = maxf(0.0, flare_cooldown - delta)
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)

	if not can_control:
		velocity = Vector3.ZERO
		LiraDresser.play_matching_anim(anim_player, "idle", 1.0)
		return

	if Input.is_action_just_pressed("vault"):
		trigger_vault()
	if Input.is_action_just_pressed("flare"):
		trigger_flare()
	if Input.is_action_just_pressed("eagle_vision"):
		toggle_eagle_vision()

	# Elindeki fenerden yayılan canlı alev titremeli ana ışık kaynağı
	if lantern_light:
		var t_ms := Time.get_ticks_msec() * 0.001
		var flicker := 1.0 + sin(t_ms * 9.5) * 0.06 + sin(t_ms * 17.3) * 0.04
		lantern_light.light_energy = (5.8 if eagle_vision else 4.2) * flicker

	if vault_timer > 0.0:
		vault_timer = maxf(0.0, vault_timer - delta)
		velocity = vault_dir * (float(stats.get("sprint_speed", 12.2)) * 1.42)
		velocity.y = 0.0
		if model_root:
			model_root.rotation.y = lerp_angle(model_root.rotation.y, atan2(vault_dir.x, vault_dir.z), delta * 22.0)
			model_root.position.y = sin((vault_timer / 0.30) * PI) * 0.42
		LiraDresser.play_matching_anim(anim_player, "run", 1.7)
		move_and_slide()
		return

	if model_root:
		model_root.position.y = lerpf(model_root.position.y, 0.0, delta * 18.0)

	var move_dir := _get_move_vector()
	var move_len := move_dir.length()

	if move_len > 0.05:
		var target_speed := float(stats.get("run_speed", 8.4))
		var anim_name := "run"
		var anim_speed := 1.32

		if is_stealthing():
			target_speed = float(stats.get("walk_speed", 4.2))
			anim_name = "walk"
			anim_speed = 1.05
		elif is_sprinting():
			target_speed = float(stats.get("sprint_speed", 12.2))
			anim_name = "run"
			anim_speed = 1.65
		elif move_len < 0.45:
			anim_name = "walk"
			anim_speed = 1.22

		# Mobil joystick'te küçük itişte bile hızlı tepki veren güç eğrisi
		var responsive_mag := pow(clampf(move_len, 0.0, 1.0), 0.55)
		var desired_vel := move_dir.normalized() * (target_speed * responsive_mag)
		velocity.x = lerpf(velocity.x, desired_vel.x, delta * 18.0)
		velocity.z = lerpf(velocity.z, desired_vel.z, delta * 18.0)
		velocity.y = 0.0

		if model_root:
			var target_yaw := atan2(move_dir.x, move_dir.z)
			model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, delta * 18.0)

		LiraDresser.play_matching_anim(anim_player, anim_name, anim_speed)

		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.24 if is_sprinting() else (0.42 if is_stealthing() else 0.31)
			AudioManager.play_step(is_sprinting())
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 18.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 18.0)
		velocity.y = 0.0
		LiraDresser.play_matching_anim(anim_player, "idle", 1.0)

	move_and_slide()
