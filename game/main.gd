extends Node3D
var city=preload("res://world/city.gd").new()
var region=preload("res://world/region.gd").new()
var sky=preload("res://world/sky.gd").new()
var cam=Camera3D.new()
var p
func _ready():
	if not region.read(): return
	add_child(sky)
	add_child(city)
	city.setup(region)
	add_child(cam)
	p=region.project(37.595357,55.857993)
	cam.position=region.point(p,1.78)
	cam.rotation=Vector3(.05,1.86,0)
	city.update_area(p)
	print("EarthWalk Godot 4.8 ",p,city.queue.size())

func _process(_dt):
	if city.queue.size():
		city.pump()
		if not city.queue.size(): print("WORLD ",Time.get_ticks_msec())
