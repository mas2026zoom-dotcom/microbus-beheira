extends CanvasLayer
class_name GameHUD
# واجهة بالعرض. فوق شمال: خريطة + عداد + بنزين. فوق يمين: فلوس/مرحلة/نقاط/مستوى.

var bus: Microbus
var lights: Array = []
var speed_l := Label.new()
var fuel_l := Label.new()
var money_l := Label.new()
var stage_l := Label.new()
var points_l := Label.new()
var level_l := Label.new()
var gear_l := Label.new()
var light_l := Label.new()
var mode_btn: Button
var _hold_gas := false

func setup(b: Microbus, ls: Array) -> void:
	bus = b
	lights = ls
	_build()
	GameState.changed.connect(_refresh)
	_refresh()

func _lbl(t: String, size := 22) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	return l

func _btn(text: String, pos: Vector2, size: Vector2, anchor: String, down: Callable, up: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.size = size
	b.add_theme_font_size_override("font_size", 20)
	var root := get_child(0) as Control
	b.position = pos
	root.get_node(anchor).add_child(b)
	b.button_down.connect(down)
	if up.is_valid():
		b.button_up.connect(up)
	return b

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# مراسي الأركان
	for n in ["TL", "TR", "BL", "BR", "BC"]:
		var a := Control.new()
		a.name = n
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(a)
	var tl := root.get_node("TL")
	tl.position = Vector2(10, 10)
	var vb := VBoxContainer.new()
	var mini := Panel.new()
	mini.custom_minimum_size = Vector2(180, 130)
	var mini_t := _lbl("الخريطة", 16)
	mini.add_child(mini_t)
	vb.add_child(mini)
	speed_l.add_theme_font_size_override("font_size", 28)
	vb.add_child(speed_l)
	vb.add_child(fuel_l)
	tl.add_child(vb)
	var tr := root.get_node("TR")
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-220, 10)
	var vr := VBoxContainer.new()
	for l in [money_l, stage_l, points_l, level_l]:
		l.add_theme_font_size_override("font_size", 24)
		vr.add_child(l)
	tr.add_child(vr)
	var bc := root.get_node("BC")
	bc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bc.position = Vector2(-120, 10)
	light_l.add_theme_font_size_override("font_size", 26)
	gear_l.add_theme_font_size_override("font_size", 24)
	var vc := VBoxContainer.new()
	vc.add_child(light_l)
	vc.add_child(gear_l)
	bc.add_child(vc)
	# أسفل شمال: توجيه
	var bl := root.get_node("BL")
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.position = Vector2(20, -170)
	_btn("◀", Vector2(0, 0), Vector2(110, 140), "BL", func(): bus.steer_in = -1.0, func(): bus.steer_in = 0.0)
	_btn("▶", Vector2(130, 0), Vector2(110, 140), "BL", func(): bus.steer_in = 1.0, func(): bus.steer_in = 0.0)
	# أسفل يمين: بنزين وفرامل
	var br := root.get_node("BR")
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.position = Vector2(-260, -190)
	_btn("فرامل", Vector2(0, 30), Vector2(110, 150), "BR", func(): bus.brake_in = 1.0, func(): bus.brake_in = 0.0)
	_btn("بنزين", Vector2(130, 0), Vector2(110, 180), "BR", func(): bus.throttle = 1.0, func(): bus.throttle = 0.0)
	# أزرار الوسط
	var bcen := Control.new()
	bcen.name = "MID"
	bcen.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bcen.position = Vector2(-300, -110)
	bcen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bcen)
	var x := 0
	for item in [["فرامل يد", func(): bus.handbrake = not bus.handbrake],
			["كلاكس", func(): print("horn")],
			["كشاف", func(): bus.toggle_lights()],
			["مفتاح", func(): bus.toggle_engine()],
			["وقف", func(): bus.engine_on = false]]:
		_btn(item[0], Vector2(x, 40), Vector2(110, 60), "MID", item[1])
		x += 120
	# فوق الأزرار: الفتيز والإشارات
	mode_btn = _btn("أوتو", Vector2(0, -30), Vector2(90, 60), "MID", _toggle_mode)
	_btn("ترس +", Vector2(100, -30), Vector2(90, 60), "MID", func(): bus.manual_gear = mini_gear(1))
	_btn("ترس -", Vector2(200, -30), Vector2(90, 60), "MID", func(): bus.manual_gear = mini_gear(-1))
	_btn("إشارة ◀", Vector2(320, -30), Vector2(110, 60), "MID", func(): print("signal left"))
	_btn("إشارة ▶", Vector2(440, -30), Vector2(110, 60), "MID", func(): print("signal right"))

func mini_gear(d: int) -> int:
	return clampi(bus.manual_gear + d, 1, GameState.top_gear)

func _toggle_mode() -> void:
	bus.automatic = not bus.automatic
	mode_btn.text = "أوتو" if bus.automatic else "مانيوال"

func _refresh() -> void:
	money_l.text = "الفلوس: %d ج" % GameState.money
	stage_l.text = "المرحلة: %d" % Config.get_stage(GameState.points)
	points_l.text = "النقاط: %d" % GameState.points
	level_l.text = "المستوى: %d" % Config.get_level(GameState.points)

func _process(_d: float) -> void:
	if bus == null:
		return
	speed_l.text = "%d كم/س" % int(bus.speed_kmh())
	fuel_l.text = "بنزين: %d%%" % int(bus.fuel)
	gear_l.text = "الترس: %d" % bus.current_gear()
	var best: TrafficLight = null
	var best_d := 150.0
	for l in lights:
		var d: float = bus.global_position.distance_to(l.global_position)
		if d < best_d:
			best_d = d
			best = l
	if best != null:
		light_l.text = "إشارة %s | %d م | %d ث" % [best.state_name(), int(best_d), ceili(best.time_left)]
	else:
		light_l.text = ""
