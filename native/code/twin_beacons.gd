extends Node3D

## The river, forests and causeways share the same waterline.
## Every lamp travels with its own destructible structure.
const Ashlar = preload("res://code/sea_stone.gd")
const SLATE = preload("res://art/slate.webp")
const ETCH = preload("res://art/etching.webp")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BASALT := Color("303f48")
const JOINT := Color("14222c")
const VERDIGRIS := Color("32665f")
const BRONZE := Color("70573a")
const GOLD := Color("ab8554")
const BONE := Color("978b6f")
const FIRE := [Color("57edd2"),Color("ffbc50")]
const GLAZE := [Color("195b56"),Color("805227")]
const Terrain=preload("res://code/twin_land.gd")
const Paths=preload("twin_paths.gd")
const WELLS:=Paths.WELLS
const CHANNELS:=Paths.BANKS
const MINT:=Color("65ffe1")
static var _optics:={}
static var _well_floor:ArrayMesh
static var _well_star:ArrayMesh
static var _sleeping:StandardMaterial3D
var _land:Terrain
var _wells:Array[MeshInstance3D]=[]
var _signal:=0
var _siege:=false
var _time:=0.

func build(detailed:=true)->void:
	if is_instance_valid(_land):return
	_land=Terrain.new()
	_land.name="Glasswater"
	add_child(_land)
	_land.signal_lane(_signal)
	_land.build()
	var atmosphere:=preload("res://code/twin_atmosphere.gd").new()
	atmosphere.name="RiverLife"
	add_child(atmosphere)
	atmosphere.build(detailed)
	preload("res://code/brine_fern.gd").new().sluices(self,CHANNELS)
	_land.siege(_siege)
	if not _well_floor:_cast_well()
	for i in WELLS.size():
		var p:Vector2=WELLS[i]
		var plinth:=MeshInstance3D.new()
		plinth.name="Tidewell%d"%i
		plinth.mesh=_well_floor
		plinth.position=Vector3(p.x,0.,p.y)
		plinth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plinth)
		var star:=MeshInstance3D.new()
		star.name="Tideglass"
		star.mesh=_well_star
		star.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plinth.add_child(star)
		_wells.append(star)
	_process(0.)

func siege(enabled:bool)->void:
	_siege=enabled
	if is_instance_valid(_land):_land.siege(enabled)

func signal_lane(lane:int)->void:
	_signal=lane
	if is_instance_valid(_land):_land.signal_lane(lane)

func _process(dt:float)->void:
	if _wells.is_empty():return
	# The simulation clock holds all four pendants still while paused.
	# In the art viewer there is no board, so run on local time instead.
	var ocean:=get_parent()
	var board:Variant=ocean.get("board") if ocean!=null and "board" in ocean else null
	var timers:Variant=null
	if board!=null and "well_ready" in board and "elapsed" in board:
		_time=float(board.elapsed)
		timers=board.well_ready
	else:
		_time+=dt
	for i in _wells.size():
		var star:=_wells[i]
		var charged:bool=timers==null or i>=timers.size() or float(timers[i])<=_time
		var clock:=_time+1.57*i
		star.position.y=.83+.079*sin(2.15*clock) if charged else .294
		star.rotation.y=clock*.83 if charged else i*PI*.5
		if charged and star.material_override!=null:
			star.material_override=null
			star.scale=Vector3.ONE
		elif not charged and star.material_override==null:
			star.material_override=_sleeping
			star.scale=Vector3.ONE*.39

func _cast_well()->void:
	# A bronze compass set flush into basalt. Four cut stones mark the
	# cardinal directions. The inlaid tide scale is readable from above.
	var s:=Ashlar.new()
	_shaft(s,Vector3.ZERO,-.04,.061,1.43,1.35,JOINT,0,32)
	_shaft(s,Vector3.ZERO,.058,.094,1.33,1.27,BASALT,0,32)
	s.m.ring(U*.082,U,1.262,.027,BRONZE)
	s.m.ring(U*.104,U,.819,.015,GOLD)
	s.m.ring(U*.108,U,.521,.048,VERDIGRIS)
	s.m.ring(U*.099,U,.437,.018,BRONZE)
	for i in 32:
		var ray:=Z.rotated(U,i*TAU/32.)
		var mark:=i%4==0
		var radial:=1.133 if not mark else 1.064
		s.bar(U*.108+ray*radial,U*.108+ray*1.204,.038 if mark else .019,.022,GOLD if mark else BRONZE,2)
		if not mark:continue
		var long_axis:=i%8==0
		var tip:=U*.115+ray*(1.109 if long_axis else .985)
		var base:=U*.115+ray*.731
		s.m.gem(base,tip,.073 if long_axis else .048,Color("5eb9a7"),2)
		var spoke:=U.cross(ray)*.079
		s.m.tube([U*.117+ray*.537-spoke,base,U*.117+ray*.537+spoke],[.013,.028,.013],GOLD,2,5)
	_well_floor=s.finish()
	# The twin arcs describe an astrolabe around the floating shard. A
	# single batched mesh per pendant lets each one go dark independently.
	s=Ashlar.new()
	s.m.gem(-U*.305,U*.526,.205,MINT)
	s.m.gem(-U*.245,-U*.454,.147,Color("39bda9"))
	s.m.ring(-U*.218,U,.153,.022,GOLD)
	s.m.ring(U*.087,U,.412,.016,BRONZE)
	for j in 2:
		var n:=Vector3(.32,.44 if j else -.44,.86).normalized()
		s.m.ring(Vector3.ZERO,n,.485,.016,GOLD)
	for i in 4:
		var ray:=Z.rotated(U,i*PI*.5)
		var tip:=ray*.413+U*.088
		s.m.ball(tip,Vector3(.039,.039,.039),Color("b1fff1"),3,Vector3.ZERO,8)
		if i%2==0:
			s.m.gem(ray*.50-U*.166,ray*.50+U*.169,.069,MINT)
	_well_star=s.finish()
	_sleeping=StandardMaterial3D.new()
	_sleeping.albedo_color=Color("2d5a58")
	_sleeping.metallic=.46
	_sleeping.roughness=.64
	_sleeping.cull_mode=BaseMaterial3D.CULL_DISABLED

func tower(team:int,core:bool,inner:=false) -> Node3D:
	var key := 4+team if inner else 2*team+int(core)
	if not _optics.has(key):
		_optics[key] = _lantern(team,core,inner)
	var tower_root := Node3D.new()
	tower_root.name = ("Jade" if team==0 else "Amber")+("Beacon" if core else "Keep" if inner else "Warden")
	var body := MeshInstance3D.new()
	body.name = "Lantern"
	body.mesh = _optics[key]
	tower_root.add_child(body)
	if inner:
		var seal:=MeshInstance3D.new()
		seal.name="Seal"
		if not _optics.has(6+team):_optics[6+team]=_seal(team)
		seal.mesh=_optics[6+team]
		seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tower_root.add_child(seal)
	var lamp := OmniLight3D.new()
	lamp.name = "Incandescence"
	lamp.position.y = 4.12 if core else 2.58 if inner else 2.26
	lamp.light_color = FIRE[team]
	lamp.light_energy = 2.48 if core else 1.36
	lamp.light_specular = .18
	lamp.light_volumetric_fog_energy = .23
	lamp.omni_range = 6.7 if core else 4.35
	lamp.omni_attenuation = 1.65
	tower_root.add_child(lamp)
	return tower_root

func _shader(source:String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = source
	mat.shader = shader
	mat.set_shader_parameter("slate",SLATE)
	return mat

func _shaft(s:Ashlar,p:Vector3,y0:float,y1:float,r0:float,r1:float,hue:Color,kind:=0,sides:=12) -> void:
	s.m.tube([p+U*y0,p+U*y1],[r0,r1],hue,kind,sides)

# Mantles, ferrules and Fresnel optics are batched by tower, including the
# lamp itself. Keep salt, copper bloom and tool marks in tower-local space.
const FOUNDRY := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D etch : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 stone;
varying vec3 pole;
void vertex(){stone=VERTEX;pole=NORMAL;}
void fragment(){
	vec3 w=pow(abs(pole),vec3(4.));
	w/=max(.001,w.x+w.y+w.z);
	vec2 xy=stone.xy+stone.z*vec2(.24,-.078);
	vec2 zy=stone.zy+stone.x*vec2(-.21,.057);
	float strata=texture(slate,stone.xz*.87).g*w.y+texture(slate,xy*.87).g*w.z+texture(slate,zy*.87).g*w.x;
	vec2 q=stone.xz+stone.y*vec2(.36,.79);
	float pit=texture(etch,q*1.35).g;
	float drip=texture(slate,(xy+zy*.628)*vec2(1.81,.16)).g;
	float nick=texture(etch,vec2(q.x+q.y*.63,stone.y*.32+q.y*.023)*1.46).r;
	float metal=step(1.5,UV2.x)*(1.-step(2.5,UV2.x));
	float glass=step(2.5,UV2.x);
	vec3 c=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	float wear=clamp(2.3*(strata-.58)+.59+pit-.32,0.,1.);
	float oxide=1.-smoothstep(.435,.593,drip+.56*(nick-.33)+.53*(strata-.60));
	float damp=1.-smoothstep(.18,.84,stone.y+.76*(drip-.58));
	vec3 ink=c*(.29+wear*.86);
	vec3 tarnish=mix(ink,vec3(.017,.068,.054)*(.40+.61*wear),oxide);
	float scar=smoothstep(.42,.60,nick)*(.75-.39*wear);
	vec3 tint=mix(ink,tarnish*.81,metal)*(1.-scar)*(1.-.33*damp);
	float relief=strata*.061+pit*.023+nick*.016;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 tx=cross(dy,n),ty=cross(n,dx);
	float area=dot(dx,tx);
	vec3 slope=(dFdx(relief)*tx+dFdy(relief)*ty)*sign(area)/max(abs(area),.000001);
	float polish=metal*wear*(1.-oxide);
	// Thick glass ground into rings. Most light escapes at the
	// horizon of each optic, leaving the upper hemisphere translucent.
	float rim=clamp(abs(dot(n,VIEW)),0.,1.);
	float rings=sin(64.*stone.y+1.1*(drip-.58));
	float ribs=smoothstep(.21,.89,rings);
	float caustic=.17+.38*rim*rim+.28*ribs;
	float flame=caustic*(.71+.30*wear)*(.97+.03*sin(TIME*2.7+stone.y));
	NORMAL=normalize(n-slope*(1.-glass)*(.60-.38*polish));
	ALBEDO=mix(tint,c*.126,glass);
	METALLIC=.41*metal+.31*polish+.085*glass;
	ROUGHNESS=clamp(.85-.075*wear-.36*polish-.41*glass-.22*damp,.33,.94);
	SPECULAR=.245-.085*glass;
	EMISSION=tint*.027+c*glass*flame;
}
"""

static var _casting:ShaderMaterial

func _lantern(team:int,core:bool,inner:=false) -> ArrayMesh:
	var s := Ashlar.new()
	var body:Color = GLAZE[team]
	var light:Color = FIRE[team]
	var stone := Color("716348").lerp(body,.21)
	var inset := JOINT.lerp(body,.28)
	var bronze := BRONZE.lerp(body,.22)
	var skirting := 1.48 if core else 1.15
	var top := 3.06 if core else 1.41
	var crown := .77 if core else .59
	var count := 8 if core else 6
	var zero := Vector3.ZERO
	_shaft(s,zero,-.065,.149,skirting,skirting-.065,JOINT)
	_shaft(s,zero,.145,.238,skirting-.062,skirting-.10,bronze,2)
	_shaft(s,zero,.236,.38,skirting-.104,skirting-.17,BASALT)
	_shaft(s,zero,.371,top,skirting*.77,crown,inset)
	_shaft(s,zero,.374,.47,skirting*.88,skirting*.84,stone)
	# Raised stone ribs, copper bows and tall lit flutes on each facet.
	for i in count:
		var ray := Z.rotated(U,(i+.5)*TAU/count)
		var rib := Z.rotated(U,i*TAU/count)
		var tang := U.cross(rib)
		var foot := ray*skirting*.89+U*.35
		var root := ray * skirting * 1.24 - U * .036
		s.m.tube([root,foot+ray*.15,ray*skirting*.81+U*top*.62],[.176,.122,.056],stone,0,6)
		var knee := ray*skirting*.82+U*top*.49
		var shoulder := ray*(crown+.091)+U*(top-.18)
		s.bar(foot,knee,.25,.256,stone)
		s.bar(knee,shoulder,.18,.179,stone)
		s.bar(knee+.136*ray,shoulder+.092*ray,.054,.044,GOLD,2)
		var r := skirting*.77
		var b := rib*lerpf(r,crown,.27)+U*lerpf(.37,top,.27)
		var cap := rib*lerpf(r,crown,.78)+U*lerpf(.37,top,.78)
		s.bar(b,cap,.28,.085,body,2)
		s.bar(b+.051*rib,cap+.051*rib,.104,.04,light.darkened(.29),3)
		if core:
			# A shadowed slit set into a pointed head of individually
			# fitted leadwork. The outer ribs shoulder a gallery above.
			for j:float in [-1.,1.]:
				var cheek := tang*.164*j
				var frame := cap+.052*rib+cheek
				s.bar(b+.049*rib+cheek,frame,.041,.045,bronze,2)
				s.bar(frame,cap+.31*U,.046,.048,GOLD,2)
			s.bar(shoulder,ray*1.126+U*(top+.194),.184,.176,BASALT)
			s.bar(foot+ray*.15,knee+ray*.14,.12,.08,bronze,2)
	_shaft(s,zero,.492,.544,skirting*.835,skirting*.82,bronze,2)
	_shaft(s,zero,top-.22,top-.13,crown+.157,crown+.18,bronze,2)
	_shaft(s,zero,top-.135,top+.08,crown+.092,crown+.36,BASALT)
	_shaft(s,zero,top+.06,top+.16,crown+.36,crown+.326,bronze,2)
	_shaft(s,zero,top+.153,top+.252,crown+.3,crown+.275,JOINT)
	s.m.ring(U*(top+.228),U,crown+.277,.035,GOLD)
	if core:
		_beacon(s,light,body)
	elif inner:
		_keep(s,light,body)
	else:
		_warden(s,light,body)
	if not _casting:
		_casting = _shader(FOUNDRY)
		_casting.set_shader_parameter("etch",ETCH)
	var cast_mesh:ArrayMesh = s.m.finish().body[0]
	cast_mesh.surface_set_material(0,_casting)
	return cast_mesh

# The lantern room has two stacked prisms and an open, scalloped crown.
# Keeping the apex smaller than the lenses leaves a bright rim from above.
func _beacon(s:Ashlar,light:Color,body:Color) -> void:
	var zero := Vector3.ZERO
	var lens := light.lerp(Color.WHITE,.102)
	_shaft(s,zero,3.3,3.49,.764,.72,body,2)
	_shaft(s,zero,3.48,3.58,.78,.793,GOLD,2)
	_shaft(s,zero,3.57,3.92,.726,.779,light,3,16)
	_shaft(s,zero,3.89,4.14,.802,.792,lens,3,16)
	_shaft(s,zero,4.131,4.49,.771,.658,light,3,16)
	for y:float in [3.71,3.83,4.23,4.36]:
		s.m.ring(U*y,U,.773-maxf(0.,y-4.14)*.29,.018,BONE,2)
	_shaft(s,zero,4.48,4.584,.775,.697,GOLD,2)
	_shaft(s,zero,4.58,4.664,.69,.586,BASALT)
	_shaft(s,zero,4.66,4.771,.561,.38,body,2)
	_shaft(s,zero,4.769,5.035,.379,.114,VERDIGRIS,2)
	for i in 8:
		var ray := Z.rotated(U,(i+.5)*TAU/8.)
		var p := U*3.312+ray*1.008
		var q := U*4.52+ray*.728
		s.bar(p,p+U*.354,.05,.058,BRONZE,2)
		s.bar(U*3.558+ray*.804,q,.114,.098,JOINT,2)
		s.bar(U*3.558+ray*.871,q+ray*.059,.042,.029,BRONZE,2)
		s.bar(q,U*4.787+ray*.366,.056,.055,BRONZE,2)
		var tear := U*(4.998-.043*((i*3)%4))+ray*(.81+.024*(i%3))
		s.m.tube([q+ray*.048,tear-U*.139,tear],[.092,.057,.009],BASALT,2,6)
		s.m.gem(tear-U*.12,tear+U*.038,.036,light)
	s.m.ring(U*3.599,U,1.008,.03,GOLD)
	s.m.ring(U*3.474,U,1.008,.017,BRONZE)
	_shaft(s,zero,5.018,5.132,.135,.091,GOLD,2)
	s.m.ball(U*5.167,Vector3(.126,.143,.126),lens,3,Vector3.ZERO,10)

# The smaller lantern sits in a three-pronged cradle. Its intersecting
# meridians, rather than a miniature roof, distinguish it when zoomed out.
func _warden(s:Ashlar,light:Color,body:Color) -> void:
	var centre := U*2.186
	var zero := Vector3.ZERO
	_shaft(s,zero,1.658,1.861,.596,.417,body,2)
	s.m.ring(U*1.79,U,.495,.046,GOLD)
	s.m.ball(centre,Vector3(.484,.56,.484),light.lerp(Color.WHITE,.063),3,Vector3.ZERO,16)
	s.m.ring(centre,Vector3(.05,.46,.91),.595,.042,BRONZE)
	s.m.ring(centre,Vector3(.9,.22,-.48),.632,.027,BRONZE)
	s.m.ring(centre,U,.662,.026,JOINT)
	s.m.ring(centre+U*.054,U,.494,.021,JOINT)
	s.m.ring(centre+U*.353,U,.391,.015,BRONZE)
	# Hammered vertical iron straps clasp the orb at a copper boss.
	for j in 6:
		var ray := Z.rotated(U,(j+.5)*TAU/6.)
		s.m.tube([centre+ray*.35-U*.38,centre+ray*.493-U*.093,centre+ray*.47+U*.201,
			centre+ray*.33+U*.449,centre+ray*.115+U*.549],[.039,.028,.026,.031,.019],JOINT,2,5)
	_shaft(s,zero,2.714,2.787,.163,.107,BRONZE,2,8)
	_shaft(s,zero,2.783,2.82,.094,.069,body,2,8)
	for i in 3:
		var out := Z.rotated(U,TAU*(i+.48)/3.)
		var a := U*1.61+out*.735
		var b := U*2.069+out*.812
		var c := U*2.458+out*.765
		var tip := U*(2.828-i*.061)+out*(.53+i*.036)
		var shard := U.cross(out)*.089
		s.m.tube([a,b,c,tip],[.187,.147,.117,.032],body.lerp(JOINT,.39),2,7)
		s.m.tube([a+out*.168,b+out*.14,c+out*.117,tip],[.047,.044,.032,.013],GOLD,2,5)
		s.m.tube([b+shard,c+shard*1.43,tip+shard*1.65-U*(.073+i*.051)],[.081,.052,.008],BASALT,2,6)
		s.m.tube([b-shard,c-shard,tip-shard*.68-U*(.21-i*.042)],[.076,.05,.008],BRONZE,2,5)
		s.m.gem(tip-U*.147,tip+U*.07,.045,light)

# Four swept bronze ribs hold a cut prism above the inner keep. Its
# square crown is legible beside the outer wardens' round, open cradles.
func _keep(s:Ashlar,light:Color,body:Color)->void:
	var o:=Vector3.ZERO
	_shaft(s,o,1.64,1.83,.77,.57,body,2,8)
	_shaft(s,o,1.82,1.91,.54,.67,GOLD,2,8)
	_shaft(s,o,1.91,2.53,.32,.61,light,3,8)
	_shaft(s,o,2.53,3.33,.61,.039,light.lerp(Color.WHITE,.24),3,8)
	for i in 4:
		var ray:=Z.rotated(U,(i+.5)*PI*.5)
		var tan_axis:=U.cross(ray)
		var base:=U*1.53+ray*.77
		var knee:=U*2.08+ray*.93
		var joint:=U*2.63+ray*.76
		var tip:=U*3.55+ray*.53
		s.m.tube([base,knee,joint,tip],[.218,.17,.13,.009],body,2,8)
		s.m.tube([base+ray*.17,knee+ray*.151,joint+ray*.12,tip],[.052,.049,.039,.009],GOLD,2,6)
		s.m.gem(joint+ray*.121-U*.144,joint+ray*.121+U*.16,.081,light)
		for side:float in [-1.,1.]:
			var spur:=joint+tan_axis*side*.229+U*.19
			s.m.tube([knee,spur,tip-U*.25+tan_axis*side*.15],[.092,.078,.007],BRONZE,2,6)
			s.bar(base,joint+tan_axis*side*.163,.056,.05,BASALT)
	s.m.ring(U*2.487,U,.61,.029,GOLD,2)
	s.m.ring(U*2.55,U,.618,.024,JOINT,2)
	s.m.ring(U*2.619,U,.55,.019,BRONZE,2)

# The chain stays on the foundation until its lane's outer warden falls.
func _seal(team:int)->ArrayMesh:
	var s:=Ashlar.new()
	for i in 12:
		var ray:=Z.rotated(U,i*TAU/12.)
		var tangent:=U.cross(ray)
		var centre:=ray*1.319+U*.47
		var tail:=centre-tangent*.286
		var head:=centre+tangent*.286
		s.m.tube([tail,centre-U*.125,head],[.027,.035,.027],FIRE[team],3,6)
		s.m.tube([tail,centre+U*.125,head],[.027,.035,.027],FIRE[team],3,6)
		s.m.ring(head,ray,.082,.026,GOLD,2)
		s.m.gem(centre-U*.071,centre+U*.071,.046,FIRE[team])
	return s.finish()
