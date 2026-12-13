extends MeshInstance3D

# Motion samples stay in world space. A bank or a dive leaves the wake
# on the former track. The shader never rotates it with the new heading.
const SEA:=[1,3,19,20,21,22,23,24,25,29,30,33,35]
const DRAKE:=preload("res://code/mount_stature.gd").DRAGONS
const COAT:=["ffcd82","3fcdc9","48c5a5","91b7ea","7cb582","899dcd","cbc2a0","9cdee8","3fac92","62af8f","e3ba83","eb8763",
	"fd9b5b","87f2c9","72b6f2","d8faf4","bf74af","f27e3f","fddd79","6ac6a3","e39b5c","82be6c","bca265","63cabf",
	"5694bf","f6c68f","aa82b8","82bfbd","edc55b","91cbc7","aacfc6","acade9","ff9e59","88e9ff","bce685","ffa246","a5d6fa"]
const COUNT:=22
const STEP:=1./28.
static var web:ArrayMesh
var port:=PackedVector3Array()
var starboard:=PackedVector3Array()
var carrier:Node3D
var sheet:=ShaderMaterial.new()
var clock:=0.
var debt:=0.
var pressure:=0.
var id:int
var wing:float

func rig(mount:Node3D,species:int)->void:
	id=species
	carrier=mount
	name="Spindrift"
	if web==null:
		var s:=SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for side in [-1,1]:
			for branch in 3:
				for i in COUNT-1:
					for k in [0,1,2,2,1,3]:
						var u:float=(i+int(k/2))/float(COUNT-1)
						s.set_uv(Vector2(u,float(k%2)))
						s.set_uv2(Vector2(float(side),float(branch)))
						s.add_vertex(Vector3(float(side),float(k%2),u))
		s.index()
		web=s.commit()
	mesh=web
	sheet.shader=preload("res://code/spindrift.gdshader")
	sheet.set_shader_parameter("tincture",Color(COAT[id]))
	sheet.set_shader_parameter("flow",0 if id in SEA else 1 if id in DRAKE or id in [17,18,28,31] else 2)
	material_override=sheet
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	top_level=true
	custom_aabb=AABB(Vector3(-48,-48,-48),Vector3.ONE*96)
	wing=1.73 if id in DRAKE else 1.46 if id==33 else 1.91 if id==35 else 1.07 if id in [1,3,17,18,28,31] else .66 if id in SEA else .4
	port.resize(COUNT)
	starboard.resize(COUNT)
	visible=false

func stop()->void:
	visible=false
	pressure=0.
	debt=0.

func sail(speed:float,lift:float,down:float,phase:float,dt:float)->void:
	var drive:=lift*smoothstep(.15,.83,speed+.59*down)
	pressure=lerpf(pressure,drive,1.-exp(-dt*(9. if drive>pressure else 4.)))
	if pressure<.015 and drive>.0:
		visible=false
		return
	if pressure<.015 or lift<.03:
		stop()
		return
	var size:=carrier.global_basis.x.length()
	global_position=carrier.global_position
	var beat:=sin(phase-.22)
	var y:=.74+.12*beat if id in SEA else 1.2+.22*beat if wing>=1. else .71+.059*beat
	var socket:=Vector3(wing+.05*cos(phase),y,-.41 if id in DRAKE else -.18 if wing>=1. else -.39)
	var a:=carrier.to_global(socket)
	socket.x=-socket.x
	var b:=carrier.to_global(socket)
	if not visible or port[0].distance_to(a)>maxf(2.4,size*.61) or dt>.18:
		port.fill(a)
		starboard.fill(b)
		debt=0.
		visible=true
	debt+=dt
	# Fixed spacing in time keeps the afterglow independent of FPS.
	while debt>=STEP:
		debt-=STEP
		for i in range(COUNT-1,1,-1):
			port[i]=port[i-1]
			starboard[i]=starboard[i-1]
		var f:=clampf(1.-debt/dt,0.,1.)
		port[1]=port[0].lerp(a,f)
		starboard[1]=starboard[0].lerp(b,f)
	port[0]=a
	starboard[0]=b
	clock=fmod(clock+dt,256.)
	sheet.set_shader_parameter("left_bank",port)
	sheet.set_shader_parameter("right_bank",starboard)
	sheet.set_shader_parameter("stream",Vector4(clock,size,pressure,down))
