extends PanelContainer
## Shares the visitor navigation grid. The route gets replanned after a
## floor change or a deviation, without searching the graph every frame.
var game
var title
var open_button
var search=LineEdit.new()
var listings=ItemList.new()
var locations=[]
var target=[]
var previous=Vector2.INF
var previous_level=-1
var marks=MultiMeshInstance3D.new()
var suspended=false

func setup(ui):
	game=ui.root
	open_button=ui.button(ui.hud,"FORT   /   Поиск    J",toggle)
	open_button.hide()
	title=ui.label(ui.hud,"",14,ui.MINT,true)
	title.hide()
	ui.hud.add_child(self)
	ui.bind_glass(ui.Glass.behind(self,24.,Color(1.,1.,1.,.69)))
	add_theme_stylebox_override("panel",ui.Glass.surface(Color.TRANSPARENT,24,16,4))
	ui.themed_field(search,8)
	listings.add_theme_stylebox_override("panel",ui.themed_surface(Color("ffffff46"),Color("16161691"),15,10))
	listings.add_theme_stylebox_override("selected",ui.themed_surface(Color("ffffffad"),Color("4a4a4ad0"),9,5))
	listings.add_theme_stylebox_override("selected_focus",ui.themed_surface(Color("ffffffbf"),Color("525252db"),9,5))
	ui.bind_color(listings,"font_color",ui.PAPER,Color("f4f4f4"))
	ui.bind_color(listings,"font_selected_color",ui.MINT,Color("f4f4f4"))
	ui.bind_color(listings,"font_hovered_color",ui.MINT,Color("f4f4f4"))
	var column=VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation",9)
	ui.label(column,"FORT    /    КУДА ИДЁМ?",16,ui.MINT)
	search.placeholder_text="Название магазина или кафе"
	search.custom_minimum_size.y=38
	column.add_child(search)
	listings.size_flags_vertical=Control.SIZE_EXPAND_FILL
	listings.add_theme_constant_override("v_separation",9)
	column.add_child(listings)
	ui.button(column,"Показать путь",select_current,true)
	ui.button(column,"Убрать маршрут",stop)
	ui.button(column,"Закрыть    Esc",toggle)
	search.text_changed.connect(filter_list)
	search.text_submitted.connect(func(_s):select_current())
	listings.item_activated.connect(func(_id):select_current())
	hide()

func layout(w,h):
	var span=mini(392,w-20)
	position=Vector2((w-span)*.5,10)
	size=Vector2(span,h-20)
	open_button.position=Vector2(w-178,106 if w<620. and game.ui.touch_control.enabled else 66)
	open_button.size=Vector2(162,39)
	title.position=Vector2(16,116 if w<670 else 65)

func populate():
	var mall=game.mall
	for i in 2:
		var pt=mall.DOORS[i]-mall.NORMALS[i]*1.7
		locations.append(["Выход   /   "+("Метро" if i else "Парковка"),0,pt])
	locations.append(["Фудкорт",1,Vector2(50,-22)])
	var stores=mall.units.duplicate()
	stores.sort_custom(func(a,b):return a[0].naturalnocasecmp_to(b[0])<0)
	for row in stores:
		locations.append([row[0],row[1],Vector2(row[2].x,row[2].z)])
	var disc=CylinderMesh.new()
	disc.top_radius=.118
	disc.bottom_radius=.118
	disc.height=.009
	disc.radial_segments=10
	var marker=StandardMaterial3D.new()
	marker.albedo_color=Color("009777")
	marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material=marker
	marks.multimesh=MultiMesh.new()
	marks.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	marks.multimesh.mesh=disc
	marks.multimesh.instance_count=96
	marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.hide()

func toggle():
	if visible:
		hide()
		if suspended and game.mall.active: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		return
	if locations.is_empty(): populate()
	suspended=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	search.clear()
	filter_list("")
	show()
	search.grab_focus()

func normalize(s):
	return s.strip_edges().to_lower().replace("ё","е").replace("é","e").replace(".","").replace("’","").replace(" ","")

func filter_list(s):
	var query=normalize(s)
	listings.clear()
	for i in locations.size():
		var row=locations[i]
		if not query.is_empty() and not normalize(row[0]).contains(query): continue
		var id=listings.add_item("0%d    /    %s"%[row[1]+1,row[0]])
		listings.set_item_metadata(id,i)
	if listings.item_count: listings.select(0)
	listings.get_v_scroll_bar().value=0.

func select_current():
	var ids=listings.get_selected_items()
	if ids.is_empty(): return
	target=locations[listings.get_item_metadata(ids[0])]
	previous_level=-1
	toggle()
	game.tell("Идите по зелёным меткам   ·   J изменить маршрут")

func stop():
	target=[]
	title.hide()
	marks.hide()
	if visible: toggle()

func nearest(mall,point):
	var grid=mall.paths[mall.level]
	var c=Vector2i((point/mall.CELL).round())
	for r in 5:
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				if maxi(absi(i),absi(j))!=r: continue
				var id=c+Vector2i(i,j)
				if grid.is_in_boundsv(id) and not grid.is_point_solid(id): return id
	return c

func update_path():
	var m=game.mall
	open_button.visible=m.active and not game.ui.options.visible and not visible
	var roster=game.ui.roster
	if roster.visible:
		roster.position.y=open_button.position.y+(48. if open_button.visible else 0.)
	title.visible=not target.is_empty() and open_button.visible and not game.ui.stats.visible
	marks.visible=not target.is_empty() and not m.ride and previous_level==m.level
	if target.is_empty() or m.ride or visible: return
	if previous_level==m.level and previous.distance_squared_to(m.pos)<.49: return
	previous=m.pos
	previous_level=m.level
	var goal=target[2]
	var interlevel=m.level!=target[1]
	var tip=""
	if interlevel:
		var side=-1 if m.pos.x<0 else 1
		goal=Vector2(side*(35.2 if m.level==0 else 16.8),-15.98 if m.level==0 else -18.02)
		tip="  /  "+("вверх" if m.level==0 else "вниз")
	var path=m.paths[m.level].get_point_path(nearest(m,m.pos),nearest(m,goal))
	var count=mini(path.size(),96)
	marks.multimesh.visible_instance_count=count
	var length=0.
	for i in path.size():
		if i: length+=path[i-1].distance_to(path[i])
		if i<count:
			marks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(path[i].x,m.H*m.level+.047,path[i].y)))
	var distance="%d м"%ceili(length) if path.size() else "выйдите в проход"
	if goal.distance_to(m.pos)<1.9: distance="E" if interlevel else "вы на месте"
	title.text="%s  ·  %s%s"%[target[0],distance,tip]
	title.reset_size()
