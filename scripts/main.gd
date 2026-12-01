extends Node3D
# مشهد تجريبي: أرض + طريق + إشارة + مكروباص + HUD

var bus: Microbus
var lights: Array = []
const START_MARKAZ := "damanhur"
const LOAD_RADIUS := 5000.0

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
	pm.size = Vector2(12000, 12000)
	gm.mesh = pm
	ground.add_child(gm)
	var gc := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(12000, 1, 12000)
	gc.shape = bs
	gc.position.y = -0.5
	ground.add_child(gc)
	add_child(ground)
	# الخريطة (لو الملف موجود) وإلا إشارة تجريبية
	var map := MapLoader.new()
	add_child(map)
	if map.load_data():
		var m: Dictionary = map.find_markaz(START_MARKAZ)
		if not m.is_empty():
			map.build_around(Vector2(m["station"]["x"], m["station"]["y"]), LOAD_RADIUS)
			lights = map.traffic_lights
	else:
		var tl := TrafficLight.new()
		tl.position = Vector3(6, 0, -80)
		add_child(tl)
		lights = [tl]
	# العربية
	bus = Microbus.new()
	bus.position = Vector3(9, 1.5, 10)
	add_child(bus)
	bus.collided.connect(_on_collided)
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.position = Vector3(0, 4.5, 9)
	cam.rotation_degrees.x = -12
	bus.add_child(cam)
	var hud := GameHUD.new()
	add_child(hud)
	hud.setup(bus, lights)

func _on_collided(kind: String) -> void:
	if kind == "car":
		GameState.penalize(Config.PENALTY_HIT_CAR)
	elif kind == "pedestrian":
		GameState.penalize(Config.PENALTY_HIT_PED)
