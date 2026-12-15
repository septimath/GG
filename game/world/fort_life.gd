extends RefCounted
## Give some visitors seated, service or inter-floor itineraries while
## respecting the same global crowd budget (including zero).
const Person=preload("res://art/person.gd")
const RIDERS=[6,8,20,22]
const DINERS=[5,9,14,17,29,33,37,41,45,49,51,54]
const STAFF=[11,15,18,24,27,30,32,35,39,43,46,50,52,55]

static func assign(m,person,i):
	var body=person.body
	person.role="walk"
	if i in RIDERS:
		var k=RIDERS.find(i)
		person.role="ride"
		person.bank=1 if k%2==0 else -1
		person.leg=0
		person.level=0 if k==0 or k==3 else 1
		person.pos=station(person,true)
		person.trip=0.
		person.pause=.57*k
		body.rotation.y=person.bank*(1-2*person.level)*PI*.5
	elif i in DINERS:
		var k=DINERS.find(i)
		if k>=m.seats.size(): return
		var chair=m.seats[k]
		if m.reserved_level==1 and m.reserved.distance_squared_to(chair[0])<.34: return
		person.role="eat"
		person.level=1
		person.pos=chair[0]
		body.rotation.y=chair[1]
		body.scale=Vector3.ONE
	elif i in STAFF:
		var k=STAFF.find(i)
		if k>=m.counters.size(): return
		var register=m.counters[k]
		person.role="serve"
		person.pos=register[0]
		person.level=register[1]
		body.rotation.y=register[2]
	else: return
	body.position=Vector3(person.pos.x,person.level*m.H+.03,person.pos.y)
	Person.drive(body,person.phase,0.)
	body.material_override.set_shader_parameter("sitting",1. if person.role=="eat" else 0.)
	body.material_override.set_shader_parameter("serving",1. if person.role=="serve" else 0.)

static func station(person,depart):
	var upper=person.level==1
	var x=16.8 if upper else 35.2
	var z=-18.4 if upper==depart else -16.
	return Vector2(x*person.bank,z)

# A visitor walks away from the landing, through the gallery on that
# floor, before joining the opposite belt. No jump between floor levels.
static func transit(m,person,dt):
	var sign_=1-2*person.level
	var body=person.body
	if person.leg==0:
		var dt_path=dt*1.904
		person.trip+=dt_path
		var length=person.trip
		var x=35.2-length if sign_==1 else 16.8+length
		var z=-17.+sign_*1.02
		var ramp=clampf((34.-x)/16.,0.,1.)
		if length<1.2: z=lerpf(station(person,true).y,z,length/1.2)
		if length>=17.2: z=lerpf(z,station(person,true).y,clampf((length-17.2)/1.2,0.,1.))
		person.pos=Vector2(x*person.bank,z)
		body.position=Vector3(person.pos.x,m.H*ramp+.03,z)
		body.rotation.y=lerp_angle(body.rotation.y,person.bank*sign_*PI*.5,minf(1.,dt*9.))
		var boarding=length<1.2 or length>17.2
		if boarding: person.phase=fposmod(person.phase+dt_path*TAU/1.42,TAU)
		Person.drive(body,person.phase,1. if boarding else 0.)
		if length>=18.4:
			person.level=1-person.level
			person.pos=station(person,false)
			person.leg=1
			person.trip=0.
			person.index=0
			person.path=PackedVector2Array()
		return true
	if person.index>=person.path.size():
		var dest=station(person,true)
		if person.leg==1:
			dest=Vector2(person.bank*(15.2 if person.level else 40.8),-21.6 if person.level else -19.2)
		var grid=m.paths[person.level]
		person.path=grid.get_point_path(Vector2i((person.pos/m.CELL).round()),Vector2i((dest/m.CELL).round()))
		person.index=1
		person.leg+=1
		if person.path.size()<2:
			if person.leg>2: person.leg=0
			return true
	return false
