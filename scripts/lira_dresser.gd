class_name LiraDresser
extends RefCounted
## Lira, the Lantern Warden — Konsept Sayfasına Birebir Sadık 3D Giydirme & Fener Işığı
## Armature (0.01) ölçeğini her kemikte 100x MeterHolder ile dengeler:
## - Kobalt Mavi kapüşon + altın işlemeli ön şerit + yüz, koyu saç tutamları, kehribar gözler
## - Omuz mantosu + altın göğüs tokası + çapraz deri kayış + uzun altın şeritli kobalt pelerin
## - Çift deri kemer + altın toka + önü açık tunik etek + sol yanda 3 turkuaz iksir şişeli çanta + sağ yanda kese
## - Deri kolçaklar + katlı kahverengi deri çizmeler
## - Sağ elde pirinç kafesli kehribar Ruh Feneri (gerçek gölge atan ana OmniLight3D ışık kaynağı!)
## - Sol elde altın kancalı fener asası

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

static func _attach_meter_holder(skeleton: Skeleton3D, candidates: PackedStringArray) -> Node3D:
	var bname := _find_bone_name(skeleton, candidates)
	if bname.is_empty():
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = bname
	skeleton.add_child(att)

	var holder := Node3D.new()
	holder.name = "MeterHolder_" + bname
	# Hero_Lira.glb Armature scale=(0.01,0.01,0.01) -> 100x ile gerçek metre uzayı (net 1.0)
	holder.scale = Vector3(100.0, 100.0, 100.0)
	att.add_child(holder)
	return holder

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE, cast := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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

## Lira, the Lantern Warden konsept sayfasına sadık tam 3D giydirme + elindeki fenerden yayılan ana ışık.
static func spawn_lira(parent: Node3D) -> Dictionary:
	var result := {"root": null, "anim_player": null, "lantern_light": null, "lantern_fill": null}
	var packed := load(HERO_GLB_PATH) as PackedScene
	var rig_root: Node3D = packed.instantiate() as Node3D if packed else Node3D.new()

	rig_root.name = "LiraModel"
	parent.add_child(rig_root)

	# Konsept Sayfası Birebir Renk Paleti
	var cobalt := _make_mat(Color("#2c4c80"), 0.66, 0.06)          # Cobalt Blue
	var cobalt_deep := _make_mat(Color("#1d355e"), 0.72, 0.05)     # Derin Kobalt İç/Pelerin
	var gold := _make_mat(Color("#d8ae4e"), 0.26, 0.84, Color("#6e4e10"), 0.20) # Antique Gold
	var brass := _make_mat(Color("#7a623c"), 0.34, 0.78)           # Aged Brass (Fener & Asa)
	var leather := _make_mat(Color("#543622"), 0.74, 0.08)         # Kahverengi Deri (Çizme/Çanta/Kemer)
	var leather_dark := _make_mat(Color("#382316"), 0.78, 0.06)    # Koyu Deri Şerit
	var slate := _make_mat(Color("#2c303a"), 0.72, 0.08)           # Dark Slate (İçlik & Pantolon)
	var skin := _make_mat(Color("#f0c6a8"), 0.68, 0.0)             # Sıcak Ten
	var hair := _make_mat(Color("#191721"), 0.48, 0.10)            # Koyu Siyah-Lacivert Saç
	var amber := _make_mat(Color("#ffbe44"), 0.12, 0.05, Color("#ff9d1c"), 3.6) # Amber Glow
	var cyan := _make_mat(Color("#30e8ff"), 0.14, 0.15, Color("#1ad4f5"), 2.5)  # Cyan Crystal Vials

	# Temel Mixamo gövdesini Dark Slate (pantolon/iç kollar) ve koyu deri eklemler olarak boya
	_recolor_meshes(rig_root, slate, leather_dark)

	var skeleton := _find_first_by_type(rig_root, "Skeleton3D") as Skeleton3D
	var anim_player := _find_first_by_type(rig_root, "AnimationPlayer") as AnimationPlayer
	var lantern_light: OmniLight3D = null
	var lantern_fill: OmniLight3D = null

	if skeleton:
		# 1. KAFA: Yüz + Koyu Saç + Kehribar Gözler + Sivri Kobalt Kapüşon & Altın İşlemeli Ön Şerit
		var head_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Head", "mixamorig:Head", "Head"]))
		if head_h:
			var face := SphereMesh.new()
			face.radius = 0.112
			face.height = 0.23
			_add_mesh(head_h, face, skin, Vector3(0.0, 0.10, 0.028))

			var hair_back := SphereMesh.new()
			hair_back.radius = 0.122
			hair_back.height = 0.24
			_add_mesh(head_h, hair_back, hair, Vector3(0.0, 0.118, -0.022))

			# Yandan dökülen koyu saç tutamları + kahkül
			var lock := CapsuleMesh.new()
			lock.radius = 0.030
			lock.height = 0.19
			_add_mesh(head_h, lock, hair, Vector3(-0.094, 0.045, 0.045), Vector3(6.0, 0.0, 14.0))
			_add_mesh(head_h, lock, hair, Vector3(0.094, 0.045, 0.045), Vector3(6.0, 0.0, -14.0))
			var bangs := BoxMesh.new()
			bangs.size = Vector3(0.15, 0.055, 0.04)
			_add_mesh(head_h, bangs, hair, Vector3(-0.015, 0.165, 0.105), Vector3(14.0, 0.0, -10.0))

			# Parlayan Kehribar Gözler
			var eye := SphereMesh.new()
			eye.radius = 0.017
			eye.height = 0.034
			_add_mesh(head_h, eye, amber, Vector3(-0.038, 0.105, 0.126), Vector3.ZERO, Vector3.ONE, false)
			_add_mesh(head_h, eye, amber, Vector3(0.038, 0.105, 0.126), Vector3.ZERO, Vector3.ONE, false)

			# Derin Kobalt Mavi Kapüşon (üst kubbe + sivri arka uç + altın ön çerçeve)
			var hood_dome := SphereMesh.new()
			hood_dome.radius = 0.162
			hood_dome.height = 0.31
			_add_mesh(head_h, hood_dome, cobalt, Vector3(0.0, 0.135, -0.035), Vector3.ZERO, Vector3(1.05, 1.08, 1.15))

			var hood_peak := CylinderMesh.new()
			hood_peak.top_radius = 0.025
			hood_peak.bottom_radius = 0.165
			hood_peak.height = 0.30
			_add_mesh(head_h, hood_peak, cobalt, Vector3(0.0, 0.175, -0.095), Vector3(-34.0, 0.0, 0.0))

			var hood_gold := TorusMesh.new()
			hood_gold.inner_radius = 0.136
			hood_gold.outer_radius = 0.164
			_add_mesh(head_h, hood_gold, gold, Vector3(0.0, 0.105, 0.052), Vector3(78.0, 0.0, 0.0))

		# 2. GÖVDE, OMUZ MANTOSU, ÇAPRAZ KAYIŞ & UZUN PELERİN (Spine2)
		var spine_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Spine2", "mixamorig:Spine2", "Spine2"]))
		if spine_h:
			# Kobalt mavi üst tunik yelek + altın dikey şerit
			var tunic := CylinderMesh.new()
			tunic.top_radius = 0.18
			tunic.bottom_radius = 0.165
			tunic.height = 0.38
			_add_mesh(spine_h, tunic, cobalt, Vector3(0.0, -0.04, 0.0))

			var placket := BoxMesh.new()
			placket.size = Vector3(0.06, 0.34, 0.04)
			_add_mesh(spine_h, placket, gold, Vector3(0.0, -0.04, 0.155))

			# Konseptteki katmanlı kobalt omuz mantosu (capelet) + altın alt şerit + yuvarlak altın toka
			var capelet := CylinderMesh.new()
			capelet.top_radius = 0.16
			capelet.bottom_radius = 0.34
			capelet.height = 0.26
			_add_mesh(spine_h, capelet, cobalt, Vector3(0.0, 0.08, -0.015))

			var capelet_trim := TorusMesh.new()
			capelet_trim.inner_radius = 0.315
			capelet_trim.outer_radius = 0.345
			_add_mesh(spine_h, capelet_trim, gold, Vector3(0.0, -0.045, -0.015))

			var clasp := CylinderMesh.new()
			clasp.top_radius = 0.042
			clasp.bottom_radius = 0.042
			clasp.height = 0.03
			_add_mesh(spine_h, clasp, gold, Vector3(0.0, 0.145, 0.165), Vector3(90.0, 0.0, 0.0))

			# Çapraz deri omuz kayışı (sağ omuzdan sol kalçaya)
			var strap := BoxMesh.new()
			strap.size = Vector3(0.055, 0.56, 0.34)
			_add_mesh(spine_h, strap, leather, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.0, 34.0))

			# Uzun akan Kobalt Pelerin (arka + iki yan kanat + altın etek şeridi)
			var cape_main := BoxMesh.new()
			cape_main.size = Vector3(0.56, 1.02, 0.045)
			_add_mesh(spine_h, cape_main, cobalt_deep, Vector3(0.0, -0.34, -0.18), Vector3(13.0, 0.0, 0.0))

			var cape_trim := BoxMesh.new()
			cape_trim.size = Vector3(0.58, 0.05, 0.052)
			_add_mesh(spine_h, cape_trim, gold, Vector3(0.0, -0.82, -0.29), Vector3(13.0, 0.0, 0.0))

			# Omuz arkası altın rün deseni
			var back_rune := BoxMesh.new()
			back_rune.size = Vector3(0.18, 0.18, 0.03)
			_add_mesh(spine_h, back_rune, gold, Vector3(0.0, 0.02, -0.21), Vector3(12.0, 0.0, 45.0))

		# 3. BEL, ÇİFT KEMER, ÖNÜ AÇIK PALTO ETEĞİ & 3 TURKUAZ İKSİRLİ ÇANTA (Hips)
		var hips_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_Hips", "mixamorig:Hips", "Hips"]))
		if hips_h:
			# Çift deri kemer + altın toka
			var belt := CylinderMesh.new()
			belt.top_radius = 0.195
			belt.bottom_radius = 0.205
			belt.height = 0.10
			_add_mesh(hips_h, belt, leather, Vector3(0.0, 0.03, 0.0))

			var buckle := BoxMesh.new()
			buckle.size = Vector3(0.09, 0.08, 0.04)
			_add_mesh(hips_h, buckle, gold, Vector3(0.0, 0.03, 0.195))

			# Önü açık bölünmüş Kobalt palto etekleri (sol, sağ, arka) + altın alt şerit
			var flap_side := BoxMesh.new()
			flap_side.size = Vector3(0.19, 0.44, 0.26)
			_add_mesh(hips_h, flap_side, cobalt, Vector3(-0.15, -0.22, 0.02), Vector3(0.0, 0.0, -8.0))
			_add_mesh(hips_h, flap_side, cobalt, Vector3(0.15, -0.22, 0.02), Vector3(0.0, 0.0, 8.0))

			var flap_trim := BoxMesh.new()
			flap_trim.size = Vector3(0.20, 0.035, 0.27)
			_add_mesh(hips_h, flap_trim, gold, Vector3(-0.18, -0.43, 0.02), Vector3(0.0, 0.0, -8.0))
			_add_mesh(hips_h, flap_trim, gold, Vector3(0.18, -0.43, 0.02), Vector3(0.0, 0.0, 8.0))

			var flap_back := BoxMesh.new()
			flap_back.size = Vector3(0.38, 0.46, 0.06)
			_add_mesh(hips_h, flap_back, cobalt, Vector3(0.0, -0.23, -0.14), Vector3(8.0, 0.0, 0.0))

			# SOL YANDA: Deri Çanta + 3 Parlayan Turkuaz Aether İksir Şişesi
			var satchel := BoxMesh.new()
			satchel.size = Vector3(0.10, 0.22, 0.20)
			_add_mesh(hips_h, satchel, leather, Vector3(-0.23, -0.12, 0.05), Vector3(0.0, 0.0, -10.0))

			var vial := CylinderMesh.new()
			vial.top_radius = 0.022
			vial.bottom_radius = 0.022
			vial.height = 0.115
			_add_mesh(hips_h, vial, cyan, Vector3(-0.285, -0.12, -0.005), Vector3(0.0, 0.0, -10.0), Vector3.ONE, false)
			_add_mesh(hips_h, vial, cyan, Vector3(-0.285, -0.12, 0.050), Vector3(0.0, 0.0, -10.0), Vector3.ONE, false)
			_add_mesh(hips_h, vial, cyan, Vector3(-0.285, -0.12, 0.105), Vector3(0.0, 0.0, -10.0), Vector3.ONE, false)

			# SAĞ YANDA: Küçük Deri Kemer Kesesi
			var pouch := BoxMesh.new()
			pouch.size = Vector3(0.09, 0.14, 0.13)
			_add_mesh(hips_h, pouch, leather, Vector3(0.22, -0.08, 0.04))

		# 4. KOLÇAKLAR (Deri Eldiven/Kolçaklar)
		for side in [
			["mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "LeftForeArm"],
			["mixamorig_RightForeArm", "mixamorig:RightForeArm", "RightForeArm"],
		]:
			var arm_h := _attach_meter_holder(skeleton, PackedStringArray(side))
			if arm_h:
				var bracer := CylinderMesh.new()
				bracer.top_radius = 0.062
				bracer.bottom_radius = 0.052
				bracer.height = 0.22
				_add_mesh(arm_h, bracer, leather, Vector3(0.0, 0.14, 0.0))

		# 5. KATLI KAHVERENGİ DERİ ÇİZMELER (LeftLeg / RightLeg)
		for leg_side in [
			["mixamorig_LeftLeg", "mixamorig:LeftLeg", "LeftLeg"],
			["mixamorig_RightLeg", "mixamorig:RightLeg", "RightLeg"],
		]:
			var leg_h := _attach_meter_holder(skeleton, PackedStringArray(leg_side))
			if leg_h:
				var boot_shaft := CylinderMesh.new()
				boot_shaft.top_radius = 0.082
				boot_shaft.bottom_radius = 0.065
				boot_shaft.height = 0.34
				_add_mesh(leg_h, boot_shaft, leather, Vector3(0.0, 0.24, 0.0))

				var boot_cuff := CylinderMesh.new()
				boot_cuff.top_radius = 0.098
				boot_cuff.bottom_radius = 0.088
				boot_cuff.height = 0.085
				_add_mesh(leg_h, boot_cuff, leather_dark, Vector3(0.0, 0.09, 0.0))

		# 6. SAĞ EL: KONSEPTTEKİ PİRİNÇ KAFESLİ KEHRİBAR RUH FENERİ + GERÇEK ANA IŞIK KAYNAĞI!
		var hand_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_RightHand", "mixamorig:RightHand", "RightHand"]))
		if hand_h:
			# Fener tutma halkası (Aged Brass)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.042
			ring.outer_radius = 0.055
			_add_mesh(hand_h, ring, brass, Vector3(0.0, -0.02, 0.07), Vector3(0.0, 90.0, 0.0))

			# Piramit fener çatısı
			var roof := CylinderMesh.new()
			roof.top_radius = 0.02
			roof.bottom_radius = 0.115
			roof.height = 0.095
			roof.radial_segments = 6
			_add_mesh(hand_h, roof, brass, Vector3(0.0, -0.10, 0.07))

			# Alt taban + sivri alt uç (finial)
			var base_plate := CylinderMesh.new()
			base_plate.top_radius = 0.105
			base_plate.bottom_radius = 0.075
			base_plate.height = 0.055
			base_plate.radial_segments = 6
			_add_mesh(hand_h, base_plate, brass, Vector3(0.0, -0.32, 0.07))

			var finial := CylinderMesh.new()
			finial.top_radius = 0.045
			finial.bottom_radius = 0.006
			finial.height = 0.075
			_add_mesh(hand_h, finial, brass, Vector3(0.0, -0.38, 0.07))

			# 4 köşe pirinç kafes sütunu
			var pillar := CylinderMesh.new()
			pillar.top_radius = 0.012
			pillar.bottom_radius = 0.012
			pillar.height = 0.21
			for offset in [
				Vector3(-0.078, -0.21, -0.008),
				Vector3(0.078, -0.21, -0.008),
				Vector3(-0.078, -0.21, 0.148),
				Vector3(0.078, -0.21, 0.148),
			]:
				_add_mesh(hand_h, pillar, brass, offset)

			# Parlayan Kehribar Fener Camı / Alev Çekirdeği (gölge atmaz ki ışık dışarı engelsiz yayılsın!)
			var glass_core := CylinderMesh.new()
			glass_core.top_radius = 0.072
			glass_core.bottom_radius = 0.062
			glass_core.height = 0.185
			glass_core.radial_segments = 6
			_add_mesh(hand_h, glass_core, amber, Vector3(0.0, -0.21, 0.07), Vector3.ZERO, Vector3.ONE, false)

			# ANA DÜNYA IŞIĞI: Elindeki fenerden tüm labirente sıcak kehribar ışık + gerçek gölge yayar!
			lantern_light = OmniLight3D.new()
			lantern_light.light_color = Color("#ffae38")
			lantern_light.light_energy = 4.2
			lantern_light.omni_range = 14.0
			lantern_light.omni_attenuation = 1.45
			lantern_light.shadow_enabled = true
			lantern_light.shadow_bias = 0.08
			lantern_light.position = Vector3(0.0, -0.21, 0.12)
			hand_h.add_child(lantern_light)

			# YAKIN DOLGU IŞIĞI: Lira'nın pelerinini, yüzünü ve yakın zemini fener sıcaklığıyla aydınlatır
			lantern_fill = OmniLight3D.new()
			lantern_fill.light_color = Color("#ffd075")
			lantern_fill.light_energy = 1.15
			lantern_fill.omni_range = 4.6
			lantern_fill.shadow_enabled = false
			lantern_fill.position = Vector3(0.0, -0.18, 0.22)
			hand_h.add_child(lantern_fill)

		# 7. SOL EL: KONSEPTTEKİ KANCALI FENER ASASI (Hook Staff)
		var lhand_h := _attach_meter_holder(skeleton, PackedStringArray(["mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand"]))
		if lhand_h:
			var shaft := CylinderMesh.new()
			shaft.top_radius = 0.020
			shaft.bottom_radius = 0.022
			shaft.height = 1.15
			_add_mesh(lhand_h, shaft, leather_dark, Vector3(0.0, 0.0, 0.12), Vector3(85.0, 0.0, 0.0))

			var hook := TorusMesh.new()
			hook.inner_radius = 0.065
			hook.outer_radius = 0.090
			_add_mesh(lhand_h, hook, gold, Vector3(0.0, 0.04, 0.72), Vector3(0.0, 90.0, 0.0))

	if lantern_light == null:
		lantern_light = OmniLight3D.new()
		lantern_light.light_color = Color("#ffae38")
		lantern_light.light_energy = 4.2
		lantern_light.omni_range = 14.0
		lantern_light.shadow_enabled = true
		lantern_light.position = Vector3(0.45, 1.05, 0.35)
		rig_root.add_child(lantern_light)

	result["root"] = rig_root
	result["anim_player"] = anim_player
	result["lantern_light"] = lantern_light
	result["lantern_fill"] = lantern_fill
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
			_add_mesh(head_h, eye, glow_mat, Vector3(-0.045, 0.11, 0.14), Vector3.ZERO, Vector3.ONE, false)
			_add_mesh(head_h, eye, glow_mat, Vector3(0.045, 0.11, 0.14), Vector3.ZERO, Vector3.ONE, false)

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
