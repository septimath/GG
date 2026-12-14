extends RefCounted
## Three distinct western campuses of School 962, anchored to the named OSM outlines.
const F=preload("res://world/street_frame.gd")
const A24="school962-altufyevskoye24a"
const A30="school962-altufyevskoye30a"
const K13="school962-kargopolskaya13k2"
const P={
	A24:{"cell":Vector2i(-8,3),"head":[-2065.,946.3,-2053.3,946.],"n":12,"h":11.,"l":[-2051.,915.5,-2050.6,920.2],"t":[-2034.9,952.7,-2016.8,952.3],"b":[],"low_n":4,"wing":[0,1,10,11],"look":Vector2(-2017.28,919.20),"view":Vector2(-1987.6,918.6),"tall_edge":2,"ramp_dir":-1.,"color":"e0e3dc","spandrel":"739395","plinth":"343d3f","visor":"35595b","pier":"9b5646","sign":"24А"},
	A30:{"cell":Vector2i(-8,1),"head":[-2056.,436.,-2055.3,488.6],"n":16,"h":11.,"l":[-2025.5,463.8,-2025.5,458.5],"t":[-2005.7,497.7,-2006.4,429.7],"b":[-2000.4,458.1,-2006.1,458.1],"low_n":4,"wing":[0,1,2,15],"look":Vector2(-2000.4,461.8),"view":Vector2(-1972.1,461.8),"tall_edge":-1,"ramp_dir":1.,"color":"e4e2db","spandrel":"806356","plinth":"373c3a","visor":"3e494b","pier":"bf827a","sign":"30А"},
	K13:{"cell":Vector2i(-8,2),"head":[-1878.1,526.8,-1894.8,556.6],"n":12,"h":15.,"l":[-1854.9,572.4,-1842.5,579.4],"t":[-1809.7,555.,-1824.8,546.6],"b":[],"low_n":9,"wing":[],"look":Vector2(-1829.9,591.2),"view":Vector2(-1800.9,618.1),"tall_edge":0,"ramp_dir":1.,"color":"d6d9d6","spandrel":"d5b360","plinth":"333938","visor":"4c5655","pier":"c67f77","sign":"13к2"},
}
const CELLS={Vector2i(-8,3):A24,Vector2i(-8,1):A30,Vector2i(-8,2):K13}
const IVORY=Color("e6e6da")
const WINDOW=Color("5f7f85")
const YELLOW=Color("e0b142")
const SIDEWALK=Color("817d73")

static func match_poly(poly,head:Array,n:int,h:float)->bool:
	return not head.is_empty() and poly[0]==h and poly[1]==0. and poly[3].size()==1 and int(poly[3][0])==n and poly[4].slice(0,4)==head

static func points(poly)->PackedVector2Array:
	var ring:=PackedVector2Array()
	for j in range(0,poly[4].size(),2): ring.append(Vector2(poly[4][j],poly[4][j+1]))
	return ring

static func apply(id:Vector2i,b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	if not CELLS.has(id): return polys
	var name_:String=CELLS[id]
	var ref:Dictionary=P[name_]
	var main:=[]
	var low:=[]
	var tall:=[]
	var bump:=[]
	for poly in polys:
		if match_poly(poly,ref.head,ref.n,ref.h): main=poly
		elif match_poly(poly,ref.l,ref.low_n,4.): low=poly
		elif match_poly(poly,ref.t,4,ref.h): tall=poly
		elif match_poly(poly,ref.b,4,4.): bump=poly
	if main.is_empty() or low.is_empty() or tall.is_empty() or (name_==A30 and bump.is_empty()): return polys
	var r:=points(main)
	var west:=PackedVector2Array()
	for i in ref.wing: west.append(r[i])
	var link:=points(low)
	if name_==A24: link=PackedVector2Array([r[2],r[3],r[8],r[9]])
	if name_==A30: link=PackedVector2Array([r[3],r[4],r[13],r[14]])
	var y:float=region.altitude(ref.look)
	var key:="%.1f,%.1f"%[r[0].x,r[0].y]
	var tint:=Color(edits.get(key,ref.color))
	var wings:=[[points(tall),ref.h,ref.tall_edge],[link,4.,-1]]
	if not west.is_empty(): wings.append([west,ref.h,-1])
	if not bump.is_empty(): wings.append([points(bump),4.,0])
	for part in wings:
		volume(b,region,part[0],part[1],part[2],y,tint,ref,name_,distant,letters)
	entry.walls.append([[r],key,tint,ref.h])
	return polys.filter(func(poly):return poly!=main and poly!=low and poly!=tall and poly!=bump)

static func volume(b,region,ring:PackedVector2Array,h:float,door_edge:int,y:float,tint:Color,ref:Dictionary,name_:String,distant:bool,letters):
	for i in ring.size():
		var a:=ring[i-1]
		var d:=ring[i]
		var delta:=d-a
		var w:=delta.length()
		if w<.12: continue
		var mid:=(a+d)*.5
		var n:=Vector2(delta.y,-delta.x)/w
		if Geometry2D.is_point_in_polygon(mid+n*.15,ring): n=-n
		var f=F.new(b,Vector3(mid.x,y,mid.y),atan2(n.x,n.y),letters if not distant else null)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-y-.30
		var plinth:=Color(ref.plinth)
		var accent:=Color(ref.spandrel)
		f.panel(0.,(h+bottom)*.5,0.,w,h-bottom,tint,26,4.,Vector2(maxf(1.,w/3.),maxf(1.,h/3.4)))
		f.panel(0.,(bottom+.98)*.5,.044,w,.98-bottom,plinth)
		f.box(0.,h-.13,.032,w,.16,.22,tint.lightened(.076))
		var gate:=i==door_edge
		var gate_x:=clampf((ref.look-mid).dot(Vector2(f.right.x,f.right.z)),-w*.5+minf(1.5,w*.5),w*.5-minf(1.5,w*.5))
		var width:=3.7 if name_==K13 else 3.17
		var count:=maxi(1,roundi(w/width))
		var span:=w/count
		var rows:=roundi(h/3.6)
		for row in rows:
			var base_y:=(row+.46)*(h/rows)+.24
			for j in count:
				var x:=span*(j+.5-count*.5)
				if gate and absf(x-gate_x)<(5.95 if name_==K13 else 3.48) and row<(2 if name_==K13 else 1): continue
				if w<7. and not gate and (j>0 or h<6.): continue
				if name_==A30 and row==0:
					f.panel(x-span*.425,base_y,.057,.35,2.94,Color(ref.pier))
				if row>0:
					if name_==K13:
						f.panel(x+span*.31,base_y,.061,span*.20,1.21,accent)
					else:
						f.panel(x,base_y-1.02,.063,span*.64,.51,accent)
				var ww:=span*(.54 if name_==K13 else .62)
				f.box(x,base_y,.063,ww+.10,1.64,.13,IVORY)
				f.panel(x,base_y,.135,ww,1.48,WINDOW,6)
				f.box(x,base_y,.151,.061,1.51,.072,IVORY)
				f.box(x,base_y+.44,.152,ww,.059,.075,IVORY)
		if gate:
			if name_==K13: arch_entry(f,gate_x,ref)
			else: canopy_entry(f,gate_x,ref)
			if not distant: ramp_and_apron(f,gate_x,region,ref.ramp_dir,6.3 if name_==K13 else 4.6)
	b.kind=Vector2(4,0)
	b.tint=Color("686a66")
	var roof:=Geometry2D.triangulate_polygon(ring)
	for i in range(0,roof.size(),3):
		var a:=ring[roof[i]]
		var d:=ring[roof[i+1]]
		var c:=ring[roof[i+2]]
		b.tri(Vector3(a.x,y+h,a.y),Vector3(d.x,y+h,d.y),Vector3(c.x,y+h,c.y))

static func canopy_entry(f,x:float,ref:Dictionary):
	var pier:=Color(ref.pier)
	var visor:=Color(ref.visor)
	f.box(x,1.74,.49,4.64,3.48,.99,pier)
	f.panel(x,1.72,1.014,3.7,2.42,IVORY)
	for s in [-1.,1.]:
		f.panel(x+s*.88,1.71,1.056,1.46,2.17,WINDOW,6)
		f.box(x+s*.87,1.70,1.065,.078,2.18,.06,IVORY)
		f.box(x+s*2.77,1.84,2.17,.31,3.71,.35,pier)
	f.box(x,3.79,1.35,6.13,.30,2.84,visor)
	f.box(x,3.60,1.35,6.08,.095,2.80,IVORY.darkened(.07))
	f.panel(x,3.92,2.80,1.66,.45,Color("2d5282"))
	f.word(x,3.92,2.811,"ШКОЛА 962",.22,1.58,IVORY)
	for j in 5:
		var z:=1.28+j*.39
		var y:=.64-j*.131
		f.box(x,y-.08,z,5.27,.27,.49,SIDEWALK)
		f.box(x,y-.009,z+.235,5.28,.048,.064,YELLOW)

static func arch_entry(f,x:float,ref:Dictionary):
	var pier:=Color(ref.pier)
	var gray:=Color("818884")
	var visor:=Color(ref.visor)
	var span:=3.23
	var r:=1.39
	var spring:=3.79
	var top:=6.12
	f.box(x,2.07,.56,9.9,4.12,.89,pier)
	f.panel(x,2.11,1.026,2.88,3.02,WINDOW,6)
	f.box(x,top+.02,1.71,10.37,.42,3.46,visor)
	for j in 4:
		var u:=x+span*(j-1.5)
		f.box(u,1.95,3.27,.43,3.90,.73,gray)
		f.box(u,2.34,1.04,.49,4.68,.52,pier)
	for bay in [-1.,0.,1.]:
		var u:float=x+bay*span
		for i in 16:
			var a:=PI*(1.-i/16.)
			var d:=PI*(1.-(i+1)/16.)
			var x0:=u+cos(a)*r
			var x1:=u+cos(d)*r
			var y0:=spring+sin(a)*r
			var y1:=spring+sin(d)*r
			f.b.kind=Vector2(4,0)
			f.b.tint=pier
			f.b.quad(f.at(x1,y1,3.64),f.at(x0,y0,3.64),f.at(x0,top,3.64),f.at(x1,top,3.64),f.normal)
			f.b.tint=pier.darkened(.15)
			f.b.quad(f.at(x0,y0,3.64),f.at(x1,y1,3.64),f.at(x1,y1,3.05),f.at(x0,y0,3.05),Vector3.DOWN)
	f.panel(x,5.65,3.664,1.45,.44,Color("325982"))
	f.word(x,5.65,3.687,"ШКОЛА 962",.21,1.33,IVORY)
	for j in 6:
		var z:=1.53+j*.41
		var y:=.90-j*.152
		f.box(x,y-.08,z,5.11,.27,.55,SIDEWALK)
		f.box(x,y-.009,z+.26,5.12,.048,.064,YELLOW)

static func ramp_and_apron(f,x:float,region,dir:float,width:float):
	var a:Vector3=f.at(x+width*.55*dir,.56,2.46)
	var b:Vector3=f.at(x+(width*.55+5.35)*dir,0.,2.46)
	b.y=region.altitude(Vector2(b.x,b.z))+.07
	var side:Vector3=f.normal*.93
	f.b.kind=Vector2(4,0)
	f.b.tint=SIDEWALK
	if dir>0.: f.b.quad(a,a+side,b+side,b,Vector3.UP)
	else: f.b.quad(b,b+side,a+side,a,Vector3.UP)
	for offset in [Vector3.ZERO,side]:
		var rail:Vector3=offset+Vector3.UP*.83
		F.Models.limb(f.b,a+rail,b+rail,.031,.031,IVORY)
		for j in 5:
			var p:=a.lerp(b,j/4.)
			F.Models.limb(f.b,p+offset,p+rail,.025,.025,IVORY)
	for i in 7:
		var z:=2.55+i*1.65
		var q:Vector3=f.at(x-width*.5,0.,z)
		var s:Vector3=f.at(x+width*.5,0.,z)
		var t:Vector3=f.at(x+width*.5,0.,z+1.67)
		var u:Vector3=f.at(x-width*.5,0.,z+1.67)
		f.b.kind=Vector2(22,0)
		f.b.tint=SIDEWALK
		f.b.quad(region.point(Vector2(q.x,q.z),.10),region.point(Vector2(s.x,s.z),.10),region.point(Vector2(t.x,t.z),.10),region.point(Vector2(u.x,u.z),.10),Vector3.UP)
		if f.b.paving!=null: f.b.paving.append([Vector2((q.x+t.x)*.5,(q.z+t.z)*.5),Vector2(width*.5,.846),f.yaw])
