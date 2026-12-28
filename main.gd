
extends Node3D

var player: CharacterBody3D
var camera_arm: SpringArm3D
var characters: Array[CharacterBody3D] = []
var active_character := 0
var joystick := Vector2.ZERO

var health := 100.0
var hunger := 100.0
var thirst := 100.0
var speed := 6.0
var gravity := 18.0
var survival_timer := 0.0
var status_label: Label

func _ready():
	create_world()
	create_characters()
	create_mobile_controls()
	switch_character(0)

func create_world():
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.5
	add_child(sun)

	var ground_body = StaticBody3D.new()
	add_child(ground_body)

	var ground = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(100, 100)
	ground.mesh = plane
	var grass = StandardMaterial3D.new()
	grass.albedo_color = Color(0.12, 0.32, 0.12)
	ground.material_override = grass
	ground_body.add_child(ground)

	var floor_collision = CollisionShape3D.new()
	var floor_shape = BoxShape3D.new()
	floor_shape.size = Vector3(100, 0.2, 100)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	ground_body.add_child(floor_collision)

	var lake = MeshInstance3D.new()
	var water = PlaneMesh.new()
	water.size = Vector2(22, 16)
	lake.mesh = water
	lake.position = Vector3(0, 0.05, -12)
	var water_mat = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.05, 0.4, 0.8)
	lake.material_override = water_mat
	add_child(lake)

	for i in range(55):
		var x = randf_range(-42, 42)
		var z = randf_range(-42, 42)
		if Vector2(x, z + 12).length() < 13:
			continue
		create_tree(Vector3(x, 0, z))

	for i in range(5):
		create_hut(Vector3(15 + i * 5, 0, 5))

	for i in range(4):
		create_npc(Vector3(12 + i * 2, 0, 10))

func create_tree(pos):
	var tree = Node3D.new()
	tree.position = pos
	add_child(tree)

	var trunk = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.height = 3.5
	trunk.mesh = cylinder
	trunk.position.y = 1.75
	var bark = StandardMaterial3D.new()
	bark.albedo_color = Color(0.25, 0.12, 0.06)
	trunk.material_override = bark
	tree.add_child(trunk)

	var leaves = MeshInstance3D.new()
	var crown = SphereMesh.new()
	crown.radius = 2.2
	crown.height = 4.4
	leaves.mesh = crown
	leaves.position.y = 4.3
	var green = StandardMaterial3D.new()
	green.albedo_color = Color(0.04, 0.3, 0.08)
	leaves.material_override = green
	tree.add_child(leaves)

func create_hut(pos):
	var hut = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(4, 3, 4)
	hut.mesh = mesh
	hut.position = pos + Vector3(0, 1.5, 0)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.2, 0.1)
	hut.material_override = mat
	add_child(hut)

func create_npc(pos):
	var npc = MeshInstance3D.new()
	npc.mesh = CapsuleMesh.new()
	npc.position = pos + Vector3(0, 1, 0)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.45, 0.25)
	npc.material_override = mat
	add_child(npc)

func create_characters():
	var colors = [
		Color(0.2, 0.35, 0.7),
		Color(0.2, 0.5, 0.25),
		Color(0.5, 0.25, 0.15)
	]

	for i in range(3):
		var body = CharacterBody3D.new()
		body.name = "Character_" + str(i + 1)

		var visual = MeshInstance3D.new()
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.45
		capsule.height = 1.8
		visual.mesh = capsule
		visual.position.y = 0.9
		var mat = StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		visual.material_override = mat
		body.add_child(visual)

		var collision = CollisionShape3D.new()
		var shape = CapsuleShape3D.new()
		shape.radius = 0.45
		shape.height = 1.8
		collision.shape = shape
		collision.position.y = 0.9
		body.add_child(collision)

		body.position = Vector3(0, 0, 4)
		add_child(body)
		characters.append(body)

func switch_character(index):
	active_character = index
	for i in range(characters.size()):
		characters[i].visible = i == index
		characters[i].set_physics_process(i == index)

	player = characters[index]

	if camera_arm:
		camera_arm.queue_free()

	camera_arm = SpringArm3D.new()
	camera_arm.spring_length = 6
	camera_arm.position.y = 2
	player.add_child(camera_arm)

	var cam = Camera3D.new()
	cam.current = true
	camera_arm.add_child(cam)

func _physics_process(delta):
	if not player or health <= 0:
		return

	var direction = Vector3(joystick.x, 0, joystick.y)
	if direction.length() > 1:
		direction = direction.normalized()

	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed

	if not player.is_on_floor():
		player.velocity.y -= gravity * delta
	else:
		player.velocity.y = 0

	player.move_and_slide()

	survival_timer += delta
	if survival_timer >= 5:
		survival_timer = 0
		hunger = max(0.0, hunger - 1.0)
		thirst = max(0.0, thirst - 1.5)

	if hunger <= 0 or thirst <= 0:
		health = max(0.0, health - 2.0)

	update_status()

func create_mobile_controls():
	var ui = CanvasLayer.new()
	add_child(ui)

	status_label = Label.new()
	status_label.position = Vector2(15, 15)
	status_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(status_label)

	var left = Button.new()
	left.text = "◀"
	left.position = Vector2(25, 430)
	left.size = Vector2(70, 70)
	ui.add_child(left)

	var right = Button.new()
	right.text = "▶"
	right.position = Vector2(165, 430)
	right.size = Vector2(70, 70)
	ui.add_child(right)

	var forward = Button.new()
	forward.text = "▲"
	forward.position = Vector2(95, 360)
	forward.size = Vector2(70, 70)
	ui.add_child(forward)

	var back = Button.new()
	back.text = "▼"
	back.position = Vector2(95, 500)
	back.size = Vector2(70, 70)
	ui.add_child(back)

	left.button_down.connect(func(): joystick.x = -1)
	left.button_up.connect(func(): joystick.x = 0)
	right.button_down.connect(func(): joystick.x = 1)
	right.button_up.connect(func(): joystick.x = 0)
	forward.button_down.connect(func(): joystick.y = -1)
	forward.button_up.connect(func(): joystick.y = 0)
	back.button_down.connect(func(): joystick.y = 1)
	back.button_up.connect(func(): joystick.y = 0)

	var change = Button.new()
	change.text = "SWITCH"
	change.position = Vector2(280, 430)
	change.size = Vector2(110, 65)
	ui.add_child(change)

	change.pressed.connect(func():
		switch_character((active_character + 1) % 3)
	)

	update_status()

func update_status():
	if status_label:
		status_label.text = "Health: %d\nHunger: %d\nThirst: %d" % [
			int(health), int(hunger), int(thirst)
		]
