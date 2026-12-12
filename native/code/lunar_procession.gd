extends "res://code/ivory_drake.gd"

# A crash of suspended nacre beyond the two lunar courts. Ribs and the
# needles suspended from them are one indexed mesh in each court.
const GLASS:=preload("res://code/lunar_procession.gdshader")
const QUARTZ:=Color("#89bed5")
const TARNISH:=Color("#4a6573")
const ECHO:=Color("#95dcca")
static var carved:={}
var throne:=false

func install(court: Node3D, high:bool) -> ShaderMaterial:
	throne=high
	if not carved.has(high):
		solid.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s:float in [-1.,1.]:
			_wreath(s)
		carved[high]=solid.commit()
	var sculpture:=MeshInstance3D.new()
	sculpture.name="TheDrawnTide" if high else "ShardsOfWinter"
	sculpture.mesh=carved[high]
	var matter:=ShaderMaterial.new()
	matter.shader=GLASS
	matter.set_shader_parameter("tarnish",preload("res://art/etching.webp"))
	matter.set_shader_parameter("eclipse",high)
	sculpture.material_override=matter
	sculpture.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	court.add_child(sculpture)
	return matter

func _wreath(s:float) -> void:
	var start:=Vector3(2.19+s*2.35,-.3,-7.59)
	var first:=Vector3(2.19+s*4.05,.64,-7.87)
	var second:=Vector3(2.19+s*5.25,1.98,-8.32)
	var last:=Vector3(2.19+s*(4.21 if throne else 6.01),4.98,-9.54)
	_quill([start,first,second,last],.21,.004,TARNISH,Finish.HORN,36,14)
	for i in 12:
		var t:float=.105+.061*i
		var point:=start.bezier_interpolate(first,second,last,t)
		var rib:=Vector3(s*(1.3+.64*sin(t*4.)),.25+.49*t,-.47)
		var bend:=Vector3(s*(2.06 if throne else 1.77),1.01+t*.77,-.32)
		var peak:=point+Vector3(s*(1.33 if throne else 2.4),1.45+t*1.94,-1.16)
		if throne:
			rib.y-=.53
			bend.x+=.7*s
		var u:=float(i)/11.
		var glaze:=TARNISH.lerp(QUARTZ,.36+u*.58)
		var gap:=Vector3(0,0,.112)
		_quill([point,point+rib,point+bend,peak],.135-.057*u,.003,glaze,Finish.HORN,23,9)
		_quill([point+gap,point+rib+gap,point+bend+gap*.5,peak],.018,.002,CREST_COLOR,Finish.BRASS,24,6)
		if i%2!=0:continue
		var origin:=point.bezier_interpolate(point+rib,point+bend,peak,.42)
		var depth:=.43+.164*(i%4)
		var drop:=origin-Vector3.UP*depth
		_quill([origin,origin-Vector3.UP*.13,drop+Vector3.UP*.14,drop],.008,.003,GOLD,Finish.BRASS,8,5)
		_bead(drop,Vector3(.034,.094,.034),ECHO,Finish.LIGHT)
	# Remnants of dawn when the light catches the inner bevel.
	for i in 19:
		var t:float=(i+.5)/20.
		var x:float=1.67+2.01*t
		var p:=Vector3(2.19+s*x,.49+sin(t*PI)*.57,-7.13-.32*t)
		var top:=p+Vector3(s*(.19+.23*t),.41+.36*sin(i*1.41),-.24)
		_quill([p,p+Vector3(.1*s,.16,-.16),top-Vector3.UP*.087,top],.049,.002,QUARTZ,Finish.PEARL,12,6,true)

const CREST_COLOR:=Color("#c1cbbf")
