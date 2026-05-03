extends Node

# ShipBuilder.gd - 건설 및 피벗 기반 카메라 조작 전문가
@onready var ship = get_parent()
@onready var data = ship.get_node("ShipData")

var preview_block: MeshInstance3D

func _ready():
	_setup_preview_block()

func _setup_preview_block():
	preview_block = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(ship.block_size, ship.block_size, ship.block_size)
	preview_block.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0, 1, 0, 0.4)
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	preview_block.material_override = mat
	ship.add_child.call_deferred(preview_block)
	preview_block.visible = false

func update_preview():
	var camera = ship.camera
	var mouse_pos = ship.get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_direction = camera.project_ray_normal(mouse_pos)
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 1000)
	var result = ship.get_world_3d().direct_space_state.intersect_ray(query)
	
	if result:
		var spawn_pos = result.position + result.normal * (ship.block_size / 2.0)
		var local_pos = ship.to_local(spawn_pos)
		var grid_coord = Vector3i(round(local_pos.x/ship.block_size), round(local_pos.y/ship.block_size), round(local_pos.z/ship.block_size))
		preview_block.position = Vector3(grid_coord) * ship.block_size
		preview_block.visible = true
	else:
		preview_block.visible = false

func place_block():
	if not preview_block.visible: return
	var grid_coord = Vector3i(round(preview_block.position.x/ship.block_size), round(preview_block.position.y/ship.block_size), round(preview_block.position.z/ship.block_size))
	ship.add_block_at(grid_coord, ship.selected_block_type)

func orbit_camera(relative: Vector2):
	# 카메라 자체가 아닌, 부모인 피벗(Pivot)을 회전시킵니다.
	var pivot = ship.camera_pivot
	pivot.rotate_object_local(Vector3.UP, -relative.x * ship.orbit_sensitivity)
	pivot.rotate_object_local(Vector3.RIGHT, -relative.y * ship.orbit_sensitivity)
