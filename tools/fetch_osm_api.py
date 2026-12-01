#!/usr/bin/env python3
"""ينزّل خريطة حوالين دمنهور من OSM API (بلاطات صغيرة) ويكتب data/beheira.mapdata.
نفس صيغة fetch_osm.py. الاستخدام: python3 tools/fetch_osm_api.py [نصف_القطر_كم]"""
import json, math, os, sys, time, urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
LAT0, LON0 = 31.0, 30.5
KX = 111320.0 * math.cos(math.radians(LAT0)); KY = 110574.0
CLAT, CLON = 31.0375, 30.4711  # مركز دمنهور
R = float(sys.argv[1]) if len(sys.argv) > 1 else 5.0
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "beheira.mapdata")
POI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "poi_markaz.json")
KEEP = {"motorway","trunk","primary","secondary","tertiary","unclassified","residential","living_street","service",
        "motorway_link","trunk_link","primary_link","secondary_link","tertiary_link"}
def proj(lat, lon): return round((lon-LON0)*KX), round((lat-LAT0)*KY)
def get(b):
    url = "https://api.openstreetmap.org/api/0.6/map?bbox=%.5f,%.5f,%.5f,%.5f" % b
    for a in range(6):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "microbus-beheira/1.0"})
            return urllib.request.urlopen(req, timeout=60).read()
        except Exception as e:
            print("retry", b, e, file=sys.stderr); time.sleep(5*(a+1))
    return None
def simplify(pts, tol=3.0):
    if len(pts) < 3: return pts
    keep=[False]*len(pts); keep[0]=keep[-1]=True; st=[(0,len(pts)-1)]
    while st:
        a,b=st.pop(); (ax,ay),(bx,by)=pts[a],pts[b]; dx,dy=bx-ax,by-ay; L=math.hypot(dx,dy) or 1e-9
        md,mi=0,-1
        for i in range(a+1,b):
            d=abs(dy*(pts[i][0]-ax)-dx*(pts[i][1]-ay))/L
            if d>md: md,mi=d,i
        if md>tol: keep[mi]=True; st+=[(a,mi),(mi,b)]
    return [p for p,k in zip(pts,keep) if k]
def main():
    dlat = R*1000/KY; dlon = R*1000/(111320*math.cos(math.radians(CLAT)))
    s=0.02; tiles=[]
    la=CLAT-dlat
    while la < CLAT+dlat:
        lo=CLON-dlon
        while lo < CLON+dlon:
            tiles.append((lo, la, lo+s, la+s)); lo+=s
        la+=s
    with ThreadPoolExecutor(max_workers=3) as ex: res=list(ex.map(get, tiles))
    roads={}; stations=[]; fuel=[]; signals=[]; seen=set()
    for xmlb in res:
        if not xmlb: continue
        root=ET.fromstring(xmlb); nodes={}
        for n in root.iter("node"):
            nodes[n.get("id")]=(float(n.get("lat")),float(n.get("lon")))
            t={x.get("k"):x.get("v") for x in n.findall("tag")}
            if n.get("id") in seen: continue
            seen.add(n.get("id")); x,y=proj(*nodes[n.get("id")])
            if t.get("highway")=="traffic_signals": signals.append({"x":x,"y":y})
            elif t.get("amenity")=="fuel": fuel.append({"n":t.get("name:ar") or t.get("name","محطة بنزين"),"x":x,"y":y})
            elif t.get("amenity")=="bus_station": stations.append({"n":t.get("name:ar") or t.get("name","موقف"),"x":x,"y":y})
        for w in root.iter("way"):
            wid=w.get("id")
            if wid in roads: continue
            t={x.get("k"):x.get("v") for x in w.findall("tag")}
            if t.get("highway") not in KEEP: continue
            pts=[proj(*nodes[r.get("ref")]) for r in w.findall("nd") if r.get("ref") in nodes]
            pts=simplify(pts)
            if len(pts)>=2:
                roads[wid]={"c":t["highway"].replace("_link",""),"n":"","p":[list(p) for p in pts]}
    mk=json.load(open(POI,encoding="utf-8"))
    cx,cy=proj(CLAT,CLON)
    for m in mk:
        if m["key"]=="damanhur":
            m["x"],m["y"]=cx,cy; m["station"]={"x":cx,"y":cy,"virtual":True}
    out={"origin":{"lat":LAT0,"lon":LON0},"roads":list(roads.values()),"places":[],"stations":stations,"fuel":fuel,"signals":signals,"markaz":mk}
    os.makedirs(os.path.dirname(OUT),exist_ok=True)
    json.dump(out,open(OUT,"w",encoding="utf-8"),ensure_ascii=False,separators=(",",":"))
    print("roads",len(roads),"stations",len(stations),"fuel",len(fuel),"signals",len(signals),"MB",round(os.path.getsize(OUT)/1e6,2))
main()
