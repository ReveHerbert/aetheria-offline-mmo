extends SceneTree
var g
var failures:=[]
var checks:=0
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if DisplayServer.get_name()!="headless" or not home.contains("/work/checks/cypress-") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]) or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/"):
		quit(3)
		return
	call_deferred("_start")
func expect(ok:bool,msg:String):
	checks+=1
	if not ok and msg not in failures:
		failures.append(msg)
		print("FAIL ",msg)
# Full runs with the normal clocks, health and damage. Do not write a profile.
const HZ:=30
func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var entries:=OS.get_environment("GRAND_TEST")
	if entries=="":entries="14,17h"
	for label in entries.split(","):
		var id:=label.to_int()
		var healer:=label.contains("m")
		var passive:=label.contains("p")
		var high:=label.contains("h")
		g.set_camera_view(label.contains("v"))
		g.profile.school=6 if healer else 3
		g.profile.healing_path=1
		g.profile.aspect=0
		var xp:int=g.season.xp
		g.join(id,high,true)
		await process_frame
		var b:Dictionary=g.enemies[0]
		var live:=40
		var max_pressure:=0.
		var low:float=g.hp
		var contacts:=0
		for i in HZ*300:
			if g.run_finished:break
			if not passive and g.hp>0. and i%4==0:
				if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
				if b.hp>0. and b.node.position.distance_to(g.player.position)<13.9:g.selected_enemy=b
				for key in [7,5,2,3,4,1]:
					if key==7 and g.hp>g.armour*.55:continue
					if not g.spell_blocker(key).is_empty():continue
					g.cast(key,true)
					if g.cooldowns[key]>0.:break
			g._physics_process(1./HZ)
			if g.toll.left>0.:
				contacts+=1
				max_pressure=maxf(max_pressure,g.toll.BREAK-g.toll.shield)
			low=minf(low,g.hp)
			if i%30==0:
				var count:=int(g.hp>0.)
				for a in g.companions:count+=int(a.hp>0.)
				live=mini(live,count)
			if i%(HZ*6)==0:await process_frame
		var delta:int=g.season.xp-xp
		print("BATTLE ",label," seconds=",snappedf(g.run_clock,.01)," win=",g.hp>0.," xp=",delta," lowest hp=",low," min alive=",live," tolls broken=",g.toll.broken," sounded=",g.toll.sounded," charge=",max_pressure," summons=",b.summons.wave," healing=",roundi(g.meter.restored))
		expect(g.run_finished and g.payout_granted,"finish "+label)
		expect(contacts>0 and g.toll.turn>0,"toll "+label)
		expect(delta==(g.season.expedition_xp(id,high) if g.hp>0. else g.season.FINISH_XP),"reward "+label)
		expect(g.meter.actors.size()==40,"meter "+label)
		g.record_victory()
		expect(g.season.xp==xp+delta,"once "+label)
		g.city()
		await process_frame
	print("GRAND_TRIAL checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
