extends Node

const MAX_SPIKEDNESS := 100
const SPIKED_PER_DRINK := 25
const MAX_DRUNKENNESS := 100
const REFUSE_LOCK_LEVEL := 50
const ROUND_TIME := 10.0
const MAX_CHOICES := 5
const DRUNKENNESS_BOTTLE_WIDTH := 280.0
const SAFE_COLOR := Color("8b9299")
const SPIKED_COLORS := [
	Color("d94b4b"),
	Color("9b5de5"),
	Color("f08a24"),
	Color("35a7c7"),
	Color("df4f9b")
]

const DRINK_VARIANTS := [
	{"center": 10.6705, "radius": 1.15, "height": 0.86},
	{"center": 13.01116, "radius": 1.15, "height": 0.86},
	{"center": 15.44654, "radius": 1.15, "height": 0.86},
	{"center": 23.462, "radius": 1.35, "height": 0.82},
	{"center": 26.359, "radius": 1.35, "height": 0.82},
	{"center": 29.397, "radius": 1.35, "height": 0.82},
	{"center": 35.644, "radius": 1.40, "height": 1.18},
	{"center": 38.606, "radius": 1.40, "height": 1.18},
	{"center": 41.603, "radius": 1.40, "height": 1.18},
	{"center": 48.074, "radius": 1.40, "height": 0.95},
	{"center": 51.458, "radius": 1.40, "height": 0.95},
	{"center": 54.731, "radius": 1.40, "height": 0.95},
	{"center": 62.609, "radius": 1.18, "height": 1.08},
	{"center": 65.075, "radius": 1.18, "height": 1.08},
	{"center": 72.794, "radius": 1.18, "height": 1.00},
	{"center": 75.396, "radius": 1.15, "height": 1.00},
	{"center": 77.843, "radius": 1.15, "height": 1.00},
	{"center": 85.182, "radius": 1.22, "height": 0.78},
	{"center": 87.847, "radius": 1.22, "height": 0.78},
	{"center": 90.488, "radius": 1.22, "height": 0.78},
	{"center": 98.413, "radius": 1.15, "height": 1.16},
	{"center": 100.871, "radius": 1.15, "height": 1.16},
	{"center": 103.302, "radius": 1.15, "height": 1.16}
]
const DRINK_X_POSITIONS := [-3.0, -1.5, 0.0, 1.5, 3.0]

var drink_asset: PackedScene
var drink_meshes: Array[Node3D] = []
var drink_visuals: Array[Node3D] = []
var drink_base_ys: Array[float] = []
var drink_spiked: Array[bool] = []
var drink_variant_deck: Array[int] = []
var drink_coasters: Array[MeshInstance3D] = []
var coaster_materials: Array[StandardMaterial3D] = []
var spikedness_bar: ProgressBar
var drunkenness_bar: ProgressBar
var drunkenness_value_label: Label
var drunkenness_fill_clip: Control
var timer_bar: ProgressBar
var score_label: Label
var powerup_label: Label
var status_label: Label
var turn_label: Label
var prompt_label: Label
var choice_buttons: Array[Button] = []
var refuse_button: Button
var drunk_blur_overlay: ColorRect
var drunk_blur_material: ShaderMaterial
var blackout: ColorRect
var game_over_panel: PanelContainer
var game_over_text: Label
var menu_overlay: ColorRect
var menu_panel: PanelContainer
var menu_title: Label
var tutorial_overlay: ColorRect
var primary_menu_button: Button
var main_menu_buttons: VBoxContainer
var audio_settings: VBoxContainer
var volume_slider: HSlider
var volume_value_label: Label
var mute_check: CheckButton
var sfx_players: Array[AudioStreamPlayer] = []
var voice_player: AudioStreamPlayer
var voice_queue: Array[AudioStream] = []
var restart_locked := false

var bottle_click_sounds: Array[AudioStream] = []
var refuse_sounds: Array[AudioStream] = []
var bottle_hover_sounds: Array[AudioStream] = []
var bottle_drink_sounds: Array[AudioStream] = []
var menu_click_sounds: Array[AudioStream] = []
var menu_back_sounds: Array[AudioStream] = []
var drink_good_sounds: Array[AudioStream] = []
var drink_bad_sounds: Array[AudioStream] = []
var game_start_sounds: Array[AudioStream] = []
var npc_dialogue_sounds: Array[AudioStream] = []
var game_over_sound: AudioStream
var quit_sound: AudioStream

var menu_music_player: AudioStreamPlayer
var gameplay_music_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer

var spikedness := 0
var drunkenness := 0
var score := 0
var sober_sip_charges := 0
var drunk_rounds_remaining := 0
var active_drink_count := 3
var is_shot_round := false
var round_timer: Timer
var turn_number := 0
var choosing := false
var game_over := false
var game_started := false
var menu_open := true
var choices_before_menu := false

var gameplay_tracks: Array[AudioStream] = [
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_01.ogg"),
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_02.ogg"),
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_03.ogg"),
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_04.ogg"),
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_05.ogg"),
	preload("res://Assets/sound/amb and music (ogg files)/mx_gameplay_06.ogg")
]

var shuffled_tracks: Array[AudioStream] = []
var track_index := 0
var fade_time := 1.5
var playlist_active := false

func _ready() -> void:
	randomize()
	load_audio_settings()
	build_audio()
	build_world()
	build_ui()
	show_title_menu()

func fade_in(player: AudioStreamPlayer):
	var t := 0.0
	player.volume_db = -30
	while t < fade_time:
		t += get_process_delta_time()
		player.volume_db = lerp(-30, 0, t / fade_time)
		await get_tree().process_frame

func fade_out(player: AudioStreamPlayer):
	var t := 0.0
	while t < fade_time:
		t += get_process_delta_time()
		player.volume_db = lerp(0, -30, t / fade_time)
		await get_tree().process_frame
		
	player.stop()

func build_audio() -> void:
	menu_music_player = $Audio/music/MenuMusicPlayer
	gameplay_music_player = $Audio/music/GameplayMusicPlayer
	amb_player = $Audio/amb/ambPlayer
	
	bottle_click_sounds = load_numbered_sounds("res://Assets/sound/ui/sx_ui_gameplay/sx_ui_bottleClick/sx_ui_bottleClick_%02d.wav", 7)
	bottle_hover_sounds = load_numbered_sounds("res://Assets/sound/ui/sx_ui_gameplay/sx_ui_bottleHover/sx_ui_bottleHover_%02d.wav", 9)
	menu_click_sounds = load_numbered_sounds("res://Assets/sound/ui/sx_ui_menu/sx_ui_menu_click/sx_ui_menu_click_%02d.wav", 6)
	menu_back_sounds = load_numbered_sounds("res://Assets/sound/ui/sx_ui_menu/sx_ui_menu_clickBack/sx_ui_menu_clickBack_%02d.wav", 5)
	drink_good_sounds = load_numbered_sounds("res://Assets/sound/sx_reactions/sx_reactions_drinkGood/sx_reactions_drinkGood_%02d.wav", 6)
	drink_bad_sounds = load_numbered_sounds("res://Assets/sound/sx_reactions/sx_reactions_drinkBad/sx_reactions_drinkBad_%02d.wav", 6)
	game_start_sounds = load_numbered_sounds("res://Assets/sound/sx_npc/sx_npc_gameStart/sx_npc_gameStart_%02d.wav", 2)
	bottle_drink_sounds = load_numbered_sounds("res://Assets/sound/sx_drinking/sx_drinking_%02d.wav",5)
	refuse_sounds = load_numbered_sounds("res://Assets/sound/ui/sx_ui_gameplay/sx_ui_bottleRefuse/sx_ui_bottleRefuse_%02d.wav",6)
	game_over_sound = load("res://Assets/sound/sx_gameOver/sx_gameOver_01.wav") as AudioStream
	quit_sound = load("res://Assets/sound/ui/sx_ui_menu/sx_ui_menu_quitGame/sx_ui_menu_quitGame_01.wav") as AudioStream
	for index in 10:
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer%d" % index
		add_child(player)
		sfx_players.append(player)
	voice_player = AudioStreamPlayer.new()
	voice_player.name = "VoicePlayer"
	voice_player.finished.connect(play_next_voice)
	add_child(voice_player)


func load_numbered_sounds(path_pattern: String, count: int) -> Array[AudioStream]:
	var sounds: Array[AudioStream] = []
	for number in range(1, count + 1):
		sounds.append(load(path_pattern % number) as AudioStream)
	return sounds


func play_sfx(stream: AudioStream) -> void:
	if not stream:
		return
	var player := sfx_players[0]
	for candidate in sfx_players:
		if not candidate.playing:
			player = candidate
			break
	player.stream = stream
	player.play()


func play_random_sfx(sounds: Array[AudioStream]) -> void:
	if not sounds.is_empty():
		play_sfx(sounds.pick_random())

func play_refuse_sfx() -> void:
	play_random_sfx(refuse_sounds)



func play_random_voice(sounds: Array[AudioStream]) -> void:
	if sounds.is_empty():
		return
	voice_queue.append(sounds.pick_random())
	if not voice_player.playing:
		play_next_voice()


func play_next_voice() -> void:
	if voice_queue.is_empty():
		return
	voice_player.stream = voice_queue.pop_front()
	voice_player.play()


func play_priority_voice(stream: AudioStream) -> void:
	voice_queue.clear()
	voice_player.stop()
	if stream:
		voice_player.stream = stream
		voice_player.play()


func clear_voice_queue() -> void:
	voice_queue.clear()
	voice_player.stop()

func _process(_delta: float) -> void:
	if round_timer and not round_timer.is_stopped() and timer_bar:
		timer_bar.value = round_timer.time_left

func _input(event: InputEvent) -> void:
	# ESC — pause menu toggle
	if event.is_action_pressed("ui_cancel"):

			# Prevent ESC during game over or before gameplay starts
			if game_over or not game_started:
				return

			# ESC sound logic
			if menu_open:
				play_random_sfx(menu_back_sounds)
			else:
				play_random_sfx(menu_click_sounds)

				toggle_pause_menu()
				get_viewport().set_input_as_handled()
				return

# REFUSE — R key
	if event.is_action_pressed("ui_refuse"):
		if choosing and not game_over and not menu_open:
			play_refuse_sfx()
			choose_refuse()
			get_viewport().set_input_as_handled()


func enter_menu():
	playlist_active = false
	
	fade_out(gameplay_music_player)
	fade_out(amb_player)
	
	menu_music_player.play()
	fade_in(menu_music_player)

func enter_gameplay():
	playlist_active = false
	gameplay_music_player.stop()
	gameplay_music_player.volume_db = -30
	fade_out(menu_music_player)
	
	amb_player.play()
	fade_in(amb_player)
	
	shuffled_tracks = gameplay_tracks.duplicate()
	shuffled_tracks.shuffle()
	track_index = 0
	playlist_active = true
	
	play_next_gameplay_track()

func play_next_gameplay_track():
	if not playlist_active:
		return
		
	var stream = shuffled_tracks[track_index]
	gameplay_music_player.stream = stream
	gameplay_music_player.play()
	fade_in(gameplay_music_player)
	
	await gameplay_music_player.finished
	await fade_out(gameplay_music_player)
	
	track_index = (track_index + 1) % shuffled_tracks.size()
	play_next_gameplay_track()
	
func enter_gameover():
	game_over = true
	restart_locked = true
	
	playlist_active = false
	fade_out(gameplay_music_player)
	fade_out(amb_player)
	
	await get_tree().create_timer(2.0).timeout
	restart_locked = false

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
	for index in MAX_CHOICES:
		create_drink_coaster(index)
		create_drink_choice(index)

	round_timer = Timer.new()
	round_timer.one_shot = true
	round_timer.timeout.connect(on_round_timeout)
	add_child(round_timer)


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

	drink_base_ys[choice_index] = normalize_drink_model(holder, visual, float(DRINK_VARIANTS[variant_index]["height"]))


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
	# The source calls its ice shader "Advanced Glass With Imperfections".
	# Treating it as drinking-glass material made the cubes nearly invisible and
	# gave them the wrong metallic tint.
	if "advanced glass with imperfections" in material_name:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		material.albedo_color = Color(0.78, 0.9, 1.0, 0.72)
		material.roughness = 0.14
		material.metallic = 0.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Blender glass node graphs do not fully survive GLB compatibility import.
	# Retain their maps, but restore readable transparent vessel properties.
	elif "glass" in material_name:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		material.albedo_color.a = 0.26
		material.roughness = minf(material.roughness, 0.12)
		material.metallic = 0.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The coloured "Old fashioned" meshes are the liquids, not opaque glass.
	# Preserve each authored drink colour while restoring a liquid surface.
	elif "old fashioend" in material_name:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		material.albedo_color.a = 0.82
		material.roughness = 0.18
		material.metallic = 0.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# These procedural Blender materials have no exported albedo image. Named
	# fallback colors stop toppings from becoming featureless white geometry.
	elif "mojito toppings" in material_name:
		material.albedo_color = Color("5f9f52")
	elif "martini toppings" in material_name:
		material.albedo_color = Color("93a84f")
	elif "pina colada" in material_name:
		material.albedo_color = Color("f0d08a")


func normalize_drink_model(_holder: Node3D, visual: Node3D, target_height: float) -> float:
	# Measure only the separated meshes in visual-local space. This must not
	# depend on the animated holder's previous scale or global transform.
	visual.scale = Vector3.ONE
	visual.position = Vector3.ZERO
	var bounds := get_local_model_bounds(visual)
	# Preserve the authored size family (shot, tumbler, highball, etc.) instead
	# of forcing every drink to the same height. Width/depth limits still stop
	# broad garnishes from colliding with neighbouring choices.
	if bounds.size.length() > 0.001:
		var fit_scale: float = minf(
			0.88 / maxf(bounds.size.x, 0.001),
			minf(target_height / maxf(bounds.size.y, 0.001), 0.88 / maxf(bounds.size.z, 0.001))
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
	pause_button.pressed.connect(func(): play_random_sfx(menu_click_sounds))
	pause_button.pressed.connect(toggle_pause_menu)
	canvas.add_child(pause_button)

	turn_label = Label.new()
	turn_label.position = Vector2(37, 65)
	turn_label.add_theme_font_size_override("font_size", 18)
	turn_label.add_theme_color_override("font_color", Color("c4b9c9"))
	canvas.add_child(turn_label)

	score_label = Label.new()
	score_label.position = Vector2(37, 145)
	score_label.text = "SCORE  0"
	score_label.add_theme_font_size_override("font_size", 22)
	score_label.add_theme_color_override("font_color", Color("ffe4b8"))
	canvas.add_child(score_label)

	powerup_label = Label.new()
	powerup_label.position = Vector2(37, 176)
	powerup_label.text = "SOBER SIP  x0"
	powerup_label.add_theme_font_size_override("font_size", 16)
	powerup_label.add_theme_color_override("font_color", Color("9fe7d1"))
	canvas.add_child(powerup_label)

	var meter_panel := PanelContainer.new()
	meter_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	meter_panel.position = Vector2(-350, 26)
	meter_panel.size = Vector2(320, 82)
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

	# Keep the numeric range separate from the artwork so the source image's
	# large transparent canvas can never affect HUD layout.
	drunkenness_bar = ProgressBar.new()
	drunkenness_bar.max_value = MAX_DRUNKENNESS
	drunkenness_bar.value = 0
	drunkenness_bar.visible = false
	canvas.add_child(drunkenness_bar)
	build_drunkenness_bottle(canvas)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-390, -204)
	bottom.size = Vector2(780, 175)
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

	for index in MAX_CHOICES:
		var choice_button := Button.new()
		choice_button.text = "DRINK %d  [%d]" % [index + 1, index + 1]
		choice_button.custom_minimum_size = Vector2(118, 52)
		choice_button.add_theme_font_size_override("font_size", 15)
		choice_button.mouse_entered.connect(func(): play_random_sfx(bottle_hover_sounds))
		choice_button.pressed.connect(choose_drink.bind(index))
		buttons.add_child(choice_button)
		choice_buttons.append(choice_button)

	refuse_button = Button.new()
	refuse_button.text = "REFUSE [R]"
	refuse_button.custom_minimum_size = Vector2(135, 52)
	refuse_button.add_theme_font_size_override("font_size", 15)
	refuse_button.mouse_entered.connect(func(): play_random_sfx(bottle_hover_sounds))
	refuse_button.pressed.connect(func():
		play_refuse_sfx()
		choose_refuse())
	buttons.add_child(refuse_button)

	timer_bar = ProgressBar.new()
	timer_bar.max_value = ROUND_TIME
	timer_bar.value = ROUND_TIME
	timer_bar.custom_minimum_size = Vector2(650, 16)
	timer_bar.show_percentage = false
	bottom.add_child(timer_bar)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color("d2cbd5"))
	bottom.add_child(status_label)

	build_drunk_blur(canvas)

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

	game_over_text = Label.new()
	game_over_text.text = "The spikedness meter reached its limit."
	game_over_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_text.add_theme_font_size_override("font_size", 17)
	game_over_stack.add_child(game_over_text)

	var restart := Button.new()
	restart.text = "TRY AGAIN  [SPACE]"
	restart.custom_minimum_size = Vector2(260, 55)
	restart.add_theme_font_size_override("font_size", 19)
	restart.pressed.connect(func(): play_random_sfx(menu_click_sounds))
	restart.pressed.connect(restart_game)
	game_over_stack.add_child(restart)

	build_menu(canvas)
	build_tutorial(canvas)


func build_drunk_blur(canvas: CanvasLayer) -> void:
	drunk_blur_overlay = ColorRect.new()
	drunk_blur_overlay.name = "DrunkennessBlur"
	drunk_blur_overlay.color = Color.WHITE
	drunk_blur_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drunk_blur_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drunk_blur_overlay.visible = false

	var blur_shader := Shader.new()
	blur_shader.code = """
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 sway = vec2(
		sin(SCREEN_UV.y * 18.0 + TIME * 2.1),
		cos(SCREEN_UV.x * 15.0 + TIME * 1.7)
	) * SCREEN_PIXEL_SIZE * intensity * 14.0;
	vec2 uv = clamp(SCREEN_UV + sway, vec2(0.001), vec2(0.999));
	vec4 sharp = texture(screen_texture, uv);
	vec4 blurred = textureLod(screen_texture, uv, intensity * 4.5);
	vec2 split = vec2(SCREEN_PIXEL_SIZE.x * intensity * 12.0, 0.0);
	blurred.r = textureLod(screen_texture, clamp(uv + split, vec2(0.001), vec2(0.999)), intensity * 4.0).r;
	blurred.b = textureLod(screen_texture, clamp(uv - split, vec2(0.001), vec2(0.999)), intensity * 4.0).b;
	COLOR = mix(sharp, blurred, intensity * 0.96);
}
"""
	drunk_blur_material = ShaderMaterial.new()
	drunk_blur_material.shader = blur_shader
	drunk_blur_material.set_shader_parameter("intensity", 0.0)
	drunk_blur_overlay.material = drunk_blur_material
	canvas.add_child(drunk_blur_overlay)


func make_ui_atlas(path: String, region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(path) as Texture2D
	atlas.region = region
	return atlas


func build_drunkenness_bottle(canvas: CanvasLayer) -> void:
	var bottle_hud := Control.new()
	bottle_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bottle_hud.position = Vector2(-350, 122)
	bottle_hud.size = Vector2(320, 94)
	bottle_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(bottle_hud)

	var background := Panel.new()
	background.position = Vector2.ZERO
	background.size = bottle_hud.size
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottle_hud.add_child(background)

	drunkenness_value_label = Label.new()
	drunkenness_value_label.position = Vector2(14, 7)
	drunkenness_value_label.size = Vector2(292, 22)
	drunkenness_value_label.text = "DRUNKENNESS  0%  •  SOBER"
	drunkenness_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drunkenness_value_label.add_theme_font_size_override("font_size", 16)
	drunkenness_value_label.add_theme_color_override("font_color", Color("f4eceb"))
	bottle_hud.add_child(drunkenness_value_label)

	var bottle_rect := Rect2(20, 34, DRUNKENNESS_BOTTLE_WIDTH, 54)
	var bottle_base := make_bottle_layer(make_ui_atlas("res://Assets/ui/ui bottle.png", Rect2(150, 610, 2000, 500)), bottle_rect)
	bottle_hud.add_child(bottle_base)

	drunkenness_fill_clip = Control.new()
	drunkenness_fill_clip.position = bottle_rect.position
	drunkenness_fill_clip.size = Vector2(0, bottle_rect.size.y)
	drunkenness_fill_clip.clip_contents = true
	drunkenness_fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottle_hud.add_child(drunkenness_fill_clip)
	var wine_fill := make_bottle_layer(make_ui_atlas("res://Assets/ui/ui wine.png", Rect2(210, 650, 1160, 470)), Rect2(Vector2.ZERO, bottle_rect.size))
	drunkenness_fill_clip.add_child(wine_fill)

	var bottle_glow := make_bottle_layer(make_ui_atlas("res://Assets/ui/ui glow.png", Rect2(150, 610, 2000, 500)), bottle_rect)
	bottle_glow.modulate.a = 0.72
	bottle_hud.add_child(bottle_glow)


func make_bottle_layer(texture: Texture2D, rect: Rect2) -> TextureRect:
	var layer := TextureRect.new()
	# Expand mode must be configured before assigning the atlas. Otherwise Godot
	# clamps this control to the atlas region's 2000x500 minimum for one frame
	# and that oversized minimum survives the later size assignment.
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.texture = texture
	layer.custom_minimum_size = Vector2.ZERO
	layer.position = rect.position
	layer.size = rect.size
	return layer


func build_tutorial(canvas: CanvasLayer) -> void:
	tutorial_overlay = ColorRect.new()
	tutorial_overlay.color = Color(0.02, 0.012, 0.025, 0.94)
	tutorial_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.visible = false
	canvas.add_child(tutorial_overlay)

	var tutorial_stack := VBoxContainer.new()
	tutorial_stack.set_anchors_preset(Control.PRESET_CENTER)
	tutorial_stack.position = Vector2(-430, -320)
	tutorial_stack.size = Vector2(860, 640)
	tutorial_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	tutorial_stack.add_theme_constant_override("separation", 12)
	tutorial_overlay.add_child(tutorial_stack)

	var artwork := TextureRect.new()
	artwork.texture = load("res://Assets/ui/Tutorial.png") as Texture2D
	artwork.custom_minimum_size = Vector2(780, 545)
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tutorial_stack.add_child(artwork)

	var details := Label.new()
	details.text = "Gray coasters are safe; coloured coasters are spiked. Drinking raises drunkenness.\nAt 60% the clues become unreliable, and above 50% you can no longer refuse."
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.add_theme_font_size_override("font_size", 16)
	details.add_theme_color_override("font_color", Color("efe2ce"))
	tutorial_stack.add_child(details)

	var continue_button := Button.new()
	continue_button.text = "GOT IT — START  [SPACE]"
	continue_button.custom_minimum_size = Vector2(320, 48)
	continue_button.add_theme_font_size_override("font_size", 18)
	continue_button.pressed.connect(func(): play_random_sfx(menu_click_sounds))
	continue_button.pressed.connect(dismiss_tutorial)
	tutorial_stack.add_child(continue_button)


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
	primary_menu_button.pressed.connect(func(): play_random_sfx(menu_click_sounds))
	primary_menu_button.pressed.connect(primary_menu_action)
	main_menu_buttons.add_child(primary_menu_button)

	var audio_button := make_menu_button("AUDIO SETTINGS")
	audio_button.pressed.connect(func(): play_random_sfx(menu_click_sounds))
	audio_button.pressed.connect(show_audio_settings)
	main_menu_buttons.add_child(audio_button)

	var quit_button := make_menu_button("QUIT")
	quit_button.pressed.connect(quit_game)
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
	back_button.pressed.connect(func(): play_random_sfx(menu_back_sounds))
	back_button.pressed.connect(hide_audio_settings)
	audio_settings.add_child(back_button)

	var hint := Label.new()
	hint.text = "1-5: drink     R: refuse     Esc: menu"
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
	enter_menu()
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
		round_timer.paused = true


func primary_menu_action() -> void:
	if not game_started:
		menu_overlay.visible = false
		tutorial_overlay.visible = true
	else:
		close_menu()


func dismiss_tutorial() -> void:
	if not tutorial_overlay.visible:
		return
	tutorial_overlay.visible = false
	start_new_game()


func quit_game() -> void:
	play_sfx(quit_sound)
	await get_tree().create_timer(1.10).timeout
	get_tree().quit()


func close_menu() -> void:
	menu_open = false
	menu_overlay.visible = false
	if round_timer:
		round_timer.paused = false
	if game_started and not game_over:
		set_choices_enabled(choices_before_menu)


func start_new_game() -> void:
	enter_gameplay()
	game_started = true
	game_over = false
	clear_voice_queue()
	play_random_voice(game_start_sounds)
	spikedness = 0
	drunkenness = 0
	score = 0
	sober_sip_charges = 0
	drunk_rounds_remaining = 0
	turn_number = 0
	spikedness_bar.value = 0
	drunkenness_bar.value = 0
	set_drunk_blur_immediate()
	update_score_ui()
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
	if turn_number > 1:
		play_random_voice(npc_dialogue_sounds)
	is_shot_round = turn_number % 4 == 0
	active_drink_count = 3 if is_shot_round else get_regular_drink_count()
	turn_label.text = "ROUND %02d%s" % [turn_number, "  •  POWER SHOTS" if is_shot_round else ""]
	drink_spiked.clear()
	var round_variants := draw_drink_variants(active_drink_count)
	if drunk_rounds_remaining > 0 and not is_shot_round:
		# While drunk, visual clues are unreliable: every option looks identical.
		for index in active_drink_count:
			round_variants[index] = round_variants[0]
	for index in active_drink_count:
		drink_spiked.append(false)
	if not is_shot_round:
		drink_spiked[randi_range(0, active_drink_count - 1)] = true
		if turn_number >= 7 and active_drink_count > 1 and randf() < 0.35:
			drink_spiked[randi_range(0, active_drink_count - 1)] = true
	var tween := create_tween().set_parallel(true)
	for index in MAX_CHOICES:
		var is_active := index < active_drink_count
		drink_coasters[index].visible = is_active
		choice_buttons[index].visible = is_active
		drink_meshes[index].visible = false
		if not is_active:
			continue
		# The previous animation may leave holders at zero or quarter scale.
		# Normalize the incoming model only after restoring a clean transform.
		drink_meshes[index].scale = Vector3.ONE
		drink_meshes[index].rotation_degrees = Vector3.ZERO
		drink_meshes[index].position = Vector3(DRINK_X_POSITIONS[index], 0.38, 0.0)
		set_drink_variant(index, round_variants[index])
		if is_shot_round:
			color_drink_coaster(index, Color("d5af45"))
		elif drunk_rounds_remaining > 0:
			color_drink_coaster(index, SAFE_COLOR)
		else:
			color_drink_coaster(index, SPIKED_COLORS.pick_random() if drink_spiked[index] else SAFE_COLOR)
		var drink := drink_meshes[index]
		drink.visible = true
		drink.scale = Vector3.ZERO
		drink.position = Vector3(DRINK_X_POSITIONS[index], drink_base_ys[index], 0.0)
		drink.rotation_degrees = Vector3(0.0, randf_range(-10.0, 10.0), 0.0)
		tween.tween_property(drink, "scale", Vector3.ONE, 0.28 + index * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(drink, "position:y", drink_base_ys[index], 0.25 + index * 0.06).from(drink_base_ys[index] + 0.32)
	if is_shot_round:
		status_label.text = "Choose a gold shot to earn a Sober Sip power-up."
		prompt_label.text = "POWER SHOT: choose one. Refusing is disabled."
	elif drunk_rounds_remaining > 0:
		status_label.text = "You're drunk—every drink looks the same and spikes hit harder."
		prompt_label.text = "%d drinks. Choose before time runs out." % active_drink_count
	else:
		status_label.text = "Gray coaster is safe. Any other coaster color is spiked."
		prompt_label.text = "%d drinks have arrived. Choose one or refuse." % active_drink_count
	set_choices_enabled(false)
	await tween.finished
	if not game_over:
		if menu_open:
			choices_before_menu = true
		else:
			set_choices_enabled(true)
		timer_bar.value = ROUND_TIME
		round_timer.start(ROUND_TIME)


func get_regular_drink_count() -> int:
	if turn_number <= 4:
		return 5
	if turn_number <= 8:
		return 3
	return 1


func draw_drink_variants(count: int) -> Array[int]:
	if drink_variant_deck.size() < count:
		drink_variant_deck.clear()
		for variant_index in DRINK_VARIANTS.size():
			drink_variant_deck.append(variant_index)
		drink_variant_deck.shuffle()
	var result: Array[int] = []
	for index in count:
		result.append(drink_variant_deck.pop_back())
	return result


func choose_drink(index: int) -> void:
	if not choosing or game_over or index >= active_drink_count:
		return
	play_random_sfx(bottle_click_sounds)
	play_random_sfx(bottle_drink_sounds)
	round_timer.stop()
	var was_drunk := drunk_rounds_remaining > 0
	set_choices_enabled(false)
	if is_shot_round:
		play_random_voice(drink_good_sounds)
		sober_sip_charges += 1
		drunkenness = mini(MAX_DRUNKENNESS, drunkenness + 8)
		score += 40
		status_label.text = "Power-up gained: Sober Sip! Your next drink removes 25 drunkenness."
		status_label.add_theme_color_override("font_color", Color("9fe7d1"))
		if drunkenness >= 60 and drunk_rounds_remaining == 0:
			drunk_rounds_remaining = 2
	else:
		var points := randi_range(50, 70)
		score += points
		drunkenness = mini(MAX_DRUNKENNESS, drunkenness + 14)
		var powerup_used := false
		if sober_sip_charges > 0:
			sober_sip_charges -= 1
			drunkenness = maxi(0, drunkenness - 25)
			powerup_used = true
		if drink_spiked[index]:
			play_random_voice(drink_bad_sounds)
			var spike_damage := 40 if was_drunk else SPIKED_PER_DRINK
			spikedness = mini(MAX_SPIKEDNESS, spikedness + spike_damage)
			status_label.text = "%sDrink %d was spiked! +%d spike, +%d points." % ["Sober Sip! -25 drunk. " if powerup_used else "", index + 1, spike_damage, points]
			status_label.add_theme_color_override("font_color", Color("ff7185"))
		else:
			play_random_voice(drink_good_sounds)
			status_label.text = "%sClean drink. +%d points." % ["Sober Sip! -25 drunk. " if powerup_used else "", points]
			status_label.add_theme_color_override("font_color", Color("9fe7d1") if powerup_used else Color("a8e6b0"))
		if drunkenness >= 60 and drunk_rounds_remaining == 0:
			drunk_rounds_remaining = 2
	update_score_ui()
	animate_meters()
	await resolve_drink_choice(index)
	finish_round(was_drunk)


func choose_refuse() -> void:
	if not choosing or game_over or is_shot_round or drunkenness > REFUSE_LOCK_LEVEL:
		return
	round_timer.stop()
	var was_drunk := drunk_rounds_remaining > 0
	set_choices_enabled(false)
	drunkenness = maxi(0, drunkenness - 18)
	score = maxi(0, score - 30)
	status_label.text = "You refused the round: -18 drunkenness, -30 points."
	status_label.add_theme_color_override("font_color", Color("e8d9a4"))
	update_score_ui()
	animate_meters()
	await throw_away_all_drinks()
	finish_round(was_drunk)
	spikedness = min(spikedness + SPIKED_PER_DRINK, MAX_SPIKEDNESS)
	spikedness_bar.value = spikedness
	if spikedness >= MAX_SPIKEDNESS:
		enter_gameover()
		return



func finish_round(was_drunk: bool) -> void:
	if was_drunk:
		drunk_rounds_remaining = maxi(0, drunk_rounds_remaining - 1)
	update_score_ui()
	if spikedness >= MAX_SPIKEDNESS:
		trigger_game_over()
	else:
		await get_tree().create_timer(0.55).timeout
		serve_next_drink()


func on_round_timeout() -> void:
	if not choosing or game_over or menu_open:
		return
	status_label.text = "Time's up—you grab a drink!"
	choose_drink(randi_range(0, active_drink_count - 1))

func resolve_drink_choice(selected_index: int) -> void:
	for index in active_drink_count:
		var drink := drink_meshes[index]
		if index == selected_index:
			animate_drinking(drink)
		else:
			animate_throw_away(drink, index, selected_index)
	await get_tree().create_timer(0.82).timeout
	for drink in drink_meshes:
		drink.visible = false


func throw_away_all_drinks() -> void:
	for index in active_drink_count:
		var drink := drink_meshes[index]
		animate_throw_away(drink, index, floori(active_drink_count / 2.0))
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


func animate_meters() -> void:
	create_tween().tween_property(spikedness_bar, "value", spikedness, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(drunkenness_bar, "value", drunkenness, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if drunkenness_fill_clip:
		var fill_width := DRUNKENNESS_BOTTLE_WIDTH * clampf(float(drunkenness) / MAX_DRUNKENNESS, 0.0, 1.0)
		create_tween().tween_property(drunkenness_fill_clip, "size:x", fill_width, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	update_drunk_blur()


func get_drunk_blur_intensity() -> float:
	# Clarity begins degrading at the same point where refusing becomes risky,
	# then ramps quickly enough that spike clues are unreadable when very drunk.
	return clampf((float(drunkenness) - 50.0) / 45.0, 0.0, 1.0)


func update_drunk_blur() -> void:
	if not drunk_blur_material:
		return
	var target := get_drunk_blur_intensity()
	var current: float = drunk_blur_material.get_shader_parameter("intensity")
	if target > 0.001:
		drunk_blur_overlay.visible = true
	var tween := create_tween()
	tween.tween_method(
		func(value: float): drunk_blur_material.set_shader_parameter("intensity", value),
		current,
		target,
		0.45
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if target <= 0.001:
		tween.tween_callback(func(): drunk_blur_overlay.visible = false)


func set_drunk_blur_immediate() -> void:
	if not drunk_blur_material:
		return
	var intensity := get_drunk_blur_intensity()
	drunk_blur_material.set_shader_parameter("intensity", intensity)
	drunk_blur_overlay.visible = intensity > 0.001


func update_score_ui() -> void:
	score_label.text = "SCORE  %d" % score
	var drunk_suffix := "  •  DRUNK %d" % drunk_rounds_remaining if drunk_rounds_remaining > 0 else ""
	powerup_label.text = "SOBER SIP  x%d%s" % [sober_sip_charges, drunk_suffix]
	if drunkenness_value_label:
		var state := "DRUNK" if drunkenness >= 60 else ("TIPSY" if drunkenness > REFUSE_LOCK_LEVEL else "SOBER")
		drunkenness_value_label.text = "DRUNKENNESS  %d%%  •  %s" % [drunkenness, state]


func set_choices_enabled(enabled: bool) -> void:
	choosing = enabled
	for index in choice_buttons.size():
		choice_buttons[index].disabled = not enabled or index >= active_drink_count
	refuse_button.disabled = not enabled or is_shot_round or drunkenness > REFUSE_LOCK_LEVEL
	if refuse_button.disabled and enabled and drunkenness > REFUSE_LOCK_LEVEL:
		refuse_button.tooltip_text = "Too drunk to refuse (must be 50% or lower)."
	else:
		refuse_button.tooltip_text = "Lose 30 points and reduce drunkenness by 18."


func trigger_game_over() -> void:
	game_over = true
	enter_gameover()
	play_priority_voice(game_over_sound)
	round_timer.stop()
	reset_drunkenness_ui()
	prompt_label.text = "Everything is fading..."
	status_label.text = "Your spikedness is too high."
	game_over_text.text = "The spikedness meter reached its limit.\nFinal score: %d  •  Survived %d rounds" % [score, turn_number]
	var tween := create_tween()
	tween.tween_property(blackout, "color", Color(0, 0, 0, 1), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	game_over_panel.visible = true
	await get_tree().create_timer(0.25).timeout
	game_over_panel.modulate.a = 0.0
	create_tween().tween_property(game_over_panel, "modulate:a", 1.0, 0.4)


func reset_drunkenness_ui() -> void:
	drunkenness = 0
	drunk_rounds_remaining = 0
	drunkenness_bar.value = 0
	if drunkenness_fill_clip:
		drunkenness_fill_clip.size.x = 0
	if drunkenness_value_label:
		drunkenness_value_label.text = "DRUNKENNESS  0%  •  SOBER"


func restart_game() -> void:
	playlist_active = false
	enter_gameplay()
	game_started = true
	game_over = false
	clear_voice_queue()
	play_random_voice(game_start_sounds)
	spikedness = 0
	drunkenness = 0
	score = 0
	sober_sip_charges = 0
	drunk_rounds_remaining = 0
	turn_number = 0
	spikedness_bar.value = 0
	drunkenness_bar.value = 0
	set_drunk_blur_immediate()
	update_score_ui()
	game_over_panel.visible = false
	blackout.color = Color(0, 0, 0, 0)
	for index in MAX_CHOICES:
		drink_meshes[index].position = Vector3(DRINK_X_POSITIONS[index], drink_base_ys[index], 0.0)
		drink_meshes[index].rotation_degrees = Vector3.ZERO
		drink_meshes[index].scale = Vector3.ONE
	serve_next_drink()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if tutorial_overlay and tutorial_overlay.visible and event.keycode in [KEY_SPACE, KEY_ENTER]:
		dismiss_tutorial()
	elif tutorial_overlay and tutorial_overlay.visible and event.keycode == KEY_ESCAPE:
		tutorial_overlay.visible = false
		show_title_menu()
	elif event.keycode == KEY_ESCAPE:
		if audio_settings and audio_settings.visible:
			hide_audio_settings()
		else:
			toggle_pause_menu()
	elif game_over and event.keycode == KEY_SPACE and not restart_locked:
		restart_game()
	elif not menu_open and event.keycode == KEY_1:
		choose_drink(0)
	elif not menu_open and event.keycode == KEY_2:
		choose_drink(1)
	elif not menu_open and event.keycode == KEY_3:
		choose_drink(2)
	elif not menu_open and event.keycode == KEY_4:
		choose_drink(3)
	elif not menu_open and event.keycode == KEY_5:
		choose_drink(4)
	elif not menu_open and event.keycode == KEY_R:
		choose_refuse()
