extends RefCounted

# A lit relief around the original hit. Only the player's accepted casts
# own one. The action clock, hit detection, aim and encounter markers stay
# in their respective systems. All geometry is reusable in target space.
enum { BRIAR, FROST, STORM, ARCANE, SURF, FIRE, MEND, ROOTS, HOLY, MIST, BLOOM, RIVER,
	DRAGON, GROVE, ASTRAL, REAPER, SHADOW }
enum { SEAL, SURGE, RIFT, PINION, BRAND, ACANTHUS, ECLIPSE, SOUL, PURE }
enum { PALM, WAKE, FLOOR, WING, SPIRAL, SHARD, DISC, BOLT, CINDER, SHADE, BOUGH, HALO, METEOR, VAULT }
const MATERIAL:=preload("res://code/spell_litany.gdshader")
const DYE:=["1da971","2784df","5943e7","5549dc","049eae","2442fa","26bf89",
	"419823","f29938","16ae99","ac37ab","0774da","357dd5","3c973a","6841ee","10ac90","773cd5"]
const EDGE:=["deff72","a7faff","93dfff","ffde9a","75ffdd","ff9e4c","ffe9a8",
	"ceff83","fff5bc","93ffed","ffbdda","91f8ff","b7faff","ffd176","ffbf67","aaffda","ff81bb"]
const LIFE:=[.47,.88,1.08,1.17,1.54]
# The casting seal is shared, but every discipline leaves its own mark.
const SIGNS:=[ACANTHUS,RIFT,RIFT,SEAL,SURGE,BRAND,PINION,
	ACANTHUS,SEAL,SURGE,PINION,SURGE,PINION,ACANTHUS,ECLIPSE,SOUL,BRAND]
const POWER:=[.4,.78,1.,.89,1.31]
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const LIMIT:=4
static var _cache:={}
static var _ink:ShaderMaterial
var _tool:=SurfaceTool.new()
var _count:=0

class Glimmer extends MeshInstance3D:
	var lamp:OmniLight3D
	var hand:Vector3
	var focus:Vector3
	var arrival:float
	var energy:float
	var falling:=false
	func advance(age:float)->void:
		set_instance_shader_parameter("elapsed",age)
		if not lamp:return
		var distance_along:=smoothstep(.0,arrival,age)
		var stage:=maxf(0.,age-arrival)/(1.-arrival)
		lamp.position=hand.lerp(focus,distance_along)+Vector3.UP*(.33*sin(distance_along*PI)+.17*stage)
		if falling:lamp.position=hand.lerp(focus,minf(age/arrival,1.))
		var hand_light:=.38*smoothstep(0.,.042,age)*(1.-distance_along)
		var hit_light:=smoothstep(.28,1.,distance_along)*(1.-smoothstep(.06,.81,stage))
		lamp.light_energy=energy*(hand_light+hit_light*(.63+.37*exp(-7.*stage)))
		lamp.visible=lamp.light_energy>.018

static func cast(host,school:int,slot:int,aspect:int,path:int,from:Vector3,to:Vector3,facing:Vector3,mode:=0)->void:
	if slot<1 or slot>5 or school<0 or school>6 or not from.is_finite() or not to.is_finite():return
	var delta:=to-from
	var flat:=delta.slide(U)
	var reach:=flat.length()
	if reach>50.:return
	var forward:=flat.normalized() if reach>.01 else facing.slide(U).normalized()
	if forward.is_zero_approx() or (aspect==3 and reach<=.01):forward=Z
	var family:=school
	if school==MEND:family+=clampi(path,0,5)
	elif aspect in range(1,6):family=11+aspect
	# Arcane's moving bolts own their arrival. Don't place an impact at
	# a target that could move away. Slot five is a pass, not a detonation.
	if school==ARCANE and aspect==0:
		if slot==2:family=FROST
		if slot==4:family=STORM
	var busy:=0
	var lights:=0
	for f in host.flashes:
		if f.has("litany") and is_instance_valid(f.node):
			busy+=1
			if f.node.lamp:lights+=1
	if busy>=LIMIT:return
	var key:=Vector3i(family,slot,mode)
	if not _cache.has(key):
		var relief:=new()
		_cache[key]=relief._sculpt(family,slot,mode)
	var art:=Glimmer.new()
	art.name="Litany"
	art.mesh=_cache[key]
	art.transform=Transform3D(Basis(U.cross(forward),U,forward),to)
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	art.custom_aabb=AABB(Vector3(-8.,minf(-1.,-delta.y-2.),-reach-7.),Vector3(16.,absf(delta.y)+16.,reach+15.))
	var delay:float=[.074,.12,.143,.12,.19][slot-1]
	if family==STORM:delay*=.46
	if family==ASTRAL and slot==3:delay=1.16*.312
	if mode==3:delay=.57
	if mode==2:delay=.01
	var life:float=.36 if mode==1 else LIFE[slot-1]
	var scale:float=POWER[slot-1]
	var calm:=bool(host.get("soothing"))
	var density:=.74/(1.+.34*busy) if calm else 1./(1.+.21*busy)
	var front:=minf(reach*.31,1.64 if slot==1 else scale*1.96)
	var dye:=Color(DYE[family])
	var edge:=Color(EDGE[family])
	art.hand=Vector3(0.,-delta.y,-reach)
	art.focus=Vector3(0.,1.16,-front)
	art.arrival=delay/life
	if mode==1:art.focus=art.hand+Z*.82
	if mode==2:art.hand=art.focus
	if family==ASTRAL and slot==3:
		art.falling=true
		art.hand=Vector3(3.3,8.58,-4.58)
		art.focus=Vector3(0.,.48,0.)
	if lights<2 and mode!=1:
		art.lamp=OmniLight3D.new()
		art.lamp.shadow_enabled=false
		art.lamp.light_color=dye.lerp(edge,.27)
		art.lamp.omni_range=2.1+scale*3.9
		art.lamp.omni_attenuation=1.25
		art.lamp.light_specular=.42 if calm else .8
		art.lamp.light_volumetric_fog_energy=.0
		art.energy=(.5+scale*3.4)*density*(.71 if calm else 1.)
		art.add_child(art.lamp)
	host.add_child(art)
	var cold:=dye.srgb_to_linear()
	var hot:=edge.srgb_to_linear()
	art.set_instance_shader_parameter("span",Vector4(reach,-delta.y,art.arrival,scale))
	art.set_instance_shader_parameter("deep",Vector4(cold.r,cold.g,cold.b,density))
	art.set_instance_shader_parameter("ember",Vector4(hot.r,hot.g,hot.b,front))
	art.advance(0.)
	host.flashes.append({"node":art,"left":life,"max":life,"litany":true})

# UV is the local engraving. UV2 identifies motion and material. Vertex
# colour carries the metal-to-light ratio, radiance, time lag and seed.
func _v(p:Vector3,u:float,v:float,action:int,tile:int,tone:float,flux:float,lag:=0.,seed_value:=0.)->void:
	_tool.set_uv(Vector2(u,v))
	_tool.set_uv2(Vector2(action,tile))
	_tool.set_color(Color(tone,flux*.25,lag,seed_value))
	_tool.add_vertex(p)
	_count+=1

func _stitch(width:=2)->void:
	for index in [-width-2,-width-1,-1,-width-2,-1,-2]:_tool.add_index(_count+index)

func _dial(action:int,tile:int,r:float,h:float,offset:float,tilt:float,tone:float,flux:float,lag:=0.,seed_value:=0.)->void:
	var depth:=Vector3(0.,sin(tilt),cos(tilt))
	for y in 2:
		for x in 2:
			var p:=X*(2.*x-1.)+depth*(1.-2.*y)
			_v(U*h+Z*offset+p*r,x,y,action,tile,tone,flux,lag,seed_value)
	_stitch()

func _fan(tile:int,scale:float,tilt:float,lateral:float,lag:float,near:bool)->void:
	# Two swept, concave sails. The shoulder holds while the spars
	# unfurl, then the primary feathers catch up and curl over the back.
	for s:float in [-1.,1.]:
		for i in 13:
			var x:=i/12.
			for j in 8:
				var y:=j/7.
				var outward:=.17+2.98*x+.22*sin(y*PI)+.37*x*(.5-y)
				var rise:=.49+(1.-y)*2.65+x*tilt+.5*sin(x*PI)
				var fold:=.5*sin(y*PI)+.57*x*x-.31*sin(x*PI)
				var p:=Vector3(s*(lateral+outward*scale),rise*scale,fold*scale)
				_v(p,x,y,WING,tile,.16+.59*x,1.24,lag,.9 if near else .35)
				if i and j:_stitch(8)

func _arc(tile:int,phase:float,radius:float,lift:float,slope:float,width:float,sweep:float,tilt:float,tone:float,lag:float,spin:float)->void:
	for i in 29:
		var t:=i/28.
		var a:=phase+sweep*t
		var normal:=Vector3(cos(a),0.,sin(a))
		var h:=slope*(t-.5)
		for j in 2:
			var p:=normal*(radius+.22*sin(t*PI))+U*(h+width*(.5-j))
			p=p.rotated(Z,tilt)+U*lift
			_v(p,t,j,SPIRAL,tile,tone,2.38,lag,spin)
		if i:_stitch()

func _column(tile:int,angle:float,radius:float,height:float,half:float,sway:float,tone:float,lag:float)->void:
	var normal:=Vector3(cos(angle),0,sin(angle))
	var side:=normal.cross(U)
	for i in 12:
		var f:=i/11.
		var offset:=normal*(radius+f*f*sway)+side*(.21*sin(f*PI))+U*(height*f+.026)
		for j in 2:
			var across:=side.rotated(U,(f-.5)*.8)
			_v(offset+across*half*(j*2.-1.),j,1.-f,BOUGH,tile,tone,2.2,lag,.5+.48*sin(angle))
		if i:_stitch()

func _prism(angle:float,radius:float,height:float,width:float,lag:float)->void:
	var ray:=Vector3(cos(angle),0.,sin(angle))
	var root:=ray*radius
	var point:=root+U*height+ray*height*.44
	var axis:=root.direction_to(point)
	var side:=ray.cross(U)
	for i in 5:
		for j in 3:
			var h:float=[.0,.65,1.][j]
			for k in 2:
				var p:Vector3=root.lerp(point,h)+side.rotated(axis,(i+k)*TAU/5.)*width*[.66,1.,.0][j]
				_v(p,k,h,SHARD,PURE,.29+.57*h,.82+.68*absf(sin(i*2.43+angle)),lag,float(i)/5.)
			if j:_stitch()

func _knot(a:Vector3,b:Vector3,i:int,n:int,seed_value:int)->Vector3:
	var t:=float(i)/n
	var phase:=float(seed_value)*2.399
	var fractal:=X*(.24*sin(t*16.1+phase)+.093*sin(t*36.7+phase)+.058*cos(i*4.67+phase))
	fractal+=Z*(.17*sin(i*1.5+phase)+.24*cos(t*11.9-phase))
	return a.lerp(b,t)+fractal*sin(PI*t)

func _fork(a:Vector3,b:Vector3,width:float,seed_value:int,branch:bool)->void:
	var n:=37 if branch else 13
	if branch:
		for j:int in [11,16,24,29]:
			var start:=_knot(a,b,j,n,seed_value)
			var arm:float=-1. if j in [11,24] else 1.
			_fork(start,start+Vector3(arm*(.67+.27*cos(j)),-1.1-.46*sin(j),-.29),.032,seed_value+4,false)
	for i in n+1:
		var t:=float(i)/n
		var point:=_knot(a,b,i,n,seed_value)
		var radius:=width*(.72+.24*sin(i*2.17)+.18*absf(sin(i*1.56)))
		if not branch:radius*=1.-.91*t
		for k in 2:
			_v(point+X*(2.*k-1.)*radius,t,k,BOLT,PURE,.45,3.6,.024*(seed_value%4),.15 if branch else .5)
		if i:_stitch()

func _stream(slot:int)->void:
	for j in (2 if slot==1 else 3):
		for i in 29:
			var t:=i/28.
			var a:=t*4.4+TAU*j/3.
			var arc:=sin(t*PI)
			for k in 2:
				var p:=Vector3(.32*cos(a),.34+.42*sin(a),0.)*arc+Vector3(.5*sin(a),.5*cos(a),0.)*(.5-k)
				_v(p,t,k,WAKE,BRAND,float(j)*.43,2.48,.029*j,float(j)/3.)
			if i:_stitch()

# Each ward is an open vault. The ribs rise along a half arch and
# meet above the head. No opaque faces between the wizard and the camera.
func _vault(f:int)->void:
	var ribs:=8 if f in [HOLY,FROST] else 5 if f in [BLOOM,ROOTS,GROVE] else 6
	var twist:=.0 if f in [HOLY,FROST] else 1.18 if f in [RIVER,MIST,SURF] else .48
	var glyph:int=SIGNS[f]
	for i in ribs:
		var az:=TAU*i/ribs
		for j in 17:
			var u:=float(j)/16.
			var a:=az+twist*u*u
			var outward:=X*cos(a)+Z*sin(a)
			var radius:=1.52*(1.-pow(u,3.))+.18*sin(PI*u)
			var height:=.06+2.98*sin(u*1.32)
			var half:=.051+.068*sin(u*PI)+.081*pow(absf(cos(3.*u*PI)),4.)
			for k in 2:
				var p:=U*height+outward*radius+outward.cross(U)*half*(1.-2.*k)
				_v(p,k,u,VAULT,PURE,.8-.5*u,2.4,.022*(i%3),float(i)/ribs)
			if j:_stitch()
	_dial(HALO,glyph,.88,2.89,0.,1.24,.82,1.7,.14)

func _embers(count:int,down:bool)->void:
	for i in count:
		var f:=(i+.5)/count
		var a:=i*2.399963
		var r:=.82+2.59*sqrt(f)
		var p:=Vector3(cos(a)*r,1.+3.*absf(sin(i*.873)),sin(a)*r)
		if down:p.y=-p.y
		for j in 2:
			for k in 2:
				_v(p,k,j,CINDER,PURE,.18+.78*absf(cos(i*.48)),2.9,.26*f,f)
		_stitch()

func _sculpt(f:int,slot:int,mode:int)->ArrayMesh:
	if not _ink:
		_ink=ShaderMaterial.new()
		_ink.shader=MATERIAL
		_ink.set_shader_parameter("brine",preload("res://art/litany.png"))
		_ink.set_shader_parameter("ash",preload("res://art/vespers_ash.png"))
		_ink.render_priority=2
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tool.set_material(_ink)
	var high:=slot==5
	var heal:=f>=MEND and f<=RIVER and slot>1
	var small:=slot==1
	var release:=slot==3 or high
	if mode!=2:
		_dial(PALM,SEAL,.83,.03,.69,1.14,.66,1.97)
		if mode==1:return _tool.commit()
		if mode!=3:_stream(slot)
	if slot==4 and (heal or f in [FROST,DRAGON,GROVE,SURF]):_vault(f)
	if not small:
		_dial(FLOOR,SURGE if f in [RIVER,SURF,MIST] else ACANTHUS if f in [ROOTS,GROVE] else RIFT,3.33,.043,.0,.0,.18,1.07)
	if small:
		_dial(DISC,SIGNS[f],2.42,2.8,0.,1.23,.54,2.35)
		_dial(HALO,PURE,2.82,2.7,.0,1.23,.25,1.6)
	elif f in [FROST,DRAGON]:
		for i in (11 if release else 7):
			_prism(i*2.39996,2.13+.47*sin(i*1.63),1.13+1.36*absf(sin(i*3.86)),.17+.14*absf(sin(i*1.22)),.16*absf(sin(i*2.39)))
		if f==DRAGON and (high or slot==4):_fan(PINION,1.02,.52,.45,.05,false)
		_arc(SURGE,-3.,1.72,.8,.42,1.6,3.8,.12,.17,.034,.84)
	elif f==STORM:
		for i in (5 if high else 3 if release else 2):
			var a:=i*2.4+.12
			var foot:=Vector3(cos(a)*1.71,.12,sin(a)*1.45)
			_fork(foot+Vector3(cos(a)*1.45,7.3,sin(a)*2.),foot,.094 if i==0 else .064,i,true)
		_dial(DISC,RIFT,3.25,1.62,0.,1.26,.32,2.15)
	elif f in [BRIAR,GROVE,ROOTS,BLOOM]:
		var n:=9 if high else 6
		for i in n:
			var a:=i*TAU/n
			_column(ACANTHUS if f!=BLOOM else PINION,a,2.02,1.76+1.09*absf(sin(1.7*i)),.87,1.2 if f==BLOOM else .55,.19+.57*absf(sin(a)),.12*absf(sin(a)))
		if f in [ROOTS,BLOOM] or release:_fan(ACANTHUS,.91,.49,.05,.02,false)
	elif f in [FIRE,ARCANE,ASTRAL]:
		if f==ASTRAL and slot==3:
			_dial(METEOR,ECLIPSE,1.37,.0,0.,1.24,.82,3.1)
		var sun:bool=(f==FIRE and high) or (f==ASTRAL and slot in [2,3,5])
		if f==FIRE and not high:
			for i in (7 if release else 4):
				var a:=i*2.4
				_arc(BRAND,a,1.78+.29*sin(a),1.42,3.4,1.78,1.72,.19,.04+.24*absf(sin(a)),.038*i,.78)
		elif sun:
			_dial(DISC,ECLIPSE,2.14 if f==FIRE else 1.77,2.08,0.,1.29,.78 if f==ASTRAL else .02,2.6)
		else:_dial(DISC,SEAL,2.34,2.08,.0,1.29,.34,1.43)
		_dial(HALO,PURE,2.8,2.08,0.,1.29,.13,.42)
		for s:float in [-1.,1.]:
			_arc(BRAND if f==FIRE else SURGE,-2.91,2.14,1.26,.68*s,1.43 if f==FIRE else .66,3.14,.43*s,.94 if s<0. else .26,.0 if s<0. else .073,.5+s*.37)
		if high and f==ASTRAL:_dial(DISC,SEAL,3.41,2.08,0.,1.26,.42,1.44,.085)
	elif f in [SURF,MIST,RIVER]:
		for i in 4:
			_arc(SURGE,i*1.571,1.94,.97,.74,2.24,2.79,.24,.21+.17*i,.048*i,.72)
		if release:_fan(SURGE,.95,.18,.18,.0,false)
	elif f in [MEND,HOLY]:
		if slot!=4:_fan(PINION,.89,-.04,.04,.0,true)
		if slot in [4,5]:_dial(DISC,SEAL,1.24,2.06,.1,1.1,.59,1.3,.05)
	elif f==REAPER:
		_dial(SHADE,SOUL,2.,2.15,.0,1.34,.32,2.73)
		for i in (3 if high else 2):
			_arc(BRAND,-3.04,2.43,1.32,-.64,1.58,3.18,.41-.54*i,.27 if i else .84,.085*i,.8 if i else .14)
	elif f==SHADOW:
		for i in (6 if high else 3):
			_arc(BRAND,-3.1,2.22,1.16,.0,.81,3.6,.6*cos(i*2.52),.26 if i%2 else .91,.061*i,.82 if i%2 else .17)
		_dial(DISC,SURGE,2.4,.83,.0,.51,.06,1.38)
	_embers(13 if small else 63 if high else 36,heal or f in [DRAGON,FROST])
	return _tool.commit()
