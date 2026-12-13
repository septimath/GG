extends RefCounted
## A single opaque, depth-tested sign batch per tile. Glyphs have real
## advances and share a 1024² Golos atlas, independent of the optional POIs.
const Batch=preload("res://world/batch.gd")
var metrics:Dictionary={}
var ink:=ShaderMaterial.new()
var batch
var written:=0

func setup():
	if not FileAccess.file_exists("res://data/lettering.json"): return
	metrics=JSON.parse_string(FileAccess.get_file_as_string("res://data/lettering.json"))
	var img:=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/lettering.bin"))!=OK:
		metrics.clear()
		return
	img.generate_mipmaps()
	ink.shader=preload("res://art/lettering.gdshader")
	ink.set_shader_parameter("atlas",ImageTexture.create_from_image(img))

func begin():
	written=0
	batch=null

func line(center:Vector3,yaw:float,words:String,height:float,max_width:float,color:Color):
	if metrics.is_empty() or words.is_empty(): return
	if not batch: batch=Batch.new()
	var span:=0.
	for c in words: span+=metrics.get(c,metrics[" "])[4]
	if span<=0.: return
	var scale:=minf(height/46.,max_width/span)
	var pen:=-span*.5
	var right:=Vector3(cos(yaw),0.,-sin(yaw))
	var normal:=Vector3(sin(yaw),0.,cos(yaw))
	batch.tint=color
	for c in words:
		var glyph:Array=metrics.get(c,metrics[" "])
		if c!=" ":
			var tl:Vector3=center+(right*(pen+glyph[3])+Vector3.UP*37.)*scale
			var across:Vector3=right*glyph[2]*scale
			var down:=Vector3.DOWN*84.*scale
			var uv:=Vector2(glyph[0],glyph[1])/1024.
			batch.quad(tl,tl+across,tl+across+down,tl+down,normal,uv,uv+Vector2(glyph[2],84.)/1024.)
		pen+=glyph[4]
	written+=1

func finish(parent):
	if not batch: return
	var node=batch.attach(parent,ink)
	if node:
		node.name="StreetLettering"
		# Godot measures to the center of the tile-wide batch, not to each word.
		node.visibility_range_end=372.
		node.visibility_range_end_margin=14.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch=null
