extends Node3D
# Glasswater Vault. A drowned gallery holds the far lens. The smaller brass
# instrument on the bank shows the same transit from the overhead view.
const Bank=preload("res://code/dungeon_art.gd")
const N=Vector3.UP
const FORWARD_FACE=Vector3.BACK
const HINGE=Vector3.RIGHT
const NEAR=Vector3(3.1,3.30,-7.7)
const FAR=Vector3(31.3,6.42,5.25)
const METAL=Color(.13,.74,.02,0.)
const MOON=Color(.81,.11,.43,0.)
const RIME=Color(.49,.08,.096,0.)
const SEA=Color(.12,.27,.11,0.)
static var gallery:ArrayMesh
static var lid:ArrayMesh
var game
var shutters:Array[MeshInstance3D]=[]
var mountings:Array[Basis]=[]
var iris_finish:ShaderMaterial
var opening:=.0
var previous:=-1.
var last_state:=Vector4.ZERO

func install(g)->void:
	var bank=g.world.stage.get_node_or_null("BankSculpture")
	if g.site!=1 or not bank or not bank.finish:
		queue_free()
		return
	game=g
	name="Lunarium"
	g.world.stage.add_child(self)
	if not gallery:gallery=Lapidary.new().observatory()
	if not lid:lid=Lapidary.new().shutter()
	_piece("DrownedGallery",gallery,bank.finish)
	# The old plumb bob is retained inside the small instrument.
	# Its two shutters and those offshore reuse one local space carving.
	iris_finish=bank.finish.duplicate()
	for index in 2:
		var frame:=Basis.IDENTITY if index==0 else Basis(Vector3.UP,-PI*.5-.07)
		var k:=.84 if index==0 else 3.08
		for side in 2:
			var blade:=_piece("Valve%d%d"%[index,side],lid,iris_finish)
			blade.position=NEAR if index==0 else FAR
			var socket:=frame*Basis(Vector3.BACK,PI*side)
			mountings.append(socket.scaled(Vector3.ONE*k))
			shutters.append(blade)
	_process(0.)

func _piece(title:String,geometry:ArrayMesh,metal:Material)->MeshInstance3D:
	var figure:=MeshInstance3D.new()
	figure.name=title
	figure.mesh=geometry
	figure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.material_override=metal
	add_child(figure)
	return figure

func _process(_dt:float)->void:
	if not is_instance_valid(game) or game.clock==previous:return
	var time:float=game.clock
	var dt:=maxf(time-previous,0.) if previous>=0. else 0.
	previous=time
	var foe:Dictionary=game.boss_actor()
	var state:=Vector4.ZERO
	if not foe.is_empty() and foe.velis:state=foe.optics.state
	# Read the encounter's own interrupt flag. A frost break closes the
	# valves and leaves a cool line of light on the two facing rims.
	var aim:=.095
	if state.x>0.:aim=.13+.33*smoothstep(0.,1.,state.x)
	if state.y>0.:aim=.86+.15*state.x
	if state.z>0.:aim=.018
	if foe.is_empty():aim=.0
	opening=lerpf(opening,aim,1.-exp(-dt*(15. if state.z>0. else 8.))) if dt>0. else aim
	for i in shutters.size():
		shutters[i].basis=mountings[i]*Basis(HINGE,-opening)
	iris_finish.set_shader_parameter("clock",time)
	iris_finish.set_shader_parameter("echo",.48*state.y+.71*state.z+.21*state.w)
	iris_finish.set_shader_parameter("exposed",.37*state.x)
	last_state=state

class Lapidary extends Bank.Carver:
	# Cut into an indexed surface compatible with both the original bank and
	# the later Belfry. Each casting is immutable after its first visit.
	func _seal()->ArrayMesh:
		var attrs:=[]
		attrs.resize(Mesh.ARRAY_MAX)
		attrs[Mesh.ARRAY_VERTEX]=points
		attrs[Mesh.ARRAY_NORMAL]=normals
		attrs[Mesh.ARRAY_COLOR]=paints
		attrs[Mesh.ARRAY_TEX_UV]=seeds
		attrs[Mesh.ARRAY_TEX_UV2]=origins
		attrs[Mesh.ARRAY_INDEX]=indices
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
		return shape

	func _bank(a:float,height:float,radius:=39.)->Vector3:
		return Vector3(radius*cos(a),height,radius*sin(a))

	func _course(a:float,b:float,y:float,w:float,tone:Color,depth:float)->void:
		var strip:=PackedVector3Array()
		var width:=PackedFloat32Array()
		for q in 7:
			var u:=float(q)/6.
			strip.append(_bank(lerpf(a,b,u),y-.12*sin(PI*u),depth))
			width.append(w*(.92+.08*cos(TAU*u)))
		rail(strip,width,tone,.73,8)

	func observatory()->ArrayMesh:
		random.seed=713994
		var cuts:=[-.99,-.87,-.73,-.60,-.48,-.35,-.21,-.08,.054,.21,.33,.458,.59,.731,.86,.98]
		for i in cuts.size():
			var a:float=cuts[i]
			var inward:=-_bank(a,0.,1.)
			var up:=_bank(a,8.52)
			var foot:=_bank(a,-3.15,39.65)
			var ruined:=i in [0,1,6,12,14,15]
			var f:float=[.36,.63,1.,1.,1.,1.,.51,1.,1.,1.,1.,1.,.44,1.,.66,.25][i]
			var spring:=foot.lerp(up,f)
			var salt:=.22*sin(i*1.98)
			var skew:=spring+inward*salt
			rail([foot,foot+N*2.,foot.lerp(skew,.37),skew-N*.32,skew,skew+N*.38],
				[1.16,.94,.71,.42,.49,.035 if ruined else .62],Bank.DEEP,1.14,10)
			# A double arris catches the blue grazing light. No crest or banner.
			var tangent:=N.cross(inward)
			for side:float in [-1.,1.]:
				var rib:=inward*.51+side*tangent*.26
				curve(foot+rib*1.8,foot.lerp(skew,.42)+rib*1.58,skew-N*2.+rib*.73,skew+rib*.86,
					Vector3(.14,.08,.031 if ruined else .068),Bank.HIDE,.79,9)
			if ruined:continue
			var cap:=up+inward*salt
			rail([cap-N*.38,cap,cap+N*.32,cap+N*.52],[.51,.56,.81,.74],METAL,.92,9)
			if i==cuts.size()-1:continue
			var b:float=cuts[i+1]
			var end:=_bank(b,8.52)-_bank(b,0.,.22*sin((i+1)*1.98))
			var peak:=_bank((a+b)*.5,12.58+.21*cos(i*2.7),39.27)
			var broken:bool=i in [5,11,13]
			for hand in (1 if broken else 2):
				var start:=cap if hand==0 else end
				var crown:=start.lerp(peak,.64) if broken else peak
				var rise:=crown-start
				var elbow:=start+N*rise.y*.65
				var crest:=crown-rise.slide(N)*.45
				curve(start,elbow,crest,crown,Vector3(.68,.47,.13 if broken else .32),Bank.HIDE,1.12,12)
				var seam:=inward*.36-N*.21
				curve(start+seam,elbow+seam,crest+seam,crown+seam,Vector3(.08,.091,.032),RIME,.82,10)
			if not broken:
				_course(a,b,13.18,.79,Bank.DEEP,39.61)
				_course(a,b,12.83,.08,METAL,38.93)
				_course(a,b,8.57,.14,Bank.INK,39.22)
				# Slender hanging calcite follows the slanted intrados.
				for j in 5:
					var v:=random.randf_range(.13,.85)
					var drift:=_bank(lerpf(a,b,v),8.56,39.11)
					var tip:=drift-N*random.randf_range(.28,1.54)
					rail([drift,drift.lerp(tip,.29),tip],[.071,.046,.006],RIME,.61,5)
		_lens()
		return _seal()

	func _lens()->void:
		var face:=Basis(N,-PI*.5-.07)
		var h:=face.x
		var normal:=face.z
		# Deliberately off-axis transit arcs around the pearl. The upper course
		# is interrupted where the distant arcade has fallen into the water.
		var low:=(N*.93+h*.36).normalized()
		var along:=low.cross(normal).normalized()
		var k:=3.08
		jewel(FAR,.81*k,MOON,1.,37)
		for s:float in [-1.,1.]:
			var anchor:=FAR+along*s*(k*1.29)
			var foot:=anchor+along*s*2.26-N*10.
			curve(foot,foot+N*7.,anchor+along*s*2.,anchor,Vector3(.91,.42,.27),Bank.INK,1.2,17)
			jewel(anchor,.36,Bank.SILVER,1.13,11)
		arc(FAR,along*4.02,low*4.02,-.26,TAU-.26,.14,METAL,64)
		arc(FAR,along*4.23,low*4.23,.86,5.88,.048,RIME,59)
		var polar:=low.rotated(along,.92)
		arc(FAR,along*3.68,polar*3.68,0.,TAU,.051,Bank.SILVER,57)
		arc(FAR,along.rotated(low,-.69)*3.58,low*3.58,-.8,3.9,.072,Bank.INK,49)
		for i in 41:
			var a:=.87+4.96*i/40.
			var edge:=along*cos(a)+low*sin(a)
			line(FAR+edge*4.04,FAR+edge*(4.42 if i%5==0 else 4.23),.022,Bank.SILVER,5)
		# Suspended counterweights. Keep the meridian and its open sky clear.
		for index in 3:
			var q:float=[.74,2.52,4.79][index]
			var joint:=FAR+(along*cos(q)+low*sin(q))*4.03
			var weight:Vector3=joint-N*[.72,1.53,2.13][index]
			line(joint,weight,.023,METAL,6)
			jewel(weight,.13+index*.034,Bank.SILVER,1.45,8)

	func shutter()->ArrayMesh:
		random.seed=513509
		# The valve is a ribbed strip of a sphere. It pivots as a rigid unit
		# around the centre of the pearl, with clearance along the entire lip.
		var rows:=9
		var steps:=46
		var previous_row:=0
		for j in rows:
			var this_row:=points.size()
			var t:=float(j)/(rows-1)
			var rib:=PackedVector3Array()
			var sizes:=PackedFloat32Array()
			for i in steps+1:
				var u:=float(i)/steps
				var a:=lerpf(-1.27,1.27,u)
				var angle:=.035+(.085+.71*pow(maxf(.0,sin(PI*u)),.76))*t
				var p:=Vector3(sin(a),cos(a)*sin(angle),cos(a)*cos(angle))
				var r:=1.-.058*t+.016*sin(PI*t)
				var offset:=points.size()
				points.append(p*r)
				normals.append(p)
				paints.append(Bank.INK.lerp(SEA,1.-t))
				seeds.append(Vector2(u,t))
				origins.append(Vector2.ZERO)
				if j>0 and i>0:
					var above:=previous_row+i
					indices.append_array(PackedInt32Array([above-1,above,offset,above-1,offset,offset-1]))
				rib.append(p*(r+.004))
				sizes.append((.023 if j==0 else .009)*(.36+.64*sin(PI*u)))
			previous_row=this_row
			if j in [0,3,8]:rail(rib,sizes,Bank.VEIN if j==0 else METAL,.75,7)
		return _seal()
