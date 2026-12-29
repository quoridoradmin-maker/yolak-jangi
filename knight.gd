extends Node
# "Stelae knight" by Muru (CC BY 4.0) - kubik odamchalar o'rniga ritsar

const HEIGHT = 1.45
var main
var skels = []
var ready_ok = false

func _ready():
	process_priority = 10
	setup.call_deferred()

func material(n, tint):
	var m = StandardMaterial3D.new()
	var p = "res://k%d_" % n
	m.albedo_texture = load(p + "base.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "normal.jpg")
	m.roughness_texture = load(p + "rough.jpg")
	m.metallic = 0.6
	m.metallic_texture = load(p + "metal.jpg")
	m.rim_enabled = true
	m.rim = 0.5
	m.emission_enabled = true
	m.emission = tint
	m.emission_energy_multiplier = 0.06
	return m

func setup():
	main = get_parent()
	var scene = load("res://knight.fbx")
	for i in 2:
		var man = main.men[i]
		for mesh in man.find_children("*", "MeshInstance3D", true, false):
			mesh.visible = false
		var k = scene.instantiate()
		man.add_child(k)
		for a in k.find_children("*", "AnimationPlayer", true, false):
			a.free()
		var tint = Color(1.7, 0.75, 0.65) if i == 0 else Color(0.7, 1.0, 1.8)
		var body = null
		for mesh in k.find_children("*", "MeshInstance3D", true, false):
			if mesh.name.begins_with("sword"):
				mesh.visible = false
			else:
				body = mesh
				mesh.material_override = material(1, tint)
		# o'lcham va balandlik suyaklardan olinadi
		var skel = body.get_node(body.skeleton)
		var frame = relative(k, skel)
		var head = frame * skel.get_bone_global_rest(bone(skel, "Head")).origin
		var toe = frame * skel.get_bone_global_rest(bone(skel, "LeftToeBase")).origin
		var hips = frame * skel.get_bone_global_rest(bone(skel, "Hips")).origin
		var s = HEIGHT * 0.82 / (head.y - toe.y)
		k.scale = Vector3.ONE * s
		k.position = Vector3(-hips.x * s, -toe.y * s + 0.03, -hips.z * s)
		var rest = []
		for b in skel.get_bone_count():
			rest.append(skel.get_bone_global_rest(b))
		skels.append({"s": skel, "rest": rest})
		var holder = main.swords[i]
		for part in holder.find_children("*", "MeshInstance3D", true, false):
			part.visible = false
		var blade = MeshInstance3D.new()
		for mesh in k.find_children("sword*", "MeshInstance3D", true, false):
			blade.mesh = mesh.mesh
		blade.material_override = material(2, Color(1.3, 1.3, 1.4))
		var sb = blade.mesh.get_aabb()
		var bs = 1.35 / sb.size.y
		blade.scale = Vector3.ONE * bs
		blade.position = Vector3(-sb.get_center().x * bs, 1.1 - sb.end.y * bs, -sb.get_center().z * bs)
		holder.add_child(blade)
	var layer = CanvasLayer.new()
	add_child(layer)
	var credit = Label.new()
	credit.text = "Model: Stelae knight - Muru (CC BY 4.0)"
	credit.position = Vector2(24, 132)
	credit.add_theme_font_size_override("font_size", 18)
	credit.modulate.a = 0.6
	layer.add_child(credit)
	ready_ok = true

func relative(root, node):
	var t = Transform3D()
	while node != root:
		t = node.transform * t
		node = node.get_parent()
	return t

func bone(skel, bone_name):
	return skel.find_bone("QuickRigCharacter_" + bone_name)

func aim(data, from_name, to_name, dir):
	# suyakni berilgan yo'nalishga buradi
	var skel = data.s
	var b = bone(skel, from_name)
	var c = bone(skel, to_name)
	var from = (data.rest[c].origin - data.rest[b].origin).normalized()
	var turn = Basis(Quaternion(from, dir.normalized()))
	var pose = skel.get_bone_global_pose(b)
	pose.basis = turn * data.rest[b].basis
	skel.set_bone_global_pose(b, pose)

func _process(_delta):
	if not ready_ok:
		return
	var time = Time.get_ticks_msec() / 1000.0
	for i in 2:
		var man = main.men[i]
		var data = skels[i]
		var skel = data.s
		var to_skel = skel.global_basis.orthonormalized().inverse() * man.global_basis.orthonormalized()
		var chest = bone(skel, "Spine1")
		if data.has("spine"):
			skel.set_bone_pose_rotation(chest, data.spine * Quaternion(Vector3.RIGHT, sin(time * 2.0 + i * 2.0) * 0.03))
		else:
			data.spine = skel.get_bone_pose_rotation(chest)
		for j in 2:
			var side = "Right" if j == 0 else "Left"
			var out = -1.0 if j == 0 else 1.0
			var hip = main.limbs[i][j]
			var knee = main.knees[i][j]
			var arm = main.limbs[i][j + 2]
			var elbow = main.elbows[i][j]
			aim(data, side + "UpLeg", side + "Leg", to_skel * (hip.basis * Vector3(out * 0.08, -1, 0)))
			aim(data, side + "Leg", side + "Foot", to_skel * (hip.basis * knee.basis * Vector3(0, -1, 0)))
			aim(data, side + "Arm", side + "ForeArm", to_skel * (arm.basis * Vector3(out * 0.28, -1, 0)))
			aim(data, side + "ForeArm", side + "Hand", to_skel * (arm.basis * elbow.basis * Vector3(out * 0.12, -1, 0.15)))
		var sword = main.swords[i]
		if sword.get_parent() == main.hands[i]:
			sword.global_position = skel.global_transform * skel.get_bone_global_pose(bone(skel, "LeftHand")).origin
	# parchalar zirh rangida
	if not main.fin.is_empty():
		var loser = 1 - main.winner
		var n = 0
		for piece in main.fin.halves:
			n += 1
			if n % 7 != 0 and not piece.has_meta("armor"):
				piece.set_meta("armor", true)
				var metal = StandardMaterial3D.new()
				metal.albedo_color = Color("5a1c1c") if loser == 0 else Color("1c2c5a")
				metal.metallic = 0.8
				metal.roughness = 0.35
				piece.material_override = metal
