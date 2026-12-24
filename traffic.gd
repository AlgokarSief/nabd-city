class_name Traffic
extends Node3D
## Simple city traffic: cars follow the road grid, turn at junctions, yield to the player.

const LANE := 3.0
const CELL := 48.0
const HALF := 96.0

var city: City
var cars: Array[TrafficCar] = []
var _rng := RandomNumberGenerator.new()

func setup(c: City, count: int) -> void:
	city = c
	_rng.seed = 8123
	print("traffic cars: ", count)
	for i in count:
		var car := TrafficCar.new()
		add_child(car)
		car.spawn(self, _rng)

func road_line() -> float:
	return -HALF + _rng.randi_range(0, 4) * CELL

func randf_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)

func player_blocker(pos: Vector3, dir: Vector3, dist: float) -> bool:
	var main := get_parent()
	if main == null:
		return false
	var car = main.get("car")
	if car == null:
		return false
	var to: Vector3 = car.global_position - pos
	to.y = 0.0
	return to.length() < dist and to.normalized().dot(dir) > 0.75
