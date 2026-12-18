extends RefCounted
## Room-local +Z points out to the street. The gaps between the pieces of
## joinery are the actual ball openings, including the open return sash.
const Batch=preload("res://world/batch.gd")
const Facade=preload("res://world/school962_sannikova.gd")
const PVC=Color("f2f1e9")
const SEAL=Color("677574")
const LOW=Facade.SILL
const HIGH=LOW+1.972
const BAR=LOW+1.479
const LEFT=-.16
var center:float
var solids:Array[AABB]=[]
var outer:AABB
var aperture:Rect2
var clear:=ShaderMaterial.new()
var wood:=Batch.new()
var glass:=Batch.new()

func piece(p:Vector3,s:Vector3,c:Color):
	wood.box(p,s,c)

func pane(x:float,y:float,w:float,h:float):
	var p:=Vector3(x,y,.048)
	var u:=Vector3.RIGHT*w*.5
	var v:=Vector3.UP*h*.5
	glass.quad(p+u-v,p-u-v,p-u+v,p+u+v,Vector3.BACK)

# Sign follows the exterior normal so the less reflective face is indoors.
func courtyard(p:Vector3,u:Vector3,v:Vector3):
	glass.quad(p-u-v,p+u-v,p+u+v,p-u+v,v.cross(u).normalized())

func build(span:float):
	var half:=span*1.5
	var r:=span*.5-.279
	var mid:=(LOW+HIGH)*.5
	# Two-tone inside face and deep plastered reveals.
	for band in [[0.,LOW,"ded79f"],[HIGH,3.65,"eeeade"]]:
		piece(Vector3(0.,(band[0]+band[1])*.5,-.064),Vector3(half*2.,band[1]-band[0],.124),Color(band[2]))
	piece(Vector3(0.,.039,-.137),Vector3(half*2.,.078,.026),Color("bba678"))
	for i in 4:
		var side:=1. if i==0 else (-1. if i==3 else 0.)
		var x:float=span*(i-1.5)+side*.1395
		piece(Vector3(x,mid,-.064),Vector3(.279 if side else .558,HIGH-LOW,.124),Color("e6e3cd"))
	for i in range(-1,2):
		var x:=span*i
		var divider:=x+(LEFT if i==1 else -.064)
		for sign_ in [-1.,1.]:
			var jamb:float=x+sign_*(r-.032)
			piece(Vector3(jamb,mid,.018),Vector3(.066,HIGH-LOW,.169),PVC)
			piece(Vector3(jamb-sign_*.035,mid,.051),Vector3(.009,HIGH-LOW-.12,.032),SEAL)
		for y in [LOW+.032,HIGH-.032,BAR]:
			piece(Vector3(x,y,.022),Vector3(2.*r-.11,.067,.152),PVC)
		piece(Vector3(x,LOW-.002,-.054),Vector3(2.*r+.128,.043,.412),PVC)
		piece(Vector3(x,LOW-.027,-.247),Vector3(2.*r+.128,.028,.018),Color("c5c3b4"))
		piece(Vector3(divider,mid,.034),Vector3(.068,HIGH-LOW-.115,.15),PVC)
		pane(x,(HIGH+BAR-.03)*.5,2.*r-.113,HIGH-BAR-.091)
		pane((x-r+divider+.03)*.5,(BAR+LOW+.03)*.5,divider-x+r-.083,BAR-LOW-.088)
		if i!=1:
			pane((x+r+divider-.03)*.5,(BAR+LOW+.03)*.5,x+r-divider-.083,BAR-LOW-.088)
			piece(Vector3(divider+.014,LOW+.71,-.081),Vector3(.021,.165,.039),PVC)
	# A full-size leaf turned through 90 degrees, with glazing bead,
	# hinges and a lever. No transparent surface across the opening.
	var hinge:=span+r-.066
	var edge:=span+LEFT+.034
	var depth:=hinge-edge
	var bottom:=LOW+.065
	var top:=BAR-.034
	center=(hinge+edge)*.5
	aperture=Rect2(edge,bottom,depth-.032,top-bottom)
	var p:=Vector3(hinge,(top+bottom)*.5,.04-depth*.5)
	var u:=Vector3.BACK*(depth*.5-.028)
	var v:=Vector3.UP*((top-bottom)*.5-.028)
	for sign_ in [-1.,1.]:
		piece(p+u*sign_,Vector3(.064,top-bottom,.058),PVC)
		piece(p+v*sign_,Vector3(.064,.058,depth-.057),PVC)
		piece(p+u+v*.73*sign_,Vector3(.074,.11,.072),Color("c5c8c6"))
		piece(p+u*.943*sign_,Vector3(.021,top-bottom-.10,.009),SEAL)
	glass.quad(p+u-v,p-u-v,p-u+v,p+u+v,Vector3.LEFT)
	piece(p-u+Vector3.LEFT*.055,Vector3(.085,.036,.033),PVC)
	piece(p-u+Vector3(-.096,-.062,0.),Vector3(.023,.14,.026),PVC)
	solids.append(AABB(p-Vector3(.032,(top-bottom)*.5,depth*.5),Vector3(.064,top-bottom,depth)))
	# The same four slabs stop the snowball at the glass or concrete.
	var l:=aperture.position.x
	var right:=aperture.end.x
	outer=AABB(Vector3(-23.,-3.39,-.13),Vector3(49.,8.13,.235))
	solids.append(AABB(outer.position,Vector3(l+23.,8.13,.235)))
	solids.append(AABB(Vector3(right,-3.39,-.13),Vector3(26.-right,8.13,.235)))
	solids.append(AABB(Vector3(l,-3.39,-.13),Vector3(right-l,bottom+3.39,.235)))
	solids.append(AABB(Vector3(l,top,-.13),Vector3(right-l,4.74-top,.235)))
	solids.append(AABB(Vector3(span-r,LOW-.024,-.26),Vector3(2.*r,.05,.412)))

func attach(parent,finish:ShaderMaterial):
	wood.attach(parent,finish).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear.shader=preload("res://art/school_glass.gdshader")
	glass.attach(parent,clear).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wood=null
	glass=null
