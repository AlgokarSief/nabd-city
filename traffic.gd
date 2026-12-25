class_name Traffic
extends Node3D
## Simple city traffic: cars follow the road grid, turn at junctions, yield to the player.

const LANE := 3.0
const CELL := 48.0
const HALF := 144.0

var city: City
var cars: Array[TrafficCar] = []
var peds: Pedestrians
var _rng := RandomNumberGenerator.new()
var _drop_timer := 9.0
var _parked: Array = []

func _process(delta: float) -> void:
	for e in _parked:
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) <= 0.0 and is_instance_valid(e["car"]):
			e["car"].parked = false
	var keep: Array = []
	for e in _parked:
		if float(e["t"]) > 0.0:
			keep.append(e)
	_parked = keep
	_drop_timer -= delta
	if _drop_timer <= 0.0:
		_drop_timer = _rng.randf_range(15.0, 28.0)
		_drop_passenger()

func _drop_passenger() -> void:
	if peds == null or cars.is_empty():
		return
	for attempt in 6:
		var car: TrafficCar = cars[_rng.randi_range(0, cars.size() - 1)]
		if car.parked:
			continue
		car.parked = true
		var spot := car.global_position + car.global_transform.basis.x * 2.4
		spot.y = 0.16
		peds.add_walker_at(spot)
		_parked.append({"car": car, "t": 18.0})
		return

func setup(c: City, count: int) -> void:
	city = c
	_rng.seed = 8123
	print("traffic cars: ", count)
	# a few cars on the avenue, oncoming, so the street is never empty in the opening view
	var seeded := [
		{"axis": 0, "line": 0.0, "dir": 1.0, "coord": -18.0},
		{"axis": 0, "line": 0.0, "dir": 1.0, "coord": -46.0},
		{"axis": 0, "line": 0.0, "dir": 1.0, "coord": -74.0},
		{"axis": 0, "line": -48.0, "dir": -1.0, "coord": -30.0},
		{"axis": 1, "line": 0.0, "dir": 1.0, "coord": -40.0},
	]
	for i in count:
		var car := TrafficCar.new()
		add_child(car)
		cars.append(car)
		if i < seeded.size():
			car.spawn_seeded(self, _rng, seeded[i])
		else:
			car.spawn(self, _rng)

func road_line() -> float:
	return -HALF + _rng.randi_range(0, 6) * CELL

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
