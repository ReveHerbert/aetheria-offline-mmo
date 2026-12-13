extends SceneTree
# Compare every vertex of an instanced, unit-size link against the original
# per-link cylinder. The Dummy renderer cannot report rendered pixels.
const Spells=preload("res://code/magic.gd")
var failures:=[]
var checks:=0
var max_delta:=0.
var total:=0
func expect(ok:bool,what:String):
	checks+=1
	if not ok and not failures.has(what):failures.append(what)

func reference(a:Vector3,b:Vector3,w:float,links:Array):
	var delta:=b-a
	if delta.length_squared()<.0001:return
	var part:=CylinderMesh.new()
	part.radial_segments=5
	part.rings=0
	part.top_radius=w*.69
	part.bottom_radius=w
	part.height=delta.length()
	var pose:=Transform3D(Basis(Quaternion(Vector3.UP,delta.normalized())),a+delta*.5)
	var original:PackedVector3Array=part.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
	links.append(pose*original)

func _initialize():
	if DisplayServer.get_name()!="headless":quit(3);return
	call_deferred("_probe")

func _probe():
	var magic:=Spells.new()
	root.add_child(magic)
	var start:=Vector3(3.2,2.7,-2.14)
	var points:Array[Vector3]=[]
	for i in 10:points.append(Vector3(-5.-i*.95,1.,3.7-i*.59))
	var gold:=Color("f4b76e")
	magic.volley(start,points,gold,.021)
	expect(magic.flashes.size()==1,"single bell")
	var arc=magic.flashes[0].node
	expect(arc is MultiMeshInstance3D and arc.multimesh.instance_count==120,"links")
	expect(arc.material_override==magic.material(gold) and arc.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"ink")
	var unit:PackedVector3Array=arc.multimesh.mesh.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
	for width:float in [.013,.021,.043,.067]:
		for to in points+[start+Vector3.DOWN*6.,start,start+Vector3.UP*.0003,Vector3(-84.,1.,.11)]:
			var b:Vector3=to
			var poses:Array[Transform3D]=[]
			Spells._trace_arc(poses,start,b,width,width<.02)
			var links:=[]
			var prev:=start
			var span:=b-start
			var lateral:=Vector3(span.z,0,-span.x).normalized()
			for i in range(1,11):
				var u:=i*.1
				var spread:=sin(u*PI)
				var p:=start.lerp(b,u)+Vector3.UP*spread*(.1+.25*sin(47*u))+lateral*sin(89*u)*spread*.22
				reference(prev,p,width,links)
				if width>=.02 and i in [3,6]:reference(p,p+span*.07+Vector3.UP*.15+lateral*.28,width*.46,links)
				prev=p
			expect(links.size()==poses.size(),"same segments")
			for i in mini(links.size(),poses.size()):
				var after:=poses[i]*unit
				expect(links[i].size()==after.size(),"size")
				for j in after.size():
					total+=1
					max_delta=maxf(max_delta,after[j].distance_to(links[i][j]))
	expect(max_delta<.00002,"vertices")
	for i in 8:magic.arc(start,points[i],gold,.013)
	expect(magic.flashes.size()==4,"companion cap")
	for i in range(1,4):
		var echo=magic.flashes[i].node
		expect(echo.multimesh.mesh==arc.multimesh.mesh and echo.multimesh.instance_count==10,"shared prism")
		expect(echo.material_override==magic.material(gold.darkened(.24)),"companion ink")
	magic.advance(.125)
	expect(magic.flashes.size()==1 and magic.flashes[0].node==arc,"bell remains")
	magic.advance(.07)
	await process_frame
	expect(magic.flashes.is_empty() and not is_instance_valid(arc),"release")
	var first=magic.ring(start,.72,gold,.5)
	var other=magic.ring(points[0],.72,Color.GREEN,1.)
	expect(first.get_child(0).mesh==other.get_child(0).mesh,"shared torus")
	expect(first.get_child(0).material_override!=other.get_child(0).material_override,"own colours")
	magic.advance(.55)
	await process_frame
	expect(not is_instance_valid(first) and is_instance_valid(other),"own life")
	for i in 40:magic.ring(start,.9+i*.01,gold,1.)
	expect(magic._rings.size()==24 and is_equal_approx(other.get_child(0).mesh.outer_radius,.755),"eviction")
	magic.clear()
	expect(magic.get_child_count()==0,"no active links")
	magic.free()
	print("LINKS checks=",checks," vertices=",total," maximum_deviation=",max_delta," failures=",failures)
	quit(0 if failures.is_empty() else 1)
