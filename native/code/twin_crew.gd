extends RefCounted

# Twin Lights. Actor coordinates are local to the lane, with +Z forward.
# Only immutable wardrobe/mesh resources are shared. Each pawn owns its gait,
# clock and animation player, including the follow-through after an attack.
const Stride = preload("res://code/wizard_stride.gd")
const Wardrobe = preload("res://code/churchwarden.gd")
const Schools = preload("res://code/school_regalia.gd")
const Cloth = preload("res://code/wizard_regalia.gdshader")
const Tailor = preload("res://code/astral_regalia.gd")

const JADE := Color("#57edd2")
const AMBER := Color("#ffbc50")
const LACQUER := [Color("#27766e"), Color("#986634")]
const BROCADE := [Color("#29988b"), Color("#b17a35"), Color("#2d3966"), Color("#2d393f")]

class Pawn extends Node3D:
	var figure: Node3D
	var anim: AnimationPlayer
	var housing: Node3D
	var arms: Array[Node3D] = []
	var feet: Array[Node3D] = []
	var braid: MeshInstance3D
	var fittings: Array[Node3D] = []
	var blades: Array[Node3D] = []
	var tails: Array[Node3D] = []
	var wool: Array = []
	var style := 0
	var last := Vector3.INF
	var clock := 0.
	var stride := 0.
	var pace := 0.
	var action := 0.
	var recovery := 0.

static var _parts := {}
static var _finishes := {}
static var _silks := {}
static var _enamel: Shader
static var _weathered: Shader
static var _weave: Shader
var _models := {}
var _serial := 0
var _watch := 0

func make(team:int,kind:String,look:int,school:int)->Node3D:
	var unit := Pawn.new()
	unit.name = kind.capitalize()
	_serial += 1
	# Stagger ranks without touching the random sequence of the match.
	unit.clock = fposmod(_serial*1.93, TAU)
	unit.stride = fposmod(_serial*.382, 1.)
	var side := clampi(team,0,1)
	match kind:
		"hero","mage":
			_wizard(unit,side,clampi(look,0,5),clampi(school,0,6),kind=="hero")
		"guard":
			# The pair on a lane wears different helmets and torn shoulder
			# wraps. Independent of spawn order for heroes and lanterns.
			unit.housing = _mount(unit,"Carapace" if _watch%2==0 else "Sallet",side)
			_watch+=1
			unit.arms.append(_mount(unit.housing,"Conch",side,Vector3(-.254,.915,0.)))
			unit.arms.append(_mount(unit.housing,"Clapper",side,Vector3(.254,.915,0.)))
			for sign_x in [-1,1]:
				unit.feet.append(_mount(unit,"Greave",side,Vector3(.121*sign_x,0.,0.)))
			_guard_step(unit)
		"seer":
			unit.housing = _mount(unit,"Reliquary",side)
			for sign_x in [-1,1]:
				var vane := _mount(unit.housing,"Vane",side,Vector3(.128*sign_x,.85,0.))
				unit.arms.append(vane)
			_seer_step(unit)
	return unit

func pose(body:Node3D,kind:String,walking:bool,cast:bool,dt:float)->void:
	var unit := body as Pawn
	if not unit:return
	dt = maxf(dt,0.)
	var travel := unit.position-unit.last
	unit.last = unit.position
	if not walking:
		travel = Vector3.ZERO
	elif not travel.is_finite() or travel.length_squared()<.0000001 or travel.length_squared()>dt*dt*55.:
		travel = unit.basis.z.normalized()*(3.65*dt)
	unit.action = maxf(0.,unit.action-dt)
	unit.clock = fposmod(unit.clock+dt*2.35,TAU)
	unit.pace = move_toward(unit.pace,1. if walking else 0.,dt*7.5)
	if unit.anim:
		unit.recovery = maxf(0.,unit.recovery-dt)
		if cast:
			Stride.rest(unit.figure)
			unit.action = .35
			unit.recovery = .47
			if unit.anim.current_animation==&"cast":unit.anim.seek(0.)
			else:unit.anim.play(&"cast",.11)
		elif unit.action<=0.:
			if unit.is_inside_tree() and dt>0.:
				Stride.track(unit.figure,travel,dt)
			else:
				var clip := &"walk" if walking else &"idle"
				if unit.anim.current_animation!=clip:unit.anim.play(clip,.135)
		unit.anim.advance(dt)
		if unit.style:_fighter_step(unit)
		return
	if cast:unit.action = .46
	if kind=="guard":
		# Two planted steps each cycle. Walk distance, not frame count,
		# drives the short, quick gait of the squat bronze sentinels.
		unit.stride = fposmod(unit.stride+minf(travel.length()/1.17,dt*3.1),1.)
		_guard_step(unit)
	else:
		_seer_step(unit)

func _wizard(unit:Pawn,side:int,look:int,school:int,captain:bool)->void:
	if not _models.has(look):_models[look]=load("res://assets/wizard%d.scn"%look)
	var fig:Node3D = _models[look].instantiate()
	fig.name = "Figure"
	# Same portrait, mantle, headdress, staff fittings and shoulder socket
	# as world.instance() followed by the arena's school dressing pass.
	Wardrobe.fit(fig,look)
	unit.add_child(fig)
	unit.figure = fig
	Schools.dress(unit,school)
	_dye(unit,side)
	var chest := fig.get_node(Schools.SOCKET) as Node3D
	unit.braid = _mount(chest,("Pilot" if captain else "Watch")+str(look),side)
	unit.anim = fig.get_node("Animator") as AnimationPlayer
	unit.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	unit.anim.play(&"idle")
	unit.anim.advance(0.)

# Keep the original weave, pleats, creases, repairs and school colors.
# Like npc_regalia, dye only the live wool surface, before the gold is sewn.
func _dye(unit:Pawn,cloth_id:int)->void:
	if _weave==null:
		_weave = Shader.new()
		_weave.code = Cloth.code.replace("uniform int wearer", "uniform vec3 fleet_dye;\nuniform int wearer").replace(
			"cloth = mix(cloth,bullion", "cloth = mix(cloth,fleet_dye*(.13+1.85*dot(cloth,vec3(.27,.58,.15))+.10*glint),.77);\ncloth = mix(cloth,bullion")
	if unit.wool.is_empty():
		for part:MeshInstance3D in unit.figure.find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			for slot in part.mesh.get_surface_count():
				var source := part.get_active_material(slot) as ShaderMaterial
				if not source or source.shader!=Cloth or source.get_shader_parameter("surface_kind")!=3:continue
				if not _silks.has(source):
					var dyes := []
					for tone:Color in BROCADE:
						var fabric := ShaderMaterial.new()
						fabric.shader = _weave
						for prop in ["weave","brocade","surface_kind","wearer","raiment"]:
							fabric.set_shader_parameter(prop,source.get_shader_parameter(prop))
						fabric.set_shader_parameter("fleet_dye",Vector3(tone.r,tone.g,tone.b))
						dyes.append(fabric)
					_silks[source]=dyes
				unit.wool.append([part,slot,source])
	for row in unit.wool:row[0].set_surface_override_material(row[1],_silks[row[2]][cloth_id])

# Keep both disciplines on the portrait rig. Resolve the real elbow, cape
# and staff by bind position or socket, since hat meshes shift joint indices.
# Calling with 0 restores the wizard, including the original moving focus.
func mantle(body:Node3D,style:int,team:int)->void:
	var unit := body as Pawn
	if not unit or not unit.figure:return
	style = clampi(style,0,2)
	var side := clampi(team,0,1)
	var chest := unit.figure.get_node(Schools.SOCKET) as Node3D
	var staff := unit.figure.find_child("Orrery",true,false).get_parent() as Node3D
	var cape:Node3D
	var free_arm:Node3D
	for joint in chest.get_children():
		if not joint is Node3D or joint is MeshInstance3D:continue
		if joint.position.is_equal_approx(Vector3(0.,1.52,-.122)):cape=joint
		if joint.position.is_equal_approx(Vector3(-.293,1.465,.011)):free_arm=joint.get_child(0)
	if not cape or not free_arm:return
	for fitting in unit.fittings:fitting.free()
	unit.fittings.clear()
	unit.tails.clear()
	unit.blades.clear()
	# The runner's low-held pair is well below the old staff's silhouette.
	# Maintain the captain height range using the whole figure, feet at zero.
	var scale_factor := 1.15 if style==2 else 1.04 if style==1 else 1.
	if not is_equal_approx(unit.figure.scale.y,scale_factor):
		if unit.figure.has_meta(&"footwork"):
			unit.figure.get_meta(&"footwork").gait.release()
			unit.figure.remove_meta(&"footwork")
		unit.figure.scale=Vector3.ONE*scale_factor
	unit.style=style
	staff.visible=style==0
	cape.get_child(0).visible=style==0
	_dye(unit,side if style==0 else style+1)
	if not _finishes.has(side):_finish(side)
	unit.braid.material_override=_finishes[side]
	if style==0:return
	var mystic := style==1
	unit.fittings.append(_mount(chest,"Surcoat" if mystic else "Brigandine",side))
	for i in 2:
		var title:String=["LongFold","ShortFold"][i] if mystic else ["Windward","Leeward"][i]
		var panel := _mount(cape,title,side)
		unit.tails.append(panel)
		unit.fittings.append(panel)
	var right := _mount(staff.get_parent(),"Glasscurve" if mystic else "Crescent",side,Vector3(.055,-.074,.322))
	unit.blades.append(right)
	unit.fittings.append(right)
	if not mystic:
		var left := _mount(free_arm,"Crescent",side,Vector3(-.059,-.074,.335))
		unit.blades.append(left)
		unit.fittings.append(left)
	_fighter_step(unit)

func _fighter_step(unit:Pawn)->void:
	var t := 1.-unit.action/.35
	var sweep := sin(PI*smoothstep(0.,.97,t))
	var follow := sin(PI*smoothstep(.15,1.,t))
	var mystic := unit.style==1
	# Let the long blade finish its return after the shoulder starts to
	# settle. Bringing it upright earlier cuts across the pilot's face.
	var elapsed := .47-unit.recovery
	var recover := smoothstep(.22,.32,elapsed)*(1.-smoothstep(.38,.47,elapsed))
	for i in unit.blades.size():
		var blade := unit.blades[i]
		var reach := sweep if i==0 else follow
		var lateral := 1. if i==0 else -1.
		var tilt := .68+.33*recover if mystic else .92
		blade.rotation = Vector3(tilt+1.18*reach+.12*unit.pace,lateral*(.18-.47*reach),
			lateral*(-.48+.17*reach if mystic else -.83+.24*reach))
	for i in 2:
		var panel := unit.tails[i]
		var wave := sin(unit.clock*1.35+.82*i)
		var sign_x := -1. if i==0 else 1.
		if mystic:
			panel.rotation=Vector3(.056+.046*wave+.14*unit.pace,.065*wave,.034*wave+sign_x*.07*sweep)
		else:
			panel.rotation=Vector3(.19*wave+.22*unit.pace,.105*wave+sign_x*.19*sweep,.063*wave)

func _guard_step(unit:Pawn)->void:
	var t := 1.-unit.action/.46
	var recoil := sin(PI*smoothstep(.22,1.,t))
	var strike := sin(PI*smoothstep(.0,.56,t))
	var phase := unit.stride*TAU
	var sway := sin(phase)*unit.pace
	var lean := cos(phase)*unit.pace
	var frame := unit.housing
	frame.position = Vector3(-.033*sway,.006*sin(unit.clock)+.025*absf(sway)-.036*strike,.088*strike)
	frame.rotation = Vector3(.05+.065*unit.pace+.102*strike-.048*recoil,-.11*lean-.26*strike+.085*recoil,.054*sway)
	unit.arms[0].rotation = Vector3(-.095-.21*lean-.22*recoil,-.43,.04)
	unit.arms[1].rotation = Vector3(-.575+.13*lean+.77*strike-.19*recoil,.24,-.09-.12*strike)
	for i in 2:
		var foot := unit.feet[i]
		var p := fposmod(unit.stride+.5*i,1.)
		var lift := sin(PI*clampf((p-.5)*2.,0.,1.))
		var step := .2925-1.17*p if p<.5 else .585*(smoothstep(.5,1.,p)-.5)
		foot.position.y = .138*lift*unit.pace
		foot.position.z = step*unit.pace
		# Keep the soles flat on contact while bending the greaves under
		# the breastplate. No rotation or translation of the gameplay pivot.
		var boot := Basis.IDENTITY
		boot.y = Vector3(frame.position.x,.641+.045*lift,frame.position.z+.024-foot.position.z).normalized()
		foot.basis = boot

func _seer_step(unit:Pawn)->void:
	var t := 1.-unit.action/.46
	var pulse := sin(PI*smoothstep(.0,.82,t))
	var rock := sin(unit.clock)
	unit.housing.position = Vector3(.024*rock,.041*(1.-cos(unit.clock))+.038*pulse,-.078*pulse)
	unit.housing.rotation = Vector3(.13*unit.pace-.088*pulse,.081*rock,.035*cos(unit.clock))
	for i in 2:
		var sign_x := -1. if i==0 else 1.
		var open := .075+.069*sin(unit.clock+.72)+.135*unit.pace+.61*pulse
		var wing := Basis.from_euler(Vector3(.048-.28*unit.pace+.30*pulse,-.15*sign_x,sign_x*open))
		unit.arms[i].basis = wing.scaled_local(Vector3(sign_x,1.,1.))

func _mount(parent:Node3D,title:String,side:int,offset:=Vector3.ZERO)->MeshInstance3D:
	if not _parts.has(title):_parts[title]=Foundry.new().cast_part(title)
	var variant := side+2 if title in Foundry.CREW else side
	_finish(variant)
	var piece := MeshInstance3D.new()
	piece.name = title
	piece.position = offset
	piece.mesh = _parts[title]
	piece.material_override = _finishes[variant]
	parent.add_child(piece)
	return piece

func _finish(side:int)->void:
	if not _finishes.has(side):
		if _enamel==null:
			_enamel = Shader.new()
			_enamel.code = OXIDIZED
		var mat := ShaderMaterial.new()
		if side>1:
			if _weathered==null:
				_weathered=Shader.new()
				_weathered.code=SALTBOUND
			mat.shader=_weathered
			mat.set_shader_parameter("stone",preload("res://art/slate.webp"))
		else:mat.shader = _enamel
		mat.set_shader_parameter("inlay",LACQUER[side%2])
		mat.set_shader_parameter("wick",JADE if side%2==0 else AMBER)
		mat.set_shader_parameter("wear",preload("res://art/etching.webp"))
		_finishes[side]=mat

# UV.x and UV.y carry the enamel and the light masks. The same geometry
# serves both crews. Patina stays fixed to the castings as they articulate.
const OXIDIZED := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform vec4 inlay : source_color;
uniform vec4 wick : source_color;
varying vec3 local_point;
void vertex() { local_point = VERTEX; }
void fragment() {
	vec2 p = local_point.xy + local_point.z * vec2(.58,-.74);
	float grain = texture(wear,p*.65).g;
	float metal = COLOR.a;
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	vec3 pigment = mix(base, inlay.rgb, UV.x);
	vec3 light = wick.rgb * (.80+.20*grain);
	ALBEDO = mix(pigment*(.81+.32*grain),light,UV.y);
	EMISSION = light*UV.y*1.72;
	METALLIC = metal;
	ROUGHNESS = clamp(.75-.39*metal+.19*(grain-.5)-.38*UV.y,.22,.85);
	SPECULAR = .32;
}
"""

# Minions only. A coarse layer of flaking paint stays readable from the
# chart camera, with closer etching and a grey salt line on the exposed metal.
# The recessed glass is luminous, not the surrounding bronze or ivory.
const SALTBOUND := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform sampler2D stone : filter_linear_mipmap, repeat_enable;
uniform vec4 inlay : source_color;
uniform vec4 wick : source_color;
varying vec3 local_point;
void vertex() { local_point = VERTEX; }
void fragment() {
	vec2 p = local_point.xy + local_point.z * vec2(.57,-.78);
	vec2 q = local_point.xz + local_point.y * vec2(.45,.32);
	float oxide = texture(stone,q*1.72).g;
	float grain = texture(wear,p*1.14).g;
	float chipped = smoothstep(.5,.83,oxide+.9*(grain-.31));
	float tarnish = smoothstep(.23,.41,grain);
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	vec3 corroded = mix(base,vec3(.028,.049,.052),.44*tarnish*COLOR.a);
	vec3 paint = mix(corroded,inlay.rgb*.67,UV.x*(1.-chipped*.54));
	paint *= .63 + .51*tarnish + .18*oxide;
	paint += vec3(.047,.046,.039)*chipped*COLOR.a;
	ALBEDO = mix(paint,wick.rgb*.36,UV.y);
	EMISSION = wick.rgb*UV.y*(.53+.31*oxide);
	METALLIC = COLOR.a*(.78-.41*tarnish);
	ROUGHNESS = clamp(.83-.23*COLOR.a+.12*chipped-.24*UV.y,.54,.91);
	SPECULAR = .21;
}
"""

class Foundry:
	const X := Vector3.RIGHT
	const Y := Vector3.UP
	const Z := Vector3.BACK
	enum { DARK, IRON, OXIDE, BRASS, RIM, SHELL, COAT, FIRE, GLASS, INDIGO, SILK, SEA, EDGE }
	const PIGMENTS := [
		Color(.105,.142,.159,.36), Color(.26,.33,.36,.53), Color(.194,.34,.33,.47),
		Color(.633,.506,.317,.65), Color(.855,.729,.49,.59), Color(.831,.848,.779,.28),
		Color(.20,.29,.315,.38), Color(.72,.79,.80,.08), Color(.286,.381,.37,.31),
		Color(.145,.185,.326,.04), Color(.28,.335,.51,.08), Color(.12,.54,.53,.14), Color(.51,.89,.86,.27)
	]
	const MASKS := [
		Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,
		Vector2(.88,0.),Vector2(.16,.88),Vector2(.83,.22),
		Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO
	]
	const CREW := ["Carapace","Sallet","Conch","Clapper","Greave","Reliquary","Vane"]
	const CORRODED := [
		Color(.091,.118,.145,.27),Color(.246,.293,.337,.57),Color(.169,.232,.251,.36),
		Color(.459,.387,.288,.56),Color(.633,.542,.421,.61),Color(.487,.536,.555,.33),
		Color(.20,.29,.315,.38),Color(.54,.65,.64,.08),Color(.223,.291,.31,.33)
	]
	var worn := false
	var st := SurfaceTool.new()

	func cast_part(title:String)->ArrayMesh:
		worn=title in CREW
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		match title:
			"Carapace","Sallet":_carapace(title=="Sallet")
			"Conch":_conch()
			"Clapper":_clapper()
			"Greave":_greave()
			"Reliquary":_reliquary()
			"Vane":_vane()
			"LongFold","ShortFold":_train(true,title=="LongFold")
			"Windward","Leeward":_train(false,title=="Windward")
			"Glasscurve","Crescent":_glass(title=="Glasscurve")
			"Surcoat","Brigandine":_doublet(title=="Surcoat")
			_:_collar(title.right(1).to_int(),title.begins_with("Pilot"))
		st.generate_normals()
		st.index()
		return st.commit()

	func _facet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,metal:int)->void:
		st.set_color(CORRODED[metal] if worn else PIGMENTS[metal])
		st.set_uv(MASKS[metal])
		if a!=d:
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(d)
		if b!=c:
			st.add_vertex(d)
			st.add_vertex(b)
			st.add_vertex(c)

	# A station is [height, lateral radius, depth, finish, optional fore/aft
	# offset]. The upper station decides the finish of each chased course.
	func _turn(origin:Vector3,stations:Array,cuts:=12,axis:=Y)->void:
		var x := (X if absf(axis.x)<.94 else Z).slide(axis).normalized()
		var z := x.cross(axis)
		var last := PackedVector3Array()
		for row:Array in stations:
			var ring := PackedVector3Array()
			var at := origin + axis*float(row[0])
			if row.size()>4:at+=z*float(row[4])
			for j in cuts:
				var angle := TAU*j/cuts
				ring.append(at+x*(sin(angle)*row[1])+z*(cos(angle)*row[2]))
			if not last.is_empty():
				for j in cuts:
					var k := (j+1)%cuts
					_facet(last[j],ring[j],ring[k],last[k],row[3])
			last = ring

	# Parallel-transport the cutting plane through the bend of a cast rib.
	func _rib(points:Array,widths:Array,metal:int,sides:=6,flat:=1.)->void:
		var last := PackedVector3Array()
		var deep := Z
		for i in points.size():
			var a:Vector3 = points[maxi(i-1,0)]
			var b:Vector3 = points[mini(i+1,points.size()-1)]
			var along := a.direction_to(b)
			if absf(along.dot(deep))>.96:deep = Y if absf(along.y)<.8 else X
			deep = deep.slide(along).normalized()
			var lateral := along.cross(deep)
			var ring := PackedVector3Array()
			for j in sides:
				var angle := TAU*j/sides
				ring.append(points[i]+(lateral*sin(angle)+deep*(cos(angle)*flat))*widths[i])
			if i>0:
				for j in sides:
					var k := (j+1)%sides
					_facet(last[j],ring[j],ring[k],last[k],metal)
			last=ring

	func _pearl(at:Vector3,size:float,metal:int)->void:
		_turn(at,[[-size,0.,0.,metal],[-.35*size,.85*size,.85*size,metal],
			[.35*size,.85*size,.85*size,metal],[size,0.,0.,metal]],6)

	# The pilot's double braid and the watch's single braid follow the
	# actual cut of each of the six StarMantles, even the asymmetric ones.
	func _collar(look:int,captain:bool)->void:
		var cut := Tailor.new()
		cut.look = look
		var rows := [[.52,.012,IRON],[.57,.025,RIM],[.74,.026,COAT],
			[.81,.023,FIRE],[.87,.02,BRASS],[.90,.004,DARK]]
		if captain:rows = [[.22,.016,RIM],[.28,.032,FIRE],[.47,.023,COAT]]+rows
		var last := PackedVector3Array()
		for row:Array in rows:
			var ring := PackedVector3Array()
			for j in 48:
				var a := TAU*j/48.
				var depth := float(row[0])+.018*cos(12.*a)
				var p := cut._shoulder(a,depth,row[1])
				ring.append(p+Vector3(sin(a),0.,cos(a))*.017)
			if not last.is_empty():
				for j in 48:
					var k := (j+1)%48
					_facet(ring[j],last[j],last[k],ring[k],row[2])
			last=ring
		for s:float in [-1.,1.]:
			var shoulder := cut._shoulder(s*PI*.5,.63,.03)+X*(s*.02)
			_pearl(shoulder,.068,BRASS)
			_pearl(shoulder+Y*.03,.053,FIRE)
			if captain:
				for j in 3:
					var tip := shoulder+Vector3(s*(.19-.045*j),.18-.063*j,-.18-.084*j)
					var bend := shoulder.lerp(tip,.57)-Y*.04
					_rib([shoulder-Y*.025,bend,tip],[.047,.063,0.],SHELL if j==0 else COAT,6,.45)
					_rib([shoulder,bend+Y*.028,tip],[.016,.02,0.],RIM,5)

	# Dark sabatons under long, tapered greaves. Each articulated shaft
	# bends into the tassets, with an iron ridge running over the knee.
	func _greave()->void:
		_turn(Vector3.ZERO,[
			[0.,0.,0.,DARK,.038],[0.,.078,.139,DARK,.038],[.021,.086,.149,DARK,.038],
			[.047,.082,.148,IRON,.038],[.076,.077,.131,IRON,.022],[.112,.063,.071,DARK],
			[.142,.074,.081,BRASS],[.224,.082,.086,OXIDE,.009],
			[.278,.094,.091,IRON,.018],[.316,.099,.098,DARK,.027],
			[.345,.105,.106,IRON,.038],[.377,.094,.095,BRASS,.028],
			[.429,.089,.092,OXIDE],[.568,.083,.086,DARK],[.586,0.,0.,DARK]],9)
		_rib([Z*.182+Y*.037,Z*.124+Y*.074,Z*.062+Y*.11],[.012,.018,.012],BRASS,5,.42)
		_rib([Z*.081+Y*.142,Z*.101+Y*.268,Z*.154+Y*.349,Z*.115+Y*.41],
			[.003,.027,.063,.0],IRON,6,.37)
		_rib([Z*.08+Y*.171,Z*.109+Y*.271,Z*.165+Y*.36],[.003,.008,.0],RIM,5)

	# Riven sailcloth. The upper fold is anchored at the shoulder and
	# the lower hem breaks up into ragged tails. The dark edge is a return
	# of the same cloth, closed for views from behind or above.
	func _sail(at:Vector3,reach:Vector3,width:float,dye:int,twist:float)->void:
		var last := PackedVector3Array()
		for j in 10:
			var t:=float(j)/9.
			var drift:=sin(PI*t)
			var center:=at+reach*t+Vector3(.037*twist,-.031,-.108)*drift
			var a:=twist*(.3+t*.49)
			var cross_axis:=X*cos(a)+Z*sin(a)
			var normal:=Z*cos(a)-X*sin(a)
			var ring:=PackedVector3Array()
			for i in 18:
				var k:=i if i<9 else 17-i
				var u:=float(k)/4.-1.
				var torn:=sin(k*3.23+twist)*.033+.086*absf(sin(k*1.72+twist))
				var cut:=u*.079*twist-torn
				var w:=width*(.69+.24*drift+.25*t)
				var wave:=.024*cos(u*6.2+t*1.83)+.025*u*u
				ring.append(center+cross_axis*(w*u)+Y*cut*pow(t,5.)+normal*(wave+(.006 if i>=9 else -.006)))
			if j>0:
				for i in 18:
					var f:=i if i<9 else 16-i
					var k:=(i+1)%18
					var color:=dye
					if f in [2,3,7]:color=OXIDE
					if j==9 or f in [-1,8]:color=DARK
					if j==7 and f in [0,1,4,5]:color=BRASS
					_facet(last[i],ring[i],ring[k],last[k],color)
			last=ring

	# Two wreck-wardens share the same articulated limbs. A low sallet
	# with a worn fan and a high ridged helm distinguish the advancing pair.
	func _carapace(sallet:bool)->void:
		_turn(Vector3.ZERO,[
			[.409,0.,0.,DARK],[.409,.233,.177,DARK],[.427,.244,.185,IRON],
			[.514,.216,.152,OXIDE],[.528,.239,.167,BRASS],[.566,.209,.154,IRON],
			[.598,.175,.132,OXIDE],[.608,.186,.139,DARK],[.646,.181,.144,BRASS],
			[.656,.17,.138,DARK],[.771,.188,.156,IRON],[.839,.235,.193,IRON],
			[.917,.249,.172,OXIDE],[.947,.22,.158,IRON],[.983,.146,.114,DARK],
			[1.023,.116,.104,DARK],[1.028,0.,0.,IRON]],14)
		# Overlapping lames, with a chased ridge down the breast.
		for i in 3:
			var y:=.679+.065*i
			var depth:=.147+.017*i
			_rib([Vector3(-.172,y+.047,.077),Vector3(-.12,y+.02,depth*.89),
				Vector3(0.,y,depth),Vector3(.122,y+.02,depth*.89),Vector3(.172,y+.047,.077)],
				[.015,.043,.039,.043,.014],IRON if i%2 else OXIDE,6,.47)
		_rib([Vector3(0.,.694,.166),Vector3(0.,.83,.21),Vector3(0.,.924,.174)],
			[.0,.019,.012],BRASS,5)
		_rib([Vector3(-.212,.949,.108),Vector3(-.135,.91,.156),Vector3(0.,.853,.196),
			Vector3(.143,.893,.161),Vector3(.208,.938,.102)],[.027,.049,.043,.036,.027],COAT,6,.46)
		_rib([Vector3(-.143,.937,.156),Vector3(0.,.871,.213),Vector3(.14,.913,.167)],
			[.003,.017,.003],RIM,5)
		# A narrow nasal, folded cheek plates and one slit of light. The
		# old port trim is darkened on top, where the oblique sun strikes.
		_turn(Vector3.ZERO,[
			[.98,.084,.085,DARK,.029],[1.002,.097,.096,IRON,.054],
			[1.072,.128,.145,IRON,.068],[1.096,.125,.146,DARK,.069],
			[1.118,.125,.151,FIRE,.073],[1.132,.134,.159,DARK,.073],
			[1.146,.146,.177,BRASS,.064],[1.171,.142,.159,IRON,.052],
			[1.216,.124,.135,OXIDE,.029],[1.265,.088,.091,IRON,.001],
			[1.283,0.,0.,IRON,-.028]],12)
		_rib([Vector3(0.,1.001,.164),Vector3(0.,1.094,.224),
			Vector3(0.,1.151,.259),Vector3(0.,1.25,.126),Vector3(0.,1.294,-.038),
			Vector3(0.,1.241,-.134)],[.006,.019,.034,.022,.021,.0],BRASS,6,.67)
		for s:float in [-1.,1.]:
			_rib([Vector3(s*.078,.99,.095),Vector3(s*.122,1.064,.111),
				Vector3(s*.124,1.148,.058),Vector3(s*.063,1.224,-.095)],
				[.0,.051,.041,.013],OXIDE,6,.63)
			_rib([Vector3(s*.015,1.085,.211),Vector3(s*.078,1.073,.183),
				Vector3(s*.123,1.112,.127)],[.0,.019,.002],BRASS)
			_rib([Vector3(s*.042,1.161,.234),Vector3(s*.099,1.177,.169),
				Vector3(s*.11,1.204,.1),Vector3(s*.072,1.244,.018)],
				[.012,.026,.027,.0],GLASS,6,.56)
			# Stepped pauldrons. The raised lip on the shield side carries
			# the thickest plates; exposed edges show only broken gilt lines.
			var h:=1. if s<0. else .81
			var shoulder:=Vector3(.241*s,.909,-.016)
			for i in 3:
				var root:=shoulder+Vector3(s*(.051-.032*i),.029*i-.054,.002*i)
				var r:=(.118+.009*i)*h
				_turn(root,[[-.034,r,.135,DARK],[-.016,r+.013,.146,BRASS if i==0 else IRON],
					[.009,r+.017,.146,COAT if i==1 else IRON],
					[.068,r-.029,.12,OXIDE if i!=2 else COAT],
					[.092,r*.45,.072,IRON],[.109,.0,.0,OXIDE]],9)
			var crest:=shoulder+Vector3(.012*s,.076,-.023)
			_rib([crest+Z*.151-Y*.056,crest+Y*.002+Z*.063,crest-Y*.022-Z*.112,
				crest+X*(.075*s)-Z*.217],[.01,.035,.038,.0],GLASS,6,.56)
			for j in 3:
				var stud:=crest+Vector3(s*(.081-.014*j),-.014+.01*j,.055-.049*j)
				_pearl(stud,.012,RIM)
			if not sallet:
				# Two ragged points of a dark fan trail behind the helm.
				var tip:=Vector3(s*.032,1.24-.063*s,-.376+.055*s)
				_rib([Vector3(.0,1.282,.067),Vector3(s*.024,1.305,-.071),
					Vector3(s*.043,1.284,-.206),tip],[.024,.037,.049,.0],COAT,6,.53)
			else:
				_rib([Vector3(.068*s,1.254,.075),Vector3(.093*s,1.205,-.118),
					Vector3(.145*s,1.135,-.235)],[.026,.061,.0],IRON,6,.72)
		if sallet:
			_rib([Vector3(0.,1.182,.203),Vector3(0.,1.266,.112),Vector3(0.,1.319,-.022),
				Vector3(.004,1.251,-.21)],[.014,.042,.027,.0],OXIDE,7)
		var wind:float=-1. if sallet else 1.
		_sail(Vector3(wind*.095,.938,-.122),Vector3(wind*.154,-.527,-.286),.162,COAT,wind*.8)
		_sail(Vector3(-wind*.11,.902,-.114),Vector3(-wind*.058,-.369,-.26),.145,IRON,-wind*.65)
		_rib([Vector3(-.242,.966,-.052),Vector3(.004,.918,-.178),Vector3(.206,.937,-.146)],
			[.016,.046,.017],GLASS,6,.61)
		_pearl(Vector3(wind*.153,.948,-.166),.031,BRASS)

	func _arm()->void:
		_turn(Vector3.ZERO,[[-.321,.056,.069,DARK,.054],[-.295,.073,.078,IRON,.043],
			[-.256,.07,.073,BRASS,.041],[-.223,.074,.078,DARK,.032],[-.138,.061,.072,OXIDE],
			[-.084,.079,.084,IRON],[.032,.081,.086,DARK]],8)
		_turn(Vector3(0.,-.269,.014),[[.0,.064,.071,DARK],[.089,.091,.092,IRON],
			[.128,.083,.094,BRASS],[.218,.059,.067,OXIDE],[.24,.058,.063,DARK],
			[.305,.06,.062,IRON],[.32,.0,.0,DARK]],8,Z)

	# The off-hand plate is the harvested keel of a shell, fluted and
	# scalloped on the long edge. It tapers to a point below the knee.
	func _conch()->void:
		_arm()
		var at:=Vector3(-.023,-.243,.265)
		var last:=PackedVector3Array()
		for row in [[.0,-.015,DARK],[.96,-.008,DARK],[1.,.026,BRASS],[.948,.046,IRON],
				[.879,.053,OXIDE],[.825,.065,COAT],[.657,.078,IRON],[.453,.09,COAT],
				[.341,.113,BRASS],[.0,.127,IRON]]:
			var ring:=PackedVector3Array()
			for i in 20:
				var a:=TAU*i/20.
				var wide:=.211*(.805+.205*sin(a))
				var distressed:=.018*sin(7.*a+.29)
				var v:=Vector3(cos(a)*wide,(.35+distressed)*sin(a),-.021*cos(a*6.))
				ring.append(at+v*float(row[0])+Z*float(row[1]))
			if not last.is_empty():
				for i in 20:
					var k:=(i+1)%20
					_facet(last[i],ring[i],ring[k],last[k],row[2])
			last=ring
		for i in 5:
			var a:=(i-2.)*.524
			var tip:=at+Vector3(.198*sin(a),.325*cos(a),.059)
			var start:=at+Vector3(.027*sin(a),-.298,.045)
			var mid:=at+Vector3(.13*sin(a),-.039,.139-.057*absf(a))
			_rib([start,mid,tip],[.005,.014,.006],BRASS if i%2 else IRON,5)
			_pearl(tip,.012,RIM)
		_rib([at+Y*.254+Z*.073,at+Z*.148,at-Y*.17+Z*.111],[.0,.019,.0],GLASS,5)

	# A slim, open bell. Its mouth is dark, with a worn lip and narrow
	# inlaid band. The loose clapper hangs behind the uneven outer tines.
	func _clapper()->void:
		_arm()
		var at:=Vector3(.015,-.258,.192)
		_turn(at,[[.045,.032,.031,DARK],[.201,.035,.036,OXIDE],[.264,.032,.033,DARK],
			[.284,.051,.048,BRASS],[.326,.051,.051,IRON],[.377,.096,.089,OXIDE],
			[.41,.10,.094,BRASS],[.442,.101,.098,GLASS],[.515,.113,.108,COAT],
			[.59,.131,.119,IRON],[.62,.147,.135,BRASS],[.638,.144,.127,IRON],
			[.639,.113,.106,DARK],[.592,.094,.089,OXIDE],[.494,.052,.054,DARK],
			[.475,.0,.0,DARK]],10,Z)
		for i in 5:
			var axis:=X*sin(TAU*i/5.)+Y*cos(TAU*i/5.)
			_rib([at+axis*.066+Z*.347,at+axis*.093+Z*.424,at+axis*.111+Z*.537,
				at+axis*.14+Z*.609,at+axis*.136+Z*(.692+.044*cos(i*2.7))],
				[.015,.019,.015,.03,.0],IRON if i%2 else BRASS,6)
		_pearl(at+Z*.547,.071,OXIDE)
		_pearl(at+Z*.585,.047,GLASS)


	# The seer carries no helmet. A cold lamp hangs in an open, pointed
	# cage, counterweighted below and wrapped in remnants of the old sail.
	func _reliquary()->void:
		_turn(Vector3.ZERO,[
			[.018,0.,0.,IRON],[.129,.041,.045,OXIDE],[.149,.056,.06,BRASS],
			[.188,.044,.042,IRON],[.226,.039,.037,GLASS],[.273,.043,.046,DARK],
			[.333,.105,.099,IRON],[.415,.129,.117,COAT],[.441,.122,.114,BRASS],
			[.535,.092,.084,OXIDE],[.683,.079,.077,IRON],[.699,.097,.083,BRASS],
			[.761,.13,.115,IRON],[.813,.167,.139,OXIDE],[.84,.182,.164,COAT],
			[.868,.167,.148,GLASS],[.896,.173,.155,DARK],
			[.91,.198,.177,BRASS],[.936,.18,.164,IRON],[.937,.0,.0,OXIDE]],10)
		# The wick is the only bright face of the lamp. Viewed from
		# above, a single eye of glass sits between the hooked lancets.
		_turn(Vector3.ZERO,[
			[.909,.043,.047,BRASS],[.974,.081,.072,OXIDE],[1.034,.096,.088,GLASS],
			[1.117,.076,.064,FIRE],[1.203,.048,.045,GLASS],
			[1.244,.031,.029,OXIDE],[1.287,.0,.0,BRASS]],8)
		for i in 6:
			var a:=TAU*(i+.5)/6.
			var dir:=X*sin(a)+Z*cos(a)
			var start:=dir*.173+Y*.911
			var bent:=dir*.184+Y*1.086-Z*.018
			var tip:=dir*.027+Y*1.376-Z*.119
			_rib([start,dir*.182+Y*.966,bent,dir*.144+Y*1.205-Z*.035,tip],
				[.038,.023,.013,.022,.034],BRASS if i%2 else IRON,6)
			_rib([start,dir*.155+Y*.991,dir*.097+Y*1.056,dir*.138+Y*1.136-Z*.02],
				[.014,.011,.008,.0],OXIDE,5)
			_pearl(bent,.017,RIM)
			var p:=dir*.176+Y*.84
			_rib([p,dir*.126+Y*.76,dir*.162+Y*.599,
				dir*.142+Y*.441,dir*.065+Y*(.228+.055*sin(i*1.31))],
				[.049,.036,.047,.03,.0],COAT if i%2 else IRON,5,.53)
		# Upper lance, flanked by two curving leaves, opens towards
		# the prow. Its crown is swept and hollow rather than conical.
		_turn(Vector3(0.,1.293,-.092),[[0.,.04,.074,DARK],[.051,.078,.099,OXIDE],
			[.081,.058,.083,BRASS,-.016],[.115,.041,.057,GLASS,-.045],
			[.163,.031,.037,IRON,-.086],[.24,.0,.0,BRASS,-.155]],8)
		for s:float in [-1.,1.]:
			var anchor:=Vector3(s*.163,1.176,-.068)
			var lateral:=Vector3(s*.108,1.343,-.113)
			var tip:=Vector3(s*.014,1.468,-.258)
			_rib([anchor,lateral,tip],[.01,.058,.0],IRON,7,.55)
			_rib([anchor,lateral+X*.043*s,tip],[.011,.016,.0],COAT,5)
			_rib([Vector3(s*.151,.904,.088),Vector3(s*.108,.84,.159),
				Vector3(s*.035,.576,.156)],[.019,.044,.0],BRASS,6,.45)
			_sail(Vector3(.083*s,.831,-.094),Vector3(.114*s,-.461+s*.086,-.287),
				.133,COAT if s<0. else DARK,-.72*s)
		_rib([Vector3(0.,.913,.17),Vector3(0.,.81,.192),Vector3(0.,.648,.156)],
			[.0,.049,.0],GLASS,6,.48)

	func _vane()->void:
		# A bent, tapering spar carries three broken blades of sea iron.
		# Their longest points lie behind the body so they frame the light
		# in the overhead view, without filling in the space inside the arch.
		var shoulder:=Vector3(.152,.054,-.082)
		var upper:=Vector3(.249,.213,-.12)
		var high:=Vector3(.237,.382,-.256)
		var tip:=Vector3(.102,.545,-.479)
		_rib([Vector3.ZERO,shoulder,upper,high,tip],[.052,.063,.029,.031,.0],IRON,7,.81)
		_rib([Vector3(.012,.017,.024),shoulder+Z*.047,upper+Z*.024,
			high+Z*.018,tip],[.018,.027,.014,.017,.0],COAT,5)
		_rib([shoulder+Z*.054,upper+Z*.025,high+Z*.028],
			[.008,.013,.0],GLASS,5)
		for j in 3:
			var fall:=.098*j
			var stem:=Vector3(.077+.058*j,-.012+.085*j,-.063-.016*j)
			var joint:=Vector3(.14+.083*j,-.085+.127*j,-.237-.024*j)
			var lower:=Vector3(.162+.11*j,-.219+.17*j,-.342-.038*j)
			var end:=Vector3(.069+.147*j,-.383+fall*1.66,-.601-.072*j)
			_rib([stem,joint,lower,end],[.034,.067-.006*j,.045,.0],
				COAT if j==1 else OXIDE,6,.62)
			_rib([stem,joint+X*.049,lower+X*.036,end],
				[.009,.013,.017,.0],BRASS if j==2 else IRON,5)
			_rib([joint+X*.036+Y*.009,lower+X*.029+Y*.01,end],
				[.004,.012,.0],GLASS if j==1 else BRASS,5)
		_pearl(shoulder+Z*.031,.035,BRASS)
		_pearl(shoulder+Z*.055,.022,FIRE)


	# Individual mantle leaves hang from the original moving cape joint.
	# The runner's narrower silk streamers spiral out from the same seam.
	# Closed cross sections keep both the lining and the turned edges visible.
	func _train(mystic:bool,long_cut:bool)->void:
		var s := -1. if long_cut else 1.
		var panel := INDIGO if mystic else SEA
		var fold := SILK if mystic else OXIDE
		var last := PackedVector3Array()
		var seam := [-1.,-.92,-.84,-.64,-.33,0.,.31,.61,.8,.91,1.]
		for i in 23:
			var t := i/22.
			var length := (1.292 if long_cut else .956) if mystic else (1.54 if long_cut else 1.16)
			var center:Vector3
			var width:float
			var roll:float
			if mystic:
				center = Vector3(s*(.139+.27*pow(t,1.3)),.062-t*length,
					-.103-.415*t-.125*sin(PI*t))
				width = .189+.098*sin(1.75*t)+.014*t
				roll = -.41*s+.22*sin(t*5.7+s)
			else:
				center = Vector3(s*(.112+.406*t+.153*sin(4.1*t))-.24*t*t,
					.081-.519*t+.078*sin(7.*t+s),-.119-length*t)
				width = .103+.016*sin(7.*t)-.025*t
				roll = s*.82+.73*sin(t*7.-.77)
			var cross_axis := Vector3(cos(roll),0.,sin(roll)) if mystic else Vector3(cos(roll),sin(roll),0.)
			var normal := Vector3(-sin(roll),0.,cos(roll)) if mystic else Vector3(sin(roll),-cos(roll),0.)
			var line := PackedVector3Array()
			for j in 22:
				var k := j if j<11 else 21-j
				var u:float = seam[k]
				var bend := .028*sin(7.5*u+t*4.)+.022*u*u if mystic else .012*sin(4.*u+t*5.)
				var hem := (s*u*.110-.08*absf(u-.18*s))*pow(t,6.)
				var offset := Y*hem if mystic else Z*(hem*1.35)
				line.append(center+cross_axis*width*u+normal*(bend+(-.006 if j<11 else .006))+offset)
			if i>0:
				for j in 22:
					var k := (j+1)%22
					var edge := j if j<11 else 20-j
					var dye := panel if edge in [2,3,5,6,8] else fold
					if edge in [0,9] or i==21:dye=RIM if mystic else EDGE
					if i==19 or (edge==1 and i>13):dye=GLASS
					_facet(last[j],line[j],line[k],last[k],dye)
			if i==0 or i==22:
				for j in 10:
					if i==0:_facet(line[j],line[j+1],line[20-j],line[21-j],panel)
					else:_facet(line[j],line[21-j],line[20-j],line[j+1],panel)
			last=line

	func _doublet(mystic:bool)->void:
		if mystic:
			# Cut on the bias: a single panel folds across the breast and
			# gathers at a polished knot above the left hip.
			_turn(Vector3.ZERO,[
				[1.037,.264,.217,INDIGO],[1.062,.282,.229,BRASS],
				[1.118,.278,.219,INDIGO],[1.143,.269,.216,SILK],
				[1.299,.32,.227,INDIGO],[1.417,.366,.247,INDIGO]],16)
			for j in 4:
				var row := 1.125+j*.054
				_rib([Vector3(-.25,row-.064,.102),Vector3(-.163,row,.199),
					Vector3(.023,row+.091,.248),Vector3(.191,row+.172,.189),
					Vector3(.274,row+.272,.073)],[.035,.059,.053,.071,.044],
					SILK if j==3 else INDIGO,6,.25)
			_rib([Vector3(-.25,1.174,.134),Vector3(-.123,1.263,.231),
				Vector3(.048,1.35,.258),Vector3(.224,1.424,.196),
				Vector3(.292,1.552,.075)],[.019,.021,.022,.025,.02],RIM,5)
			_pearl(Vector3(-.234,1.155,.146),.078,BRASS)
			_pearl(Vector3(-.245,1.167,.183),.049,FIRE)
		else:
			# Charcoal brigandine. The rows overlap in profile and carry
			# offset bronze pins. No head cover, mask or facial accessories.
			for j in 5:
				var width := .268+.022*j
				var depth := .216+.012*j
				var y := 1.048+j*.075
				_turn(Y*y,[[-.032,width*.92,depth*.92,DARK],
					[.0,width,depth,IRON],[.014,width+.004,depth+.003,OXIDE],
					[.094,width-.008,depth-.008,DARK]],16)
				for pin in 6:
					var a := (pin-2.5)*.394+.08*(j%2)
					_pearl(Vector3(sin(a)*width,y+.024,cos(a)*depth),.017,BRASS)
			for j in 3:
				var height := 1.504+.044*j
				_turn(Y*height,[[-.04,.283,.227,OXIDE],[-.008,.324,.26,SEA],
					[.011,.324,.253,GLASS if j==1 else OXIDE],[.029,.256,.214,SEA]],16)
			_rib([Vector3(-.23,1.618,.081),Vector3(-.32,1.57,.026),
				Vector3(-.301,1.541,-.102),Vector3(-.176,1.565,-.29)],
				[.049,.101,.095,.082],SEA,8)

	# Both disciplines hold carved sea glass with a dark core, a milk-white
	# cutting plane and a narrow light well. The twins turn back on themselves
	# like the two lower tips of a waxing moon.
	func _glass(long_blade:bool)->void:
		_turn(Vector3.ZERO,[
			[-.212,0.,0.,BRASS],[-.181,.052,.059,RIM],[-.145,.037,.039,BRASS],
			[.129,.032,.033,DARK],[.149,.058,.056,BRASS],[.17,.071,.078,RIM],
			[.201,.041,.046,IRON]],9)
		for s:float in [-1.,1.]:
			_rib([Y*.16,Y*.16+Z*.086*s,Y*(.17+.053*s)+Z*.168*s,
				Y*(.16+.144*s)+Z*.22*s],[.039,.044,.035,0.],BRASS,8,.64)
			_pearl(Y*.16+Z*.11*s,.032,FIRE)
		var last := PackedVector3Array()
		var finish := [SHELL,EDGE,GLASS,OXIDE,EDGE,SHELL,SEA,FIRE]
		for j in 17:
			var t := j/16.
			var at:Vector3
			var along:Vector3
			if long_blade:
				at=Vector3(.027*t,.177+1.195*t,.104*t-.427*t*t)
				along=Vector3(0.,1.195,.104-.854*t).normalized()
			else:
				var a := 3.40*t-.435
				at=Vector3(.034*t,.197+.347*(sin(a)+.421),.336*(.907-cos(a)))
				along=Vector3(0.,cos(a),sin(a))
			var edge := along.cross(X)
			var width := (.084 if long_blade else .106)*(.77+.26*sin(t*PI))*(1.-smoothstep(.72,1.,t))
			var depth := .32*width
			var ring := PackedVector3Array([
				at+edge*width,at+edge*.68*width+X*.57*depth,at+edge*.24*width+X*depth,
				at-edge*.68*width+X*.73*depth,at-edge*.89*width,
				at-edge*.63*width-X*.68*depth,at-edge*.16*width-X*depth,
				at+edge*.54*width-X*.63*depth])
			if j>0:
				for n in 8:
					var k := (n+1)%8
					_facet(ring[n],last[n],last[k],ring[k],finish[n])
			last=ring
