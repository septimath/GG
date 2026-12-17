extends RefCounted
## Local parking approaches observed from the courtyard and overhead.
## These are support-free colour surfaces over the existing land/road geometry.
const Batch=preload("res://world/batch.gd")
const C26=Vector2i(-4,4)
const C24=Vector2i(-3,3)
const C20=Vector2i(-4,3)
const ISLAND=Vector2(-785.65,862.9)
const ASPHALT=Color("777a75")

static func build(d,id:Vector2i,entry):
	if id!=C26 and id!=C24 and id!=C20:return
	var b:=Batch.new()
	if id==C26:
		# Long southern row, then short return; do not pave the sports court.
		strip(d,b,Vector2(-790.2,1049.8),Vector2(-768.7,1063.2),-6.5,1.1,.19,11.6,10.25)
		strip(d,b,Vector2(-783.4,1039.1),Vector2(-790.2,1049.8),.30,1.26,.19,10.7,11.8,.088)
	elif id==C24:
		# West parking pocket; keep the grass next to the blue doors.
		strip(d,b,Vector2(-755.6,984.5),Vector2(-758.7,990.5),-1.65,9.7,.43,6.91,7.38)
		# 20к3с1: measured shoulders against the three existing service lines.
		# Leave the planted central island and north path intact.
		strip(d,b,Vector2(-644.7,930.2),Vector2(-690.3,905.4),2.8,-3.15,1.5,3.10,3.58,.077)
		strip(d,b,Vector2(-695.7,915.8),Vector2(-650.4,940.6),1.8,-1.15,1.5,4.78,5.39,.077)
		strip(d,b,Vector2(-650.4,940.6),Vector2(-644.7,930.2),-.2,-.72,1.5,4.45,3.48,.078)
	else:
		strip(d,b,Vector2(-791.2,853.8),Vector2(-770.4,864.9),-3.3,1.9,.13,9.45,10.80)
		tree_island(d,b)
	var node:MeshInstance3D=b.attach(entry.node,d.mat)
	if node:
		node.name="SurveyedCourtyardPaving"
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func strip(d,b:Batch,a:Vector2,z:Vector2,start:float,tail:float,near:float,deep0:float,deep1:float,height:=.077):
	var run:=(z-a).normalized()
	var out:=Vector2(-run.y,run.x)
	var length:=a.distance_to(z)+tail-start
	var rows:=ceili(length/2.7)
	for i in rows:
		var t:=float(i)/rows
		var u:=float(i+1)/rows
		var x0:=start+length*t
		var x1:=start+length*u
		var edge0:=lerpf(deep0,deep1,t)
		var edge1:=lerpf(deep0,deep1,u)
		var cols:=ceili(maxf(edge0-near,edge1-near)/2.6)
		var end:=minf(edge0,edge1)
		d.paved.append([a+run*(x0+x1)*.5+out*(near+end)*.5,
			Vector2((x1-x0)*.5,(end-near)*.5),-run.angle()])
		for k in cols:
			var v:=float(k)/cols
			var w:=float(k+1)/cols
			var n0:=lerpf(near,edge0,v)
			var n1:=lerpf(near,edge1,v)
			var f0:=lerpf(near,edge0,w)
			var f1:=lerpf(near,edge1,w)
			b.kind=Vector2(1,4)
			b.tint=ASPHALT
			b.quad(d.region.point(a+run*x0+out*n0,height),d.region.point(a+run*x1+out*n1,height),
				d.region.point(a+run*x1+out*f1,height),d.region.point(a+run*x0+out*f0,height),Vector3.UP,
				Vector2(.46,n0),Vector2(.46,f1))

static func tree_island(d,b:Batch):
	const N:=24
	const OUT:=1.56
	const IN:=1.40
	var center:Vector3=d.region.point(ISLAND,.179)
	for i in N:
		var a:=Vector2.RIGHT.rotated(TAU*i/N)
		var z:=Vector2.RIGHT.rotated(TAU*(i+1)/N)
		var q:Vector3=d.region.point(ISLAND+a*OUT,.198)
		var r:Vector3=d.region.point(ISLAND+z*OUT,.198)
		var si:Vector3=d.region.point(ISLAND+a*IN,.203)
		var sj:Vector3=d.region.point(ISLAND+z*IN,.203)
		b.kind=Vector2(4,0)
		b.tint=Color("656962")
		b.quad(q-Vector3.UP*.136,r-Vector3.UP*.136,r,q,Vector3(a.x+z.x,0.,a.y+z.y).normalized())
		b.tint=Color("9c9f93").darkened(float(i%3)*.015)
		b.quad(q,r,sj,si,Vector3.UP)
		b.tint=Color("685a48").lightened(float(i%5)*.014)
		b.tri(center,si-Vector3.UP*.024,sj-Vector3.UP*.024)
