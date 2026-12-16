extends RefCounted
## Small freestanding kiosk recorded in the 2025 street panorama.
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,3)
const KEY="khachaturyana-20g-kiosk"
const AZIMUTH=deg_to_rad(-106.)
const WIDTH=3.23
const DEPTH=2.16
const HEIGHT=2.72
const WALL=Color("3c515c")
const TRIM=Color("26363c")
const GLASS=Color("3c5054")
const PALE=Color("c5c8ba")
const ASPHALT=Color("81817a")

static func draw(b, entry:Dictionary, region, distant:bool, letters):
	var c:Vector2=region.project(37.603936,55.861964)
	var ground:float=region.altitude(c)
	var f=Frame.new(b,Vector3(c.x,ground,c.y),AZIMUTH,letters)
	paving(f,region)
	var ring:=PackedVector2Array()
	for local in [Vector2(-WIDTH,-DEPTH),Vector2(WIDTH,-DEPTH),Vector2(WIDTH,DEPTH),Vector2(-WIDTH,DEPTH)]:
		var p:Vector3=f.at(local.x*.5,0.,local.y*.5)
		ring.append(Vector2(p.x,p.z))
	entry.walls.append([[ring],KEY,WALL,HEIGHT])
	f.box(0.,1.19,0.,WIDTH,2.53,DEPTH,WALL)
	f.box(0.,.08,.012,WIDTH+.035,.14,DEPTH+.02,TRIM)
	# Roof projects furthest over the street window, without enclosing sidewalk.
	f.box(0.,2.49,.11,WIDTH+.29,.115,DEPTH+.41,TRIM)
	f.box(0.,2.55,.12,WIDTH+.20,.037,DEPTH+.40,WALL.lightened(.13))
	f.box(0.,2.615,.64,WIDTH*.76,.09,.11,TRIM)
	f.word(0.,2.668,.717,"МОРОЖЕНОЕ",.175,2.62,PALE)
	f.panel(0.,1.318,1.09,2.84,1.50,TRIM)
	f.panel(0.,1.29,1.101,2.61,1.29,GLASS,6)
	f.box(0.,.64,1.097,2.80,.075,.11,TRIM.darkened(.22))
	f.panel(0.,1.858,1.116,2.68,.15,TRIM)
	f.panel(-.39,1.295,1.126,.057,1.016,TRIM)
	f.panel(.41,1.295,1.126,.052,1.016,TRIM)
	if distant:return
	for j in 3:
		f.panel(0.,1.91+float(j)*.07,1.101,2.70,.014,WALL.darkened(.22))
	for section in 2:
		var x:float=[-.866,.902][section]
		f.panel(x,.91,1.112,.81,.14,PALE.darkened(.07))
		f.panel(x,1.29,1.110,.81,.33,Color("747b73"))
		for j in 7:
			f.panel(x-.346+float(j)*.114,1.21+float(j%3)*.05,1.116,.073,.21,[
				Color("8eabab"),Color("8c7963"),Color("9c9790"),Color("a6a877")
			][(j+section)%4])
	f.disc(-.12,1.48,1.133,.096,Color("98606a"),14)
	f.panel(-.12,1.486,1.139,.068,.011,PALE)
	for x in [-1.53,1.53]:
		f.box(x,1.36,1.082,.054,2.12,.073,WALL.lightened(.08))

# The local address point lands on the stock terrain between narrow paths.
# The photograph shows a paved approach ending at the grass behind the kiosk.
# Stay inside the photographed sidewalk band, not across the main roadway.
static func paving(f:Frame,region):
	for i in 5:
		var z:float=-1.22+2.24*float(i)
		var front:=z+2.24
		for j in 4:
			var x:float=-4.52+2.26*float(j)
			var right:=x+2.26
			f.b.kind=Vector2(1,4)
			f.b.tint=ASPHALT
			f.b.quad(ground(f,region,x,z),ground(f,region,right,z),
				ground(f,region,right,front),ground(f,region,x,front),
				Vector3.UP,Vector2(.46,z),Vector2(.46,front))

static func ground(f:Frame,region,x:float,z:float)->Vector3:
	var v:=f.at(x,0.,z)
	v.y=region.altitude(Vector2(v.x,v.z))+.052
	return v
