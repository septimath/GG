extends RefCounted
# Identical constant-gravity solver for a dry run and the released ball. All
# inputs are in world metres, including the school trace and furniture tops.
const Deck=preload("res://world/walk_surface.gd")
const RADIUS=.075
const SPEED=17.8
const GRAVITY=Vector3(0.,-9.8,0.)
const STEP=1./60.
var point:Vector3
var velocity:Vector3
var entered:=false
var settled:=false
var age:=0.
var mesh:MeshInstance3D

func _init(g):
	var basis:=Basis.from_euler(Vector3(g.pitch,g.yaw,0.))
	point=g.avatar.position+Vector3.UP*(g.stance.eye()-.07)+basis.x*.192-basis.z*.41
	velocity=-basis.z*SPEED

func trace(g,a:Vector3,b:Vector3)->Dictionary:
	var impact:Dictionary=g.school.trace(a,b,RADIUS)
	if impact or entered: return impact
	var p:=Vector2(b.x,b.z)
	var base:float=g.region.altitude(p)
	var h:=b.y-base
	var wall=g.city.obstacle(p,h<2.8)
	if (wall and wall[3]>0. and h<wall[3]+RADIUS) or (h<1.6 and g.drivetrain.occupies(g,p,RADIUS)):
		var top:float=base+(wall[3] if wall else 1.6)+RADIUS
		if a.y>=top: return {"point":Vector3(b.x,top,b.z),"normal":Vector3.UP}
		var normal:=Vector3(a.x-b.x,0.,a.z-b.z).normalized()
		return {"point":a,"normal":normal if normal!=Vector3.ZERO else Vector3.UP}
	if b.y>a.y: return {}
	# Only consult the existing support BVH near terrain. A snowball never
	# creates a physics body, even on an elevated pavement.
	if h<.5:
		var terrain:float=g.winter.drifts.height(p,base+.016)
		var floor_y:=maxf(terrain,Deck.level(g.city,p,base,a.y+RADIUS))+RADIUS
		if b.y<=floor_y: return {"point":Vector3(b.x,floor_y,b.z),"normal":Vector3.UP}
	return {}

func advance(g,dt:float,party=null)->bool:
	var next:=point+(velocity+GRAVITY*(dt*.5))*dt
	var hit:=trace(g,point,next)
	velocity+=GRAVITY*dt
	if hit.get("window",false):
		if not entered and party: party.burst(g)
		entered=true
	elif hit:
		point=hit.point
		var normal:Vector3=hit.normal
		# Snow deforms on impact. Preserve a glancing deflection on vertical
		# surfaces, then let it sink onto a desk or the floor under gravity.
		if normal.y>.6:
			velocity=Vector3.ZERO
			settled=true
		else:
			point+=normal*.003
			velocity=velocity.bounce(normal)*.19
		return true
	point=next
	return false

func tick(g,dt:float,party)->bool:
	age+=dt
	if not settled:
		while dt>0.:
			var step:=minf(STEP,dt)
			advance(g,step,party)
			dt-=step
			if settled: break
		mesh.position=point
		if settled:
			mesh.scale.y=.88
			mesh.position.y-=RADIUS*.12
	var lifetime:=48. if entered else 7.
	if age>=lifetime:
		mesh.queue_free()
		return false
	if age>lifetime-.55:
		mesh.scale=Vector3(1.,.88,1.)*((lifetime-age)/.55)
		mesh.position.y=point.y-RADIUS*(1.-mesh.scale.y)
	return true
