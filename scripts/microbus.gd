extends VehicleBody3D
class_name Microbus
# مكروباص: بنزين/فرامل/توجيه + تروس أوتو/مانيوال + بنزين

signal collided(kind: String)

var throttle := 0.0
var brake_in := 0.0
var steer_in := 0.0
var automatic := true
var manual_gear := 1
var gear := 1
var fuel := 100.0
var engine_on := false
var handbrake := false
var headlights: SpotLight3D
var _front: Array = []

const BASE_FORCE := 2600.0
const FUEL_RATE := 0.25 # % في الثانية عند البنزين الكامل

func _ready() -> void:
	mass = 1800.0
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 1.8, 4.8)
	body.mesh = bm
	body.position.y = 1.0
	add_child(body)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.8, 4.8)
	shape.shape = bs
	shape.position.y = 1.0
	add_child(shape)
	for p in [Vector3(-1, 0.4, 1.6), Vector3(1, 0.4, 1.6), Vector3(-1, 0.4, -1.6), Vector3(1, 0.4, -1.6)]:
		_add_wheel(p, p.z > 0.0)
	headlights = SpotLight3D.new()
	headlights.position = Vector3(0, 0.9, 2.5)
	headlights.rotation_degrees.y = 180
	headlights.spot_range = 40.0
	headlights.visible = false
	add_child(headlights)

func _add_wheel(pos: Vector3, front: bool) -> void:
	var w := VehicleWheel3D.new()
	w.position = pos
	w.wheel_radius = 0.4
	w.wheel_rest_length = 0.25
	w.suspension_travel = 0.3
	w.suspension_stiffness = 40.0
	w.wheel_friction_slip = 3.0
	w.use_as_steering = front
	w.use_as_traction = not front
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.4
	c.bottom_radius = 0.4
	c.height = 0.3
	m.mesh = c
	m.rotation_degrees.z = 90
	w.add_child(m)
	add_child(w)

func speed_kmh() -> float:
	return linear_velocity.length() * 3.6

func current_gear() -> int:
	return gear

func _physics_process(delta: float) -> void:
	var kmh := speed_kmh()
	var top: int = GameState.top_gear
	if automatic:
		gear = 1
		for g in Config.GEARS:
			if g["gear"] <= top and kmh >= g["min"]:
				gear = g["gear"]
	else:
		gear = clampi(manual_gear, 1, top)
	var gmax: float = Config.GEARS[gear - 1]["max"]
	var power: float = Config.ENGINES[GameState.engine_id]["power"]
	var can_drive := engine_on and fuel > 0.0
	var push := 0.0
	if can_drive and kmh < gmax:
		push = throttle * BASE_FORCE * power
	engine_force = push
	brake = brake_in * 60.0 + (80.0 if handbrake else 0.0)
	steering = move_toward(steering, -steer_in * 0.45, delta * 2.0)
	if can_drive and throttle > 0.0:
		var saving: float = Config.FUEL_SAVERS[GameState.fuel_saver_id]["saving"]
		fuel = maxf(0.0, fuel - FUEL_RATE * throttle * (1.0 - saving) * delta * (1.0 + kmh / 60.0))

func _on_body_entered(b: Node) -> void:
	if b.is_in_group("pedestrian"):
		collided.emit("pedestrian")
	elif b.is_in_group("car"):
		collided.emit("car")

func toggle_engine() -> void:
	engine_on = not engine_on

func toggle_lights() -> void:
	headlights.visible = not headlights.visible
