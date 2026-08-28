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

const DRINK_VARIANTS := [
	{"center": 10.6705, "radius": 1.15},
	{"center": 13.01116, "radius": 1.15},
	{"center": 15.44654, "radius": 1.15},
	{"center": 23.462, "radius": 1.35},
	{"center": 26.359, "radius": 1.35},
	{"center": 29.397, "radius": 1.35},
	{"center": 35.644, "radius": 1.40},
	{"center": 38.606, "radius": 1.40},
	{"center": 41.603, "radius": 1.40},
	{"center": 48.074, "radius": 1.40},
	{"center": 51.458, "radius": 1.40},
	{"center": 54.731, "radius": 1.40},
	{"center": 62.609, "radius": 1.18},
	{"center": 65.075, "radius": 1.18},
	{"center": 72.794, "radius": 1.18},
	{"center": 75.396, "radius": 1.15},
	{"center": 77.843, "radius": 1.15},
	{"center": 85.182, "radius": 1.22},
	{"center": 87.847, "radius": 1.22},
	{"center": 90.488, "radius": 1.22},
	{"center": 98.413, "radius": 1.15},
	{"center": 100.871, "radius": 1.15},
	{"center": 103.302, "radius": 1.15}
]
const DRINK_X_POSITIONS := [-1.8, 0.0, 1.8]

var drink_asset: PackedScene
var drink_meshes: Array[Node3D] = []
var drink_visuals: Array[Node3D] = []
var drink_base_ys: Array[float] = []
var drink_spiked: Array[bool] = []
var drink_variant_deck: Array[int] = []
var drink_coasters: Array[MeshInstance3D] = []
var coaster_materials: Array[StandardMaterial3D] = []
var spikedness_bar: ProgressBar
var status_label: Label
var turn_label: Label
var prompt_label: Label
var choice_buttons: Array[Button] = []
var blackout: ColorRect
var game_over_panel: PanelContainer
var menu_overlay: ColorRect
var menu_panel: PanelContainer
var menu_title: Label
var primary_menu_button: Button
var main_menu_buttons: VBoxContainer
var audio_settings: VBoxContainer
var volume_slider: HSlider
var volume_value_label: Label
var mute_check: CheckButton

var spikedness := 0
var turn_number := 0
var choosing := false
var game_over := false
var game_started := false
var menu_open := true
var choices_before_menu := false


func _ready() -> void:
	randomize()
	load_audio_settings()
	build_world()
	build_ui()
	show_title_menu()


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
	create_box("BarMat", Vector3(6.3, 0.06, 1.45), Vector3(0.0, 0.31, 0.05), Color("171719"), 0.9)

	drink_asset = load("res://Assets/Drinks1.glb") as PackedScene
	for index in 3:
		create_drink_coaster(index)
		create_drink_choice(index)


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


func create_drink_coaster(index: int) -> void:
	var coaster := MeshInstance3D.new()
	coaster.name = "DrinkCoaster%d" % (index + 1)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.62
	cylinder.bottom_radius = 0.62
	cylinder.height = 0.035
	coaster.mesh = cylinder
	coaster.position = Vector3(DRINK_X_POSITIONS[index], 0.36, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = SAFE_COLOR
	material.roughness = 0.48
	material.metallic = 0.12
	coaster.material_override = material
	add_child(coaster)
	drink_coasters.append(coaster)
	coaster_materials.append(material)


func create_drink_choice(index: int) -> void:
	var holder := Node3D.new()
	holder.name = "Drink%d" % (index + 1)
	add_child(holder)
	drink_meshes.append(holder)
	drink_visuals.append(Node3D.new())
	drink_base_ys.append(0.38)
	set_drink_variant(index, index)
	holder.position = Vector3(DRINK_X_POSITIONS[index], drink_base_ys[index], 0.0)


func set_drink_variant(choice_index: int, variant_index: int) -> void:
	var holder := drink_meshes[choice_index]
	var previous_visual := drink_visuals[choice_index]
	if is_instance_valid(previous_visual) and previous_visual.get_parent() == holder:
		holder.remove_child(previous_visual)
		previous_visual.queue_free()

	var visual := Node3D.new()
	visual.name = "SeparatedDrinkVariant%d" % (variant_index + 1)
	holder.add_child(visual)
	drink_visuals[choice_index] = visual

	if drink_asset:
		var source := drink_asset.instantiate()
		var variant: Dictionary = DRINK_VARIANTS[variant_index]
		var center_x: float = variant["center"]
		var radius: float = variant["radius"]
		for child in source.find_children("*", "MeshInstance3D", true, false):
			var source_mesh := child as MeshInstance3D
			var is_showcase_platform := source_mesh.position.y < -0.1 and source_mesh.name.begins_with("Plane_00")
			if absf(source_mesh.position.x - center_x) <= radius and not is_showcase_platform:
				var separated_mesh := source_mesh.duplicate() as MeshInstance3D
				visual.add_child(separated_mesh)
				separated_mesh.transform = source_mesh.transform
				separated_mesh.position.x -= center_x
				copy_and_repair_materials(source_mesh, separated_mesh)
		source.free()
	else:
		var fallback := MeshInstance3D.new()
		var fallback_box := BoxMesh.new()
		fallback_box.size = Vector3(0.72, 1.05, 0.72)
		fallback.mesh = fallback_box
		visual.add_child(fallback)

	drink_base_ys[choice_index] = normalize_drink_model(holder, visual)


func copy_and_repair_materials(source_mesh: MeshInstance3D, separated_mesh: MeshInstance3D) -> void:
	# Explicit surface overrides keep embedded/extracted texture references when
	# meshes are separated from the large source scene.
	for surface_index in source_mesh.mesh.get_surface_count():
		var source_material := source_mesh.get_active_material(surface_index)
		if not source_material:
			continue
		var material := source_material.duplicate() as Material
		if material is StandardMaterial3D:
			repair_imported_material(material as StandardMaterial3D)
		separated_mesh.set_surface_override_material(surface_index, material)


func repair_imported_material(material: StandardMaterial3D) -> void:
	var material_name := material.resource_name.to_lower()
	# Blender glass node graphs do not fully survive GLB compatibility import.
	# Retain any maps, but restore readable transparent glass properties.
	if "glass" in material_name:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		material.albedo_color.a = 0.34
		material.roughness = minf(material.roughness, 0.2)
		material.metallic = 0.08
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# These procedural Blender materials have no exported albedo image. Named
	# fallback colors stop toppings from becoming featureless white geometry.
	elif "mojito toppings" in material_name:
		material.albedo_color = Color("5f9f52")
	elif "martini toppings" in material_name:
		material.albedo_color = Color("93a84f")
	elif "pina colada" in material_name:
		material.albedo_color = Color("f0d08a")


func normalize_drink_model(_holder: Node3D, visual: Node3D) -> float:
	# Measure only the separated meshes in visual-local space. This must not
	# depend on the animated holder's previous scale or global transform.
	visual.scale = Vector3.ONE
	visual.position = Vector3.ZERO
	var bounds := get_local_model_bounds(visual)
	# Fit every model inside the same glass-sized envelope. Separate width,
	# height, and depth limits prevent unusually tall or broad source models.
	if bounds.size.length() > 0.001:
		var fit_scale: float = minf(
			0.88 / maxf(bounds.size.x, 0.001),
			minf(1.05 / maxf(bounds.size.y, 0.001), 0.88 / maxf(bounds.size.z, 0.001))
		)
		visual.scale = Vector3.ONE * fit_scale
		visual.position = Vector3(
			-bounds.get_center().x * fit_scale,
			-bounds.position.y * fit_scale,
			-bounds.get_center().z * fit_scale
		)
	return 0.38


func get_local_model_bounds(root: Node3D) -> AABB:
	var combined := AABB()
	var found_mesh := false
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if not mesh_instance.mesh or not mesh_instance.visible:
			continue
		var local_bounds := mesh_instance.transform * mesh_instance.mesh.get_aabb()
		if found_mesh:
			combined = combined.merge(local_bounds)
		else:
			combined = local_bounds
			found_mesh = true
	return combined


func get_model_bounds(root: Node3D) -> AABB:
	var combined := AABB()
	var found_mesh := false
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if not mesh_instance.mesh or not mesh_instance.is_visible_in_tree():
			continue
		var world_bounds := mesh_instance.global_transform * mesh_instance.mesh.get_aabb()
		if found_mesh:
			combined = combined.merge(world_bounds)
		else:
			combined = world_bounds
			found_mesh = true
	return combined


func color_drink_coaster(index: int, color: Color) -> void:
	coaster_materials[index].albedo_color = color


func build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var title := Label.new()
	title.text = "LAST CALL"
	title.position = Vector2(34, 25)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffe4b8"))
	canvas.add_child(title)

	var pause_button := Button.new()
	pause_button.text = "MENU  [ESC]"
	pause_button.position = Vector2(34, 98)
	pause_button.custom_minimum_size = Vector2(140, 38)
	pause_button.pressed.connect(toggle_pause_menu)
	canvas.add_child(pause_button)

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

	for index in 3:
		var choice_button := Button.new()
		choice_button.text = "DRINK %d  [%d]" % [index + 1, index + 1]
		choice_button.custom_minimum_size = Vector2(155, 58)
		choice_button.add_theme_font_size_override("font_size", 18)
		choice_button.pressed.connect(choose_drink.bind(index))
		buttons.add_child(choice_button)
		choice_buttons.append(choice_button)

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

	build_menu(canvas)


func build_menu(canvas: CanvasLayer) -> void:
	menu_overlay = ColorRect.new()
	menu_overlay.color = Color(0.035, 0.025, 0.045, 0.92)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(menu_overlay)

	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.position = Vector2(-245, -255)
	menu_panel.size = Vector2(490, 510)
	menu_overlay.add_child(menu_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	menu_panel.add_child(margin)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 16)
	margin.add_child(stack)

	menu_title = Label.new()
	menu_title.text = "LAST CALL"
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 42)
	menu_title.add_theme_color_override("font_color", Color("ffe4b8"))
	stack.add_child(menu_title)

	var subtitle := Label.new()
	subtitle.text = "Trust your eyes. Choose your drink."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color("c4b9c9"))
	stack.add_child(subtitle)

	main_menu_buttons = VBoxContainer.new()
	main_menu_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	main_menu_buttons.add_theme_constant_override("separation", 12)
	stack.add_child(main_menu_buttons)

	primary_menu_button = make_menu_button("START GAME")
	primary_menu_button.pressed.connect(primary_menu_action)
	main_menu_buttons.add_child(primary_menu_button)

	var audio_button := make_menu_button("AUDIO SETTINGS")
	audio_button.pressed.connect(show_audio_settings)
	main_menu_buttons.add_child(audio_button)

	var quit_button := make_menu_button("QUIT")
	quit_button.pressed.connect(func(): get_tree().quit())
	main_menu_buttons.add_child(quit_button)

	audio_settings = VBoxContainer.new()
	audio_settings.visible = false
	audio_settings.alignment = BoxContainer.ALIGNMENT_CENTER
	audio_settings.add_theme_constant_override("separation", 14)
	stack.add_child(audio_settings)

	var audio_title := Label.new()
	audio_title.text = "MASTER VOLUME"
	audio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_title.add_theme_font_size_override("font_size", 20)
	audio_settings.add_child(audio_title)

	var volume_row := HBoxContainer.new()
	volume_row.alignment = BoxContainer.ALIGNMENT_CENTER
	volume_row.add_theme_constant_override("separation", 12)
	audio_settings.add_child(volume_row)

	volume_slider = HSlider.new()
	volume_slider.min_value = 0
	volume_slider.max_value = 100
	volume_slider.step = 1
	volume_slider.value = get_master_volume_percent()
	volume_slider.custom_minimum_size = Vector2(270, 35)
	volume_slider.value_changed.connect(set_master_volume)
	volume_row.add_child(volume_slider)

	volume_value_label = Label.new()
	volume_value_label.text = "%d%%" % roundi(volume_slider.value)
	volume_value_label.custom_minimum_size = Vector2(55, 30)
	volume_value_label.add_theme_font_size_override("font_size", 17)
	volume_row.add_child(volume_value_label)

	mute_check = CheckButton.new()
	mute_check.text = "MUTE ALL AUDIO"
	mute_check.button_pressed = AudioServer.is_bus_mute(0)
	mute_check.add_theme_font_size_override("font_size", 17)
	mute_check.toggled.connect(set_master_muted)
	audio_settings.add_child(mute_check)

	var back_button := make_menu_button("BACK")
	back_button.pressed.connect(hide_audio_settings)
	audio_settings.add_child(back_button)

	var hint := Label.new()
	hint.text = "1 / 2 / 3: choose drink     Esc: menu"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("918796"))
	stack.add_child(hint)


func make_menu_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(310, 52)
	button.add_theme_font_size_override("font_size", 19)
	return button


func show_title_menu() -> void:
	menu_open = true
	menu_overlay.visible = true
	menu_title.text = "LAST CALL"
	primary_menu_button.text = "START GAME" if not game_started else "RESUME"
	main_menu_buttons.visible = true
	audio_settings.visible = false
	set_choices_enabled(false)


func toggle_pause_menu() -> void:
	if game_over or not game_started:
		return
	if menu_open:
		close_menu()
	else:
		choices_before_menu = choosing
		set_choices_enabled(false)
		menu_open = true
		menu_overlay.visible = true
		menu_title.text = "PAUSED"
		primary_menu_button.text = "RESUME"
		main_menu_buttons.visible = true
		audio_settings.visible = false


func primary_menu_action() -> void:
	if not game_started:
		start_new_game()
	else:
		close_menu()


func close_menu() -> void:
	menu_open = false
	menu_overlay.visible = false
	if game_started and not game_over:
		set_choices_enabled(choices_before_menu)


func start_new_game() -> void:
	game_started = true
	game_over = false
	spikedness = 0
	turn_number = 0
	spikedness_bar.value = 0
	game_over_panel.visible = false
	blackout.color = Color(0, 0, 0, 0)
	choices_before_menu = false
	close_menu()
	serve_next_drink()


func show_audio_settings() -> void:
	main_menu_buttons.visible = false
	audio_settings.visible = true
	menu_title.text = "AUDIO"


func hide_audio_settings() -> void:
	audio_settings.visible = false
	main_menu_buttons.visible = true
	menu_title.text = "PAUSED" if game_started else "LAST CALL"


func set_master_volume(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value / 100.0))
	if volume_value_label:
		volume_value_label.text = "%d%%" % roundi(value)
	save_audio_settings()


func set_master_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)
	save_audio_settings()


func get_master_volume_percent() -> float:
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0, 0.0, 100.0)


func load_audio_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		var volume: float = config.get_value("audio", "master_volume", 80.0)
		var muted: bool = config.get_value("audio", "muted", false)
		AudioServer.set_bus_volume_db(0, linear_to_db(clampf(volume, 0.0, 100.0) / 100.0))
		AudioServer.set_bus_mute(0, muted)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(0.8))


func save_audio_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", get_master_volume_percent())
	config.set_value("audio", "muted", AudioServer.is_bus_mute(0))
	config.save("user://settings.cfg")


func serve_next_drink() -> void:
	turn_number += 1
	turn_label.text = "ROUND %02d" % turn_number
	drink_spiked.clear()
	var round_variants := draw_three_drink_variants()
	var tween := create_tween().set_parallel(true)
	for index in 3:
		# The previous animation may leave holders at zero or quarter scale.
		# Normalize the incoming model only after restoring a clean transform.
		drink_meshes[index].scale = Vector3.ONE
		drink_meshes[index].rotation_degrees = Vector3.ZERO
		drink_meshes[index].position = Vector3(DRINK_X_POSITIONS[index], 0.38, 0.0)
		set_drink_variant(index, round_variants[index])
		var is_spiked := randf() < 0.58
		drink_spiked.append(is_spiked)
		color_drink_coaster(index, SPIKED_COLORS.pick_random() if is_spiked else SAFE_COLOR)
		var drink := drink_meshes[index]
		drink.visible = true
		drink.scale = Vector3.ZERO
		drink.position = Vector3(DRINK_X_POSITIONS[index], drink_base_ys[index], 0.0)
		drink.rotation_degrees = Vector3(0.0, randf_range(-10.0, 10.0), 0.0)
		tween.tween_property(drink, "scale", Vector3.ONE, 0.28 + index * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(drink, "position:y", drink_base_ys[index], 0.25 + index * 0.06).from(drink_base_ys[index] + 0.32)
	status_label.text = "Gray coaster is safe. Any other coaster color is spiked."
	prompt_label.text = "Three drinks have arrived. Choose one."
	set_choices_enabled(false)
	await tween.finished
	if not game_over:
		if menu_open:
			choices_before_menu = true
		else:
			set_choices_enabled(true)


func draw_three_drink_variants() -> Array[int]:
	if drink_variant_deck.size() < 3:
		drink_variant_deck.clear()
		for variant_index in DRINK_VARIANTS.size():
			drink_variant_deck.append(variant_index)
		drink_variant_deck.shuffle()
	var result: Array[int] = []
	for index in 3:
		result.append(drink_variant_deck.pop_back())
	return result


func choose_drink(index: int) -> void:
	if not choosing or game_over:
		return
	set_choices_enabled(false)
	if drink_spiked[index]:
		spikedness = mini(MAX_SPIKEDNESS, spikedness + SPIKED_PER_DRINK)
		status_label.text = "Drink %d was spiked! +%d spikedness" % [index + 1, SPIKED_PER_DRINK]
		status_label.add_theme_color_override("font_color", Color("ff7185"))
	else:
		status_label.text = "Drink %d was clean. Good choice." % (index + 1)
		status_label.add_theme_color_override("font_color", Color("a8e6b0"))
	animate_meter()
	await resolve_drink_choice(index)
	if spikedness >= MAX_SPIKEDNESS:
		trigger_game_over()
	else:
		await get_tree().create_timer(0.65).timeout
		serve_next_drink()

func resolve_drink_choice(selected_index: int) -> void:
	for index in 3:
		var drink := drink_meshes[index]
		if index == selected_index:
			animate_drinking(drink)
		else:
			animate_throw_away(drink, index, selected_index)
	await get_tree().create_timer(0.82).timeout
	for drink in drink_meshes:
		drink.visible = false


func animate_drinking(drink: Node3D) -> void:
	var tween := create_tween().set_parallel(true)
	# The holder origin is at the glass base. Positive X rotation swings the
	# top/rim toward the camera while leaving the bottom behind it.
	tween.tween_property(drink, "position", Vector3(0.0, 1.2, 2.45), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(drink, "rotation_degrees", Vector3(22.0, 0.0, -3.0), 0.34).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(drink, "scale", Vector3.ONE * 0.9, 0.34)
	tween.chain().tween_property(drink, "position", Vector3(0.0, 1.55, 3.42), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(drink, "rotation_degrees", Vector3(78.0, 0.0, -7.0), 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(drink, "scale", Vector3.ONE * 0.78, 0.34)
	tween.chain().tween_property(drink, "position", Vector3(0.0, 2.0, 4.15), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(drink, "scale", Vector3.ONE * 0.48, 0.14)


func animate_throw_away(drink: Node3D, index: int, selected_index: int) -> void:
	var side := -1.0 if index < selected_index else 1.0
	# If both rejected drinks are on one side, fan the outer glass farther away.
	var distance_multiplier := 1.25 if abs(index - selected_index) > 1 else 1.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(drink, "position", Vector3(drink.position.x + side * 1.4, 1.65, -0.15), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(drink, "rotation_degrees", Vector3(25.0, side * 35.0, -side * 105.0), 0.28)
	tween.chain().tween_property(drink, "position", Vector3(side * 5.2 * distance_multiplier, -0.8, -1.0), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(drink, "rotation_degrees", Vector3(130.0, side * 210.0, -side * 310.0), 0.48)
	tween.parallel().tween_property(drink, "scale", Vector3.ONE * 0.65, 0.48)


func animate_meter() -> void:
	create_tween().tween_property(spikedness_bar, "value", spikedness, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func set_choices_enabled(enabled: bool) -> void:
	choosing = enabled
	for button in choice_buttons:
		button.disabled = not enabled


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
	game_started = true
	game_over = false
	spikedness = 0
	turn_number = 0
	spikedness_bar.value = 0
	game_over_panel.visible = false
	blackout.color = Color(0, 0, 0, 0)
	for index in 3:
		drink_meshes[index].position = Vector3(DRINK_X_POSITIONS[index], drink_base_ys[index], 0.0)
		drink_meshes[index].rotation_degrees = Vector3.ZERO
		drink_meshes[index].scale = Vector3.ONE
	serve_next_drink()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_ESCAPE:
		if audio_settings and audio_settings.visible:
			hide_audio_settings()
		else:
			toggle_pause_menu()
	elif game_over and event.keycode == KEY_SPACE:
		restart_game()
	elif not menu_open and event.keycode == KEY_1:
		choose_drink(0)
	elif not menu_open and event.keycode == KEY_2:
		choose_drink(1)
	elif not menu_open and event.keycode == KEY_3:
		choose_drink(2)
