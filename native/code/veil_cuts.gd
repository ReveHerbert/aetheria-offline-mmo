extends RefCounted

# A sweep is a pair of curved edges, a stitch is a straight, folded ribbon.
# The spell clock lives in magic.advance, so pause also stops every spark.
const GHOST:=Color("3bf3be")
const PORCELAIN:=Color("d9fff3")
const GOLD:=Color("ffb64c")
const INDIGO:=Color("966bff")
const ORCHID:=Color("f488df")
const PEACH:=Color("ffc47a")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const Z:=Vector3.BACK
static var _cache:={}
static var _finish:ShaderMaterial
var _tool:=SurfaceTool.new()
var _count:=0

static func cast(g,silkblade:bool,slot:int,source:Vector3,dest:Vector3)->void:
	if slot not in range(1,6) or not source.is_finite() or not dest.is_finite():return
	var delta:Vector3=dest-source
	var forward:=delta.slide(U).normalized()
	if forward.is_zero_approx():forward=Z
	var key:=slot+10*int(silkblade)
	if not _cache.has(key):
		var maker:=new()
		_cache[key]=maker._build(silkblade,slot)
	var mark:=MeshInstance3D.new()
	mark.name=("NightSilk" if silkblade else "Soulwake")+str(slot)
	mark.mesh=_cache[key]
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	mark.transform=Transform3D(Basis(U.cross(forward),U,forward),dest)
	var hand:=mark.basis.inverse()*(source+U*1.41-dest)
	mark.custom_aabb=AABB(Vector3(-7,-3,-7),Vector3(14,12,14)).expand(hand).grow(.8)
	mark.set_instance_shader_parameter("hand",hand)
	g.magic.add_child(mark)
	var duration:float=[0.,.37,.78,.62,.86,1.26][slot]
	g.magic.flashes.append({"node":mark,"left":duration,"max":duration,"floor_flash":true})

func _point(p:Vector3,t:float,signum:float,kind:int,delay:float,tone:Color):
	_tool.set_uv(Vector2(t,signum))
	_tool.set_uv2(Vector2(kind,delay))
	_tool.set_color(tone)
	_tool.add_vertex(p)
	_count+=1

func _join():
	for d in [-4,-3,-1,-4,-1,-2]:_tool.add_index(_count+d)

func _sweep(r:float,w:float,y:float,turn:float,tilt:float,sweep:float,delay:float,ink:Color):
	for step in 41:
		var t:=step/40.
		var a:=turn+sweep*t
		var axis:=Vector3(cos(a),0,sin(a)).rotated(R,tilt)
		var edge:=w*pow(maxf(0.,sin(PI*t)),.7)
		for s:float in [-1.,1.]:
			_point(U*y+axis*(r+s*edge),t,s,0,delay,ink)
		if step:_join()

func _stitch(a:Vector3,b:Vector3,w:float,delay:float,ink:Color,kind:=1):
	var axis:=(b-a).normalized()
	var normal:=axis.cross(Z).normalized()
	if normal.length_squared()<.2:normal=U
	for i in 9:
		var t:=i/8.
		var p:=a.lerp(b,t)
		var fold:=normal.rotated(axis,.32*sin(PI*t))
		for s:float in [-1.,1.]:
			_point(p+fold*(s*w*sin(PI*t)),t,s,kind,delay,ink)
		if i:_join()

func _build(silkblade:bool,slot:int)->ArrayMesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size:float=[0.,1.05,1.85,2.38,2.52,4.27][slot]
	var ink:=INDIGO if silkblade else GHOST
	var glow:=PEACH if silkblade else GOLD
	# A filament joins the casting hand to the victim without delaying the hit.
	for k in 2:
		_stitch(R*(k-.5)*.12,U*1.15,.048-k*.023,.0,ink if k else glow,2)
	if silkblade:
		# Needle, tightening knot, crossed silks, fan, then a wheel of blades.
		var n:int=[0,1,4,2,7,12][slot]
		for i in n:
			var a:float=-.76 if slot==1 else (-.96+i*.32 if slot==4 else i*(PI*.5 if slot==3 else TAU/n)+.76)
			var radial:=Vector3(cos(a),sin(a),.28*sin(3.*a)).normalized()
			if slot in [2,5]:radial=Vector3(cos(a),.25*sin(a*2.),sin(a))
			var origin:=U*(1.85 if slot==3 else 1.04)-Z*(1.6 if slot==3 else .25)
			var start:=origin-radial*size*(.16 if slot in [2,4,5] else 1.)
			var end:=origin+radial*size*1.12
			var delay:=.03+i*.018
			_stitch(start,end,.18 if slot!=3 else .29,delay,ink)
			_stitch(start+U*.05,end,.053,delay,PEACH if i%2 else ORCHID)
		if slot in [2,5]:
			for i in 3:_sweep(size*.78,.092,1.02,i*TAU/3.,.24,1.64,.06,ORCHID)
		if slot==5:
			# Crossing slashes in front of the target stay readable on large creatures.
			for i in 8:
				var side:=1. if i%2 else -1.
				var a:=Vector3(side*(4.85-.24*i),.32+.21*i,-.3-.18*i)
				var b:=Vector3(-side*(1.38-.12*i),4.4-.19*i,-1.92)
				_stitch(a,b,.18,.015+.029*i,INDIGO)
				_stitch(a+U*.1,b,.039,.037+.029*i,ORCHID if i<4 else PEACH)
			for i in 5:
				var p:=Vector3(cos(i*2.4),0,sin(i*2.4))*2.82
				_stitch(p,p+Vector3(.92,3.9,.45),.12,.08+i*.035,PEACH)
	else:
		# The fifth swing draws the ribs of a high lantern over the target.
		var n:int=[0,1,3,2,4,6][slot]
		for i in n:
			var turn:=i*TAU/n-1.6
			var y:=1.25+i*.42 if slot in [2,5] else 1.63
			var slope:float=[0.,.84,.12,.43,.68,.24][slot]*(-1. if i%2 else 1.)
			var radius:=size*(1.-i*.085)
			var delay:=.065*i
			_sweep(radius,.21+.045*slot,y,turn,slope,4.87,delay,GHOST)
			_sweep(radius+.12,.045,y+.08,turn,slope,4.08,delay,PORCELAIN if i%2==0 else GOLD)
		if slot==4 or slot==5:
			for i in 6:
				var p:=Vector3(cos(i*PI/3.),0,sin(i*PI/3.))*size*.62
				_stitch(p+U*.22,p*.45+U*(4.4 if slot==5 else 2.85),.084,i*.026,GOLD)
			if slot==5:
				for i in 7:
					var a:=PI*(1.03+.94*i/6.)
					var p:=Vector3(cos(a),0,sin(a))*3.81
					var apex:=p*.91+U*(2.5+.7*sin(a*5.))
					_stitch(p,apex,.205,.03+.035*i,GHOST)
					_stitch(p+U*.5,apex,.049,.05+.035*i,GOLD)
					_stitch(apex-U*.24,apex+U*.37,.075,.09+.035*i,PORCELAIN,3)
			_stitch(U*.03,U*(6. if slot==5 else 3.2),.42,.09,PORCELAIN)
	# Sparks rise on separate curves, with no free-running time or lights.
	for i in 5+slot*4:
		var a:=float(i)*2.39996
		var p:=Vector3(cos(a),0,sin(a))*size*(.52+.08*(i%7))+U*(.22+.24*(i%6))
		_stitch(p,p+U*(.11+.048*(i%4)),.033+.01*(i%3),.032*(i%8),ink if i%2 else glow,3)
	if not _finish:
		var shader:=Shader.new()
		shader.code=LIGHT
		_finish=ShaderMaterial.new()
		_finish.shader=shader
	_tool.set_material(_finish)
	return _tool.commit()

const LIGHT:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
instance uniform float elapsed=0.0;
instance uniform vec3 hand=vec3(0.0);
varying float strength;
void vertex(){
	float t=clamp((elapsed-UV2.y)/(1.0-UV2.y),0.0,1.0);
	float age=1.0-pow(1.0-t,3.0);
	float blade=step(0.5,UV2.x);
	float a=(1.0-blade)*(age-0.64)*1.32;
	VERTEX.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xz;
	if(UV2.x>2.5){
		VERTEX.y+=t*t*1.75;
		VERTEX.xz*=1.0+t*.24;
	}else if(UV2.x>1.5){
		VERTEX+=hand*(1.0-UV.x);
	}else{
		VERTEX.xz*=.67+age*.49;
		VERTEX.y+=.21*t;
	}
	strength=smoothstep(-.032,.04,elapsed-UV2.y)*(1.0-smoothstep(.22,1.,t));
	if(UV2.x>1.5 && UV2.x<2.5)strength*=1.0-smoothstep(.1,.38,t);
	strength*=1.0-smoothstep(.12+age*1.1,.4+age*1.1,UV.x);
}
void fragment(){
	float edge=abs(UV.y);
	float line=1.0-smoothstep(.04,.31,edge);
	float glow=1.0-smoothstep(.0,1.,edge);
	ALBEDO=COLOR.rgb*(.54+glow*1.26)+vec3(.69,.76,.76)*line;
	ALPHA=strength*(.74*glow+.26*line);
}
"""
