extends CanvasLayer
class_name GameHUD
# واجهة بالعرض (1280x720 منطقي). كل مجموعة في ركن بمسافات ثابتة بدون تداخل:
# فوق شمال: السرعة والبنزين | فوق وسط: الإشارة والترس | فوق يمين: الفلوس والمرحلة
# أسفل شمال: توجيه | أسفل وسط: أزرار صغيرة | أسفل يمين: فرامل وبنزين

const M := 16.0
var bus: Microbus
var lights: Array = []
var speed_l := Label.new()
var fuel_l := Label.new()
var fuel_bar := ProgressBar.new()
var money_l := Label.new()
var stage_l := Label.new()
var points_l := Label.new()
var level_l := Label.new()
var gear_l := Label.new()
var light_l := Label.new()
var mode_btn: Button
var root: Control

func setup(b: Microbus, ls: Array) -> void:
	bus = b
	lights = ls
	_build()
	GameState.changed.connect(_refresh)
	_refresh()

func _panel_style(c: Color, r := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _label(l: Label, size: int, color := Color.WHITE) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l

# يثبّت عنصر في ركن: ax/ay = 0 أو 1 (يسار/يمين، فوق/تحت)، والحجم ثابت
func _place(c: Control, ax: float, ay: float, w: float, h: float, mx: float, my: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	if ax == 0.0:
		c.offset_left = mx
		c.offset_right = mx + w
	elif ax == 1.0:
		c.offset_left = -mx - w
		c.offset_right = -mx
	else:
		c.offset_left = -w * 0.5 + mx
		c.offset_right = w * 0.5 + mx
	if ay == 0.0:
		c.offset_top = my
		c.offset_bottom = my + h
	else:
		c.offset_top = -my - h
		c.offset_bottom = -my
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if ax == 1.0 else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if ay == 1.0 else Control.GROW_DIRECTION_END

func _panel(ax: float, ay: float, w: float, h: float, mx: float, my: float, color := Color(0, 0, 0, 0.45)) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _panel_style(color))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(p, ax, ay, w, h, mx, my)
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	return v

func _btn(text: String, size: Vector2, font: int, color: Color, down: Callable, up := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _panel_style(color, 18))
	b.add_theme_stylebox_override("hover", _panel_style(color, 18))
	b.add_theme_stylebox_override("pressed", _panel_style(color.lightened(0.35), 18))
	b.button_down.connect(down)
	if up.is_valid():
		b.button_up.connect(up)
	return b

func _build() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# فوق شمال: سرعة + بنزين
	var tl := _panel(0, 0, 230, 120, M, M)
	tl.add_child(_label(speed_l, 38))
	tl.add_child(_label(fuel_l, 20, Color(1, 0.9, 0.5)))
	fuel_bar.custom_minimum_size = Vector2(0, 12)
	fuel_bar.show_percentage = false
	fuel_bar.max_value = 100.0
	tl.add_child(fuel_bar)

	# فوق وسط: إشارة + ترس
	var tc := _panel(0.5, 0, 340, 84, 0, M)
	light_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gear_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(_label(light_l, 24))
	tc.add_child(_label(gear_l, 22, Color(0.8, 0.9, 1)))

	# فوق يمين: فلوس/مرحلة/نقاط/مستوى
	var tr := _panel(1, 0, 230, 140, M, M)
	for l in [money_l, stage_l, points_l, level_l]:
		tr.add_child(_label(l, 22))

	# أسفل شمال: توجيه
	var steer := HBoxContainer.new()
	steer.add_theme_constant_override("separation", 14)
	steer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(steer, 0, 1, 330, 150, M, M)
	root.add_child(steer)
	steer.add_child(_btn("◀", Vector2(158, 150), 56, Color(0.2, 0.3, 0.45, 0.75), func(): bus.steer_in = -1.0, func(): bus.steer_in = 0.0))
	steer.add_child(_btn("▶", Vector2(158, 150), 56, Color(0.2, 0.3, 0.45, 0.75), func(): bus.steer_in = 1.0, func(): bus.steer_in = 0.0))

	# أسفل يمين: فرامل + بنزين
	var pedals := HBoxContainer.new()
	pedals.add_theme_constant_override("separation", 14)
	pedals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pedals.alignment = BoxContainer.ALIGNMENT_END
	_place(pedals, 1, 1, 330, 190, M, M)
	root.add_child(pedals)
	var brake := _btn("فرامل", Vector2(150, 150), 28, Color(0.75, 0.2, 0.2, 0.8), func(): bus.brake_in = 1.0, func(): bus.brake_in = 0.0)
	brake.size_flags_vertical = Control.SIZE_SHRINK_END
	pedals.add_child(brake)
	pedals.add_child(_btn("بنزين", Vector2(166, 190), 30, Color(0.2, 0.6, 0.3, 0.8), func(): bus.throttle = 1.0, func(): bus.throttle = 0.0))

	# أسفل وسط: شبكة أزرار 4 × 2
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(grid, 0.5, 1, 4 * 122 + 3 * 8, 2 * 60 + 8, 0, M)
	root.add_child(grid)
	var c := Color(0.15, 0.15, 0.18, 0.75)
	var sz := Vector2(122, 60)
	mode_btn = _btn("أوتو", sz, 20, c, _toggle_mode)
	grid.add_child(mode_btn)
	grid.add_child(_btn("ترس +", sz, 20, c, func(): bus.manual_gear = mini_gear(1)))
	grid.add_child(_btn("ترس -", sz, 20, c, func(): bus.manual_gear = mini_gear(-1)))
	grid.add_child(_btn("فرامل يد", sz, 20, c, func(): bus.handbrake = not bus.handbrake))
	grid.add_child(_btn("مفتاح", sz, 20, Color(0.2, 0.45, 0.25, 0.8), func(): bus.toggle_engine()))
	grid.add_child(_btn("كشاف", sz, 20, c, func(): bus.toggle_lights()))
	grid.add_child(_btn("كلاكس", sz, 20, c, func(): print("horn")))
	grid.add_child(_btn("إشارة ◀ ▶", sz, 20, c, func(): print("signal")))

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
	fuel_bar.value = bus.fuel
	gear_l.text = "الترس: %d%s" % [bus.current_gear(), "  |  المحرك شغال" if bus.engine_on else "  |  المحرك مطفي"]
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
		light_l.text = "—"
