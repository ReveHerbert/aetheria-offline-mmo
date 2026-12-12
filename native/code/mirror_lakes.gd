extends Node3D
# Lake gardens. The stone grows in tidal layers like an old shell. Every
# outcrop is below the garden path or beyond its twelve-meter walking area.
const MINERAL = preload("res://art/ossuary_limestone.webp")
const RELIEF = preload("res://art/ossuary_limestone_normal.png")
const SLATE = preload("res://art/slate.webp")
const ROCK_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 bed;
void vertex() { bed=VERTEX; }
float line_mask(float u, float w) {
	float px=max(.0001,fwidth(u));
	return (1.-smoothstep(w,w+px,abs(u)))*min(1.,w*1.6/px);
}
void fragment() {
	vec2 xz=bed.xz;
	vec2 p=vec2(dot(xz,vec2(.82,.572)),dot(xz,vec2(-.572,.82)));
	float shore=length(xz);
	vec2 stratum=p*vec2(.085,.18)+vec2(.4,.1);
	float erosion=texture(slate,stratum*.31).g;
	vec3 cut=texture(mineral,stratum*.88).rgb;
	vec3 grain=texture(mineral,UV*.41).rgb;
	float scale=texture(slate,UV*1.21).r;
	float lip=smoothstep(10.3,12.2,shore+.7*(erosion-.5));
	float brine=1.-smoothstep(-.36,.015,bed.y);
	float tide=clamp(.19+lip*.56+brine-.34*erosion+.08*scale,.0,1.);
	float wear=smoothstep(.01,.19,dot(cut,vec3(.23,.66,.11)));
	float fan=length((p-vec2(4.6,-14.5))*vec2(.82,1.08));
	float shell=fan+.24*erosion+.018*scale+.04*cut.r+.31*sin(.91*p.x+.35*p.y);
	float seam=abs(fract(shell*1.75)-.5);
	float vein=1.-smoothstep(.0,.017+fwidth(shell),seam);
	float polish=smoothstep(.58,.86,erosion+.11*scale);
	float spiral=shore+.24*sin(atan(xz.y,xz.x+.00001)*3.)+.08*(erosion-.5);
	float fillet=line_mask(spiral-9.83,.012)+line_mask(spiral-9.91,.021)+line_mask(spiral-10.08,.005);
	float pearl=clamp((fillet*(.28+wear*.53)+vein*.22*polish)*(.34+.66*scale),.0,1.);
	vec3 base=mix(vec3(.051,.083,.101),vec3(.20,.29,.315),wear*.78+erosion*.15);
	base*=vec3(.57)+.47*grain+.69*cut+.17*scale;
	base*=mix(1.,.52,tide)*mix(.63,1.,COLOR.r);
	base=mix(base,vec3(.022,.071,.061),lip*polish*.67);
	vec3 silver=mix(vec3(.32,.54,.59),vec3(.73,.76,.62),.56+.38*sin(shell*.96+.36*p.x));
	ALBEDO=mix(base,silver,pearl);
	METALLIC=.045+pearl*.48;
	ROUGHNESS=clamp(.72-.38*tide-.19*pearl+.12*(scale-.5),.21,.86);
	NORMAL_MAP=texture(detail,UV*.41).rgb;
	NORMAL_MAP_DEPTH=.59-.31*pearl;
	AO=.71+.29*wear;
}
"""
const PETAL_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying float bloom;
void vertex(){
	vec2 site=MODEL_MATRIX[3].xz;
	float phase=dot(site,vec2(1.33,.79))+TIME*.92;
	float air=sin(phase)+.29*sin(phase*1.71+VERTEX.y*3.);
	VERTEX.xz+=vec2(.154,.086)*VERTEX.y*VERTEX.y*air;
	bloom=UV.x;
}
void fragment(){
	vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL=normalize(n+vec3(0.,.26,.0));
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	ALBEDO=COLOR.rgb*(.82+.23*bloom);
	ROUGHNESS=.75-.27*bloom;
	EMISSION=COLOR.rgb*(.034+.18*edge*bloom);
}
"""
static var limestone:ArrayMesh
static var beds:Array[MultiMesh]=[]
var dice:=RandomNumberGenerator.new()
var chisel:=SurfaceTool.new()
var stalk:=SurfaceTool.new()

func _ready():
	dice.seed=751889
	if limestone==null:_cut_terrace()
	var deck:=MeshInstance3D.new()
	deck.name="LayersOfSalt"
	deck.mesh=limestone
	add_child(deck)
	if beds.is_empty():_plant()
	for m in beds:
		var garden:=MultiMeshInstance3D.new()
		garden.multimesh=m
		garden.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(garden)
	add_child(Shore.new())
	add_child(Skiffs.new())

func _stone(p:Vector3,n:Vector3,tone:float):
	chisel.set_normal(n)
	chisel.set_color(Color(tone,tone,tone))
	chisel.set_uv(Vector2(p.x+.67*p.y,p.z+.82*p.y))
	chisel.add_vertex(p)

func _triangle(a:Vector3,b:Vector3,c:Vector3,tone:=1.):
	var n:Vector3=(c-a).cross(b-a).normalized()
	if n.is_zero_approx():return
	if n.y<-.01:n=-n
	for p in [a,b,c]:_stone(p,n,tone)

func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:float):
	_triangle(a,b,c,tone)
	_triangle(c,d,a,tone)

func _ledge(i:int,level:int)->Vector3:
	var t:=TAU*float(i%228)/228.
	var broken:=.052*sin(13.*t)+.08*cos(7.*t+.9)+.023*sin(43.*t)
	var r:float=[12.155,12.236,12.388,12.39][level]+broken
	if level>=2:r=maxf(12.38,r)
	var h:float=[.0,-.04,-.286,-.79][level]
	return Vector3(cos(t)*r,h,sin(t)*r)

func _cut_terrace():
	var stone:=ShaderMaterial.new()
	stone.shader=Shader.new()
	stone.shader.code=ROCK_SHADER
	stone.set_shader_parameter("mineral",MINERAL)
	stone.set_shader_parameter("detail",RELIEF)
	stone.set_shader_parameter("slate",SLATE)
	chisel.begin(Mesh.PRIMITIVE_TRIANGLES)
	chisel.set_material(stone)
	for i in 228:
		_triangle(Vector3.ZERO,_ledge(i,0),_ledge(i+1,0))
		for j in 3:
			_strip(_ledge(i,j),_ledge(i,j+1),_ledge(i+1,j+1),_ledge(i+1,j),.78-.12*j)
	# Tilted, splitting laminae. Two bare shelves at the water's edge
	# leave space to look down into the reflections and across at the skiffs.
	for i in 184:
		var t:=TAU*(i+dice.randf()*.5)/184.
		var out:=Vector3(cos(t),0.,sin(t))
		var tangent:=Vector3(-out.z,0.,out.x)
		var rise:=.024+.134*pow(.5+.5*cos(t*8.+sin(13.*t)),1.6)
		var foot:=out*dice.randf_range(12.05,12.27)
		var across:=tangent*dice.randf_range(.15,.43)
		var depth:=out*dice.randf_range(.145,.36)
		var tint:=dice.randf_range(.29,.83)
		var cap:=foot+Vector3.UP*rise
		var edge:=[]
		for j in 7:
			var a:=TAU*j/7.
			edge.append(cap+(cos(a)*across+sin(a)*depth)*dice.randf_range(.72,1.16)+Vector3.DOWN*dice.randf_range(.01,.052))
		for j in 7:
			var l:Vector3=edge[j]
			var r:Vector3=edge[(j+1)%7]
			_triangle(cap,l,r,tint)
			_strip(l,r,r+out*.05-Vector3.UP*.43,l+out*.05-Vector3.UP*.43,tint*.76)
	chisel.generate_tangents()
	limestone=chisel.commit()

func _leaf(a:Vector3,b:Vector3,c:Vector3,tint:Color,petal:=0.):
	var n:Vector3=(c-a).cross(b-a).normalized()
	if n.is_zero_approx():return
	stalk.set_normal(n)
	stalk.set_uv(Vector2(petal,0.))
	stalk.set_color(tint)
	for p in [a,b,c]:stalk.add_vertex(p)

func _cup(point:Vector3,angle:float,r:float,hue:Color):
	var normal:=Vector3(.58*cos(angle),1.,.58*sin(angle)).normalized()
	var along:=normal.cross(Vector3.BACK).normalized()
	var across:=normal.cross(along)
	var center:=point+normal*r*.38
	for j in 5:
		var a:=TAU*float(j)/5.+angle
		var v:=along*cos(a)+across*sin(a)
		var wing:=normal.cross(v)*r*.44
		var tip:=point+v*r+normal*r*.68
		var outer:=point+v*(.69*r)+normal*r*.63
		var throat:=point+v*.28*r+normal*r*.39
		_leaf(center,throat,throat+wing*.31,Color(.54,.56,.27),.7)
		_leaf(point,outer-wing,outer+wing,hue*.62,.89)
		_leaf(outer-wing,tip,outer+wing,hue,1.)

func _sprig(kind:int,pigment:ShaderMaterial)->ArrayMesh:
	stalk.clear()
	stalk.begin(Mesh.PRIMITIVE_TRIANGLES)
	stalk.set_material(pigment)
	var leaf:=Color(.028,.115,.084).lerp(Color(.094,.191,.155),dice.randf())
	for i in 16:
		var a:=i*2.399
		var v:=Vector3(cos(a),0.,sin(a))
		var wing:=v.cross(Vector3.UP)*dice.randf_range(.009,.027)
		var tip:=v*dice.randf_range(.063,.19)+Vector3.UP*dice.randf_range(.05,.20)
		var ridge:=tip*.62+Vector3.UP*.034
		var base:=v*.031
		var side:=ridge*.89+wing
		_leaf(base,side,ridge,leaf*.59)
		_leaf(ridge,side,tip,leaf)
		_leaf(base,ridge,ridge*.89-wing,leaf*.76)
		_leaf(ridge,ridge*.89-wing,tip,leaf*1.26)
	var flowers:int=[0,5,4,2,6][kind]
	var hue:Color=[Color.BLACK,Color(.45,.616,.82),Color(.14,.28,.53),Color(.72,.79,.69),Color(.11,.29,.32)][kind]
	for j in flowers:
		var a:=2.399*j+.64
		var v:=Vector3(cos(a),0.,sin(a))
		var across:=v.cross(Vector3.UP)*.0024
		var high:=.12+(.13 if kind==1 else .018)+dice.randf_range(.015,.102)
		var top:=v*dice.randf_range(.034,.12)+Vector3.UP*high
		_leaf(v*.024-across,v*.024+across,top,leaf)
		_leaf(v*.024-v*.002,v*.024+v*.002,top,leaf*.82)
		_cup(top,a,dice.randf_range(.016,.039),hue* dice.randf_range(.73,1.08))
	return stalk.commit()

func _plant():
	var silk:=ShaderMaterial.new()
	silk.shader=Shader.new()
	silk.shader.code=PETAL_SHADER
	for kind in 5:
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=_sprig(kind,silk)
		m.instance_count=[285,112,101,64,76][kind]
		for i in m.instance_count:
			var focus:=float(dice.randi()%23)*2.39996323
			var a:=focus+dice.randfn(0.,.085 if kind>0 else .19)
			var r:=clampf(11.34+.42*sin(focus*3.)+dice.randfn(.0,.30),10.18,11.98)
			var scale3:=dice.randf_range(.63,1.19)
			var basis:=Basis(Vector3.UP,dice.randf()*TAU).scaled(Vector3.ONE*scale3)
			var site:=Vector3(cos(a)*r,-.006,sin(a)*r)
			m.set_instance_transform(i,Transform3D(basis,site))
		beds.append(m)

class Shore extends Node3D:
	# Silt and the opposite shore meet at the same physical datum.
	const LEVEL := -.38
	static var _ridge: ArrayMesh
	static var _basin: ArrayMesh
	static var _clouds: ArrayMesh
	static var _weather: ImageTexture
	static var _water: ShaderMaterial
	static var _massif: ShaderMaterial
	static var _silver: ShaderMaterial

	func _ready() -> void:
		if _ridge==null:
			var field:=FastNoiseLite.new()
			field.seed=290861
			field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			field.fractal_type=FastNoiseLite.FRACTAL_FBM
			field.fractal_octaves=5
			field.fractal_gain=.53
			field.frequency=.026
			var grain:=field.get_seamless_image(256,256,false,false,.16)
			grain.generate_mipmaps()
			_weather=ImageTexture.create_from_image(grain)
			_massif=_material(ROCK)
			_water=_material(WATER)
			_water.render_priority=-99
			_silver=_material(VEIL)
			_silver.render_priority=-91
			_ridge=_ranges(field)
			_basin=_lake()
			_clouds=_banks()
		_install("Snowline",_ridge,_massif)
		# Reflect a second instance of the same topography in world space.
		# The lake reads these slopes from the opaque pass, including the
		# parallax that a painted sky cannot supply on descending from flight.
		var inversion:=_install("InvertedSnowline",_ridge,_massif)
		inversion.scale=Vector3(1.,-1.,1.)
		inversion.position.y=2.*LEVEL
		_install("GlacialWater",_basin,_water)
		_install("SilverBanks",_clouds,_silver)

	func _material(code: String) -> ShaderMaterial:
		var shell:=ShaderMaterial.new()
		var surface:=Shader.new()
		surface.code=code
		shell.shader=surface
		shell.set_shader_parameter("weather",_weather)
		return shell

	func _install(title:String,geometry:ArrayMesh,finish:ShaderMaterial) -> MeshInstance3D:
		var item:=MeshInstance3D.new()
		item.name=title
		item.mesh=geometry
		item.material_override=finish
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(item)
		return item

	func _geometry(vertices:PackedVector3Array, indices:PackedInt32Array,
			uv:PackedVector2Array, normals:=PackedVector3Array()) -> ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_INDEX]=indices
		arrays[Mesh.ARRAY_TEX_UV]=uv
		if normals.size()>0:arrays[Mesh.ARRAY_NORMAL]=normals
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return shape

	# Three overlapping watersheds. The low saddle opens a way through
	# the central valley. High side peaks remain visible from a mount.
	func _ranges(field:FastNoiseLite) -> ArrayMesh:
		var v:=PackedVector3Array()
		var n:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var indices:=PackedInt32Array()
		field.fractal_octaves=4
		field.frequency=.083
		for layer in 3:
			var start:=v.size()
			var count:int=[492,682,863][layer]
			var rows:int=[13,21,24][layer]
			var shore:float=[28.8,43.,64.][layer]
			var width:float=[14.,26.,41.][layer]
			var height:float=[6.7,16.3,25.4][layer]
			for i in count:
				var a:=TAU*i/count
				var radial:=Vector2(sin(a),-cos(a))
				var p:=radial*shore
				var cove:=field.get_noise_2d(p.x*.62+217.,p.y*.62+layer*81.)
				var crown:=field.get_noise_2d(p.x*.94-71.,p.y*.94-layer*81.)
				var valley:=1.-smoothstep(.104,.42,radial.distance_to(Vector2(-.207,-.978)))
				var spur:=1.-smoothstep(.01,.159,radial.distance_to(Vector2(.132,-.991)))
				var flank:=1.-smoothstep(.008,.144,radial.distance_to(Vector2(-.536,-.844)))
				var profile:float=.73+1.04*crown+.30*cove
				profile+=.52*spur+.47*flank
				profile*=1.-valley*(.91-.112*layer)
				var first:=shore+5.9*cove+layer*1.7*crown
				# Keep the entire southern, camera-side swell beyond the fly path.
				first+=smoothstep(-.05,.72,radial.y)*10.
				var summit:=.62+.19*cove
				for j in rows:
					var f:=float(j)/(rows-1)
					var range_m:=first+f*width
					var pos:=radial*range_m
					var step_x:=pos.x+layer*89.
					var step_z:=pos.y-45.*layer
					# Glacial channels run downhill. Compress radial noise
					# relative to the contour to carve long, forked arêtes.
					var compressed:=radial*(first+width*f*.48)
					var chisel:=field.get_noise_2d(compressed.x*2.85,compressed.y*2.85+layer*137.)
					var ribs:=1.-absf(chisel)
					var grain:=field.get_noise_2d(step_x*5.8,step_z*5.8)
					var vein:=field.get_noise_2d(step_x*.81,step_z*.81)
					var lip:=clampf(1.-absf(f-summit)/(.56 if f<summit else .39),0.,1.)
					var bed:=pow(lip,.81)*(.81+.21*ribs)
					var peak:=maxf(.045,profile+.36*(ribs-.81)+.48*vein+.165*grain)
					var rough:=.13+.14*layer
					var erosion:=grain*rough*2.7+.99*chisel+.35*vein
					var y:=LEVEL+height*peak*bed+erosion-.62
					if layer==0:y+=maxf(0.,vein+.25)*.46
					if j==0 or j==rows-1:y=LEVEL-1.42
					v.append(Vector3(pos.x,y,pos.y))
					n.append(Vector3.UP)
					uv.append(Vector2(float(layer),ribs))
			for i in count:
				var next:=start+((i+1)%count)*rows
				var prev:=start+((i+count-1)%count)*rows
				for j in rows:
					var k:=start+i*rows+j
					var contour:=v[next+j]-v[prev+j]
					var ascent:=v[k+int(j+1<rows)]-v[k-int(j>0)]
					n[k]=contour.cross(ascent).normalized()
					if n[k].y<0.:n[k]=-n[k]
					if j+1==rows:continue
					var other:=next+j
					indices.append_array(PackedInt32Array([k,k+1,other,other,k+1,other+1]))
		return _geometry(v,indices,uv,n)

	func _lake() -> ArrayMesh:
		var v:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var indices:=PackedInt32Array()
		# A faceted annulus avoids drawing lake fragments under the terrace.
		for i in 193:
			var a:=i*TAU/192.
			for radius:float in [12.35,125.]:
				v.append(Vector3(radius*sin(a),LEVEL,-radius*cos(a)))
				uv.append(Vector2(float(i)/192.,radius))
			if i>0:
				var k:=2*i
				indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
		return _geometry(v,indices,uv)

	func _banks() -> ArrayMesh:
		var v:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var indices:=PackedInt32Array()
		var wind:=RandomNumberGenerator.new()
		wind.seed=467331
		for i in 38:
			var start:=v.size()
			var a:=TAU*i/38.+wind.randf_range(-.21,.21)
			var radius:=wind.randf_range(42.,73.)
			var span:=wind.randf_range(.47,1.26)
			var depth:=wind.randf_range(4.5,11.)
			var level:=wind.randf_range(3.,11.7)
			if i%4==0:
				radius=wind.randf_range(26.,35.)+8.*maxf(0.,-cos(a))
				depth=wind.randf_range(1.7,3.8)
				level=wind.randf_range(.29,1.67)
			for j in 35:
				var t:=j/34.
				var theta:=a+span*(t-.5)
				var stream:=radius+2.7*sin(4.21*t+i)
				for s:float in [0.,1.]:
					var r:=stream+(s-.5)*depth*.65
					var p:=Vector3(sin(theta)*r,level+(s-.5)*depth,-cos(theta)*r)
					p.y+=depth*(.09*sin(5.*t+.76*i)+.035*sin(11.*t+.16*i))
					v.append(p)
					uv.append(Vector2(t,s))
				if j>0:
					var k:=start+j*2
					indices.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
		return _geometry(v,indices,uv)

	const ROCK := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
varying vec3 rock;
varying vec3 slope;

void vertex() {
	rock = VERTEX;
	slope = NORMAL;
}

void fragment() {
	vec3 cliff = normalize(cross(dFdx(rock),dFdy(rock)));
	if (cliff.y < 0.) cliff *= -1.;
	vec3 n = normalize(mix(cliff, slope, .63));
	float y = rock.y+.38;
	vec2 panel = rock.xz + rock.y*vec2(.293,-.385);
	float valley = texture(weather,rock.xz*.011).r;
	float cloud = texture(weather,panel*vec2(.012,.036)-TIME*vec2(.0016,.0003)).r;
	float glacier = texture(weather,panel*.048+.11*valley).r;
	float flake = texture(weather,panel*vec2(.185,.146)+.09*glacier).r;
	float ridge = texture(weather,panel*vec2(.41,.19)+.029*flake).r;
	float band = sin(y*5.2 + rock.x*.96 + rock.z*1.12 + 9.*glacier + 4.*flake);
	float split = smoothstep(.49,.71,ridge*.38+flake*.32+glacier*.21+.10*band);
	// Slate beds, transverse ice lenses and grey scree in sheltered gullies.
	float crack = smoothstep(.36,.68,flake*.45+ridge*.32+glacier*.24);
	float side = .51+.49*dot(n,normalize(vec3(-.72,.39,-.61)));
	float exposure = clamp(.18+.86*side+.39*(cloud-.45),.12,1.);
	float basin = smoothstep(.20,.79,n.y);
	vec3 stone = mix(vec3(.009,.015,.029),vec3(.11,.149,.174),crack*.62+.21*basin);
	stone*=.51+.65*exposure+.16*UV.y+.065*band;
	stone*=1.-.39*split;
	float mantle = y + 3.03*(glacier-.5)+1.55*(flake-.5)+.78*(ridge-.5);
	float driftline = 4.25 + .72*UV.x + 8.53*(.64-n.y) + 2.92*(valley-.49);
	float snow = smoothstep(driftline-.35,driftline+.73,mantle);
	snow*=smoothstep(.15,.55,n.y+.29*ridge-.10*flake);
	snow*=smoothstep(.94,2.85,y);
	float frost = smoothstep(.48,.84,glacier+.31*flake-.14*band)*smoothstep(2.,7.,y);
	vec3 powder = mix(vec3(.096,.181,.274),vec3(.59,.739,.85),pow(exposure,2.8));
	powder *= .75+.32*flake + .18*ridge;
	float ice = smoothstep(.57,.82,valley*.67 + glacier*.46) * smoothstep(.05,1.,y);
	vec3 material = mix(stone,vec3(.049,.176,.202)*(.68+.5*exposure),.48*ice);
	material = mix(material, powder, max(snow,.21*frost));
	// Cold green light in the eroded seams within a meter of the water.
	float strand = 1.-smoothstep(.16,1.56,y);
	float rime = 1.-smoothstep(.04,.44,abs(y-.15+.32*(ridge-.5)));
	material = mix(material,vec3(.025,.107,.116),strand*.46);
	material += vec3(.105,.273,.293)*rime*smoothstep(.35,.76,flake);
	// Match the aerial perspective of above- and below-water instances.
	float distance_m = distance(CAMERA_POSITION_WORLD,rock);
	float far_haze = 1.-exp(-.0091*max(0.,distance_m-13.));
	float vapor = exp(-.089*pow(abs(y-2.12-2.3*(cloud-.5)),2.));
	vec3 mist = mix(vec3(.088,.144,.22),vec3(.359,.493,.553),cloud);
	float air = clamp(far_haze*(.63+.22*UV.x)+vapor*cloud*.43,0.,.86);
	vec3 color = mix(material,mist,air);
	ALBEDO=OUTPUT_IS_SRGB?pow(color,vec3(1./2.2)):color;
	// Cutting both copies at exactly the same plane prevents a flat
	// disc of submerged foot slopes appearing in the reflected skyline.
	if (y < 0.) discard;
}
"""

	const WATER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
uniform sampler2D lake_image : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D lake_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 place;

void vertex() { place=VERTEX; }

void fragment() {
	vec2 p=place.xz;
	vec3 ray=normalize(place-CAMERA_POSITION_WORLD);
	float r=length(p);
	float look=clamp(-ray.y,.0,1.);
	float grazing=1.-look;
	vec2 wind=vec2(dot(p,vec2(.913,.408)),dot(p,vec2(-.408,.913)));
	float swell=texture(weather,wind*vec2(.028,.052)-TIME*vec2(.0031,.0046)).r;
	float iced=texture(weather,p*.063+.074*swell).r;
	float chop=texture(weather,wind*vec2(.057,.289)+.036*swell-vec2(.0091,.023)*TIME).r;
	float comb=texture(weather,wind*vec2(.161,.83)-.12*chop+vec2(.012,-.066)*TIME).r;
	float teeth=texture(weather,wind.yx*vec2(.69,.192)+.08*comb+vec2(.072,.01)*TIME).r;
	float gust=smoothstep(.22,.80,swell+.14*iced-.08);
	vec2 ripple=vec2(chop-.51+(teeth-.5)*.49,comb-.49+(chop-.47)*.76);
	ripple*=mix(.48,1.,gust);
	// The ridge instance under the water is already reflected. Refract
	// only the ray through the wave and reject taps on foreground objects.
	vec2 taps=clamp(SCREEN_UV+ripple*vec2(.010,.036)*(.51+.74*grazing),vec2(.001),vec2(.999));
	float z=textureLod(lake_depth,taps,0.).r;
	vec4 sample_point=INV_PROJECTION_MATRIX*vec4(taps*2.-1.,mix(CLIP_SPACE_FAR,1.,z),1.);
	float d=-sample_point.z/max(.00001,sample_point.w);
	if (d < -VERTEX.z+.23) {
		taps=SCREEN_UV;
		z=textureLod(lake_depth,taps,0.).r;
	}
	vec3 mirror=textureLod(lake_image,taps,0.).rgb;
	if (OUTPUT_IS_SRGB) mirror=pow(max(mirror,vec3(0.)),vec3(2.2));
	vec3 up=normalize(vec3(ripple.x*.055,1.,ripple.y*.09));
	vec3 sky_ray=reflect(ray,up);
	vec2 sky_uv=(p+sky_ray.xz*15./max(.13,sky_ray.y))*.013-vec2(.0016,.0003)*TIME;
	float vapor=texture(weather,sky_uv).r;
	float rain=texture(weather,sky_uv*3.1+.05*chop).r;
	vec3 sky=mix(vec3(.029,.059,.131),vec3(.29,.437,.502),smoothstep(.15,.83,.69*vapor+.31*rain));
	sky*=.61+.56*grazing;
	mirror=mix(sky,mirror,smoothstep(.000001,.00015,z));
	// Broken reflections of the cold light on long wind streaks.
	vec3 moon=normalize(vec3(-.381,.23,-.83));
	float dot_moon=max(0.,dot(sky_ray,moon));
	float glitter=pow(dot_moon,82.);
	float flakes=smoothstep(.52,.75,.41*chop+.39*comb+.2*teeth);
	float wash=smoothstep(.26,.65,iced*.46+chop*.39+comb*.15);
	float shelf=1.-smoothstep(12.40,17.4,r+2.6*(iced-.5)+.72*(teeth-.5));
	vec3 bed=mix(vec3(.005,.022,.054),vec3(.021,.123,.143),.41*wash+.47*gust);
	bed=mix(bed,vec3(.043,.213,.189)*(.41+.88*iced),shelf*.68);
	float reflectance=mix(.26,.88,pow(grazing,1.52))+.06*(comb-.5);
	vec3 water=mix(bed,mirror*vec3(.81,.939,.99),reflectance);
	water+=vec3(.54,.77,.89)*glitter*(.094+.67*flakes);
	water+=vec3(.11,.213,.254)*flakes*(.15+.34*shelf);
	// Fragmented windward lace around the submerged foot of the terrace.
	float edge=r-12.47+(chop-.47)*.70+(iced-.50)*.93;
	float foam=(1.-smoothstep(.03,.54,abs(edge)))*smoothstep(.24,.67,comb*.57+teeth*.43);
	water+=vec3(.119,.276,.265)*foam;
	ALBEDO=OUTPUT_IS_SRGB?pow(water,vec3(1./2.2)):water;
	ALPHA=1.;
}
"""

	const VEIL := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D weather : repeat_enable, filter_linear_mipmap;
varying vec3 place;

void vertex() { place=VERTEX; }

void fragment() {
	vec2 q = place.xz*vec2(.012,.018) + place.y*vec2(.012,.052) - vec2(.0016,.0003)*TIME;
	float mass = texture(weather,q).r;
	float fall = texture(weather,q*2.7 + .13*mass - vec2(.0012,.00052)*TIME).r;
	float lint = texture(weather,q*7.5 + .21*fall).r;
	float load = .49*mass + .34*fall + .17*lint;
	float t = UV.y - .51 + .39*(fall-.50) + .17*(lint-.50);
	float edge = smoothstep(.02,.31,UV.x) * (1.-smoothstep(.61,.99,UV.x));
	float width = mix(.042,.318,smoothstep(.25,.78,load));
	float salt = 1.-smoothstep(.012,.169,abs(t-width*.61));
	float cloud = exp(-t*t/(width*width));
	cloud *= smoothstep(.01,.19,UV.y)*(1.-smoothstep(.78,.99,UV.y));
	float rim = .42*smoothstep(-.11,.26,t)+.34*salt+.21*lint;
	vec3 ash = mix(vec3(.118,.199,.292),vec3(.48,.613,.68),rim);
	vec3 color = mix(ash,vec3(.093,.248,.251),.54*(1.-smoothstep(.5,2.5,place.y)));
	ALBEDO=OUTPUT_IS_SRGB?pow(color,vec3(1./2.2)):color;
	ALPHA=.61*edge*cloud*smoothstep(.27,.63,load);
}
"""


class Skiffs extends Node3D:
	# One clinker hull, three waterlines. The upper strakes overlap the
	# lower ones, and the narrowed ends turn up into a carved stem knee.
	const WATER := -.38
	const SECTIONS := 34
	const ASH := Color("#657881")
	const HEART := Color("#465b67")
	const TAR := Color("#172c39")
	const KELP := Color("#42716f")
	const ARGENT := Color("#abbfc1")
	const NACRE := Color("#badbcf")
	const HEMP := Color("#9c9b82")

	var _work: SurfaceTool
	static var shell:ArrayMesh
	static var sweep:ArrayMesh
	static var ghost:ArrayMesh
	static var lace:ArrayMesh
	var _floating: Array[Node3D] = []
	var _time := 0.

	func _build_hulls() -> void:
		var finish:=_material(TIMBER)
		_begin()
		_hull()
		shell = _bake(finish)
		_begin()
		_oar()
		sweep = _bake(finish)
		_begin()
		_mirror()
		ghost = _bake(_material(REFLECTION))
		_begin()
		_lapping()
		lace = _bake(_material(RIPPLES))

	func _ready() -> void:
		if shell==null:_build_hulls()
		var berths := [
			Vector4(-5.08,-14.35,.22,1.04),
			Vector4(.86,-15.86,2.50,.84),
			Vector4(13.14,-5.43,-1.03,.96),
		]
		for i in berths.size():
			var berth: Vector4 = berths[i]
			var mooring := Node3D.new()
			mooring.name = "Mooring%d" % (i+1)
			add_child(mooring)
			mooring.position = Vector3(berth.x,WATER,berth.y)
			mooring.rotation.y = berth.z
			mooring.scale = Vector3.ONE*berth.w
			var boat := Node3D.new()
			mooring.add_child(boat)
			_floating.append(boat)
			_mount(boat,shell,"Clinker")
			_mount(boat,ghost,"Water image",true)
			_mount(mooring,lace,"Capillary waves",true)
			# One pair shipped along the thwarts, one left in its rowlock.
			for side in [-1.,1.]:
				var o := _mount(boat,sweep,"Port" if side<0. else "Starboard")
				if i != 1 and side == (1. if i == 0 else -1.):
					o.position = Vector3(-.29,.49,side*.632)
					o.rotation = Vector3(0.,-side*1.13,-.29)
				else:
					o.position = Vector3(-.16*side,.391,side*.21)
					o.scale.x = .81
					o.rotation.y = (.07 if i == 1 else -.145)*side + (PI if side < 0. else 0.)
		_process(0.)

	func _process(delta: float) -> void:
		_time += delta
		for i in _floating.size():
			var t := _time*(.79+.065*i)+i*2.39
			var boat := _floating[i]
			boat.position = Vector3(.021*sin(.38*t),.013*sin(t)+.005*sin(1.71*t),.017*cos(.55*t))
			boat.rotation = Vector3(.015*cos(t+.87),.008*sin(.33*t),.006*sin(.78*t))

	func _material(code: String) -> ShaderMaterial:
		var sh := Shader.new()
		sh.code = code
		var m := ShaderMaterial.new()
		m.shader = sh
		return m

	func _mount(parent: Node3D, geometry: ArrayMesh, title: String, film := false) -> MeshInstance3D:
		var piece := MeshInstance3D.new()
		piece.name = title
		piece.mesh = geometry
		if film:
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.extra_cull_margin = 7.
		parent.add_child(piece)
		return piece

	func _begin() -> void:
		_work = SurfaceTool.new()
		_work.begin(Mesh.PRIMITIVE_TRIANGLES)
		_work.set_smooth_group(-1)

	func _bake(surface: ShaderMaterial) -> ArrayMesh:
		_work.set_material(surface)
		_work.generate_normals()
		_work.index()
		var result := _work.commit()
		_work = null
		return result

	func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color,kind := 0.,u := 0.,v := 1.) -> void:
		_work.set_color(ink)
		_work.set_uv2(Vector2(kind,0))
		_work.set_uv(Vector2(u,0)); _work.add_vertex(a)
		_work.set_uv(Vector2(v,0)); _work.add_vertex(b)
		_work.set_uv(Vector2(v,1)); _work.add_vertex(c)
		_work.set_uv(Vector2(u,0)); _work.add_vertex(a)
		_work.set_uv(Vector2(v,1)); _work.add_vertex(c)
		_work.set_uv(Vector2(u,1)); _work.add_vertex(d)

	func _tube(points: Array,r: float,tint: Color,kind := 1.,taper := 1.,sides := 6) -> void:
		var prior := PackedVector3Array()
		var wide := Vector3.UP
		var last := points.size()-1
		for i in points.size():
			var p: Vector3 = points[i]
			var axis: Vector3 = (points[mini(last,i+1)]-points[maxi(i-1,0)]).normalized()
			if absf(axis.dot(wide))>.998: wide = Vector3.RIGHT if absf(axis.x)<.9 else Vector3.FORWARD
			wide = wide.slide(axis).normalized()
			var other := axis.cross(wide)
			var radius := r*lerpf(1.,taper,float(i)/last)
			var ring := PackedVector3Array()
			for j in sides:
				var a := TAU*j/sides
				ring.append(p+(wide*cos(a)+other*sin(a))*radius)
			if i:
				for j in sides:
					var k := (j+1)%sides
					_quad(prior[j],ring[j],ring[k],prior[k],tint,kind,float(i-1)/last,float(i)/last)
			prior = ring

	func _beam(t: float) -> float:
		return .663*pow(maxf(0.,1.-pow(absf(t),1.85)),.74)*(1.-.072*t)+.014

	func _line_at(t: float,q: float,side: float,inset := 0.) -> Vector3:
		var h := absf(t)
		var keel := -.216+.31*pow(h,4.)
		var rim := .421+.341*pow(h,3.8)+.084*t
		var breadth := _beam(t)*sin(q*1.71)
		return Vector3(t*(1.79+.215*q),lerpf(keel,rim,q),side*maxf(.004,breadth-inset))

	func _board(a: Vector3,b: Vector3,width: float,height: float,ink: Color,kind := 0.) -> void:
		var out := (b-a).normalized().cross(Vector3.UP).normalized()*width*.5
		var up := Vector3.UP*height*.5
		var corners := [out+up,up-out,-out-up,out-up]
		for j in 4:
			var r: Vector3 = corners[j]
			var s: Vector3 = corners[(j+1)%4]
			_quad(a+r,b+r,b+s,a+s,ink if j == 0 else ink.darkened(.21),kind)
		for p in [a,b]:
			_quad(p+out+up,p-out+up,p-out-up,p+out-up,ink.darkened(.28),kind)

	func _hull() -> void:
		for side in [-1.,1.]:
			var cap := []
			var seam := []
			for i in SECTIONS+1:
				var t := i*2./SECTIONS-1.
				cap.append(_line_at(t,1.,side)+Vector3.UP*.012)
				seam.append(_line_at(t,.786,side,-.013))
			_tube(cap,.034,ASH,0.,1.,8)
			_tube(seam,.008,ARGENT)
			for i in SECTIONS:
				var t := i*2./SECTIONS-1.
				var u := (i+1)*2./SECTIONS-1.
				for j in 8:
					var q := float(j)/8.
					var high := q+.125
					var color := HEART.lerp(ASH,q*.61).darkened(.09*(1.+cos(j*3.13)))
					if j == 6: color = KELP
					if j == 7: color = TAR.lightened(.065)
					var a := _line_at(t,q,side,-.015)
					var b := _line_at(u,q,side,-.015)
					var c := _line_at(u,high,side)
					var d := _line_at(t,high,side)
					_quad(a,b,c,d,color,0.,t,u)
					_quad(a,b,_line_at(u,q,side,.024),_line_at(t,q,side,.024),TAR)
					_quad(_line_at(t,q,side,.024),_line_at(u,q,side,.024),
						_line_at(u,high,side,.024),_line_at(t,high,side,.024),HEART.darkened(.15),0.,t,u)
				_quad(_line_at(t,1.,side,.033),_line_at(u,1.,side,.033),
					_line_at(u,1.,side,-.027),_line_at(t,1.,side,-.027),ASH,0.,t,u)
				# Alternating pearl stitches sit below the sheer at either end.
				if i<8 or i>=SECTIONS-8:
					var middle := (t+u)*.5
					_quad(_line_at(lerpf(t,u,.18),.895,side,-.015),_line_at(middle,.934,side,-.015),
						_line_at(lerpf(t,u,.82),.895,side,-.015),_line_at(middle,.865,side,-.015),NACRE,1.)
			for j in range(-7,8):
				var t := j*.115
				var rib := []
				for k in 8:
					rib.append(_line_at(t,.29+.69*k/7.,side,.038))
				_tube(rib,.023,ASH,0.,.78)
				var pin := _line_at(t,.934,side,-.014)
				_tube([pin,pin+Vector3.BACK*side*.013],.013,ARGENT,1.,.51)
		# A raised sole entirely above the water plane; split the boards so
		# the dark caulking between them follows the narrowing bilge.
		for j in range(-3,4):
			for i in 16:
				var t := (i-8)*.104
				var u := t+.104
				var a := Vector3(1.86*t,.065+.08*pow(t,4.),_beam(t)*.176*j)
				var b := Vector3(1.86*u,.065+.08*pow(u,4.),_beam(u)*.176*j)
				var x := Vector3.BACK*_beam(t)*.085
				var z := Vector3.BACK*_beam(u)*.085
				_quad(a-x,b-z,b+z,a+x,HEART.lightened(.024*abs(j)),0.,t,u)
		for x in [-1.12,-.133,.868]:
			var span := _beam(x*.51)-.04
			_board(Vector3(x,.332,-span),Vector3(x,.332,span),.201,.055,ASH)
			for s in [-1.,1.]:
				var p := Vector3(x,.361,s*(span-.062))
				_board(p-Vector3.RIGHT*.092,p+Vector3.RIGHT*.092,.028,.009,ARGENT,1.)
		for s in [-1.,1.]:
			var p := Vector3(-.29,.45,.632*s)
			_tube([p-Vector3.UP*.073,p+Vector3.UP*.073],.014,ARGENT)
			var lock := []
			for j in 11:
				var a := PI*(.95+j*.116)
				lock.append(p+Vector3(cos(a)*.057,.05+sin(a)*.055,0.))
			_tube(lock,.011,ARGENT)
		_stem(1.)
		_stem(-1.)
		_coil()

	func _stem(s: float) -> void:
		var root := _line_at(s,1.,1.)
		root.z = 0.
		var curve := [Vector3(1.784*s,.057,0.),Vector3(1.914*s,root.y*.55,0.),root]
		var reach := .295 if s > 0 else .163
		for i in range(1,17):
			var t := i/16.
			var end := root+Vector3(-.117*s,reach*.57,0.)
			curve.append(root.bezier_interpolate(root+Vector3(.142*s,reach*.98,0.),
				root+Vector3(-.186*s,reach*1.38,0.),end,t))
		_tube(curve,.065,HEART,0.,.21,9)
		for side in [-1.,1.]:
			var line := []
			for i in curve.size():
				line.append(curve[i]+Vector3(0,0,side*(.064-.049*i/(curve.size()-1))))
			_tube(line,.009,ARGENT,1.,.42)
		var knee := Vector3(1.277*s,.389,0.)
		_tube([knee,Vector3(1.72*s,.459,0.),root],.036,ASH,0.,1.61)
		# A triangular foredeck closes the last few frames.
		for i in 6:
			var a := s*(.708+i*.048)
			var b := s*(.756+i*.048)
			_quad(_line_at(a,.952,-1.),_line_at(b,.952,-1.),_line_at(b,.952,1.),_line_at(a,.952,1.),HEART,0.,a,b)
		var drop: Vector3 = curve.back()
		_tube([drop,drop+Vector3.DOWN*.095],.004,HEMP)
		_tube([drop+Vector3.DOWN*.084,drop+Vector3.DOWN*.119,drop+Vector3.DOWN*.17],.015,NACRE,1.,.32,8)

	func _coil() -> void:
		var turns := []
		for i in 121:
			var a := i*TAU/24.
			var r := .036+.049*i/120.
			turns.append(Vector3(-1.12+r*cos(a),.369+.002*sin(a*3.),-.074+1.79*r*sin(a)))
		turns.append_array([Vector3(-1.027,.371,-.046),Vector3(-.987,.342,.019),
			Vector3(-.984,.151,.093),Vector3(-.945,.08,.173),Vector3(-.81,.079,.253)])
		_tube(turns,.006,HEMP,2.,1.,5)

	func _oar() -> void:
		_tube([Vector3(-.685,0,0),Vector3.ZERO,Vector3(1.43,0,0)],.029,ASH,0.,.71,9)
		_tube([Vector3(-.693,0,0),Vector3(-.553,0,0)],.033,HEART,0.,.86)
		_tube([Vector3(-.109,0,0),Vector3(.126,0,0)],.033,TAR,0.)
		for x in [-.11,.121,1.29]:
			_tube([Vector3(x,0,0),Vector3(x+.012,0,0)],.034,ARGENT)
		var profile := [Vector2(1.32,.022),Vector2(1.43,.048),Vector2(1.69,.087),
			Vector2(1.774,.093),Vector2(1.799,.093),Vector2(1.895,.094),Vector2(1.946,.069),Vector2(1.973,.013)]
		for i in range(1,profile.size()):
			var p: Vector2 = profile[i-1]
			var q: Vector2 = profile[i]
			for s in [-1.,1.]:
				var c := ARGENT if i==4 else KELP if i>4 else ASH
				var a := Vector3(p.x,0,p.y*s)
				var b := Vector3(q.x,0,q.y*s)
				for k in [-1.,1.]:
					_quad(a,b,Vector3(q.x,k*.014,0),Vector3(p.x,k*.014,0),c,1. if i==4 else 0.,p.x,q.x)

	func _mirror() -> void:
		# Only the outer shell and bright cap rails are reflected. A full
		# inverted boat would stack translucent ribs on top of one another.
		for side in [-1.,1.]:
			for i in SECTIONS:
				var t := i*2./SECTIONS-1.
				var u := (i+1)*2./SECTIONS-1.
				for j in 3:
					var v: float = [.0,.71,.958][j]
					var w: float = [.71,.958,1.][j]
					var tint: Color = [TAR,HEART,ARGENT][j]
					_quad(_line_at(t,v,side),_line_at(u,v,side),_line_at(u,w,side),_line_at(t,w,side),tint,0.,t,u)

	func _lapping() -> void:
		# Broken arcs rather than continuous concentric rings. Each crest
		# tapers at both ends and comes to rest before the next one rises.
		for row in 4:
			for section in 7:
				var start := TAU*section/7.+.23*row+.17*sin(section*3.1)
				var reach := .34+.31*(.5+.5*cos(section*2.7+row))
				var r := Vector3(1.96+row*.16,0,.481+row*.139)
				var seed := row*1.32+section*.813
				for i in 14:
					var u := i/14.
					var v := (i+1.)/14.
					var a := start+reach*u
					var b := start+reach*v
					var p := Vector3(cos(a),0,sin(a))
					var q := Vector3(cos(b),0,sin(b))
					var width := .026+.013*sin(seed)
					_quad(p*r,q*r,q*(r+Vector3.ONE*width),p*(r+Vector3.ONE*width),NACRE,seed,u,v)

	const TIMBER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 timber;
varying float height;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void vertex() {
	timber = VERTEX;
	height = (MODEL_MATRIX*vec4(VERTEX,1.)).y+.38;
}
void fragment() {
	vec3 dye=pow(COLOR.rgb,vec3(2.2));
	float s=UV.x*13.+timber.x*1.4;
	float f=UV.y+timber.y*1.3+timber.z*.3;
	float ripple=noise2(vec2(s*.25,f*4.));
	float bands=noise2(vec2(s*.84,f*36.+ripple*3.));
	float grain=noise2(vec2(s*5.,f*63.+ripple*2.));
	float dry=smoothstep(.02,.23,height+.045*bands);
	float metal=step(.5,UV2.x)*(1.-step(1.5,UV2.x));
	float fleck=mix(.76,1.19,.44*bands+.26*grain+.3*ripple);
	vec3 wood=dye*fleck*mix(vec3(.39,.55,.61),vec3(1.),dry);
	wood+=vec3(.017,.024,.021)*smoothstep(.72,.93,bands)*dry;
	ALBEDO=mix(wood,dye*(.82+.24*grain),metal);
	ROUGHNESS=mix(.29+.36*dry+.08*grain,.32+.14*grain,metal);
	METALLIC=metal*.65;
	if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
}
"""

	const REFLECTION := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords, shadows_disabled;
varying vec3 plane;
void vertex(){
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	float h=max(0.,VERTEX.y+.38);
	float dist=max(.21,eye.y+.38);
	// Intersect the ray to a virtual, inverted gunwale with the lake.
	VERTEX.xz=mix(VERTEX.xz,eye.xz,h/(dist+h));
	plane=vec3(VERTEX.xz,h);
	VERTEX.y=-.367;
	float wobble=.021*sin(plane.y*38.+TIME*1.45+plane.x*3.7);
	VERTEX.xz+=vec2(wobble,.47*wobble)*smoothstep(0.,.29,h);
}
void fragment(){
	float a=plane.y*87.+plane.x*3.8+1.21*TIME;
	float b=sin(a+1.8*sin(plane.x*6.+plane.y*2.3-.63*TIME));
	float flicker=.39+.61*smoothstep(-.86,.42,b);
	ALBEDO=pow(COLOR.rgb,vec3(2.2))*vec3(.43,.64,.77);
	ALPHA=.50*flicker*(1.-smoothstep(.05,1.14,plane.z)*.74);
}
"""

	const RIPPLES := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float surge;
void vertex(){
	float t=TIME*.94+UV2.x;
	surge=.5+.5*sin(t+VERTEX.x*.74);
	VERTEX.xz*=1.+.017*sin(t+VERTEX.z*2.4);
	VERTEX.y=.026;
}
void fragment(){
	float lace=sin(UV.x*3.14159)*smoothstep(0.,.45,UV.y)*(1.-smoothstep(.45,1.,UV.y));
	ALBEDO=vec3(.36,.60,.63);
	ALPHA=.39*lace*(.19+.81*surge);
}
"""
