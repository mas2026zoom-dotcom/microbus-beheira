extends Node3D
class_name TrafficLight
# إشارة: أخضر 20 ثم أصفر 5 ثم أحمر 10

enum State { GREEN, YELLOW, RED }

var state: State = State.GREEN
var time_left: float = Config.LIGHT_GREEN
var lamp: MeshInstance3D
var mat := StandardMaterial3D.new()

func _ready() -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.1
	cyl.bottom_radius = 0.1
	cyl.height = 5.0
	pole.mesh = cyl
	pole.position.y = 2.5
	add_child(pole)
	lamp = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.35
	sph.height = 0.7
	lamp.mesh = sph
	lamp.position.y = 5.2
	mat.emission_enabled = true
	lamp.material_override = mat
	add_child(lamp)
	_apply()

func _process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		match state:
			State.GREEN:
				state = State.YELLOW
				time_left = Config.LIGHT_YELLOW
			State.YELLOW:
				state = State.RED
				time_left = Config.LIGHT_RED
			State.RED:
				state = State.GREEN
				time_left = Config.LIGHT_GREEN
		_apply()

func _apply() -> void:
	var c := Color.GREEN
	if state == State.YELLOW:
		c = Color.YELLOW
	elif state == State.RED:
		c = Color.RED
	mat.albedo_color = c
	mat.emission = c

func state_name() -> String:
	return ["أخضر", "أصفر", "أحمر"][state]
