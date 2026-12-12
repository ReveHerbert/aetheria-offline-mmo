extends RefCounted
# Inset at the crossing. The rose over each arch matches the inlaid waymark.
const Form=preload("res://code/legend_form.gd")
const BRASS:=Color("c79a5a")
const PALE:=Color("fadfa3")
const OAK:=Color("3a2825")
static func hang(stage:Node3D)->void:
	for side in [-1,1]:
		var lintel:=Node3D.new()
		lintel.name="WestTransept" if side<0 else "EastTransept"
		stage.add_child(lintel)
		lintel.position=Vector3(7.36*side,0.,0.)
		lintel.rotation.y=-PI*.5*side
		var m:=Form.new()
		var enamel:=Color("539883") if side<0 else Color("467596")
		for i in range(-10,11):
			var x:=i*.115
			var h:=2.46+sqrt(maxf(.0,1.56-x*x))
			m.tube([Vector3(x,-.018,0),Vector3(x,h,0)],[.079,.079],OAK.lightened(.025*posmod(i,4)),0,8)
		for j in 4:
			var r:=1.26+.087*j
			var arc:=[Vector3(-r,0,.088)]
			for i in 37:arc.append(Vector3(-r*cos(i*PI/36.),2.46+r*sin(i*PI/36.),.088))
			arc.append(Vector3(r,0,.088))
			var radii:=[]
			radii.resize(arc.size())
			radii.fill(.048 if j%2==0 else .094)
			m.tube(arc,radii,BRASS if j%2==0 else enamel)
		var center:=Vector3(0,2.52,.115)
		m.ball(center,Vector3(.677,.677,.096),enamel)
		m.ring(center,Vector3.BACK,.682,.05,BRASS)
		m.ring(center+Vector3.BACK*.077,Vector3.BACK,.588,.019,PALE)
		var rays:=6 if side<0 else 8
		for i in rays:
			var ray:=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/rays)
			m.gem(center+ray*.083+Vector3.BACK*.11,center+ray*.54+Vector3.BACK*.103,.094,PALE)
		for s in [-1,1]:
			var hinge:=Vector3(s*.183,1.23,.17)
			m.ring(hinge,Vector3.BACK,.083,.021,BRASS)
			m.ball(hinge+Vector3.UP*.082,Vector3.ONE*.048,PALE)
			for y in [.49,1.88]:
				m.tube([Vector3(s*1.28,y,.08),Vector3(s*.37,y,.08)],[.079,.022],BRASS)
		for i in 4:
			var p:=Vector3(0,.026,.64+.35*i)
			for s in [-1,1]:m.tube([p,p+Vector3(.43*s,0.,.204)],[.032,.012],PALE)
		var model:=MeshInstance3D.new()
		model.mesh=m.finish().body[0]
		var finish:=StandardMaterial3D.new()
		finish.vertex_color_use_as_albedo=true
		finish.vertex_color_is_srgb=true
		finish.cull_mode=BaseMaterial3D.CULL_DISABLED
		finish.roughness=.38
		finish.metallic=.46
		model.material_override=finish
		lintel.add_child(model)
		var label:=Label3D.new()
		label.position=Vector3(0,3.98,.22)
		label.pixel_size=.007
		label.font_size=42
		label.modulate=PALE
		label.outline_size=9
		label.text="Banquet Hall" if side<0 else "Observatory"
		lintel.add_child(label)

