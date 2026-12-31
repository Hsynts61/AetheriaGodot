class_name MinimapControl
extends Control
## Canlı 2D Mini Harita — Duvarlar, Lira, Anahtarlar, Çıkış Portalı ve Kartal Görüşü Bekçileri

var game_manager: Node = null

func _ready() -> void:
	custom_minimum_size = Vector2(104, 90)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.09, 0.84), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#eab308", 0.55), false, 1.5)

	if game_manager == null or game_manager.maze_builder == null:
		return
	var mb: MazeBuilder = game_manager.maze_builder
	if mb.map_width <= 0 or mb.map_height <= 0:
		return

	var pad := 5.0
	var cell_w := (size.x - pad * 2.0) / float(mb.map_width)
	var cell_h := (size.y - pad * 2.0) / float(mb.map_height)
	var cell := minf(cell_w, cell_h)
	var ox := (size.x - cell * mb.map_width) * 0.5
	var oy := (size.y - cell * mb.map_height) * 0.5

	# Duvarlar
	for gz in range(mb.map_height):
		var row := String(mb.map_rows[gz])
		for gx in range(mb.map_width):
			if row.substr(gx, 1) == "#":
				draw_rect(Rect2(ox + gx * cell, oy + gz * cell, cell, cell), Color(0.32, 0.42, 0.55, 0.85), true)

	# Anahtarlar
	for k in mb.keys:
		if k["collected"]:
			continue
		var kp := _world_to_mini(k["pos"], ox, oy, cell)
		draw_circle(kp, maxf(2.4, cell * 0.34), Color("#facc15"))

	# Çıkış Portalı
	var xp := _world_to_mini(mb.exit_pos, ox, oy, cell)
	draw_circle(xp, maxf(2.8, cell * 0.40), Color("#4ade80") if mb.door_unlocked else Color("#f97316"))

	# Gölge Bekçileri (Kartal Görüşü veya yüksek farkındalıkta parlak)
	var eagle := bool(game_manager.player.eagle_vision) if game_manager.player else false
	for g in mb.guards:
		var gp := _world_to_mini(g.global_position, ox, oy, cell)
		var col := Color("#38bdf8") if g.is_stunned() else (Color("#f43f5e") if (eagle or g.awareness > 0.3) else Color("#fb7185", 0.65))
		draw_circle(gp, maxf(2.5, cell * 0.36), col)

	# Lira
	if game_manager.player:
		var pp := _world_to_mini(game_manager.player.global_position, ox, oy, cell)
		draw_circle(pp, maxf(3.0, cell * 0.44), Color("#38bdf8"))
		draw_arc(pp, maxf(3.0, cell * 0.44), 0.0, TAU, 16, Color("#fef08a"), 1.3, true)

func _world_to_mini(wpos: Vector3, ox: float, oy: float, cell: float) -> Vector2:
	var gx := wpos.x / LevelData.TILE_SIZE
	var gz := wpos.z / LevelData.TILE_SIZE
	return Vector2(ox + (gx + 0.5) * cell, oy + (gz + 0.5) * cell)
