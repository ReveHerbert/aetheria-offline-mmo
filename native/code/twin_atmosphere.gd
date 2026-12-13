extends Node3D

## The Pearl and the Sundial. Decorative only. Local coordinates in metres,
## Y=0 on the causeway, Y=-0.57 on the water. Shares no match state.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BASALT := Color("344453")
const JADE := Color("347671")
const BRASS := Color("cd9959")
const SHELL := Color("f6dfb1")
const SURF := Color("8bebdf")
const WATER := -.57
const Paths=preload("twin_paths.gd")
const REACHES:=Paths.BANKS
const GROVES:=Paths.BEDS

# Packed, indexed surfaces. No lights, physics objects, scene lookups, CPU
# animation, imported resources or global random stream. UV stores motion.
class Form:
	var points := PackedVector3Array()
	var hues := PackedColorArray()
	var motion := PackedVector2Array()
	var softness := PackedVector2Array()
	var indices := PackedInt32Array()

	func point(p:Vector3, c:Color, kind:=0., weight:=0.) -> int:
		points.append(p)
		hues.append(c)
		motion.append(Vector2(kind,weight))
		return points.size()-1

	func tri(a:int,b:int,c:int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func strip(a:int,b:int,c:int,d:int) -> void:
		tri(a,b,c)
		tri(c,b,d)

	func bake(mat:Material) -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_COLOR] = hues
		data[Mesh.ARRAY_TEX_UV] = motion
		if not softness.is_empty():
			data[Mesh.ARRAY_TEX_UV2] = softness
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,mat)
		return mesh

	func wisp(p:Vector3, a:Vector3, b:Vector3, hue:Color, kind:float, phase:float) -> void:
		var v := point(p-a-b,hue,kind,phase)
		point(p+a-b,hue,kind,phase)
		point(p-a+b,hue,kind,phase)
		point(p+a+b,hue,kind,phase)
		softness.append(Vector2(-1,-1))
		softness.append(Vector2(1,-1))
		softness.append(Vector2(-1,1))
		softness.append(Vector2(1,1))
		strip(v,v+1,v+2,v+3)

	# Successive sections of a fluted rib, mast, or basalt outcrop.
	func sweep(path:PackedVector3Array, radii:PackedFloat32Array, palette:Array,
			axis:Vector3, sides:=6, depth:=1., light:=0.) -> void:
		for i in path.size():
			var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
			var side := tangent.cross(axis).normalized()
			var normal := side.cross(tangent)
			for j in sides:
				var a := TAU*j/sides
				var p := path[i]+(side*cos(a)+normal*sin(a)*depth)*radii[i]
				var v := point(p,palette[mini(i,palette.size()-1)],0.,light)
				if i:
					var w := v+1 if j<sides-1 else v+1-sides
					strip(v-sides,w-sides,v,w)
		var end := points.size()-sides
		for j in range(1,sides-1):
			tri(end,end+j,end+j+1)

static var _assets := {}
var _rng := RandomNumberGenerator.new()
var _ready_art := false
static var _lite := false

func build(detailed:=true) -> void:
	if _ready_art:
		return
	_ready_art = true
	var lite := (not detailed or RenderingServer.get_current_rendering_method() == "mobile"
		or "--safe-graphics" in OS.get_cmdline_args() or "--safe-graphics" in OS.get_cmdline_user_args())
	if lite != _lite:
		_assets.clear()
		_lite = lite
	if _assets.is_empty():
		_rng.seed = 131271
		var style := _paint(ENAMEL)
		var haze := _paint(SPINDRIFT)
		var spray := Form.new()
		for side:float in [-1.,1.]:
			var headland := Form.new()
			_headland(headland,spray,side)
			_assets["Pearl" if side<0. else "Sundial"] = headland.bake(style)
		_archipelago(style,spray)
		_banks(style,spray)
		_gardens(style,spray)
		_assets["SeaGlass"] = spray.bake(haze)
	for label:String in _assets:
		var asset:Variant = _assets[label]
		var piece:GeometryInstance3D
		if asset is MultiMesh:
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = asset
			piece = batch
		else:
			var item := MeshInstance3D.new()
			item.mesh = asset
			piece = item
		piece.name = label
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.extra_cull_margin = 5. if label=="LanternShoals" else 1.1
		add_child(piece)

func _paint(code:String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = code
	paint.shader = shader
	return paint

func _batch(label:String, shape:Form, mat:ShaderMaterial, poses:Array[Transform3D]) -> void:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = shape.bake(mat)
	group.instance_count = poses.size()
	for i in poses.size():
		group.set_instance_transform(i,poses[i])
	_assets[label] = group

func _f(low:float,high:float) -> float:
	return _rng.randf_range(low,high)

func _dir(a:float) -> Vector3:
	return Vector3(cos(a),0.,sin(a))

func _pose(p:Vector3, width:float, height:float) -> Transform3D:
	return Transform3D(Basis(Y,_f(0.,TAU)).scaled_local(Vector3(width,height,width)),p)

# Sculpted highlights are kept on the silhouette at both exposure settings.
# Animated parts move in local space, with a different wind phase per tuft.
const ENAMEL := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 pos;
varying vec3 dye;
varying float lustre;
void vertex(){
	vec3 anchor=MODEL_MATRIX[3].xyz;
	vec3 p=VERTEX;
	float t=TIME*1.56+dot(anchor.xz,vec2(.36,.51));
	lustre=UV.y;
	vec3 c=COLOR.rgb;
	if(UV.x>.5){
		lustre=0.;
		if(UV.x<1.5){
			p.xz+=vec2(.063,.031)*UV.y*sin(t+VERTEX.y);
			if(anchor.x>5.0){
				c=mix(c*vec3(1.05,.82,.59)+vec3(.39*c.g,0.,0.),
					vec3(1.,.68,.37),smoothstep(.72,.93,c.b)*.72);
			}
		}else if(UV.x<2.5){
			p.y+=.014*sin(t+2.6*p.z);
		}else{
			// Each small shoal follows a closed ellipse within one reach.
			float phase=UV.y+.45*TIME;
			vec2 heading=normalize(vec2(-1.45*sin(phase),3.7*cos(phase)));
			p.x+=.052*sin(TIME*6.+UV.y+9.*p.z)*smoothstep(.0,.32,p.z);
			p.xz=mat2(vec2(heading.y,-heading.x),-heading)*p.xz;
			p.xz+=vec2((1.45+.32*cos(7.*UV.y))*cos(phase), (3.3+.38*sin(8.*UV.y))*sin(phase));
			c=mix(c,vec3(.09,.39,.39),.37);
		}
	}
	VERTEX=p;
	pos=(MODEL_MATRIX*vec4(p,1.)).xyz;
	dye=pow(c,vec3(2.2));
}
void fragment(){
	vec3 n=normalize(cross(dFdx(pos),dFdy(pos)));
	n=faceforward(n,pos-CAMERA_POSITION_WORLD,n);
	float key=max(0.,dot(n,vec3(.52,.72,.46)));
	float sky=.5+.5*n.y;
	float rim=max(0.,dot(n,vec3(-.69,.36,-.62)));
	vec3 light=vec3(.27,.34,.44)*(.63+.65*sky)+vec3(1.31,1.04,.71)*key+vec3(.31,.44,.55)*rim;
	float wet=smoothstep(-.58,.22,pos.y);
	light=mix(vec3(.32,.68,.77)+.31*light,light,wet);
	ALBEDO=dye*(light+lustre);
}
"""

# Local foam, salt haze and windborne seeds, all in a single transparent
# draw. No screen reads, full-viewport planes or particles over the lanes.
const SPINDRIFT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying vec3 dye;
varying float fade;
void vertex(){
	float t=TIME*.68+UV.y;
	float phase=dot(VERTEX.xz,vec2(.59,.43));
	if(UV.x<.5){
		VERTEX.z+=.076*sin(t+phase);
		VERTEX.x+=.037*cos(1.5*t+phase);
		fade=.43+.31*sin(t*1.6+phase*1.82);
	}else if(UV.x<1.5){
		VERTEX.x+=.85*sin(t*.4);
		VERTEX.y+=.14*cos(phase*.21+t*.46);
		fade=.68+.29*sin(phase*.44+t*.63);
	}else{
		VERTEX+=vec3(.23*sin(t),.27*cos(1.24*t),.17*sin(.9*t));
		fade=.44;
	}
	dye=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	float d=dot(UV2,UV2);
	float soft=1.-smoothstep(.0,1.,d);
	if(UV.x>.5 && UV.x<1.5){
		float swell=sin(11.*UV2.x+TIME*.38+UV.y)*sin(7.*UV2.y-UV.y);
		soft*=.78+.22*swell;
	}
	ALBEDO=dye;
	ALPHA=COLOR.a*fade*soft;
}
"""

# Rings are tilted up to catch the chart camera. A broken nacre crescent
# faces a bronze solar fan, with two distinct silhouettes at the channel ends.
func _arc(s:Form,p:Vector3,axis:Vector3,up:Vector3,r:float,h:float,lo:float,hi:float,
		tone:Color,shine:=0.) -> void:
	var path := PackedVector3Array()
	var widths := PackedFloat32Array()
	var count := ceili((hi-lo)*5.)
	for i in count+1:
		var t := float(i)/count
		var a := lerpf(lo,hi,t)
		path.append(p+(axis*cos(a)+up*sin(a))*r)
		widths.append(h*(1. if hi-lo>6.27 else .08+.92*sin(PI*t)))
	s.sweep(path,widths,[tone],axis.cross(up),6,.81,shine)

func _headland(s:Form,spray:Form,side:float) -> void:
	var moon := side<0.
	var origin := Z*(side*(103.6 if moon else 108.5))
	var right := _dir(.36 if moon else .54)
	var face := right.cross(Y)
	var tilt := (Y-face*.53).normalized()
	var normal := right.cross(tilt)
	var crest := origin+Y*(3.52 if moon else 4.28)
	var opal := SURF if moon else Color("ffac60")
	var metal := Color("78b7a9") if moon else BRASS
	for j:float in [-1.,1.]:
		var root := origin+right*(3.78*j)
		for k in 6:
			var rock := root+_dir(2.4*k)*(.48*k)
			var h := 2.67-.42*k
			s.sweep([rock-Y,rock+Y*h,rock+Y*(h+.2)],[1.27,.91,.68],
				[BASALT,Color("506065"),JADE],Z,7,.89)
		# Swept fins pick up the gold on the bridge lanterns.
		for i in 4:
			var out := right*j
			var foot := root+out*i*.71+face*(.39*i-.66)
			var end := foot+Y*(7.58-.76*i)+out*(i*1.16-1.6)-face*1.41
			var knee := foot.lerp(end,.39)+out*1.43
			var elbow := foot.lerp(end,.73)+out*1.13
			s.sweep([foot-Y,knee,elbow,end],[1.17,.77,.45,.034],
				[BASALT,JADE,metal,SHELL],face,6,.86)
			s.sweep([foot+face*.86,knee+face*.67,elbow+face*.39,end],
				[.21,.13,.087,.013],[BRASS,BRASS,SHELL,opal],face,5,1.,.26)
			s.sweep([end-Y*.18,end+Y*.23,end+Y*.95],[.062,.172,.012],
				[BRASS,opal,SHELL],face,5,1.,.85)
		for i in 12:
			var a := i*2.4
			var ray := _dir(a)
			spray.wisp(root+ray*_f(2.3,3.8)-Y*.50,ray.cross(Y)*1.57,ray*.24,Color(SURF,.28),0.,a)
	for i in 2:
		_arc(s,crest,right,tilt,2.52+i*.4,.089+i*.04,0.,TAU,BRASS,.11)
	if moon:
		_arc(s,crest,right,tilt,1.77,.67,1.69,6.17,SHELL,.29)
		_arc(s,crest+normal*.38,right,tilt,1.78,.13,1.96,5.91,BRASS,.32)
		_arc(s,crest+normal*.46,right,tilt,1.73,.039,2.47,5.41,SURF,1.55)
	else:
		_arc(s,crest,right,tilt,1.34,.14,0.,TAU,BRASS,.24)
	for i in (16 if moon else 24):
		var a := TAU*i/(16. if moon else 24.)
		var d := right*cos(a)+tilt*sin(a)
		var r := 3.48 if moon else (4.39 if i%3==0 else 3.67)
		s.sweep([crest+d*2.44,crest+d*2.94,crest+d*r],[.066,.18,.01],
			[BRASS,metal,SHELL],normal,4,.86,.27)
		if not moon:
			s.sweep([crest+d*1.27,crest+d*1.61,crest+d*2.47],[.073,.143,.024],
				[opal,BRASS,SHELL],normal,4,.66,.54)
	var core := crest+(right+tilt)*.48 if moon else crest
	s.sweep([core-tilt*.98,core-tilt*.39,core+tilt*.18,core+tilt*1.18],
		[.04,.67,.81,.024],[JADE if moon else BRASS,opal,SHELL,opal],normal,9,1.,.86)
	spray.wisp(core+normal*.83,right*2.7,tilt*2.7,Color(opal,.31),1.,0.)
	for i in 21:
		var off := _dir(_f(0.,TAU))*_f(.67,3.57)+Y*_f(-2.,3.)
		spray.wisp(crest+off,right*.084,tilt*.14,Color(SHELL,.93),2.,_f(0.,TAU))

# A few larger groups, with channels of negative space between them. The
# rock formation is built only once and stretched to follow each shelf.
func _archipelago(style:ShaderMaterial,spray:Form) -> void:
	var s := Form.new()
	var poses:Array[Transform3D] = []
	for i in (5 if _lite else 8):
		var a := i*2.4
		var root := _dir(a)*(.18*i)
		var h := (1.-.088*i)*_f(.79,1.29)
		var w := _f(.41,.72)
		var top := root+Y*h+X*h*.32
		var tint := BASALT.lerp(JADE,_f(.16,.51))
		s.sweep([root-Y*.2,root.lerp(top,.59),top,top+Y*.024],
			[w,w*.76,w*.48,w*.32],[Color("162b3b"),BASALT,tint,tint.lightened(.14)],Z,6,.79)
	var shelves := [Vector3(-143,11,26),Vector3(-138,7,-46),Vector3(-164,17,-97),
		Vector3(-106,12,-139),Vector3(-65,8,-153),Vector3(-22,5,-122),
		Vector3(36,12,-142),Vector3(104,8,-128),Vector3(141,16,-65),
		Vector3(160,6,-13),Vector3(138,9,41),Vector3(155,15,84),
		Vector3(90,14,144),Vector3(27,8,131),Vector3(-49,11,139),Vector3(-128,13,121)]
	for shelf:Vector3 in shelves:
		var foot := Vector3(shelf.x,-.74,shelf.z)
		var axis := _dir(_f(0.,PI))
		for j in (3 if _lite else 5):
			var width := _f(6.,9.2)*(1.-.135*j)
			var p := foot+axis*(j*_f(4.2,6.3)*(1. if j%2==0 else -1.))
			p += axis.cross(Y)*_f(-4.2,4.2)
			if absf(p.x)<128. and absf(p.z)<113.:continue
			poses.append(_pose(p,width,shelf.y*(1.-.156*j)))
			for k in (3 if _lite else 5):
				var ray := _dir(k*2.4)
				spray.wisp(p+ray*width*1.25+Y*.28,ray.cross(Y)*width,ray*width*.16,Color(SURF,.23),0.,float(j))
		for j in 3:
			var p := foot+axis*_f(-14.,14.)+Y*_f(1.34,3.85)
			spray.wisp(p,_dir(_f(-.27,.39))*_f(19.,33.),(Z+Y*.24)*_f(9.,14.),Color("70b7c42b"),1.,_f(0.,TAU))
	_batch("DrownedPalisades",s,style,poses)


# Each fish pivots about its spine. The tail has a separate wave travelling
# towards its tips. The six schools never cross the edges of a bridge.
func _fish(s:Form,r:float,hue:Color) -> void:
	var ink := Color("144054")
	var belly := hue.lerp(SURF,.54)
	for j:float in [-1.,1.]:
		var v := s.point(-Z*.28,ink,3.,r)
		s.point(X*(.102*j)-Z*.084,hue,3.,r)
		s.point(-Z*.064+Y*.037,belly,3.,r)
		s.point(X*(.054*j)+Z*.098,ink,3.,r)
		s.point(Z*.227,ink,3.,r)
		s.point(X*(.126*j)+Z*.362,hue,3.,r)
		s.point(Z*.311,belly,3.,r)
		s.point(X*(.18*j)+Z*.082,hue,3.,r)
		s.tri(v,v+1,v+2)
		s.tri(v+1,v+2,v+3)
		s.tri(v+2,v+3,v+4)
		s.tri(v+3,v+5,v+6)
		s.tri(v+1,v+3,v+7)

func _bloom(s:Form,p:Vector3,w:float,tone:Color,kind:float) -> void:
	for i in 7:
		var ray := _dir(i*TAU/7.)
		var edge := ray.cross(Y)*(.245*w)
		var knee := p+(ray*.59+Y*.23)*w
		var tip := p+(ray+Y*(.37+.21*(i%2)))*w
		var v := s.point(p,Color("ed9a51"),kind,.6)
		s.point(knee-edge,tone,kind,.75)
		s.point(knee+edge,tone,kind,.75)
		s.point(tip,tone.lightened(.42),kind,.96)
		s.strip(v,v+1,v+2,v+3)
	var v := s.point(p+Y*w*.62,SHELL,kind,.7)
	for i in 5:
		s.point(p+_dir(i*TAU/5.)*.41*w,BRASS,kind,.6)
		s.tri(v,v+1+i,v+1+(i+1)%5)

func _banks(style:ShaderMaterial,spray:Form) -> void:
	var lilies := Form.new()
	var koi := Form.new()
	var flowers:Array[Transform3D] = []
	var shoal:Array[Transform3D] = []
	for i in (5 if _lite else 7):
		var c := Color("df9264") if i%3==0 else Color("367482")
		_fish(koi,[.04,.26,2.38,4.27,4.59,2.69,5.02][i],c)
	# Rosettes and notched lily leaves close to the tide line.
	for i in 8:
		var p := _dir(i*2.4)*_f(.12,.62)
		p.y = .008*i
		var w := _f(.145,.294)
		var tone := Color("26655b").lerp(Color("71ad63"),_f(.14,.93))
		var v := lilies.point(p,tone.darkened(.29),2.)
		for j in 10:
			var a := i*2.4+j*.61
			lilies.point(p+_dir(a)*w+Y*_f(.008,.045),tone,2.)
			if j:lilies.tri(v,v+j,v+j+1)
		if i==6:
			_bloom(lilies,p+Y*.035,w*.98,Color("ffb9b0"),2.)
	var base := WATER+.042
	for gap:Vector2 in REACHES:
		var mid := (gap.x+gap.y)*.5
		for j:float in [-1.,1.]:
			var frame := Basis(Y,0. if j>0. else PI)
			shoal.append(Transform3D(frame.scaled_local(Vector3(_f(.73,1.22),1.,_f(.76,1.21))),
				Vector3(_f(-.83,.83),base,mid+j*5.25)))
			for i in 3:
				var p := Vector3(j*_f(3.21,4.09),base,gap.x+2.34+i*6.38+_f(.0,4.13))
				flowers.append(_pose(p,_f(.63,1.03),1.))
				if _rng.randf()<.44:
					flowers.append(_pose(p+Vector3(-j*.57,.013,1.06),_f(.44,.67),.92))
			for i in (6 if _lite else 11):
				var p := Vector3(j*_f(.29,4.38),base+.016,_f(gap.x+.7,gap.y-.7))
				var axis := _dir(_f(-.43,.17))
				var length := _f(.12,.49)
				for k in _rng.randi_range(1,3):
					var q := p+Z*(.106*k)+X*(k*.074)
					spray.wisp(q,axis*length/(1.+k*.52),Z*_f(.028,.062),Color("aff9ee78"),0.,p.z)
	_batch("TideLilies",lilies,style,flowers)
	_batch("LanternShoals",koi,style,shoal)

# The staggered fans share a centre vein. Lift just the tip, leaving the
# roots fixed. Deep blue shadows and copper seed heads offset the turf.
func _fan(s:Form,p:Vector3,n:int,height:float,w:float) -> void:
	for i in n:
		var d := _dir(2.4*i)
		var top := _f(.38,1.06)*height
		var edge := d.cross(Y)*w
		var mid := p+d*(top*.29)+Y*(top*.58)
		var tip := p+d*(top*_f(.48,1.26))+Y*top
		var c := Color("24625b").lerp(Color("91ab48"),_f(.07,.87))
		var v := s.point(p,Color("213b35"),1.,0.)
		s.point(mid-edge,c.darkened(.22),1.,.51)
		s.point(mid+Y*w*.61,c,1.,.51)
		s.point(mid+edge,c.darkened(.09),1.,.51)
		s.point(tip,c.lightened(.29),1.,1.)
		s.tri(v,v+1,v+2)
		s.tri(v,v+2,v+3)
		s.tri(v+1,v+2,v+4)
		s.tri(v+2,v+3,v+4)

func _gardens(style:ShaderMaterial,spray:Form) -> void:
	var bank := Form.new()
	var herbs := Form.new()
	var reeds:Array[Transform3D] = []
	var clusters:Array[Transform3D] = []
	for i in (1 if _lite else 2):
		var offset := _dir(2.4*i)*i*.196
		_fan(bank,offset,6,.95-i*.14,.054)
		_fan(herbs,offset,6,.54-i*.09,.08)
		var top := offset+Y*_f(.29,.57)
		herbs.sweep([offset,top],[.014,.009],[JADE,Color("99af5e")],Z,3)
		_bloom(herbs,top,.137-i*.023,Color("689cd2") if i else Color("f6ce96"),1.)
	for sign_x:float in [-1.,1.]:
		for gap:Vector2 in REACHES:
			for i in 8:
				var p := Vector3(sign_x*_f(4.44,4.77),WATER-.068,lerpf(gap.x+1.6,gap.y-1.6,i/7.)+_f(-.63,.63))
				reeds.append(_pose(p,_f(.47,.87),_f(.78,1.43)))
		for sign_z:float in [-1.,1.]:
			for bed:Vector4 in GROVES:
				var mid := Vector3(sign_x*bed.x,0.,sign_z*bed.y)
				for edge in 4:
					var d := _dir(edge*PI*.5)
					var across := d.cross(Y)
					var span := bed.w if edge%2==0 else bed.z
					var wall := bed.z if edge%2==0 else bed.w
					for i in (3 if _lite else 4):
						var p := mid+d*(wall-.16)+across*(_f(-.9,.9)*span)
						for k in _rng.randi_range(2,3):
							var q := p+across*_f(-1.11,1.11)+d*_f(-.34,.47)
							clusters.append(_pose(q,_f(.67,1.38),_f(.47,1.23)))
					for i in (2 if _lite else 5):
						var p := mid+d*_f(1.9,wall-.5)+across*_f(-span,span)+Y*_f(.9,3.8)
						var r := _f(.037,.081)
						spray.wisp(p,X*r,(Z*.68+Y)*r,Color("ffe7a7ef"),2.,_f(0.,TAU))
			# Outside the parapets the water is shallow enough for reed beds.
			for i in (14 if _lite else 20):
				var p := Vector3(sign_x*_f(112.92,113.86),WATER-.067,sign_z*_f(1.2,95.))
				var q := Vector3(sign_x*_f(6.,111.),WATER-.068,sign_z*_f(96.74,97.63))
				for k in _rng.randi_range(2,3):
					reeds.append(_pose(p+Z*_f(-1.33,1.33),_f(.64,1.26),_f(.78,1.63)))
					reeds.append(_pose(q+X*_f(-1.21,1.21),_f(.64,1.26),_f(.78,1.63)))
	_batch("SaltGrass",bank,style,reeds)
	_batch("SeaAsters",herbs,style,clusters)
