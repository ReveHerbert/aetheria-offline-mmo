extends Node3D
# All surfaces are built before the first cast. Crossing a threshold only
# changes the local party objective. A continuous sky and tide span the road.
const Court=preload("res://code/tidecourt.gd")
const Stone=preload("res://code/sea_stone.gd")
const Dungeon=preload("res://code/dungeon_approach.gd")
const Raid=preload("res://code/raid_approach.gd")
const ORIGIN:=[-84.,-42.]
const GOLD:=Stone.GOLD
const PALE:=Stone.PALE
const U:=Vector3.UP
const R:=Vector3.RIGHT
const Z:=Vector3.BACK
static var _sets:={}
static var _chapels:={}
var _locks:Array[Node3D]=[]
var _trails:Array[Node3D]=[]
var _beams:Array[Node3D]=[]
var _opening:=-1
var _lift:=0.

func _piece(tag:String,model:ArrayMesh,parent:Node3D)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=tag
	part.mesh=model
	parent.add_child(part)
	return part

# The CrownReach floor stays in its own coordinate system. There is no
# western deck, portcullis or concealed bridge in a direct encounter.
static func direct(stage:Node3D,id:int)->Node3D:
	var road:=new()
	road.name="SunkenRoad"
	stage.add_child(road)
	road.set_process(false)
	if not _chapels.has(id):
		var stone:=Stone.new()
		var rock:=Color(Court.PALETTE[id][0]).lerp(Color("34444f"),.28)
		var glow:=Color(Court.PALETTE[id][1])
		road._west_seal(stone,rock,glow)
		if id<10:
			road._north_glass(stone,id,rock,glow)
		if _chapels.size()>=3:_chapels.erase(_chapels.keys()[0])
		_chapels[id]=stone.finish()
	var seal:=road._piece("WesternSeal",_chapels[id],road)
	seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id<10:
		var apse:=preload("res://code/gothic_apse.gd").new()
		apse.name="GothicApse"
		road.add_child(apse)
		apse.build(id)
		var abbey:=preload("res://code/gothic_skyline.gd").new()
		abbey.name="GothicSkyline"
		abbey.position.x=20.
		road.add_child(abbey)
		abbey.build(id)
	return road

func _west_seal(a:Stone,rock:Color,glow:Color)->void:
	# Finish the foot of the returning arcade with a low breakwater.
	# Leave the raised camera a clear shot from the arrival side.
	var p:=Vector3(-18.78,0.,0.)
	var edge:=rock.lightened(.23)
	a.block(p-U*1.14,Vector3(.82,2.52,7.63),rock)
	for j in range(-4,5):
		var v:=p+Z*j*.84
		a.block(v+U*.149,Vector3(.87,.158,.823),edge)
		a.block(v+U*.236,Vector3(.19,.035,.828),GOLD,2)
		a.m.gem(v+U*.234,v+U*.299,.094,glow,3)
	var prev:=Vector3.ZERO
	for i in range(-2,3):
		var foot:=p+Z*i*1.68
		var top:=foot+U*.677
		a.block(foot+U*.39,Vector3(.35,.52,.33),rock)
		a.block(top,Vector3(.451,.11,.44),edge)
		a.m.gem(top+U*.038,top+U*.236,.141,GOLD,2)
		if i:
			a.block(foot+R*.184+U*.47,Vector3(.038,.19,.09),glow,3)
		if prev!=Vector3.ZERO:
			a.m.tube([prev,(prev+top)*.5-U*.247,top],[.041,.051,.041],GOLD,2,6)
		prev=top

func _north_glass(a:Stone,id:int,rock:Color,glow:Color)->void:
	# A matching pair of small tide roses under the existing district
	# landmark. Set the glass low and tip its face up towards the high view.
	const Apse=preload("res://code/gothic_apse.gd")
	var n:int=Apse.SECTORS[id]
	var hue:=Color(Apse.TINT[id])
	var dark:=Color("152936")
	var edge:=rock.lightened(.21)
	var up:=U.rotated(R,-.26)
	var front:=R.cross(up)
	for side:float in [-1.,1.]:
		var base:=Vector3(side*4.09,0.,-12.34)
		var eye:=base+U*1.43+Z*.23
		a.block(base-U*.89,Vector3(4.44,2.18,1.14),rock)
		a.block(base+U*.075,Vector3(4.61,.14,1.23),edge)
		var spring:=base+U*2.15-Z*.26
		for hand:float in [-1.,1.]:
			var post:=base+R*hand*2.02
			a.column(post-U*1.77,4.24,.246,rock,edge)
			for j in 3:
				var cap:=post+U*(2.49+.205*j)
				var w:=.77-j*.15
				a.block(cap,Vector3(w,.189,w),edge if j!=1 else rock)
				a.block(cap+U*.09,Vector3(w+.053,.044,w+.053),GOLD,2)
			a.m.gem(post+U*3.,post+U*(4.48+.2*(id%3)),.243,edge,0)
			var last:=spring+R*hand*2.02
			for j in range(1,9):
				var t:=j*.125
				var next:=spring+R*hand*2.02*(1.-t*t)+U*(2.81*t)
				a.bar(last,next,.44,.255,edge if j%2 else rock)
				a.bar(last+Z*.243,next+Z*.243,.062,.047,GOLD,2)
				last=next
			a.m.gem(post+U*1.21+Z*.36,post+U*1.94+Z*.36,.118,hue,3)
		a.m.gem(spring+U*2.74,spring+U*3.46,.126,GOLD,2)
		a.m.ring(eye,front,1.38,.127,edge,0)
		a.m.ring(eye+front*.12,front,1.32,.04,GOLD,2)
		a.m.ring(eye+front*.078,front,1.11,.056,dark,2)
		for j in n:
			# Hand-cut lancets edged in lead, with a second smaller spear
			# of opal. The sector count is echoed in the boss pavement.
			var angle:=j*TAU/n
			var v:=up.rotated(front,angle)
			var tangent:=front.cross(v)
			var wing:=tangent*sin(PI/n)*.67
			var rim:=up.rotated(front,angle-PI/n)
			var next:=up.rotated(front,angle+PI/n)
			a.face(eye,eye+rim*1.37,eye+v*1.37,eye+next*1.37,dark)
			var socket:=eye+front*.04+v*.18
			var bud:=eye+front*.052+v*.74
			var tip:=eye+front*.04+v*1.09
			var tone:=hue if j%2 else glow.lerp(Color("20b9b4"),.49)
			a.face(socket,bud+wing,tip,bud,tone,3)
			a.face(socket,bud,tip,bud-wing,tone.darkened(.29),3)
			a.face(socket+front*.015,bud+wing*.23+front*.024,tip-v*.17+front*.04,bud-wing*.23+front*.024,Color("d4fff0"),3)
			a.bar(eye+front*.065+rim*.14,eye+front*.065+rim*1.30,.042,.034,GOLD,2)
			a.m.gem(eye+v*1.217,eye+v*1.217+front*.13,.097,tone,3)
		a.m.ring(eye+front*.096,front,.254,.058,GOLD,2)
		a.m.gem(eye,eye+front*.38,.221,hue,3)

func raise_islands(id:int)->void:
	name="SunkenRoad"
	var stone:=Color(Court.PALETTE[id][0])
	var hue:=Color(Court.PALETTE[id][1])
	if not _sets.has(id):
		if _sets.size()>=3:_sets.erase(_sets.keys()[0])
		_sets[id]=[_deck(id,stone,hue,0),_quays(id,stone,hue),_gate(stone),_trail(hue),_deck(id,stone,hue,1)]
	for j in 2:
		var pier:=Node3D.new()
		pier.name="Threshold%d"%(j+1)
		pier.position.x=ORIGIN[j]
		add_child(pier)
		var scenery:Node3D=Dungeon.new() if id<10 else Raid.new()
		scenery.name="Galleries"
		pier.add_child(scenery)
		scenery.call("build",id,j)
		var floor_panel:=_piece("KeystoneChart",_sets[id][4*j],pier)
		if id<10:floor_panel.set_instance_shader_parameter("tracery",float(preload("res://code/gothic_apse.gd").SECTORS[id]))
		_piece("SunkenPier",_sets[id][1],pier)
		_locks.append(_piece("Portcullis",_sets[id][2],pier))
		_trails.append(_piece("MotherOfPearl",_sets[id][3],pier))
		for k in 2:
			var light:=OmniLight3D.new()
			light.light_energy=3.12 if k==0 else 2.45
			light.omni_range=13.7 if k==0 else 8.6
			light.light_color=hue if k==0 else Color("fac577")
			light.light_volumetric_fog_energy=.19
			light.position=Vector3(-2,4.46,-6.8) if k==0 else Vector3(14.,3.6,.21)
			pier.add_child(light)
			if k==1:_beams.append(light)
	if id<10:
		for script in [preload("res://code/gothic_skyline.gd"),preload("res://code/gothic_apse.gd"),preload("res://code/gothic_cloister.gd")]:
			var wing:Node3D=script.new()
			wing.name=script.resource_path.get_file().get_basename().to_pascal_case()
			add_child(wing)
			wing.call("build",id)
	set_process(false)

func set_course(leg:int,opened:bool)->void:
	if _locks.is_empty():return
	for j in 2:
		_trails[j].visible=j<leg or (j==leg and opened)
		_locks[j].visible=j>=leg
	if opened and leg<2:
		_lift=0.
		_opening=leg
		set_process(true)

func _process(dt:float)->void:
	var realm=get_parent().get_parent().get_parent()
	if not realm.town and realm.hud.page!="":return
	_lift=minf(_lift+dt*1.14,1.)
	_locks[_opening].position.y=-3.87*smoothstep(0.,1.,_lift)
	_beams[_opening].light_color=Color("82ebc3")
	if _lift>=1.:
		_locks[_opening].hide()
		set_process(false)

func _deck(id:int,rock:Color,hue:Color,leg:int)->ArrayMesh:
	# Two 32 m long masonry galleries and a beam bridge to the next shore.
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides:=[Vector3(-16,0,-2.91),Vector3(-10.,0,-9.7),Vector3(10.,0,-9.7),Vector3(16.,0,-2.91),
		Vector3(16.,0,2.91),Vector3(10.,0,9.7),Vector3(-10.,0,9.7),Vector3(-16,0,2.91)]
	for j in 8:
		for v:Vector3 in [Vector3.ZERO,sides[j],sides[(j+1)%8]]:
			tool.set_normal(U)
			tool.set_tangent(Plane(1,0,0,1))
			tool.set_uv(Vector2(v.x,v.z)*.36)
			tool.add_vertex(v)
	var pavement:=Court.new()
	var tile:=pavement._mosaic(id,rock.lightened(.057),hue)
	pavement.free()
	var paint:ShaderMaterial=tile.surface_get_material(0).duplicate()
	paint.set_shader_parameter("span",Vector2(16,9.7))
	paint.set_shader_parameter("seal",float(id)+2.)
	paint.set_shader_parameter("gallery",float(leg+1))
	tool.set_material(paint)
	return tool.commit()

func _quays(id:int,stone:Color,glow:Color)->ArrayMesh:
	var a:=Stone.new()
	var worn:=stone.lightened(.194)
	var brass:=PALE if id%3==1 else GOLD
	var wood:=Stone.OAK.lerp(stone,.31)
	for side:float in [-1,1]:
		var inward:=Z*side
		var chain:=Vector3.ZERO
		for i in 9:
			var foot:=Vector3(-10.+2.5*i,0.,side*9.78)
			if i:
				a.block(foot-R*1.25-U*1.3,Vector3(2.49,2.62,.76),worn)
				a.bar(foot-R*2.5+U*.16,foot+U*.16,.41,.13,stone)
			var high:=1.52 if side<0. else .27
			a.column(foot-U*1.7,1.7+high,.284,worn,brass)
			if side<0.:
				if i%2==0:a.lamp(foot+U*2.14,glow,.393)
				if i:
					var v:=foot+U*1.38
					a.m.tube([chain,(chain+v)*.5-U*.6,v],[.045,.055,.045],brass,2,6)
				chain=foot+U*1.38
		for hand:float in [-1,1]:
			var p:=Vector3(hand*10.,-.12,side*9.7)
			var q:=Vector3(hand*16.,-.12,side*2.91)
			a.bar(p-U*.97,q-U*.97,.48,2.22,stone)
			a.bar(p+U*.173,q+U*.173,.39,.144,worn)
			if side<0.:
				var lintel:=(p+q)*.5+inward*.48
				a.column(lintel-U*1.97,3.54,.48,stone,brass)
				a.lamp(lintel+U*2.12,glow,.39)
		# A lock and tiled cap mark the room exit. Piers do not cross the
		# travel line, even with a party of twenty moving in formation.
		var side_gate:=Vector3(14.86,0,3.86*side)
		a.column(side_gate-U*2.08,5.08,.46,worn,stone)
		a.lamp(side_gate+U*3.59,glow,.43)
		a.bar(side_gate+U*1.14,side_gate+U*1.14-inward*.8,.18,.18,brass,2)
		for j in 5:
			var p:=Vector3(16.+2.5*j,-.46,side*2.82)
			a.column(p-U*1.76,2.9,.253,wood,brass)
			a.m.ring(p+U*.72,U,.333,.047,GOLD)
			if j%2==1:a.lamp(p+U*1.62,glow,.29)
			if j!=4:
				a.bar(p,p+R*2.5,.39,.74,Stone.DARK)
				a.m.tube([p+U,p+R*1.25+U*.74,p+R*2.5+U],[.038,.052,.038],brass,2,6)
	for j in 27:
		var x:=16.2+j*.4
		a.block(Vector3(x,-.139,0),Vector3(.396,.262,5.72),wood.lightened(.035*((j*7+id)%4)))
		for sign_dir:float in [-1,1]:
			var brass_pin:=Vector3(x,.0,2.32*sign_dir)
			a.m.ball(brass_pin,Vector3(.064,.021,.064),brass,2,Vector3.ZERO,7)
	# Recess the portion that overlaps the final stone platform.
	for z:float in [-2.1,0.,2.1]:a.bar(Vector3(15.7,-.42,z),Vector3(26.47,-.42,z),.42,.34,Stone.DARK)
	return a.finish()

func _gate(rock:Color)->ArrayMesh:
	var gate:=Stone.new()
	for i in range(-7,8):
		var p:=Vector3(14.63,0.,i*.476)
		var h:=1.47+.053*i*i*.54
		gate.bar(p-U*.23,p+U*h,.138,.152,rock,2)
		gate.m.gem(p+U*(h-.17),p+U*(h+.41),.192,GOLD,2)
	for h in [.33,1.16]:
		gate.bar(Vector3(14.63,h,-3.49),Vector3(14.63,h,3.49),.175,.191,GOLD,2)
	var mark:=Vector3(14.52,.83,0.)
	gate.m.ring(mark,R,.56,.082,GOLD)
	gate.m.ball(mark,Vector3(.112,.474,.474),rock,1)
	for i in 8:
		var v:=U.rotated(R,i*TAU/8.)
		gate.m.gem(mark-R*.14,mark-R*.08+v*.45,.09,PALE,2)
	return gate.finish()

func _trail(hue:Color)->ArrayMesh:
	var path:=Stone.new()
	for i in 11:
		var tip:=Vector3(6.6+i*1.79,.019,0.)
		for s:float in [-1,1]:
			path.bar(tip,tip+Vector3(-.442,0.,s*.504),.094,.013,hue,3)
	for s:float in [-1,1]:
		path.bar(Vector3(14.4,.011,s*1.91),Vector3(25.74,.011,s*1.91),.046,.012,hue,3)
	return path.finish()

