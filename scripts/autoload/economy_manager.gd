extends Node
## Pro Mobile Game Studio — Ekonomi & Denge Formülleri
## Üstel maliyet (exponential cost) + azalan/dengeli verim ile erken kilitlenmeyi ve snowball'u önler.

const UPGRADE_DEFS := [
	{
		"id": "lantern",
		"name": "Fener Alevi",
		"icon": "[ALEV]",
		"desc": "Fener ışığı ve Parlama sersemletme menzilini artırır.",
		"max_level": 5,
		"base_cost": 160,
		"cost_scale": 1.65,
	},
	{
		"id": "boots",
		"name": "Çevik Çizmeler",
		"icon": "[HIZ]",
		"desc": "Koşu hızını artırır ve Takla bekleme süresini kısaltır.",
		"max_level": 5,
		"base_cost": 180,
		"cost_scale": 1.65,
	},
	{
		"id": "cloak",
		"name": "Gölge Pelerini",
		"icon": "[GIZ]",
		"desc": "Gölge Bekçilerinin seni fark etme hızını ve menzilini azaltır.",
		"max_level": 5,
		"base_cost": 200,
		"cost_scale": 1.70,
	},
	{
		"id": "vitality",
		"name": "Ruh Zırhı",
		"icon": "[CAN]",
		"desc": "Maksimum canını kalıcı olarak +1 artırır.",
		"max_level": 3,
		"base_cost": 280,
		"cost_scale": 1.85,
	},
]

func get_upgrade_cost(def: Dictionary, current_level: int) -> int:
	if current_level >= int(def["max_level"]):
		return -1
	var raw := float(def["base_cost"]) * pow(float(def["cost_scale"]), float(current_level))
	return int(round(raw / 10.0) * 10)

func buy_upgrade(id: String) -> bool:
	for def in UPGRADE_DEFS:
		if def["id"] == id:
			var lvl := SaveManager.get_upgrade_level(id)
			var cost := get_upgrade_cost(def, lvl)
			if cost < 0:
				return false
			if SaveManager.spend_aether(cost):
				SaveManager.set_upgrade_level(id, lvl + 1)
				return true
	return false

func compute_player_stats() -> Dictionary:
	var lan := SaveManager.get_upgrade_level("lantern")
	var boo := SaveManager.get_upgrade_level("boots")
	var clk := SaveManager.get_upgrade_level("cloak")
	var vit := SaveManager.get_upgrade_level("vitality")

	return {
		"max_health": 3 + vit,
		"walk_speed": 4.2 + boo * 0.25,
		"run_speed": 8.4 + boo * 0.42,
		"sprint_speed": 12.2 + boo * 0.55,
		"vault_cooldown": maxf(0.55, 1.05 - boo * 0.10),
		"lantern_range": 12.5 + lan * 1.4,
		"flare_radius": 5.6 + lan * 0.85,
		"flare_stun_duration": 3.0 + lan * 0.45,
		"flare_cooldown": maxf(7.0, 12.0 - lan * 0.8),
		"stealth_detection_factor": maxf(0.55, 1.0 - clk * 0.085),
	}

func compute_combo_multiplier(combo_count: int) -> int:
	if combo_count <= 1:
		return 1
	return mini(5, combo_count)
