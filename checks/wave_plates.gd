extends SceneTree

# The five captains share island 9, but their mounts use different joints.
# Regenerate only with --bake-wave-plates in a source project.
const Mantle = preload("res://code/boss_mantle.gd")
const SLOTS:={"beastC":[47,24,46],"beastJ":[3],"beastS":[8],"beastW":[6,13],"beastD":[6,13]}
const DIR:="res://assets/tideplate/"
var errors:=[]
var count:=0
func expect(ok:bool,what:String):
	count+=1
	if not ok:errors.append(what)
func _initialize():
	if DisplayServer.get_name()!="headless":quit(3);return
	var bake:=OS.get_cmdline_user_args()==PackedStringArray(["--bake-wave-plates"]) and not OS.has_feature("template")
	var donor:Resource=load(DIR+"09.res")
	var original:String=donor.get_meta("asset")
	print("Original site 9 ",original)
	expect(original in SLOTS,"original")
	for model:String in SLOTS:
		var joints:Array=SLOTS[model]
		var geometry:={}
		for joint:int in joints:geometry[joint]=Mantle.new()._forge(model,9,joint)
		if bake and model!=original:
			var resource:=Resource.new()
			resource.set_meta("asset",model)
			resource.set_meta("site",9)
			resource.set_meta("revision",Mantle.CAST_REVISION)
			resource.set_meta("plates",geometry)
			var path:=DIR+"wave_"+model+".res"
			if FileAccess.file_exists(path):
				print("Already present ",path)
			else:expect(ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)==OK,model+" write")
		if bake:continue
		Mantle._restore(model,9,joints)
		for joint:int in joints:
			var key:="%s/9/%d"%[model,joint]
			var stored:ArrayMesh=Mantle._forms.get(key)
			expect(stored!=null,key+" prebuilt")
			if not stored:continue
			var base:ArrayMesh=geometry[joint]
			var a:=stored.surface_get_arrays(0)
			var b:=base.surface_get_arrays(0)
			for i in a.size():
				expect(a[i]==b[i],key+" channel "+str(i))
			var m:=stored.surface_get_material(0) as StandardMaterial3D
			var ref:=base.surface_get_material(0) as StandardMaterial3D
			expect(m and m.vertex_color_use_as_albedo and m.vertex_color_is_srgb and m.cull_mode==ref.cull_mode and is_equal_approx(m.roughness,ref.roughness) and is_equal_approx(m.metallic,ref.metallic),key+" metal")
	print("WAVE PLATES checks=",count," errors=",errors)
	quit(0 if errors.is_empty() else 1)
