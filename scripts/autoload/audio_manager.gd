extends Node
## Pro Mobile Game Studio — Sıfır-Harici-Dosya Prosedürel SFX & Mobil Titreşim (Haptics) Motoru
## AudioStreamGenerator ile anlık dalga sentezi (çarpışma, kristal kombo, Fener Parlaması, Yakın Kaçış).

const SAMPLE_RATE := 22050.0
var _players: Array[AudioStreamPlayer] = []
var _next_idx := 0

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

func _is_muted() -> bool:
	return bool(SaveManager.data.get("settings", {}).get("muted", false))

func _haptics_on() -> bool:
	return bool(SaveManager.data.get("settings", {}).get("haptics", true))

func vibrate(duration_ms: int = 25) -> void:
	if not _haptics_on():
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(duration_ms)

func _play_tone(freq_start: float, freq_end: float, duration: float, volume: float = 0.25, wave: String = "sine") -> void:
	if _is_muted():
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.stereo = false

	var frames := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var phase := 0.0

	for i in range(frames):
		var t := float(i) / float(maxi(1, frames - 1))
		var freq := lerpf(freq_start, freq_end, t)
		var env := sin(minf(1.0, t * 10.0) * PI * 0.5) * pow(1.0 - t, 1.35)
		phase += TAU * freq / SAMPLE_RATE

		var sample := 0.0
		match wave:
			"triangle":
				sample = asin(sin(phase)) * (2.0 / PI)
			"square":
				sample = 0.65 if sin(phase) >= 0.0 else -0.65
			"saw":
				sample = (fmod(phase, TAU) / PI) - 1.0
			_:
				sample = sin(phase)

		var val := int(clampf(sample * env * volume, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, val)

	wav.data = bytes
	p.stream = wav
	p.play()

func play_step(sprinting: bool) -> void:
	_play_tone(120.0 if sprinting else 90.0, 55.0, 0.055, 0.10 if sprinting else 0.06, "triangle")

func play_shard(combo: int = 1) -> void:
	var base := 587.33 * pow(1.08, mini(combo - 1, 6))
	_play_tone(base, base * 1.45, 0.18, 0.24, "sine")
	vibrate(15)

func play_key() -> void:
	_play_tone(523.25, 1046.5, 0.34, 0.28, "triangle")
	vibrate(35)

func play_door_open() -> void:
	_play_tone(220.0, 440.0, 0.42, 0.26, "saw")
	vibrate(45)

func play_vault() -> void:
	_play_tone(280.0, 520.0, 0.16, 0.20, "triangle")
	vibrate(18)

func play_close_call() -> void:
	_play_tone(660.0, 1320.0, 0.24, 0.28, "sine")
	vibrate(30)

func play_flare() -> void:
	_play_tone(160.0, 980.0, 0.36, 0.32, "saw")
	vibrate(55)

func play_eagle(on: bool) -> void:
	_play_tone(420.0 if on else 680.0, 760.0 if on else 340.0, 0.22, 0.20, "sine")

func play_damage() -> void:
	_play_tone(180.0, 62.0, 0.32, 0.34, "saw")
	vibrate(80)

func play_shop_buy() -> void:
	_play_tone(523.25, 783.99, 0.22, 0.26, "triangle")
	vibrate(25)

func play_victory() -> void:
	_play_tone(523.25, 1046.5, 0.55, 0.30, "triangle")
	vibrate(60)
