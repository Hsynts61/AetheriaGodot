class_name GameManager
extends Node3D
## Pro Mobile Game Studio — Ana Oyun Durum Makinesi & 60 Hz Deterministik Akış
## MENU / PLAYING / PAUSED / LEVEL_CLEAR / GAME_OVER / VICTORY durumları,
## Kombo Çarpanı, Yakın Kaçış bonusu, Fener Parlaması şok dalgası ve canlı Parlaklık kontrolü.

enum State { MENU, PLAYING, PAUSED, LEVEL_CLEAR, GAME_OVER, VICTORY }

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var camera: Camera3D = $Camera3D
@onready var maze_builder: MazeBuilder = $MazeRoot
@onready var particle_pool: ParticlePool3D = $ParticlePool
@onready var hud = $CanvasLayer/HUD

var player: PlayerController
var levels: Array[Dictionary] = []
var current_level_idx := 0
var state: State = State.MENU

var health := 3
var max_health := 3
var score := 0
var run_aether := 0
var elapsed_time := 0.0
var keys_collected := 0
var total_keys := 1
var shards_collected := 0
var total_shards := 1

var combo_count := 0
var combo_timer := 0.0
var shake_timer := 0.0
var flare_ring_mesh: MeshInstance3D = null
var flare_ring_timer := 0.0
var flare_ring_max_r := 6.0

func _ready() -> void:
	levels = LevelData.get_levels()

	player = PlayerController.new()
	player.name = "PlayerLira"
	add_child(player)
	player.flare_triggered.connect(_on_player_flare)
	player.vault_triggered.connect(_on_player_vault)
	player.eagle_toggled.connect(_on_eagle_toggled)

	# 3D Fener Parlaması şok dalgası halkası
	flare_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	flare_ring_mesh.mesh = torus
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color("#fb923c")
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flare_ring_mesh.material_override = fmat
	flare_ring_mesh.visible = false
	add_child(flare_ring_mesh)

	apply_brightness(int(SaveManager.data["settings"]["brightness"]))
	load_level(0, false)
	_set_state(State.MENU)

func apply_brightness(percent: int) -> void:
	var clamped := clampi(percent, 60, 220)
	SaveManager.data["settings"]["brightness"] = clamped
	SaveManager.save_now()
	var factor := float(clamped) / 100.0
	if world_env and world_env.environment:
		world_env.environment.ambient_light_energy = 1.15 * factor
		world_env.environment.tonemap_exposure = 0.95 * factor
	if sun_light:
		sun_light.light_energy = 1.25 * factor

func load_level(idx: int, auto_play: bool = true) -> void:
	current_level_idx = clampi(idx, 0, levels.size() - 1)
	var cfg := levels[current_level_idx]
	maze_builder.build_level(cfg)

	# Biyom atmosferi
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = cfg["ambient_color"]
		world_env.environment.fog_light_color = cfg["fog_color"]
		world_env.environment.fog_density = float(cfg["fog_density"])

	var stats := EconomyManager.compute_player_stats()
	max_health = int(stats["max_health"])
	health = max_health
	elapsed_time = 0.0
	keys_collected = 0
	total_keys = maxi(1, maze_builder.keys.size())
	shards_collected = 0
	total_shards = maxi(1, maze_builder.shards.size())
	combo_count = 0
	combo_timer = 0.0
	run_aether = 0

	player.reset_state(maze_builder.player_spawn)
	camera.global_position = player.global_position + Vector3(0.0, 9.2, 6.4)
	camera.look_at(player.global_position, Vector3.UP)

	if auto_play:
		_set_state(State.PLAYING)
	else:
		_set_state(State.MENU)
	_sync_hud()

func start_game() -> void:
	if state == State.PAUSED:
		_set_state(State.PLAYING)
	elif state == State.LEVEL_CLEAR:
		load_level(current_level_idx + 1, true)
	elif state == State.GAME_OVER or state == State.VICTORY:
		score = 0
		load_level(0 if state == State.VICTORY else current_level_idx, true)
	else:
		_set_state(State.PLAYING)

func restart_level() -> void:
	load_level(current_level_idx, true)

func toggle_pause() -> void:
	if state == State.PLAYING:
		_set_state(State.PAUSED)
	elif state == State.PAUSED:
		_set_state(State.PLAYING)

func _set_state(new_state: State) -> void:
	state = new_state
	var active := (state == State.PLAYING)
	player.can_control = active
	for g in maze_builder.guards:
		g.active_play = active
	if hud and hud.has_method("on_state_changed"):
		hud.on_state_changed(state, levels[current_level_idx])

func _on_player_vault(origin: Vector3) -> void:
	particle_pool.burst(origin + Vector3(0.0, 0.35, 0.0), Color("#facc15"), 10, 3.2, 0.4)
	# Yakın Kaçış (Close-Call Perfect Dodge) kontrolü
	for g in maze_builder.guards:
		if g.is_stunned():
			continue
		var d := g.global_position.distance_to(origin)
		if d < 2.6:
			score += 150
			SaveManager.add_aether(15)
			AudioManager.play_close_call()
			particle_pool.burst(origin + Vector3(0.0, 1.0, 0.0), Color("#38bdf8"), 14, 4.4, 0.5)
			if hud and hud.has_method("show_toast"):
				hud.show_toast("⚡ YAKIN KAÇIŞ! +150 SKOR • +15✦")
			break

func _on_player_flare(origin: Vector3, radius: float, stun_duration: float) -> void:
	flare_ring_mesh.global_position = origin + Vector3(0.0, 0.35, 0.0)
	flare_ring_mesh.scale = Vector3(0.3, 0.3, 0.3)
	flare_ring_mesh.visible = true
	flare_ring_timer = 0.45
	flare_ring_max_r = radius
	shake_timer = 0.22
	particle_pool.burst(origin + Vector3(0.0, 0.9, 0.0), Color("#fb923c"), 24, 6.2, 0.65)

	var stunned_count := 0
	for g in maze_builder.guards:
		if g.global_position.distance_to(origin) <= radius:
			g.apply_stun(stun_duration)
			stunned_count += 1
			particle_pool.burst(g.global_position + Vector3(0.0, 1.2, 0.0), Color("#38bdf8"), 12, 4.0, 0.55)

	if stunned_count > 0:
		score += stunned_count * 120
		if hud and hud.has_method("show_toast"):
			hud.show_toast("🔥 FENER PARLAMASI! %d Bekçi Sersemledi!" % stunned_count)
	elif hud and hud.has_method("show_toast"):
		hud.show_toast("🔥 Fener Parlaması Yayıldı!")

func _on_eagle_toggled(active: bool) -> void:
	if hud and hud.has_method("show_toast"):
		if active:
			hud.show_toast("👁 KARTAL GÖRÜŞÜ • ALTIN: HEDEF | KIZIL: TEHLİKE")
		else:
			hud.show_toast("Kartal Görüşü Kapatıldı")

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_game"):
		toggle_pause()

	# Fener Parlaması halkası animasyonu
	if flare_ring_timer > 0.0:
		flare_ring_timer = maxf(0.0, flare_ring_timer - delta)
		var prog := 1.0 - (flare_ring_timer / 0.45)
		var s := lerpf(0.4, flare_ring_max_r, prog)
		flare_ring_mesh.scale = Vector3(s, 1.0, s)
		if flare_ring_timer <= 0.0:
			flare_ring_mesh.visible = false

	# Yumuşak 3. şahıs kamera takibi + ekran sarsıntısı
	var target_cam := player.global_position + Vector3(0.0, 9.0, 6.2)
	camera.global_position = camera.global_position.lerp(target_cam, delta * 7.5)
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - delta)
		camera.global_position += Vector3(randf_range(-0.18, 0.18), randf_range(-0.12, 0.12), 0.0)
	camera.look_at(player.global_position + Vector3(0.0, 0.85, 0.0), Vector3.UP)

	if state != State.PLAYING:
		return

	elapsed_time += delta
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0:
			combo_count = 0

	var ppos := player.global_position
	var stats := EconomyManager.compute_player_stats()

	# Anahtar toplama
	for k in maze_builder.keys:
		if k["collected"]:
			continue
		var n: Node3D = k["node"]
		n.rotation.y += delta * 2.4
		if ppos.distance_to(k["pos"]) < 1.35:
			k["collected"] = true
			n.visible = false
			keys_collected += 1
			score += 250
			SaveManager.add_aether(30)
			run_aether += 30
			AudioManager.play_key()
			particle_pool.burst(k["pos"] + Vector3(0.0, 0.9, 0.0), Color("#facc15"), 18, 4.5, 0.6)
			if keys_collected >= total_keys:
				maze_builder.unlock_door()
				AudioManager.play_door_open()
				if hud and hud.has_method("show_toast"):
					hud.show_toast("🔓 Rün Kapısı Açıldı! Çıkış Portalına Koş!")
			elif hud and hud.has_method("show_toast"):
				hud.show_toast("🔑 Anahtar Alındı (%d/%d)" % [keys_collected, total_keys])

	# Aether Kristali + Kombo sistemi
	for s in maze_builder.shards:
		if s["collected"]:
			continue
		var n: Node3D = s["node"]
		n.rotation.y += delta * 3.0
		if ppos.distance_to(s["pos"]) < 1.25:
			s["collected"] = true
			n.visible = false
			shards_collected += 1
			combo_count += 1
			combo_timer = 4.5
			var mult := EconomyManager.compute_combo_multiplier(combo_count)
			score += 80 * mult
			var gain := 15 + (mult - 1) * 5
			SaveManager.add_aether(gain)
			run_aether += gain
			AudioManager.play_shard(combo_count)
			particle_pool.burst(s["pos"] + Vector3(0.0, 0.8, 0.0), Color("#22d3ee"), 12, 3.8, 0.5)

	# Diken tuzakları (periyodik aktif)
	for tr in maze_builder.traps:
		tr["phase"] += delta * 2.2
		var active := sin(tr["phase"]) > 0.35
		tr["armed"] = active
		var tn: MeshInstance3D = tr["node"]
		tn.scale.y = 3.2 if active else 0.55
		if active and ppos.distance_to(tr["pos"]) < 1.05:
			_damage_player()

	# Bekçi AI & temas kontrolü
	var stealth_factor := float(stats["stealth_detection_factor"])
	for g in maze_builder.guards:
		g.tick_ai(delta, player, stealth_factor)
		if not g.is_stunned() and ppos.distance_to(g.global_position) < 1.08:
			_damage_player()

	# Çıkış Portalı kontrolü
	if maze_builder.door_unlocked and ppos.distance_to(maze_builder.exit_pos) < 1.45:
		_on_level_complete()

	_sync_hud()

func _damage_player() -> void:
	if player.is_invulnerable() or state != State.PLAYING:
		return
	health -= 1
	player.invuln_timer = 1.45
	combo_count = 0
	combo_timer = 0.0
	shake_timer = 0.32
	AudioManager.play_damage()
	particle_pool.burst(player.global_position + Vector3(0.0, 1.0, 0.0), Color("#f43f5e"), 18, 4.8, 0.55)
	if hud and hud.has_method("flash_damage"):
		hud.flash_damage()
	if health <= 0:
		SaveManager.record_run(current_level_idx, score, 0)
		_set_state(State.GAME_OVER)

func _on_level_complete() -> void:
	var cfg := levels[current_level_idx]
	var par := float(cfg["par_time"])
	var stars := 1
	if elapsed_time <= par * 1.3:
		stars = 2
	if elapsed_time <= par and health == max_health:
		stars = 3
	var bonus := 200 * stars
	score += bonus
	SaveManager.add_aether(50 * stars)
	SaveManager.record_run(current_level_idx, score, stars)
	AudioManager.play_victory()
	if current_level_idx >= levels.size() - 1:
		_set_state(State.VICTORY)
	else:
		_set_state(State.LEVEL_CLEAR)

func _sync_hud() -> void:
	if hud and hud.has_method("update_hud"):
		hud.update_hud({
			"level_idx": current_level_idx,
			"level_name": levels[current_level_idx]["name"],
			"health": health,
			"max_health": max_health,
			"keys": keys_collected,
			"total_keys": total_keys,
			"shards": shards_collected,
			"total_shards": total_shards,
			"score": score,
			"elapsed": elapsed_time,
			"combo": EconomyManager.compute_combo_multiplier(combo_count) if combo_count >= 2 else 1,
			"flare_cd": player.flare_cooldown,
			"vault_cd": player.vault_cooldown,
			"eagle": player.eagle_vision,
			"door_open": maze_builder.door_unlocked,
		})
