extends RefCounted
## San'nikova 3к3 only. Geometry from exact OSM footprint, design from
## Yandex's front/approach/gallery photos; no source photography in the mesh.
const F=preload("res://world/street_frame.gd")
const Solids=preload("res://world/street_solids.gd")
const RIM=Color("dfe0d6")
const CAP=Color("4b5358")
const PLINTH=Color("303a3a")
const TILE=Color("c8bf77")
const WHITE=Color("e2e4dc")
const GLAZE=Color("667372")
const ROOM_FLOOR=6.26
const WINDOW_Y=8.02
const SILL=WINDOW_Y-ROOM_FLOOR-.986
const ASPHALT=Color("696b67")

static func frame_quad(f,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color):
	var p:Vector3=f.at(a.x,a.y,a.z)
	var q:Vector3=f.at(b.x,b.y,b.z)
	var r:Vector3=f.at(c.x,c.y,c.z)
	var s:Vector3=f.at(d.x,d.y,d.z)
	f.b.kind=Vector2(4,0)
	f.b.tint=color
	f.b.quad(p,s,r,q,(q-p).cross(s-p).normalized())

# All non-playable rooms share a single sheet of inset geometry and one
# transparent pass. There is no node, additional light or collider per pane.
static func finish_glass(entry):
	var back:=ShaderMaterial.new()
	back.shader=preload("res://art/school_recess.gdshader")
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://art/school_glass.gdshader")
	skin.set_shader_parameter("secondary",true)
	back.next_pass=skin
	entry.school_panes.attach(entry.node,back).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	entry.erase("school_panes")
	entry.school_glass=back

static func stone_rim(f,x:float,y:float,w:float,h:float,glazed:bool,seed:int,distant:bool,paint:Color,opening:=false,panes=null):
	var z:=.260
	var inset:=.078
	var l:=x-w*.5
	var r:=x+w*.5
	var low:=y-h*.5
	var high:=y+h*.5
	var rim:=paint.lightened(.085)
	var lip_x:=.225 if glazed else .16
	var lip_y:=.229 if glazed else .117
	if distant:
		f.panel(x,y,.056,w,h,rim)
		if glazed and panes:
			panes.panel(x,y,.061,w-lip_x*2.,h-lip_y*2.,WHITE,4,seed)
		else:
			f.panel(x,y,.063,w-lip_x*2.,h-lip_y*2.,GLAZE.darkened(.15) if glazed else TILE)
		if glazed:
			f.panel(x,y,.070,.070,h-lip_y*2.,WHITE)
			f.panel(x,y+.32,.070,w-lip_x*2.,.057,WHITE)
		return
	frame_quad(f,Vector3(l,low,z),Vector3(l+lip_x,low+lip_y,inset),Vector3(l+lip_x,high-lip_y,inset),Vector3(l,high,z),rim.darkened(.05))
	frame_quad(f,Vector3(r-lip_x,low+lip_y,inset),Vector3(r,low,z),Vector3(r,high,z),Vector3(r-lip_x,high-lip_y,inset),rim.darkened(.19))
	frame_quad(f,Vector3(l,low,z),Vector3(r,low,z),Vector3(r-lip_x,low+lip_y,inset),Vector3(l+lip_x,low+lip_y,inset),rim)
	frame_quad(f,Vector3(l+lip_x,high-lip_y,inset),Vector3(r-lip_x,high-lip_y,inset),Vector3(r,high,z),Vector3(l,high,z),rim.darkened(.23))
	# The groove between precast frames remains narrow under the sun.
	f.panel(x,low-.025,.047,w,.033,CAP.lightened(.20))
	if opening: return
	var face_w:=w-2.*lip_x
	var face_h:=h-2.*lip_y
	if not glazed:
		f.panel(x,y,inset+.005,face_w,face_h,TILE,8,2.,Vector2(face_w,face_h)*2.45)
		return
	f.panel(x,y,.048,face_w,face_h,WHITE)
	if panes: panes.panel(x,y,.081,face_w-.104,face_h-.109,WHITE,4,seed)
	var pane:=GLAZE.lerp(Color("7a8686"),float(posmod(seed*7,13))*.036)
	if not panes: f.panel(x,y,inset+.032,face_w-.104,face_h-.109,pane,6)
	var mullion_x:=x+face_w*(.045 if seed%3==0 else -.037)
	f.panel(mullion_x,y,inset+.047,.056,face_h,WHITE)
	f.panel(x,y+face_h*.25,inset+.045,face_w,.059,WHITE)
	f.panel(x,low+lip_y+.041,inset+.044,face_w,.057,WHITE.darkened(.15))



static func face(b,region,ring:PackedVector2Array,i:int,inside:bool,datum:float,paint:Color,config:Dictionary,distant:bool,letters,entry:Dictionary):
	var a:=ring[i-1]
	var d:=ring[i]
	var delta:=d-a
	var width:=delta.length()
	if width<.14: return
	var n:=Vector2(delta.y,-delta.x)/width
	var p:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(p+n*.15,ring)!=inside: n=-n
	var f=F.new(b,Vector3(p.x,datum,p.y),atan2(n.x,n.y),letters if not distant else null)
	var panes
	if not distant and entry.has("node"):
		if not entry.has("school_panes"): entry.school_panes=preload("res://world/batch.gd").new()
		panes=F.new(entry.school_panes,f.origin,f.yaw)
	var lo:=minf(region.altitude(a),region.altitude(d))-datum-.20
	var h:float=config.height
	var bx:Vector2=config.bridge_x
	var bz:Vector2=config.bridge_z
	var center_x:float=(bx.y+bx.x)*.5
	var passage:bool=absf(delta.y)<1.5 and minf(a.x,d.x)<bx.x and maxf(a.x,d.x)>bx.y and absf(p.y-(bz.x if inside else bz.y))<1.4
	var front_entry:=inside and n.y>.90
	# The western side is not close-photographed. The northern school front,
	# visible from the street, keeps the same dimensional reveals as the court.
	var simple:=distant or not inside and n.x<-.90
	var entrance_x:float=(p.x+1693.61)*-f.right.x
	var bridge_x:float=(center_x-p.x)*f.right.x
	var arch_half:float=(bx.y-bx.x)*.5
	var count:=maxi(1,roundi(width/2.88))
	var span:=width/count
	# On the south elevation the address plaque falls between bays 8 and 9.
	# The marked three are the two to its left and the first to its right.
	var classroom:=passage and not inside and not distant
	var first:=floori(count*.5+bridge_x/span+.5)-2
	if passage:
		var l:=bridge_x-arch_half
		var r:=bridge_x+arch_half
		if classroom:
			var mid:=span*(first+1.5-count*.5)
			entry.classroom=Transform3D(Basis(Vector3.UP,f.yaw),f.at(mid,ROOM_FLOOR,0.))
			entry.bay=span
			# Cut the backing only. Recessed reveals are still part of the city
			# batch. Glazing, jambs and internal plaster belong to the room.
			var low:=ROOM_FLOOR+SILL
			var high:=WINDOW_Y+.986
			f.panel(0.,(low+3.06)*.5,0.,width,low-3.06,paint)
			f.panel(0.,(h+high)*.5,0.,width,h-high,paint)
			var edge:=-width*.5
			for j in 3:
				var left:=mid+span*(j-1.5)+.279
				f.panel((edge+left)*.5,WINDOW_Y,0.,left-edge,high-low,paint)
				edge=left+span-.558
			f.panel((edge+width*.5)*.5,WINDOW_Y,0.,width*.5-edge,high-low,paint)
		else:
			f.panel(0.,(h+3.06)*.5,0.,width,h-3.06,paint)
		f.panel((-width*.5+l)*.5,(lo+3.06)*.5,0.,l+width*.5,3.06-lo,paint)
		f.panel((width*.5+r)*.5,(lo+3.06)*.5,0.,width*.5-r,3.06-lo,paint)
		f.panel(bridge_x,3.24,.036,arch_half*2.,.39,paint.lightened(.09))
		var board_x:=bridge_x-.30
		if not inside:
			if distant:
				f.panel(board_x,3.26,.067,.61,.43,Color("436a95"))
			else:
				f.box(board_x,3.29,.255,.69,.51,.20,CAP)
				f.panel(board_x,3.29,.366,.50,.342,Color("476e9c"))
				f.word(board_x,3.31,.375,"ШКОЛА",.085,.43,WHITE)
				f.word(board_x,3.20,.375,"№ 962",.088,.40,WHITE)
		# Keep the black foundation only where a ground wall exists.
		f.panel((-width*.5+l)*.5,(lo+.52)*.5,.023,l+width*.5,.52-lo,PLINTH)
		f.panel((width*.5+r)*.5,(lo+.52)*.5,.023,width*.5-r,.52-lo,PLINTH)
	else:
		f.panel(0.,(h+lo)*.5,0.,width,h-lo,paint)
		f.panel(0.,(lo+.54)*.5,.024,width,.54-lo,PLINTH)
	f.panel(0.,h-.085,.040,width,.17,CAP)
	if not distant: f.box(0.,h-.075,.065,width,.071,.15,CAP.darkened(.12))
	for j in count:
		var x:=span*(j+.5-count*.5)
		var w:=span-.108
		var blind:=not inside and (width<13.7 or absf(n.x)>.92 and (j==0 or j==1 or j==count-1))
		# Yellow tiled transom caps are continuous on the photographed south and east.
		stone_rim(f,x,10.28,w,.99,false,j,simple,paint)
		for floor in 3:
			if floor==0:
				if passage and absf(x-bridge_x)<arch_half+w*.5-.15: continue
				if front_entry and absf(x-entrance_x)<5.19: continue
			var y:float=[1.80,4.98,8.02][floor]
			if blind:
				stone_rim(f,x,y,w,2.20,false,j+floor*9,simple,paint)
			else:
				stone_rim(f,x,y,w,2.43,true,j+floor*9+i*3,simple,paint,classroom and floor==2 and j>=first and j<first+3,panes)
	if front_entry: entrance(f,entrance_x,region,distant,paint)

static func entrance(f,x:float,region,distant:bool,paint:Color):
	# Four double-leaf bays visible at the far end of the courtyard.
	var brick:=Color("a06959")
	var portal:=paint.lightened(.09)
	var step:=Color("ba8072")
	var center:Vector3=f.at(x,0.,1.7)
	var ground:float=region.altitude(Vector2(center.x,center.z))-f.origin.y
	var threshold:=ground+.45
	f.box(x,threshold+.034,1.03,11.30,.16,1.94,brick)
	for k in 3:
		var end:=1.98+(k+1)*.33
		var y:=threshold-float(k+1)*.125
		f.box(x,y-.056,(1.75+end)*.5,11.30,.13,end-1.75,step)
		f.panel(x,y-.02,end+.003,11.29,.044,brick.darkened(.15))
	f.panel(x,1.76,.044,11.05,2.86,portal)
	for j in 4:
		var dx:=x+(j-1.5)*2.57
		f.panel(dx,1.75,.133,2.02,2.74,Color("888d86"))
		f.panel(dx,1.75,.158,1.88,2.61,WHITE)
		for side in [-1.,1.]:
			var xx:float=dx+side*.456
			f.panel(xx,2.04,.179,.59,.94,Color("43515b"),6)
			if not distant: f.panel(dx+side*.135,1.33,.196,.044,.24,Color("798581"))
	if distant: return
	for j in 5:
		f.box(x+(j-2.)*2.57,1.96,.16,.095,2.55,.11,portal)
	f.panel(x,3.38,.062,11.3,.13,RIM)
	var ramp0:Vector3=f.at(x+5.65,threshold,1.09)
	var ramp1:Vector3=f.at(x+12.10,0.,1.09)
	ramp1.y=region.altitude(Vector2(ramp1.x,ramp1.z))+.11
	var side:Vector3=f.normal*1.23
	f.b.kind=Vector2(4,0)
	f.b.tint=Color("99968d")
	f.b.quad(ramp0,ramp1,ramp1+side,ramp0+side,Vector3.UP)
	for s in [Vector3.ZERO,side]:
		var r0:Vector3=ramp0+s
		var r1:Vector3=ramp1+s
		var rail:=Color("adafaf")
		F.Models.limb(f.b,r0+Vector3.UP*.90,r1+Vector3.UP*.9,.029,.029,rail)
		for k in 5:
			var c:Vector3=r0.lerp(r1,k/4.)
			f.b.box(c+Vector3.UP*.45,Vector3(.041,.90,.041),rail)
	f.tube(Vector3(x+4.5,3.30,.17),Vector3(x+5.67,4.03,1.09),.027,CAP)
	for i in 3:
		f.panel(x+5.38,3.71+float(i)*.092,1.09,.62,.09,[Color("b9b9af"),Color("455c87"),Color("8c4147")][i])

static func bridge(b,entry,region,config:Dictionary,datum:float,paint:Color,distant:bool):
	var bx:Vector2=config.bridge_x
	var bz:Vector2=config.bridge_z
	var center:=Vector2((bx.x+bx.y)*.5,(bz.x+bz.y)*.5)
	var width:=bx.y-bx.x
	var depth:=bz.y-bz.x
	b.box(Vector3(center.x,datum+3.02,center.y),Vector3(width,.30,depth),Color("a3a59a"))
	# Clear central bay between two offset lines of square columns.
	for x0 in [-.448,-.165,.165,.448]:
		var x:float=center.x+width*x0
		if not distant:
			b.box(Vector3(x,datum+2.89,center.y),Vector3(.31,.34,depth),paint.darkened(.14))
		for z in [bz.x+.32,bz.y-.37]:
			var ground:float=region.altitude(Vector2(x,z))-.03
			var top:float=datum+3.00
			b.box(Vector3(x,(ground+top)*.5,z),Vector3(.36,top-ground,.38),paint)
			if not distant:
				Solids.put(entry.solids,Vector2(x,z),.23)
				# Dark protective collars and upright guards in the entrance photograph.
				for k in 2:
					b.box(Vector3(x,ground+.52+float(k)*.40,z),Vector3(.40,.026,.42),PLINTH)
				for sx in [-1.,1.]:
					for sz in [-1.,1.]:
						b.box(Vector3(x+sx*.194,ground+.49,z+sz*.201),Vector3(.022,.98,.023),PLINTH)

static func ground_quad(b,region,p:PackedVector2Array,color:Color,height:float):
	b.kind=Vector2(22,0.)
	b.tint=color
	var clockwise:bool=(p[3]-p[0]).cross(p[1]-p[0])<0.
	b.quad(region.point(p[0],height),region.point(p[1 if clockwise else 3],height),region.point(p[2],height),region.point(p[3 if clockwise else 1],height),Vector3.UP)

static func court(b,region,ring:PackedVector2Array,config:Dictionary,paving):
	# The visible school square is asphalt, not a plaza of paving tiles.
	# Small quads trace the terrain without an audible collision step at joints.
	for i in 6:
		var p:=ring[0].lerp(ring[1],i/6.)
		var q:=ring[3].lerp(ring[2],i/6.)
		var r:=ring[3].lerp(ring[2],(i+1)/6.)
		var s:=ring[0].lerp(ring[1],(i+1)/6.)
		for j in 6:
			ground_quad(b,region,PackedVector2Array([p.lerp(q,j/6.),p.lerp(q,(j+1)/6.),s.lerp(r,(j+1)/6.),s.lerp(r,j/6.)]),ASPHALT,.093)
	var center:float=(config.bridge_x.x+config.bridge_x.y)*.5
	# Address photo from behind the south hedge: a single path leads to the open gallery.
	var path_start:float=config.bridge_z.x+.13
	if paving!=null:
		paving.append([(ring[0]+ring[2])*.5,Vector2(ring[0].distance_to(ring[3]),ring[0].distance_to(ring[1]))*.507,0.])
		paving.append([Vector2(center,path_start+18.),Vector2(2.11,18.),0.])
	for i in 12:
		var z:=path_start+float(i)*3.0
		ground_quad(b,region,PackedVector2Array([Vector2(center-2.1,z),Vector2(center+2.1,z),Vector2(center+2.1,z+3.0),Vector2(center-2.1,z+3.0)]),ASPHALT,.102)
		if z<config.bridge_z.y+.20: continue
		for dir in [-1.,1.]:
			var p:=Vector2(center+2.15*dir,z+1.5)
			b.box(region.point(p,.104),Vector3(.13,.15,3.01),Color("a6a496"))

static func approach_hedges(config:Dictionary)->Array:
	# Photo confirms a pair of clipped hedges. Leave an opening by the
	# cross path, and use the normal seasonal plant batch instead of drawing
	# solid leaf cards with the opaque city material.
	var x:float=(config.bridge_x.x+config.bridge_x.y)*.5
	var z:float=config.bridge_z.y
	return [[x-3.25,z+8.3,x-3.29,z+15.7],
		[x+3.20,z+8.3,x+3.24,z+15.7],
		[x-3.29,z+19.1,x-3.37,z+24.9],
		[x+3.24,z+19.1,x+3.31,z+24.9]]
