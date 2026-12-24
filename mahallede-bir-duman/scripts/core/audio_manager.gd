extends Node
## Lightweight audio manager for background music, SFX toggles, and language preference.
## Automatically loads any matching files placed inside res://assets/audio/.

const SETTINGS_PATH: String = "user://settings.cfg"

var music_enabled: bool = true
var sfx_enabled: bool = true
var language: String = "tr" # "tr" or "en"

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)
	load_settings()
	_try_start_music()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_enabled = bool(cfg.get_value("audio", "music_enabled", true))
		sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", true))
		language = str(cfg.get_value("general", "language", "tr"))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_enabled", music_enabled)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("general", "language", language)
	cfg.save(SETTINGS_PATH)


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if music_enabled:
		_try_start_music()
	else:
		_music_player.stop()
	save_settings()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	save_settings()


func set_language(lang_code: String) -> void:
	language = lang_code
	save_settings()


func _try_start_music() -> void:
	if not music_enabled or _music_player.playing:
		return
	for ext in ["ogg", "mp3", "wav"]:
		var path: String = "res://assets/audio/bgm_shop.%s" % ext
		if ResourceLoader.exists(path):
			var stream: Resource = load(path)
			if stream is AudioStream:
				_music_player.stream = stream
				_music_player.play()
				return


func play_sfx(sfx_name: String) -> void:
	if not sfx_enabled:
		return
	if not _sfx_cache.has(sfx_name):
		for ext in ["wav", "ogg", "mp3"]:
			var path: String = "res://assets/audio/%s.%s" % [sfx_name, ext]
			if ResourceLoader.exists(path):
				var stream: Resource = load(path)
				if stream is AudioStream:
					_sfx_cache[sfx_name] = stream
					break
	if _sfx_cache.has(sfx_name):
		_sfx_player.stream = _sfx_cache[sfx_name]
		_sfx_player.play()
