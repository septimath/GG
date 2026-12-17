extends RefCounted
## The surveyed through-opening under the 44 m apartment slab at no. 26.
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,3)
const KEY="-571.4,1040.1"
const RING=[-571.4,1040.1,-565.7,1030.1,-702.7,953.0,-708.4,963.1]
const H=44.
const SOFFIT=3.20
const HALF_SPAN=2.49
const NW_N=Vector2(-702.7,953.0)
const SE_N=Vector2(-565.7,1030.1)
const NW_S=Vector2(-708.4,963.1)
const SE_S=Vector2(-571.4,1040.1)
const ALONG=Vector2(.87182,.48983)
const N=NW_N+ALONG*108.10
const S=NW_S+ALONG*109.25
const TILE=Color("c8c4b4")
const PLINTH=Color("823b33")
const LIME=Color("a59757")
const JAMB=Color("a5a396")
const ASPHALT=Color("747571")
const VEST_CENTER=N-ALONG*18.4
const VEST_WIDTH=5.45
const VEST_DEPTH=2.18
const AQUA=Color("569592")
const STEEL=Color("777e83")
const FLASHING=Color("849499")

static func matches(p:Array)->bool:
	if p[0]!=H or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func frame(b,a:Vector2,c:Vector2,origin:float,out:Vector2)->Frame:
	var mid:=(a+c)*.5
	return Frame.new(b,Vector3(mid.x,origin,mid.y),atan2(out.x,out.y))

static func face(b,region,a:Vector2,c:Vector2,datum:float,out:Vector2,tile:Color,opening:=false,far:=false):
	var f:=frame(b,a,c,datum,out)
	var lo:=minf(float(region.altitude(a)),float(region.altitude(c)))-datum-.39
	var w:=a.distance_to(c)
	if opening:
		f.panel(0.,(H+SOFFIT)*.5,0.,w,H-SOFFIT,tile,26,3.,Vector2(2.,13.))
		f.box(0.,SOFFIT+.22,.071,w+.05,.43,.22,JAMB)
	else:
		f.panel(0.,(H+SOFFIT)*.5,0.,w,H-SOFFIT,tile,26,3. if w>14. else 4.,Vector2(maxf(1.,roundf(w/3.09)),13.))
		f.panel(0.,(SOFFIT+.78)*.5,0.,w,SOFFIT-.78,tile,26,3. if w>14. else 4.,Vector2(maxf(1.,roundf(w/3.09)),1.))
		f.panel(0.,(.78+lo)*.5,0.,w,.78-lo,PLINTH)
		# Restrained yellow tile panels on the lower facade, visible with winter foliage.
		if w>20.:
			var rows:=maxi(1,roundi(w/22.))
			for j in rows:
				var x:=w*((float(j)+.5)/rows-.5)
				f.panel(x,(SOFFIT+.78)*.5,.018,2.94,SOFFIT-.78,LIME,26,3.,Vector2(1.,1.))
				if not far:
					f.box(x,3.63,.18,3.10,.14,.36,tile.darkened(.13))
	f.box(0.,H-.141,.045,w+.04,.233,.161,tile.darkened(.09))

static func inside(b,region,a:Vector2,c:Vector2,datum:float,out:Vector2):
	var f:=frame(b,a,c,datum,out)
	var lo:=minf(float(region.altitude(a)),float(region.altitude(c)))-datum-.20
	f.panel(0.,(SOFFIT+lo)*.5,0.,a.distance_to(c),SOFFIT-lo,JAMB)
	f.panel(0.,(.72+lo)*.5,.012,a.distance_to(c),.72-lo,PLINTH.darkened(.11))

static func v(p:Vector2,h:float)->Vector3:
	return Vector3(p.x,h,p.y)

static func vest_pt(f:Frame,x:float,z:float)->Vector2:
	var q:=f.at(x,0.,z)
	return Vector2(q.x,q.z)

static func vestibule(b,entry,region,out:Vector2,tile:Color,far:bool):
	var datum:float=region.altitude(VEST_CENTER+out*(VEST_DEPTH+1.))
	var f:=Frame.new(b,v(VEST_CENTER,datum),atan2(out.x,out.y))
	var w:=VEST_WIDTH
	var d:=VEST_DEPTH
	var h:=w*.5
	# White masonry return/carmine base. Turquoise is only on the
	# photographed front, below the four large tinted transom panels.
	f.box(0.,1.35,(d-.14)*.5,w,3.24,d+.14,tile)
	f.box(0.,.005,d*.5,w+.014,.62,d+.016,PLINTH)
	f.panel(0.,1.21,d+.015,w-.18,1.89,AQUA)
	f.panel(0.,2.52,d+.02,w-.26,.73,Color("c4c9c0"))
	for i in 4:
		var width:=(w-.33)/4.
		f.panel((float(i)-1.5)*width,2.52,d+.026,width-.068,.633,Color("3c5050"))
	# Closed metal entrance only; no unverified interior.
	f.panel(-1.63,1.30,d+.035,1.46,1.93,Color("4b3930"))
	f.box(0.,3.15,d*.5+.10,w+.22,.34,d+.39,FLASHING)
	f.box(0.,3.337,d*.5+.10,w+.30,.049,d+.47,Color("404649"))
	entry.walls.append([[PackedVector2Array([vest_pt(f,-h,0.),vest_pt(f,h,0.),
		vest_pt(f,h,d),vest_pt(f,-h,d)])],KEY,tile,3.36])
	if far:
		f.box(0.,.21,d+.34,w,.33,.71,Color("8c8880"))
		return
	for i in 48:
		f.panel((float(i)-23.5)*.115,3.15,d+.305,.019,.268,FLASHING.lightened(.11))
	f.box(-1.13,1.30,d+.057,.055,.16,.049,Color("a29a89"))
	f.panel(-.50,1.40,d+.033,.38,.51,Color("5a4230"))
	f.panel(-.50,1.40,d+.038,.32,.45,Color("a79272"))
	f.box(0.,.23,d+.50,w,.32,1.03,Color("918d83"))
	var rise:=.39
	for i in 3:
		var y:=(2.0-i)*.105+.08
		var z:=d+1.15+.29*i
		f.box(-1.28,y-.10,z,2.68,.20,.295,Color("8e8b81"))
		f.panel(-1.28,y+.004,z+.151,2.63,.038,Color("a98c45"))
	var a:= -.03
	var c:= 2.89
	var n:= d+1.02
	var e:= d+1.96
	var low:float=region.altitude(vest_pt(f,c,e))-datum+.067
	b.kind=Vector2(4,0)
	b.tint=Color("7d6b59")
	var aa:=f.at(a,rise,n)
	var ae:=f.at(a,rise,e)
	var ca:=f.at(c,low,n)
	var ce:=f.at(c,low,e)
	b.quad(aa,ca,ce,ae,(ae-aa).cross(ca-aa).normalized())
	for z in [n,e]:
		f.tube(Vector3(a,rise+.81,z),Vector3(c,low+.81,z),.023,STEEL)
		f.tube(Vector3(a,rise+.47,z),Vector3(c,low+.47,z),.016,STEEL)
		for i in 3:
			var t:=float(i)*.5
			var x:=lerpf(a,c,t)
			var y:=lerpf(rise,low,t)
			f.tube(Vector3(x,y-.035,z),Vector3(x,y+.81,z),.023,STEEL)
	for x in [-2.57,-.045]:
		f.tube(Vector3(x,1.17,d+.98),Vector3(x,.89,d+1.85),.026,STEEL)
		f.tube(Vector3(x,.09,d+1.85),Vector3(x,.89,d+1.85),.023,STEEL)
		f.tube(Vector3(x,rise,d+.98),Vector3(x,1.17,d+.98),.023,STEEL)
	# One bench against the photographed wall, not a copy at every entrance.
	for x in [.91,2.03]:
		f.box(x,.215,d+.32,.07,.43,.38,STEEL)
		f.box(x,.60,d+.19,.058,.51,.053,STEEL)
	f.box(1.47,.459,d+.34,1.45,.051,.38,Color("997751"))
	for y in [.61,.73]:
		f.box(1.47,y,d+.192,1.43,.078,.049,Color("a88656"))
	b.seat_line(f.at(1.47,.485,d+.34),f.yaw+PI,2,.63)

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var datum:float=maxf(region.altitude(N),region.altitude(S))
	var tile:=Color(edits.get(KEY,TILE.to_html(false)))
	var nl:=N-ALONG*HALF_SPAN
	var nr:=N+ALONG*HALF_SPAN
	var sl:=S-ALONG*HALF_SPAN
	var sr:=S+ALONG*HALF_SPAN
	var norm:=Vector2(ALONG.y,-ALONG.x)
	for side in [[NW_N,nl,nr,SE_N,norm],[NW_S,sl,sr,SE_S,-norm]]:
		face(b,region,side[0],side[1],datum,side[4],tile,false,far)
		face(b,region,side[1],side[2],datum,side[4],tile,true,far)
		face(b,region,side[2],side[3],datum,side[4],tile,false,far)
	face(b,region,NW_N,NW_S,datum,-ALONG,tile,false,far)
	face(b,region,SE_N,SE_S,datum,ALONG,tile,false,far)
	inside(b,region,nl,sl,datum,ALONG)
	inside(b,region,nr,sr,datum,-ALONG)

	b.kind=Vector2(4,0)
	b.tint=JAMB.darkened(.13)
	b.quad(v(nl,datum+SOFFIT),v(sl,datum+SOFFIT),v(sr,datum+SOFFIT),v(nr,datum+SOFFIT),Vector3.DOWN)
	b.tint=Color("636664")
	b.quad(v(NW_N,datum+H),v(SE_N,datum+H),v(SE_S,datum+H),v(NW_S,datum+H),Vector3.UP)
	entry.walls.append([[PackedVector2Array([NW_N,nl,sl,NW_S])],KEY,tile,H])
	entry.walls.append([[PackedVector2Array([nr,SE_N,SE_S,sr])],KEY,tile,H])
	vestibule(b,entry,region,norm,tile,far)

	if not far:
		var turn_n:=N.lerp(Vector2(-606.,999.5),.91)
		var turn_s:=S.lerp(Vector2(-618.6,1028.1),.90)
		# Only the surveyed local floor and paved approaches. No graph edits.
		var route:=[turn_n,N,S,turn_s]
		for j in range(route.size()-1):
			var a:Vector2=route[j]
			var c:Vector2=route[j+1]
			var rows:=ceili(a.distance_to(c)/1.5)
			b.kind=Vector2(1,4)
			b.tint=ASPHALT
			for i in rows:
				var first:=a.lerp(c,float(i)/rows)
				var next:=a.lerp(c,float(i+1)/rows)
				var reach:=ALONG*2.15
				b.quad(region.point(first-reach,.067),region.point(first+reach,.067),region.point(next+reach,.067),
					region.point(next-reach,.067),Vector3.UP,Vector2(-2.15,first.dot(norm)),Vector2(2.15,next.dot(norm)))
	return true
