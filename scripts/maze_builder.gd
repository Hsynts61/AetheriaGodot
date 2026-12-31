class_name MazeBuilder
extends Node3D
## 3D PBR Labirent Kurucu: Duvarlar (Normal Map + Çarpışma), Zemin, Anahtarlar, Aether Kristalleri,
## Diken Tuzakları, Meşaleler, Kilitli Rün Kapısı ve Çıkış Portalı oluşturur.

const TILE := LevelData.TILE_SIZE

var map_rows: Array = []
var map_width := 0
var map_height := 0

var player_spawn := Vector3.ZERO
var exit_pos := Vector3.ZERO
var door_node: StaticBody3D = null
var door_pos := Vector3.ZERO
var door_unlocked := false

var keys: Array[Dictionary] = []
var shards: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var guards: Array[GuardAI] = []

func clear_maze() -> void:
	for c in get_children():
		c.queue_free()
	keys.clear()
	shards.clear()
	traps.clear()
	guards.clear()
	door_node = null
	door_unlocked = false

func grid_to_world(gx: int, gz: int) -> Vector3:
	return Vector3(gx * TILE, 0.0, gz * TILE)

func build_level(cfg: Dictionary) -> void:
	clear_maze()
	map_rows = cfg["map"]
	map_height = map_rows.size()
	map_width = String(map_rows[0]).length()
	var wall_h := float(cfg["wall_height"])

	# PBR Duvar & Zemin Materyalleri
	var wall_mat := StandardMaterial3D.new()
	var w_tex := load(cfg["wall_tex"]) as Texture2D
	var w_norm := load(cfg["wall_norm"]) as Texture2D
	if w_tex:
		wall_mat.albedo_texture = w_tex
	if w_norm:
		wall_mat.normal_enabled = true
		wall_mat.normal_texture = w_norm
		wall_mat.normal_scale = 0.85
	wall_mat.roughness = 0.78
	wall_mat.uv1_triplanar = true

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = cfg["wall_cap_tint"]
	cap_mat.roughness = 0.55

	var floor_mat := StandardMaterial3D.new()
	var f_tex := load(cfg["floor_tex"]) as Texture2D
	var f_norm := load(cfg["floor_norm"]) as Texture2D
	if f_tex:
		floor_mat.albedo_texture = f_tex
	if f_norm:
		floor_mat.normal_enabled = true
		floor_mat.normal_texture = f_norm
	floor_mat.roughness = 0.82
	floor_mat.uv1_scale = Vector3(float(map_width), float(map_height), 1.0)

	# Tek parça büyük zemin düzlemi
	var floor_body := StaticBody3D.new()
	floor_body.name = "MazeFloor"
	var floor_mi := MeshInstance3D.new()
	var floor_plane := PlaneMesh.new()
	floor_plane.size = Vector2(map_width * TILE, map_height * TILE)
	floor_mi.mesh = floor_plane
	floor_mi.material_override = floor_mat
	floor_mi.position = Vector3((map_width - 1) * TILE * 0.5, 0.0, (map_height - 1) * TILE * 0.5)
	floor_body.add_child(floor_mi)

	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(map_width * TILE, 0.4, map_height * TILE)
	floor_col.shape = floor_shape
	floor_col.position = Vector3((map_width - 1) * TILE * 0.5, -0.2, (map_height - 1) * TILE * 0.5)
	floor_body.add_child(floor_col)
	add_child(floor_body)

	# Paylaşımlı duvar & prop mesh'leri
	var wall_box := BoxMesh.new()
	wall_box.size = Vector3(TILE, wall_h, TILE)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(TILE, wall_h, TILE)

	var cap_box := BoxMesh.new()
	cap_box.size = Vector3(TILE * 1.02, 0.14, TILE * 1.02)

	var key_mat := _emissive_mat(Color("#facc15"), Color("#eab308"), 2.4)
	var shard_mat := _emissive_mat(Color("#22d3ee"), Color("#06b6d4"), 2.2)
	var door_mat := _emissive_mat(Color("#b45309"), Color("#f59e0b"), 1.2)
	var portal_mat := _emissive_mat(Color("#facc15"), Color("#fde047"), 2.8)
	var trap_mat := _emissive_mat(Color("#e11d48"), Color("#fb7185"), 1.4)

	for gz in range(map_height):
		var row_str := String(map_rows[gz])
		for gx in range(map_width):
			var ch := row_str.substr(gx, 1)
			var wpos := grid_to_world(gx, gz)

			match ch:
				"#":
					var wb := StaticBody3D.new()
					wb.position = wpos + Vector3(0.0, wall_h * 0.5, 0.0)
					var mi := MeshInstance3D.new()
					mi.mesh = wall_box
					mi.material_override = wall_mat
					wb.add_child(mi)

					var cap := MeshInstance3D.new()
					cap.mesh = cap_box
					cap.material_override = cap_mat
					cap.position = Vector3(0.0, wall_h * 0.5 + 0.06, 0.0)
					wb.add_child(cap)

					var cs := CollisionShape3D.new()
					cs.shape = wall_shape
					wb.add_child(cs)
					add_child(wb)
				"P":
					player_spawn = wpos
				"K":
					var knode := _spawn_pickup(wpos + Vector3(0.0, 0.85, 0.0), key_mat, true)
					keys.append({"node": knode, "pos": wpos, "collected": false})
				"S":
					var snode := _spawn_pickup(wpos + Vector3(0.0, 0.72, 0.0), shard_mat, false)
					shards.append({"node": snode, "pos": wpos, "collected": false})
				"D":
					door_pos = wpos
					door_node = StaticBody3D.new()
					door_node.position = wpos + Vector3(0.0, wall_h * 0.5, 0.0)
					var dmi := MeshInstance3D.new()
					var dbox := BoxMesh.new()
					dbox.size = Vector3(TILE, wall_h, 0.45)
					dmi.mesh = dbox
					dmi.material_override = door_mat
					door_node.add_child(dmi)
					var dcs := CollisionShape3D.new()
					var dshape := BoxShape3D.new()
					dshape.size = Vector3(TILE, wall_h, 0.6)
					dcs.shape = dshape
					door_node.add_child(dcs)
					add_child(door_node)
				"X":
					exit_pos = wpos
					var pnode := Node3D.new()
					pnode.position = wpos + Vector3(0.0, 1.15, 0.0)
					var pmesh := TorusMesh.new()
					pmesh.inner_radius = 0.68
					pmesh.outer_radius = 0.90
					var pmi := MeshInstance3D.new()
					pmi.mesh = pmesh
					pmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
					pmi.material_override = portal_mat
					pnode.add_child(pmi)
					var plight := OmniLight3D.new()
					plight.light_color = Color("#fde047")
					plight.light_energy = 2.6
					plight.omni_range = 7.5
					pnode.add_child(plight)
					add_child(pnode)
				"T":
					var bnode := Node3D.new()
					bnode.position = wpos
					var base := MeshInstance3D.new()
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.34
					cyl.bottom_radius = 0.42
					cyl.height = 0.85
					base.mesh = cyl
					base.position = Vector3(0.0, 0.425, 0.0)
					base.material_override = wall_mat
					bnode.add_child(base)
					var flame := MeshInstance3D.new()
					var fmesh := SphereMesh.new()
					fmesh.radius = 0.24
					fmesh.height = 0.48
					flame.mesh = fmesh
					flame.position = Vector3(0.0, 1.0, 0.0)
					flame.material_override = _emissive_mat(cfg["glow_color"], cfg["glow_color"], 2.8)
					bnode.add_child(flame)
					var tlight := OmniLight3D.new()
					tlight.light_color = cfg["glow_color"]
					tlight.light_energy = 2.2
					tlight.omni_range = 8.0
					tlight.position = Vector3(0.0, 1.25, 0.0)
					bnode.add_child(tlight)
					add_child(bnode)
				"^":
					var tnode := MeshInstance3D.new()
					var tbox := BoxMesh.new()
					tbox.size = Vector3(1.5, 0.14, 1.5)
					tnode.mesh = tbox
					tnode.position = wpos + Vector3(0.0, 0.07, 0.0)
					tnode.material_override = trap_mat
					add_child(tnode)
					traps.append({"node": tnode, "pos": wpos, "phase": randf() * TAU, "armed": false})
				"E", "B":
					var guard := GuardAI.new()
					var g_type := String(cfg["enemy_type"])
					var spd_mult := 1.15 if ch == "B" else 1.0
					guard.setup(
						g_type,
						wpos,
						float(cfg["enemy_patrol"]) * spd_mult,
						float(cfg["enemy_chase"]) * spd_mult,
						float(cfg["enemy_range"])
					)
					add_child(guard)
					guards.append(guard)

func unlock_door() -> void:
	if door_unlocked:
		return
	door_unlocked = true
	if door_node:
		door_node.queue_free()
		door_node = null

func _spawn_pickup(pos: Vector3, mat: Material, is_key: bool) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var mi := MeshInstance3D.new()
	if is_key:
		var m := TorusMesh.new()
		m.inner_radius = 0.16
		m.outer_radius = 0.30
		mi.mesh = m
		mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	else:
		var m := PrismMesh.new()
		m.size = Vector3(0.38, 0.56, 0.38)
		mi.mesh = m
	mi.material_override = mat
	root.add_child(mi)
	add_child(root)
	return root

func _emissive_mat(col: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m
