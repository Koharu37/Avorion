extends Node

# ShipFlight.gd - 함선 로컬 축 기준 조종 시스템 (QE 회전 연동)
@onready var ship = get_parent()
@onready var data = ship.get_node("ShipData")

# --- 설정 변수 ---
var boost_multiplier: float = 3.0
var base_fov: float = 75.0
var boost_fov: float = 90.0
var rotation_smoothness: float = 6.0

# --- 시선 추적 변수 (Basis 기반으로 변경) ---
var target_basis: Basis = Basis.IDENTITY

func _ready():
	# 시작 시 함선의 현재 방향을 목표로 설정
	target_basis = ship.global_transform.basis

func handle_flight(delta: float):
	if ship.get_tree().paused: return
	
	# 1. 이동 입력
	var input_dir = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): input_dir.z -= 1
	if Input.is_key_pressed(KEY_S): input_dir.z += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	if Input.is_key_pressed(KEY_SPACE): input_dir.y += 1
	if Input.is_key_pressed(KEY_SHIFT): input_dir.y -= 1
	
	# 2. 물리 스탯 및 부스트
	var is_boosting = Input.is_key_pressed(KEY_CTRL)
	var current_boost = boost_multiplier if is_boosting else 1.0
	var mass = data.ship_mass
	var thrust = data.ship_thrust
	var torque = data.ship_torque
	
	# 3. Roll(Q/E) 조작 - 목표 방향(target_basis) 자체를 회전시킴
	var roll_input = 0.0
	if Input.is_key_pressed(KEY_Q): roll_input += 1
	if Input.is_key_pressed(KEY_E): roll_input -= 1
	
	if roll_input != 0:
		var roll_speed = (2.0 + torque) / (mass * 0.2 + 1.0)
		# 로컬 Z축(앞방향)을 기준으로 회전
		target_basis = target_basis.rotated(target_basis.z, roll_input * roll_speed * delta)
	
	# 4. 이동 물리 (관성)
	var accel_factor = (10.0 + (thrust * 2.0 / (mass + 1.0))) * current_boost
	var max_speed = (20.0 + (thrust / (mass + 1.0))) * current_boost
	var damping = 1.5 / (mass * 0.1 + 1.0) 
	
	var target_velocity = ship.transform.basis * input_dir.normalized() * max_speed
	if input_dir.length() > 0:
		ship.velocity = ship.velocity.lerp(target_velocity, accel_factor * delta)
	else:
		ship.velocity = ship.velocity.lerp(Vector3.ZERO, damping * delta)
	
	# 5. 함선 및 카메라 피벗 업데이트
	if ship.camera_pivot:
		ship.camera_pivot.global_position = ship.global_position
		# 카메라 피벗이 목표 방향을 즉시 추종
		ship.camera_pivot.global_transform.basis = target_basis.orthonormalized()
	
	# 함선 몸체는 목표 방향으로 부드럽게 보간
	var turn_speed = (rotation_smoothness + torque * 0.5) / (mass * 0.1 + 1.0)
	ship.global_transform.basis = ship.global_transform.basis.slerp(target_basis, turn_speed * delta).orthonormalized()
	
	# 6. 효과 및 이동
	_apply_visual_effects(delta, is_boosting)
	ship.move_and_slide()

func rotate_with_mouse(relative: Vector2):
	# [핵심] 마우스 입력을 '목표 방향'의 로컬 축을 기준으로 적용
	var sensitivity = ship.mouse_sensitivity
	
	# 1. 좌우 회전 (Yaw) - 목표 방향의 로컬 UP축 기준
	target_basis = target_basis.rotated(target_basis.y, -relative.x * sensitivity)
	
	# 2. 상하 회전 (Pitch) - 목표 방향의 로컬 RIGHT축 기준
	target_basis = target_basis.rotated(target_basis.x, -relative.y * sensitivity)
	
	# 수직 꼬임 방지를 위한 정규화
	target_basis = target_basis.orthonormalized()

func _apply_visual_effects(delta, is_boosting):
	var target_fov = boost_fov if is_boosting else base_fov
	ship.camera.fov = lerp(ship.camera.fov, target_fov, 4.0 * delta)
	var target_z = ship.flight_camera_pos.z + (3.0 if is_boosting else 0.0)
	ship.camera.position.z = lerp(ship.camera.position.z, target_z, 2.0 * delta)
