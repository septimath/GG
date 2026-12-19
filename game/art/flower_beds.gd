extends RefCounted
## Two densities of annuals and grasses, built once per district. Keep the
## narrow, high-frequency geometry out of the distant furnishing batch.
const Batch=preload("res://world/batch.gd")
const UP=Vector3.UP
const BLOOM=[Color("a74967"),Color("875d92"),Color("eee6cd"),Color("c76c70")]
const LEAF=[Color("486035"),Color("5b743f"),Color("789551"),Color("647a54")]

static func radial(angle:float)->Vector3:
	return Vector3(cos(angle),0.,sin(angle))

# Bent leaf, narrow at both ends, with a crease that catches the sidelight.
static func blade(b,root:Vector3,arm:Vector3,h:float,w:float,leaf:Color,fine:bool):
	var side:=UP.cross(arm).normalized()*w
	var knee:=root+arm*.5+UP*h*.81
	var tip:=root+arm+UP*h
	b.kind=Vector2(41,0)
	b.tint=leaf.darkened(.17)
	b.tri(root-side*.21,knee+side,knee-side)
	b.tint=leaf
	if fine:
		var spine:=knee+UP*w*.63
		b.tri(knee-side,spine,tip)
		b.tint=leaf.lightened(.052)
		b.tri(spine,knee+side,tip)
	else:
		b.tri(knee-side,knee+side,tip)

static func corolla(b,p:Vector3,r:float,yaw:float,color:Color,fine:bool):
	var across:=radial(yaw)
	var axis:=(UP+across*.63).normalized()
	var right:=axis.cross(across).normalized()
	var forward:=right.cross(axis)
	b.kind=Vector2(41,1)
	b.tint=color
	if not fine:
		var side:=right*r
		var v:=forward*r
		b.quad(p-side,p-v,p+side,p+v,axis)
		return
	for i in 5:
		var a:=yaw+i*TAU/5.
		var stem:=(forward*cos(a)+right*sin(a))*r
		var mid:=p+stem*.61+axis*r*.18
		var wing:=stem.cross(axis)*.466
		b.tint=color.darkened(.09*i/4.)
		b.tri(p,mid-wing,mid+wing)
		b.tint=color.lightened(.089)
		b.tri(mid-wing,p+stem+axis*r*.47,mid+wing)
	b.tint=Color("d6ab55")
	var c:=p+axis*r*.22
	b.tri(c+forward*r*.28,c-right*r*.246-forward*r*.17,c+right*r*.246-forward*r*.17)

static func clump(b,p:Vector3,j:int,h:float,phase:float,fine:bool):
	var shade:Color=LEAF[j%4]
	var arm:=radial(phase)
	var tip:=p+UP*h+arm*.052
	var w:=UP.cross(arm)*.011
	b.kind=Vector2(41,0)
	b.tint=shade
	b.quad(p-w,p+w,tip+w*.55,tip-w*.55,arm)
	for k in (6 if fine else 4):
		var a:=phase+k*2.39996
		blade(b,p,radial(a)*(.129+.059*sin(phase+k)),h*(.53+.22*cos(a)),.042,shade,fine)
	var tone:=posmod(floori((p.x+.48*sin(p.z*2.4)) * 1.39)+int(j%7==1),4)
	corolla(b,tip,.052+.018*cos(phase),phase,BLOOM[tone],fine)

static func trough(b):
	var rng:=RandomNumberGenerator.new()
	rng.seed=261
	for i in 24:
		var p:=Vector3((i%8-3.5)*.301+rng.randf_range(-.038,.038),.56,(floorf(i/8.)-1.)*.245)
		clump(b,p,i,rng.randf_range(.20,.41),rng.randf_range(0,TAU),true)

static func strip(mat,detail:bool):
	var b=Batch.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=77491 if detail else 20137
	for i in (22 if detail else 32):
		var col:=i%8
		var p:=Vector3((col-3.5)*.384,0.,(floorf(i/8.)-1.5)*.467)
		if detail: p+=Vector3(.123,0,.221)
		p+=Vector3(rng.randf_range(-.08,.08),0,rng.randf_range(-.093,.093))
		var h:=rng.randf_range(.21,.38)+.14*(1.-absf(p.x)*.67)
		clump(b,p,i,h,rng.randf_range(0.,TAU),detail)
		if detail and i%3==1:
			for k in 5:
				blade(b,p,radial(i+k*2.4)*.13,h*(1.04+.073*k),.013,Color("8d9858"),false)
	return b.mesh(mat)
