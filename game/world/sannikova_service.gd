extends RefCounted
## Local low-rise elevations keyed by the surveyed footprint. Use the city's
## original slab, roof, collision loop, paint key and support surface.
const F=preload("res://world/street_frame.gd")
const PROFILES={
	"-1727.3,1012.0":["3А","Санникова","b59973","83583d",1,3],
	"-1626.8,924.5":["10А","Каргопольская","c0c1bd","43648c",1,1],
	"-1627.1,1224.7":["1А","Санникова","bfaa83","766148",1,3],
	"-1499.1,999.6":["9А","Санникова","d5bda4","704639",2,3],
	"-1701.5,1085.4":["","","b6afa1","5c645f",1,3],
	"-1611.4,1214.7":["","","999b96","535d65",1,2],
	"-1733.3,912.5":["8","Каргопольская","e1ded0","604e3e",2,1],
	"-1646.9,961.4":["5К2","Санникова","d7e0dc","526779",2,1],
}
const PALE=Color("e7e8e4")
const STEEL=Color("70797c")
const GLASS=Color("577076")
const DARK=Color("343938")

static func draw(b,entry,region,letters,p:Vector2,q:Vector2,n:Vector3,base:float,top:float,bottom:float,tint:Color,profile:Array,edge:int,distant:bool):
	var mid:=(p+q)*.5
	var yaw:=atan2(n.x,n.z)
	var f:=F.new(b,Vector3(mid.x,base,mid.y),yaw,null if distant else letters)
	var w:=p.distance_to(q)
	var h:=top-base
	var band:=Color(profile[3])
	var school:bool=profile[0] in ["8","5К2"]
	var door:bool=edge==profile[5]
	var low:float=region.altitude(mid)-base
	f.panel(0.,(top+bottom)*.5-base,0.,w,top-bottom,tint)
	f.panel(0.,(bottom-base+low+.47)*.5,.014,w,base+low+.47-bottom,band.darkened(.25))
	f.panel(0.,h-.205,.025,w,.41,band if not school else PALE)
	if w<1.:return
	var g:=f if distant else F.new(entry.detail,f.origin,yaw,letters)
	if not distant:
		g.box(0.,h,.045,w+.068,.074,.18,STEEL)
		g.box(-w*.5+.075,(h+low)*.5,.107,.095,h-low,.10,STEEL)
	var bays:=maxi(1,roundi(w/(2.69 if school else 3.27)))
	var step:=w/bays
	for i in bays:
		var x:=step*(i+.5-bays*.5)
		var at_door:bool=door and i==floori((bays-1)*.5)
		if not distant and i: g.panel(x-step*.5,h*.5,.031,.023,h-.4,tint.darkened(.27))
		if at_door:
			var y:float=region.altitude(mid+Vector2(f.right.x,f.right.z)*x)-base
			var dx:=minf(step-.18,1.91)
			f.panel(x,y+1.26,.062,dx,2.51,DARK)
			for side in [-1.,1.]:
				var u:float=x+side*dx*.235
				f.panel(u,y+1.275,.077,dx*.46,2.356,band)
				if school: g.panel(u,y+1.69,.09,dx*.372,1.13,GLASS,6)
				elif not distant:
					for j in 6: g.panel(u,y+.29+j*.046,.101,dx*.33,.024,DARK)
				if not distant: g.box(x+side*.113,y+1.2,.129,.04,.27,.042,STEEL)
			f.box(x,y+2.64,.56,dx+.41,.144,1.22,band)
			if not distant:
				g.box(x,y+2.53,.447,.39,.068,.155,PALE,true)
				g.plate(x+dx*.5+.62,y+2.13,.088,profile[0],profile[1])
				for j in 2: f.box(x,y+.014-j*.087,.428+j*.52,dx+.32,.302,.69,STEEL)
		for level in int(profile[4]):
			if at_door and level==0:continue
			if profile[4]==1:
				if i%3 or distant: continue
				var y:=h-.975
				g.panel(x,y,.051,1.08,.54,DARK)
				for j in 6:g.panel(x,y-.204+j*.08,.064,1.,.034,STEEL)
				continue
			if school and w<8.9 and i!=1:continue
			var y:=2.13+level*(h-.6)*.49
			var dx:=step*.81
			f.panel(x,y,.055,dx,1.98,PALE)
			f.panel(x,y,.072,dx-.16,1.825,GLASS,6)
			if not distant:
				for side in [-1.,1.]:g.panel(x+side*dx*.163,y,.089,.06,1.94,PALE)
				g.panel(x,y+.448,.094,dx,.052,PALE)
				g.box(x,y-.978,.106,dx+.059,.049,.23,STEEL)
				if school: g.panel(x,y+1.123,.081,dx,.137,band.lightened(.38))
