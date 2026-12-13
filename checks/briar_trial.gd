extends SceneTree

# Count lethal hits independently of the season and the end-of-fight receipt.
class EncounterProbe extends "res://code/realm.gd":
	var kills:=0
	func hit(enemy,n,personal:=true):
		var alive:bool=enemy.hp>0
		super.hit(enemy,n,personal)
		if alive and enemy.hp<=0:kills+=1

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
	g=EncounterProbe.new()
	g.name="Aetheria"
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var entries:=OS.get_environment("BRIAR_TEST")
	if entries=="":entries="3,3vs,14hm,14hmvs"
	for label in entries.split(","):
		var id:=label.to_int()
		var healer:=label.contains("m")
		var passive:=label.contains("p")
		var high:=label.contains("h")
		g.set_camera_view(label.contains("v"))
		g.profile.school=6 if healer else 3
		g.profile.healing_path=1
		g.profile.aspect=0
		g.kills=0
		var xp:int=g.season.xp
		g.direct_mode=true
		g.join(id,high)
		await process_frame
		var b:Dictionary=g.enemies[0]
		var live:int=g.companions.size()+1
		var width:=live
		var started:=0
		var hold:=0
		var side:=1
		var thorn=g.get('briar')
		var action:=label.contains("s")
		var low:float=g.hp
		var contacts:=0
		for i in HZ*600:
			if g.run_finished:break
			if thorn and action and thorn.left>0. and thorn.left<=thorn.span-.52 and started==thorn.broken+thorn.struck:
				started+=1
				hold=roundi(HZ*.8)
				side*=-1
				strafe(side,true)
			if hold>0:
				hold-=1
				if hold==0:strafe(side,false)
			if not passive and g.hp>0. and i%4==0:
				if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
				if b.hp>0. and b.node.position.distance_to(g.player.position)<13.9:g.selected_enemy=b
				for key in [7,5,2,3,4,1]:
					if key==7 and g.hp>g.armour*.55:continue
					if not g.spell_blocker(key).is_empty():continue
					g.cast(key,true)
					if g.cooldowns[key]>0.:break
			g._physics_process(1./HZ)
			if thorn and thorn.left>0.:contacts+=1
			low=minf(low,g.hp)
			if i%30==0:
				var count:=int(g.hp>0.)
				for a in g.companions:count+=int(a.hp>0.)
				live=mini(live,count)
			if i%(HZ*6)==0:await process_frame
		if hold>0:strafe(side,false)
		var delta:int=g.season.xp-xp
		print("BATTLE ",label," seconds=",snappedf(g.run_clock,.01)," win=",g.run_finished and g.hp>0.," xp=",delta," lowest hp=",low," min alive=",live," escaped=",thorn.broken if thorn else 0," struck=",thorn.struck if thorn else 0," summons=",b.summons.wave," healing=",roundi(g.meter.restored))
		expect(g.run_finished and g.payout_granted,"finish "+label)
		if thorn:expect(contacts>0,"briar "+label)
		var bonus:int=g.season.expedition_xp(id,high) if g.hp>0. else g.season.FINISH_XP
		print("RECEIPT ",label," defeats=",g.kills," bonus=",bonus," total=",delta)
		expect(g.hp<=0. or g.kills>0,"foes "+label)
		expect(delta==bonus+g.kills*10,"reward "+label)
		expect(g.meter.actors.size()==width,"meter "+label)
		g.record_victory()
		expect(g.season.xp==xp+delta,"once "+label)
		g.city()
		await process_frame
	print("BRIAR_TRIAL checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)

func strafe(side:int,down:bool)->void:
	var k:=InputEventKey.new()
	var a:=KEY_A if side<0 else KEY_E if g.world.mmo else KEY_D
	k.keycode=a
	k.physical_keycode=a
	k.pressed=down
	Input.parse_input_event(k)
	Input.flush_buffered_events()
