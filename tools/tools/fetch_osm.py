#!/usr/bin/env python3
"""ينزّل بيانات محافظة البحيرة من OpenStreetMap ويحوّلها لملف data/beheira.mapdata
الإحداثيات: x = شرق بالمتر، y = شمال بالمتر، نسبةً لنقطة أصل ثابتة (دمنهور تقريباً).
"""
import json, math, os, sys, time, unicodedata, urllib.request, urllib.parse

MIRRORS = ["https://overpass-api.de/api/interpreter",
           "https://overpass.kumi.systems/api/interpreter"]
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "beheira.mapdata")
OVERRIDE = os.path.join(os.path.dirname(__file__), "..", "data", "stations_override.json")
LAT0, LON0 = 31.0, 30.5
KX = 111320.0 * math.cos(math.radians(LAT0))
KY = 110574.0
AREA = 'area["name"="البحيرة"]["boundary"="administrative"]["admin_level"="4"]->.a;'
BBOX = "(30.2,29.4,31.7,31.0)"

MARKAZ = {
    "damanhur": ["دمنهور", "damanhur", "damanhour"],
    "kafr_el_dawwar": ["كفر الدوار", "kafr el dawwar", "kafr el-dawwar", "kafr ad dawwar"],
    "rashid": ["رشيد", "rashid", "rosetta"],
    "edku": ["ادكو", "edku", "idku"],
    "abu_hummus": ["ابو حمص", "abu hummus", "abu homs"],
    "abu_el_matamir": ["ابو المطامير", "abu al-matamir", "abu el matamir"],
    "delengat": ["الدلنجات", "delengat", "el delengat"],
    "mahmoudiyah": ["المحموديه", "mahmoudiyah", "el mahmoudiyah"],
    "shubrakhit": ["شبراخيت", "shubrakhit", "shabrakhit"],
    "kom_hamada": ["كوم حماده", "kom hamada", "kom hamadah"],
    "hosh_isa": ["حوش عيسي", "hosh isa", "hosh eissa"],
    "itay_el_barud": ["ايتاي البارود", "itay el barud", "etay el baroud"],
    "rahmaniya": ["الرحمانيه", "rahmaniya", "el rahmaniya"],
    "wadi_natrun": ["وادي النطرون", "wadi el natrun", "wadi natrun"],
    "badr": ["بدر", "badr"],
    "nubaria": ["النوباريه", "nubaria", "el nubaria"],
}
MAJOR = "motorway|trunk|primary|secondary|tertiary|unclassified|motorway_link|trunk_link|primary_link|secondary_link|tertiary_link"
MINOR = "residential|living_street|service"


def norm(s):
    s = unicodedata.normalize("NFKD", s or "")
    s = "".join(c for c in s if not unicodedata.combining(c))
    for a, b in (("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ة", "ه"), ("ى", "ي")):
        s = s.replace(a, b)
    return s.strip().lower()


def proj(lat, lon):
    return round((lon - LON0) * KX), round((lat - LAT0) * KY)


def overpass(query):
    last = None
    for attempt in range(4):
        for url in MIRRORS:
            try:
                data = urllib.parse.urlencode({"data": query}).encode()
                req = urllib.request.Request(url, data, headers={"User-Agent": "microbus-beheira-ci/1.0"})
                with urllib.request.urlopen(req, timeout=300) as r:
                    return json.loads(r.read().decode())
            except Exception as e:
                last = e
                print("retry", url, e, file=sys.stderr)
                time.sleep(10 * (attempt + 1))
    raise RuntimeError(last)


def simplify(pts, tol=3.0):
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        (ax, ay), (bx, by) = pts[a], pts[b]
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy) or 1e-9
        md, mi = 0, -1
        for i in range(a + 1, b):
            d = abs(dy * (pts[i][0] - ax) - dx * (pts[i][1] - ay)) / L
            if d > md:
                md, mi = d, i
        if md > tol:
            keep[mi] = True
            stack += [(a, mi), (mi, b)]
    return [p for p, k in zip(pts, keep) if k]


def way_pts(el):
    return [proj(g["lat"], g["lon"]) for g in el.get("geometry", [])]


def main():
    out = {"origin": {"lat": LAT0, "lon": LON0}, "roads": [], "places": [],
           "stations": [], "fuel": [], "signals": [], "markaz": []}

    # 1) أماكن + محطات + بنزين + إشارات (كل المحافظة)
    # استعلام الأماكن والمحطات والإشارات
    q = ('[out:json][timeout:250];' + AREA + '('
         'node["place"~"^(city|town|village)$"](area.a);'
         'node["amenity"="bus_station"](area.a);way["amenity"="bus_station"](area.a);'
         'node["amenity"="fuel"](area.a);way["amenity"="fuel"](area.a);'
         'node["highway"="traffic_signals"](area.a););out geom tags;')
    poi = overpass(q)["elements"]
    if not poi:
        print("area lookup returned nothing; falling back to bbox", file=sys.stderr)
        q = ('[out:json][timeout:250];(' +
             f'node["place"~"^(city|town|village)$"]{BBOX};'
             f'node["amenity"="bus_station"]{BBOX};way["amenity"="bus_station"]{BBOX};'
             f'node["amenity"="fuel"]{BBOX};way["amenity"="fuel"]{BBOX};'
             f'node["highway"="traffic_signals"]{BBOX};);out geom tags;')
        poi = overpass(q)["elements"]

    def center(el):
        if el["type"] == "node":
            return el["lat"], el["lon"]
        g = el.get("geometry", [])
        if not g:
            return None
        return sum(p["lat"] for p in g) / len(g), sum(p["lon"] for p in g) / len(g)

    places = []
    for el in poi:
        t = el.get("tags", {})
        c = center(el)
        if not c:
            continue
        x, y = proj(*c)
        if t.get("place"):
            nm = t.get("name:ar") or t.get("name") or t.get("name:en") or ""
            places.append({"n": nm, "en": t.get("name:en", ""), "k": t["place"], "x": x, "y": y})
        elif t.get("amenity") == "bus_station":
            out["stations"].append({"n": t.get("name:ar") or t.get("name", "موقف"), "x": x, "y": y})
        elif t.get("amenity") == "fuel":
            out["fuel"].append({"n": t.get("name:ar") or t.get("name", "محطة بنزين"), "x": x, "y": y})
        elif t.get("highway") == "traffic_signals":
            out["signals"].append({"x": x, "y": y})
    out["places"] = places

    # 2) مطابقة المراكز
    rank = {"city": 0, "town": 1, "village": 2}
    for key, names in MARKAZ.items():
        nn = [norm(n) for n in names]
        cands = [p for p in places if norm(p["n"]) in nn or norm(p["en"]) in nn]
        cands.sort(key=lambda p: rank.get(p["k"], 3))
        if cands:
            p = cands[0]
            out["markaz"].append({"key": key, "n": names[0], "x": p["x"], "y": p["y"], "found": True})
        else:
            print("MARKAZ NOT FOUND:", key, file=sys.stderr)
            out["markaz"].append({"key": key, "n": names[0], "x": 0, "y": 0, "found": False})

    # 3) موقف لكل مركز: أقرب محطة أتوبيس لحد 4 كم، وإلا موقف افتراضي في المركز
    for m in out["markaz"]:
        if not m["found"]:
            continue
        near = [s for s in out["stations"] if math.hypot(s["x"] - m["x"], s["y"] - m["y"]) < 4000]
        if near:
            s = min(near, key=lambda s: math.hypot(s["x"] - m["x"], s["y"] - m["y"]))
            m["station"] = {"x": s["x"], "y": s["y"], "virtual": False}
        else:
            m["station"] = {"x": m["x"], "y": m["y"], "virtual": True}
    if os.path.exists(OVERRIDE):
        ov = json.load(open(OVERRIDE, encoding="utf-8"))
        for m in out["markaz"]:
            if m["key"] in ov:
                m["station"] = {"x": ov[m["key"]]["x"], "y": ov[m["key"]]["y"], "virtual": False}

    # 4) الطرق الرئيسية في كل المحافظة
    q = ('[out:json][timeout:280];' + AREA +
         f'way["highway"~"^({MAJOR})$"](area.a);out geom tags;')
    roads = overpass(q)["elements"]
    if not roads:
        q = f'[out:json][timeout:280];way["highway"~"^({MAJOR})$"]{BBOX};out geom tags;'
        roads = overpass(q)["elements"]
    seen = set()

    def add_roads(els):
        for el in els:
            if el["type"] != "way" or el["id"] in seen:
                continue
            seen.add(el["id"])
            t = el.get("tags", {})
            pts = simplify(way_pts(el))
            if len(pts) >= 2:
                out["roads"].append({"c": t["highway"].replace("_link", ""),
                                     "n": t.get("name:ar") or t.get("name", ""),
                                     "p": [list(p) for p in pts]})
    add_roads(roads)

    # 5) شوارع داخلية 3 كم حوالين كل مركز
    for m in out["markaz"]:
        if not m["found"]:
            continue
        lat = LAT0 + m["y"] / KY
        lon = LON0 + m["x"] / KX
        q = (f'[out:json][timeout:120];way["highway"~"^({MINOR})$"]'
             f'(around:3000,{lat:.5f},{lon:.5f});out geom tags;')
        try:
            add_roads(overpass(q)["elements"])
        except Exception as e:
            print("minor roads failed for", m["key"], e, file=sys.stderr)
        time.sleep(2)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, separators=(",", ":"))
    print("roads", len(out["roads"]), "stations", len(out["stations"]),
          "fuel", len(out["fuel"]), "signals", len(out["signals"]),
          "markaz found", sum(m["found"] for m in out["markaz"]), "/", len(out["markaz"]))
    print("size MB", round(os.path.getsize(OUT) / 1e6, 2))


if __name__ == "__main__":
    main()
