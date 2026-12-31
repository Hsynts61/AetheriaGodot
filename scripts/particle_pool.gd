class_name ParticlePool3D
extends Node3D
## Pro Mobile Game Studio — Sıfır-GC 3D Partikül Havuzu (72 ön-tahsisli MeshInstance3D).
## Mobil 60 FPS akıcılığını korumak için çalışma zamanında yeni düğüm oluşturmaz.

const POOL_SIZE := 72

var _items: Array[Dictionary] = []

func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	sphere.radial_segments = 6
	sphere.rings = 4

	for i in range(POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color.WHITE
		mi.material_override = mat
		mi.visible = false
		add_child(mi)
		_items.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"vel": Vector3.ZERO,
			"life": 0.0,
			"max_life": 0.5,
		})

func burst(origin: Vector3, color: Color, count: int = 12, speed: float = 3.8, lifetime: float = 0.55) -> void:
	var spawned := 0
	for item in _items:
		if item["active"]:
			continue
		var mi: MeshInstance3D = item["node"]
		var mat: StandardMaterial3D = item["mat"]
		mi.global_position = origin
		mi.scale = Vector3.ONE
		mi.visible = true
		mat.albedo_color = color
		var angle := randf() * TAU
		var elev := randf_range(0.35, 1.0)
		item["vel"] = Vector3(cos(angle) * speed * randf_range(0.5, 1.0), elev * speed, sin(angle) * speed * randf_range(0.5, 1.0))
		item["life"] = lifetime * randf_range(0.75, 1.15)
		item["max_life"] = item["life"]
		item["active"] = true
		spawned += 1
		if spawned >= count:
			break

func _physics_process(delta: float) -> void:
	for item in _items:
		if not item["active"]:
			continue
		item["life"] -= delta
		var mi: MeshInstance3D = item["node"]
		if item["life"] <= 0.0:
			item["active"] = false
			mi.visible = false
			continue
		var v: Vector3 = item["vel"]
		v.y -= 7.5 * delta
		item["vel"] = v
		mi.global_position += v * delta
		var t := clampf(item["life"] / item["max_life"], 0.0, 1.0)
		mi.scale = Vector3.ONE * (0.25 + t * 0.95)
