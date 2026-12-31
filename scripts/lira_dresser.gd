class_name LiraDresser
extends RefCounted
## Mixamo 360° iskeletli Hero_Lira.glb modelini yükler;
## Lira'nın yüzü, koyu saçları, kehribar gözleri, sivri kobalt kapüşonu, altın şeritli pelerini,
## turkuaz Aether kesesi ve elindeki parlayan Ruh Fenerini Skeleton3D kemiklerine (BoneAttachment3D) bağlar.
## Aynı zamanda 3 Gölge Bekçisi (AshWisp, ThornStalker, VoidArbiter) için de iskelet giydirmesi yapar.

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
	# Kısmi isim eşleştirme (Godot GLTF import ':' karakterini '_' yapabilir)
	for i in range(skeleton.get_bone_count()):
		var bname := skeleton.get_bone_name(i)
		for c in candidates:
			var short := c.split(":")[-1].to_lower()
			if bname.to_lower().ends_with(short):
				return bname
	return ""

static func _attach_to_bone(skeleton: Skeleton3D, candidates: PackedStringArray) -> BoneAttachment3D:
	var bname := _find_bone_name(skeleton, candidates)
	if bname.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bname
	skeleton.add_child(att)
	return att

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
	var rig_root: Node3D

	if packed:
		rig_root = packed.instantiate() as Node3D
	else:
		rig_root = Node3D.new()

	rig_root.name = "LiraModel"
	parent.add_child(rig_root)

	var cobalt := _make_mat(Color("#23478c"), 0.68, 0.06)
	var cobalt_deep := _make_mat(Color("#162f61"), 0.74, 0.05)
	var gold := _make_mat(Color("#deae3e"), 0.24, 0.84, Color("#735210"), 0.25)
	var leather := _make_mat(Color("#42291a"), 0.72, 0.08)
	var skin := _make_mat(Color("#f0c9ad"), 0.70, 0.0)
	var hair := _make_mat(Color("#18151f"), 0.52, 0.12)
	var amber := _make_mat(Color("#ffd24d"), 0.16, 0.05, Color("#ffaa1d"), 2.8)
	var cyan := _make_mat(Color("#2ce6fa"), 0.14, 0.15, Color("#1fd8f0"), 2.2)

	_recolor_meshes(rig_root, cobalt, leather)

	var skeleton := _find_first_by_type(rig_root, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_by_type(rig_root, "AnimationPlayer") as AnimationPlayer

	var lantern_light: OmniLight3D = null

	if skeleton:
		# Godot GLTF importer Mixamo'yu metre ölçeğine normalize eder (kafa ~0.12m)
		var head_att := _attach_to_bone(skeleton, PackedStringArray(["mixamorig:Head", "mixamorig_Head", "Head"]))
		if head_att:
			var face_sphere := SphereMesh.new()
			face_sphere.radius = 0.105
			face_sphere.height = 0.21
			_add_mesh(head_att, face_sphere, skin, Vector3(0.0, 0.09, 0.02))

			# Koyu saç kütlesi + yan tutamlar
			var hair_sphere := SphereMesh.new()
			hair_sphere.radius = 0.112
			hair_sphere.height = 0.22
			_add_mesh(head_att, hair_sphere, hair, Vector3(0.0, 0.11, -0.02))

			# Parlayan kehribar gözler
			var eye_mesh := SphereMesh.new()
			eye_mesh.radius = 0.016
			eye_mesh.height = 0.032
			_add_mesh(head_att, eye_mesh, amber, Vector3(-0.036, 0.095, 0.105))
			_add_mesh(head_att, eye_mesh, amber, Vector3(0.036, 0.095, 0.105))

			# Sivri Kobalt Kapüşon + Altın Şerit
			var hood := CylinderMesh.new()
			hood.top_radius = 0.02
			hood.bottom_radius = 0.155
			hood.height = 0.28
			_add_mesh(head_att, hood, cobalt, Vector3(0.0, 0.14, -0.045), Vector3(-22.0, 0.0, 0.0))

			var trim := TorusMesh.new()
			trim.inner_radius = 0.11
			trim.outer_radius = 0.132
			_add_mesh(head_att, trim, gold, Vector3(0.0, 0.095, 0.04), Vector3(78.0, 0.0, 0.0))

		# Sırt Pelerini (Spine2)
		var spine_att := _attach_to_bone(skeleton, PackedStringArray(["mixamorig:Spine2", "mixamorig_Spine2", "Spine2"]))
		if spine_att:
			var cape := BoxMesh.new()
			cape.size = Vector3(0.42, 0.72, 0.04)
			_add_mesh(spine_att, cape, cobalt_deep, Vector3(0.0, -0.22, -0.15), Vector3(12.0, 0.0, 0.0))

			var clasp := BoxMesh.new()
			clasp.size = Vector3(0.18, 0.05, 0.05)
			_add_mesh(spine_att, clasp, gold, Vector3(0.0, 0.11, 0.12))

		# Kemer & Turkuaz Aether İksir Kesesi (Hips)
		var hips_att := _attach_to_bone(skeleton, PackedStringArray(["mixamorig:Hips", "mixamorig_Hips", "Hips"]))
		if hips_att:
			var vial := CylinderMesh.new()
			vial.top_radius = 0.032
			vial.bottom_radius = 0.032
			vial.height = 0.11
			_add_mesh(hips_att, vial, cyan, Vector3(-0.18, -0.02, 0.06))
			_add_mesh(hips_att, vial, cyan, Vector3(-0.13, -0.04, 0.08))

		# Sağ Elde Kehribar Ruh Feneri (RightHand)
		var hand_att := _attach_to_bone(skeleton, PackedStringArray(["mixamorig:RightHand", "mixamorig_RightHand", "RightHand"]))
		if hand_att:
			var frame := CylinderMesh.new()
			frame.top_radius = 0.065
			frame.bottom_radius = 0.055
			frame.height = 0.19
			_add_mesh(hand_att, frame, gold, Vector3(0.0, -0.12, 0.05))

			var core := SphereMesh.new()
			core.radius = 0.052
			core.height = 0.11
			_add_mesh(hand_att, core, amber, Vector3(0.0, -0.12, 0.05))

			lantern_light = OmniLight3D.new()
			lantern_light.light_color = Color("#ffbf4a")
			lantern_light.light_energy = 1.55
			lantern_light.omni_range = 12.5
			lantern_light.shadow_enabled = true
			lantern_light.position = Vector3(0.0, -0.12, 0.05)
			hand_att.add_child(lantern_light)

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

## Gölge Bekçisi (AshWisp, ThornStalker, VoidArbiter) iskeletli 3D modelini oluşturur.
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
			glow_mat = _make_mat(Color("#26ecff"), 0.14, 0.12, Color("#1adfff"), 2.8)
			rig_root.scale = Vector3(1.12, 1.12, 1.12)
		"VoidArbiter":
			body_mat = _make_mat(Color("#120e1e"), 0.35, 0.55)
			accent_mat = _make_mat(Color("#f2bf38"), 0.20, 0.88, Color("#d9901a"), 0.85)
			glow_mat = _make_mat(Color("#ff204e"), 0.14, 0.10, Color("#ff1e56"), 3.2)
			rig_root.scale = Vector3(1.18, 1.18, 1.18)
		_: # AshWisp
			body_mat = _make_mat(Color("#1a1a24"), 0.82, 0.05)
			accent_mat = _make_mat(Color("#f5f2eb"), 0.24, 0.10)
			glow_mat = _make_mat(Color("#c44dff"), 0.15, 0.05, Color("#b838ff"), 2.9)
			rig_root.scale = Vector3(1.04, 1.04, 1.04)

	_recolor_meshes(rig_root, body_mat, accent_mat)

	var skeleton := _find_first_by_type(rig_root, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_by_type(rig_root, "AnimationPlayer") as AnimationPlayer

	if skeleton:
		var head_att := _attach_to_bone(skeleton, PackedStringArray(["mixamorig:Head", "mixamorig_Head", "Head"]))
		if head_att:
			var mask := SphereMesh.new()
			mask.radius = 0.115
			mask.height = 0.24
			_add_mesh(head_att, mask, accent_mat, Vector3(0.0, 0.09, 0.03))

			var eye := SphereMesh.new()
			eye.radius = 0.022
			eye.height = 0.044
			_add_mesh(head_att, eye, glow_mat, Vector3(-0.04, 0.10, 0.12))
			_add_mesh(head_att, eye, glow_mat, Vector3(0.04, 0.10, 0.12))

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
