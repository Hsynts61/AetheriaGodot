class_name GuardAI
extends CharacterBody3D
## AC II Sarı -> Kızıl Farkındalık (Awareness) Sistemli Gölge Bekçisi Yapay Zekası
## Fener Parlaması ile sersemletilebilir (Stunned), 360° iskelet animasyonludur.

var enemy_type := "AshWisp"
var patrol_speed := 2.5
var chase_speed := 4.1
var detect_range := 6.8

var home_pos := Vector3.ZERO
var patrol_target := Vector3.ZERO
var patrol_wait := 0.0

var awareness := 0.0 # 0.0 (rahat) -> 0.5 (sarı şüphe) -> 1.0 (kızıl takip)
var stun_timer := 0.0
var active_play := false

var model_root: Node3D
var anim_player: AnimationPlayer
var alert_ring: MeshInstance3D
var alert_mat: StandardMaterial3D
var stun_halo: MeshInstance3D

func setup(p_type: String, p_pos: Vector3, p_patrol: float, p_chase: float, p_range: float) -> void:
	enemy_type = p_type
	home_pos = p_pos
	patrol_target = p_pos
	patrol_speed = p_patrol
	chase_speed = p_chase
	detect_range = p_range
	global_position = p_pos

func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.775, 0.0)
	add_child(col)

	var spawned := LiraDresser.spawn_guard_model(self, enemy_type)
	model_root = spawned["root"]
	anim_player = spawned["anim_player"]

	# Ayak altı AC II farkındalık halkası (Sarı -> Kızıl)
	alert_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.56
	alert_ring.mesh = torus
	alert_ring.position = Vector3(0.0, 0.06, 0.0)
	alert_mat = StandardMaterial3D.new()
	alert_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	alert_mat.albedo_color = Color("#eab308")
	alert_ring.material_override = alert_mat
	alert_ring.visible = false
	add_child(alert_ring)

	# Sersemleme halkası (Fener Parlaması sonrası baş üstünde döner)
	stun_halo = MeshInstance3D.new()
	var halo_mesh := TorusMesh.new()
	halo_mesh.inner_radius = 0.28
	halo_mesh.outer_radius = 0.35
	stun_halo.mesh = halo_mesh
	stun_halo.position = Vector3(0.0, 2.05, 0.0)
	var stun_mat := StandardMaterial3D.new()
	stun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stun_mat.albedo_color = Color("#38bdf8")
	stun_halo.material_override = stun_mat
	stun_halo.visible = false
	add_child(stun_halo)

	LiraDresser.play_matching_anim(anim_player, "idle", 1.0)

func apply_stun(duration: float) -> void:
	stun_timer = maxf(stun_timer, duration)
	awareness = 0.0
	if stun_halo:
		stun_halo.visible = true

func is_stunned() -> bool:
	return stun_timer > 0.0

func tick_ai(delta: float, player: PlayerController, stealth_factor: float) -> void:
	if not active_play or player == null:
		velocity = Vector3.ZERO
		return

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		velocity = Vector3.ZERO
		if stun_halo:
			stun_halo.visible = true
			stun_halo.rotation.y += delta * 6.5
		if alert_ring:
			alert_ring.visible = false
		LiraDresser.play_matching_anim(anim_player, "idle", 0.35)
		return
	elif stun_halo:
		stun_halo.visible = false

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	var effective_range := detect_range * stealth_factor
	if player.is_stealthing():
		effective_range *= 0.62
	elif player.is_sprinting():
		effective_range *= 1.28

	if dist < effective_range:
		var rate := (1.55 if dist < effective_range * 0.55 else 0.85) * stealth_factor
		awareness = minf(1.0, awareness + delta * rate)
	else:
		awareness = maxf(0.0, awareness - delta * 0.42)

	# AC II Sarı -> Kızıl farkındalık halkası güncellemesi
	if alert_ring and alert_mat:
		alert_ring.visible = awareness > 0.12 or player.eagle_vision
		if awareness >= 0.85:
			alert_mat.albedo_color = Color("#f43f5e")
		elif awareness > 0.12:
			alert_mat.albedo_color = Color("#facc15")
		else:
			alert_mat.albedo_color = Color("#ef4444")

	var move_dir := Vector3.ZERO
	var move_spd := patrol_speed

	if awareness >= 0.72 and dist > 0.45:
		move_dir = to_player.normalized()
		move_spd = chase_speed
		LiraDresser.play_matching_anim(anim_player, "run", 1.15)
	else:
		var to_patrol := patrol_target - global_position
		to_patrol.y = 0.0
		if to_patrol.length() < 0.45:
			patrol_wait -= delta
			if patrol_wait <= 0.0:
				patrol_wait = randf_range(0.6, 1.5)
				var ang := randf() * TAU
				var rad := randf_range(1.6, 3.6)
				patrol_target = home_pos + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			LiraDresser.play_matching_anim(anim_player, "idle", 0.9)
		else:
			move_dir = to_patrol.normalized()
			LiraDresser.play_matching_anim(anim_player, "walk", 0.95)

	velocity.x = lerpf(velocity.x, move_dir.x * move_spd, delta * 10.0)
	velocity.z = lerpf(velocity.z, move_dir.z * move_spd, delta * 10.0)
	velocity.y = 0.0

	if move_dir.length_squared() > 0.01 and model_root:
		model_root.rotation.y = lerp_angle(model_root.rotation.y, atan2(move_dir.x, move_dir.z), delta * 10.0)

	move_and_slide()
	if is_on_wall() and awareness < 0.72:
		patrol_target = home_pos
