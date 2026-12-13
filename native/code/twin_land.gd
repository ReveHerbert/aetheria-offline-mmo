extends Node3D

## Soundings of the Glasswater delta. One datum for the causeways, all
## five crossings and the cliffs. Only the twelve forest beds block travel.
const Stone=preload("res://code/sea_stone.gd")
const SLATE=preload("res://art/slate.webp")
const ETCH=preload("res://art/etching.webp")
const CUT=preload("res://art/paving_normal.png")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const STONE:=Color("657276")
const DARK:=Color("313f4a")
const BRASS:=Color("be995f")
const LAMP:=[Color("59efe2"),Color("ffc670")]
const Paths=preload("twin_paths.gd")
const BEDS:=Paths.BEDS
static var _cache:={}
var _rng:=RandomNumberGenerator.new()
var _floor_mat:ShaderMaterial
var _front:=0
var _siege:=false

func build()->void:
	if _floor_mat:return
	if _cache.is_empty():
		_rng.seed=936120
		_cache["TidalAtlas"]=_deck()
		var water:=PlaneMesh.new()
		water.size=Vector2(1800,1800)
		water.material=_material(WAVES)
		_cache["Estuary"]=water
		_cache["Bridges"]=_bridges()
		_cache["Breakwater"]=_coast()
		_woods()
	for label in _cache:
		var item:GeometryInstance3D
		var asset:Variant=_cache[label]
		if asset is MultiMesh:
			var batch:=MultiMeshInstance3D.new()
			batch.multimesh=asset
			item=batch
		else:
			var part:=MeshInstance3D.new()
			part.mesh=asset
			item=part
		item.name=label
		if label=="TidalAtlas":
			_floor_mat=asset.surface_get_material(0).duplicate()
			item.material_override=_floor_mat
		if label=="Estuary":item.position.y=-.57
		if label in ["TidalAtlas","Estuary","Breakwater"] or str(label).begins_with("Wildflowers"):
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
	siege(_siege)

func siege(enabled:bool)->void:
	_siege=enabled
	if _floor_mat:_floor_mat.set_shader_parameter("signal_z",float(_front)*68. if enabled else 1000.)

func signal_lane(lane:int)->void:
	if _front==lane:return
	_front=lane
	siege(_siege)

func _material(code:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code=code
	mat.shader=shader
	mat.set_shader_parameter("slate",SLATE)
	mat.set_shader_parameter("etch",ETCH)
	return mat

func _deck()->ArrayMesh:
	var pieces:=[Rect2(-112,-96,107,192),Rect2(5,-96,107,192)]
	for bridge:Vector2 in Paths.BRIDGES:
		pieces.append(Rect2(-5,bridge.x-bridge.y,10,2.*bridge.y))
	var top:=SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect:Rect2 in pieces:
		for v:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var p:=rect.position+rect.size*v
			top.set_normal(U)
			top.set_tangent(Plane(1,0,0,1))
			top.set_uv(p)
			top.add_vertex(Vector3(p.x,0,p.y))
	var mat:=_material(TURF)
	mat.set_shader_parameter("cut",CUT)
	top.set_material(mat)
	return top.commit()

# World-scale paving, inlaid brass compass roses at all fourteen fittings,
# and feathered paths independent of the follow camera's field of view.
const TURF:="""
shader_type spatial;
uniform sampler2D slate : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D etch : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cut : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float signal_z=1000.;
float seg(vec2 p,vec2 a,vec2 b){
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));
}
float line(float d,float w){
	float aa=max(.012,fwidth(d)*.62);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float box_dist(vec2 a,vec2 mid,vec2 halfsize){
	vec2 q=abs(a-mid)-halfsize;
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);
}
void fragment(){
	vec2 p=UV, a=abs(p);
	vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
	float grain=texture(slate,p*.42).g;
	float wash=texture(slate,q*.026).g;
	float salt=texture(etch,q*.17).r;
	float blade=texture(etch,p*.66).g;
	vec2 chip=texture(cut,q*.23).rg-.5;
	float wind=clamp(.5+(wash-.51)*1.71+(grain-.48)*.78+.73*(salt-.38),0.,1.);
	float east=smoothstep(-10.,10.,p.x+wind*3.-1.5);
	vec3 enamel=mix(vec3(.05,.49,.39),vec3(.71,.34,.06),east);
	// Salt and weather break through the bronze, mostly at exposed edges.
	float tarnish=smoothstep(.22,.62,.44*wash+.33*grain+.23*salt);
	vec3 bronze=mix(vec3(.019,.069,.061),vec3(.32,.168,.042),tarnish)*(.29+.94*grain);
	float way=min(a.y,seg(a,vec2(0.,68.),vec2(61.,68.)));
	way=min(way,seg(a,vec2(61.,68.),vec2(79.,52.)));
	way=min(way,seg(a,vec2(79.,52.),vec2(87.,28.)));
	way=min(way,seg(a,vec2(87.,28.),vec2(94.,8.)));
	way=min(way,seg(a,vec2(94.,8.),vec2(104.,0.)));
	float creek=abs(a.y-34.);
	float trail=min(seg(a,vec2(0.,34.),vec2(85.,34.)),seg(a,vec2(36.,0.),vec2(36.,68.)));
	trail=min(trail,seg(a,vec2(11.,0.),vec2(11.,68.)));
	trail=min(trail,seg(a,vec2(75.,0.),vec2(74.,34.)));
	trail=min(trail,seg(a,vec2(76.,53.),vec2(36.,34.)));
	trail=min(trail,seg(a,vec2(36.,68.),vec2(60.,82.)));
	trail=min(trail,seg(a,vec2(60.,82.),vec2(102.,48.)));
	trail=min(trail,seg(a,vec2(102.,48.),vec2(104.,0.)));
	float brg=min(min(a.y,abs(a.y-68.))-6.,creek-4.5);
	float quays=min(112.-a.x,96.-a.y);
	float span=max(a.x-6.,brg);
	float arch=1.-smoothstep(-.15,.12,span);
	float gravel=1.-smoothstep(.75,2.85,trail+2.07*(wind-.5));
	float grove=min(box_dist(a,vec2(23.,21.),vec2(8.,6.)),box_dist(a,vec2(49.,47.),vec2(10.,6.)));
	grove=min(grove,box_dist(a,vec2(65.,19.),vec2(7.,5.)));
	float shade=smoothstep(-1.,3.,grove+wind-.45);
	float edge=min(quays,max(a.x-5.,-brg));
	float path=min(way,min(length(a-vec2(104.,0.))-3.2,span+2.2));
	float pavement=1.-smoothstep(2.85,4.7,path+1.65*(wind-.51));
	// The two banks read as sea holly and copper sedge in moonlight.
	vec3 grass=mix(mix(vec3(.004,.012,.017),vec3(.019,.060,.036),wind),
		mix(vec3(.009,.013,.019),vec3(.089,.043,.017),wind),east);
	vec3 loam=mix(vec3(.038,.037,.029),vec3(.058,.034,.023),east);
	grass=mix(grass,loam,gravel*.79);
	grass*=.25+.64*grain+.74*blade;
	grass+=mix(vec3(.022,.038,.007),vec3(.068,.036,.009),east)*smoothstep(.65,.94,blade+.12*grain);
	// Offset courses, chipped corners and a pale edge on the raised stone.
	// Rotate courses under a fixed brass threshold. Interpolating the
	// two UV fields used to squeeze hundreds of joints into a few pixels.
	vec2 c=mix(p*vec2(.68,1.16),p.yx*vec2(.79,1.36),step(span,0.));
	c+=.16*chip+.065*(grain-.5)+.043*(blade-.5);
	float course=fract(floor(c.y)*.61803);
	c.x=c.x*(.83+.34*course)+course*2.7;
	vec2 cell=abs(fract(c)-.5);
	float seam=max(cell.x,cell.y)+.23*max(0.,cell.x+cell.y-.78);
	float edge_aa=max(.013,.42*fwidth(seam));
	float joint=1.-smoothstep(.462-edge_aa,.462+edge_aa,seam);
	float fleck=fract(sin(dot(mod(floor(c),vec2(61.)),vec2(12.73,37.11)))*127.95);
	vec3 stone=mix(vec3(.012,.029,.035),vec3(.034,.031,.028),east);
	stone*=.27+.54*fleck+.71*grain+.52*blade;
	stone*=.26+.74*joint+.42*line(seam-.405,.033);
	// Tide marks collect a seam of verdigris in low, worn paving.
	float wet=smoothstep(.26,.64,salt*.41+wash*.38+grain*.21);
	stone=mix(stone,vec3(.009,.046,.039),.56*wet*(1.-joint));
	vec3 soil=mix(grass,stone,pavement);
	float border=max(line(way-2.95,.046),line(way-3.18,.025))*(.21+.53*wash);
	float rim=line(edge-.24,.075);
	float threshold=line(span,.083);
	// A shell of seven ribs, flanked by the rising and falling tide.
	// Its inlay fades in the chart view and never pulses like a spell.
	float close=1.-smoothstep(.07,.22,fwidth(p.x)+fwidth(p.y));
	float crest=max(line(brg+.43,.057),line(brg+1.06,.029));
	vec2 shell=vec2(fract(p.x*.5)*2.-1.,(brg+.75)*2.1);
	float archway=length(vec2(shell.x*.74,shell.y-.19));
	float ribs=line(sin(7.*atan(shell.x,.55-shell.y)),.17)*(1.-smoothstep(.54,.65,archway));
	float lace=max(line(archway-.64,.057),ribs)*smoothstep(.17,.33,archway);
	float knot=arch*max(crest,lace*.76*close);
	float inset=max(max(border*(1.-arch),knot),threshold);
	soil=mix(soil,bronze,max(inset,rim));
	soil*=mix(.45,1.,smoothstep(.08,1.8,edge))*mix(.39,1.,shade);
	// Tide stations on the two causeways and a gilt compass under each keep.
	vec2 v=a-vec2(36.,a.y>34.?68.:0.);
	vec2 w=a-vec2(76.,a.y>27.?54.66667:0.);
	if(dot(w,w)<dot(v,v))v=w;
	vec2 beacon=a-vec2(104.,0.);
	float keep=step(dot(beacon,beacon),dot(v,v));
	v=mix(v,beacon,keep);
	float r=length(v);
	float radius=3.45+1.65*keep;
	float phi=atan(v.y,v.x+.00001);
	float ring=max(line(r-radius,.098),line(r-radius+.4,.044));
	float compass=line(r-radius*.72-.29*cos(8.*phi),.047);
	float rays=line(sin(16.*phi),.085)*line(r-radius+.24,.21);
	float medallion=1.-smoothstep(radius+.12,radius+.67,r);
	soil=mix(soil,stone*.62,medallion);
	float metal=max(max(compass,rays),ring);
	soil=mix(soil,bronze,metal);
	soil*=smoothstep(.56,2.4,r)*.79+.21;
	float marked=line(abs(p.y-signal_z)-2.69,.06)*(1.-smoothstep(59.,62.,a.x));
	float band=max(line(brg+.22,.026)*arch,marked);
	ALBEDO=soil;
	NORMAL_MAP=normalize(vec3(chip.x,-chip.y,.68))*.5+.5;
	EMISSION=soil*.038+enamel*(.55*compass+.58*band);
	ROUGHNESS=.94-.14*grain-pavement*(.17+.28*wet);
	METALLIC=.53*max(metal,inset);
	SPECULAR=.21;
}
"""

const WAVES:="""
shader_type spatial;
uniform sampler2D slate : repeat_enable,filter_linear_mipmap;
uniform sampler2D etch : repeat_enable,filter_linear_mipmap;
varying vec2 world;
void vertex(){world=VERTEX.xz;}
void fragment(){
	vec2 p=world;
	vec2 a=abs(p);
	float river=(1.-smoothstep(94.,113.,a.y))*(1.-smoothstep(5.,12.,a.x));
	float swirl=texture(slate,p*.066+vec2(.013,-.024)*TIME).r;
	vec2 drift=p+vec2(.73,.38)*(swirl-.5)-vec2(.04,.24+.53*river)*TIME;
	float crest=texture(slate,drift*vec2(.42,.21)).r;
	float foam=texture(etch,drift*.48+vec2(.0,.13)*TIME).r;
	// Nearest point of the two banks, including both river mouths.
	float edge=length(a-clamp(a,vec2(5.,0.),vec2(112.,96.)));
	float shoal=1.-smoothstep(.3,7.,edge+swirl);
	float froth=(1.-smoothstep(.05,1.36,edge+swirl-.5))*smoothstep(.39,.8,.42*foam+.49*crest+.24*swirl);
	float wake=abs(fract((edge+.51*swirl)*.43+TIME*.16)-.5);
	froth+=.38*shoal*smoothstep(.42,.49,wake)*crest;
	vec3 tide=mix(vec3(.006,.026,.057),vec3(.028,.216,.224),shoal*(.37+.66*crest));
	tide+=vec3(.02,.088,.104)*river*swirl+vec3(.29,.49,.4)*froth;
	ALBEDO=tide;
	EMISSION=tide*.16;
	NORMAL_MAP=normalize(vec3(.52*(crest-.5),.44*(swirl-.5),1.))*.5+.5;
	ROUGHNESS=.22+.19*foam;
	METALLIC=.28;
}
"""

func _rad(t:float)->Vector3:
	return Vector3(cos(t),0,sin(t))

func _rf(a:float,b:float)->float:
	return _rng.randf_range(a,b)

func _fitting(s:Stone,p:Vector3,lamp:Color,h:float)->void:
	s.block(p+U*.17,Vector3(.61,.34,.61),DARK)
	s.block(p+U*.35,Vector3(.52,.11,.52),STONE)
	s.m.tube([p+U*.38,p+U*h],[.214,.135],STONE,0,8)
	s.m.tube([p+U*(h-.15),p+U*h],[.17,.29],BRASS,2,8)
	s.m.gem(p+U*h,p+U*(h+.52),.145,lamp,3)
	for n in 4:
		var tip:=_rad(n*PI*.5)
		s.m.tube([p+U*h+tip*.23,p+U*(h+.43)+tip*.15],[.046,.012],BRASS,2,4)

func _bridges()->ArrayMesh:
	var s:=Stone.new()
	for bridge:Vector2 in Paths.BRIDGES:
		var z:=bridge.x
		var half_width:=bridge.y
		for side:float in [-1.,1.]:
			var q:=Z*(z+side*(half_width+.07))
			# Leaving the short return open lets a diagonal approach flow onto the span.
			s.block(q-U*.205,Vector3(10.,.39,.33),DARK)
			s.block(q+U*.087,Vector3(10.,.17,.24),STONE)
			s.block(q+U*.18,Vector3(10.,.034,.137),BRASS,2)
			s.arch(q-X*4.74-U*1.28,q+X*4.74-U*1.28,.96,.2,STONE)
			for j in 17:
				var post:=q+X*(j-8)*.574
				var high:=.49+.12*cos(j*PI*.25)
				s.bar(post+U*.17,post+U*high,.108,.122,STONE)
				s.block(post+U*high,Vector3(.16,.064,.16),BRASS,2)
				if j<16:
					s.bar(post+U*high,post+X*.574+U*(.49+.12*cos((j+1)*PI*.25)),.081,.083,BRASS,2)
			for side_x:float in [-1.,1.]:
				var fire:Color=LAMP[int(side_x>0)]
				var p:=q+X*side_x*4.48+Z*side*.29
				s.block(p-U*.51,Vector3(1.,1.12,.8),STONE)
				_fitting(s,p,fire,1.26 if z==0. else .92)
				for k in 6:
					var inlay:=q+X*side_x*(.42+.69*k)
					s.m.gem(inlay+U*.05,inlay+U*.16,.053,fire)
			s.m.ring(q+U*.53,Z,.356,.048,BRASS)
			s.m.gem(q+U*.31,q+U*.77,.106,Color("98ddec"))
	for side:float in [-1.,1.]:
		var offset:=X*side*5.15
		for gap:Vector2 in Paths.BANKS:
			var center:=offset+Z*(gap.x+gap.y)*.5
			var depth:=gap.y-gap.x
			s.block(center-U*.64,Vector3(.33,1.27,depth),DARK)
			s.block(center-U*.084,Vector3(.52,.154,depth),STONE)
			for j in 13:
				var p:=offset+Z*(gap.x+(j+.5)*depth/13.)
				s.block(p-U*.015,Vector3(.38,.095,depth/13.-.049),STONE.lightened(_rf(.01,.12)))
				if j%4==0:
					s.m.tube([p-U*1.14-X*side*.41,p-X*side*.31],[.46,.24],DARK,0,8)
					s.m.tube([p-X*side*.31,p-X*side*.31+U*.12],[.255,.27],BRASS,2,8)
	return s.finish()

# Tide clocks in the groves follow the coast's old navigation marks.
func _orrery(s:Stone,p:Vector3,hue:Color,kind:int)->void:
	s.m.tube([p-U*.21,p+U*.36],[1.68,1.42],DARK,0,12)
	s.m.tube([p+U*.36,p+U*.48],[1.52,1.48],BRASS,2,12)
	s.m.tube([p+U*.48,p+U*.59],[1.34,1.13],STONE,0,12)
	var pole:=p+U*2.15
	var angle:=kind*PI*.39
	var normal:=_rad(angle)
	var axis:=normal.cross(U)
	for i in 12:
		var r:=_rad(i*TAU/12.)
		s.bar(p+U*.59+r*.74,p+U*.59+r*1.28,.074,.071,BRASS,2)
		if i%3==0:
			s.m.tube([p+U*.49+r*1.35,p+U*1.03+r*1.63],[.21,.069],STONE,0,6)
			s.m.gem(p+U*.98+r*1.63,p+U*1.34+r*1.72,.083,hue)
	s.m.ring(pole,normal,1.55,.091,BRASS)
	s.m.ring(pole,(axis+U*.42).normalized(),1.42,.046,BRASS)
	s.m.ring(pole,(normal*.42+U).normalized(),1.06,.051,BRASS)
	s.m.gem(pole-U*.9,pole+U*.79,.42,hue)
	for j in 8:
		var ring:=axis*cos(j*PI*.25)+U*sin(j*PI*.25)
		s.m.tube([pole+ring*1.48,pole+ring*1.72],[.105,.041],STONE,0,7)
		s.m.gem(pole+ring*1.72,pole+ring*1.94,.075,hue)

func _coast()->ArrayMesh:
	var s:=Stone.new()
	for i in 2:
		var sign_x:=1. if i else -1.
		var fire:Color=LAMP[i]
		# A broken curtain wall continues offshore. The observation gallery
		# frames the beacon from behind so no arch can hide a player.
		s.block(X*sign_x*112.23-U*.64,Vector3(.51,1.27,192),DARK)
		for j in 64:
			var p:=X*sign_x*112.12+Z*(-94.5+3.*j)
			s.block(p+U*.048,Vector3(.43,.285,2.966),STONE)
			if j%3==0:_fitting(s,p+X*sign_x*.25,fire,.78)
		for side:float in [-1.,1.]:
			var bank:=Z*96.18*side+X*sign_x*58.5
			s.block(bank-U*.62,Vector3(107,1.23,.54),DARK)
			s.block(bank,Vector3(107,.21,.4),STONE)
			for j in 11:
				var p:=Z*96.4*side+X*sign_x*(6.1+10.38*j)
				_fitting(s,p,fire,.76)
			for j in 4:
				var p:=X*sign_x*115.8+Z*side*(3.52+4.4*j)-U*1.44
				var height:=6.35-j*.93
				s.column(p,height,.51,STONE,DARK)
				s.m.tube([p+U*height,p+U*(height+1.93)],[.82,.042],Color("315353"),2,8)
				s.m.gem(p+U*(height+1.88),p+U*(height+2.55),.118,fire)
				var prev:=p-Z*side*4.4 if j else p-Z*side*7.04
				if j or side>0.:
					s.arch(prev+U*(height-.97),p+U*(height-.97),1.25,.36,STONE)
			for j in 3:
				var g:Vector4=BEDS[j]
				var center:=X*sign_x*g.x+Z*side*g.y
				_orrery(s,center,fire,j)
				for end:float in [-1.,1.]:
					var pier:=center+X*(g.z-.81)*end+Z*(g.w-.72)*side
					_fitting(s,pier,fire,.89)
		for j in 6:
			var back:=Z*sign_x*(4.4*j-11.)+X*sign_x*133.-U*1.68
			s.column(back,7.3,.52,DARK,STONE)
			if j:s.arch(back-Z*sign_x*4.4+U*6.4,back+U*6.4,1.52,.36,STONE)
			s.block(back+U*8.46,Vector3(2.42,.64,4.38),STONE)
	return s.finish()

# One instanced draw per species and visible region. Crown and seed textures use
# the instance's world location to break up any repetition in the groves.
const WIND:="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : repeat_enable,filter_linear_mipmap;
uniform sampler2D etch : repeat_enable,filter_linear_mipmap;
varying vec3 loc;
varying float bend;
void vertex(){
	loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bend=step(.5,UV2.x);
	VERTEX.x+=bend*min(.087,max(.0,VERTEX.y)*.038)*sin(1.71*TIME+dot(loc,vec3(.44,.67,.91)));
}
void fragment(){
	vec2 p=loc.xz+loc.y*vec2(.515,-.879);
	float b=texture(slate,p*.62).r;
	float e=texture(etch,p*1.14).g;
	float west=1.-smoothstep(-2.,2.,loc.x);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 c=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
	vec3 warm=c*vec3(1.51,.64,.36)+vec3(.37*c.g,.021,.012);
	c=mix(c,warm,(1.-west)*bend);
	float bark=.56+.57*b+.31*e;
	float sun=.45+.52*smoothstep(-.19,1.31,loc.y)+.16*max(.0,n.y);
	float wet=smoothstep(-.5,-.05,loc.y+.053*b);
	ALBEDO=c*bark*sun*(.57+.43*wet);
	NORMAL=n;
	ROUGHNESS=.55+.35*wet;
	BACKLIGHT=c*bend*.31;
	SPECULAR=.13;
	EMISSION=c*bend*(.074+.15*pow(1.-clamp(dot(n,VIEW),0.,1.),2.)+.07*smoothstep(.57,.74,e));
}
"""

func _batch(label:String,s:Stone,instances:Array[Transform3D],mat:ShaderMaterial)->void:
	var mesh:=s.finish()
	mesh.surface_set_material(0,mat)
	# Culling the whole estuary as one object would process the far coast's
	# trees and the other lighthouse even while following a single wizard.
	var regions:={}
	var bbox:=mesh.get_aabb().grow(.096)
	for tr in instances:
		var grid:=Vector2i(floori(tr.origin.x/68.),floori(tr.origin.z/68.))
		if not regions.has(grid):regions[grid]=[]
		regions[grid].append(tr)
	for grid:Vector2i in regions:
		var row:Array=regions[grid]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=row.size()
		var bounds:AABB=row[0]*bbox
		for i in row.size():
			batch.set_instance_transform(i,row[i])
			bounds=bounds.merge(row[i]*bbox)
		batch.custom_aabb=bounds
		_cache[label+str(grid.x+2)+str(grid.y+2)]=batch

func _place(p:Vector3,w:float,h:float)->Transform3D:
	var frame:=Basis(U,_rf(0.,TAU)).scaled_local(Vector3(w,h,w))
	return Transform3D(frame,p)

# Lobed crowns taper into individual fans at the end of each branch.
func _sprig(s:Stone,p:Vector3,r:float,hue:Color,count:int)->void:
	for i in count:
		var ray:=_rad(i*2.3999+_rf(-.31,.31))
		var length:=r*_rf(.55,1.12)
		var cross:=ray.cross(U)*length*.16
		var mid:=p+length*(.45*ray+.49*U)
		var tip:=p+length*(ray+U*_rf(.13,.74))
		var v:=s.m.point(p,U,Vector2.ZERO,hue.darkened(.41),1)
		s.m.point(mid-cross,U,Vector2.RIGHT,hue,1)
		s.m.point(tip,U,Vector2.ONE,hue.lightened(.11),1)
		s.m.point(mid+cross,U,Vector2.DOWN,hue,1)
		s.m.tri(v,v+1,v+2)
		s.m.tri(v,v+2,v+3)

func _tree(needle:bool)->Stone:
	var s:=Stone.new()
	var bark:=Color("594739")
	var leaf:=Color("3c7259") if needle else Color("779a43")
	s.m.tube([-U*.18,U*1.4+X*.193,U*2.71-X*.076,U*3.93],[.35,.206,.139,.034],bark,0,6)
	for j in 5:
		var d:=_rad(j*2.399)
		s.m.tube([U*.76+X*.13,d*.79-U*.035],[.135,.073],bark,0,4)
	for i in 9:
		var t:=float(i)/9.
		var d:=_rad(i*2.4)
		var limb:=U*(1.21+2.42*t)+X*(.133-.21*t)
		var length:=1.18-.82*t if needle else 1.08-.43*t
		var p:=limb+d*length+U*(.05 if needle else .41)
		var tint:=leaf.lerp(Color("bbbd58"),.39*t).darkened(.23*(1.-t)+_rf(.0,.12))
		s.m.tube([limb,p],[.078,.027],bark,0,4)
		var rise:=.67 if needle else .52
		var width:=.64 if needle else .79
		s.m.ball(p-.144*d,Vector3(width,rise,width)*_rf(.76,1.14),tint,1,d.cross(U)*.33,6)
		_sprig(s,p+U*rise*.72,.47,tint,5)
	s.m.ball(U*3.73,Vector3(.58,.87,.58),leaf.lightened(.083),1,Vector3.ZERO,7)
	_sprig(s,U*4.29,.43,leaf.lightened(.12),8)
	return s

func _reef()->Stone:
	var s:=Stone.new()
	for i in 3:
		var d:=_rad(i*2.4)
		var p:=d*_rf(.24,.44)
		var h:=_rf(.54,1.04)
		var tone:=Color("586059").lerp(Color("374447"),_rf(.0,.8))
		s.m.gem(p-U*.37,p+U*h+d*.15,.54,tone,0)
		_sprig(s,p+U*h*.86,.37,Color("748a44"),4)
	return s

func _meadow()->Stone:
	var s:=Stone.new()
	for j in 6:
		var p:=_rad(j*2.4)*_rf(.07,1.18)
		var grass:=Color("87a63f").lerp(Color("467347"),_rf(.0,.98))
		_sprig(s,p,.34,grass,5)
		if j%2==1:
			_sprig(s,p+U*.157,.106,Color("f4d395") if j==3 else Color("ae9ee1"),5)
	return s

func _woods()->void:
	var pines:Array[Transform3D]=[]
	var oaks:Array[Transform3D]=[]
	var blocks:Array[Transform3D]=[]
	var grasses:Array[Transform3D]=[]
	# Fractured stone walls define the exact limits of the twelve groves.
	for side:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			for bed:Vector4 in BEDS:
				var mid:=Vector3(side*bed.x,0.,v*bed.y)
				for flip:float in [-1.,1.]:
					for j in 12:
						var r:=_rf(.59,.82)
						var at:=mid+Vector3((bed.z-.92)*(j/5.5-1.),-.04,flip*(bed.w-.84))
						blocks.append(_place(at,r,_rf(.41,1.08)))
					for j in 6:
						var at:=mid+Vector3(flip*(bed.z-.8),-.04,(bed.w-2.)*(j/2.5-1.))
						blocks.append(_place(at,.72,_rf(.51,1.08)))
					for j in 7:
						var pos:=mid+Vector3(flip*_rf(2.52,bed.z-1.88),0.,_rf(1.97-bed.w,bed.w-1.97))
						var scale_factor:=_rf(.57,.94)
						var instance:=_place(pos,scale_factor,scale_factor*_rf(.91,1.25))
						if j%2:pines.append(instance)
						else:oaks.append(instance)
					for j in 4:
						var pos:=mid+Vector3(_rf(-1.77,1.77),0.,flip*_rf(2.81,bed.w-1.26))
						blocks.append(_place(pos,.94,_rf(.75,1.43)))
			# Offshore reefs hold a second silhouette beyond the climbing walls.
			for j in 41:
				var p:=Vector3(side*_rf(115.4,120.),-.87,v*(3.+j*2.36))
				blocks.append(_place(p,_rf(1.73,2.52),_rf(1.,2.2)))
				if j%2 and j>6:
					pines.append(_place(p,_rf(.79,1.23),_rf(.84,1.49)))
			for j in 44:
				var p:=Vector3(side*(7.+j*2.43),-.95,v*_rf(99.22,100.9))
				blocks.append(_place(p,_rf(1.81,2.42),_rf(1.14,2.37)))
				if j%3:oaks.append(_place(p,_rf(.56,1.21),_rf(.73,1.23)))
			for j in 19:
				var p:=Vector3(side*_rf(11.,120.),-1.31,v*_rf(109.,133.))
				blocks.append(_place(p,_rf(2.51,7.2),_rf(1.83,6.23)))
			for j in 385:
				var x:=_rf(5.77,110.8)
				var z:=_rf(4.44,95.4)
				if absf(z-34.)<3. or (absf(z-68.)<4.4 and x<65.):continue
				if x>61. and x<95. and z<72.:
					if absf(x-(94.-(z-8.)*.34))<6. or (z>45. and absf(x-(137.5-1.125*z))<6.):continue
				if x>90. and z<12.:continue
				var p:=Vector3(side*x,.009,v*z)
				grasses.append(_place(p,_rf(.47,1.39),_rf(.42,1.08)))
	var mat:=_material(WIND)
	_batch("TidePines",_tree(true),pines,mat)
	_batch("GlassOaks",_tree(false),oaks,mat)
	_batch("Skerries",_reef(),blocks,mat)
	_batch("Wildflowers",_meadow(),grasses,mat)
