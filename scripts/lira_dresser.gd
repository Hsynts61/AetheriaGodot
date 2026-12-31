class_name LiraDresser
extends RefCounted
## Mixamo 360° iskeletli Hero_Lira.glb modelini yükler;
## Armature'ın (0.01, 0.01, 0.01) ölçeğini her BoneAttachment3D içinde 100x ile dengeleyerek
## Lira'nın yüzü, koyu saçları, kehribar gözleri, sivri kobalt kapüşonu, altın şeritli pelerini,
## omuz zırhı, turkuaz Aether iksir kesesi ve elindeki parlayan Ruh Fenerini tam boyutta giydirir.

const HERO_GLB_PATH := "res://assets/models/characters/Hero_Lira.glb"

static func _make_mat(col: Color, rough := 0.65, metal := 0.08, emit := Color.BLACK, emit_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m

static func _find_first_by_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_first_by_type(child, type_name)
		if found:
			return found
	return null

static func _find_bone_name(skeleton: Skeleton3D, candidates: PackedStringArray) -> String:
	for c in candidates:
		if skeleton.find_bone(c) != -1:
			return c
	for i in range(skeleton.get_bone_count()):
		var bname := skeleton.get_bone_name(i)
		for c in candidates:
			var short := c.split(":")[-1].split("_")[-1].to_lower()
			if bname.to_lower().ends_with(short):
				return bname
	return ""

## Kemik bağlantısı oluşturur ve Armature'ın 0.01 ölçeğini 100x ile nötrleyerek metre cinsinden Node3D döndürür.
static func _attach_meter_holder(skeleton: Skeleton3D, candidates: PackedStringArray) -> Node3D:
	var bname := _find_bone_name(skeleton, candidates)
	if bname.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bname
	skeleton.add_child(att)

	var holder := Node3D.new()
	holder.name = "MeterHolder_" + bname
	# Hero_Lira.glb Armature scale=(0.01,0.01,0.01) -> 100x ile gerçek dünya metre ölçeği (net 1.0)
	holder.scale = Vector3(100.0, 100.0, 100.0)
	att.add_child(holder)
	return holder

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

static func _recolor_meshes(node: Node, primary: Material, secondary: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var is_joint := mi.name.to_lower().contains("joint") or mi.name.contains("001")
		mi.material_override = secondary if is_joint else primary
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_recolor_meshes(c, primary, secondary)

## Yüklenen Hero_Lira.glb modelini örnekler, Lira'nın tam görünümünü giydirir ve {root, anim_player, lantern_light} döndürür.
static func spawn_lira(parent: Node3D) -> Dictionary:
	var result := {"root": null, "anim_player": null, "lantern_light": null}
	var packed := load(HERO_GLB_PATH) as PackedScene
	var rig_root: Node3D = packed.instantiate() as Node3D if packed else Node3D.new()

	rig_root.name = "LiraModel"
	parent.add_child(rig_root)

	var cobalt := _make_mat(Color("#23478c"), 0.65, 0.08)
	var cobalt_deep := _make_mat(Color("#152c5b"), 0.72, 0.06)
	var gold := _make_mat(Color("#e3b341"), 0.24, 0.85, Color("#7a5710"), 0.22)
	var leather := _make_mat(Color("#472b1a"), 0.72, 0.08)
	var skin := _make_mat(Color("#f2cbb0"), 0.68, 0.0)
	var hair := _make_mat(Color("#18151f"), 0.50, 0.12)
	var amber := _make_mat(Color("#ffd24d"), 0.15, 0.05, Color("#ffaa1d"), 2.4)
	var cyan := _make_mat(Color("#2ce6fa"), 0.14, 0.15, Color("#1fd8f0"), 2.0)

	_recolor_meshes(rig_root, cobalt, leather)

	var skeleton := _find_first_by_type(rig_root, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_by_type(rig_root, "AnimationPlayer") as AnimationPlayer
	var lantern_light: OmniLight3D = null

	if skeleton:
		# 1. KAFA: Yüz + Koyu Saç Tutamları + Kehribar Gözler + Sivri Kobalt Kapüşon + Altın Şerit
		var head_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Head", "mixamorig:Head", "Head"]))
		if head_h:
			var face := SphereMesh.new()
			face.radius = 0.115
			face.height = 0.23
			_add_mesh(head_h, face, skin, Vector3(0.0, 0.10, 0.025))

			var hair_back := SphereMesh.new()
			hair_back.radius = 0.125
			hair_back.height = 0.25
			_add_mesh(head_h, hair_back, hair, Vector3(0.0, 0.115, -0.025))

			# Yan saç tutamları
			var lock := CapsuleMesh.new()
			lock.radius = 0.032
			lock.height = 0.18
			_add_mesh(head_h, lock, hair, Vector3(-0.095, 0.04, 0.04), Vector3(0.0, 0.0, 12.0))
			_add_mesh(head_h, lock, hair, Vector3(0.095, 0.04, 0.04), Vector3(0.0, 0.0, -12.0))

			# Parlayan kehribar gözler
			var eye := SphereMesh.new()
			eye.radius = 0.018
			eye.height = 0.036
			_add_mesh(head_h, eye, amber, Vector3(-0.04, 0.105, 0.125))
			_add_mesh(head_h, eye, amber, Vector3(0.04, 0.105, 0.125))

			# Sivri Kobalt Kapüşon + Altın Ön Şerit
			var hood := CylinderMesh.new()
			hood.top_radius = 0.025
			hood.bottom_radius = 0.185
			hood.height = 0.34
			_add_mesh(head_h, hood, cobalt, Vector3(0.0, 0.16, -0.055), Vector3(-26.0, 0.0, 0.0))

			var trim := TorusMesh.new()
			trim.inner_radius = 0.135
			trim.outer_radius = 0.165
			_add_mesh(head_h, trim, gold, Vector3(0.0, 0.10, 0.045), Vector3(80.0, 0.0, 0.0))

		# 2. GÖVDE & PELERİN: Kobalt Pelerin + Omuz Mantosu + Altın Göğüs Tokası (Spine2)
		var spine_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Spine2", "mixamorig:Spine2", "Spine2"]))
		if spine_h:
			# Omuz mantosu
			var mantle := CylinderMesh.new()
			mantle.top_radius = 0.18
			mantle.bottom_radius = 0.32
			mantle.height = 0.22
			_add_mesh(spine_h, mantle, cobalt, Vector3(0.0, 0.08, -0.01))

			# Akan arka pelerin
			var cape := BoxMesh.new()
			cape.size = Vector3(0.54, 0.92, 0.05)
			_add_mesh(spine_h, cape, cobalt_deep, Vector3(0.0, -0.28, -0.17), Vector3(14.0, 0.0, 0.0))

			# Pelerin altın kenar şeridi
			var cape_trim := BoxMesh.new()
			cape_trim.size = Vector3(0.56, 0.05, 0.055)
			_add_mesh(spine_h, cape_trim, gold, Vector3(0.0, -0.72, -0.28), Vector3(14.0, 0.0, 0.0))

			# Altın omuz/göğüs tokası
			var clasp := BoxMesh.new()
			clasp.size = Vector3(0.22, 0.06, 0.06)
			_add_mesh(spine_h, clasp, gold, Vector3(0.0, 0.12, 0.15))

		# 3. BEL & AETHER İKSİR KESESİ: Deri Kemer + Tunik Eteği + 2 Parlayan Turkuaz İksir (Hips)
		var hips_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Hips", "mixamorig:Hips", "Hips"]))
		if hips_h:
			var belt := CylinderMesh.new()
			belt.top_radius = 0.19
			belt.bottom_radius = 0.20
			belt.height = 0.08
			_add_mesh(hips_h, belt, leather, Vector3(0.0, 0.02, 0.0))

			var skirt := CylinderMesh.new()
			skirt.top_radius = 0.19
			skirt.bottom_radius = 0.30
			skirt.height = 0.34
			_add_mesh(hips_h, skirt, cobalt_deep, Vector3(0.0, -0.16, 0.0))

			var vial := CylinderMesh.new()
			vial.top_radius = 0.04
			vial.bottom_radius = 0.04
			vial.height = 0.14
			_add_mesh(hips_h, vial, cyan, Vector3(-0.22, -0.02, 0.06))
			_add_mesh(hips_h, vial, cyan, Vector3(-0.16, -0.04, 0.10))

		# 4. SAĞ EL: Altın Kafesli Kehribar Ruh Feneri + Sıcak OmniLight3D (RightHand)
		var hand_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_RightHand", "mixamorig:RightHand", "RightHand"]))
		if hand_h:
			var cap_top := CylinderMesh.new()
			cap_top.top_radius = 0.02
			cap_top.bottom_radius = 0.09
			cap_top.height = 0.07
			_add_mesh(hand_h, cap_top, gold, Vector3(0.0, -0.06, 0.08))

			var cage := CylinderMesh.new()
			cage.top_radius = 0.075
			cage.bottom_radius = 0.065
			cage.height = 0.22
			_add_mesh(hand_h, cage, gold, Vector3(0.0, -0.18, 0.08))

			var flame := SphereMesh.new()
			flame.radius = 0.068
			flame.height = 0.14
			_add_mesh(hand_h, flame, amber, Vector3(0.0, -0.18, 0.08))

			lantern_light = OmniLight3D.new()
			lantern_light.light_color = Color("#ffbf4a")
			lantern_light.light_energy = 1.55
			lantern_light.omni_range = 12.5
			lantern_light.shadow_enabled = true
			lantern_light.position = Vector3(0.0, -0.18, 0.08)
			hand_h.add_child(lantern_light)

	if lantern_light == null:
		lantern_light = OmniLight3D.new()
		lantern_light.light_color = Color("#ffbf4a")
		lantern_light.light_energy = 1.55
		lantern_light.omni_range = 12.5
		lantern_light.position = Vector3(0.35, 1.15, 0.35)
		rig_root.add_child(lantern_light)

	result["root"] = rig_root
	result["anim_player"] = anim_player
	result["lantern_light"] = lantern_light
	return result

## Gölge Bekçisi (AshWisp, ThornStalker, VoidArbiter) iskeletli 3D modelini tam ölçekte giydirir.
static func spawn_guard_model(parent: Node3D, enemy_type: String) -> Dictionary:
	var result := {"root": null, "anim_player": null, "glow_mat": null}
	var packed := load(HERO_GLB_PATH) as PackedScene
	var rig_root: Node3D = packed.instantiate() as Node3D if packed else Node3D.new()
	rig_root.name = "GuardModel_" + enemy_type
	parent.add_child(rig_root)

	var body_mat: StandardMaterial3D
	var accent_mat: StandardMaterial3D
	var glow_mat: StandardMaterial3D

	match enemy_type:
		"ThornStalker":
			body_mat = _make_mat(Color("#4f5753"), 0.85, 0.08)
			accent_mat = _make_mat(Color("#388c34"), 0.82, 0.04)
			glow_mat = _make_mat(Color("#26ecff"), 0.14, 0.12, Color("#1adfff"), 2.4)
			rig_root.scale = Vector3(1.12, 1.12, 1.12)
		"VoidArbiter":
			body_mat = _make_mat(Color("#120e1e"), 0.35, 0.55)
			accent_mat = _make_mat(Color("#f2bf38"), 0.20, 0.88, Color("#d9901a"), 0.75)
			glow_mat = _make_mat(Color("#ff204e"), 0.14, 0.10, Color("#ff1e56"), 2.8)
			rig_root.scale = Vector3(1.18, 1.18, 1.18)
		_: # AshWisp
			body_mat = _make_mat(Color("#1a1a24"), 0.82, 0.05)
			accent_mat = _make_mat(Color("#f5f2eb"), 0.24, 0.10)
			glow_mat = _make_mat(Color("#c44dff"), 0.15, 0.05, Color("#b838ff"), 2.5)
			rig_root.scale = Vector3(1.04, 1.04, 1.04)

	_recolor_meshes(rig_root, body_mat, accent_mat)

	var skeleton := _find_first_by_type(rig_root, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_by_type(rig_root, "AnimationPlayer") as AnimationPlayer

	if skeleton:
		var head_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Head", "mixamorig:Head", "Head"]))
		if head_h:
			var mask := SphereMesh.new()
			mask.radius = 0.135
			mask.height = 0.28
			_add_mesh(head_h, mask, accent_mat, Vector3(0.0, 0.10, 0.03))

			var eye := SphereMesh.new()
			eye.radius = 0.028
			eye.height = 0.056
			_add_mesh(head_h, eye, glow_mat, Vector3(-0.045, 0.11, 0.14))
			_add_mesh(head_h, eye, glow_mat, Vector3(0.045, 0.11, 0.14))

		var spine_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Spine2", "mixamorig:Spine2", "Spine2"]))
		if spine_h:
			var cloak := BoxMesh.new()
			cloak.size = Vector3(0.56, 0.95, 0.06)
			_add_mesh(spine_h, cloak, body_mat, Vector3(0.0, -0.26, -0.17), Vector3(12.0, 0.0, 0.0))

	result["root"] = rig_root
	result["anim_player"] = anim_player
	result["glow_mat"] = glow_mat
	return result

## AnimationPlayer içinde isim eşleştirerek (idle / walk / run) yumuşak geçiş yapar.
static func play_matching_anim(anim_player: AnimationPlayer, target: String, speed_scale := 1.0) -> void:
	if anim_player == null:
		return
	var anims := anim_player.get_animation_list()
	var chosen := ""
	for a in anims:
		if a.to_lower().contains(target.to_lower()):
			chosen = a
			break
	if chosen.is_empty() and anims.size() > 0:
		chosen = anims[0]
	if chosen.is_empty():
		return
	anim_player.speed_scale = speed_scale
	if anim_player.current_animation != chosen:
		anim_player.play(chosen, 0.18)
