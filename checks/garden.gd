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
func key(code:Key):
	for pressed in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.physical_keycode=code
		k.pressed=pressed
		root.push_input(k,true)
func _start():
	root.size=Vector2i(1440,810)
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	var shore=preload("res://code/salt_shore.gd")
	var score=preload("res://code/encounter_score.gd")
	var image:Image=shore.texture().get_image()
	var pos:=Vector3(-42.25,0.,1.26)
	for kind in ["undertow","starburst","shards","claw","bell","choir","tide","breath"]:
		var warning=g.magic.boss_warning(pos,Vector3.RIGHT,kind,2.1,3.,-1.,9.,-42.)
		var h:={"kind":kind,"r":2.1,"pos":pos,"aim":Vector3.RIGHT,"left":1.}
		warning.set_cast(.99,true)
		if kind not in ["tide","breath"]:
			expect(warning.bed.mesh.get_surface_count()==1 and warning.bed.mesh.get_aabb().size.y>0.1,"root "+kind)
			expect(warning.marks[0].get_instance_shader_parameter("source_position")==Vector2(pos.x,pos.z),"origin")
			warning.join_disks([pos,pos+Vector3.RIGHT*2.],h.r)
			expect(warning.neighbors.size()==1,"neighbors")
		if kind in shore.KINDS:
			for i in 1024:
				var turn:=i/1024.
				var sample:=fposmod(turn-pos.x*.21-pos.z*.125,1.)*256.
				var p:=floori(sample)
				var limit:float=h.r*lerpf(image.get_pixel(p,0).r,image.get_pixel((p+1)%256,0).r,sample-p)
				var dir:=Vector3(cos(turn*TAU),0,sin(turn*TAU))
				expect(score.covers(pos+dir*(limit-.01),g,h),"hit "+kind)
				expect(not score.covers(pos+dir*(limit+.01),g,h),"safe "+kind)
		if kind=="bell":
			expect(not score.covers(pos,g,h) and score.covers(pos+Vector3.RIGHT*1.1,g,h),"refuge")
		warning.receding=true
		warning.retreat(.05)
		expect(warning.marks.front().get_instance_shader_parameter("fall")>.8,"fade")
		g.magic.advance(5.)
		expect(not is_instance_valid(warning) or warning.is_queued_for_deletion(),"release")
		await process_frame
	var chord=preload("res://code/choir_field.gd").new(g.magic,[pos,pos,pos+Vector3.RIGHT*2.],2.,1.)
	expect(chord.covers(pos+Vector3.RIGHT) and not chord.covers(pos-Vector3.RIGHT*2.1) and chord.points.size()==2,"choir")
	g.magic.clear()
	print("GARDEN checks=",checks," errors=",failures)
	g.end_session(0 if failures.is_empty() else 1)
