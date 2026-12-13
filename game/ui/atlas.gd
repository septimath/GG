extends Control

signal picked(point)
const ACCENT=Color("135c52")
const NAMES=["Отрадное","ВДНХ","Бабушкинский","Бибирево","Северный","Хачатуряна","FORT","Байконур","Сцена","Аллея","Магазины","Метро","Отрада","Римского-Корсакова, 11","Хачатуряна, 12к1","Каргопольская, 14","Часовня","СК Отрадное","Сквер · Аэропорт","Школа Гречанинова","Сквер · Воркаут","ТЦ ВВС","Сквер · Тренажёры","FORT · метро","Санникова, 17","Школа · Северный, 1А","Школа · Северный, 11","Школа · Алтуфьевское, 12к1","Школа № 1554 · Пестеля, 5","Школа № 1554 · Пестеля, 9А","Декабристов, 26А · отделение № 950","Северный бульвар · зелёная полоса","Каргопольская, 11к1 · угол","Каргопольская, 11к1 · витрины","Санникова, 17 · двор","Сквер · Санникова / Хачатуряна","Green Park · Сельскохозяйственная","Green Park · бульвар"]
const SPOTS=[[37.595357,55.857993],[37.6358,55.8308],[37.664,55.8700],[37.605,55.883],[37.55,55.9495],[37.59463,55.85827],
	[37.6021308,55.86409499],[37.604694,55.864421],[37.600931,55.860890],
	[37.59842345,55.85955588],[37.594143,55.858078],[37.605457,55.864460],[37.587180,55.851952],[37.6017478,55.8740063],[37.5957918,55.8581045],[37.59207737,55.86333393],[37.60487311,55.86268882],[37.59407871,55.85750242],[37.59939425,55.86180650],[37.60514718,55.86702059],[37.59976570,55.86118599],[37.60428392,55.86281415],[37.60074716,55.86150999],[37.60371118,55.86290280],[37.60085622,55.86392110],[37.6022111665,55.8665310716],[37.60907484,55.86830980],[37.5886190645,55.8551534013],[37.61369019,55.86404371],[37.61270704,55.86545734],[37.6090109515,55.8608033512],[37.605120,55.867103],[37.591702,55.863354],[37.59176985,55.86326320],[37.599593,55.863862],[37.59582387,55.85904799],[37.62602,55.85409],[37.62307,55.85490]]
var region
var zoom=.105
var center=Vector2.ZERO
var pin=Vector2.ZERO
var dragging=false
var anchor=Vector2.ZERO

func choose(i):
	pin=region.project(SPOTS[i][0],SPOTS[i][1])
	center=pin
	zoom=.66 if i>=6 else .105
	picked.emit(pin)
	queue_redraw()

func screen(p):
	return (p-center)*zoom+size*.5

func scale_at(factor,at):
	var next=clampf(zoom*factor,.025,.92)
	center+=(at-size*.5)*(1./zoom-1./next)
	zoom=next
	queue_redraw()

func _gui_input(e):
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [4,5]:
			scale_at(1.35 if e.button_index==4 else 1./1.35,e.position)
		if e.button_index==1:
			if e.pressed:
				anchor=e.position
				dragging=true
			elif dragging:
				dragging=false
				if anchor.distance_to(e.position)<5:
					picked.emit(center+(e.position-size*.5)/zoom)
					queue_redraw()
	if e is InputEventMouseMotion and dragging:
		center=(center-e.relative/zoom).clamp(-region.HALF,region.HALF)
		queue_redraw()

func _draw():
	if not region: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("c9d9d5"))
	draw_texture_rect(region.atlas,Rect2(screen(-region.HALF),region.HALF*2*zoom),false)
	for part in region.rings:
		for ring in part:
			var line=PackedVector2Array()
			for p in ring: line.append(screen(p))
			draw_polyline(line,Color("ffffff99"),5,true)
			draw_polyline(line,ACCENT,2,true)
	var font=preload("res://ui/golos/GolosText.ttf")
	var occupied=[]
	for i in (SPOTS.size() if zoom>.42 else 5):
		var pt=screen(region.project(SPOTS[i][0],SPOTS[i][1]))
		if pt.distance_to(screen(pin))<60: continue
		draw_circle(pt,5,Color.WHITE)
		draw_circle(pt,3,ACCENT)
		var bounds=Rect2(pt+Vector2(6,-16),Vector2(font.get_string_size(NAMES[i],0,-1,15).x+12.,28))
		var overlap:=false
		for area in occupied:
			if bounds.intersects(area): overlap=true
		if overlap or bounds.end.x>size.x or bounds.position.y<0: continue
		occupied.append(bounds)
		draw_string_outline(font,pt+Vector2(10,5),NAMES[i],0,-1,15,4,Color.WHITE)
		draw_string(font,pt+Vector2(10,5),NAMES[i],0,-1,15,ACCENT)
	var p=screen(pin)
	draw_circle(p,38,Color("11756033"),true,-1,true)
	draw_circle(p,38,ACCENT,false,1,true)
	draw_circle(p,13,Color.WHITE,true,-1,true)
	draw_circle(p,9,Color("dc5a31"),true,-1,true)
	draw_circle(p,3,Color.WHITE,true,-1,true)
	var distance=100 if zoom>.44 else (500 if zoom>.08 else 2000)
	var start=Vector2(23,size.y-47)
	draw_line(start,start+Vector2(distance*zoom,0),ACCENT,3)
	draw_string(font,start-Vector2(0,7),str(distance)+" м",0,-1,14,ACCENT)
