extends CharacterBody3D

# --- 1. 설정 및 변수 ---
@export var block_size: float = 1.0
@export var max_blocks: int = 10000
@export var mouse_sensitivity: float = 0.003
@export var orbit_sensitivity: float = 0.005
@export var zoom_speed: float = 1.0

# --- 2. 컴포넌트 참조 ---
@onready var data = $ShipData
@onready var flight = $ShipFlight
@onready var builder = $ShipBuilder

# --- 3. 노드 참조 ---
@onready var camera_pivot = $CameraPivot
@onready var camera = $CameraPivot/Camera3D
@onready var ui_label = get_node("/root/Main/UI/Label")
@onready var pause_menu = get_node("/root/Main/UI/PauseMenu")
@onready var settings_menu = get_node("/root/Main/UI/SettingsMenu")

@onready var resume_button = get_node("/root/Main/UI/PauseMenu/VBoxContainer/ResumeButton")
@onready var settings_button = get_node("/root/Main/UI/PauseMenu/VBoxContainer/SettingsButton")
@onready var quit_button = get_node("/root/Main/UI/PauseMenu/VBoxContainer/QuitButton")
@onready var back_button = get_node("/root/Main/UI/SettingsMenu/VBoxContainer/BackButton")

# --- 4. 상태 변수 ---
var build_mode = false
var selected_block_type = 0 
var mm_instance: MultiMeshInstance3D
var flight_pivot_rot: Vector3
var flight_camera_pos: Vector3

# --- 5. 초기화 ---
func _ready():
	_setup_multimesh()
	
	# 안전한 초기화: 카메라 피벗 독립화 및 초기 방향 설정
	camera_pivot.top_level = true
	flight.target_basis = global_transform.basis
	
	flight_pivot_rot = camera_pivot.rotation
	flight_camera_pos = camera.position
	
	if resume_button: resume_button.pressed.connect(_on_resume_pressed)
	if settings_button: settings_button.pressed.connect(_on_settings_pressed)
	if quit_button: quit_button.pressed.connect(_on_quit_pressed)
	if back_button: back_button.pressed.connect(_on_back_pressed)
	
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	settings_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_block_at(Vector3i.ZERO, 0)

# --- 6. 입력 분기 ---
func _input(event):
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		_toggle_pause()
		return
	if get_tree().paused: return 

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_B:
			build_mode = !build_mode
			_update_ui_state()
		elif event.keycode == KEY_1: selected_block_type = 0; _update_ui_state()
		elif event.keycode == KEY_2: selected_block_type = 1; _update_ui_state()
		elif event.keycode == KEY_3: selected_block_type = 2; _update_ui_state()

		
		if build_mode and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			builder.place_block()

# --- 7. 메인 루프 ---
func _physics_process(delta):
	if get_tree().paused: return
	if build_mode:
		builder.update_preview()
	else:
		flight.handle_flight(delta)

# --- 8. 공통 기능 함수들 ---
func add_block_at(grid_coord: Vector3i, type: int):
	if data.ship_grid.has(grid_coord): return
	var mm = mm_instance.multimesh
	var idx = mm.visible_instance_count
	if idx >= max_blocks: return
	
	var t = Transform3D()
	t.origin = Vector3(grid_coord) * block_size
	mm.set_instance_transform(idx, t)
	mm.visible_instance_count = idx + 1
	
	data.add_block_data(grid_coord, type, idx)
	_add_collision_for_block(grid_coord)

func _setup_multimesh():
	mm_instance = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = max_blocks
	mm.visible_instance_count = 0
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(block_size, block_size, block_size)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.5, 0.9)
	mat.metallic = 0.8
	mat.roughness = 0.2
	box_mesh.material = mat
	mm.mesh = box_mesh
	mm_instance.multimesh = mm
	add_child(mm_instance)

func _add_collision_for_block(grid_coord: Vector3i):
	var sb = StaticBody3D.new()
	sb.position = Vector3(grid_coord) * block_size
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(block_size, block_size, block_size)
	col.shape = shape
	sb.add_child(col)
	add_child(sb)

func _update_ui_state():
	var type_names = ["일반 장갑", "엔진", "추진기"]
	var current_type_name = type_names[selected_block_type]
	
	if build_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		builder.preview_block.visible = true
		if ui_label: ui_label.text = "!!! 건설 모드 !!! [%s]\n(1:장갑, 2:엔진, 3:추진기)\n(좌클릭: 배치, 우클릭 드래그: 시점 회전)" % current_type_name
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if builder and builder.preview_block: builder.preview_block.visible = false
		# 비행 모드 복귀 시 피벗과 카메라 위치 초기화
		camera_pivot.rotation = flight_pivot_rot
		camera.position = flight_camera_pos
		if ui_label: ui_label.text = "비행 모드\n질량: %.1f  추력: %.1f  회전력: %.1f\n('B'를 눌러 건설 모드 진입)" % [data.ship_mass, data.ship_thrust, data.ship_torque]

func _toggle_pause():
	var is_paused = !get_tree().paused
	get_tree().paused = is_paused
	pause_menu.visible = is_paused
	settings_menu.visible = false
	if is_paused: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else: _update_ui_state()

func _on_resume_pressed(): _toggle_pause()
func _on_settings_pressed():
	pause_menu.visible = false
	settings_menu.visible = true
func _on_back_pressed():
	settings_menu.visible = false
	pause_menu.visible = true
func _on_quit_pressed(): get_tree().quit()
