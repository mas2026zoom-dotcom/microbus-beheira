extends Node
# فلوس، نقاط، تطويرات، حفظ

const SAVE_PATH := "user://save.json"

signal changed

var money: int = 0
var points: int = 0
var top_gear: int = 4
var engine_id: int = 0
var fuel_saver_id: int = 0

func _ready() -> void:
	load_game()

func add_money(v: int) -> void:
	money += v
	changed.emit()
	save_game()

func penalize(p: Dictionary) -> void:
	money = maxi(0, money - int(p["money"]))
	points = maxi(0, points - int(p["points"]))
	changed.emit()
	save_game()

func add_points(v: int) -> void:
	points += v
	changed.emit()
	save_game()

func buy_gear(gear: int) -> bool:
	if gear != top_gear + 1 or gear > 7:
		return false
	var price: int = Config.GEARS[gear - 1]["price"]
	if money < price:
		return false
	money -= price
	top_gear = gear
	changed.emit()
	save_game()
	return true

func buy_engine(id: int) -> bool:
	if id != engine_id + 1 or id >= Config.ENGINES.size():
		return false
	var price: int = Config.ENGINES[id]["price"]
	if money < price:
		return false
	money -= price
	engine_id = id
	changed.emit()
	save_game()
	return true

func buy_fuel_saver(id: int) -> bool:
	if id != fuel_saver_id + 1 or id >= Config.FUEL_SAVERS.size():
		return false
	var price: int = Config.FUEL_SAVERS[id]["price"]
	if money < price:
		return false
	money -= price
	fuel_saver_id = id
	changed.emit()
	save_game()
	return true

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"money": money, "points": points, "top_gear": top_gear,
			"engine_id": engine_id, "fuel_saver_id": fuel_saver_id}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		money = int(d.get("money", 0))
		points = int(d.get("points", 0))
		top_gear = int(d.get("top_gear", 4))
		engine_id = int(d.get("engine_id", 0))
		fuel_saver_id = int(d.get("fuel_saver_id", 0))
