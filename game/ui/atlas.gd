extends Control

signal picked(point)
const ACCENT=Color("066d6e")
const NAMES=["Отрадное","ВДНХ","Бабушкинский","Бибирево","Северный","Хачатуряна","FORT","Байконур","Сцена","Аллея","Магазины","Метро","Отрада","Римского-Корсакова, 11","Хачатуряна, 12к1","Каргопольская, 14","Часовня","СК Отрадное","Сквер · Аэропорт","Школа Гречанинова","Сквер · Воркаут","ТЦ ВВС","Сквер · Тренажёры","FORT · метро","Санникова, 17","Школа · Северный, 1А","Школа · Северный, 11","Школа · Алтуфьевское, 12к1","Школа № 1554 · Пестеля, 5","Школа № 1554 · Пестеля, 9А","Декабристов, 26А · отделение № 950","Северный бульвар · зелёная полоса","Каргопольская, 11к1 · угол","Каргопольская, 11к1 · витрины","Санникова, 17 · двор","Сквер · Санникова / Хачатуряна","Green Park · Сельскохозяйственная","Green Park · бульвар"]
const SPOTS=[[37.595357,55.857993],[37.6358,55.8308],[37.664,55.8700],[37.605,55.883],[37.55,55.9495],[37.59463,55.85827],
	[37.6021308,55.86409499],[37.604694,55.864421],[37.600931,55.860890],
	[37.59842345,55.85955588],[37.594143,55.858078],[37.605457,55.864460],[37.587180,55.851952],[37.6017478,55.8740063],[37.5957918,55.8581045],[37.59207737,55.86333393],[37.60487311,55.86268882],[37.59407871,55.85750242],[37.59939425,55.86180650],[37.60514718,55.86702059],[37.59976570,55.86118599],[37.60428392,55.86281415],[37.60074716,55.86150999],[37.60371118,55.86290280],[37.60085622,55.86392110],[37.6022111665,55.8665310716],[37.60907484,55.86830980],[37.5886190645,55.8551534013],[37.61369019,55.86404371],[37.61270704,55.86545734],[37.6090109515,55.8608033512],[37.605120,55.867103],[37.591702,55.863354],[37.59176985,55.86326320],[37.599593,55.863862],[37.59582387,55.85904799],[37.62602,55.85409],[37.62307,55.85490]]
var region
var zoom=.105
var center=Vector2.ZERO
var pin=Vector2.ZERO
var map_area:=Rect2()
var dragging=false
var anchor=Vector2.ZERO
var detail:FileAccess
var tiles:Array=[]
var span:=0.
var cache:Dictionary={}

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visibility_changed.connect(release_tiles)
	if not FileAccess.file_exists("res://data/atlas_tiles.json"): return
	var index=JSON.parse_string(FileAccess.get_file_as_string("res://data/atlas_tiles.json"))
	detail=FileAccess.open("res://data/atlas_tiles.bin",FileAccess.READ)
	if detail and index:
		tiles=index.tiles
		span=index.span

func release_tiles():
	if not is_visible_in_tree():
		cache.clear()
		dragging=false

func load_tile(entry:Array) -> Texture2D:
	detail.seek(int(entry[0]))
	var img:=Image.new()
	if img.load_webp_from_buffer(detail.get_buffer(int(entry[1])))!=OK: return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func draw_detail(view:Rect2) -> Array:
	# The overview stays underneath during panning and while tiles decode.
	var visible_tiles:Dictionary={}
	var streets:Array=[]
	var budget:=4
	var more:=false
	var level:=1 if zoom>.35 else 0
	var divisions:=level+1
	var side:=span/divisions
	if zoom>=.10:
		for tile in tiles:
			var origin:=Vector2(tile[0],tile[1])
			if not view.intersects(Rect2(origin,Vector2.ONE*span)): continue
			if zoom>.25: streets.append_array(tile[3])
			for i in divisions*divisions:
				var corner:=origin+Vector2(i%divisions,floori(float(i)/divisions))*side
				if not view.intersects(Rect2(corner,Vector2.ONE*side)): continue
				var entry:Array=tile[2][level][i]
				var id:=int(entry[0])
				if not cache.has(id):
					if budget<=0:
						more=true
						continue
					cache[id]=load_tile(entry)
					budget-=1
				visible_tiles[id]=cache[id]
				var a:Vector2=screen(corner).round()
				var b:Vector2=screen(corner+Vector2.ONE*side).round()
				if cache[id]: draw_texture_rect(cache[id],Rect2(a,b-a),false)
	cache=visible_tiles
	if more: queue_redraw.call_deferred()
	return streets

func draw_streets(streets:Array,occupied:Array):
	var font:=preload("res://ui/golos/GolosText.ttf")
	var used:Dictionary={}
	for street in streets:
		var label:String=street[1]
		if used.has(label) or street[0]*zoom<60.: continue
		var pt:Vector2=screen(Vector2(street[2],street[3]))
		if not map_area.has_point(pt): continue
		var width:=font.get_string_size(label,0,-1,14).x
		if width>street[0]*zoom*1.3: continue
		var transform:=Transform2D(street[4],pt)
		var bounds:Rect2=transform*Rect2(-width*.5-6,-12,width+12,24)
		if not map_area.encloses(bounds): continue
		if occupied.any(func(r):return r.intersects(bounds)): continue
		occupied.append(bounds)
		used[label]=true
		draw_set_transform_matrix(transform)
		var start:=Vector2(-width*.5,5)
		draw_string_outline(font,start,label,0,-1,14,4,Color("ffffffed"))
		draw_string(font,start,label,0,-1,14,Color("3e5761"))
	draw_set_transform_matrix(Transform2D.IDENTITY)

func choose(i):
	pin=region.project(SPOTS[i][0],SPOTS[i][1])
	center=pin
	zoom=.66 if i>=6 else .105
	picked.emit(pin)
	queue_redraw()

func screen(p):
	return (p-center)*zoom+map_area.get_center()

func scale_at(factor,at):
	var next=clampf(zoom*factor,.025,.92)
	center+=(at-map_area.get_center())*(1./zoom-1./next)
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
					picked.emit(center+(e.position-map_area.get_center())/zoom)
					queue_redraw()
	if e is InputEventMouseMotion and dragging:
		center=(center-e.relative/zoom).clamp(-region.HALF,region.HALF)
		queue_redraw()

func _draw():
	if not region: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("c9d9d5"))
	draw_texture_rect(region.atlas,Rect2(screen(-region.HALF),region.HALF*2*zoom),false)
	var streets:=draw_detail(Rect2(center-map_area.get_center()/zoom,size/zoom))
	for part in region.rings:
		for ring in part:
			var line=PackedVector2Array()
			for p in ring: line.append(screen(p))
			draw_polyline(line,Color("ffffff99"),5,true)
			draw_polyline(line,ACCENT,2,true)
	var font=preload("res://ui/golos/GolosText.ttf")
	var occupied=[Rect2(screen(pin)-Vector2(41,41),Vector2(82,82)),Rect2(size.x-142,0,142,217),
		Rect2(map_area.position.x,0,340 if size.x>840 else 166,72),Rect2(map_area.position.x,map_area.end.y-80,130,80)]
	for i in (SPOTS.size() if zoom>.42 else 5):
		var pt=screen(region.project(SPOTS[i][0],SPOTS[i][1]))
		if not map_area.has_point(pt): continue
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
	draw_streets(streets,occupied)
	var p=screen(pin)
	draw_circle(p,38,Color("08b48430"),true,-1,true)
	draw_circle(p,38,ACCENT,false,1,true)
	draw_circle(p,13,Color.WHITE,true,-1,true)
	draw_circle(p,9,Color("00825b"),true,-1,true)
	draw_circle(p,3,Color.WHITE,true,-1,true)
	var distance=100 if zoom>.44 else (500 if zoom>.08 else 2000)
	var start=Vector2(map_area.position.x+23,map_area.end.y-47)
	draw_line(start,start+Vector2(distance*zoom,0),ACCENT,3)
	draw_string(font,start-Vector2(0,7),str(distance)+" м",0,-1,14,ACCENT)
