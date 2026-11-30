extends Node3D
# مشهد تجريبي: أرض + طريق + إشارة + مكروباص + HUD

var bus: VehicleBody3D
var light: Node3D

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	# الأرض
	var ground := StaticBody3D.new()
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	gm.mesh = pm
	ground.add_child(gm)
	var gc := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2000, 1, 2000)
	gc.shape = bs
	gc.position.y = -0.5
	ground.add_child(gc)
	add_child(ground)
	# إشارة
	var tl_script := load("res://scripts/traffic_light.gd")
	light = Node3D.new()
	light.set_script(tl_script)
	light.position = Vector3(6, 0, -80)
	add_child(light)
	# العربية
	bus = VehicleBody3D.new()
	bus.set_script(load("res://scripts/microbus.gd"))
	bus.position = Vector3(0, 1.5, 0)
	add_child(bus)
	bus.collided.connect(_on_collided)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 4.5, 9)
	cam.rotation_degrees.x = -12
	bus.add_child(cam)
	var hud := CanvasLayer.new()
	hud.set_script(load("res://scripts/hud.gd"))
	add_child(hud)
	hud.setup(bus, light)

func _on_collided(kind: String) -> void:
	if kind == "car":
		GameState.penalize(Config.PENALTY_HIT_CAR)
	elif kind == "pedestrian":
		GameState.penalize(Config.PENALTY_HIT_PED)
