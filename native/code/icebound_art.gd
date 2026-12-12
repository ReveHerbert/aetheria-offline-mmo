extends Node3D
# The old terrace has three open bays between its pillars. The work sits
# behind the far lip of the stone, out of the walkable and targetable area.
# Front is +Z. The center bay stays low under the cast forecast.
const FINISH=preload("res://code/icebound_art.gdshader")
const CUT=preload("res://art/etching.webp")
const STONE=preload("res://art/slate.webp")
const SILK=preload("res://art/membrane.webp")
const INK=Color("#101b32")
const BONE=Color("#bdc6c7")
const SALT=Color("#829da6")
const JADE=Color("#438684")
const SHELL=Color("#7395a0")
const LIGHT=Color("#87e3d8")
const ALLOY=Color("#a59d83")
const NAMES:=["TheBreathingAbbey","InvertedSound","IvoryWitnesses","TheRibGrove"]
const BAYS:=[Vector3(-8.04,0.,-7.07),Vector3(-2.688,0.,-7.55),Vector3(2.59,0.,-7.23)]
enum { LIMESTONE, BRONZE, GLOW, WHIRL, HUSK, SAP }
static var forms:={}
var scene
var finish:ShaderMaterial
var _last:=0.
var _draw:=0.
var _site:=0
var _solid:=PackedVector3Array()
var _normal:=PackedVector3Array()
var _color:=PackedColorArray()
var _uv:=PackedVector2Array()
var _index:=PackedInt32Array()

func install(game) -> void:
	if game.site<10 or game.site>13:
		call_deferred("free")
		return
	_site=game.site
	name="IceboundArt"
	scene=game
	var pavement:=game.world.stage.get_node_or_null("Joint0/Joint1/Joint2") as MeshInstance3D
	if pavement:
		var floor_ink:=ShaderMaterial.new()
		floor_ink.shader=preload("res://code/black_sound.gdshader")
		floor_ink.set_shader_parameter("district",_site-10)
		floor_ink.set_shader_parameter("slate",STONE)
		floor_ink.set_shader_parameter("veins",CUT)
		floor_ink.set_shader_parameter("nicks",preload("res://art/ossuary_limestone_normal.png"))
		pavement.material_override=floor_ink
	_last=scene.clock
	finish=ShaderMaterial.new()
	finish.shader=FINISH
	finish.set_shader_parameter("veins",CUT)
	finish.set_shader_parameter("slate",STONE)
	finish.set_shader_parameter("silk",SILK)
	finish.set_shader_parameter("district",_site-10)
	if not forms.has(_site):
		match _site:
			10:_abbey()
			11:_sound()
			12:_synod()
			13:_orchard()
		forms[_site]=_commit()
	var sculpture:=MeshInstance3D.new()
	sculpture.name=NAMES[_site-10]
	sculpture.mesh=forms[_site]
	sculpture.material_override=finish
	sculpture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sculpture.extra_cull_margin=.22
	add_child(sculpture)
	game.world.stage.add_child(self)
	_process(0.)

func _process(_delta:float)->void:
	if not is_instance_valid(scene):return
	var tick:float=scene.clock
	var dt:=clampf(tick-_last,0.,.16)
	_last=tick
	var boss:Dictionary=scene.boss_actor()
	# The structures draw breath as the encounter turns. They settle again
	# when the boss falls, even if a member of its pack is still alive.
	var life:=0.
	if not boss.is_empty():
		life=.18+.69*(1.-clampf(boss.hp/maxf(boss.max_hp,1.),0.,1.))
		if boss.phase>0:life+=.13
	_draw=lerpf(_draw,life,1.-exp(-dt*3.5))
	finish.set_shader_parameter("passage",Vector2(tick,_draw))

func _commit()->ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_solid
	data[Mesh.ARRAY_NORMAL]=_normal
	data[Mesh.ARRAY_COLOR]=_color
	data[Mesh.ARRAY_TEX_UV]=_uv
	data[Mesh.ARRAY_INDEX]=_index
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_solid=PackedVector3Array()
	_normal=PackedVector3Array()
	_color=PackedColorArray()
	_uv=PackedVector2Array()
	_index=PackedInt32Array()
	return mesh

func _put(p:Vector3,n:Vector3,c:Color,kind:int,d:=0.) ->void:
	_solid.append(p)
	_normal.append(n.normalized())
	_color.append(c.srgb_to_linear())
	_uv.append(Vector2(float(kind),d))

func _tile(step:int)->void:
	var k:=_solid.size()-1
	for i in [k-step-1,k-step,k,k-step-1,k,k-1]:_index.append(i)

func _drop(at:Vector3,size:Vector3,c:Color,kind:int,tilt:=0.,steps:=5)->void:
	var frame:=Basis(Vector3.BACK,tilt)
	for i in steps+1:
		var b:=PI*i/steps
		for j in 2*steps+1:
			var a:=PI*j/steps
			var n:=Vector3(sin(b)*cos(a),cos(b),-sin(b)*sin(a))
			_put(at+frame*(n*size),frame*(n/size),c,kind)
			if i and j:_tile(steps*2+1)

# A continuous section, parallel transported along the fitted centerline.
# Thickness and the taper over its length are independent of its depth.
func _curve(line:PackedVector3Array,r:float,end:float,c:Color,kind:int,sides:=7,relief:=1.,flare:=0.)->void:
	var flat:=Vector3.BACK
	var last:=line.size()-1
	for i in line.size():
		var t:=float(i)/last
		var forward:=line[maxi(0,i-1)].direction_to(line[mini(last,i+1)])
		flat=flat.slide(forward)
		if flat.length_squared()<.001:flat=Vector3.RIGHT.slide(forward)
		flat=flat.normalized()
		var broad:=forward.cross(flat)
		var radius:=lerpf(r,end,t)+sin(PI*t)*flare
		for j in sides+1:
			var a:=j*TAU/sides
			var x:=sin(a)*flat
			var y:=cos(a)*broad
			_put(line[i]+radius*(x*relief+y),x/relief+y,c,kind,t)
			if i and j:_tile(sides+1)

func _spline(a:Vector3,b:Vector3,c:Vector3,d:Vector3,count:=10)->PackedVector3Array:
	var line:=PackedVector3Array()
	for i in count+1:line.append(a.bezier_interpolate(b,c,d,i/float(count)))
	return line

# The Abbey. The spiral of a shell becomes a shallow fan of organ pipes.
# The tubes are open at the throat, with a second skin on each rolled lip.
func _abbey()->void:
	for bay in 3:
		var p:Vector3=BAYS[bay]
		var side:float=-1. if bay==0 else 1.
		var scale:float=[.84,.49,1.][bay]
		for i in 9:
			var t:=i/8.
			var x:=side*(t-.5)*3.58
			var h:=scale*(1.29+1.98*pow(1.-t,1.8)+.153*cos(i*1.35))
			var bell:=p+Vector3(x,h,-.62+.2*sin(t*PI))
			var root:=p+Vector3(x*.77,-.36,-.77)
			var r:=.127+.034*pow(1.-t,2.)
			var rings:=[Vector2(0.,1.05),Vector2(.83,.71),Vector2(.91,.8),Vector2(.96,1.05),Vector2(1.,1.17),Vector2(1.,.85),Vector2(.88,.52)]
			for j in rings.size():
				var v:Vector2=rings[j]
				var pos:=root.lerp(bell,v.x)
				for k in 11:
					var a:=TAU*k/10.
					var rim:=Vector3(sin(a),0,cos(a))
					var point:=pos+rim*r*v.y
					point.y-=.077*rim.z*v.x
					var tone:=SHELL if j<=2 else (ALLOY if j<5 else INK)
					_put(point,rim if j<5 else -rim,tone,BRONZE if j>=2 and j<5 else LIMESTONE)
					if j and k:_tile(11)
			_drop(bell+Vector3(0,-.116,0),Vector3(r*.61,.032,r*.61),LIGHT,GLOW,0.,3)
		if bay==1:continue
		var base:=p+Vector3(.34*side,1.16*scale,.19)
		var coil:=PackedVector3Array()
		var seam:=PackedVector3Array()
		for i in 75:
			var t:=i/74.
			var a:=t*TAU*1.755-.56
			var r:=.09+1.23*pow(t,1.64)
			var radial:=Vector3(cos(a)*side,sin(a),0)
			var point:=base+radial*r*scale
			coil.append(point)
			seam.append(point+Vector3.BACK*scale*(.056+.144*t))
			if i>29 and i%2==0:
				var groove:=PackedVector3Array()
				var w:=scale*(.076+.229*t)
				for j in 7:
					var v:=PI*j/6.
					groove.append(point+w*(radial*cos(v)+Vector3.BACK*.7*sin(v)))
				_curve(groove,.016,.018,ALLOY,BRONZE,4)
		_curve(coil,.068*scale,.307*scale,BONE,LIMESTONE,10,.64)
		_curve(seam,.008,.036,LIGHT,GLOW,5)
		_drop(base+Vector3(0,0,.148),Vector3.ONE*.138,LIGHT,SAP)
		_drop(p+Vector3(.12,-.106,0),Vector3(1.863,.376,.468),SHELL,LIMESTONE,0.,9)

# The Starless Sea. Water stands on edge inside a broken spillway. Each
# surface has its own pitch, with a physically recessed mouth at its center.
func _sound()->void:
	for bay in 3:
		var center:Vector3=BAYS[bay]
		var size:float=[1.29,1.05,1.765][bay]
		center+=Vector3(0,1.08 if bay==0 else (.13 if bay==1 else 1.48),-.13)
		var axis:=Basis(Vector3.BACK,-.33 if bay==2 else .29)*Basis(Vector3.RIGHT,-.21)
		var columns:=56
		for i in 15:
			var t:=i/14.
			for j in columns+1:
				var a:=TAU*j/columns
				var r:=(.002+.998*t)*size
				var bend:=.033*cos(9.*a-15.*t)*t
				var point:=Vector3(cos(a)*r,sin(a)*r*.886,bend-.87*pow(1.-t,2.4))
				_put(center+axis*point,axis*Vector3(-cos(a)*(1.-t),-sin(a)*(1.-t),1.),INK,WHIRL,t)
				if i and j:_tile(columns+1)
		for j in 3:
			var rim:=PackedVector3Array()
			for i in 38:
				var a:=j*TAU/3.+i/37.*1.93
				rim.append(center+axis*Vector3(cos(a)*size,sin(a)*size*.886,.018))
			_curve(rim,.039,.096,SHELL,BRONZE,8,1.45)
			var curl:=PackedVector3Array()
			for k in 40:
				var t:=k/39.
				var a:=j*TAU/3.+5.64*t
				var r:=size*(.35+.64*t)
				curl.append(center+axis*Vector3(cos(a)*r,sin(a)*r*.886,.048-.31*pow(1.-t,2.4)))
			_curve(curl,.003,.018,LIGHT,GLOW,5)
		if bay==1:continue
		for j in 14:
			var a:=.17+TAU*j/14.
			var radius:=size+.08+.18*pow(cos(3.13*a),2.)
			var at:=center+axis*Vector3(cos(a)*radius,sin(a)*radius*.886,.12)
			_drop(at,Vector3(.036,.122,.046)*(.73+.47*absf(sin(a*6.2))),JADE,HUSK,a,3)

# The Ivory Synod. The faces are continuous reliefs rather than a texture.
# Carve the two eyes under a swept brow and leave the chin as a long keel.
func _face(u:float,v:float)->Vector3:
	var h:=absf(u)
	var radius:=.04+.866*pow(sin(PI*v),.55)*(.69+.72*v)
	var x:=radius*u
	var brow:=exp(-pow((v-.59-.124*h)*13.,2.))*.143
	var cheek:=exp(-pow((v-.385+.051*h)*8.,2.))*.083*h
	var keel:=.244*exp(-h*h*42.)*smoothstep(.19,.36,v)*(1.-smoothstep(.5,.79,v))
	var socket:=.131*exp(-pow((v-.514-.062*h)*18.,2.))*sin(h*PI)
	return Vector3(x,2.452*v,.28-.405*h*h+brow+cheek+keel-socket)

func _synod()->void:
	for bay in 3:
		var p:Vector3=BAYS[bay]
		if bay==1:
			for i in 7:
				var x:=(i-3.)*.52
				var high:=.49+.262*cos(i*2.9)
				_drop(p+Vector3(x,.23,.17),Vector3(.171,high,.234),SALT,LIMESTONE,-x*.15,5)
				_drop(p+Vector3(x,.31+high,.17),Vector3(.041,.1,.047),LIGHT,SAP,0.,4)
			continue
		p.y=.317
		var axis:=Basis(Vector3.UP,.27 if bay==0 else -.26)*Basis(Vector3.RIGHT,-.166)
		var scale:=.88 if bay==0 else 1.09
		# Sample the relief only once. Running from the right cheek to
		# the left keeps its front face toward the camera (+Z).
		var cheeks:=PackedVector3Array()
		for i in 29:
			for k in 33:
				cheeks.append(_face(1.-k/16.,clampf(i/28.,.001,.999)))
		for i in 29:
			for k in 33:
				var u:=1.-k/16.
				var idx:=i*33+k
				var position3:=cheeks[idx]
				var dx:=cheeks[idx-int(k>0)]-cheeks[idx+int(k<32)]
				var dy:=cheeks[idx+33*int(i<28)]-cheeks[idx-33*int(i>0)]
				var n:=axis*dx.cross(dy)
				_put(p+axis*position3*scale,n,BONE.lerp(SALT,absf(u)*.61),LIMESTONE)
				if i and k:_tile(33)
		_drop(p+axis*Vector3(0,1.3,-.24)*scale,Vector3(.839,1.17,.392)*scale,SHELL,LIMESTONE,0.,9)
		for s:float in [-1.,1.]:
			var eyelid:=PackedVector3Array()
			var wire:=PackedVector3Array()
			for i in 17:
				var t:=i/16.
				var u:=s*(.116+.735*t)
				var v:=.52+.065*absf(u)-.042*sin(PI*t)
				var at:=_face(u,v)
				eyelid.append(p+axis*(at+Vector3.BACK*.034)*scale)
				wire.append(p+axis*(at+Vector3.BACK*.083)*scale)
			_curve(eyelid,.008,.003,INK,LIMESTONE,7,.82,.055)
			_curve(wire,.004,.001,LIGHT,GLOW,5,1.,.017)
			for i in 4:
				var start:=p+Vector3(s*(.718-.142*i),1.352-.316*i,-.168)
				var a:=start+Vector3(s*1.03,.22,-.13)
				var b:=p+Vector3(s*(.962+.46*i),1.855,.195)
				var tip:=p+Vector3(s*(.69+.413*i),3.49-.387*i,-.17)
				var feather:=_spline(start,a,b,tip,13)
				_curve(feather,.12,.005,SALT.lerp(BONE,.21*i),LIMESTONE,8,.52,.109)
				for k in feather.size():feather[k].z+=.066
				_curve(feather,.028,.002,ALLOY,BRONZE,4)
			var line:=PackedVector3Array()
			for i in 17:
				var t:=i/16.
				line.append(p+axis*(_face(s*(.68-.59*t),.9-.81*t)+Vector3.BACK*.022)*scale)
			_curve(line,.019,.005,ALLOY,BRONZE,5)
		_drop(p+axis*Vector3(0,1.91,.37)*scale,Vector3(.048,.175,.057),LIGHT,SAP,0.,6)

# The Bone Orchard. Ribs rise from the same root in pairs. Fruit hangs
# between the antlers at the tip of a branch, held in its own hollow cage.
func _orchard()->void:
	for bay in 3:
		var p:Vector3=BAYS[bay]
		var side:=1. if bay!=0 else -1.
		var size:float=[.879,.567,1.049][bay]
		for arm:float in [-1.,1.]:
			for j in 4:
				var base:=p+Vector3(.197*arm,-.374,.194-.162*j)
				var tip:=p+Vector3(arm*(.23+.455*j),size*(3.52-.587*j)+side*arm*.24,-.11*j)
				var bend:=base+Vector3(arm*(1.71+.228*j),.65,.24)
				var crown:=tip+Vector3(arm*.879,-.88,.18)
				var branch:=_spline(base,bend,crown,tip,16)
				_curve(branch,.218-.027*j,.018,BONE.lerp(JADE,.115*j),LIMESTONE,8,.88)
				for k:int in [6,8,11]:
					var node:=branch[k]
					var outward:=arm*(.37+(k-6)*.028)
					var bud:=node+Vector3(outward,.48-.058*j,.117)
					var twig:=_spline(node,node+Vector3(outward*.88,.04,.05),bud-Vector3(.04,.31,0),bud,5)
					_curve(twig,.065,.006,SALT,LIMESTONE,5)
				for k in branch.size():branch[k].z+=.15*(1.-k/17.)
				_curve(branch,.027,.005,JADE,BRONZE,5)
				if j%2==0:
					var fruit:=tip+Vector3(-arm*.037,-.367,.084)
					_curve([tip,fruit],.021,.009,SALT,BRONZE,5)
					_drop(fruit,Vector3(.093,.213,.088),LIGHT,SAP,-arm*.11,6)
					for s:float in [-1.,1.]:
						var stem:=fruit+Vector3(0,.27,0)
						var outer:=fruit+Vector3(.204*s,.07,0)
						var end:=fruit-Vector3.UP*.268
						_curve(_spline(stem,outer,outer-Vector3.UP*.175,end,8),.025,.012,SHELL,LIMESTONE,5)
		for j in 9:
			var x:=(j-4)*.269
			var h:=size*(.32+.31*pow(cos(j*1.54),2.))
			var seed:=p+Vector3(x,.02,.32)
			_drop(seed,Vector3(.156,h,.195),SALT,LIMESTONE,-x*.37,5)
			_drop(seed+Vector3(0,h*.81,.095),Vector3(.041,.097,.043),LIGHT,SAP,-x*.41,4)
