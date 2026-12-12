extends SceneTree
var g
var checks:=0
var bad:=[]
func _initialize():
	var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if not (DisplayServer.get_name()=="headless" and OS.get_cmdline_user_args()==PackedStringArray(["--free-flight"]) and home.contains("/work/checks/nocturne-") and ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(home+"/")):
		quit(2)
		return
	start.call_deferred()

func expect(b:bool,m:String):
	checks+=1
	if not b:bad.append(m)

func start():
	g=load("res://code/realm.gd").new()
	root.add_child(g)
	g.set_physics_process(false)
	var m=g.music
	m.set_process(false)
	await process_frame
	var position:Vector3=g.player.position
	expect(g.direct_mode and g.profile.music_level==1,"defaults")
	for n in 43:
		if n<=2:g.player.position.x=[position.x,-5.,125.][n]
		g.town=n<14
		g.gates.current=clampi(n,0,10) if n>=3 and n<14 else 0
		g.gates.wing=n if n in [11,12,13] else 0
		g.site=n-22 if n>=40 else clampi(n-14,0,17)
		g.arena.state="battle" if n>=32 and n<=37 else "lobby" if n==39 else ""
		g.arena.map_id=clampi(n-32,0,5)
		g.endless.active=n==38
		expect(m.place(g)==n,"context "+str(n))
		for i in 45:m._process(.1)
		var idx:int=m.cues.find(n)
		expect(idx>=0 and m.active==n,"tracking "+str(n))
		if idx>=0:
			var deck:AudioStreamPlayer=m.decks[idx]
			expect(deck.playing and deck.stream.loop and deck.stream.get_length()>60.,"stream "+str(n))
			expect(deck.volume_db>-20. and deck.volume_db< -10.,"mix "+str(n))
			expect(m.cues[1-idx]==-1,"crossfade "+str(n))
			if n==0:
				deck.seek(deck.stream.get_length()-.09)
				await create_timer(.4).timeout
				expect(deck.playing and deck.get_playback_position()<1.,"loop at end")
		await process_frame
	g.endless.active=false
	g.arena.state=""
	g.town=true
	g.player.position=position
	g.hud.open("pause")
	await process_frame
	var b:Button=g.hud.find_child("MusicLevel",true,false)
	expect(b!=null,"pause button")
	if b:
		for level in [2,0,1]:
			b.pressed.emit()
			for i in 44:m._process(.1)
			expect(g.profile.music_level==level and b.text.ends_with(m.LEVELS[level]),"music selector")
			expect(m.active==(-1 if level==0 else 0),"toggle")
			if level==0:expect(not m.decks[0].playing and not m.decks[1].playing,"both silent")
	g.hud.close()
	for family in 15:
		for slot in range(1,6):
			var aspect:int=maxi(family-11,0)
			g.spell_voice(g.Schools.ASPECT_SCHOOLS[aspect] if aspect else mini(6,family),slot,aspect,maxi(0,family-6))
			var clip=g.spell_clips.get(10*family+slot)
			expect(clip!=null and not clip.loop and clip.get_length()>.2,"clip "+str(family)+" "+str(slot))
			var node=g.get_child(-1)
			expect(node is AudioStreamPlayer and node.playing and node.stream==clip,"sound player")
			node.stop()
			node.queue_free()
		await process_frame
	expect(g.spell_clips.size()==75,"all families")
	print("NOCTURNE checks=",checks," failures=",bad)
	g.end_session(0 if bad.is_empty() else 3)
