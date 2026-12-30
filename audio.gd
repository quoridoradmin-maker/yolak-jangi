extends Node
# fahh.mp3, buf.mp3, music.mp3 repoda bo'lsa ishlaydi
var main
var count = 0

func _ready():
	setup.call_deferred()

func setup():
	main = get_parent()
	if ResourceLoader.exists("res://buf.mp3"):
		main.sfx["boom"] = load("res://buf.mp3")
	if ResourceLoader.exists("res://music.mp3"):
		var music = AudioStreamPlayer.new()
		music.stream = load("res://music.mp3")
		music.stream.loop = true
		music.volume_db = -10.0
		add_child(music)
		music.play()

func _process(_delta):
	if main == null or main.walls.size() == count:
		return
	count = main.walls.size()
	var before = main.walls.slice(0, -1)
	for i in 2:
		var added = main.dist(main.walls, main.pos[i], i) - main.dist(before, main.pos[i], i)
		if added >= 6 and ResourceLoader.exists("res://fahh.mp3"):
			main.play("fahh")
			return
