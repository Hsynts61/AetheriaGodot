class_name HUDController
extends Control
## Pro Mobile Game Studio — Mobil-Öncelikli Türkçe HUD, Ayarlar, Mabed Dükkanı & Başparmak Kontrolleri
## Godot varsayılan fontunda %100 net görünen emoji-siz (sıfır tofu kutusu) tipografi.

@onready var gm: GameManager = get_node("/root/Main")

var lbl_title: Label
var lbl_obj: Label
var lbl_hearts: Label
var lbl_keys: Label
var lbl_shards: Label
var lbl_score: Label
var lbl_timer: Label
var lbl_combo: Label
var lbl_toast: Label
var lbl_fps: Label

var tab_btns: Array[Button] = []
var btn_stealth: Button
var btn_sprint: Button
var btn_eagle: Button
var btn_flare: Button
var btn_vault: Button

var joystick: VirtualJoystick
var minimap: MinimapControl
var damage_flash: ColorRect

var settings_panel: PanelContainer
var bright_val_lbl: Label
var bright_slider: HSlider
var btn_mute: Button
var btn_haptic: Button

var overlay: ColorRect
var ov_title: Label
var ov_sub: Label
var ov_stats: Label
var btn_primary: Button
var btn_shop: Button
var btn_restart: Button

var shop_modal: ColorRect
var shop_bank_lbl: Label
var shop_list: VBoxContainer

var _toast_timer := 0.0
var _flash_alpha := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_refresh_shop_preview()

func _input(event: InputEvent) -> void:
	if overlay and overlay.visible and not (shop_modal and shop_modal.visible):
		if event is InputEventKey and event.pressed and not event.echo:
			var kev := event as InputEventKey
			if kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER or kev.keycode == KEY_SPACE:
				gm.start_game()
				get_viewport().set_input_as_handled()

func _panel_style(bg: Color, border: Color, radius := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb

func _btn_style(bg: Color, border: Color, radius := 10) -> StyleBoxFlat:
	var sb := _panel_style(bg, border, radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _build_ui() -> void:
	# 0. Hasar Kırmızı Flaş
	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.color = Color(0.88, 0.11, 0.28, 0.0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(damage_flash)

	# 1. Üst HUD Barı (Taşmasız Mobil Safe-Area)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10
	top_bar.offset_right = -10
	top_bar.offset_top = 10
	top_bar.offset_bottom = 86
	top_bar.add_theme_constant_override("separation", 8)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Sol Kart: Lira Portre + Bölüm + Hedef + Can/Anahtar/Aether
	var left_card := PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.05, 0.09, 0.84), Color("#eab308", 0.45)))
	top_bar.add_child(left_card)

	var l_hbox := HBoxContainer.new()
	l_hbox.add_theme_constant_override("separation", 8)
	left_card.add_child(l_hbox)

	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/art/characters/Lira.png") as Texture2D
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(44, 44)
	l_hbox.add_child(portrait)

	var l_vbox := VBoxContainer.new()
	l_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_hbox.add_child(l_vbox)

	lbl_title = Label.new()
	lbl_title.text = "YOSUNLU TAPINAK • B1"
	lbl_title.add_theme_font_size_override("font_size", 13)
	lbl_title.add_theme_color_override("font_color", Color("#fde68a"))
	lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_vbox.add_child(lbl_title)

	lbl_obj = Label.new()
	lbl_obj.text = "Anahtarı Bul (0/1)"
	lbl_obj.add_theme_font_size_override("font_size", 11)
	lbl_obj.add_theme_color_override("font_color", Color("#93c5fd"))
	l_vbox.add_child(lbl_obj)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	l_vbox.add_child(stats_row)

	lbl_hearts = Label.new()
	lbl_hearts.text = "CAN 3/3"
	lbl_hearts.add_theme_font_size_override("font_size", 12)
	lbl_hearts.add_theme_color_override("font_color", Color("#fb7185"))
	stats_row.add_child(lbl_hearts)

	lbl_keys = Label.new()
	lbl_keys.text = "K:0/1"
	lbl_keys.add_theme_font_size_override("font_size", 12)
	lbl_keys.add_theme_color_override("font_color", Color("#facc15"))
	stats_row.add_child(lbl_keys)

	lbl_shards = Label.new()
	lbl_shards.text = "A:0/5"
	lbl_shards.add_theme_font_size_override("font_size", 12)
	lbl_shards.add_theme_color_override("font_color", Color("#22d3ee"))
	stats_row.add_child(lbl_shards)

	# Sağ Kart: Skor + Süre + B1/B2/B3 + Ayarlar + Duraklat
	var right_card := PanelContainer.new()
	right_card.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.05, 0.09, 0.84), Color("#eab308", 0.45)))
	top_bar.add_child(right_card)

	var r_vbox := VBoxContainer.new()
	r_vbox.add_theme_constant_override("separation", 4)
	right_card.add_child(r_vbox)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_END
	score_row.add_theme_constant_override("separation", 8)
	r_vbox.add_child(score_row)

	lbl_score = Label.new()
	lbl_score.text = "0"
	lbl_score.add_theme_font_size_override("font_size", 12)
	score_row.add_child(lbl_score)

	lbl_timer = Label.new()
	lbl_timer.text = "00:00"
	lbl_timer.add_theme_font_size_override("font_size", 12)
	lbl_timer.add_theme_color_override("font_color", Color("#38bdf8"))
	score_row.add_child(lbl_timer)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	r_vbox.add_child(tab_row)

	for i in range(3):
		var tb := Button.new()
		tb.text = "B%d" % (i + 1)
		tb.add_theme_font_size_override("font_size", 11)
		tb.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.25), 8))
		var idx := i
		tb.pressed.connect(func(): gm.load_level(idx, true))
		tab_row.add_child(tb)
		tab_btns.append(tb)

	var btn_set := Button.new()
	btn_set.text = "ISIK"
	btn_set.add_theme_font_size_override("font_size", 10)
	btn_set.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.08), Color("#eab308", 0.5), 8))
	btn_set.pressed.connect(_toggle_settings)
	tab_row.add_child(btn_set)

	var btn_pause := Button.new()
	btn_pause.text = "||"
	btn_pause.add_theme_font_size_override("font_size", 11)
	btn_pause.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.25), 8))
	btn_pause.pressed.connect(func(): gm.toggle_pause())
	tab_row.add_child(btn_pause)

	# 2. Canlı Mini Harita (Sağ Üst)
	minimap = MinimapControl.new()
	minimap.game_manager = gm
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -114
	minimap.offset_right = -10
	minimap.offset_top = 94
	minimap.offset_bottom = 184
	add_child(minimap)

	# 3. Kombo Rozeti & FPS Göstergesi (Sol Üst)
	lbl_combo = Label.new()
	lbl_combo.text = "COMBO x2"
	lbl_combo.visible = false
	lbl_combo.position = Vector2(12, 96)
	lbl_combo.add_theme_font_size_override("font_size", 14)
	lbl_combo.add_theme_color_override("font_color", Color("#facc15"))
	add_child(lbl_combo)

	lbl_fps = Label.new()
	lbl_fps.text = "FPS: 60"
	lbl_fps.visible = bool(SaveManager.data["settings"]["debug_fps"])
	lbl_fps.position = Vector2(12, 122)
	lbl_fps.add_theme_font_size_override("font_size", 12)
	lbl_fps.add_theme_color_override("font_color", Color("#7dd3fc"))
	add_child(lbl_fps)

	# 4. Toast Bildirim Şeridi (Mini haritanın hemen altında, sıfır çakışma)
	lbl_toast = Label.new()
	lbl_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_toast.offset_left = 20
	lbl_toast.offset_right = -20
	lbl_toast.offset_top = 192
	lbl_toast.offset_bottom = 222
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.add_theme_font_size_override("font_size", 13)
	lbl_toast.add_theme_color_override("font_color", Color("#fde68a"))
	lbl_toast.visible = false
	add_child(lbl_toast)

	# 5. Ayarlar Popover (Parlaklık, Ses, Titreşim, FPS)
	settings_panel = PanelContainer.new()
	settings_panel.visible = false
	settings_panel.position = Vector2(12, 94)
	settings_panel.custom_minimum_size = Vector2(250, 140)
	settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.12, 0.95), Color("#eab308", 0.65)))
	add_child(settings_panel)

	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 8)
	settings_panel.add_child(sp_vb)

	var br_row := HBoxContainer.new()
	sp_vb.add_child(br_row)
	var br_t := Label.new()
	br_t.text = "PARLAKLIK"
	br_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	br_t.add_theme_font_size_override("font_size", 12)
	br_t.add_theme_color_override("font_color", Color("#fde68a"))
	br_row.add_child(br_t)
	bright_val_lbl = Label.new()
	bright_val_lbl.text = "%d%%" % int(SaveManager.data["settings"]["brightness"])
	bright_val_lbl.add_theme_font_size_override("font_size", 12)
	bright_val_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	br_row.add_child(bright_val_lbl)

	bright_slider = HSlider.new()
	bright_slider.min_value = 60
	bright_slider.max_value = 220
	bright_slider.step = 5
	bright_slider.value = int(SaveManager.data["settings"]["brightness"])
	bright_slider.value_changed.connect(func(v):
		bright_val_lbl.text = "%d%%" % int(v)
		gm.apply_brightness(int(v))
	)
	sp_vb.add_child(bright_slider)

	var tog_row := HBoxContainer.new()
	tog_row.add_theme_constant_override("separation", 6)
	sp_vb.add_child(tog_row)

	btn_mute = Button.new()
	btn_mute.text = "Ses: KAPALI" if SaveManager.data["settings"]["muted"] else "Ses: ACIK"
	btn_mute.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_mute.pressed.connect(func():
		SaveManager.data["settings"]["muted"] = not SaveManager.data["settings"]["muted"]
		SaveManager.save_now()
		btn_mute.text = "Ses: KAPALI" if SaveManager.data["settings"]["muted"] else "Ses: ACIK"
	)
	tog_row.add_child(btn_mute)

	btn_haptic = Button.new()
	btn_haptic.text = "Titresim: ON" if SaveManager.data["settings"]["haptics"] else "Titresim: OFF"
	btn_haptic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_haptic.pressed.connect(func():
		SaveManager.data["settings"]["haptics"] = not SaveManager.data["settings"]["haptics"]
		SaveManager.save_now()
		btn_haptic.text = "Titresim: ON" if SaveManager.data["settings"]["haptics"] else "Titresim: OFF"
	)
	tog_row.add_child(btn_haptic)

	var btn_fps := Button.new()
	btn_fps.text = "FPS"
	btn_fps.pressed.connect(func():
		SaveManager.data["settings"]["debug_fps"] = not SaveManager.data["settings"]["debug_fps"]
		SaveManager.save_now()
		lbl_fps.visible = SaveManager.data["settings"]["debug_fps"]
	)
	tog_row.add_child(btn_fps)

	# 6. Alt Başparmak Kontrol Güvertesi (Sol Joystick + Sağ Aksiyonlar >= 56dp)
	joystick = VirtualJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 16
	joystick.offset_right = 148
	joystick.offset_top = -150
	joystick.offset_bottom = -18
	joystick.vector_changed.connect(func(v):
		if gm.player:
			gm.player.joystick_input = v
	)
	add_child(joystick)

	var right_deck := VBoxContainer.new()
	right_deck.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	right_deck.offset_left = -236
	right_deck.offset_right = -14
	right_deck.offset_top = -150
	right_deck.offset_bottom = -16
	right_deck.alignment = BoxContainer.ALIGNMENT_END
	right_deck.add_theme_constant_override("separation", 10)
	add_child(right_deck)

	var stance_row := HBoxContainer.new()
	stance_row.alignment = BoxContainer.ALIGNMENT_END
	stance_row.add_theme_constant_override("separation", 8)
	right_deck.add_child(stance_row)

	btn_stealth = Button.new()
	btn_stealth.text = "GİZLİ"
	btn_stealth.custom_minimum_size = Vector2(78, 38)
	btn_stealth.add_theme_stylebox_override("normal", _btn_style(Color(0.05, 0.09, 0.16, 0.88), Color("#38bdf8", 0.6)))
	btn_stealth.pressed.connect(func():
		if gm.player:
			gm.player.mobile_stealth = not gm.player.mobile_stealth
			if gm.player.mobile_stealth:
				gm.player.mobile_sprint = false
	)
	stance_row.add_child(btn_stealth)

	btn_sprint = Button.new()
	btn_sprint.text = "SPRINT"
	btn_sprint.custom_minimum_size = Vector2(86, 38)
	btn_sprint.add_theme_stylebox_override("normal", _btn_style(Color(0.05, 0.09, 0.16, 0.88), Color("#eab308", 0.6)))
	btn_sprint.pressed.connect(func():
		if gm.player:
			gm.player.mobile_sprint = not gm.player.mobile_sprint
			if gm.player.mobile_sprint:
				gm.player.mobile_stealth = false
	)
	stance_row.add_child(btn_sprint)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_END
	act_row.add_theme_constant_override("separation", 10)
	right_deck.add_child(act_row)

	btn_eagle = Button.new()
	btn_eagle.text = "KARTAL"
	btn_eagle.custom_minimum_size = Vector2(62, 62)
	btn_eagle.add_theme_font_size_override("font_size", 11)
	btn_eagle.add_theme_stylebox_override("normal", _btn_style(Color(0.05, 0.14, 0.28, 0.92), Color("#38bdf8"), 31))
	btn_eagle.pressed.connect(func(): if gm.player: gm.player.toggle_eagle_vision())
	act_row.add_child(btn_eagle)

	btn_flare = Button.new()
	btn_flare.text = "PARLA"
	btn_flare.custom_minimum_size = Vector2(64, 64)
	btn_flare.add_theme_font_size_override("font_size", 11)
	btn_flare.add_theme_stylebox_override("normal", _btn_style(Color(0.35, 0.11, 0.05, 0.94), Color("#fb923c"), 32))
	btn_flare.pressed.connect(func(): if gm.player: gm.player.trigger_flare())
	act_row.add_child(btn_flare)

	btn_vault = Button.new()
	btn_vault.text = "TAKLA"
	btn_vault.custom_minimum_size = Vector2(74, 74)
	btn_vault.add_theme_font_size_override("font_size", 12)
	btn_vault.add_theme_stylebox_override("normal", _btn_style(Color("#b45309"), Color("#fef08a"), 37))
	btn_vault.pressed.connect(func(): if gm.player: gm.player.trigger_vault())
	act_row.add_child(btn_vault)

	# 7. Başlangıç / Duraklatma / Bölüm Sonu Overlay
	overlay = ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.08, 0.88)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var ov_center := VBoxContainer.new()
	ov_center.set_anchors_preset(Control.PRESET_CENTER)
	ov_center.offset_left = -210
	ov_center.offset_right = 210
	ov_center.offset_top = -220
	ov_center.offset_bottom = 220
	ov_center.alignment = BoxContainer.ALIGNMENT_CENTER
	ov_center.add_theme_constant_override("separation", 12)
	ov_center.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(ov_center)

	var hero_img := TextureRect.new()
	hero_img.texture = load("res://assets/art/characters/Lira.png") as Texture2D
	hero_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_img.custom_minimum_size = Vector2(96, 96)
	hero_img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov_center.add_child(hero_img)

	ov_title = Label.new()
	ov_title.text = "AETHERIA 3D"
	ov_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_title.add_theme_font_size_override("font_size", 32)
	ov_title.add_theme_color_override("font_color", Color("#fde68a"))
	ov_center.add_child(ov_title)

	ov_sub = Label.new()
	ov_sub.text = "360° animasyonlu Lira ile 3 labirenti fethet.\nPARLA ile bekçileri sersemlet, Aether biriktirip güçlen!"
	ov_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	ov_sub.add_theme_font_size_override("font_size", 13)
	ov_sub.add_theme_color_override("font_color", Color("#cbd5e1"))
	ov_center.add_child(ov_sub)

	ov_stats = Label.new()
	ov_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_stats.visible = false
	ov_stats.add_theme_font_size_override("font_size", 13)
	ov_stats.add_theme_color_override("font_color", Color("#7dd3fc"))
	ov_center.add_child(ov_stats)

	btn_primary = Button.new()
	btn_primary.text = "3D OYUNA BAŞLA"
	btn_primary.custom_minimum_size = Vector2(240, 50)
	btn_primary.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_primary.add_theme_stylebox_override("normal", _btn_style(Color("#294A85"), Color("#eab308"), 14))
	btn_primary.pressed.connect(func(): gm.start_game())
	ov_center.add_child(btn_primary)

	btn_shop = Button.new()
	btn_shop.text = "GELİŞTİR (120 Aether)"
	btn_shop.custom_minimum_size = Vector2(240, 48)
	btn_shop.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_shop.add_theme_stylebox_override("normal", _btn_style(Color(0.92, 0.70, 0.03, 0.22), Color("#eab308"), 14))
	btn_shop.pressed.connect(_open_shop)
	ov_center.add_child(btn_shop)

	btn_restart = Button.new()
	btn_restart.text = "Bölümü Yenile"
	btn_restart.visible = false
	btn_restart.custom_minimum_size = Vector2(180, 44)
	btn_restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_restart.pressed.connect(func(): gm.restart_level())
	ov_center.add_child(btn_restart)

	# 8. Mabed Yükseltmeleri Dükkanı (Shop Modal)
	shop_modal = ColorRect.new()
	shop_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_modal.color = Color(0.01, 0.02, 0.05, 0.92)
	shop_modal.visible = false
	add_child(shop_modal)

	var shop_panel := PanelContainer.new()
	shop_panel.set_anchors_preset(Control.PRESET_CENTER)
	shop_panel.offset_left = -225
	shop_panel.offset_right = 225
	shop_panel.offset_top = -260
	shop_panel.offset_bottom = 260
	shop_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.12, 0.98), Color("#eab308", 0.75), 18))
	shop_modal.add_child(shop_panel)

	var s_vb := VBoxContainer.new()
	s_vb.add_theme_constant_override("separation", 10)
	shop_panel.add_child(s_vb)

	var s_head := HBoxContainer.new()
	s_vb.add_child(s_head)
	var stitle := Label.new()
	stitle.text = "MABED YÜKSELTMELERİ"
	stitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stitle.add_theme_font_size_override("font_size", 16)
	stitle.add_theme_color_override("font_color", Color("#fde68a"))
	s_head.add_child(stitle)

	shop_bank_lbl = Label.new()
	shop_bank_lbl.text = "120 Aether"
	shop_bank_lbl.add_theme_font_size_override("font_size", 14)
	shop_bank_lbl.add_theme_color_override("font_color", Color("#22d3ee"))
	s_head.add_child(shop_bank_lbl)

	shop_list = VBoxContainer.new()
	shop_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 8)
	s_vb.add_child(shop_list)

	var btn_close_shop := Button.new()
	btn_close_shop.text = "KAPAT VE DÖN"
	btn_close_shop.custom_minimum_size = Vector2(0, 48)
	btn_close_shop.add_theme_stylebox_override("normal", _btn_style(Color("#294A85"), Color("#eab308"), 12))
	btn_close_shop.pressed.connect(func():
		shop_modal.visible = false
		if gm.player:
			gm.player.refresh_stats()
		_refresh_shop_preview()
	)
	s_vb.add_child(btn_close_shop)

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible

func _refresh_shop_preview() -> void:
	var bank := int(SaveManager.data.get("aether_bank", 0))
	if btn_shop:
		btn_shop.text = "GELİŞTİR (%d Aether)" % bank
	if shop_bank_lbl:
		shop_bank_lbl.text = "%d Aether" % bank

func _open_shop() -> void:
	_render_shop_cards()
	shop_modal.visible = true

func _render_shop_cards() -> void:
	_refresh_shop_preview()
	for c in shop_list.get_children():
		c.queue_free()

	var bank := int(SaveManager.data.get("aether_bank", 0))
	for def in EconomyManager.UPGRADE_DEFS:
		var id: String = def["id"]
		var lvl := SaveManager.get_upgrade_level(id)
		var max_lvl: int = def["max_level"]
		var cost := EconomyManager.get_upgrade_cost(def, lvl)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.16), 12))
		shop_list.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = "%s %s (Sv.%d/%d)" % [def["icon"], def["name"], lvl, max_lvl]
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", Color("#fef08a"))
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = def["desc"]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
		info.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(86, 42)
		if cost < 0:
			buy_btn.text = "MAKS"
			buy_btn.disabled = true
		else:
			buy_btn.text = "%d A" % cost
			buy_btn.disabled = bank < cost
			buy_btn.add_theme_stylebox_override("normal", _btn_style(Color("#b45309"), Color("#facc15"), 10))
			var upg_id := id
			buy_btn.pressed.connect(func():
				if EconomyManager.buy_upgrade(upg_id):
					AudioManager.play_shop_buy()
					_render_shop_cards()
			)
		hb.add_child(buy_btn)

func show_toast(msg: String) -> void:
	lbl_toast.text = msg
	lbl_toast.visible = true
	_toast_timer = 2.6

func flash_damage() -> void:
	_flash_alpha = 0.65

func on_state_changed(new_state: GameManager.State, cfg: Dictionary) -> void:
	_refresh_shop_preview()
	if new_state == GameManager.State.PLAYING:
		overlay.visible = false
		return
	overlay.visible = true
	btn_restart.visible = (new_state == GameManager.State.PAUSED)
	ov_stats.visible = (new_state != GameManager.State.MENU)

	match new_state:
		GameManager.State.MENU:
			ov_title.text = "AETHERIA 3D"
			ov_sub.text = "360° animasyonlu Lira ile 3 labirenti fethet.\nPARLA ile bekçileri sersemlet, Aether biriktir!"
			btn_primary.text = "3D OYUNA BAŞLA"
		GameManager.State.PAUSED:
			ov_title.text = "DURAKLATILDI"
			ov_sub.text = "Bölüm %d: %s" % [cfg["index"], cfg["name"]]
			ov_stats.text = "Skor: %d  •  Banka: %d Aether" % [gm.score, SaveManager.data["aether_bank"]]
			btn_primary.text = "DEVAM ET"
		GameManager.State.LEVEL_CLEAR:
			ov_title.text = "BÖLÜM TAMAMLANDI!"
			ov_sub.text = "%s fethedildi!" % cfg["name"]
			ov_stats.text = "Skor: %d  •  Banka: %d Aether" % [gm.score, SaveManager.data["aether_bank"]]
			btn_primary.text = "SONRAKİ BÖLÜM"
		GameManager.State.GAME_OVER:
			ov_title.text = "GÖLGELER KAZANDI"
			ov_sub.text = "Lira düştü! Yükseltme alıp tekrar dene."
			ov_stats.text = "Skor: %d  •  Banka: %d Aether" % [gm.score, SaveManager.data["aether_bank"]]
			btn_primary.text = "TEKRAR DENE"
		GameManager.State.VICTORY:
			ov_title.text = "ZAFER! FENER YANDI"
			ov_sub.text = "Tüm 3 labirenti fethettin! En yüksek skor: %d" % SaveManager.data["high_score"]
			ov_stats.text = "Toplam Skor: %d  •  Banka: %d Aether" % [gm.score, SaveManager.data["aether_bank"]]
			btn_primary.text = "YENİDEN OYNA"

func update_hud(info: Dictionary) -> void:
	lbl_title.text = "%s • B%d" % [String(info["level_name"]).to_upper(), int(info["level_idx"]) + 1]
	lbl_obj.text = "Çıkış Portalına Koş!" if info["door_open"] else "Anahtarı Bul (%d/%d)" % [info["keys"], info["total_keys"]]

	lbl_hearts.text = "CAN %d/%d" % [int(info["health"]), int(info["max_health"])]
	lbl_keys.text = "K:%d/%d" % [info["keys"], info["total_keys"]]
	lbl_shards.text = "A:%d/%d" % [info["shards"], info["total_shards"]]
	lbl_score.text = str(info["score"])

	var secs := int(info["elapsed"])
	lbl_timer.text = "%02d:%02d" % [secs / 60, secs % 60]

	var combo := int(info["combo"])
	lbl_combo.visible = combo >= 2
	if combo >= 2:
		lbl_combo.text = "COMBO x%d" % combo

	var fcd := float(info["flare_cd"])
	btn_flare.text = "%ds" % int(ceil(fcd)) if fcd > 0.1 else "PARLA"

	var vcd := float(info["vault_cd"])
	btn_vault.text = "%.1fs" % vcd if vcd > 0.05 else "TAKLA"

	for i in range(tab_btns.size()):
		var active := (i == int(info["level_idx"]))
		tab_btns[i].add_theme_stylebox_override(
			"normal",
			_btn_style(Color("#294A85") if active else Color(1, 1, 1, 0.08), Color("#eab308") if active else Color(1, 1, 1, 0.25), 8)
		)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			lbl_toast.visible = false
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.2)
		damage_flash.color.a = _flash_alpha
	if lbl_fps.visible:
		lbl_fps.text = "FPS: %d" % Engine.get_frames_per_second()
