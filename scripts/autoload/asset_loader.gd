extends Node

# Plug-and-play loader for optional custom .glb models, textures, and audio.
# When a custom asset is not present, callers seamlessly fall back to high-detail
# procedural PBR meshes/materials/audio.

var _scene_cache: Dictionary = {}
var _texture_cache: Dictionary = {}
var _audio_cache: Dictionary = {}


func load_model_instance(relative_path: String) -> Node3D:
	var full_path: String = "res://assets/models/" + relative_path
	if _scene_cache.has(full_path):
		var cached: PackedScene = _scene_cache[full_path] as PackedScene
		if cached != null:
			var inst: Node = cached.instantiate()
			if inst is Node3D:
				return inst as Node3D
		return null

	if not ResourceLoader.exists(full_path):
		_scene_cache[full_path] = null
		return null

	var res: Resource = ResourceLoader.load(full_path)
	if res is PackedScene:
		_scene_cache[full_path] = res
		var inst: Node = (res as PackedScene).instantiate()
		if inst is Node3D:
			return inst as Node3D

	_scene_cache[full_path] = null
	return null


func load_texture(base_name: String) -> Texture2D:
	var extensions: PackedStringArray = PackedStringArray([".png", ".jpg", ".jpeg", ".webp"])
	for ext: String in extensions:
		var full_path: String = "res://assets/textures/" + base_name + ext
		if _texture_cache.has(full_path):
			var cached: Texture2D = _texture_cache[full_path] as Texture2D
			if cached != null:
				return cached
			continue

		if not ResourceLoader.exists(full_path):
			_texture_cache[full_path] = null
			continue

		var res: Resource = ResourceLoader.load(full_path)
		if res is Texture2D:
			_texture_cache[full_path] = res
			return res as Texture2D
		_texture_cache[full_path] = null

	return null


func load_audio(base_name: String) -> AudioStream:
	var extensions: PackedStringArray = PackedStringArray([".ogg", ".wav", ".mp3"])
	for ext: String in extensions:
		var full_path: String = "res://assets/audio/" + base_name + ext
		if _audio_cache.has(full_path):
			var cached: AudioStream = _audio_cache[full_path] as AudioStream
			if cached != null:
				return cached
			continue

		if not ResourceLoader.exists(full_path):
			_audio_cache[full_path] = null
			continue

		var res: Resource = ResourceLoader.load(full_path)
		if res is AudioStream:
			_audio_cache[full_path] = res
			return res as AudioStream
		_audio_cache[full_path] = null

	return null


func clear_caches() -> void:
	_scene_cache.clear()
	_texture_cache.clear()
	_audio_cache.clear()
