extends RefCounted

# A single indexed draw per spell. The hand, projectile and sky share the
# same clock as the combat effects, including pauses and room cleanup.
const LIFE:=[.48,1.08,1.16,1.46,1.62]
const LIMIT:=9
const ICE:=Color("8ce2ff")
const STAR:=Color("fff2cc")
const DAWN:=Color("ffb96a")
const AMETHYST:=Color("aa83ff")
const AZURE:=Color("5072e5")
const JADE:=Color("5af4cb")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
static var _cache:={}
static var _finish:ShaderMaterial
var _pen:=SurfaceTool.new()
var _index:=0

static func cast(g,slot:int,source:Vector3,dest:Vector3)->void:
	if slot<1 or slot>5 or not source.is_finite() or not dest.is_finite():return
	var host=g.magic
	var busy:=0
	for mark in host.flashes:
		if mark.has("astral"):busy+=1
	if busy>=LIMIT:return
	var hand:=source+U*1.41
	var delta:=dest-hand
	var flat:=delta.slide(U)
	var length:=flat.length()
	if length>70.:return
	var forward:=flat.normalized() if length>.01 else Z
	if not _cache.has(slot):
		var maker:=new()
		_cache[slot]=maker._build(slot)
	var node:=MeshInstance3D.new()
	node.name="AstralSpell%d"%slot
	node.mesh=_cache[slot]
	node.transform=Transform3D(Basis(U.cross(forward),U,forward),hand)
	node.custom_aabb=AABB(Vector3(-7.,minf(0.,delta.y)-2.,-9.),Vector3(14.,absf(delta.y)+16.,length+16.))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.set_instance_shader_parameter("flight",Vector4(length,delta.y,slot,1./(1.+.17*busy)))
	var life:float=LIFE[slot-1]
	host.add_child(node)
	host.flashes.append({"node":node,"left":life,"max":life,"floor_flash":true,"astral":slot})

func _vertex(p:Vector3,uv:Vector2,kind:int,seed_value:float,tone:Color)->void:
	_pen.set_uv(uv)
	_pen.set_uv2(Vector2(kind,seed_value))
	_pen.set_color(tone)
	_pen.add_vertex(p)
	_index+=1

func _join()->void:
	for k in [-4,-3,-1,-4,-1,-2]:_pen.add_index(_index+k)

func _sky(p:Vector3,kind:int,size:float,tone:Color)->void:
	for y:float in [-1.,1.]:
		for x:float in [-1.,1.]:_vertex(p,Vector2(x,y),kind,size,tone)
	_join()

# Ribbons with a sharp white central thread and a feathered envelope.
func _orbit(radius:float,width:float,lift:float,tilt:float,phase:float,sweep:float,spiral:float,kind:int,direction:float,hue:Color)->void:
	var steps:=maxi(8,ceili(11.*sweep))
	for j in steps+1:
		var t:=float(j)/steps
		var a:=phase+t*sweep
		var radial:=Vector3(cos(a),0.,sin(a)).rotated(X,tilt)
		var edge:=width*(.23+.77*sin(PI*t))
		for side:float in [-1.,1.]:
			var p:=radial*(radius+t*spiral+edge*side)+U*lift
			_vertex(p,Vector2(t,side),kind,direction,hue.lerp(STAR,.18*t))
		if j:_join()

func _beam(kind:int,turn:float,width:float,hue:Color)->void:
	for j in 35:
		var t:=j/34.
		var angle:=turn+t*TAU*(1.9 if kind==1 else 1.14)
		var axis:=Vector3(cos(angle),sin(angle),0.)
		var separation:=.0 if turn<0. else sin(t*PI)*(.176 if kind==1 else .27)
		if turn<0.:axis=X if turn== -1. else U
		for side:float in [-1.,1.]:
			_vertex(axis*(separation+width*side),Vector2(t,side),kind,turn,hue)
		if j:_join()

func _build(slot:int)->ArrayMesh:
	if not _finish:
		var shader:=Shader.new()
		shader.code=SKY
		_finish=ShaderMaterial.new()
		_finish.shader=shader
		_finish.render_priority=1
	_pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pen.set_material(_finish)
	# A broken sextant fans out from the casting hand.
	for j in 6:_orbit(.382,.028,0.,PI*.5,j*TAU/6.,.84,.045,0,1.,ICE if j%2 else STAR)
	match slot:
		1:
			_beam(1,-1.,.092,ICE)
			_beam(1,-2.,.092,STAR)
			for j in 3:_beam(1,j*TAU/3.,.039,AMETHYST if j==0 else ICE)
			_sky(U*.966,3,.616,STAR)
			_orbit(.47,.08,.91,.76,0.,TAU,.0,2,1.,ICE)
		2:
			# Spirals fall inwards while a tilted ring closes over the well.
			for j in 5:
				_orbit(.18,.139,.11+.021*j,0.,j*TAU/5.,4.51,2.52,4,-1.,AMETHYST if j%2 else AZURE)
			_orbit(1.09,.056,.71,.52,0.,TAU,0.,4,1.,ICE)
			_sky(U*.66,5,.67,AMETHYST)
		3:
			_beam(6,-1.,.41,DAWN)
			_beam(6,-2.,.34,STAR)
			for j in 4:_beam(6,j*TAU/4.,.106,AMETHYST if j%2 else DAWN)
			_sky(Vector3.ZERO,7,.556,DAWN)
			for j in 3:_orbit(.89+j*.78,.102,.107+j*.035,0.,j*TAU/3.,5.72,.39,2,1.,DAWN if j%2 else ICE)
			_sky(U*.42,3,1.25,STAR)
		4:
			# Three orbital planes, each with a gas giant and two satellites.
			for j in 3:
				var r:=.86+j*.616
				var tilt:float=[-.62,.475,-.26][j]
				var hue:Color=[JADE,DAWN,AMETHYST][j]
				_orbit(r,.046,1.21,tilt,0.,TAU,0.,8+j,0.,hue)
				for k in 3:
					var a:=j*TAU/3.+k*.382
					var p:=Vector3(cos(a),0.,sin(a)).rotated(X,tilt)*r+U*1.21
					_sky(p,11+j,.32+.051*j if not k else .067+.028*k,hue if not k else STAR)
			_sky(U*1.21,3,.848,STAR)
		5:
			# A dark photosphere with an incandescent rim and a torn corona.
			_sky(U*1.32,5,1.23,DAWN)
			for j in 13:
				var a:=j*TAU/13.
				_orbit(.69,.139,1.32,.66*sin(3.*a),a,1.521,1.07+.58*sin(a*5.),2,1.,DAWN if j%2 else AMETHYST)
			for j in 2:
				_orbit(3.62+.49*j,.093,.149,.0,.0,TAU,0.,2,1.,ICE if j else STAR)
	var total:int=[7,23,29,25,48][slot-1]
	for j in total:
		var a:=j*2.39996
		var r:float=(.36+.64*(j+.5)/total)*[.88,2.31,2.64,2.43,3.8][slot-1]
		_sky(Vector3(r*cos(a),.28+1.29*absf(sin(a*4.)),r*sin(a)),14,.078+.096*absf(cos(j*1.64)),STAR if j%3==0 else ICE)
	return _pen.commit()

const SKY:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
uniform vec3 starlight : source_color = vec3(.82,.93,1.);
instance uniform vec4 flight=vec4(4.,-1.41,1.,1.);
instance uniform float elapsed=0.;
varying float strength;
varying float age;
vec2 spin(vec2 p,float a){
	float s=sin(a);
	float c=cos(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
void vertex(){
	float t=elapsed;
	float k=UV2.x;
	float slot=flight.z;
	float delay=slot==3. ? .312 : (slot==1. ? .213 : .081);
	age=clamp((t-delay)/(1.-delay),0.,1.);
	float open=smoothstep(.0,.24,age);
	float life=smoothstep(.0,.058,age)*(1.-smoothstep(.46,1.,age));
	vec3 stop=vec3(0.,flight.y,flight.x);
	vec3 p=VERTEX;
	vec2 offset=vec2(0.);
	strength=life;
	if(k<.5){
		p.xy=spin(p.xy,t*2.6)*(.62+1.23*t);
		p.z=.37;
		strength=1.-smoothstep(.0,.37,t);
	}else if(k<1.5){
		float passed=t-delay*UV.x;
		p.xy=spin(p.xy,7.*t);
		p+=(stop+vec3(0.,.966,0.))*UV.x;
		p.z+=.82*pow(UV.x,8.);
		strength=smoothstep(-.046,.01,passed)*(1.-smoothstep(.014,.56,passed))*smoothstep(.0,.37,flight.x);
	}else if(k<2.5){
		float spread=.14+.9*(1.-pow(1.-age,4.));
		p.xz=spin(p.xz,age*1.41)*spread;
		p+=stop;
	}else if(k<3.5){
		p+=stop;
		offset=spin(UV,.54*age)*UV2.y*(.44+open);
	}else if(k<4.5){
		p.xz=spin(p.xz,UV2.y*age*4.82)*(1.-.81*age);
		p.y+=.21*age;
		p+=stop;
	}else if(k<5.5){
		p+=stop;
		offset=UV*UV2.y*(.28+open*.82)*(1.-.55*smoothstep(.71,1.,age));
	}else if(k<7.5){
		float t0=clamp(t/delay,0.,1.);
		float tail=k<6.5 ? UV.x*.74 : 0.;
		float d=1.-t0+tail;
		p+=stop+vec3(3.3*d,.48+8.1*d,-4.58*d);
		strength=(1.-smoothstep(delay,delay+.095,t))*(1.-smoothstep(.0,1.,tail*1.35));
		if(k>6.5)offset=UV*UV2.y;
	}else if(k<13.5){
		float j=mod(k-8.,3.);
		float tilt=j<.5 ? -.62 : (j<1.5 ? .475 : -.26);
		p.y-=1.21;
		p.yz=spin(p.yz,-tilt);
		p.xz=spin(p.xz,age*(5.2-j*1.05));
		p.yz=spin(p.yz,tilt);
		p*=.26+.74*open;
		p.y+=1.21;
		p+=stop;
		if(k>10.5)offset=UV*UV2.y*(.41+.59*open);
	}else{
		float seed=VERTEX.y*6.37+UV2.y*13.;
		float size=slot==2. ? 1.-age : .19+.92*open;
		p.xz=spin(p.xz,slot==2. ? -4.8*age : age)*size;
		p.y+=2.2*age-1.76*age*age;
		p+=stop;
		offset=spin(UV,seed+age)*UV2.y;
		strength*=.63+.37*sin(19.*age+seed);
	}
	vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
	eye.xy+=offset;
	strength*=flight.w*smoothstep(.48,1.44,-eye.z);
	POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
	float k=UV2.x;
	vec3 col=COLOR.rgb;
	float r=length(UV);
	float a=1.;
	if(abs(k-5.)<.5){
		float theta=atan(UV.y,UV.x+.00001);
		float rim=abs(r-.576-.013*sin(theta*9.+age*13.));
		float heat=exp(-19.*rim)*(.87+.22*sin(17.*theta+age*18.));
		col=vec3(.006,.002,.023)+3.36*col*heat+vec3(.78,.46,1.)*exp(-67.*rim);
		a=1.-smoothstep(.57,1.,r);
	}else if(k>10.5 && k<13.5){
		vec3 n=vec3(UV,sqrt(max(.0,1.-r*r)));
		float band=sin(21.*n.y+sin(n.x*3.+age*7.)+.64*sin(n.y*13.));
		float diffuse=max(0.,dot(n,normalize(vec3(-.69,.55,.44))));
		col=col*(.14+diffuse*(1.18+.28*band))+vec3(.45,.69,1.)*pow(1.-n.z,3.);
		a=1.-smoothstep(.91,1.,r);
	}else if(abs(k-3.)<.5 || abs(k-7.)<.5 || k>13.5){
		float ray=exp(-31.*min(abs(UV.x),abs(UV.y)));
		a=(ray+exp(-5.*r))*(1.-smoothstep(.1,1.,r));
		if(abs(k-7.)<.5)a=max(a,1.-smoothstep(.46,.93,r));
		col=col*2.51+vec3(1.)*exp(-5.*r);
	}else{
		float w=abs(UV.y);
		a=1.-smoothstep(.0,1.,w);
		col=col*(1.63+.77*a)+starlight*exp(-8.*w);
	}
	ALBEDO=col;
	ALPHA=clamp(a*strength,0.,1.);
}
"""
