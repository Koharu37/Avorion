extends Node

# ShipData.gd - 함선의 데이터와 스탯을 관리하는 전문가
enum BlockType { HULL, ENGINE, THRUSTER }

var ship_grid = {} # { Vector3i: { "type": BlockType, "index": int } }
var ship_mass: float = 0.0
var ship_thrust: float = 0.0
var ship_torque: float = 0.0

@onready var ship = get_parent()

func add_block_data(coord: Vector3i, type: BlockType, mesh_index: int):
	ship_grid[coord] = { "type": type, "index": mesh_index }
	recalculate_stats()

func recalculate_stats():
	ship_mass = 0.0
	ship_thrust = 0.0
	ship_torque = 0.0
	
	for coord in ship_grid.keys():
		var block_data = ship_grid[coord]
		var m = 1.0
		match block_data.type:
			BlockType.HULL: m = 2.0
			BlockType.ENGINE: ship_thrust += 5.0
			BlockType.THRUSTER:
				var dist = Vector3(coord).length()
				ship_torque += 1.0 + dist
		ship_mass += m
	
	# 함선의 UI 업데이트나 성능 반영을 위해 신호(Signal)를 보낼 수도 있습니다.
	if ship.has_method("_update_ui_state"):
		ship._update_ui_state()
