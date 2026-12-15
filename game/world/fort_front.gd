extends RefCounted
## A small, reusable local frame. x to the observer's right, +z out of the wall.
const Batch=preload("res://world/batch.gd")
const GLASS_SHADER=preload("res://art/fort_glass.gdshader")
static var glazing_material
var glazing=Batch.new()
var b
var owner
var parent
var origin: Vector3
var yaw: float
var front: Vector3
var right: Vector3

func _init(batch,district,node):
	b=batch
	owner=district
	parent=node

func face(p:Vector3,angle:float):
	origin=p
	yaw=angle
	front=Vector3(sin(yaw),0,cos(yaw))
	right=Vector3(front.z,0,-front.x)

func at(x,y,z):
	return origin+right*x+Vector3.UP*y+front*z

func box(x,y,z,w,h,d,col,lit=false):
	b.box(at(x,y,z),Vector3(w,h,d),col,yaw,lit)

func flat(x,y,z,w,h,col,kind=4,repeat=1.):
	b.kind=Vector2(kind,0)
	b.tint=col
	var r=at(x+w*.5,y,z)
	var l=r-right*w
	b.quad(r,l,l+Vector3.UP*h,r+Vector3.UP*h,front,Vector2.ZERO,Vector2(repeat,h))

func surface(x,y,z,w,h,n,v,tint,kind):
	var r=at(x+w*.5,y,z)
	var l=r-right*w
	glazing.tint=tint
	glazing.kind=Vector2(kind,0)
	glazing.quad(r,l,l+Vector3.UP*h,r+Vector3.UP*h,front,Vector2.ZERO,Vector2(n,v))

func glass(x,y,z,w,h,n,v,tint):
	surface(x,y,z,w,h,n,v,tint,4)

func metal(x,y,z,w,h,tint,kind=18):
	surface(x,y,z,w,h,w,h,tint,kind)

func finish():
	if glazing.count==0:return
	if not glazing_material:
		glazing_material=ShaderMaterial.new()
		glazing_material.shader=GLASS_SHADER
		glazing_material.set_shader_parameter(&"frontage",true)
	var glazing_node=glazing.attach(parent,glazing_material)
	glazing_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func text(x,y,z,words,height,col,limit=120):
	owner.sign_text(parent,at(x,y,z),yaw,words,height,col,limit)
