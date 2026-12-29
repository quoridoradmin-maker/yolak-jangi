extends Node3D

const DIRS = [Vector2i(0,1), Vector2i(0,-1), Vector2i(1,0), Vector2i(-1,0)]
var pos = [Vector2i(4,8), Vector2i(4,0)]
var walls = []
var left = [10,10]
var turn = 0
var mode = 0
var winner = -1
var high = true
var men = []
var limbs = []
var walk_t = [1.0, 1.0]
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var label: Label
var marks: Node3D
var ghost = null
var yaw = 0.0
var pitch = 0.95
var dist_cam = 16.0
var press = Vector2.ZERO
var dragged = false
var fx = {}
var fin = {}
var swords = []
var knees = []
var elbows = []
var hands = []
var sfx = {}
var trees = []
var crowns = []
var floats = []
var grass: MultiMesh
var clock = 0.0
var bars = []
var grid_ui: Control
var flash: ColorRect

func _ready():
	Engine.max_fps = 60
	cam = Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 45
	add_child(cam)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("14242e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8899bb")
	env.glow_bloom = 0.1
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	box(self, Vector3(9.6,0.4,9.6), Vector3(0,-0.3,0), Color("3c4a46"))
	for x in 9:
		for y in 9:
			box(self, Vector3(0.86,0.16,0.86), Vector3(x-4,0,y-4), Color("8fa58a") if (x + y) % 2 == 0 else Color("7b927c"))
	make_forest()
	marks = Node3D.new()
	add_child(marks)
	for i in 2:
		men.append(make_man(Color("e5533d") if i == 0 else Color("2f6fd6")))
		men[i].position = world(pos[i])
		men[i].rotation.y = PI if i == 0 else 0.0
	for i in 2:
		var sw = make_sword()
		sw.position = Vector3(0, 0.45, -5.15 if i == 0 else 5.15)
		swords.append(sw)
	make_ui()
	sfx = {"whoosh": synth(300, 1800, 1.2, 1.0, true), "rise": synth(40, 220, 5.0, 0.5, true),
		"step": synth(90, 35, 0.14, 0.35), "heart": synth(60, 30, 0.45, 0.0),
		"slash": synth(5000, 900, 0.5, 0.85), "boom": synth(75, 22, 2.2, 0.3)}
	sfx["music"] = load("res://music.mp3") if ResourceLoader.exists("res://music.mp3") else make_music()
	apply_quality()
	refresh()

func box(parent, size, at, color, glow = 0.0):
	var m = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.3
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	mesh.material = mat
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m

func joint(parent, at):
	var j = Node3D.new()
	j.position = at
	parent.add_child(j)
	return j

func make_man(shirt):
	var g = Node3D.new()
	add_child(g)
	var skin = Color("f1c27d")
	var pants = Color("1f2a44")
	var trim = Color("ffc53d")
	var dark = Color("1a1a22")
	var hips = []
	var arms = []
	var kn = []
	var el = []
	var hd = null
	for side in [-1, 1]:
		var hip = joint(g, Vector3(side*0.1, 0.46, 0))
		box(hip, Vector3(0.16,0.2,0.18), Vector3(0,-0.1,0), pants)
		var knee = joint(hip, Vector3(0,-0.2,0))
		box(knee, Vector3(0.17,0.07,0.2), Vector3(0,0,0.01), trim)
		box(knee, Vector3(0.14,0.17,0.16), Vector3(0,-0.11,0), pants)
		box(knee, Vector3(0.18,0.1,0.25), Vector3(0,-0.21,0.03), dark)
		ball_at(hip, 0.085, pants)
		ball_at(knee, 0.08, pants)
		hips.append(hip)
		kn.append(knee)
	for side in [-1, 1]:
		var arm = joint(g, Vector3(side*0.29, 0.86, 0))
		box(arm, Vector3(0.18,0.11,0.22), Vector3(side*0.02,0,0), trim)
		box(arm, Vector3(0.12,0.17,0.15), Vector3(0,-0.09,0), shirt)
		var elbow = joint(arm, Vector3(0,-0.18,0))
		box(elbow, Vector3(0.11,0.14,0.14), Vector3(0,-0.07,0), skin)
		box(elbow, Vector3(0.13,0.06,0.16), Vector3(0,-0.13,0), dark)
		var hand = joint(elbow, Vector3(0,-0.19,0))
		box(hand, Vector3(0.11,0.09,0.13), Vector3.ZERO, skin)
		ball_at(arm, 0.08, shirt)
		ball_at(elbow, 0.068, skin)
		ball_at(hand, 0.055, skin)
		arms.append(arm)
		el.append(elbow)
		hd = hand
	box(g, Vector3(0.32,0.1,0.2), Vector3(0,0.5,0), pants)
	box(g, Vector3(0.34,0.06,0.22), Vector3(0,0.57,0), trim)
	box(g, Vector3(0.42,0.3,0.24), Vector3(0,0.75,0), shirt)
	box(g, Vector3(0.12,0.05,0.12), Vector3(0,0.92,0), skin)
	box(g, Vector3(0.28,0.25,0.26), Vector3(0,1.07,0), skin)
	box(g, Vector3(0.31,0.09,0.29), Vector3(0,1.22,0), Color("3b2416"))
	for side in [-1, 1]:
		box(g, Vector3(0.05,0.04,0.02), Vector3(side*0.065,1.09,0.135), Color.BLACK)
	limbs.append(hips + arms)
	knees.append(kn)
	elbows.append(el)
	hands.append(hd)
	return g

func world(c):
	return Vector3(c.x-4, 0.08, c.y-4)

func make_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	flash = ColorRect.new()
	flash.color = Color(1,1,1,0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label = Label.new()
	label.position = Vector2(24, 40)
	label.add_theme_font_size_override("font_size", 30)
	layer.add_child(label)
	for top in [true, false]:
		var bar = ColorRect.new()
		bar.color = Color.BLACK
		bar.visible = false
		layer.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 120
		else:
			bar.offset_top = -120
		bars.append(bar)
	var grid = GridContainer.new()
	grid_ui = grid
	grid.columns = 3
	layer.add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var items = [["Yurish", func(): set_mode(0)], ["Devor —", func(): set_mode(1)],
		["Devor |", func(): set_mode(2)], ["Grafika", func(): toggle()],
		["Yaqin +", func(): dist_cam = max(10.0, dist_cam-2)], ["Uzoq -", func(): dist_cam = min(24.0, dist_cam+2)],
		["Yangi o'yin", func(): get_tree().reload_current_scene()]]
	for it in items:
		var b = Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(0, 90)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(it[1])
		grid.add_child(b)

func toggle():
	high = not high
	apply_quality()
	refresh()

func apply_quality():
	get_viewport().scaling_3d_scale = 1.0 if high else 0.8
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else Viewport.MSAA_DISABLED
	env.glow_enabled = high
	sun.shadow_enabled = high
	grass.visible_instance_count = 1800 if high else 1440

func set_mode(m):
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
	for d in DIRS:
		var n = c + d
		if n.x >= 0 and n.x < 9 and n.y >= 0 and n.y < 9 and not blocked(w, c, n):
			out.append(n)
	return out

func has_path(w, i):
	var goal = 0 if i == 0 else 8
	var queue = [pos[i]]
	var k = 0
	while k < queue.size():
		var c = queue[k]
		k += 1
		if c.y == goal:
			return true
		for n in near(w, c):
			if not queue.has(n):
				queue.append(n)
	return false

func moves():
	var me = pos[turn]
	var op = pos[1-turn]
	var out = []
	for n in near(walls, me):
		if n != op:
			out.append(n)
			continue
		var j = n * 2 - me
		if near(walls, n).has(j):
			out.append(j)
		else:
			for s in near(walls, n):
				if s != me:
					out.append(s)
	return out

func legal(w):
	if left[turn] == 0:
		return false
	for a in walls:
		if a.x == w.x and a.y == w.y:
			return false
		if a.z == w.z:
			if w.z == 1 and a.y == w.y and abs(a.x-w.x) == 1:
				return false
			if w.z == 2 and a.x == w.x and abs(a.y-w.y) == 1:
				return false
	var test = walls + [w]
	return has_path(test, 0) and has_path(test, 1)

func wall_mesh(parent, w, color, glow):
	var size = Vector3(1.86,0.55,0.14) if w.z == 1 else Vector3(0.14,0.55,1.86)
	return box(parent, size, Vector3(w.x-3.5, 0.35, w.y-3.5), color, glow)

func refresh():
	for c in marks.get_children():
		c.queue_free()
	if ghost != null:
		wall_mesh(marks, ghost, Color.GREEN if legal(ghost) else Color.DIM_GRAY, 0.8)
	if mode == 0 and winner < 0:
		for c in moves():
			box(marks, Vector3(0.5,0.04,0.5), Vector3(c.x-4,0.11,c.y-4), Color("35c46a"), 1.2)
	var names = ["Qizil", "Ko'k"]
	if winner >= 0:
		label.text = names[winner] + " g'olib!"
	else:
		label.text = "%s navbati\nDevor: %d / %d   Grafika: %s" % [names[turn], left[0], left[1], "yuqori" if high else "past"]

func tap(screen):
	if winner >= 0 or not fx.is_empty():
		return
	var hit = Plane(Vector3.UP, 0.1).intersects_ray(cam.project_ray_origin(screen), cam.project_ray_normal(screen))
	if hit == null:
		return
	if mode == 0:
		var c = Vector2i(roundi(hit.x+4), roundi(hit.z+4))
		if not moves().has(c):
			return
		walk(turn, c)
		if c.y == (0 if turn == 0 else 8):
			winner = turn
			mode = 0
			refresh()
			start_finale()
			return
	else:
		var w = Vector3i(roundi(hit.x+3.5), roundi(hit.z+3.5), mode)
		if w.x < 0 or w.x > 7 or w.y < 0 or w.y > 7:
			return
		if ghost != w or not legal(w):
			ghost = w
			refresh()
			return
		walls.append(w)
		left[turn] -= 1
		ghost = null
		refresh()
		start_fx(w)
		return
	if winner < 0:
		turn = 1 - turn
	mode = 0
	ghost = null
	refresh()

func walk(i, c):
	var from = world(pos[i])
	pos[i] = c
	walk_t[i] = 0.0
	var t = create_tween()
	t.tween_property(men[i], "position", world(c), 0.45).from(from).set_trans(Tween.TRANS_SINE)

func _unhandled_input(e):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press = e.position
			dragged = false
		elif not dragged:
			tap(e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if e.position.distance_to(press) > 15:
			dragged = true
		if dragged:
			yaw -= e.relative.x * 0.008
			pitch = clamp(pitch + e.relative.y * 0.005, 0.4, 1.5)

func _process(delta):
	clock += delta
	for n in crowns.size():
		crowns[n].rotation.z = sin(clock * 0.9 + n) * 0.035
	for n in floats.size():
		floats[n].position.y = 0.5 + sin(clock * 1.6 + n * 1.7) * 0.18
		floats[n].rotation.y += delta * 0.8
	for tree in trees:
		tree.visible = Vector2(tree.position.x - cam.position.x, tree.position.z - cam.position.z).length() > 4.5
	cam.position = Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch)) * dist_cam
	for i in 2:
		walk_t[i] = min(1.0, walk_t[i] + delta / 0.45)
		var s = sin(walk_t[i] * TAU) * 0.8
		for j in 2:
			knees[i][j].rotation.x = max(0.0, s if j == 1 else -s)
			elbows[i][j].rotation.x = -abs(s) * 0.6
		for j in 4:
			limbs[i][j].rotation.x = s if j == 0 or j == 3 else -s
		if winner == i:
			limbs[i][2].rotation.x = -2.8
			limbs[i][3].rotation.x = -2.8
	var look = Vector3.ZERO
	if not fx.is_empty():
		look = cine(delta)
	if not fin.is_empty():
		look = finale(delta)
	cam.look_at(look)

func shine(mesh, color, alpha = 1.0):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	var m = MeshInstance3D.new()
	m.mesh = mesh
	return m

func sparks(parent, color, amount, life, speed, size):
	var p = CPUParticles3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2
	mesh.radial_segments = 6
	mesh.rings = 3
	shine(mesh, color).free()
	p.mesh = mesh
	p.amount = int(amount * (1.0 if high else 0.8))
	p.lifetime = life
	p.local_coords = false
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.4
	p.emitting = false
	parent.add_child(p)
	return p

func start_fx(w):
	var color = Color("ff5a36") if turn == 0 else Color("3db8ff")
	var root = Node3D.new()
	add_child(root)
	var at = world(pos[turn])
	var to = Vector3(w.x-3.5, 0.35, w.y-3.5)
	var ball = SphereMesh.new()
	ball.radius = 0.22
	ball.height = 0.44
	var orb = shine(ball, color, 0.9)
	root.add_child(orb)
	var charge = sparks(root, color, 60, 0.6, 0.2, 0.04)
	charge.position = at + Vector3(0, 1.6, 0)
	charge.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	charge.emission_sphere_radius = 1.1
	charge.radial_accel_min = -6.0
	charge.radial_accel_max = -4.0
	charge.emitting = true
	var trail = sparks(root, color, 90, 0.55, 0.3, 0.09)
	var burst = sparks(root, color, 120, 1.0, 5.0, 0.06)
	burst.position = to
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.gravity = Vector3(0, -7, 0)
	var torus = TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	var ring = shine(torus, color)
	ring.position = Vector3(to.x, 0.12, to.z)
	ring.visible = false
	root.add_child(ring)
	var cyl = CylinderMesh.new()
	cyl.top_radius = 0.3
	cyl.bottom_radius = 1.0
	cyl.height = 6.0
	var beam = shine(cyl, color, 0.3)
	beam.position = Vector3(to.x, 3.0, to.z)
	beam.visible = false
	root.add_child(beam)
	var lamp = OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = 7.0
	root.add_child(lamp)
	var wall = wall_mesh(self, w, color, 0.4)
	wall.visible = false
	men[turn].rotation.y = atan2(to.x-at.x, to.z-at.z)
	fx = {"t": 0.0, "i": turn, "root": root, "orb": orb, "charge": charge, "trail": trail,
		"burst": burst, "ring": ring, "beam": beam, "lamp": lamp, "wall": wall,
		"at": at, "to": to, "hit": false}
	label.text = "Sehr!"

func cine(delta):
	fx.t += delta
	var t = fx.t
	var i = fx.i
	var at = fx.at
	var to = fx.to
	var side = 1.0 if i == 0 else -1.0
	var dim = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(3.3, 4.0, t))
	sun.light_energy = 1.0 - 0.7 * dim
	env.ambient_light_energy = 1.0 - 0.6 * dim
	var throw_a = smoothstep(1.55, 1.75, t)
	var arm = lerpf(-2.9 * smoothstep(0.0, 1.2, t), -1.5, throw_a) * (1.0 - smoothstep(3.2, 3.8, t))
	limbs[i][2].rotation.x = arm
	limbs[i][3].rotation.x = arm
	men[i].position.y = 0.08 + 0.35 * smoothstep(0.2, 1.4, t) * (1.0 - smoothstep(1.6, 1.8, t))
	var fly = pow(clampf((t - 1.6) / 0.6, 0.0, 1.0), 2.0)
	var hand = at + Vector3(0, 1.6, 0)
	var orb_at = hand.lerp(to, fly) + Vector3(0, sin(fly * PI) * 1.4, 0)
	fx.orb.position = orb_at
	var grow = 0.2 + 1.4 * smoothstep(0.0, 1.5, t) + 0.08 * sin(t * 25.0)
	fx.orb.scale = Vector3.ONE * grow
	fx.orb.visible = not fx.hit
	fx.trail.position = orb_at
	fx.trail.emitting = t > 1.6 and not fx.hit
	if t > 1.5:
		fx.charge.emitting = false
	if t >= 2.2 and not fx.hit:
		fx.hit = true
		play("boom")
		fx.burst.emitting = true
		fx.wall.visible = true
		fx.ring.visible = true
		fx.beam.visible = true
		flash.color.a = 0.8
	var frozen = t >= 2.2 and t < 2.38
	var slow = 0.35 if t < 2.9 else 1.0
	for p in [fx.charge, fx.trail, fx.burst]:
		p.speed_scale = 0.0 if frozen else (slow if fx.hit else 1.0)
	flash.color.a = move_toward(flash.color.a, 0.0, delta * (0.0 if frozen else 3.0))
	var h = max(0.0, t - 2.38)
	if fx.hit:
		var k = clampf(h / 0.45, 0.0, 1.0) - 1.0
		var pop = max(0.02, 1.0 + 2.7 * k * k * k + 1.7 * k * k)
		fx.wall.scale.y = pop
		fx.wall.position.y = 0.08 + 0.275 * pop
		fx.ring.scale = Vector3.ONE * (0.3 + h * 2.5)
		fx.ring.transparency = clampf(h / 1.0, 0.0, 1.0)
		fx.beam.transparency = clampf(h / 0.9, 0.0, 1.0)
	fx.lamp.position = to + Vector3(0, 1, 0) if fx.hit else orb_at
	fx.lamp.light_energy = max(0.0, 6.0 - h * 5.0) if fx.hit else 2.0 * smoothstep(0.0, 1.2, t)
	var look = Vector3.ZERO
	if t >= 4.2:
		finish_fx()
	return look

func finish_fx():
	men[fx.i].position = world(pos[fx.i])
	men[fx.i].rotation.y = PI if fx.i == 0 else 0.0
	fx.root.queue_free()
	fx = {}
	flash.color.a = 0.0
	sun.light_energy = 1.0
	env.ambient_light_energy = 1.0
	turn = 1 - turn
	mode = 0
	refresh()

func make_sword():
	var g = Node3D.new()
	add_child(g)
	box(g, Vector3(0.14,0.9,0.03), Vector3(0,0.62,0), Color("5fd8ff"), 1.5)
	box(g, Vector3(0.04,0.95,0.045), Vector3(0,0.62,0), Color.WHITE, 4.0)
	var tip = MeshInstance3D.new()
	var pr = PrismMesh.new()
	pr.size = Vector3(0.14,0.22,0.03)
	tip.mesh = shine(pr, Color("9fe8ff")).mesh
	tip.position.y = 1.18
	g.add_child(tip)
	for side in [-1.0, 1.0]:
		var wing = box(g, Vector3(0.24,0.07,0.09), Vector3(side*0.12,0.15,0), Color("ffc53d"), 0.6)
		wing.rotation.z = side * 0.45
	box(g, Vector3(0.1,0.1,0.11), Vector3(0,0.13,0), Color("ff2d55"), 3.0)
	box(g, Vector3(0.07,0.24,0.07), Vector3(0,-0.02,0), Color("2a1a12"))
	box(g, Vector3(0.12,0.08,0.12), Vector3(0,-0.17,0), Color("ffc53d"), 0.6)
	var glow_light = OmniLight3D.new()
	glow_light.light_color = Color("5fd8ff")
	glow_light.omni_range = 2.5
	glow_light.position.y = 0.6
	g.add_child(glow_light)
	return g

func find_path(a, b):
	var queue = [a]
	var from = {a: a}
	var k = 0
	while k < queue.size():
		var c = queue[k]
		k += 1
		for n in near(walls, c):
			if not from.has(n):
				from[n] = c
				queue.append(n)
	if not from.has(b):
		return [a, b]
	var path = [b]
	while path[0] != a:
		path.push_front(from[path[0]])
	return path

func start_finale():
	var w = winner
	var path = find_path(pos[w], pos[1-w])
	var target = world(pos[1-w])
	path.pop_back()
	var pts = []
	for c in path:
		pts.append(world(c))
	var dir = (target - pts[-1]).normalized()
	pts.append(target - dir * 0.75)
	var color = Color("ff5a36") if w == 0 else Color("3db8ff")
	var aura = sparks(self, color, 100, 0.7, 0.8, 0.05)
	var burst = sparks(self, color, 180, 1.4, 4.5, 0.07)
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.gravity = Vector3(0, -4, 0)
	burst.position = target + Vector3(0, 0.7, 0)
	var line = box(self, Vector3(0.05,2.4,0.05), target + Vector3(0,0.8,0), Color.WHITE, 5.0)
	line.visible = false
	fin = {"t": -0.5, "pts": pts, "dir": dir, "target": target, "color": color,
		"aura": aura, "burst": burst, "line": line, "halves": [], "cam": cam.position, "shot": -1, "pose": [], "eye": cam.position, "look": Vector3.ZERO}
	grid_ui.visible = false
	label.visible = false
	for b in bars:
		b.visible = true

func split_loser():
	var l = 1 - winner
	men[l].visible = false
	var shirt = Color("e5533d") if l == 0 else Color("2f6fd6")
	var mats = [mat_of(Color("1f2a44")), mat_of(shirt), mat_of(Color("f1c27d")), mat_of(fin.color, 3.0)]
	var cube = BoxMesh.new()
	cube.size = Vector3(0.095, 0.12, 0.12)
	var basis_l = Basis(Vector3.UP, men[l].rotation.y)
	for y in 10:
		for x in 5:
			for z in 2:
				var kind = 0 if y < 4 else (1 if y < 8 else 2)
				if randf() < 0.12:
					kind = 3
				var piece = put(self, cube, Vector3.ZERO)
				piece.material_override = mats[kind]
				var at = fin.target + basis_l * Vector3((x - 2) * 0.1, 0.07 + y * 0.125, (z - 0.5) * 0.13)
				piece.position = at
				var out = (at - fin.target - Vector3(0, 0.6, 0)).normalized()
				piece.set_meta("at", at)
				piece.set_meta("v", out * randf_range(0.8, 2.6) + Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 3.2), randf_range(-0.6, 0.6)))
				fin.halves.append(piece)
	var view = get_viewport().get_visible_rect().size
	var layer = CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	for n in 12:
		var line = Line2D.new()
		var mid = Vector2(randf_range(0.2, 0.8) * view.x, randf_range(0.2, 0.8) * view.y)
		var reach = Vector2.from_angle(randf() * PI) * view.length()
		line.points = PackedVector2Array([mid - reach, mid, mid + reach])
		var curve = Curve.new()
		curve.add_point(Vector2(0, 0))
		curve.add_point(Vector2(0.5, 1))
		curve.add_point(Vector2(1, 0))
		line.width_curve = curve
		line.width = randf_range(10.0, 24.0)
		line.default_color = Color.WHITE if n % 3 else fin.color
		line.visible = false
		layer.add_child(line)
		var tw = line.create_tween()
		tw.tween_interval(n * 0.08)
		tw.tween_callback(line.show)
		tw.tween_interval(1.6)
		tw.tween_property(line, "modulate:a", 0.0, 0.8)
	get_tree().create_timer(4.0).timeout.connect(layer.queue_free)

func along(pts, k):
	var f = k * (pts.size() - 1)
	var n = min(int(f), pts.size() - 2)
	return pts[n].lerp(pts[n+1], f - n)

func finale(delta):
	var before = fin.t
	fin.t += delta
	var T = fin.t
	var t = warp(T)
	for ev in [[0.1,"music"],[2.0,"whoosh"],[8.0,"rise"],[24.2,"heart"],[25.4,"heart"],[26.4,"whoosh"],[27.0,"slash"],[27.2,"boom"],[32.0,"boom"],[33.2,"whoosh"]]:
		if before < ev[0] and T >= ev[0]:
			play(ev[1])
	if T > 13.0 and T < 20.0 and int(before * 4.5) != int(T * 4.5):
		play("step")
	var w = winner
	var man = men[w]
	var sw = swords[w]
	var dir = fin.dir
	var right = dir.cross(Vector3.UP).normalized()
	var start = fin.pts[0]
	var stop = fin.pts[-1]
	var target = fin.target
	var eye = fin.cam
	var look = Vector3.ZERO
	var arm = 0.0
	var legs = 0.0
	var dim = smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(11.5, 12.5, t))
	sun.light_energy = 1.0 - 0.65 * dim
	env.ambient_light_energy = 1.0 - 0.55 * dim
	fin.aura.position = man.position + Vector3(0, 0.6, 0)
	fin.aura.emitting = t > 1.8 and t < 8.9
	if t < 0.0:
		return look
	if t < 2.5:
		# qilich qo'lga uchib keladi
		var k = smoothstep(0.5, 2.0, t)
		var home = Vector3(0, 0.45, -5.15 if w == 0 else 5.15)
		sw.position = home.lerp(start + Vector3(0.3, 0.9, 0), k) + Vector3(0, sin(k * PI) * 1.8, 0)
		sw.rotation.y = k * TAU * 3.0
		arm = -2.9 * k
		var ang = 0.6 + t * 0.4
		eye = start + Vector3(sin(ang) * 3.5, 1.8, cos(ang) * 3.5)
		look = start + Vector3(0, 0.9, 0)
	elif sw.get_parent() != hands[w]:
		sw.reparent(hands[w])
		sw.position = Vector3.ZERO
		sw.rotation = Vector3(PI, 0, 0)
	if t >= 2.5 and t < 4.2:
		# kuch yig'ish
		arm = -3.0
		man.rotation.y = atan2(dir.x, dir.z)
		eye = start + dir * (3.2 - (t - 2.5) * 0.6) + right * 1.5 + Vector3(0, 0.6, 0)
		look = start + Vector3(0, 1.1, 0)
	elif t >= 4.2 and t < 7.6:
		# yo'lak bo'ylab yugurish: sekin boshlanib, tezlashadi
		var k = pow((t - 4.2) / 3.4, 1.6)
		var here = along(fin.pts, k)
		var ahead = along(fin.pts, min(1.0, k + 0.03)) - here
		if ahead.length() > 0.01:
			man.rotation.y = atan2(ahead.x, ahead.z)
		man.position = here
		legs = sin(T * 16.0) * 1.2
		arm = 0.8
		var back = Vector3(sin(man.rotation.y), 0, cos(man.rotation.y))
		eye = here - back * 3.0 + right * 1.4 + Vector3(0, 2.3, 0)
		look = here + Vector3(0, 0.7, 0)
	elif t >= 7.6 and t < 9.6:
		# sakrash (sekin), keyin keskin zarba va qotgan kadr
		var k = smoothstep(7.6, 8.8, t)
		man.rotation.y = atan2(dir.x, dir.z)
		man.position = stop + Vector3(0, sin(k * PI) * 1.3, 0)
		arm = lerpf(-3.1, -0.6, smoothstep(8.7, 8.85, t))
		eye = target + right * (4.0 - k) + Vector3(0, 1.0 + k * 0.5, 0)
		look = target + Vector3(0, 1.0, 0)
		if t >= 8.85 and fin.halves.is_empty():
			split_loser()
			flash.color.a = 0.9
			fin.line.visible = true
	elif t >= 9.6:
		man.position = stop
		arm = -0.6 if t < 11.0 else -2.9
		var ang = (t - 9.6) * 0.35
		eye = target + (right * cos(ang) - dir * sin(ang)) * 4.2 + Vector3(0, 2.2, 0)
		look = target + Vector3(0, 0.6, 0)
		if not fin.burst.emitting and t < 9.7:
			fin.burst.emitting = true
			fin.line.visible = false
	if not fin.halves.is_empty():
		var h = max(0.0, t - 9.6)
		for piece in fin.halves:
			var v = piece.get_meta("v")
			var at = piece.get_meta("at") + v * h + Vector3(0, -2.2 * h * h, 0)
			at.y = max(at.y, 0.14)
			piece.position = at
			piece.rotation = Vector3(v.z, v.x, v.y) * min(h, 1.3)
			piece.scale = Vector3.ONE * (0.92 if h == 0.0 else max(0.01, 1.0 - smoothstep(2.0, 2.9, h)))
	flash.color.a = move_toward(flash.color.a, 0.0, delta * 2.0)
	fin.burst.speed_scale = 0.4
	var running = t >= 4.2 and t < 7.6
	var flex = smoothstep(32.6, 33.8, T) * (1.0 - smoothstep(37.2, 38.0, T))
	var soft_pose = 1.0 - exp(-12.0 * delta)
	var goal = []
	for j in 2:
		var side = -1.0 if j == 0 else 1.0
		var phase = T * 14.0 + j * PI
		var hip = -sin(phase) * 0.95 - 0.15 if running else -side * 0.12
		var knee = 0.25 + 1.7 * max(0.0, cos(phase)) if running else 0.2
		var sh = sin(phase) * 0.9 if running else (arm if j == 1 else arm * 0.6)
		var bend = -1.5 if running else -0.35
		goal.append_array([hip, knee, lerpf(sh, 0.0, flex), lerpf(bend, 0.0, flex), side * 1.57 * flex, side * (1.75 + 0.15 * sin(T * 5.0)) * flex])
	if fin.pose.is_empty():
		fin.pose = goal.duplicate()
	for n in 12:
		fin.pose[n] = lerpf(fin.pose[n], goal[n], soft_pose)
	for j in 2:
		var b = j * 6
		limbs[w][j].rotation.x = fin.pose[b]
		knees[w][j].rotation.x = fin.pose[b+1]
		limbs[w][j+2].rotation = Vector3(fin.pose[b+2], 0, fin.pose[b+4])
		elbows[w][j].rotation = Vector3(fin.pose[b+3], 0, fin.pose[b+5])
	man.rotation.x = lerpf(man.rotation.x, 0.3 if running else -0.08 * flex, soft_pose)
	if running:
		man.position.y += abs(cos(T * 14.0)) * 0.09
	var p = man.position
	var face = Vector3(sin(man.rotation.y), 0, cos(man.rotation.y))
	var limits = [4.0, 8.0, 10.5, 13.0, 15.5, 17.5, 20.0, 24.0, 29.5, 33.0]
	var shot = 0
	while shot < limits.size() and T >= limits[shot]:
		shot += 1
	var from_t = 0.0 if shot == 0 else limits[shot-1]
	var to_t = 38.0 if shot == limits.size() else limits[shot]
	var u = smoothstep(0.0, 1.0, (T - from_t) / (to_t - from_t))
	var fov = 45.0
	match shot:
		0:
			look = sw.global_position + Vector3(0, 0.45, 0)
			eye = look + Vector3(lerpf(1.8, -0.6, u), lerpf(-0.1, 0.5, u), lerpf(2.4, 1.6, u))
		2:
			eye = p + dir * lerpf(2.6, 1.8, u) + right * lerpf(-0.6, 0.3, u) + Vector3(0, 0.2, 0)
			look = p + Vector3(0, lerpf(0.7, 1.2, u), 0)
			fov = 44.0
		3:
			eye = p + dir * lerpf(1.7, 1.25, u) + right * lerpf(0.6, 0.25, u) + Vector3(0, 1.12, 0)
			look = p + Vector3(0, 1.07, 0)
			fov = lerpf(36.0, 28.0, u)
		4:
			eye = p - face * lerpf(3.0, 2.0, u) + Vector3(0, lerpf(1.8, 1.0, u), 0)
			look = p + face + Vector3(0, 0.7, 0)
			fov = lerpf(55.0, 70.0, u)
		5:
			eye = p + right * 2.8 + face * lerpf(-1.0, 1.0, u) + Vector3(0, 0.3, 0)
			look = p + Vector3(0, 0.7, 0)
			fov = 52.0
		6:
			eye = p + face * lerpf(3.0, 1.9, u) + right * 0.5 + Vector3(0, 0.4, 0)
			look = p + Vector3(0, 0.85, 0)
			fov = 60.0
		7:
			eye = target - dir * lerpf(1.9, 1.3, u) + right * 0.5 + Vector3(0, 1.15, 0)
			look = target + Vector3(0, 1.05, 0)
			fov = lerpf(36.0, 27.0, u)
		8:
			eye = target + right * lerpf(5.0, 3.4, u) - dir * lerpf(1.0, -0.4, u) + Vector3(0, lerpf(0.5, 1.4, u), 0)
			look = target + Vector3(0, 1.1, 0)
		9:
			var ang = lerpf(0.0, 2.0, u)
			eye = target + (right * cos(ang) - dir * sin(ang)) * 4.0 + Vector3(0, 1.8, 0)
			look = target + Vector3(0, 0.6, 0)
		10:
			var ang = lerpf(-0.9, 0.7, u)
			eye = p + (dir * cos(ang) + right * sin(ang)) * lerpf(3.0, 2.1, u) + Vector3(0, lerpf(0.25, 0.6, u), 0)
			look = p + Vector3(0, 0.95, 0)
	var back_k = smoothstep(36.8, 38.0, T)
	eye = eye.lerp(fin.cam, back_k)
	look = look.lerp(Vector3.ZERO, back_k)
	var soft = 1.0 if shot != fin.shot else 1.0 - exp(-12.0 * delta)
	fin.shot = shot
	cam.fov = lerpf(fov, 45.0, back_k)
	fin.eye = fin.eye.lerp(eye, soft)
	cam.position = fin.eye + Vector3(sin(T * 1.3) * 0.02, sin(T * 1.7) * 0.015, 0)
	fin.look = fin.look.lerp(look, soft)
	var q = max(0.0, 0.25 - abs(T - 27.3) * 0.25) + max(0.0, 0.2 - abs(T - 32.2) * 0.25)
	if shot >= 4 and shot <= 6:
		q += 0.012
	cam.position += Vector3(randf_range(-q, q), randf_range(-q, q), 0)
	if t >= 12.5:
		var look_end = Vector3.ZERO
		fin.aura.queue_free()
		fin.burst.queue_free()
		fin.line.queue_free()
		for h in fin.halves:
			h.queue_free()
		fin = {}
		cam.fov = 45.0
		man.rotation.x = 0.0
		for j in 2:
			limbs[w][j+2].rotation.z = 0.0
			elbows[w][j].rotation.z = 0.0
		grid_ui.visible = true
		label.visible = true
		for b in bars:
			b.visible = false
		sun.light_energy = 1.0
		env.ambient_light_energy = 1.0
		return look_end
	return fin.look

func warp(T):
	var keys = [[0.0,-0.5],[2.0,0.0],[8.0,2.5],[13.0,4.2],[20.0,7.6],[24.0,8.7],[27.0,8.82],[27.25,8.87],[29.5,8.9],[32.0,9.6],[38.0,12.5]]
	for n in range(1, keys.size()):
		if T < keys[n][0]:
			return remap(T, keys[n-1][0], keys[n][0], keys[n-1][1], keys[n][1])
	return 12.5

func to_wav(samples, rate):
	var data = PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func synth(f0, f1, dur, noise, rise = false):
	var n = int(22050 * dur)
	var out = PackedFloat32Array()
	out.resize(n)
	var phase = 0.0
	var low = 0.0
	for i in n:
		var k = float(i) / n
		var f = lerpf(f0, f1, k)
		phase += f / 22050.0
		low += (randf_range(-1.0, 1.0) - low) * clamp(f / 3000.0, 0.03, 1.0)
		var amp = k * min(1.0, (1.0 - k) * 15.0) if rise else pow(1.0 - k, 2.0) * min(1.0, i / 60.0)
		out[i] = tanh(lerpf(sin(phase * TAU), low * 2.0, noise) * 2.0) * amp * 0.7
	return to_wav(out, 22050)

func make_music():
	# re minor: og'ir bas, torli akkordlar, taiko; zarbadan oldin jimlik, keyin re major
	var rate = 11025
	var out = PackedFloat32Array()
	out.resize(rate * 38)
	var chords = [[146.8,174.6,220.0], [116.5,146.8,174.6], [98.0,116.5,146.8], [110.0,138.6,164.8]]
	var hero = [[146.8,185.0,220.0], [196.0,246.9,293.7], [220.0,277.2,329.6], [293.7,370.0,440.0]]
	for i in out.size():
		var t = float(i) / rate
		var after = t >= 27.2
		var set_now = hero if after else chords
		var chord = set_now[int((t - 27.2 if after else t) / 3.0) % 4]
		var pad = 0.0
		for f in chord:
			var x = t * f * TAU
			pad += sin(x) + 0.4 * sin(x * 2.003) + 0.2 * sin(x * 3.0)
		var bass = tanh(3.0 * sin(t * chord[0] * 0.5 * TAU))
		var beat = 1.0 if t < 13.0 else (0.45 if t < 20.0 else 0.6)
		var hit = fmod(t, beat)
		var drum = sin(TAU * (48.0 * hit + 30.0 * (1.0 - exp(-hit * 25.0)) / 25.0)) * exp(-hit * 9.0)
		var vol = min(1.0, t / 4.0) * min(1.0, (38.0 - t) / 2.0)
		if t > 24.0 and not after:
			vol *= max(0.0, 1.0 - (t - 24.0))
		out[i] = (pad * 0.07 + bass * 0.1 + drum * (0.55 if t > 8.0 else 0.2)) * vol
	return to_wav(out, rate)

func ball_at(parent, radius, color):
	var m = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2
	m.radial_segments = 10
	m.rings = 5
	m.material = mat_of(color)
	put(parent, m, Vector3.ZERO)

func play(key):
	var a = AudioStreamPlayer.new()
	a.stream = sfx[key]
	a.volume_db = -4.0 if key == "music" else 0.0
	a.add_to_group("sounds")
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func mat_of(color, glow = 0.0):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func cone(bottom, top, height, mat):
	var c = CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = height
	c.radial_segments = 8
	c.rings = 1
	c.material = mat
	return c

func put(parent, mesh, at):
	var m = MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m

func around(low, high_r):
	var a = randf() * TAU
	var r = randf_range(low, high_r)
	return Vector3(cos(a) * r, -0.5, sin(a) * r)

func make_forest():
	seed(7)
	env.background_color = Color("0b1f2e")
	env.fog_enabled = true
	env.fog_light_color = Color("17424a")
	env.fog_density = 0.018
	put(self, cone(34.0, 34.0, 0.2, mat_of(Color("17352a"))), Vector3(0,-0.62,0))
	var ring = TorusMesh.new()
	ring.inner_radius = 7.0
	ring.outer_radius = 7.08
	ring.material = mat_of(Color("47ffd0"), 2.5)
	put(self, ring, Vector3(0,-0.48,0))
	var bark = cone(0.35, 0.18, 2.2, mat_of(Color("3a281f")))
	var leaves = [cone(1.4, 0.0, 1.8, mat_of(Color("14503f"))), cone(1.3, 0.0, 1.7, mat_of(Color("1d6b4a"))),
		cone(1.35, 0.0, 1.75, mat_of(Color("3b2f73")))]
	for n in 70:
		var tree = joint(self, around(8.5, 24.0))
		tree.scale = Vector3.ONE * randf_range(0.7, 1.4)
		put(tree, bark, Vector3(0,1.1,0))
		var crown = joint(tree, Vector3(0,1.8,0))
		var leaf = leaves[randi() % 3]
		for level in 3:
			var part = put(crown, leaf, Vector3(0, level * 0.8, 0))
			part.scale = Vector3.ONE * (1.0 - level * 0.22)
		trees.append(tree)
		crowns.append(crown)
	var stem = cone(0.08, 0.06, 0.35, mat_of(Color("e8dcc0")))
	var caps = [cone(0.28, 0.02, 0.2, mat_of(Color("ff4fa3"), 1.4)), cone(0.28, 0.02, 0.2, mat_of(Color("3de0ff"), 1.4))]
	var rock = SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 4
	rock.material = mat_of(Color("56636a"))
	for n in 60:
		var shroom = joint(self, around(6.0, 10.0))
		shroom.scale = Vector3.ONE * randf_range(0.6, 1.6)
		put(shroom, stem, Vector3(0,0.17,0))
		put(shroom, caps[n % 2], Vector3(0,0.42,0))
		var stone = put(self, rock, around(5.8, 16.0))
		stone.scale = Vector3(randf_range(0.3,0.9), randf_range(0.2,0.5), randf_range(0.3,0.9))
	var shard = SphereMesh.new()
	shard.radius = 0.18
	shard.height = 0.75
	shard.radial_segments = 4
	shard.rings = 1
	shard.material = mat_of(Color("b56bff"), 2.2)
	for n in 12:
		var a = n * TAU / 12.0
		floats.append(put(self, shard, Vector3(cos(a) * 7.0, 0.5, sin(a) * 7.0)))
	for x in [-6.0, 6.0]:
		for z in [-6.0, 6.0]:
			var lamp = OmniLight3D.new()
			lamp.light_color = Color("47ffd0") if x * z > 0 else Color("b56bff")
			lamp.omni_range = 6.0
			lamp.position = Vector3(x, 1.0, z)
			add_child(lamp)
	var shader = Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled; void vertex() { VERTEX.x += sin(TIME * 1.8 + float(INSTANCE_ID)) * 0.14 * (VERTEX.y + 0.25); } void fragment() { ALBEDO = mix(vec3(0.03,0.15,0.08), vec3(0.2,0.65,0.35), 1.0 - UV.y); }"
	var wind = ShaderMaterial.new()
	wind.shader = shader
	var blade = PrismMesh.new()
	blade.size = Vector3(0.09, 0.5, 0.01)
	blade.material = wind
	grass = MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.mesh = blade
	grass.instance_count = 1800
	for n in 1800:
		var at = around(5.7, 17.0) + Vector3(0, 0.22, 0)
		grass.set_instance_transform(n, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.6, 1.4)), at))
	var field = MultiMeshInstance3D.new()
	field.multimesh = grass
	add_child(field)
	var flies = sparks(self, Color("eaff7a"), 140, 6.0, 0.35, 0.035)
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(11, 2, 11)
	flies.position.y = 1.8
	flies.preprocess = 6.0
	flies.emitting = true
	randomize()
