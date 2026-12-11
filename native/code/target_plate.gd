extends CanvasLayer

class PlateFace extends Node2D:
	const TITLE=preload("res://art/cinzel.ttf")
	const TEXT=preload("res://art/sourcesans3.ttf")
	var status_font=FontVariation.new()
	var target:Dictionary
	func _init():
		status_font.base_font=TEXT
		status_font.variation_opentype={0x77676874:620}

	func _draw():
		if target.is_empty():return
		var effects=PackedStringArray()
		if target.frozen>0:effects.append("Frostbind %.1fs"%(ceilf(target.frozen*10.)*.1))
		if target.mark>0:effects.append("Marked %.1fs"%(ceilf(target.mark*10.)*.1))
		var status="   ·   ".join(effects)
		var width=ceilf(status_font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+20.
		var ordinary:bool=not target.boss
		if ordinary:
			width=maxf(width,TITLE.get_string_size(target.tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24.)
		var height=(28. if ordinary else 0.)+(19. if not status.is_empty() else 0.)
		var silver=Color("#b8c5c6")
		if height>0:
			var top=-height-9.
			draw_rect(Rect2(-width*.5,top,width,height),Color("#0c171deb"))
			draw_line(Vector2(-width*.5,top),Vector2(width*.5,top),Color("#7e909793"))
			if ordinary:
				draw_string(TITLE,Vector2(-width*.5,top+16.),target.tag,HORIZONTAL_ALIGNMENT_CENTER,width,15,Color("#dce3e1"))
				var bar=Rect2(-width*.5+9.,top+21.,width-18.,3.)
				draw_rect(bar,Color("#443c3a"))
				bar.size.x*=clampf(target.hp/target.max_hp,0.,1.)
				draw_rect(bar,Color("#ad7262"))
			if not status.is_empty():
				draw_string(status_font,Vector2(-width*.5,-14.),status,HORIZONTAL_ALIGNMENT_CENTER,width,15,Color("#cee7ef"))
		draw_colored_polygon(PackedVector2Array([Vector2(-5,-7),Vector2(5,-7),Vector2(0,-1)]),Color("#15252c"))
		draw_polyline(PackedVector2Array([Vector2(-5,-7),Vector2(0,-1),Vector2(5,-7)]),silver,1.5,true)

var game
var face=PlateFace.new()

func setup(owner_game):
	game=owner_game
	layer=0
	add_child(face)
	face.hide()

func _process(_dt):
	refresh()

func refresh():
	var target:Dictionary=game.selected_enemy
	if game.town or game.hud.page!="" or target.is_empty() or target.hp<=0:
		face.hide();face.target={};return
	var point:Vector3=target.node.global_position+Vector3.UP*(target.plate_height+.16)
	if game.world.camera.is_position_behind(point):face.hide();return
	var screen:Vector2=game.world.camera.unproject_position(point)
	if not get_viewport().get_visible_rect().has_point(screen):face.hide();return
	face.target=target
	face.position=screen.round()
	face.show()
	face.queue_redraw()
