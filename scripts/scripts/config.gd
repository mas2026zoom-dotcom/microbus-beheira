extends Node
# كل الأرقام الثابتة للعبة

const POINTS_PER_LEVEL := 500
const LEVELS_PER_STAGE := 10
const FARE_STAGE1 := [20, 30, 40, 50, 60, 70, 80, 90, 95, 100]

const LIGHT_GREEN := 20.0
const LIGHT_YELLOW := 5.0
const LIGHT_RED := 10.0

const PENALTY_RED_LIGHT := {"money": 50, "points": 5}
const PENALTY_HIT_CAR := {"money": 0, "points": 10}
const PENALTY_HIT_PED := {"money": 20, "points": 20}

# سرعات كل ترس (كم/س): [من، إلى]
const GEARS := [
	{"gear": 1, "min": 0, "max": 20, "price": 0},
	{"gear": 2, "min": 20, "max": 40, "price": 0},
	{"gear": 3, "min": 40, "max": 60, "price": 0},
	{"gear": 4, "min": 60, "max": 80, "price": 0},
	{"gear": 5, "min": 80, "max": 100, "price": 250},
	{"gear": 6, "min": 100, "max": 120, "price": 500},
	{"gear": 7, "min": 120, "max": 140, "price": 750},
]

const ENGINES := [
	{"id": 0, "name": "محرك عادي", "price": 0, "power": 1.0},
	{"id": 1, "name": "عادي محسن", "price": 150, "power": 1.15},
	{"id": 2, "name": "متوسط", "price": 300, "power": 1.3},
	{"id": 3, "name": "متوسط محسن", "price": 450, "power": 1.45},
	{"id": 4, "name": "محترف", "price": 600, "power": 1.65},
	{"id": 5, "name": "محترف محسن", "price": 750, "power": 1.85},
]

const FUEL_SAVERS := [
	{"id": 0, "name": "بدون", "price": 0, "saving": 0.0},
	{"id": 1, "name": "تحسين منخفض 25%", "price": 300, "saving": 0.25},
	{"id": 2, "name": "تحسين متوسط 50%", "price": 600, "saving": 0.50},
	{"id": 3, "name": "تحسين فائق 75%", "price": 1000, "saving": 0.75},
]

func get_stage(points: int) -> int:
	return floori(float(points) / (POINTS_PER_LEVEL * LEVELS_PER_STAGE)) + 1

func get_level(points: int) -> int:
	var in_stage := points % (POINTS_PER_LEVEL * LEVELS_PER_STAGE)
	return floori(float(in_stage) / POINTS_PER_LEVEL) + 1

func get_fare(points: int) -> int:
	var s := get_stage(points)
	var l := get_level(points)
	if s == 1:
		return FARE_STAGE1[l - 1]
	# المرحلة 2 مستوى 1 = 110، وبتزيد 10 كل مستوى
	return 100 + (s - 2) * 100 + l * 10

func max_gear(owned_gears: int) -> int:
	return clampi(owned_gears, 4, 7)
