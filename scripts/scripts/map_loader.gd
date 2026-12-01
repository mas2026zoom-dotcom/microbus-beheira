extends Node3D
class_name MapLoader
# يحمّل data/beheira.mapdata ويبني الطرق والمحطات والإشارات حوالين نقطة معيّنة.
# إحداثيات الملف: x شرق، y شمال (متر). في Godot: x شرق، z = -شمال.

const DATA_PATH := "res://data/beheira.mapdata"
const ROAD_WIDTH := {"motorway": 16.0, "trunk": 14.0, "primary": 12.0, "secondary": 10.0,
	"tertiary": 8.0, "unclassified": 7.0, "residential": 6.0, "living_street": 5.0, "service": 4.0}

var data: Dictionary = {}
var center := Vector2.ZERO
var traffic_lights: Array = []

func load_data() -> bool:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("map data missing: " + DATA_PATH)
		return false
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return false
	data = d
	return true

func find_markaz(key: String) -> Dictionary:
	for m in data.get("markaz", []):
		if m["key"] == key and m.get("found", false):
			return m
	return {}

func _local(x: float, y: float) -> Vector3:
	return Vector3(x - center.x, 0.03, -(y - center.y))

func build_around(c: Vector2, radius: float) -> void:
	center = c
	traffic_lights.clear()
	for ch in get_children():
		ch.queue_free()
	_build_roads(radius)
	_build_pois(radius)

func _near(x: float, y: float, r: float) -> bool:
	return absf(x - center.x) < r and absf(y - center.y) < r

func _build_roads(radius: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.18, 0.2)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for road in data.get("roads", []):
		var w: float = ROAD_WIDTH.get(road["c"], 6.0)
		var run: Array = []
		for p in road["p"]:
			if _near(p[0], p[1], radius):
				run.append(_local(p[0], p[1]))
			else:
				_ribbon(st, run, w)
				run = []
		_ribbon(st, run, w)
		count += 1
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)

func _ribbon(st: SurfaceTool, pts: Array, w: float) -> void:
	if pts.size() < 2:
		return
	var left: Array = []
	var right: Array = []
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var dir := (b - a)
		dir.y = 0.0
		if dir.length() < 0.001:
			dir = Vector3(0, 0, -1)
		dir = dir.normalized()
		var n := Vector3(-dir.z, 0, dir.x) * (w * 0.5)
		left.append(pts[i] + n)
		right.append(pts[i] - n)
	for i in pts.size() - 1:
		st.add_vertex(left[i])
		st.add_vertex(right[i])
		st.add_vertex(left[i + 1])
		st.add_vertex(left[i + 1])
		st.add_vertex(right[i])
		st.add_vertex(right[i + 1])

func _pillar(pos: Vector3, color: Color, text: String, height := 8.0) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.4
	c.bottom_radius = 0.4
	c.height = height
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.position = pos + Vector3(0, height * 0.5, 0)
	add_child(m)
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.02
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos + Vector3(0, height + 1.5, 0)
	add_child(l)

func _build_pois(radius: float) -> void:
	for m in data.get("markaz", []):
		if m.get("found", false) and m.has("station") and _near(m["station"]["x"], m["station"]["y"], radius):
			_pillar(_local(m["station"]["x"], m["station"]["y"]), Color(1, 0.8, 0), "موقف " + m["n"], 10.0)
	for s in data.get("stations", []):
		if _near(s["x"], s["y"], radius):
			_pillar(_local(s["x"], s["y"]), Color(1, 0.6, 0), s["n"], 6.0)
	for f in data.get("fuel", []):
		if _near(f["x"], f["y"], radius):
			_pillar(_local(f["x"], f["y"]), Color(0.1, 0.8, 0.2), "بنزين", 6.0)
	var n := 0
	for s in data.get("signals", []):
		if n >= 40:
			break
		if _near(s["x"], s["y"], radius):
			var tl := TrafficLight.new()
			tl.position = _local(s["x"], s["y"])
			add_child(tl)
			traffic_lights.append(tl)
			n += 1
