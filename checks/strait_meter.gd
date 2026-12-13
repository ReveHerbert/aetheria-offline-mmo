extends "strait_skirmish.gd"

const MeterPanel = preload("res://code/damage_panel.gd")
func _play():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	a=g.arena
	g.arena_lobby()
	a.battleground(true)
	await process_frame
	var v=a.view
	check(a.size_mode==10 and a.units.size()==20,"ten on each team")
	var hp:float=a.units[0].hp
	for dimensions in [Vector2i(1440,810),Vector2i(1920,810),Vector2i(1080,810),Vector2i(1280,720),Vector2i(3840,2160)]:
		root.size=dimensions
		await process_frame
		for fallen in [false,true]:
			a.units[0].hp=0. if fallen else hp
			v._layout()
			v._plates.clear()
			var z:float=minf(1.,v._zoom)
			var view:Vector2=v.size
			var open:Rect2=MeterPanel._box(view/z,5,[])
			for blocked in [false,true]:
				if blocked:
					var plate:Vector2=((open.get_center()-Vector2(28,12))*z-v._origin)/v._zoom
					v._plates[99]=Rect2(plate,Vector2(56,24))
				var areas:=MeterPanel._avoid(g)
				for id in 20:
					var row:Rect2=v._boxes["unit%d"%id]
					row=Rect2(v._origin+row.position*v._zoom,row.size*v._zoom)
					check(areas[id/10].encloses(row),"roster %d"%id)
				var clock:Rect2=v._strait_score_box()
				check(areas[3].is_equal_approx(Rect2(v._origin+clock.position*v._zoom,clock.size*v._zoom)),"clock")
				var box:=MeterPanel._scaled_box(view,5,areas,z)
				check(box.has_area() and Rect2(Vector2.ZERO,view).encloses(box),"bounds")
				for rect in areas:check(not box.intersects(rect.grow(5.)),"clear")
				if blocked:
					check(box.end.x<view.x*.5 or box.end.y<open.get_center().y*z,"move above or opposite")
				else:check(box.position.x>view.x*.5,"right corner")
	a.units[0].hp=hp
	a.leave()
	await process_frame
	print("STRAIT METER ",n," failures=",bad)
	g.end_session(0 if bad.is_empty() else 1)
