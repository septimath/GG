extends MultiMeshInstance3D
# Dense winter only. One stationary mound per 5 m cell, sharing the summer
# lawn's clearance masks, including the school's asphalt path.
const TILE=5.
const RADIUS=5
const WIDTH=2*RADIUS+1
const EMPTY=Transform3D(Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO),Vector3.ZERO)
var center:=Vector2i.MAX
var pending:Array[Vector2i]=[]
var residents:Dictionary={}
var shapes:Dictionary={}

func _init():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func build():
	var b=preload("res://world/batch.gd").new()
	var skirt:=PackedVector3Array()
	var shoulder:=PackedVector3Array()
	var peak:=Vector3(.16,1.,-.08)
	for i in 10:
		var v:=Vector3(cos(i*TAU*.1),0.,sin(i*TAU*.1))
		skirt.append(v*(.96+.11*sin(i*2.4))-Vector3.UP*.14)
		shoulder.append(v*(.56+.07*cos(i*2.4))+Vector3(.07,.58+.12*sin(i*1.5),0.))
	for i in 10:
		var j:=(i+1)%10
		b.tint=Color("d2e1f4")
		b.tri(skirt[i],skirt[j],shoulder[i])
		b.tint=Color("deebf9")
		b.tri(skirt[j],shoulder[j],shoulder[i])
		b.tint=Color("eef6ff")
		b.tri(shoulder[i],shoulder[j],peak)
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.94
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=b.mesh(paint)
	multimesh.instance_count=WIDTH*WIDTH
	for i in multimesh.instance_count: multimesh.set_instance_transform(i,EMPTY)
	custom_aabb=AABB(Vector3(-8300,0,-10800),Vector3(16600,480,21600))

func mound(g,key:Vector2i)->Transform3D:
	var code:=hash(key)
	var p:=(Vector2(key)+.2*Vector2.ONE+Vector2(code&255,code>>8&255)*.00235)*TILE
	if g.lawn.blocked(p,g.lawn.masks,[]) or g.city.obstacle(p) or g.city.district.clearance(p) or g.city.OtradnoyeSouth.clearance(p):
		return EMPTY
	var u:=Vector2.RIGHT.rotated(float(code>>16&255)*TAU/256.)*(.72+.08*(code>>24&7))
	var v:=Vector2(-u.y,u.x)*(.45+.05*(code>>27&7))
	var slope_x:float=(g.region.altitude(p+u)-g.region.altitude(p-u))*.5
	var slope_z:float=(g.region.altitude(p+v)-g.region.altitude(p-v))*.5
	var basis:=Basis(Vector3(u.x,slope_x,u.y),Vector3.UP*(.15+.04*(code>>30&3)),Vector3(v.x,slope_z,v.y))
	return Transform3D(basis,g.region.point(p))

# Each mound fits inside its own tile. One lookup approximates the surface
# for a soft landing without allocating any collision nodes or extra meshes.
func height(p:Vector2,ground:float)->float:
	if not visible: return ground
	var key:=Vector2i((p/TILE).floor())
	if not shapes.has(key): return ground
	var shape:Transform3D=shapes[key]
	var u:=Vector2(shape.basis.x.x,shape.basis.x.z)
	var v:=Vector2(shape.basis.z.x,shape.basis.z.z)
	var d:=p-Vector2(shape.origin.x,shape.origin.z)
	var uv:=Vector2(d.dot(u)/u.length_squared(),d.dot(v)/v.length_squared())
	var r:=uv.distance_to(Vector2(.12,-.06))
	return ground+shape.basis.y.y*maxf(0.,1.-.62*r-.53*r*r)

func follow(g):
	if g.sky.season!=4 or g.mall.active or g.ready_ms<0 or g.lift>18. or g.plane.active:
		if visible:
			hide()
			center=Vector2i.MAX
			residents.clear()
			shapes.clear()
		return
	if not multimesh: build()
	var next:=Vector2i((g.p/TILE).floor())
	if center!=next:
		pending.clear()
		if g.lawn.mask_origin.distance_squared_to(g.p)>36.: g.lawn.collect(g.city,g.p)
		# Modulo slots form a sliding square. A one-cell move only replaces
		# one far strip and doesn't change the player's immediate surroundings.
		for x in range(-RADIUS,RADIUS+1):
			for z in range(-RADIUS,RADIUS+1):
				var key:=next+Vector2i(x,z)
				if residents.get(Vector2i(posmod(key.x,WIDTH),posmod(key.y,WIDTH)))==key: continue
				pending.append(key)
		pending.sort_custom(func(a,b): return (a-next).length_squared()>(b-next).length_squared())
		center=next
		show()
	if pending.is_empty(): return
	var start:=Time.get_ticks_usec()
	while not pending.is_empty():
		var key:Vector2i=pending.pop_back()
		var place:=Vector2i(posmod(key.x,WIDTH),posmod(key.y,WIDTH))
		if residents.has(place): shapes.erase(residents[place])
		residents[place]=key
		var shape:=mound(g,key)
		if shape!=EMPTY: shapes[key]=shape
		multimesh.set_instance_transform(place.x*WIDTH+place.y,shape)
		if Time.get_ticks_usec()-start>550: break
