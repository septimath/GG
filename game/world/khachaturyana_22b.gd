extends RefCounted
## Address-only brick house, not the similarly numbered chapel.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,3)
const KEY="-820.0,938.3"
const RING=[-820.0,938.3,-827.3,951.3,-830.7,949.7,-835.0,957.4,-818.3,967.1,-813.6,958.4,-817.0,956.4,-810.9,944.6,-807.6,947.0,-801.9,937.3,-835.4,917.8,-840.4,926.9]
const BRICK=Color("a26749")
const PIERS=Color("823f35")
const TILE=Color("9b5144")
const FRAME=Color("45342e")
const GLAZING=Color("586064")
const SILLS=Color("746253")
const EAVE=4.93
const H=8.0
const FLOOR_NORMAL_MIN=preload("res://world/walk_surface.gd").MIN_SLOPE

static func matches(p)->bool:
	if p[0]!=H or p[1]!=0 or p[3].size()!=1 or p[3][0]!=12 or p[4].size()!=RING.size():return false
	for j in RING.size():
		if not is_equal_approx(p[4][j],RING[j]):return false
	return true

static func build(b,entry,ring:PackedVector2Array,p,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude(ring[0])
	var brick:=Color(edits.get(key,BRICK))
	entry.walls.append([[ring],key,brick,H])
	for j in ring.size():
		var a:=ring[j]
		var d:=ring[(j+1)%ring.size()]
		var normal:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var mid:=(a+d)*.5
		var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(normal.x,normal.y),letters)
		var low:float=minf(base,minf(region.altitude(a),region.altitude(d)))-base-.38
		var w:=a.distance_to(d)
		var h:=EAVE
		f.panel(0.,(h+low)*.5,0.,w,h-low,brick,8,1.,Vector2(w,h-low))
		f.panel(0.,(.31+low)*.5,.022,w,.31-low,PIERS.darkened(.27))
		f.box(0.,h-.079,.058,w+.047,.156,.196,FRAME)
		for x in [-w*.5+.09,w*.5-.09]:
			f.box(float(x),(h+.19)*.5,.052,.168,h-.19,.153,PIERS)
		match j:
			9: windows(f,w,8,[2,5],distant)
			8: windows(f,w,2,[],distant)
			7,6: windows(f,w,1,[0] if j==6 else [],distant)
			_: pass
		if j==8 and not distant:
			f.plate(-w*.35,3.32,.074,"22Б")
	# Cover the modest interstitial roof separately; sloped masses preserve the ring.
	b.kind=Vector2(4,0)
	b.tint=TILE.darkened(.21)
	for i in range(0,p[5].size(),3):
		b.tri(point(ring[p[5][i]],base+EAVE),point(ring[p[5][i+1]],base+EAVE),point(ring[p[5][i+2]],base+EAVE))
	roof(b,base,[ring[9],ring[10],ring[11],ring[8]],H,.16,true,distant)
	roof(b,base,[ring[3],ring[4],ring[5],ring[2]],7.74,.17,false,distant)
	# Lower connector silhouette; its obscured back wall is deliberately plain.
	roof(b,base,[ring[0],ring[1],ring[6],ring[7]],6.76,.24,false,distant)
	return true

static func windows(f,w:float,n:int,entries:Array,distant:bool):
	var step:=w/n
	for i in n:
		var x:=(float(i)+.5)*step-w*.5
		if i>0:f.box(x-step*.5,2.69,.060,.124,4.92,.174,PIERS)
		window(f,x,3.676,clampf(step*.50,1.,2.11),1.29,distant)
		if not entries.has(i):
			window(f,x,1.435,clampf(step*.48,1.,1.96),1.25,distant)
		else:
			f.panel(x,1.13,.080,1.05,2.17,FRAME)
			f.panel(x,1.10,.101,.84,1.99,PIERS.darkened(.22))
			f.box(x,.094,.249,1.17,.177,.48,SILLS)
			hood(f,x,distant)

static func window(f,x:float,y:float,w:float,h:float,distant:bool):
	f.panel(x,y,.066,w+.146,h+.155,PIERS.darkened(.32))
	f.panel(x,y,.081,w,h,FRAME)
	f.panel(x,y,.099,w-.14,h-.143,GLAZING,6)
	f.box(x,y-h*.5,.151,w+.19,.088,.237,SILLS)
	if not distant:
		f.panel(x,y,.114,.074,h-.13,FRAME.darkened(.17))
		f.box(x,y+h*.5+.026,.107,w+.11,.10,.192,FRAME)

static func hood(f,x:float,distant:bool):
	var a:Vector3=f.at(x-.731,2.297,.781)
	var c:Vector3=f.at(x+.731,2.297,.781)
	var r:Vector3=f.at(x,2.79,.77)
	var top:Vector3=f.at(x,2.88,.08)
	face(f.b,a,f.at(x-.731,2.297,.05),top,r,1.04,.85)
	face(f.b,r,top,f.at(x+.731,2.297,.05),c,1.04,.85)
	if not distant:
		f.box(x-.58,2.21,.207,.07,.23,.31,PIERS)
		f.box(x+.58,2.21,.207,.07,.23,.31,PIERS)

static func point(a:Vector2,h:float)->Vector3:
	return Vector3(a.x,h,a.y)

static func face(b,a:Vector3,d:Vector3,e:Vector3,c:Vector3,w:float,s:float,roof_steep:=false):
	var n:=(c-a).cross(d-a).normalized()
	b.kind=Vector2(8,2)
	b.tint=TILE
	if roof_steep and b.support and absf(n.y)<FLOOR_NORMAL_MIN:
		# Register these exact rendered triangles instead of the flat cap beneath.
		var physical:PackedVector3Array=PackedVector3Array([a,d,e,a,e,c])
		b.support.faces.append_array(physical)
	if n.y>=0.:
		b.quad(a,d,e,c,n,Vector2.ZERO,Vector2(w,s))
	else:
		b.quad(d,a,c,e,-n,Vector2.ZERO,Vector2(w,s))

static func roof(b,base:float,quad:Array,top:float,t:float,skylights:bool,distant:bool):
	var a:=point(quad[0],base+EAVE)
	var d:=point(quad[1],base+EAVE)
	var e:=point(quad[2],base+EAVE)
	var c:=point(quad[3],base+EAVE)
	var m:=a.lerp(c,.5)
	var k:=d.lerp(e,.5)
	var r0:=m.lerp(k,t)
	var r1:=k.lerp(m,t)
	r0.y=base+top
	r1.y=base+top
	# The panorama shows high, steep lower flanks and a broad shallow crown.
	# Keep the measured game envelope; only the distribution of pitch changes.
	var middle:float=lerpf(base+EAVE,base+top,.86)
	var a1:=a.lerp(r0,.37)
	var d1:=d.lerp(r1,.37)
	var e1:=e.lerp(r1,.37)
	var c1:=c.lerp(r0,.37)
	a1.y=middle
	d1.y=middle
	e1.y=middle
	c1.y=middle
	var u0:=r0.lerp(r1,.018)
	var u1:=r1.lerp(r0,.018)
	face(b,a,d,d1,a1,a.distance_to(d),a.distance_to(a1),true)
	face(b,e,c,c1,e1,e.distance_to(c),e.distance_to(e1),true)
	face(b,c,a,a1,c1,c.distance_to(a),a.distance_to(a1),true)
	face(b,d,e,e1,d1,d.distance_to(e),d.distance_to(d1),true)
	face(b,a1,d1,u1,u0,a1.distance_to(d1),a1.distance_to(u0))
	face(b,e1,c1,u0,u1,e1.distance_to(c1),c1.distance_to(u0))
	b.kind=Vector2(8,2)
	b.tint=TILE.darkened(.058)
	b.tri(a1,u0,c1)
	b.tri(d1,e1,u1)
	if not skylights:return
	var nv:=(a1-a).cross(d-a).normalized()
	if nv.y<0.:nv=-nv
	for j in 7:
		var u:=.135+float(j)*.119
		for k0 in (1 if distant else 2):
			var border:=k0==0 and not distant
			var du:=.021 if distant else (.021 if border else .017)
			var lo:=.245 if border else .268
			var hi:=.804 if border else .782
			var off:=nv*(.043+float(k0)*.014)
			var l:=a.lerp(d,u-du)
			var rr:=a.lerp(d,u+du)
			var tl:=a1.lerp(d1,u-du)
			var tr:=a1.lerp(d1,u+du)
			var p0:=l.lerp(tl,lo)+off
			var p1:=rr.lerp(tr,lo)+off
			var p2:=rr.lerp(tr,hi)+off
			var p3:=l.lerp(tl,hi)+off
			b.kind=Vector2(4 if border else 6,0)
			b.tint=FRAME if border else GLAZING.lightened(.098)
			if (p3-p0).cross(p1-p0).dot(nv)>0.:
				b.quad(p0,p1,p2,p3,nv)
			else:
				b.quad(p1,p0,p3,p2,nv)
