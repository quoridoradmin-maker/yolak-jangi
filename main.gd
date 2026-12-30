extends Node3D
var pos = [Vector2i(4,8), Vector2i(4,0)]
var walls = []
var left = [10,10]
var turn = 0
var mode = 0
var vs_bot = true
var busy = false
var over = false
var ghost = null
var men = []
var anim = []
var cam: Camera3D
var label: Label
var marks: Node3D
var view = Vector3(0, 13, 9.5)
var look = Vector3.ZERO
var sfx = {}

func _ready():
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 45
	cam.position = view
	add_child(cam)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.8
	add_child(sun)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b3a67")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9aa8d0")
	env.ambient_light_energy = 0.55
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	box(self, Vector3(9.6,0.4,9.6), Vector3(0,-0.3,0), Color("5a3d2b"))
	for x in 9:
		for y in 9:
			box(self, Vector3(0.88,0.16,0.88), Vector3(x-4,0,y-4), Color("d9b88a") if (x+y) % 2 == 0 else Color("c4a076"))
	marks = Node3D.new()
	add_child(marks)
	for i in 2:
		var m = load(["res://knight.glb", "res://barbarian.glb"][i]).instantiate()
		add_child(m)
		m.scale = Vector3.ONE * 0.65
		m.position = world(pos[i])
		m.rotation.y = PI if i == 0 else 0.0
		for mesh in m.find_children("*", "MeshInstance3D", true, false):
			for bad in ["Offhand", "Shield", "2H_", "Mug"]:
				if bad in mesh.name:
					mesh.visible = false
		men.append(m)
		anim.append(m.find_children("*", "AnimationPlayer", true, false)[0])
		play_anim(i, "Idle", true)
	sfx = {"boom": tone([[95,30,1.3]]), "bonk": tone([[520,180,0.16]]),
		"fail": tone([[294,285,0.35],[277,268,0.35],[262,253,0.35],[247,200,0.9]], true),
		"horn": tone([[466,466,0.18],[466,466,0.18],[466,466,0.9]], true)}
	make_ui()
	refresh()

# meme uslubidagi tovushlar; res://boom.mp3 kabi fayl bo'lsa, o'sha chalinadi
func tone(notes, brass = false):
	var data = PackedByteArray()
	for n in notes:
		var count = int(22050 * n[2])
		var start = data.size()
		data.resize(start + count * 2)
		var phase = 0.0
		for i in count:
			var k = float(i) / count
			phase += lerpf(n[0], n[1], k) / 22050.0
			var v = sin(phase * TAU)
			if brass:
				v = fmod(phase, 1.0) * 2.0 - 1.0 + 0.4 * sin(phase * TAU * 2.0)
			var amp = min(1.0, i / 100.0) * min(1.0, (1.0 - k) * 5.0) * (0.35 if brass else pow(1.0 - k, 2.0))
			data.encode_s16(start + i * 2, int(clamp(tanh(v * 2.5) * amp, -1.0, 1.0) * 30000))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav

func play(key):
	var a = AudioStreamPlayer.new()
	var own = "res://%s.mp3" % key
	a.stream = load(own) if ResourceLoader.exists(own) else sfx[key]
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func play_anim(i, clip, loop = false):
	anim[i].get_animation(clip).loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim[i].play(clip, 0.2)

func box(parent, size, at, color):
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m

func world(c):
	return Vector3(c.x-4, 0.08, c.y-4)

func make_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(24, 40)
	label.add_theme_font_size_override("font_size", 30)
	layer.add_child(label)
	var grid = GridContainer.new()
	grid.columns = 3
	layer.add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for it in [["Yurish", func(): set_mode(0)], ["Devor —", func(): set_mode(1)], ["Devor |", func(): set_mode(2)],
			["Bot / 2 kishi", func():
				vs_bot = not vs_bot
				refresh()
				if vs_bot and turn == 1 and not busy and not over:
					bot()], ["Yangi o'yin", func(): get_tree().reload_current_scene()]]:
		var b = Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(it[1])
		grid.add_child(b)

func set_mode(m):
	if not busy:
		mode = m
		ghost = null
		refresh()

func blocked(w, a, b):
	if a.x == b.x:
		var y = min(a.y, b.y)
		return w.has(Vector3i(a.x,y,1)) or w.has(Vector3i(a.x-1,y,1))
	var x = min(a.x, b.x)
	return w.has(Vector3i(x,a.y,2)) or w.has(Vector3i(x,a.y-1,2))

func near(w, c):
	var out = []
	for d in [Vector2i(0,1), Vector2i(0,-1), Vector2i(1,0), Vector2i(-1,0)]:
		var n = c + d
		if n.x >= 0 and n.x < 9 and n.y >= 0 and n.y < 9 and not blocked(w, c, n):
			out.append(n)
	return out

func dist(w, from, i):
	var queue = [from]
	var steps = {from: 0}
	for c in queue:
		if c.y == (0 if i == 0 else 8):
			return steps[c]
		for n in near(w, c):
			if not steps.has(n):
				steps[n] = steps[c] + 1
				queue.append(n)
	return 99

func moves():
	var me = pos[turn]
	var out = []
	for n in near(walls, me):
		if n != pos[1-turn]:
			out.append(n)
		elif near(walls, n).has(n * 2 - me):
			out.append(n * 2 - me)
		else:
			out.append_array(near(walls, n).filter(func(s): return s != me))
	return out

func legal(w):
	if left[turn] == 0:
		return false
	for a in walls:
		if a.x == w.x and a.y == w.y:
			return false
		if a.z == w.z and ((w.z == 1 and a.y == w.y and abs(a.x-w.x) == 1) or (w.z == 2 and a.x == w.x and abs(a.y-w.y) == 1)):
			return false
	var test = walls + [w]
	return dist(test, pos[0], 0) < 99 and dist(test, pos[1], 1) < 99

func wall_mesh(parent, w, color):
	var size = Vector3(1.86,0.6,0.14) if w.z == 1 else Vector3(0.14,0.6,1.86)
	return box(parent, size, Vector3(w.x-3.5, 0.38, w.y-3.5), color)

func refresh():
	for c in marks.get_children():
		c.queue_free()
	if ghost != null:
		wall_mesh(marks, ghost, Color.GREEN if legal(ghost) else Color.DIM_GRAY)
	if mode == 0 and not over and not busy:
		for c in moves():
			box(marks, Vector3(0.45,0.03,0.45), Vector3(c.x-4,0.1,c.y-4), Color("3ddc84"))
	label.text = "%s navbati  (%s)\nDevor: %d / %d" % [["Ritsar", "Varvar"][turn], "bot bilan" if vs_bot else "2 kishi", left[0], left[1]]

func _unhandled_input(e):
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if busy or over or (vs_bot and turn == 1):
		return
	var hit = Plane(Vector3.UP, 0.1).intersects_ray(cam.project_ray_origin(e.position), cam.project_ray_normal(e.position))
	if hit == null:
		return
	if mode == 0:
		var c = Vector2i(roundi(hit.x+4), roundi(hit.z+4))
		if moves().has(c):
			step(c)
		else:
			play("bonk")
		return
	var w = Vector3i(roundi(hit.x+3.5), roundi(hit.z+3.5), mode)
	if w.x < 0 or w.x > 7 or w.y < 0 or w.y > 7:
		return
	if ghost == w and legal(w):
		place(w)
	else:
		ghost = w
		if not legal(w):
			play("bonk")
		refresh()

func face(i, target):
	var d = target - men[i].position
	men[i].rotation.y = atan2(d.x, d.z)

func wait(s):
	await get_tree().create_timer(s).timeout

func step(c):
	busy = true
	refresh()
	face(turn, world(c))
	play_anim(turn, "Walking_A", true)
	var t = create_tween()
	t.tween_property(men[turn], "position", world(c), 0.7)
	await t.finished
	pos[turn] = c
	men[turn].rotation.y = PI if turn == 0 else 0.0
	play_anim(turn, "Idle", true)
	if c.y == (0 if turn == 0 else 8):
		finale()
	else:
		next()

func place(w):
	busy = true
	ghost = null
	refresh()
	var at = Vector3(w.x-3.5, 0.38, w.y-3.5)
	face(turn, at)
	play_anim(turn, "Spellcast_Shoot")
	await wait(0.6)
	walls.append(w)
	left[turn] -= 1
	var wall = wall_mesh(self, w, Color("e5533d") if turn == 0 else Color("2f6fd6"))
	wall.position.y = 4.0
	var t = create_tween()
	t.tween_property(wall, "position:y", 0.38, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	play("boom")
	await wait(0.4)
	men[turn].rotation.y = PI if turn == 0 else 0.0
	play_anim(turn, "Idle", true)
	next()

func next():
	turn = 1 - turn
	mode = 0
	busy = false
	refresh()
	if vs_bot and turn == 1:
		bot()

func bot():
	busy = true
	await wait(0.5)
	var mine = dist(walls, pos[1], 1)
	var theirs = dist(walls, pos[0], 0)
	var best = null
	var score = 0
	if left[1] > 0 and theirs <= mine + 1 and theirs < 7:
		for x in 8:
			for y in 8:
				for o in [1, 2]:
					var w = Vector3i(x,y,o)
					if legal(w):
						var test = walls + [w]
						var s = dist(test, pos[0], 0) - theirs - (dist(test, pos[1], 1) - mine)
						if s > score:
							score = s
							best = w
	if best != null:
		place(best)
		return
	var m = moves()
	m.sort_custom(func(a, b): return dist(walls, a, 1) < dist(walls, b, 1))
	if m.is_empty():
		next()
	else:
		step(m[0])

func finale():
	over = true
	refresh()
	var w = turn
	var l = 1 - w
	var target = men[l].position
	var dir = (target - men[w].position).normalized()
	var stop = target - dir * 0.8
	face(w, target)
	face(l, men[w].position)
	view = target + dir.cross(Vector3.UP) * 4.5 + Vector3(0, 2.5, 0)
	look = target + Vector3(0, 0.6, 0)
	play_anim(w, "Running_A", true)
	var t = create_tween()
	t.tween_property(men[w], "position", stop, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	Engine.time_scale = 0.3
	play_anim(w, "1H_Melee_Attack_Chop")
	await wait(0.2)
	play("boom")
	play_anim(l, "Death_A")
	await wait(0.4)
	Engine.time_scale = 1.0
	play("fail")
	await wait(1.6)
	play("horn")
	face(w, view)
	play_anim(w, "Cheer", true)
	label.text = ["Ritsar", "Varvar"][w] + " g'olib!"

func _exit_tree():
	Engine.time_scale = 1.0

func _process(delta):
	cam.position = cam.position.lerp(view, 1.0 - exp(-3.0 * delta))
	cam.look_at(look)
