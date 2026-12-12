extends RefCounted

# A single shared surface for each apparition. Its only animation clock is
# Magic's countdown, so pausing and arriving in a new room need no hooks.
const Form = preload("res://code/legend_form.gd")
const UP := Vector3.UP
const ICE := Color("#6dbfff")
const PEARL := Color("#cdfff9")
const HONEY := Color("#ffde83")
const MOSS := Color("#48b684")
const MINT := Color("#adffc8")
static var _forms := {}
static var _finish: ShaderMaterial
const LIGHT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
instance uniform vec4 beat = vec4(0.);
varying float light;
varying float opacity;

void vertex() {
	float t = max(0., beat.x);
	float k = UV2.x;
	float root = VERTEX.y;
	float rise = smoothstep(0.,beat.z,t);
	float opening = smoothstep(0.,.11,t);
	float veil = 1.-smoothstep(.0,.68,1.-beat.y);
	float glow = sin(root*5.-t*6. + VERTEX.x);
	float alpha = .78;
	light = .78+.23*NORMAL.y+.19*glow;
	if(beat.w<.5) {
		// Twisting wood emerges before the leaves and drifting samaras.
		float fall = 1.-veil;
		float sap = smoothstep(0.,.34, t-.07*root);
		VERTEX.y *= rise;
		VERTEX.xz *= .4+.6*sap;
		VERTEX.x += .045*root*sin(2.6*t+VERTEX.z*.8);
		if(k>.5 && k<1.5) {
			VERTEX.y += .10*UV.y*sin(4.*t+VERTEX.x*2.)*rise;
			alpha = .63*sap;
			light += UV.y*.67;
		}
		if(k>3.5) {
			float s = fract(.43*t+COLOR.b*7.);
			VERTEX.y -= 1.64*s*rise;
			VERTEX.xz += vec2(.31*sin(s*7.+COLOR.r),.28*s);
			alpha = sin(3.14159*s)*sap;
		}
		VERTEX.y += fall*fall*.32;
	} else if(beat.w<1.5) {
		VERTEX.y *= rise;
		VERTEX.xz *= .56+.44*rise;
		light += UV.y*.73;
		alpha = .46;
	} else {
		// Wing spars and pleated sails share the same banking motion.
		float span = max(0.,abs(VERTEX.x)-.17);
		VERTEX.y += span*(.15+.34*cos(t*5.6));
		VERTEX.x *= .55+.45*rise;
		if(k>1.5 && k<2.5) {
			alpha = .21+.12*cos(UV.x*6.283);
			light += .4*UV.y;
		} else { light += .25; }
	}
	if(k>2.5) light += 1.24;
	opacity = opening*veil*alpha;
}
void fragment(){
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),2.);
	ALBEDO = pow(COLOR.rgb,vec3(2.2)) * (light+.38*rim);
	ALPHA = opacity;
}
"""

class Vision extends MeshInstance3D:
	var record: Dictionary
	var wait := 0.
	var variant := 0.
	var flight := Vector3.ZERO
	var origin := Vector3.ZERO
	var clock := -1.
	func _process(_delta:float) -> void:
		var age:float = record.max-record.left
		if clock == age: return
		clock = age
		var t := age-wait
		visible = t > 0.
		if not visible:return
		var opening := .55 if variant==0. else .26
		set_instance_shader_parameter("beat", Vector4(t,clampf(record.left/.58,0.,1.),opening,variant))
		if variant==2.:
			position = origin + flight*smoothstep(.04,1.51,t) + Vector3.UP*(.88*sin(t*1.98))
		elif variant==1.:
			rotation.y = .46*t

static func cast(g,aspect:int,slot:int,source:Vector3,dest:Vector3)->void:
	if aspect not in [1,2] or slot not in [2,4,5]:return
	if not source.is_finite() or not dest.is_finite():return
	var life:float = {2:.82,4:3.8,5:1.64}[slot] if aspect==1 else {2:4.5,4:6.,5:3.2}[slot]
	var root:Node3D = g.magic.group(life)
	var record:Dictionary = g.magic.flashes.back()
	if slot==4 or aspect==2 and slot==2:
		record.summoned=slot
	if aspect==1:
		if slot==5:
			var bird := _place(root,record,2,source+UP*1.37,1.)
			bird.flight = dest-source
			var axis := bird.flight.slide(UP)
			bird.rotation.y = atan2(axis.x,axis.z) if axis.length_squared()>.0001 else PI
		else:
			_place(root,record,1,source if slot==4 else dest,1. if slot==4 else .71)
	elif slot==5:
		for i in 5:
			var a := (i-2)*.86
			var p := dest + Vector3(sin(a),0,-cos(a))*1.68
			var tree := _place(root,record,0,p,1.19-absf(i-2)*.15)
			tree.rotation.y = -a + i*.27
			tree.wait = .095*i
	else:
		var tree := _place(root,record,0,source+Vector3.FORWARD*.75 if slot==4 else dest,1. if slot==4 else .91)
		tree.rotation.y = -.72 if slot==4 else 1.1

static func _place(parent:Node3D,record:Dictionary,style:int,p:Vector3,size:float)->Vision:
	if not _forms.has(style):
		if not _finish:
			_finish = ShaderMaterial.new()
			_finish.shader = Shader.new()
			_finish.shader.code = LIGHT
		var f := Form.new()
		match style:
			0: _tree(f)
			1: _ward(f)
			2: _wyvern(f)
		_forms[style] = f.finish().body[0]
	var v := Vision.new()
	v.record = record
	v.variant = style
	v.origin = p
	v.position = p
	v.scale = Vector3.ONE*size
	v.mesh = _forms[style]
	v.material_override = _finish
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	v.extra_cull_margin = 1.7
	v.visible = false
	parent.add_child(v)
	return v

static func _ward(f:Form)->void:
	f.ring(UP*.055,UP,1.02,.022,PEARL,3)
	for i in 12:
		var a := TAU*i/12.
		var r := Vector3(sin(a),0,cos(a))
		var s := UP.cross(r)
		var h := 1.23 if i%3==0 else .69
		var p := r*.92 + UP*.055
		f.gem(p,r*1.14+UP*h+s*.26,.15,ICE)
		f.blade(p,r*1.29+s*.25+UP*.51,r*.81+s*.58+UP*(h+.16),.083,PEARL,1,r)
		f.gem(p-s*.125,r*1.31-s*.14+UP*h*.48,.062,PEARL,3)
		f.gem(r*1.06+UP*(h+.12),r*1.08+UP*(h+.25),.027,PEARL,3)

static func _spray(f:Form,bud:Vector3,d:Vector3,tip:Vector3,col:Color)->void:
	# Doubled by the two-sided material. A pale midrib folds each blade.
	var flank := UP.cross(d).normalized()
	var stem := f.point(bud,UP,Vector2(.5,0),col,1)
	var rest := bud.lerp(tip,.39) + UP*.13
	f.point(rest-.1*flank,UP-flank,Vector2(0,.39),col,1)
	f.point(rest+UP*.04,UP,Vector2(.5,.39),col.lightened(.32),1)
	f.point(rest+.1*flank,UP+flank,Vector2(1,.39),col,1)
	f.point(tip,UP+d,Vector2(.5,1),col.lightened(.14),1)
	for i in [1,2]:
		f.tri(stem,stem+i,stem+i+1)
		f.tri(stem+4,stem+i+1,stem+i)

static func _seed(f:Form,p:Vector3,col:Color,kind:int)->void:
	# Constant tint across the kernel also synchronizes its drift phase.
	var k := f.point(p,UP,Vector2.ZERO,col,kind)
	f.point(p-UP*.11,-UP,Vector2.ONE,col,kind)
	for r in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		f.point(p-UP*.041+r*.027,r,Vector2(.5,.5),col,kind)
	for j in 4:
		var a := k+2+j
		var b := k+2+(j+1)%4
		f.tri(k,a,b)
		f.tri(k+1,b,a)

static func _tree(f:Form)->void:
	var bark := Color("#609585")
	var foot := UP*.04
	var bend := Vector3(-.14,.77,.08)
	var knot := Vector3(.13,1.56,-.1)
	var heart := Vector3(-.12,2.14,.12)
	var spire := Vector3(.08,2.78,.23)
	f.tube([foot,bend,knot,heart,spire],[.25,.126,.112,.071,.01],bark,0,9)
	for i in 7:
		var a := i*2.399
		var r := Vector3(sin(a),0,cos(a))
		var s := UP.cross(r)
		var end := foot + r*(1.15+.22*sin(a*3.))
		f.tube([bend,foot+r*.31+UP*.11,foot+r*.71+s*.14,end],[.078,.135,.048,.004],bark,0,5)
		f.tube([end,foot+r*.69+s*.14+UP*.052,foot+r*.31+UP*.229,bend+r*.11,knot-s*.098,heart+r*.05],
			[.003,.014,.026,.017,.013,.002],MINT if i%2 else HONEY,3,4)
		var base := knot.lerp(heart,i/7.)
		var elbow := base+r*.43+UP*.24-s*.15
		var perch := base+r*(.9+.16*sin(a*3.))+UP*.48
		var top := perch + r*.08+UP*(.34+.16*sin(a))
		f.tube([base,elbow,perch,top],[.087,.058,.033,.005],bark,0,6)
		var fork := elbow + s*.32 + r*.14 + UP*.39
		f.tube([elbow,fork],[.048,.008],MOSS,0,5)
		# Asymmetric sprays like a windswept willow, each with a lit catkin.
		for j in 3:
			var bud:Vector3 = [top,fork,perch][j]
			for k in 4:
				var yaw := 1.65*k+j*1.1+a
				var d := Vector3(cos(yaw),0,sin(yaw))
				var tip := bud + d*(.3+.11*cos(yaw*4.)) + UP*(.19-j*.18+.13*sin(yaw))
				_spray(f,bud,d,tip,MOSS.lerp(MINT,.16+.15*k))
			_seed(f,bud,HONEY,3)
			_seed(f,bud-UP*.11,HONEY.lerp(MINT,(i*3+j)/21.),4)
	for k in 6:
		var d := Vector3(cos(k),.5,sin(k))
		f.blade(spire,spire+UP*.36+d*.2,spire+d*.43,.14,MINT,1)

static func _wyvern(f:Form)->void:
	var blue := Color("#4c91c5")
	var snout := Vector3(0,.19,1.47)
	var neck := Vector3(0,.22,.93)
	var chest := Vector3(0,.0,.22)
	f.tube([Vector3(-.54,.21,-2.16),Vector3(-.26,.08,-1.7),Vector3(.1,-.12,-1.02),Vector3(0,-.06,-.55),chest,Vector3(0,.13,.62),neck,snout],
		[.005,.046,.078,.147,.249,.14,.123,.065],blue,0,9)
	f.ball(neck+Vector3.BACK*.2,Vector3(.172,.14,.222),ICE,0,Vector3.ZERO,10)
	for i in 10:
		var base := Vector3(0,.089+.021*i,-.69+.173*i)
		f.blade(base,base+Vector3(0,.13,-.06),base+Vector3(0,.19,-.2),.052,PEARL,0,Vector3.RIGHT)
	for s in [-1.,1.]:
		var side := Vector3(s,0,0)
		var brow := neck+side*.117+Vector3(0,.06,.22)
		f.tube([brow,neck+side*.19+UP*.12,neck+side*.28+Vector3(0,.34,-.34)],[.073,.056,.001],PEARL,3,5)
		f.gem(brow+side*.049-UP*.05,brow+Vector3(.01*s,-.056,.118),.034,PEARL,3)
		var wrist := chest+side*1.17+Vector3(0,.68,.39)
		var elbow := chest+side*.58+Vector3(0,.2,-.26)
		f.tube([chest,elbow,wrist],[.143,.096,.06],ICE,0,7)
		f.gem(wrist,wrist+side*.063+Vector3(0,.24,.14),.064,PEARL,3)
		var tips := [side*2.68+Vector3(0,.79,-.08),side*2.37+Vector3(0,.14,-.94),
			side*1.62+Vector3(0,.01,-1.32),side*.82+Vector3(0,.02,-1.19),Vector3(0,0,-.85),chest,elbow]
		for j in tips.size():
			var a:Vector3 = tips[j]
			f.tube([wrist,a],[.043,.005],PEARL,3,5)
			if j==tips.size()-1:break
			var b:Vector3 = tips[j+1]
			for row in 6:
				var t := .02+.98*row/5.
				for k in 8:
					var v := k/7.
					var p := wrist.lerp(a.lerp(b,v),t)
					p += sin(v*PI)*((wrist-p)*(.16*t) - UP*.133*sin(t*PI))
					var n := (a-wrist).cross(b-wrist).normalized()
					var ix := f.point(p,n,Vector2(v,t),blue.lerp(ICE,t),2)
					if row and k:
						f.tri(ix-9,ix-8,ix)
						f.tri(ix-9,ix,ix-1)
		var thigh := side*.09+Vector3(0,-.08,-.41)
		var heel := thigh+side*.24+Vector3(0,-.26,-.32)
		f.tube([thigh,thigh+side*.16+Vector3(0,-.14,.04),heel,heel+Vector3(0,-.07,-.24)],[.111,.079,.041,.013],ICE,0,6)
