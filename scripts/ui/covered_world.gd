class_name CoveredWorld
extends RefCounted
## Stops the valley being drawn while a screen that fills the view covers it.
## The climbing screen is solid from edge to edge, but the park under it (its
## ground, trees, lights, weather and the light passes over them) was still
## drawn in full every frame, which took longer than the wall itself.
##
##   var _under := CoveredWorld.new()
##   _under.cover(self)     # once the screen shows and nothing shows past it
##   _under.uncover()       # before it goes
##
## Only the drawing stops: nothing's visible property changes and no signal
## fires, so the world's scripts run on as they did. Anything that shows
## itself meanwhile is simply drawn, unseen, as before.

## True while something has the world covered: for the passes that draw into
## viewports of their own (CloudShadows, RadianceGI), which hiding can't stop.
static var active := false

var _covered := false
var _world: Node2D
## CanvasLayers below the screen.
var _layers: Array[CanvasLayer] = []


## Stops drawing the world and every layer below [param screen].
func cover(screen: CanvasLayer) -> void:
	if _covered or screen == null or not screen.is_inside_tree():
		return
	_world = screen.get_tree().get_first_node_in_group("world") as Node2D
	if _world == null:
		return
	_covered = true
	active = true
	for node in _world.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer.layer < screen.layer and layer.get_viewport() == screen.get_viewport():
			_layers.append(layer)
	_draw_world(false)


## Draws the world again, as it is now.
func uncover() -> void:
	if not _covered:
		return
	_covered = false
	active = false
	_draw_world(true)
	_layers.clear()
	_world = null


func _draw_world(on: bool) -> void:
	if is_instance_valid(_world):
		RenderingServer.canvas_item_set_visible(_world.get_canvas_item(), on and _world.visible)
	for layer in _layers:
		if not is_instance_valid(layer):
			continue
		for child in layer.get_children():
			if child is CanvasItem:
				RenderingServer.canvas_item_set_visible(child.get_canvas_item(), on and layer.visible and child.visible)
