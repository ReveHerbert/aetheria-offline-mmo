extends Node3D

# The island's origin is the local floor. A place for the standing reader
# is left open on the south (+Z) lip of each stone.
const EAST := Vector3(10.8,0.,-9.2)
const WEST := Vector3(-10.6,0.,-9.05)
const DESK := .774
const INK := Color("#172a44")
const LAPIS := Color("#304e78")
const VEIN := Color("#55859b")
const PEARL := Color("#bdd3dc")
const TIDE := Color("#7de9df")
const GROVE := Color("#356660")
const GOLD := Color("#c4b38d")
const VELLUM := Color("#eadfc9")
const MILK := Color("#def6ff")

# One opaque batch for both sets of furniture, one for each moving
# miniature, and one translucent skin. No per-frame mesh updates.
static var library: Array[ArrayMesh] = []
var _tool: SurfaceTool
var _count := 0
var _leaf := 0.
var _sea: MeshInstance3D
var _atlas: MeshInstance3D
var _time := 0.

func _ready() -> void:
	if library.is_empty():
		var finish := _enamel()
		_begin()
		_common(EAST,1.)
		_common(WEST,-1.)
		_windward()
		library.append(_finish(finish))
		_begin()
		_little_sea()
		library.append(_finish(finish))
		_begin()
		_drop_skin()
		library.append(_finish(_water()))
		_begin()
		_open_atlas()
		library.append(_finish(finish))
		_tool=null
	_piece(self,"ReadingStones",0)
	_sea=_piece(self,"ASeaToShare",1)
	_piece(_sea,"Meniscus",2)
	_atlas=_piece(self,"AtlasOfCurrents",3)
	_atlas.extra_cull_margin=.55
	_process(0.)

func _piece(holder: Node3D, title: String, slot: int) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=title
	part.mesh=library[slot]
	if slot!=0:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(part)
	return part

func _process(dt: float) -> void:
	_time+=dt
	var beat:=_time*1.14
	_sea.position=EAST+Vector3(.034*sin(beat*.41),1.307+.045*sin(beat),-.02)
	_sea.rotation=Vector3(.11,.25*sin(.48*beat)-.21,.045*sin(beat*.73))
	_atlas.position=WEST+Vector3(0.,1.183+.037*cos(beat*.88),-.035)
	_atlas.rotation=Vector3(.33+.035*sin(beat*.64),.19+.13*cos(.38*beat),.043*cos(beat*.61))

# The lacquer, worn leather, shell and paper share a procedural finish.
# UV carries metal and light strength. Only the loose folio turns about
# the spine. Its fore edge and corners lag behind the sewn edge.
func _enamel() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D hide : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 grain;
void vertex() {
	grain = VERTEX;
	if (UV2.x > 1.5) {
		float beat = TIME*.78+VERTEX.y*2.76+.49*VERTEX.z;
		VERTEX.y += .083*sin(beat)+.016*cos(TIME*1.93+19.*VERTEX.x);
		VERTEX.x += .093*cos(beat*.68);
		VERTEX.z += .074*sin(beat*.74);
	} else if (UV2.x > .5) {
		float turn = .5 - .5*cos(.94*TIME);
		float billow = sin(turn*3.141593);
		float a = .455 + 2.232*turn - billow*(.86*VERTEX.x + .47*VERTEX.z);
		mat2 fold = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		float bow = .024+.063*sin(min(1.,abs(VERTEX.x)*2.12)*3.141593);
		VERTEX = vec3(fold*VERTEX.xy,VERTEX.z) + vec3(0.,bow,0.);
		NORMAL = vec3(fold*NORMAL.xy,NORMAL.z);
	}
}
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 p = grain * vec3(12.,38.,13.);
	float seam = dot(p,vec3(.39,.73,.81)) + 1.36*sin(.66*p.x+p.z*.21) + .36*cos(p.z*1.6-p.x);
	float vein = pow(.5+.5*cos(seam),10.)*(1.-smoothstep(.2,1.5,fwidth(seam)));
	float brush = sin(6.7*seam + .67*sin(p.z*3.));
	brush *= 1.-smoothstep(.14,.74,fwidth(seam));
	float rim = pow(max(0.,1.-max(0.,dot(n,VIEW))),3.);
	vec2 uv = grain.xz+grain.y*vec2(.31,.77);
	float speck = texture(hide,uv*1.54).r;
	float grain_line = texture(hide,uv*vec2(.75,2.83)).g;
	vec3 dye = COLOR.rgb*(.43+.75*speck+.52*grain_line+.034*brush+.083*vein);
	dye *= 1.-.28*smoothstep(.36,.86,COLOR.r);
	ALBEDO = dye;
	NORMAL = n;
	METALLIC = UV.x;
	ROUGHNESS = clamp(.57-.21*UV.x+.046*brush-.055*vein,.24,.71);
	EMISSION = dye*(.52*UV.y+.018+.09*rim) + vec3(.03,.07,.08)*vein*UV.x;
}
"""
	mat.set_shader_parameter("hide",preload("res://art/ossuary_limestone.webp"))
	return mat

func _water() -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
varying vec3 skin_pos;
void vertex() { skin_pos=VERTEX; }
void fragment() {
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	float y = skin_pos.y-.052*sin(skin_pos.x*8.+TIME*1.35)-.032*cos(skin_pos.z*13.-TIME);
	float width = max(.008,fwidth(y));
	float foam = 1.-smoothstep(.0,width+.009,abs(y-.033));
	float band = .5+.5*cos(30.*y+2.*sin(skin_pos.x*6.-TIME));
	vec3 sea = mix(vec3(.026,.21,.56),vec3(.06,.68,.63),band*.45+.49*foam);
	ALBEDO = sea;
	EMISSION = sea*(.43+.6*edge)+vec3(.53,.96,1.)*(foam*.86+edge*1.36);
	ROUGHNESS=.115;
	ALPHA = clamp(.17+.14*(1.-smoothstep(-.15,.03,y))+.34*foam+.65*edge,.14,.94);
}
"""
	return mat

func _begin() -> void:
	_tool=SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_count=0
	_leaf=0.

func _finish(mat: Material) -> ArrayMesh:
	_tool.set_material(mat)
	_tool.generate_normals()
	return _tool.commit()

func _vertex(p: Vector3, dye: Color, polish: float, light: float) -> void:
	_tool.set_color(dye.srgb_to_linear())
	_tool.set_uv(Vector2(polish,light))
	_tool.set_uv2(Vector2(_leaf,0.))
	_tool.add_vertex(p)
	_count+=1

# Join the current row to the preceding row. Rings have no duplicated
# seam. An open sheet instead uses its first and last column as borders.
func _stitch(width: int, closed:=true) -> void:
	var start:=_count-width*2
	for i: int in (width if closed else width-1):
		var a:=start+i
		var b:=start+(i+1)%width
		_tool.add_index(a)
		_tool.add_index(b)
		_tool.add_index(b+width)
		_tool.add_index(a)
		_tool.add_index(b+width)
		_tool.add_index(a+width)

# Radius, elevation and dye along a turned profile. The stone table has
# a scooped place at the front for elbows and a chipped opaline selvage.
func _turn(center: Vector3, profile: Array, steps: int, polish: float, stone:=false) -> void:
	for j in profile.size():
		var ring:Array=profile[j]
		for i in steps:
			var a:=TAU*i/steps
			var r:float=ring[0]
			var h:float=ring[1]
			var dye:Color=ring[2]
			var p:=Vector3(cos(a)*r,h,sin(a)*r)
			if stone:
				var scale_r:=.946+.026*cos(3.*a-.65)+.016*sin(7.*a)+.011*cos(19.*a+.9)
				p.x*=scale_r
				p.z*=.91*scale_r-.17*pow(maxf(0.,sin(a)),6.)
				if r>1.:
					p.y+=.008*sin(12.*a+.45)+.0045*cos(29.*a)
					dye=dye.lerp(VEIN,.28+.24*sin(a*22.+float(j)*.79))
			_vertex(center+p,dye,polish,ring[3] if ring.size()>3 else 0.)
		if j>0:_stitch(steps)

func _thread(path: PackedVector3Array, radius: float, dye: Color, light:=0., taper:=false, sides:=5) -> void:
	var guide:=Vector3.UP
	for j in path.size():
		var d:=path[maxi(0,j-1)].direction_to(path[mini(path.size()-1,j+1)])
		if absf(guide.dot(d))>.97:guide=Vector3.RIGHT if absf(d.x)<.8 else Vector3.BACK
		var u:=d.cross(guide).normalized()
		guide=u.cross(d)
		var r:=radius
		if taper:r*=.045+.955*sin(PI*j/(path.size()-1))
		for k in sides:
			var a:=TAU*k/sides
			_vertex(path[j]+r*(u*cos(a)+guide*sin(a)),dye,.48,light)
		if j>0:_stitch(sides)

func _curl(start: Vector3, bend: Vector3, finish: Vector3, end: Vector3, radius: float, dye: Color, shine:=0.) -> void:
	var path:=PackedVector3Array()
	for i in 12:path.append(start.bezier_interpolate(bend,finish,end,i/11.))
	_thread(path,radius,dye,shine,true)

func _spark(p: Vector3, r: float, hue:=TIDE, light:=1.22) -> void:
	_turn(p,[[.0001,-r,hue,light],[r,0.,hue,light],[.0001,r,hue,light]],5,.17)

func _common(center: Vector3, hand: float) -> void:
	var top:=center+Vector3.UP*DESK
	_turn(center,[[.008,.018,INK],[.439,.018,INK],[.47,.05,VEIN],[.448,.064,PEARL],
		[.28,.13,LAPIS],[.195,.35,INK],[.25,.515,VEIN],[.39,.556,LAPIS],
		[.78,.597,INK],[1.04,.631,LAPIS],[1.114,.667,VEIN],[1.12,.682,GOLD],
		[1.144,.709,LAPIS],[1.15,.735,VEIN],[1.131,.756,PEARL],[1.064,.77,VEIN],
		[.96,DESK,LAPIS],[.76,DESK,INK],[.58,DESK,LAPIS],[.46,DESK,VEIN],
		[.39,DESK,GROVE],[.25,DESK,LAPIS,.18],[.001,DESK,VEIN,.42]],64,.39,true)
	for j in 6:
		var a:=TAU*j/6.
		var out:=Vector3(cos(a),0.,sin(a))
		var tangent:=out.cross(Vector3.UP)*hand
		var root:=center+out*.427+Vector3.UP*.044
		var lip:=center+out*.924+Vector3.UP*.623+tangent*.115
		_curl(root,center-out*.15+tangent*.48+Vector3.UP*.34,center+out*.54+Vector3.UP*.43,lip,.096,VEIN)
		_curl(root+tangent*.083,center-out*.1+tangent*.56+Vector3.UP*.29,center+out*.58+tangent*.16+Vector3.UP*.41,lip,.024,PEARL)
		# Six interrupted streams carry the light out from the miniature.
		var trail:=PackedVector3Array()
		for i in 16:
			var t:=i/15.
			var dir:=out*cos(1.63*t)+tangent*sin(1.63*t)
			var p:=dir*(.17+.689*t)
			p.z*=.787
			trail.append(top+p+Vector3.UP*.004)
		_thread(trail,.009,PEARL if j%2==0 else GOLD,.23,true)
		_spark(trail[5],.018)
		_spark(trail[9],.01,MILK)
	_seat(center,Vector3(1.,0.,-.08).normalized(),true)
	_seat(center,Vector3(-1.,0.,.04).normalized(),true)
	_seat(center,Vector3(0.,0.,-1.),false)
	# A pair of glazed drinking bowls and a well-thumbed stack, mirrored
	# between the tables. The lip in front remains open for visitors.
	_bowl(top+Vector3(.658*hand,0.,.228))
	_bowl(top+Vector3(.395*hand,0.,-.454))
	_journal(top+Vector3(-.562*hand,0.,-.208),.26*hand,LAPIS)
	_journal(top+Vector3(-.538*hand,.105,-.188),-.078*hand,GROVE)
	_journal(top+Vector3(-.293*hand,0.,.472),-.29*hand,INK)

func _seat(center: Vector3, back: Vector3, chair: bool) -> void:
	var hub:=center+back*1.335
	_turn(hub,[[.001,.014,INK],[.25,.014,LAPIS],[.271,.038,VEIN],[.25,.056,PEARL],
		[.14,.11,LAPIS],[.116,.23,INK],[.18,.34,VEIN],[.289,.363,LAPIS],
		[.306,.388,PEARL],[.299,.401,GOLD],[.3,.436,LAPIS],[.267,.466,VEIN],
		[.22,.47,LAPIS],[.001,.453,INK]],23,.22)
	if not chair:return
	var across:=back.cross(Vector3.UP)
	# The back rises from two bent ribs. Its three folded lobes remain
	# below the reading surface, leaving the central silhouette intact.
	var trim:=PackedVector3Array()
	for j in 5:
		var v:=j*.25
		for i in 19:
			var u:=(i-9)/9.
			var lip:=.268-.107*u*u+.035*cos(u*PI*2.7)
			var p:=hub+across*.275*u+back*(.29-.157*u*u+.033*v*v)+Vector3.UP*(.364+lip*v)
			_vertex(p,INK.lerp(VEIN,v*v),.34,0.)
			if j==4:trim.append(p)
		if j>0:_stitch(19,false)
	_thread(trim,.014,PEARL)
	for s: float in [-1.,1.]:
		_curl(hub+back*.106+Vector3.UP*.149,hub+back*.18+across*.24*s+Vector3.UP*.32,
			hub+back*.33+across*.15*s+Vector3.UP*.448,trim[3 if s<0. else 15],.027,VEIN)

func _bowl(p: Vector3) -> void:
	_turn(p,[[.01,0.,INK],[.064,0.,INK],[.067,.014,GOLD],[.084,.03,GROVE],
		[.098,.091,VEIN],[.094,.13,LAPIS],[.099,.14,GOLD],[.089,.144,PEARL],
		[.085,.129,INK],[.085,.113,INK],[.082,.113,GROVE],[.001,.113,INK]],18,.29)

func _journal(p: Vector3, heading: float, cover: Color) -> void:
	var frame:=Transform3D(Basis(Vector3.UP,heading),p)
	# Rounded leather boards, coppery foxing in the paper block and an
	# offset spine. Keep the edges distinctly visible from above.
	var shape:=[Vector2(-1.,-.88),Vector2(-.9,-1.),Vector2(.94,-1.),Vector2(1.,-.94),
		Vector2(1.,.96),Vector2(.92,1.),Vector2(-.9,1.),Vector2(-1.,.91)]
	var cuts:=[[0.,1.,INK],[.012,1.,cover],[.015,.925,GOLD],[.037,.927,VELLUM],
		[.045,.92,GOLD],[.055,.938,VELLUM],[.074,.943,GOLD],[.085,.93,VELLUM],
		[.088,1.,cover],[.101,1.,cover],[.105,.962,cover],[.105,.001,cover]]
	for j in cuts.size():
		var cut:Array=cuts[j]
		for v: Vector2 in shape:
			_vertex(frame*Vector3(.157*v.x*cut[1],cut[0],.211*v.y*cut[1]),cut[2],.11,0.)
		if j>0:_stitch(shape.size())
	var spine:=PackedVector3Array()
	for i in 9:spine.append(frame*Vector3(-.137,.052,.21-.42*i/8.))
	_thread(spine,.05,cover,0.,false,8)
	for s: float in [-1.,1.]:
		var binding:=PackedVector3Array()
		for i in 8:
			var a:=PI*i/7.
			binding.append(frame*Vector3(-.137-.054*sin(a),.052+.054*cos(a),.133*s))
		_thread(binding,.0065,GOLD)
		_curl(frame*Vector3(-.089,.108,.13*s),frame*Vector3(.02,.108,.207*s),
			frame*Vector3(.153,.108,.06*s),frame*Vector3(.024,.108,-.07*s),.005,GOLD)
	_spark(frame*Vector3(.025,.107,0.),.019,TIDE,.31)

# A suspended tide pool. The convex lower meniscus is round, while the
# crest leans over the flukes, like a wave just before it breaks.
func _drop_skin() -> void:
	var profile:=[[.001,-.234],[.35,-.223],[.68,-.168],[.898,-.077],[1.,.026],
		[.992,.066],[.91,.127],[.73,.19],[.48,.247],[.3,.302],[.177,.358],[.075,.445],[.001,.548]]
	for j in profile.size():
		var h:float=profile[j][1]
		var r:float=profile[j][0]
		var lean:=smoothstep(.133,.5,h)
		for i in 40:
			var a:=TAU*i/40.
			var ripple:=.029*sin(3.*a+.31)*r+.018*cos(7.*a)*r
			var p:=Vector3(.636*r*cos(a)-.29*lean,h+ripple,.427*r*sin(a)+.045*lean)
			_vertex(p,TIDE,0.,0.)
		if j>0:_stitch(40)

func _little_sea() -> void:
	# Round brow, narrow peduncle and raised tail. Give the throat a
	# brighter tone so the animal remains legible through the blue glass.
	var sections:=[[-.362,.093,.017,.025],[-.296,.06,.025,.023],[-.216,.019,.04,.031],
		[-.131,-.009,.063,.044],[-.045,-.012,.084,.063],[.06,-.002,.097,.083],
		[.161,.016,.099,.085],[.246,.027,.093,.078],[.318,.038,.074,.065],
		[.365,.037,.039,.034],[.381,.042,.001,.001]]
	for j in sections.size():
		var s:Array=sections[j]
		for i in 16:
			var a:=TAU*i/16.
			var p:=Vector3(s[0],s[1]+cos(a)*s[3],sin(a)*s[2])
			var dye:=MILK.lerp(VEIN,.5*smoothstep(-.4,.91,cos(a)))
			if i in [3,13]:dye=PEARL
			_vertex(p,dye,.16,.59)
		if j>0:_stitch(16)
	for side: float in [-1.,1.]:
		_flipper(Vector3(.105,.004,.064*side),Vector3(-.03,-.103,.254*side),.093,side)
		_flipper(Vector3(-.351,.088,0.),Vector3(-.435,.135,.145*side),.092,side)
		_spark(Vector3(.244,.03,.095*side),.012,INK,0.)
		_curl(Vector3(.36,.021,.023*side),Vector3(.308,.001,.091*side),
			Vector3(.143,-.04,.1*side),Vector3(.077,-.064,.053*side),.005,VEIN)
	# Foam strikes and beads continue beyond the glass, in lieu of a
	# light or particle emitter for every point.
	for j in 4:
		var path:=PackedVector3Array()
		for i in 23:
			var a:=PI*j*.5+i*.059+.17
			var rr:=1.+.021*sin(a*7.)
			path.append(Vector3(.635*cos(a)*rr,.061+.051*sin(a*3.+.24),.426*sin(a)*rr))
		_thread(path,.011 if j%2==0 else .006,TIDE,1.53,true)
		_spark(path[14],.016,MILK)
		_spark(path[2]+Vector3.UP*.067,.012)
	_curl(Vector3(-.5,.15,0.),Vector3(-.481,.354,.086),Vector3(-.11,.368,.053),Vector3(-.29,.544,.045),.009,MILK,1.2)
	for i in 12:
		var a:=i*2.39
		var t:=i/11.
		_spark(Vector3(.215+.13*cos(a),.105+.248*t,.134*sin(a)),.008+.012*fmod(i*.71,1.),TIDE)
	_spark(Vector3(-.298,.589,.04),.024,MILK)

func _flipper(start: Vector3, end: Vector3, width: float, side: float) -> void:
	for i in 9:
		var t:=i/8.
		var p:=start.lerp(end,t)+Vector3(-.038,-.014,.016*side)*sin(t*PI)
		for k in 6:
			var a:=TAU*k/6.
			var wing:=Vector3(width*cos(a)*.5,.014*sin(a),0.)*(.04+sin(PI*t))
			_vertex(p+wing,PEARL.lerp(MILK,t),.14,.65)
		if i>0:_stitch(6)

# The folded leaves and their inscriptions use the same height field,
# so the ink travels with the sheet as it bends toward the other page.
func _page_point(side: float, u: float, v: float, loose: bool, rise:=0.) -> Vector3:
	var curve:=.148*u+.048*sin(PI*u)+.014*u*v+.012*u*v*v
	if loose:curve=.014*u*v*v
	return Vector3(side*(.008+.457*u),curve+rise,v*(.321-.014*u*u))

func _open_atlas() -> void:
	for side: float in [-1.,1.]:
		# A sewn book block with a lapis cover, pale deckled edges and
		# tarnished champagne corners.
		var rim:=[[.007,-.066,INK],[1.046,-.066,LAPIS],[1.046,-.044,GOLD],
			[1.012,-.039,LAPIS],[.992,-.032,GOLD],[1.,-.021,VELLUM],
			[.995,-.013,GOLD],[1.,-.005,VELLUM],[1.,0.,GOLD]]
		for j in rim.size():
			var layer:Array=rim[j]
			for i in 13:
				var p:=_page_point(side,layer[0],(i-6)/6.,false,layer[1])
				_vertex(p,layer[2],.22,0.)
			if j>0:_stitch(13,false)
		for end: float in [-1.,1.]:
			for j in 5:
				for i in 15:
					var u:=i/14.
					var p:=_page_point(side,u,end,false,-.065+j*.016)
					_vertex(p,[LAPIS,LAPIS,GOLD,VELLUM,GOLD][j],.22,0.)
				if j>0:_stitch(15,false)
		_leaf_sheet(side,false)
	# The soft cloth bookmark hangs from the center seam.
	_curl(Vector3(0.,-.012,.15),Vector3(.02,.012,.51),Vector3(-.187,-.157,.338),
		Vector3(-.151,-.188,.388),.023,GROVE)
	_thread(PackedVector3Array([Vector3(0.,-.041,-.329),Vector3(0.,-.043,.327)]),.031,LAPIS)
	_leaf=1.
	_leaf_sheet(1.,true)
	_leaf=0.
	for i in 16:
		var a:=i*2.4
		var t:=i/15.
		_spark(Vector3(.364*cos(a)*(1.-.56*t),.279+.359*t,.246*sin(a)),.008+.007*cos(a)*cos(a),TIDE)

func _leaf_sheet(side: float, loose: bool) -> void:
	for j in 13:
		var v:=(j-6)/6.
		for i in 15:
			var u:=i/14.
			var p:=_page_point(side,u,v,loose)
			var dye:=GOLD.lerp(VELLUM,smoothstep(0.,.26,u))
			if i==14 or j==0 or j==12:dye=GOLD
			_vertex(p,dye,.05,.22 if loose else .094)
		if j>0:_stitch(15,false)
	for n in 9:
		var v:=.048+n*.091
		var script_line:=PackedVector3Array()
		for i in 8:
			var t:=i/7.
			var u:=.128+(.476+.214*absf(sin(n*1.94)))*t
			script_line.append(_page_point(side,u,v+.011*sin(i*2.+n),loose,.003))
		_thread(script_line,.004,GROVE if n%3==0 else LAPIS,0.,false,3)
	for j in 3:
		var course:=PackedVector3Array()
		for i in 27:
			var a:=i*TAU/26.
			var u:=.51+(.29-.061*j)*cos(a+j*.21)
			var v:=-.453+(.352-.084*j)*sin(a)
			course.append(_page_point(side,u,v,loose,.005))
		_thread(course,.006 if j==0 else .004,VEIN if j!=1 else TIDE,.83 if j==1 else 0.)
	_spark(_page_point(side,.51,-.453,loose,.008),.031,TIDE,1.18)

# Two study places left open to a west wind. A broken diagram on each
# deckled sheet leads from the heavy codex to the freely turning folios.
const BOOK_LEATHER:=Color("#213b44")
const BRASS:=Color("#9b8861")
const PAPER:=Color("#c1ab82")
const WASH:=Color("#4c625e")

func _paper(frame:Transform3D,side:float,u:float,v:float,number:int,lift:float) -> Vector3:
	var h:=.052*sin(u*PI)+.019*u+.026*u*v+.019*v*v
	h+=.012*sin(v*4.51+number)*u+.028*u*u*v*v
	var x:=side*(.004+.36*u+.006*sin(v*11.+number)*u)
	var z:=.266*v*(1.-.025*u*u)+.003*cos(9.*u)
	return frame*Vector3(x,h+lift,z)

func _sheet(frame:Transform3D,side:float,number:int,bound:bool) -> void:
	var thickness:=.068 if bound else .005
	if bound:
		for j in 6:
			var u:float=[.01,1.052,1.052,1.013,1.,1.][j]
			var rise:float=[-.071,-.071,-.051,-.046,-.024,-.008][j]
			var dye:Color=[BOOK_LEATHER,BOOK_LEATHER,BRASS,BOOK_LEATHER,BRASS,PAPER][j]
			for i in 9:
				_vertex(_paper(frame,side,u,i*.25-1.,number,rise),dye,.13,.0)
			if j:_stitch(9,false)
	for end:float in [-1.,1.]:
		for j in 3:
			for i in 9:
				var p:=_paper(frame,side,i*.125,end,number,(-1.+j*.5)*thickness)
				_vertex(p,[BOOK_LEATHER,BRASS,PAPER][j] if bound else PAPER,.07,.0)
			if j:_stitch(9,false)
	for j in 9:
		var v:=j*.25-1.
		for i in 10:
			var u:=i/9.
			var p:=_paper(frame,side,u,v,number,.0)
			var dye:=PAPER.lerp(VELLUM,.19+.23*sin(i*1.17+j*.69))
			dye=BRASS.lerp(dye,smoothstep(.04,.44,1.-absf(v))*.41+.43)
			if i==0 or (i==9 and j%2==1):dye=dye.darkened(.24)
			_vertex(p,dye,.047,.0)
		if j:_stitch(10,false)
	# Faded paired lunar orbits. The last line has been left unfinished.
	for ring in 2:
		var orbit:=PackedVector3Array()
		for i in 16:
			var theta:=i*TAU/15.+number*.47
			var u:=.52+(.24-.089*ring)*cos(theta)
			var v:=-.42+(.333-.102*ring)*sin(theta)
			orbit.append(_paper(frame,side,u,v,number,.006))
		_thread(orbit,.006 if ring==0 else .004,WASH if ring==0 else BRASS,.0,false,3)
	for j in 6:
		var stroke:=PackedVector3Array()
		for i in 5:
			var u:=.147+i*(.147-.032*sin(j*6.37+number))
			var v:=.13+.116*j+.015*sin(j+1.93*i)
			stroke.append(_paper(frame,side,u,v,number,.005))
		_thread(stroke,.005,WASH if j%2 else INK,.0,false,3)

func _codex(p:Vector3,angle:float) -> void:
	var frame:=Transform3D(Basis(Vector3.UP,angle),p+Vector3.UP*.096)
	for s:float in [-1.,1.]:_sheet(frame,s,1 if s<0. else 4,true)
	_thread(PackedVector3Array([frame*Vector3(.0,-.037,-.266),frame*Vector3(.0,-.037,.261)]),.035,BOOK_LEATHER,.0,false,7)
	_curl(frame*Vector3(.0,.011,.183),frame*Vector3(.0,.007,.32),
		frame*Vector3(-.119,-.051,.367),frame*Vector3(-.046,-.067,.47),.019,GROVE)
	var pen:=frame*Vector3(.43,-.048,-.119)
	_thread(PackedVector3Array([pen,pen+Vector3(.123,-.019,.39)]),.014,BOOK_LEATHER,.0,false,6)
	_spark(pen,.024,BRASS,.0)

func _windward() -> void:
	var books:=[WEST+Vector3(-1.41,.016,1.52),EAST+Vector3(1.38,.016,2.13),Vector3(-3.33,.016,-14.54)]
	_codex(books[0],-.39)
	_codex(books[1],.54)
	_codex(books[2],.24)
	for i in books.size():
		var p:Vector3=books[i]+Vector3(-.61,.0,-.31)
		for j in i+2:
			_journal(p+Vector3(.024*cos(j*2.35),.105*j,.046*sin(1.34*j)),.37*cos(i*.78+j*1.13),[GROVE,INK,LAPIS,BOOK_LEATHER][j])
	for i in 10:
		var p:Vector3=[Vector3(-11.44,.045,-6.83),Vector3(-12.72,.045,-7.16),Vector3(-10.74,.046,-6.42),
			Vector3(12.44,.047,-6.32),Vector3(11.23,.046,-6.11),Vector3(10.23,.044,-6.02),
			Vector3(-4.01,.048,-14.),Vector3(-2.98,.046,-13.99),
			Vector3(-12.94,.043,-7.94),Vector3(12.36,.044,-10.09)][i]
		var frame:=Transform3D(Basis(Vector3.UP,i*1.42-.41),p)
		_sheet(frame,1.,i,false)
	# A ribbon of escaped pages curls upward behind the west reader.
	_leaf=2.
	for j in 7:
		var t:=j/6.
		var target:=WEST+Vector3(-1.23-.87*sin(t*4.26),.34+t*3.23,-1.76-t*1.33)
		var orientation:=Basis(Vector3.UP,sin(2.71*j)*1.6)*Basis(Vector3.RIGHT,.54+.31*sin(j*1.2))
		var frame:=Transform3D(orientation,target)
		_sheet(frame,1.,j,false)
	_leaf=.0
