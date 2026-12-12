extends SceneTree
# Cold-start progression check with a fresh isolated QA directory.
class Fixture extends "res://code/realm.gd":
	func test_game():
		pass
var g
var faults:=[]
var cold:=OS.get_environment("MODE_LEDGER_RELOAD")=="1"
var path:String
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	path=home.path_join("bonds.cfg")
	if DisplayServer.get_name()!="headless" or OS.get_cmdline_user_args()!=PackedStringArray(["--qa"]) or not home.contains("/work/checks/bonds-") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/") or FileAccess.file_exists(path)!=cold:
		quit(3)
		return
	call_deferred("_start")
func check(v:bool,msg:String)->void:
	if not v and msg not in faults:faults.append(msg)
func _start():
	g=Fixture.new()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	g.save_path=path
	if cold:
		g.load_profile()
		g.season.setup(g)
	else:
		g.direct_mode=true
		g.schools.choose(3)
		for id in [18,19,20]:
			check(not g.owns("stable",id+12),"locked before clear")
			g.join(id,id==19)
			for i in 4500:
				if g.run_finished:break
				if g.hp>0. and i%5==0:
					if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
					for slot in [7,5,2,3,4,1]:
						if slot==7 and g.hp>g.armour*.55:continue
						if not g.spell_blocker(slot).is_empty():continue
						g.cast(slot,true)
						break
				g._physics_process(1./30.)
				if i%150==0:await process_frame
			check(g.run_finished and g.hp>0. and g.payout_granted,"win "+str(id))
			check(g.owns("stable",id+12),"grant")
			check(g.reward_note.contains(g.MOUNTS[id+12]),"message")
			g.city()
			await process_frame
			g.equip("stable",id+12)
			check(g.riding and g.profile.mount==id+12,"equip")
			await process_frame
	for id in [18,19,20]:
		check(g.owns("stable",id+12),"bond persisted")
		check(g.passage_best_ms(id,id==19)>0,"record")
	check(g.profile.mount==32,"mounted choice")
	check(g.season.xp==525,"xp")
	print("BONDS cold=",cold," equipped=",g.profile.mount," xp=",g.season.xp," faults=",faults)
	g.end_session(0 if faults.is_empty() else 1)
