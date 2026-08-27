extends Node

const MAX_SPIKEDNESS := 100
const SPIKED_PER_DRINK := 25
const SAFE_COLOR := Color("8b9299")
const SPIKED_COLORS := [
	Color("d94b4b"),
	Color("9b5de5"),
	Color("f08a24"),
	Color("35a7c7"),
	Color("df4f9b")
]

var drink_mesh: Node3D
var drink_visual: Node3D
var drink_base_y := 0.34
var spikedness_bar: ProgressBar
var status_label: Label
var turn_label: Label
var prompt_label: Label
var drink_button: Button
var refuse_button: Button
var blackout: ColorRect
var game_over_panel: PanelContainer

var current_drink_spiked := false
var spikedness := 0
var turn_number := 0
var choosing := false
var game_over := false


func _ready() -> void:
	randomize()
	build_world()
	build_ui()
	serve_next_drink()


func build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("17141c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff0d0")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 3.15, 4.7)
	camera.fov = 58.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.65, 0.0))

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52.0, -25.0, 0.0)
	key_light.light_color = Color("ffe2b5")
	key_light.light_energy = 1.25
	key_light.shadow_enabled = true
	add_child(key_light)

	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-2.8, 3.2, 2.0)
	fill_light.light_color = Color("a5bcff")
	fill_light.light_energy = 4.0
	fill_light.omni_range = 8.0
	add_child(fill_light)

	create_box("Floor", Vector3(14.0, 0.15, 14.0), Vector3(0.0, -0.65, 0.0), Color("211d27"))
	create_box("BackWall", Vector3(12.0, 6.0, 0.2), Vector3(0.0, 2.0, -3.2), Color("302735"))
	create_box("BarCounter", Vector3(8.0, 0.55, 3.4), Vector3(0.0, 0.0, 0.0), Color("6b3f27"), 0.62)
	create_box("BarFront", Vector3(8.0, 1.5, 0.3), Vector3(0.0, -0.55, 1.55), Color("432719"), 0.72)

	# A simple raised mat frames the drink and makes the interaction point obvious.
	create_box("BarMat", Vector3(2.4, 0.06, 1.45), Vector3(0.0, 0.31, 0.05), Color("171719"), 0.9)

	drink_mesh = Node3D.new()
	drink_mesh.name = "Drink"
	add_child(drink_mesh)

	var drink_scene := load("res://Assets/Martini toppings test.glb") as PackedScene
	if drink_scene:
		drink_visual = drink_scene.instantiate()
		drink_mesh.add_child(drink_visual)
		normalize_drink_model()
	else:
		# Keep the prototype playable if the imported model is moved or renamed.
		var fallback := MeshInstance3D.new()
		var fallback_box := BoxMesh.new()
		fallback_box.size = Vector3(0.72, 1.05, 0.72)
		fallback.mesh = fallback_box
		drink_mesh.add_child(fallback)
		drink_visual = fallback
		drink_base_y = 0.86
	drink_mesh.position = Vector3(0.0, drink_base_y, 0.0)


func create_box(node_name: String, size: Vector3, position: Vector3, color: Color, roughness := 0.8) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	mesh_instance.material_override = material
	add_child(mesh_instance)
	return mesh_instance


func normalize_drink_model() -> void:
	var bounds := get_model_bounds(drink_visual)
	var largest_dimension: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if largest_dimension > 0.001:
		drink_visual.scale = Vector3.ONE * (1.15 / largest_dimension)
		bounds = get_model_bounds(drink_visual)
	# Offset the imported scene so its lowest point rests on the bar mat.
	drink_visual.position.y -= bounds.position.y - drink_mesh.global_position.y
	drink_base_y = 0.34


func get_model_bounds(root: Node3D) -> AABB:
	var combined := AABB()
	var found_mesh := false
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if not mesh_instance.mesh:
			continue
		var world_bounds := mesh_instance.global_transform * mesh_instance.mesh.get_aabb()
		if found_mesh:
			combined = combined.merge(world_bounds)
		else:
			combined = world_bounds
			found_mesh = true
	return combined


func color_drink(color: Color) -> void:
	for child in drink_visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.28
		material.metallic = 0.05
		mesh_instance.material_override = material


func build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var title := Label.new()
	title.text = "LAST CALL"
	title.position = Vector2(34, 25)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffe4b8"))
	canvas.add_child(title)

	turn_label = Label.new()
	turn_label.position = Vector2(37, 65)
	turn_label.add_theme_font_size_override("font_size", 18)
	turn_label.add_theme_color_override("font_color", Color("c4b9c9"))
	canvas.add_child(turn_label)

	var meter_panel := PanelContainer.new()
	meter_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	meter_panel.position = Vector2(-350, 26)
	meter_panel.size = Vector2(320, 88)
	canvas.add_child(meter_panel)

	var meter_margin := MarginContainer.new()
	meter_margin.add_theme_constant_override("margin_left", 14)
	meter_margin.add_theme_constant_override("margin_right", 14)
	meter_margin.add_theme_constant_override("margin_top", 10)
	meter_margin.add_theme_constant_override("margin_bottom", 12)
	meter_panel.add_child(meter_margin)

	var meter_stack := VBoxContainer.new()
	meter_stack.add_theme_constant_override("separation", 6)
	meter_margin.add_child(meter_stack)

	var meter_label := Label.new()
	meter_label.text = "SPIKEDNESS"
	meter_label.add_theme_font_size_override("font_size", 17)
	meter_stack.add_child(meter_label)

	spikedness_bar = ProgressBar.new()
	spikedness_bar.max_value = MAX_SPIKEDNESS
	spikedness_bar.value = 0
	spikedness_bar.custom_minimum_size = Vector2(290, 26)
	spikedness_bar.show_percentage = true
	meter_stack.add_child(spikedness_bar)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-260, -178)
	bottom.size = Vector2(520, 145)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	canvas.add_child(bottom)

	prompt_label = Label.new()
	prompt_label.text = "A new drink has arrived. What do you do?"
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 22)
	prompt_label.add_theme_color_override("font_color", Color.WHITE)
	bottom.add_child(prompt_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	bottom.add_child(buttons)

	drink_button = Button.new()
	drink_button.text = "DRINK  [D]"
	drink_button.custom_minimum_size = Vector2(220, 58)
	drink_button.add_theme_font_size_override("font_size", 20)
	drink_button.pressed.connect(choose_drink)
	buttons.add_child(drink_button)

	refuse_button = Button.new()
	refuse_button.text = "REFUSE  [R]"
	refuse_button.custom_minimum_size = Vector2(220, 58)
	refuse_button.add_theme_font_size_override("font_size", 20)
	refuse_button.pressed.connect(choose_refuse)
	buttons.add_child(refuse_button)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color("d2cbd5"))
	bottom.add_child(status_label)

	blackout = ColorRect.new()
	blackout.color = Color(0, 0, 0, 0)
	blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(blackout)

	game_over_panel = PanelContainer.new()
	game_over_panel.visible = false
	game_over_panel.set_anchors_preset(Control.PRESET_CENTER)
	game_over_panel.position = Vector2(-230, -120)
	game_over_panel.size = Vector2(460, 240)
	canvas.add_child(game_over_panel)

	var game_over_stack := VBoxContainer.new()
	game_over_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	game_over_stack.add_theme_constant_override("separation", 15)
	game_over_panel.add_child(game_over_stack)

	var game_over_title := Label.new()
	game_over_title.text = "YOU BLACKED OUT"
	game_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_title.add_theme_font_size_override("font_size", 32)
	game_over_title.add_theme_color_override("font_color", Color("ef596f"))
	game_over_stack.add_child(game_over_title)

	var game_over_text := Label.new()
	game_over_text.text = "The spikedness meter reached its limit."
	game_over_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_text.add_theme_font_size_override("font_size", 17)
	game_over_stack.add_child(game_over_text)

	var restart := Button.new()
	restart.text = "TRY AGAIN  [SPACE]"
	restart.custom_minimum_size = Vector2(260, 55)
	restart.add_theme_font_size_override("font_size", 19)
	restart.pressed.connect(restart_game)
	game_over_stack.add_child(restart)


func serve_next_drink() -> void:
	turn_number += 1
	turn_label.text = "DRINK %02d" % turn_number
	current_drink_spiked = randf() < 0.58
	if current_drink_spiked:
		color_drink(SPIKED_COLORS.pick_random())
	else:
		color_drink(SAFE_COLOR)
	drink_mesh.visible = true
	drink_mesh.scale = Vector3.ZERO
	drink_mesh.position = Vector3(0.0, drink_base_y, 0.0)
	drink_mesh.rotation_degrees = Vector3(0.0, randf_range(-18.0, 18.0), 0.0)
	status_label.text = "Gray is safe. Any other color is spiked."
	prompt_label.text = "A new drink has arrived. What do you do?"
	set_choices_enabled(false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(drink_mesh, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(drink_mesh, "position:y", drink_base_y, 0.25).from(drink_base_y + 0.32)
	await tween.finished
	if not game_over:
		set_choices_enabled(true)


func choose_drink() -> void:
	if not choosing or game_over:
		return
	set_choices_enabled(false)
	if current_drink_spiked:
		spikedness = mini(MAX_SPIKEDNESS, spikedness + SPIKED_PER_DRINK)
		status_label.text = "That one was spiked! +%d spikedness" % SPIKED_PER_DRINK
		status_label.add_theme_color_override("font_color", Color("ff7185"))
	else:
		status_label.text = "Clean drink. You got lucky."
		status_label.add_theme_color_override("font_color", Color("a8e6b0"))
	animate_meter()
	await consume_drink()
	if spikedness >= MAX_SPIKEDNESS:
		trigger_game_over()
	else:
		await get_tree().create_timer(0.65).timeout
		serve_next_drink()


func choose_refuse() -> void:
	if not choosing or game_over:
		return
	set_choices_enabled(false)
	if current_drink_spiked:
		status_label.text = "Good call. That drink was spiked."
		status_label.add_theme_color_override("font_color", Color("a8e6b0"))
	else:
		status_label.text = "It was safe, but better cautious than sorry."
		status_label.add_theme_color_override("font_color", Color("e8d9a4"))
	await discard_drink()
	await get_tree().create_timer(0.65).timeout
	serve_next_drink()


func consume_drink() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(drink_mesh, "position", Vector3(0.0, 2.4, 3.2), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(drink_mesh, "rotation_degrees:x", -100.0, 0.38)
	tween.tween_property(drink_mesh, "scale", Vector3(0.25, 0.25, 0.25), 0.38)
	await tween.finished
	drink_mesh.visible = false


func discard_drink() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(drink_mesh, "position", Vector3(4.5 * side, -0.2, 0.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(drink_mesh, "rotation_degrees:z", 130.0 * side, 0.42)
	await tween.finished
	drink_mesh.visible = false


func animate_meter() -> void:
	create_tween().tween_property(spikedness_bar, "value", spikedness, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_choices_enabled(enabled: bool) -> void:
	choosing = enabled
	drink_button.disabled = not enabled
	refuse_button.disabled = not enabled


func trigger_game_over() -> void:
	game_over = true
	prompt_label.text = "Everything is fading..."
	status_label.text = "Your spikedness is too high."
	var tween := create_tween()
	tween.tween_property(blackout, "color", Color(0, 0, 0, 1), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	game_over_panel.visible = true
	game_over_panel.modulate.a = 0.0
	create_tween().tween_property(game_over_panel, "modulate:a", 1.0, 0.4)


func restart_game() -> void:
	game_over = false
	spikedness = 0
	turn_number = 0
	spikedness_bar.value = 0
	game_over_panel.visible = false
	blackout.color = Color(0, 0, 0, 0)
	drink_mesh.position = Vector3(0.0, drink_base_y, 0.0)
	drink_mesh.rotation_degrees = Vector3.ZERO
	drink_mesh.scale = Vector3.ONE
	serve_next_drink()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if game_over and event.keycode == KEY_SPACE:
		restart_game()
	elif event.keycode == KEY_D:
		choose_drink()
	elif event.keycode == KEY_R:
		choose_refuse()
