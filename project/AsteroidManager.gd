extends Node3D

# AsteroidManager.gd - 최적화된 소행성 지대 생성기
@export var asteroid_count: int = 150
@export var spawn_radius: float = 500.0
@export var min_size: float = 2.0
@export var max_size: float = 8.0

var mm_instance: MultiMeshInstance3D

func _ready():
	call_deferred("_setup_asteroids")

func _setup_asteroids():
	mm_instance = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = asteroid_count
	
	var mesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.35, 0.3)
	mesh.material = mat
	mm.mesh = mesh
	
	for i in range(asteroid_count):
		var pos = Vector3(
			randf_range(-spawn_radius, spawn_radius),
			randf_range(-spawn_radius, spawn_radius),
			randf_range(-spawn_radius, spawn_radius)
		)
		
		if pos.length() < 50.0:
			pos += pos.normalized() * 50.0
			
		var a_scale = randf_range(min_size, max_size) # 변수명 변경: scale -> a_scale
		var t = Transform3D(Basis().scaled(Vector3(a_scale, a_scale, a_scale)), pos)
		t.basis = t.basis.rotated(Vector3.UP, randf_range(0, PI))
		
		mm.set_instance_transform(i, t)
		_add_asteroid_collision.call_deferred(pos, a_scale)
		
	mm_instance.multimesh = mm
	add_child(mm_instance)

func _add_asteroid_collision(pos: Vector3, a_scale: float): # 변수명 변경: scale -> a_scale
	var sb = StaticBody3D.new()
	sb.position = pos
	sb.add_to_group("asteroids")
	
	var col = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = a_scale
	col.shape = shape
	
	sb.add_child(col)
	add_child(sb)
