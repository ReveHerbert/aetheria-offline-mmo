extends Node3D

## Les Deux Phares. The chart and the seven decks share one waterline.
## No collision proxies or scene-level lighting. Only the six lights travel
## with the destructible structures, which the match places independently.
const Ashlar = preload("res://code/sea_stone.gd")
const SLATE = preload("res://art/slate.webp")
const ETCH = preload("res://art/etching.webp")
const CUT = preload("res://art/paving_normal.png")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BASALT := Color("303f48")
const JOINT := Color("14222c")
const LIMESTONE := Color("606e72")
const VERDIGRIS := Color("32665f")
const BRONZE := Color("70573a")
const GOLD := Color("ab8554")
const BONE := Color("978b6f")
const FIRE := [Color("57edd2"),Color("ffbc50")]
const GLAZE := [Color("195b56"),Color("805227")]
const CHANNELS := [Vector2(-14.5,-10.95),Vector2(-7.05,-1.95),Vector2(1.95,7.05),Vector2(10.95,14.5)]
static var _scenery := {}
static var _optics := {}

func build() -> void:
	if has_node("TidalAtlas"):
		return
	if _scenery.is_empty():
		_scenery["TidalAtlas"] = _paving()
		_scenery["Estuary"] = _sea()
		_scenery["Sluices"] = _quays()
		_scenery["BellViaduct"] = _viaduct()
		_scenery["Haar"] = _mist()
	for id in _scenery:
		var part := MeshInstance3D.new()
		part.name = id
		part.mesh = _scenery[id]
		if id == "Estuary":
			part.position.y = -.56
			part.extra_cull_margin = .08
		if id == "Haar":
			part.extra_cull_margin = .36
		if id != "Sluices":
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	preload("res://code/brine_fern.gd").new().sluices(self,CHANNELS)

func tower(team:int,core:bool) -> Node3D:
	var key := 2*team+int(core)
	if not _optics.has(key):
		_optics[key] = _lantern(team,core)
	var tower_root := Node3D.new()
	tower_root.name = ("Jade" if team==0 else "Amber")+("Beacon" if core else "Warden")
	var body := MeshInstance3D.new()
	body.name = "Lantern"
	body.mesh = _optics[key]
	tower_root.add_child(body)
	var lamp := OmniLight3D.new()
	lamp.name = "Incandescence"
	lamp.position.y = 4.12 if core else 2.26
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

# Preserve the exact open area of each lock, including the two shorter
# ones beside the bases. All seven faces meet at the walking datum.
func _paving() -> ArrayMesh:
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect:Rect2 in [Rect2(-25,-10.5,50,7.8), Rect2(-25,2.7,50,7.8),
			Rect2(-25,-2.7,10.5,5.4), Rect2(14.5,-2.7,10.5,5.4),
			Rect2(-10.95,-2.7,3.9,5.4), Rect2(-1.95,-2.7,3.9,5.4), Rect2(7.05,-2.7,3.9,5.4)]:
		for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var p := rect.position+rect.size*corner
			stone.set_uv(p*.2)
			stone.set_normal(U)
			stone.set_tangent(Plane(1,0,0,1))
			stone.add_vertex(Vector3(p.x,0,p.y))
	var mat := _shader(PAVEMENT)
	mat.set_shader_parameter("etch",ETCH)
	mat.set_shader_parameter("cut",CUT)
	stone.set_material(mat)
	return stone.commit()

# The centre of each causeway is bare, with the old coast charts picked
# out in wire along its shoulders. A quarter circle leads into each home
# harbour. The three bridges instead carry a transverse band of dark keys.
const PAVEMENT := """
shader_type spatial;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D etch : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cut : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 chart;
void vertex(){ chart = VERTEX.xz; }
float stroke(float d,float w,float aa) {
	return 1.0-smoothstep(w-aa,w+aa,abs(d));
}
void fragment(){
	vec2 p=chart;
	vec2 a=abs(p);
	float aa=max(.001,length(fwidth(p))*.47);
	vec2 tilt=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
	float grain=texture(slate,p*.35).g;
	float silt=texture(slate,tilt*vec2(.058,.093)).r;
	float chisel=texture(etch,(tilt+p*.31)*.17).r;
	vec2 dents=texture(cut,p*.271).rg-.5;
	vec2 fissure=texture(cut,tilt*.831).rg-.5;
	float lime=texture(etch,(p+tilt*.5)*.49+dents*.05).g;
	float scuff=clamp(.94*grain+.73*chisel+.44*silt-.49,0.,1.);
	vec2 axis=vec2(max(0.,a.x-15.5),a.y);
	float way=abs(length(axis)-6.5);
	float road=1.-smoothstep(1.67,1.90,way);
	float bridge=(1.-step(2.7,a.y))*(1.-step(14.5,a.x));
	float span=abs(a.x-9.*step(4.5,a.x));
	float lip=length(vec2(max(1.95-span,0.)*step(a.x,14.5)+max(a.x-14.5,0.),max(a.y-2.7,0.)));
	float border=min(lip,min(25.-a.x,10.5-a.y));
	// Circular courses around each set of footings.
	vec2 local=a-vec2(13.,6.5);
	float keep=step(17.,a.x);
	local=mix(local,a-vec2(22.,0.),keep);
	float r=length(local);
	float t=atan(local.y,local.x+.00001);
	float size=2.28+.58*keep;
	float wheel=step(r,size);
	// The courses are laid against a plumb line, but the edges are
	// chipped at three different scales. No displacement at the banks.
	vec2 chip=dents*.063+fissure*.085+vec2(lime-.33,chisel-.33)*.082;
	vec2 blocks=(p+chip)/vec2(1.44,.81);
	float row=floor(blocks.y);
	blocks.x=blocks.x*(.91+.26*fract(row*.3849))+.46*mod(row,2.)+.16*row;
	vec2 ties=(p+chip)/vec2(1.94,.52);
	ties.x+=.5*mod(floor(ties.y),2.);
	float course=(r+chip.x)*(4.+keep)/size;
	float count=12.+8.*floor(course);
	vec2 radial=vec2(count*t/6.2831853+chip.y,course);
	vec2 tile=mix(mix(blocks,ties,bridge),radial,wheel);
	float quarry=fract(52.982*fract(dot(floor(tile),vec2(.06711056,.00583715))));
	vec2 f=fract(tile)-.5;
	vec2 facet=abs(f);
	float bevel=.046+.105*quarry+.17*(grain-.56);
	float groove=max(max(facet.x,facet.y),.5*(facet.x+facet.y+bevel))+.066*(chisel-.32);
	float bed=smoothstep(.458-aa*.29,.503+aa*.29,groove);
	float salt=smoothstep(.419,.466,groove)*(1.-bed);
	float crack=stroke(f.y+f.x*(quarry*3.1-1.6)+.24+chip.y*2.7,.009,aa*.9);
	crack*=smoothstep(.65,.94,quarry)*smoothstep(.1,.42,facet.x+facet.y);
	float bank=1.-smoothstep(.03,1.36,border+(silt-.59)*1.13);
	float tide=silt+.48*(grain-.58)+.23*(lime-.34)+.18*bank;
	float wet=smoothstep(.61,.765,tide);
	float crust=smoothstep(.669,.78,grain+.44*(lime-.33)+.14*salt)*(.18+.82*bank);
	vec3 slate_tint=mix(vec3(.021,.031,.042),vec3(.049,.064,.073),road);
	slate_tint=mix(slate_tint,vec3(.060,.069,.069),bridge);
	slate_tint=mix(slate_tint,vec3(.031,.048,.052),.68*wheel);
	slate_tint=mix(slate_tint,vec3(.03,.057,.044),bank*smoothstep(.44,.67,tide));
	slate_tint*=clamp(.69+.56*quarry+1.6*(grain-.58)+.95*(chisel-.32)+.49*(lime-.32),.34,1.73);
	slate_tint*=mix(vec3(1.),vec3(.39,.55,.63),wet);
	slate_tint+=vec3(.05,.056,.046)*crust;
	slate_tint*=1.-.69*bed+.27*salt-.31*crack*(1.-bed);
	float silver=stroke(border-.25,.031,aa)+stroke(way-1.84,.018,aa)*(1.-wheel);
	float gilt=stroke(border-.12,.022,aa)+stroke(border-.39,.012,aa);
	float wire=stroke(way-1.70,.037,aa)+stroke(way-1.59,.010,aa);
	gilt+=wire*(1.-wheel);
	// Recessed iron mooring plates sit flush with the outer course.
	vec2 bay=vec2(abs(mod(p.x+1.25,2.5)-1.25),10.5-a.y);
	float plate=length((bay-vec2(0.,.48))*vec2(1.6,1.));
	slate_tint*=.56+.44*smoothstep(.21,.29,plate);
	gilt+=stroke(plate-.28,.038,aa);
	float w=stroke(r-size+.10,.045,aa)+stroke(r-size+.22,.013,aa);
	float rim=stroke(r-size+.58,.028,aa);
	float tick=abs(fract(t*7.639437+.5)-.5);
	silver+=w+.52*stroke(tick,.073,aa)*stroke(r-size+.38,.095,aa);
	gilt+=rim+stroke(r-size+.48,.027,aa);
	float scallop=length(vec2(span,p.y));
	// Cast drain grate with a narrow, oxidised annular flange.
	float grate=bridge*(1.-smoothstep(.58-aa,.58+aa,scallop));
	float bars=stroke(mod(p.x+.075,.15)-.075,.034,aa);
	slate_tint*=1.-grate*(.91-.58*bars);
	gilt+=bridge*(stroke(scallop-.642,.046,aa)+stroke(scallop-.756,.014,aa));
	silver+=bridge*(grate*bars*.31+stroke(span-1.42,.022,aa));
	float wear=smoothstep(.397,.754,scuff+.37*(lime-.33));
	vec3 pearl=mix(vec3(.023,.055,.055),vec3(.194,.208,.18),wear);
	vec3 ore=mix(vec3(.023,.078,.059),vec3(.26,.153,.061),wear);
	vec3 metal=mix(ore,pearl,clamp(silver,0.,1.));
	float inlay=clamp(gilt+silver,0.,1.)*(.32+.51*wear)*(1.-.68*bed);
	vec3 district=mix(vec3(.034,.32,.249),vec3(.47,.22,.043),smoothstep(-2.,2.,p.x));
	vec2 normal=(dents*1.12+fissure*.56)*(1.-wet*.67);
	normal+=sign(f)*smoothstep(vec2(.406),vec2(.49),facet)*.44*(1.-bed);
	ALBEDO=mix(slate_tint,metal,inlay);
	EMISSION=slate_tint*.032+district*(wheel*.007+min(1.,w+wire)*wear*.031);
	NORMAL_MAP=normalize(vec3(normal.x,-normal.y,1.))*.5+.5;
	AO=.98-.31*bed;
	ROUGHNESS=mix(.84-.51*wet,.54,inlay);
	SPECULAR=.26;
	METALLIC=.018+.53*inlay;
}
"""

func _sea() -> PlaneMesh:
	var waves := PlaneMesh.new()
	waves.size = Vector2(188,174)
	waves.subdivide_width = 92
	waves.subdivide_depth = 78
	waves.material = _shader(WATER)
	return waves

const WATER := """
shader_type spatial;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 sea;
void vertex(){
	sea=VERTEX.xz;
	VERTEX.y+=.037*sin(sea.x*.82+TIME*1.1)+.022*cos(sea.y*1.12-TIME*.71);
}
void fragment(){
	vec2 p=sea;
	vec2 a=abs(p);
	float swell=texture(slate,p*.048+TIME*vec2(.009,-.017)).g;
	vec2 q=p+vec2(.77,-.32)*(swell-.54);
	float run=texture(slate,q*vec2(.086,.192)+TIME*vec2(-.029,.018)).r;
	float eddy=texture(slate,q.yx*vec2(.38,.172)+TIME*vec2(.023,.037)).g;
	float crest=.44*run+.56*eddy;
	float shallows=1.-smoothstep(11.,20.,max(a.y,a.x-14.5));
	float span=abs(a.x-9.*step(4.5,a.x));
	float basin=step(a.x,14.5)*step(a.y,2.71);
	float margin=min(2.70-a.y,min(14.5-a.x,span-1.95));
	float gap=mix(length(max(a-vec2(25.,10.5),vec2(0.))),margin,basin);
	float lace=1.-smoothstep(.0,.85,gap+.35*(run-.52));
	float surf=lace*smoothstep(.55,.89,crest+.1*run);
	float shoal=.55*shallows+basin*.35;
	vec3 tide=mix(vec3(.003,.009,.021),vec3(.012,.053,.064),crest*shoal);
	vec3 glass=mix(vec3(.033,.32,.23),vec3(.33,.145,.041),smoothstep(-3.,3.,p.x));
	float loom=exp(-2.2*abs(span-2.31+.51*(eddy-.58)))*basin;
	vec3 froth=vec3(.08,.13,.133)*surf;
	ALBEDO=tide+froth;
	EMISSION=tide*.11+froth*.18+glass*(.036+.22*smoothstep(.54,.84,run))*loom;
	NORMAL_MAP=normalize(vec3(.39*(run-.60),.62*(eddy-.59),1.))*.5+.5;
	ROUGHNESS=.21+.14*eddy+.34*surf;
	METALLIC=.36;
}
"""

# A measured, stepped profile keeps the mortar courses and metal lips sharp.
# Turning it as a series of frusta avoids the rolling bellies of a spline.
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

func _lantern(team:int,core:bool) -> ArrayMesh:
	var s := Ashlar.new()
	var body:Color = GLAZE[team]
	var light:Color = FIRE[team]
	var stone := Color("526066").lerp(body,.21)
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

func _quays() -> ArrayMesh:
	var s := Ashlar.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 211107
	for slot:Vector2 in CHANNELS:
		for side:float in [-1.,1.]:
			var z := side*2.7
			var side_x := slot.x if side<0. else slot.y
			_retaining(s,Vector3(slot.x,0,z),Vector3(slot.y,0,z),-side*Z)
			_retaining(s,Vector3(side_x,0,-2.7),Vector3(side_x,0,2.7),-side*X)
			for j:float in [-1.,1.]:
				var corner := Vector3(side_x-side*.145,0,j*2.446)
				_shaft(s,corner,-.79,.035,.126,.12,BRONZE,2,8)
				_shaft(s,corner,.03,.105,.118,.088,GOLD,2,8)
				_shaft(s,corner,.098,.152,.089,.056,FIRE[int(side_x>0)],3,8)
			# Horizontal stops and sluice guides standing proud of each arch.
			for j:float in [-1.,1.]:
				var foot := Vector3(side_x-side*.078,-.36,j*1.34)
				s.block(foot,Vector3(.143,.716,.227),VERDIGRIS,2)
				s.block(foot-side*.083*X,Vector3(.042,.624,.068),BRONZE,2)
				s.block(foot+U*.344,Vector3(.151,.023,.264),GOLD,2)
	for side:float in [-1.,1.]:
		_retaining(s,Vector3(-25,0,side*10.5),Vector3(25,0,side*10.5),side*Z)
		_retaining(s,Vector3(side*25,0,-10.5),Vector3(side*25,0,10.5),side*X)
		for i in 21:
			var p := Vector3((i-10)*2.5,-.106,side*10.786)
			var large := (i%4==0)
			var height := .77 if large and side<0. else .237
			var stem := p+U*height
			s.block(p-U*.32,Vector3(.475,.722,.473),BASALT)
			_shaft(s,p,-.03,height,.2,.14,LIMESTONE,0,8)
			_shaft(s,stem,-.121,-.07,.205,.211,BRONZE,2,8)
			_shaft(s,stem,-.068,.022,.21,.168,JOINT,0,8)
			if large:
				_shaft(s,stem,.014,.074,.15,.142,GOLD,2,8)
				if side<0.:
					s.lamp(stem+U*.231,Color("f7cd8b"),.157)
			if i>0:
				var tip := p-U*.022
				s.m.tube([tip-X*2.5,tip-X*1.25-U*.21,tip],[.037,.034,.037],BRONZE,2,5)
		for j in 9:
			var p := Vector3(side*25.396,-.229,(j-4)*2.51)
			var radius := .352 if j%2==0 else .287
			_shaft(s,p,-.745,.314,radius,radius*.92,BASALT,0,8)
			_shaft(s,p,.293,.386,radius*.93,radius*.88,BRONZE,2,8)
			_shaft(s,p,.382,.406,radius*.84,radius*.84,JOINT,0,8)
			if j%2==0:
				s.m.ring(p+U*.412,U,radius*.71,.029,GOLD)
				_shaft(s,p,.393,.493,.152,.139,GLAZE[int(side>0)],2,8)
	# Two low, double-ended pilot boats in the lee of the northern quay.
	_skiff(s,Vector3(-16.2,-.592,-12.48),.245)
	_skiff(s,Vector3(10.64,-.588,-12.27),-.187)
	# Flakes of black shale at the margin. Nothing above the southern lip.
	for i in 73:
		var off := dice.randf_range(-27.,27.)
		var side := 1. if i%2 else -1.
		var p := Vector3(off,-1.34,side*dice.randf_range(11.9,14.95))
		if side<0. and (absf(off+16.2)<4.4 or absf(off-10.64)<4.25):
			continue
		for j in 3:
			var lean := Vector3(.081,dice.randf_range(0,3.),.081)
			var tint := BASALT.lerp(JOINT,dice.randf_range(.08,.72))
			var top := dice.randf_range(-.59,-.193)
			var size := Vector3(dice.randf_range(.243,.575),top-p.y,dice.randf_range(.11,.405))
			var pos := p+U*(size.y*.5)+X*(j-1)*.321
			s.block(pos,size,tint,0,Basis.from_euler(lean))
	return s.finish()

func _retaining(s:Ashlar,a:Vector3,b:Vector3,out:Vector3) -> void:
	var p := a-U*.752
	var q := b-U*.752
	var direction := a.direction_to(b)
	var depth := .098 if absf(a.x)>=24.99 or absf(a.z)>=10.49 else .056
	s.face(a,b,q,p,JOINT)
	var span := maxi(2,roundi(a.distance_to(b)/1.17))
	for i in span:
		var start := a.lerp(b,float(i)/span)+direction*.013
		var finish := a.lerp(b,float(i+1)/span)-direction*.013
		var tint := BASALT.lerp(LIMESTONE,.32+sin(2.31*i)*.145)
		s.bar(start+out*depth-U*.129,finish+out*depth-U*.129,depth*2.,.24,tint)
		s.bar(start+out*depth-U*.289,finish+out*depth-U*.289,depth*2.18,.052,BRONZE,2)
		s.bar(start+out*depth*.45-U*.503,finish+out*depth*.45-U*.503,depth,.355,BASALT)

# Lapstrake hulls, a dark bilge under the thwarts and a pair of oars
# spanned across the seats. Each boat is moored below the sight line.
func _skiff(s:Ashlar,pos:Vector3,yaw:float) -> void:
	var along := X.rotated(U,yaw)
	var beam := Z.rotated(U,yaw)
	var oak := Color("735038")
	var plank := Color("956b48")
	for side:float in [-1.,1.]:
		var prior:Array[Vector3] = []
		for i in 17:
			var u := i/8.-1.
			var end := u*u
			var reach := .782*(1.-end)*side
			var keel := pos+along*(2.44*u)
			var row:Array[Vector3] = []
			for j in 5:
				var rise := j*.25
				var spread := .43+.57*sqrt(rise)
				row.append(keel+beam*reach*spread+U*(-.13+.59*rise+.492*end*end))
				if j and i:
					var tint := VERDIGRIS if j==4 else oak.lerp(plank,.21*j)
					s.face(prior[j-1],prior[j],row[j],row[j-1],tint)
			if i:
				s.bar(prior[4],row[4],.08,.067,BRONZE,2)
				s.bar(prior[1],row[1],.047,.032,BASALT)
			if i%2==0 and i>0 and i<16:
				s.bar(row[1],row[4],.058,.061,plank)
			prior = row
	for j in 13:
		var t := (j-6)/7.
		var p := pos+along*t*2.12+U*.189
		var width := .591*(1.-t*t*.829)
		s.bar(p-beam*width,p+beam*width,.303,.045,oak.darkened(.28))
	for x:float in [-1.22,-.381,.496,1.32]:
		var p := pos+along*x+U*.358
		var spread := beam*.701*(1.-x*x*.17)
		s.bar(p-spread,p+spread,.189,.075,plank)
	for i:float in [-1.,1.]:
		var p := pos+along*(i*1.615)+U*(.56+.06*i)
		var q := pos-along*(i*1.425)+beam*i*.421+U*(.48+.06*i)
		s.bar(p,q,.062,.064,oak)
		s.bar(p,p.lerp(q,.23),.164,.041,BONE)
	var hook := pos+along*1.926
	_shaft(s,hook,.36,1.391,.043,.033,JOINT,2,6)
	s.bar(hook+U*1.36,hook+U*1.36-.341*along,.045,.045,BRONZE,2)
	s.lamp(hook+U*1.13-.308*along,Color("f2bb69"),.142)
	var stern := pos-along*2.41+U*.93
	var bollard := Vector3(snappedf(stern.x,2.5),.084,-10.791)
	s.m.tube([stern,(stern+bollard)*.5-U*.416,bollard],[.025,.024,.021],plank,0,5)

# Remains of a great aqueduct. The span above the slow-water bell still
# holds. Two missing courses on the west and east open the view to the sea.
func _viaduct() -> ArrayMesh:
	var s := Ashlar.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 572189
	var toe := Vector3(0,0,-18.54)
	for i in range(-4,4):
		var heel := toe+X*(i+.5)*9.
		var high := i in [-3,-1,0,3]
		_buttress(s,heel,high,1. if i<0 else -1.)
		for j in 17:
			var p := heel+Vector3(dice.randf_range(-2.51,2.51),-.84,dice.randf_range(-1.95,2.79))
			var rise := (1.-.263*p.distance_to(heel))*dice.randf_range(.85,3.54)
			if rise>.28:
				_crag(s,dice,p,dice.randf_range(.41,.959),rise)
		# Laid courses of cracked stone slip progressively into the water.
		for side:float in [-1.,1.]:
			if side<0. and i==-4 or side>0. and i==3:
				continue
			var bay := i+int(side>0.)
			var broken := bay in [-2,1]
			var count := (3 if side<0. else 6) if broken else 10
			_vault_half(s,heel,side,count)
			if broken:
				for k in 5:
					var p := heel+X*side*dice.randf_range(1.48,4.35)+Z*dice.randf_range(.48,2.65)
					var tilt := Vector3(dice.randf_range(.36,.88),.12*k,.41*k*side)
					s.block(p-U*.24,Vector3(1.32,.82,1.74),BASALT,0,Basis.from_euler(tilt))
			else:
				_spandrel(s,heel,side)
				if side>0. and bay!=0:
					_catenary(s,heel+U*2.952+Z*.784,9.,2.71,1.)
	# In profile the old bell reads as an open skirt with a separate clapper.
	var bell := toe+U*.626
	var cup := Color("587568")
	_shaft(s,bell,0.,.144,1.614,1.583,BRONZE,2,24)
	_shaft(s,bell,.131,.52,1.601,1.203,cup,2,24)
	_shaft(s,bell,.49,1.45,1.222,.905,cup,2,24)
	_shaft(s,bell,1.44,2.32,.912,.814,cup,2,24)
	_shaft(s,bell,2.3,2.56,.827,.473,BRONZE,2,24)
	_shaft(s,bell,2.52,2.78,.42,.336,JOINT,2,12)
	s.m.ring(bell+U*.46,U,1.28,.052,GOLD)
	s.m.ring(bell+U*1.52,U,.91,.031,GOLD)
	s.m.ring(bell+U*2.14,U,.849,.092,BRONZE)
	s.m.ball(bell-U*.344,Vector3(.32,.435,.32),BRONZE,2)
	_shaft(s,bell,-.36,.1,.152,.151,JOINT,2)
	for i in 12:
		var v := Z.rotated(U,i*TAU/12.)
		s.bar(bell+v*1.217+U*.514,bell+v*.913+U*1.394,.087,.055,BRONZE,2)
	s.block(bell+U*2.881,Vector3(3.706,.296,.644),BASALT)
	for side:float in [-1.,1.]:
		s.bar(bell+X*1.42*side+U*2.96,bell+X*1.42*side+U*4.92,.133,.122,BRONZE,2)
	# The older foundations run out to sea, well outside the main field.
	for j in 26:
		var x := dice.randf_range(-49.,49.)
		var z := dice.randf_range(-45.,-30.)
		var p := Vector3(x,-1.7,z)
		var height := dice.randf_range(6.,19.)*(.54+.46*absf(sin(.15*x)))
		var r := dice.randf_range(1.2,3.42)
		_crag(s,dice,p,r,height)
		_crag(s,dice,p+X*(r+.33)+Z*1.5,r*.84,height*.63)
	# Below the flanks, isolated mooring-stones and the cut ends of two
	# forgotten spans are visible when following a push towards the home light.
	for side:float in [-1.,1.]:
		for j in 18:
			var z := dice.randf_range(-14.53,9.44)
			var p := Vector3(side*dice.randf_range(28.84,33.67),-1.42,z)
			var r := dice.randf_range(.49,1.37)
			_crag(s,dice,p,r,dice.randf_range(.99,4.69))
		for j in 2:
			var heel := Vector3(side*(34.2+j*9.),0,-5.24)
			_buttress(s,heel,false,side)
			_vault_half(s,heel,side*(1.-2.*j),6 if j else 10)
	return s.finish()

func _buttress(s:Ashlar,p:Vector3,high:bool,side:float) -> void:
	var pillar := Color("46575a")
	s.block(p+U*.077,Vector3(2.44,2.53,3.2),JOINT)
	s.block(p+U*1.357,Vector3(2.62,.26,3.39),BASALT)
	s.block(p+U*1.56,Vector3(2.353,.22,3.097),LIMESTONE.darkened(.245))
	s.block(p+U*4.49,Vector3(1.702,5.909,1.93),pillar)
	s.block(p+U*4.78,Vector3(1.237,6.217,2.581),BASALT)
	s.block(p+U*7.821,Vector3(2.158,.44,2.754),JOINT)
	for j:float in [-1.,1.]:
		var rib := p+X*.836*j+Z*.866
		_shaft(s,rib,1.653,7.752,.283,.159,BASALT,0,7)
		_shaft(s,rib,2.114,2.345,.351,.32,pillar,0,7)
		_shaft(s,rib,6.85,7.051,.235,.228,BRONZE,2,7)
		s.bar(p+Z*1.644+U*1.231+X*.494*j,p+Z*1.22+U*4.7+X*.271*j,.234,.275,pillar)
		s.bar(p+Z*1.235+U*4.7+X*.271*j,p+Z*1.193+U*5.58,.189,.246,pillar)
		var fin := p+X*.737*j
		_shaft(s,fin,7.966,8.634,.286,.24,BASALT,0,6)
		_shaft(s,fin,8.593,9.678,.302,.027,JOINT,0,6)
	if high:
		_shaft(s,p,7.77,9.416,.712,.537,BASALT,0,8)
		_shaft(s,p,9.339,9.662,.774,.582,BRONZE,2,8)
		_shaft(s,p,9.61,12.58,.628,.03,VERDIGRIS.darkened(.32),2,8)
		for i in 4:
			var axis := Z.rotated(U,i*TAU/4.)
			s.bar(p+U*8.01+axis*.679,p+U*9.254+axis*.572,.103,.08,Color("d4ac75"),3)
	var bracket := p+U*2.406+Z*2.201
	s.bar(p+U*1.823+Z*1.213,bracket,.137,.151,BRONZE,2)
	s.bar(p+U*2.514+Z*1.212,bracket,.157,.16,JOINT,2)
	s.lamp(bracket+U*.239,Color("e3b87c") if side<0 else Color("94c7bb"),.24)

func _vault_half(s:Ashlar,p:Vector3,side:float,blocks:int) -> void:
	var a := p+U*2.327
	var b := p+U*6.635+X*4.5*side
	var control := a+U*3.149+X*.493*side
	var prior := a
	for i in blocks:
		var t := (i+1)*.1
		var q := a.lerp(control,t).lerp(control.lerp(b,t),t)
		var axis := prior.direction_to(q)
		var size := Vector3(1.76,.86 if i<9 else 1.083,q.distance_to(prior)-.008)
		var stone := BASALT.lerp(LIMESTONE,(i%3)*.131)
		var frame := Basis(Z,Z.cross(axis),axis)
		s.block((prior+q)*.5,size,stone,0,frame)
		s.bar(prior+Z*.907,q+Z*.907,.195,.16,JOINT)
		s.bar(prior+Z*1.002,q+Z*1.002,.058,.094,BRONZE,2)
		prior = q

func _spandrel(s:Ashlar,p:Vector3,side:float) -> void:
	var deck := p+U*7.539
	var end := deck+X*side*4.50
	s.bar(deck,end,1.658,.681,BASALT)
	s.bar(deck+U*.339,end+U*.339,1.928,.224,JOINT)
	s.bar(deck-U*.37+Z*.781,end-U*.37+Z*.781,.17,.145,LIMESTONE.darkened(.32))
	for i in 4:
		var a := deck+X*side*(.965+i*.902)
		s.bar(a-U*(2.99-.655*i),a,.324,1.154,BASALT)
		s.bar(a+U*.303,a+U*1.094,.171,.174,JOINT)
	s.bar(deck+U*1.074,end+U*1.074,.243,.229,BASALT)

func _catenary(s:Ashlar,p:Vector3,span:float,sag:float,r:float) -> void:
	var last := p
	for i in 16:
		var t := (i+1)/16.
		var q := p+X*(span*t)-U*(4.*sag*t*(1.-t))
		s.bar(last,q,.076*r,.082*r,BRONZE,2)
		if i%2==0:
			s.bar(last+U*.083,q-U*.071,.055,.057,JOINT,2)
		last = q

# Local fracture planes follow the same bedding, giving nearby slabs a
# shared direction of shear. Only three faces are needed across each stratum.
func _crag(s:Ashlar,dice:RandomNumberGenerator,p:Vector3,r:float,h:float) -> void:
	var prev := PackedVector3Array()
	var cut := dice.randf_range(.09,.82)
	var colour := JOINT.lerp(BASALT,dice.randf_range(.14,.92))
	var drift := Vector3(.116,0,-.116)*h
	for j in 3:
		var ring := PackedVector3Array()
		for i in 6:
			var a := cut+i*TAU/6.
			var w := r*(1.-.213*j)*dice.randf_range(.87,1.078)
			var offset := Vector3(cos(a)*w,h*j*(.482+cos(a+cut)*.045),sin(a)*w)
			ring.append(p+offset+drift*j*.5)
		if j>0:
			for i in 6:
				var k := (i+1)%6
				s.face(prev[i],prev[k],ring[k],ring[i],colour)
		prev = ring
	s.face(prev[0],prev[1],prev[2],prev[3],colour.lightened(.086))
	s.face(prev[0],prev[3],prev[4],prev[5],colour.lightened(.071))

# Only low banks of mist out at sea, independent of the scene fog setting.
func _mist() -> ArrayMesh:
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://code/arena_drift.gdshader")
	wind.set_shader_parameter("currents",SLATE)
	var sheets := SurfaceTool.new()
	sheets.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheets.set_material(wind)
	var dice := RandomNumberGenerator.new()
	dice.seed = 117
	for i in 22:
		var p := Vector3(dice.randf_range(-35.,35.),dice.randf_range(.49,2.204),dice.randf_range(-25.61,-15.41))
		var span := dice.randf_range(14.,32.)
		var height := dice.randf_range(3.,7.1)
		for j in 17:
			var t := j/16.
			var v := p+X*(span*(t-.5))+U*.21*sin(7.*t+i)+Z*.64*cos(6.*t+i)
			for y:float in [0.,1.]:
				sheets.set_uv(Vector2(t,y))
				sheets.add_vertex(v+(U-Z*.53)*height*(y-.5))
			if j:
				var n := i*34+j*2
				for k in [-2,-1,0,0,-1,1]:
					sheets.add_index(n+k)
	return sheets.commit()
