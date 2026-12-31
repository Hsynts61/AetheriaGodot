extends Node
## Pro Mobile Game Studio — Versiyonlu & Bozulma Korumalı Kalıcı Kayıt Sistemi
## user://aetheria_save_v2.json üzerinden Aether bankası, yükseltmeler, skor ve ayarları saklar.

const SAVE_PATH := "user://aetheria_save_v2.json"
const SAVE_VERSION := 2

signal data_changed

var data: Dictionary = {}

func _ready() -> void:
	load_save()

func _default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"aether_bank": 120,
		"high_score": 0,
		"best_stars": [0, 0, 0],
		"upgrades": {
			"lantern": 0,
			"boots": 0,
			"cloak": 0,
			"vitality": 0,
		},
		"settings": {
			"brightness": 130,
			"muted": false,
			"haptics": true,
			"debug_fps": false,
		},
		"ftue_seen": false,
	}

func load_save() -> void:
	var defaults := _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		data = defaults
		save_now()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		data = defaults
		return

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: Bozuk kayıt dosyası tespit edildi, varsayılanlara dönüldü.")
		data = defaults
		save_now()
		return

	# Alan bazlı güvenli birleştirme (migration-safe)
	data = defaults
	data["aether_bank"] = int(parsed.get("aether_bank", defaults["aether_bank"]))
	data["high_score"] = int(parsed.get("high_score", 0))
	data["ftue_seen"] = bool(parsed.get("ftue_seen", false))

	var stars = parsed.get("best_stars", [0, 0, 0])
	if typeof(stars) == TYPE_ARRAY and stars.size() >= 3:
		data["best_stars"] = [int(stars[0]), int(stars[1]), int(stars[2])]

	var upg = parsed.get("upgrades", {})
	if typeof(upg) == TYPE_DICTIONARY:
		for k in data["upgrades"].keys():
			data["upgrades"][k] = int(upg.get(k, 0))

	var st = parsed.get("settings", {})
	if typeof(st) == TYPE_DICTIONARY:
		data["settings"]["brightness"] = clampi(int(st.get("brightness", 130)), 60, 220)
		data["settings"]["muted"] = bool(st.get("muted", false))
		data["settings"]["haptics"] = bool(st.get("haptics", true))
		data["settings"]["debug_fps"] = bool(st.get("debug_fps", false))

func save_now() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
	data_changed.emit()

func add_aether(amount: int) -> void:
	data["aether_bank"] = maxi(0, int(data["aether_bank"]) + amount)
	save_now()

func spend_aether(amount: int) -> bool:
	if int(data["aether_bank"]) < amount:
		return false
	data["aether_bank"] = int(data["aether_bank"]) - amount
	save_now()
	return true

func get_upgrade_level(id: String) -> int:
	return int(data["upgrades"].get(id, 0))

func set_upgrade_level(id: String, lvl: int) -> void:
	data["upgrades"][id] = lvl
	save_now()

func record_run(level_idx: int, score: int, stars: int) -> void:
	if score > int(data["high_score"]):
		data["high_score"] = score
	if level_idx >= 0 and level_idx < 3:
		data["best_stars"][level_idx] = maxi(int(data["best_stars"][level_idx]), stars)
	save_now()
