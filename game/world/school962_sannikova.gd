extends RefCounted
## San'nikova 3к3 only. Geometry from exact OSM footprint, design from
## Yandex's front/approach/gallery photos; no source photography in the mesh.
const F=preload("res://world/street_frame.gd")
const Solids=preload("res://world/street_solids.gd")
const RIM=Color("deded6")
const CAP=Color("4b5358")
const PLINTH=Color("292d30")
const TILE=Color("d2c983")
const WHITE=Color("ebece7")
const GLAZE=Color("667372")
const ROOM_FLOOR=6.26
const WINDOW_Y=8.02
const SILL=WINDOW_Y-ROOM_FLOOR-.986
const STEEL=Color("898f90")
const SILL_TRIM=Color("92999a")
const CONCRETE=Color("a6a59d")
const LIGHT=Color("eedec1")
const Porch=preload("res://world/sannikova_porch.gd")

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

# The same four splays frame an opaque tiled panel or a fully open bay.
# The classroom and gallery fit joinery into the .279 m / 1.972 m cut-out.
static func stone_rim(f,detail,panes,x:float,y:float,w:float,h:float,glazed:bool,seed:int,distant:bool,paint:Color,opening:=false):
	var lip_x:=.225 if glazed else .21
	var lip_y:=.229 if glazed else .155
	var face_w:=w-2.*lip_x
	var face_h:=h-2.*lip_y
	var rim:=paint.lightened(.068+float(posmod(seed*7,13))*.005)
	if distant:
		f.panel(x,y,.056,w,h,rim)
		f.panel(x,y,.067,face_w,face_h,GLAZE.darkened(.15) if glazed else TILE)
		if glazed:
			f.panel(x,y,.082,.075,face_h,WHITE)
			f.panel(x,y+face_h*.25,.082,face_w,.065,WHITE)
		return
	var z:=.260
	var inset:=.078
	var l:=x-w*.5
	var r:=x+w*.5
	var low:=y-h*.5
	var high:=y+h*.5
	frame_quad(f,Vector3(l,low,z),Vector3(l+lip_x,low+lip_y,inset),Vector3(l+lip_x,high-lip_y,inset),Vector3(l,high,z),rim.darkened(.045))
	frame_quad(f,Vector3(r-lip_x,low+lip_y,inset),Vector3(r,low,z),Vector3(r,high,z),Vector3(r-lip_x,high-lip_y,inset),rim.darkened(.095))
	frame_quad(f,Vector3(l,low,z),Vector3(r,low,z),Vector3(r-lip_x,low+lip_y,inset),Vector3(l+lip_x,low+lip_y,inset),rim)
	frame_quad(f,Vector3(l+lip_x,high-lip_y,inset),Vector3(r-lip_x,high-lip_y,inset),Vector3(r,high,z),Vector3(l,high,z),rim.darkened(.18))
	if detail:
		# Hairline formwork joints and a folded zinc sill, including at the
		# walkable windows. Nothing crosses the open portion of a sash.
		detail.panel(x,low-.027,.265,w,.033,paint.darkened(.29))
		if glazed:
			detail.panel(x,low+lip_y+.006,.129,face_w+.061,.064,SILL_TRIM)
			detail.panel(x,low+lip_y-.027,.132,face_w+.058,.018,CAP)
		if seed%7==3:
			detail.panel(l+.23,low-.021,.268,.114,.05,paint.darkened(.2))
			detail.panel(l+.19,low+.006,.268,.056,.02,paint.darkened(.15))
	if opening: return
	if not glazed:
		# Small square ceramic tiles, six to seven courses under the coping.
		var grid:=Vector2(roundf(face_w/.098)*.205,roundf(face_h/.098)*.29)
		f.panel(x,y,inset+.002,face_w+.004,face_h+.004,TILE.lightened(.012*(seed%4)),8,2.,grid)
		return
	f.panel(x,y,.077,face_w+.009,face_h+.009,WHITE)
	if panes:
		panes.panel(x,y,.089,face_w-.133,face_h-.134,WHITE,4,seed)
	else:
		f.panel(x,y,.089,face_w-.133,face_h-.134,GLAZE,6)
	if detail:
		var bar:=x+face_w*(.039 if seed%4==1 else -.022)
		detail.panel(bar,y,.108,.092,face_h-.06,WHITE)
		detail.panel(x,y+face_h*.25,.108,face_w-.08,.086,WHITE)

static func grade(f,region,x:float,z:=0.)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

# Ground level rises by over 2.6 m between the south and northeast corners.
# Keep a continuous dark plinth and concrete perimeter strip on that slope.
static func foot(f,detail,region,l:float,r:float,inside:bool):
	var y0:=grade(f,region,l)
	var y1:=grade(f,region,r)
	frame_quad(f,Vector3(l,y0-.38,.03),Vector3(r,y1-.38,.03),Vector3(r,y1+.52,.03),Vector3(l,y0+.52,.03),PLINTH)
	if not detail: return
	frame_quad(detail,Vector3(l,y0+.48,.07),Vector3(r,y1+.48,.07),Vector3(r,y1+.54,.07),Vector3(l,y0+.54,.07),Color("4a5050"))
	var h:=.115 if inside else .065
	var color:=CONCRETE.darkened(.025*posmod(roundi(l),4))
	frame_quad(detail,Vector3(l,y0+h,.008),Vector3(l,grade(f,region,l,.76)+h,.76),Vector3(r,grade(f,region,r,.76)+h,.76),Vector3(r,y1+h,.008),color)

static func cut_upper(f,width:float,h:float,span:float,mid:float,num:int,paint:Color):
	var low:=ROOM_FLOOR+SILL
	var high:=WINDOW_Y+.986
	f.panel(0.,(low+3.06)*.5,0.,width,low-3.06,paint)
	f.panel(0.,(h+high)*.5,0.,width,h-high,paint)
	var edge:=-width*.5
	for j in num:
		var left:=mid+span*(j-num*.5)+.279
		f.panel((edge+left)*.5,WINDOW_Y,0.,left-edge,high-low,paint)
		edge=left+span-.558
	f.panel((edge+width*.5)*.5,WINDOW_Y,0.,width*.5-edge,high-low,paint)

static func plaque(f,detail,x:float):
	if not detail:
		f.panel(x,3.27,.28,.88,.60,Color("406aa1"))
		return
	# Photograph shows a recessed blue tablet in a stepped metal housing.
	detail.box(x,3.27,.25,1.19,.96,.24,CAP)
	for k in 4:
		var z:=.38+k*.026
		detail.panel(x,3.27,z,1.15-k*.077,.93-k*.071,STEEL if k%2==0 else Color("555b5d"))
	detail.panel(x,3.27,.486,.84,.632,Color("315d94"))
	detail.word(x,3.37,.501,"ШКОЛА",.117,.66,WHITE)
	detail.word(x,3.18,.501,"№ 962",.137,.63,WHITE)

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
	var detail
	if not distant and entry.has("node"):
		if not entry.has("school_panes"): entry.school_panes=preload("res://world/batch.gd").new()
		panes=F.new(entry.school_panes,f.origin,f.yaw)
	if not distant and entry.has("detail"):
		detail=F.new(entry.detail,f.origin,f.yaw,letters)
	var lo:=minf(region.altitude(a),region.altitude(d))-datum-.42
	var h:float=config.height
	var bx:Vector2=config.bridge_x
	var bz:Vector2=config.bridge_z
	var center_x:float=(bx.y+bx.x)*.5
	var passage:bool=absf(delta.y)<1.5 and minf(a.x,d.x)<bx.x and maxf(a.x,d.x)>bx.y and absf(p.y-(bz.x if inside else bz.y))<1.4
	var front_entry:=inside and n.y>.90
	var entrance_x:float=(p.x+1693.61)*-f.right.x
	var bridge_x:float=(center_x-p.x)*f.right.x
	var arch_half:float=(bx.y-bx.x)*.5
	var count:=maxi(1,roundi(width/2.88))
	var span:=width/count
	var classroom:=passage and not inside and not distant
	var corridor:=passage and inside and not distant
	var first:=floori(count*.5+bridge_x/span+.5)-2
	# Window sills, cappings and trim are not extra walkable mezzanines.
	var support=b.support
	b.support=null
	if passage:
		var l:=bridge_x-arch_half
		var r:=bridge_x+arch_half
		if classroom:
			var mid:=span*(first+1.5-count*.5)
			entry.classroom=Transform3D(Basis(Vector3.UP,f.yaw),f.at(mid,ROOM_FLOOR,0.))
			entry.bay=span
			cut_upper(f,width,h,span,mid,3,paint)
		elif corridor:
			entry.corridor=Transform3D(Basis(Vector3.UP,f.yaw),f.at(0.,ROOM_FLOOR,0.))
			entry.corridor_count=count
			entry.corridor_span=span
			cut_upper(f,width,h,span,0.,count,paint)
		else:
			f.panel(0.,(h+3.06)*.5,0.,width,h-3.06,paint)
		f.panel((-width*.5+l)*.5,(lo+3.06)*.5,0.,l+width*.5,3.06-lo,paint)
		f.panel((width*.5+r)*.5,(lo+3.06)*.5,0.,width*.5-r,3.06-lo,paint)
		f.panel(bridge_x,3.21,.233,arch_half*2.,.59,paint.lightened(.075))
		if not inside:
			plaque(f,detail,span*(first+2.-count*.5))
			if detail: detail.plate(bridge_x+arch_half+.94,2.22,.311,"3К3","Санникова")
	else:
		f.panel(0.,(h+lo)*.5,0.,width,h-lo,paint)
	# Thin white piers between the splayed concrete panels. Keep all joints
	# clear of the third floor glazing. Short return walls are mostly tiled.
	for j in count:
		var x:=span*(j+.5-count*.5)
		var w:=span-.108
		var left:=x-span*.5
		var right:=left+span
		var blind:=not inside and (width<8. or (width<14. and j>0 and j<count-1) or absf(n.x)>.92 and (j==0 or j==count-1))
		var arch:=passage and absf(x-bridge_x)<arch_half+w*.5-.15
		var portal:=front_entry and absf(x-entrance_x)<5.18
		var ground:=grade(f,region,x)
		if not arch:
			foot(f,detail,region,left,right,inside)
		elif left<bridge_x-arch_half:
			foot(f,detail,region,left,bridge_x-arch_half,inside)
		elif right>bridge_x+arch_half:
			foot(f,detail,region,bridge_x+arch_half,right,inside)
		var seed:=j+i*3+(37 if inside else 0)
		var rise:=clampf(ground,0.,2.65) if not passage else 0.
		var levels:=[1.91+rise*.75,4.98+rise*.29,WINDOW_Y+rise*.113]
		var bottom:=ground+.55
		if detail:
			var start:=3.50 if arch else (4.02 if portal else bottom)
			detail.panel(left+.024,(start+h)*.5,.255,.051,h-start,paint)
			detail.panel(right-.024,(start+h)*.5,.255,.051,h-start,paint)
		for floor in 3:
			if floor==0 and (arch or portal):
				bottom=3.50 if arch else 4.02
				continue
			var y:float=levels[floor]
			var height:=2.43
			if floor==0: height=clampf((y-ground-.565)*2.,1.35,2.43)
			if floor==1: height=clampf((y-bottom-.10)*2.,1.47,2.43)
			if blind: height-=.135
			if detail and y-height*.5>bottom:
				var band:float=y-height*.5-bottom
				detail.panel(x,bottom+band*.5,.258,w,band,paint)
			var opening:bool=floor==2 and (corridor or (classroom and j>=first and j<first+3))
			stone_rim(f,detail,panes,x,y,w,height,not blind,seed+floor*9,distant,paint,opening)
			bottom=y+height*.5
		var top:=h-.145
		var cap_low:=maxf(9.64,bottom+.15)
		if detail: detail.panel(x,(bottom+cap_low)*.5,.258,w,cap_low-bottom,paint)
		stone_rim(f,detail,panes,x,(cap_low+top)*.5,w,top-cap_low,false,seed,distant,paint)
	b.support=support
	roof_edge(f,detail,region,width,h,paint,inside,front_entry)
	if front_entry: Porch.build(f,detail,entrance_x,region,distant,paint,entry,panes)

static func roof_edge(f,detail,region,w:float,h:float,paint:Color,inside:bool,entrance:bool):
	f.panel(0.,h-.075,.282,w,.15,CAP)
	if not detail: return
	detail.box(0.,h+.025,.068,w+.044,.061,.525,CAP)
	detail.panel(0.,h-.036,.338,w,.036,STEEL)
	if w<14.:return
	for side in [-1.,1.]:
		var x:float=side*(w*.5-.049)
		var low:=grade(f,region,x)+.30
		var drop:=h-low-.23
		detail.tube(Vector3(x,low,.36),Vector3(x,h-.23,.36),.066,STEEL)
		detail.tube(Vector3(x,low,.36),Vector3(x,low-.17,.55),.07,CAP)
		detail.box(x,h-.18,.34,.265,.238,.20,STEEL)
		for i in 4: detail.box(x,low+.42+i*drop*.237,.349,.158,.05,.148,CAP)
	if not inside and not entrance and w>26.:
		for x in [-w*.24,w*.13]:
			detail.box(x,h+.31,-3.85,1.35,.68,.89,paint.darkened(.27))
			detail.box(x,h+.69,-3.85,1.58,.102,1.06,CAP)
			for k in 4: detail.panel(x,h+.18+.104*k,-3.395,1.1,.056,PLINTH)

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
					entry.get("detail",b).box(Vector3(x,ground+.52+float(k)*.40,z),Vector3(.40,.026,.42),PLINTH)
				for sx in [-1.,1.]:
					for sz in [-1.,1.]:
						entry.get("detail",b).box(Vector3(x+sx*.194,ground+.49,z+sz*.201),Vector3(.022,.98,.023),PLINTH)


	if not distant and entry.has("detail"):
		var batch=entry.detail
		for x in [-1694.52,-1689.96,-1685.42]:
			batch.box(Vector3(x,datum+2.854,center.y),Vector3(.06,.053,depth),CAP)
			for z in [1164.28,1169.77]:
				batch.box(Vector3(x,datum+2.79,z),Vector3(.76,.097,.32),STEEL)
				batch.box(Vector3(x,datum+2.733,z),Vector3(.67,.031,.261),LIGHT,0.,true)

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
			ground_quad(b,region,PackedVector2Array([p.lerp(q,j/6.),p.lerp(q,(j+1)/6.),s.lerp(r,(j+1)/6.),s.lerp(r,j/6.)]),Color("595e60"),.093)
	var center:float=(config.bridge_x.x+config.bridge_x.y)*.5
	# Address photo from behind the south hedge: a single path leads to the open gallery.
	var path_start:float=config.bridge_z.x+.13
	if paving!=null:
		paving.append([(ring[0]+ring[2])*.5,Vector2(ring[0].distance_to(ring[3]),ring[0].distance_to(ring[1]))*.507,0.])
		paving.append([Vector2(center,path_start+18.),Vector2(2.11,18.),0.])
	for i in 12:
		var z:=path_start+float(i)*3.0
		ground_quad(b,region,PackedVector2Array([Vector2(center-2.1,z),Vector2(center+2.1,z),Vector2(center+2.1,z+3.0),Vector2(center-2.1,z+3.0)]),Color("595e60"),.102)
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
	return [[x-3.25,z+13.6,x-3.29,z+15.7],
		[x+3.20,z+13.6,x+3.24,z+15.7],
		[x-3.29,z+19.1,x-3.37,z+24.3],
		[x+3.24,z+19.1,x+3.31,z+24.3]]
