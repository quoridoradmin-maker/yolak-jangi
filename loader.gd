extends Node

const URL = "https://github.com/quoridoradmin-maker/yolak-jangi/releases/download/latest/"
var label: Label

func _ready():
	label = Label.new()
	label.position = Vector2(40, 560)
	label.add_theme_font_size_override("font_size", 32)
	label.text = "Yangilanish tekshirilmoqda..."
	add_child(label)
	var have = FileAccess.get_file_as_string("user://version.txt").strip_edges()
	var remote = await fetch("version.txt", "user://remote.txt")
	if remote:
		var version = FileAccess.get_file_as_string("user://remote.txt").strip_edges()
		if version.is_valid_int() and int(version) > int(have):
			label.text = "Yangi versiya yuklanmoqda..."
			if await fetch("game.pck", "user://new.pck"):
				DirAccess.rename_absolute("user://new.pck", "user://game.pck")
				FileAccess.open("user://version.txt", FileAccess.WRITE).store_string(version)
	if FileAccess.file_exists("user://game.pck"):
		ProjectSettings.load_resource_pack("user://game.pck")
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")

func fetch(file, target):
	var http = HTTPRequest.new()
	add_child(http)
	http.download_file = target
	http.timeout = 8.0 if file == "version.txt" else 120.0
	if http.request(URL + file) != OK:
		return false
	var result = await http.request_completed
	http.queue_free()
	return result[0] == HTTPRequest.RESULT_SUCCESS and result[1] == 200
