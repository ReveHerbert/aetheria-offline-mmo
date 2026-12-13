extends RefCounted

# One low, rooted canopy per motif. All waves of the same kind share a
# mesh. The cast clock drives the unfurling, including in paused raids.
static var beds:Dictionary={}
static var lacquer:ShaderMaterial
const TONAL:=[
	["103e51","42bcca","c4ffea"],["481c13","e18b37","fff7ad"],
	["10342a","61b049","e5fc94"],["163568","48b3e4","d1ffff"],
	["263221","9276d5","ffefd5"],["123941","78d1b3","ffdc87"]]

static func raise_bed(kind:int,radius:float,origin:Vector3)->MeshInstance3D:
	if not beds.has(kind):beds[kind]=grow(kind)
	var o:=MeshInstance3D.new()
	o.name="Littoral"
	o.mesh=beds[kind]
	o.scale=Vector3(radius,minf(1.35,radius*.53),radius)
	o.rotation.y=-TAU*preload("res://code/salt_shore.gd").phase(origin)
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin=.14
	return o

static func grow(kind:int)->ArrayMesh:
	if not lacquer:
		lacquer=ShaderMaterial.new()
		lacquer.shader=preload("res://code/salt_garden.gdshader")
	var seedling:=RandomNumberGenerator.new()
	seedling.seed=7103+kind
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water:=kind==0 or kind==5
	var moss:=Color(TONAL[kind][0])
	var petal:=Color(TONAL[kind][1])
	var pollen:=Color(TONAL[kind][2])
	for i in (46 if water else 29):
		var angle:=i*2.399963+seedling.randf_range(-.12,.12)
		var ray:=Vector3(cos(angle),0,sin(angle))
		var side:=ray.cross(Vector3.UP)
		var shore:=seedling.randf_range(.73,.97)
		if kind<4:shore*=preload("res://code/salt_shore.gd").reach(angle)
		var foot:=ray*shore
		var h:=seedling.randf_range(.19,.62)
		var start:=seedling.randf_range(.0,.48)
		if water:
			# Interrupted, curling spray. Each crest fans away from its foot.
			var drift:=side*seedling.randf_range(.056,.16)-ray*.09
			var prev:=foot
			var edge:=foot+ray*.035
			for j in range(1,8):
				var t:=j/7.
				var tip:=foot+drift*t+Vector3.UP*h*(t-.8*t*t)*1.65
				var next:=tip+ray*(.033*(1.-t)+.004)+Vector3.UP*.046*sin(t*PI)
				if j<6 or j==7:
					blade(surface,prev,edge,tip,next,petal.lerp(pollen,t),start)
				prev=tip
				edge=next
			continue
		var high:=foot-ray*.063+side*.043+Vector3.UP*h
		var tilt:=Vector3.UP*(.03+h*.13)+side*.09
		for j in 6:
			var t:=j/6.
			var b:Vector3=foot.lerp(high,t)+tilt*sin(PI*t)
			var e:Vector3=foot.lerp(high,t+.16667)+tilt*sin(PI*(t+.16667))
			var rib:=ray*(.013-.009*t)
			blade(surface,b-rib,b+rib,e-rib,e+rib,moss.lerp(pollen,.25+t*.52),start)
			var dir:=side*(1. if j%2==0 else -1.)
			var hue:=moss.lerp(petal,.33+.63*t)
			var vec:=dir*(.156-.078*t)-ray*.073+Vector3.UP*(.04+h*.25)
			if kind==1 or kind==3:
				blade(surface,b+rib*2.,b-rib*2.,b+vec,b+vec,hue,start)
			else:
				leaf(surface,b,vec,(ray*.041+Vector3.UP*.033)*(1.-.43*t),hue,pollen,start)
		if kind==4 or (kind==2 and i%3==0):
			for j in 5:
				var spread:=ray.rotated(Vector3.UP,1.25663*j)
				var tint:=pollen.lerp(petal,.7 if kind==4 else .18)
				leaf(surface,high,spread*.069+Vector3.UP*.078,spread.cross(Vector3.UP)*.027,tint,pollen,start)
	surface.set_material(lacquer)
	surface.index()
	return surface.commit()

static func leaf(s:SurfaceTool,foot:Vector3,vec:Vector3,span:Vector3,base:Color,light:Color,delay:float)->void:
	var vein:=base.lerp(light,.56).srgb_to_linear()
	var rib:=vec.cross(span).normalized()*.008
	if rib.y<0.:rib=-rib
	var ridge:=foot
	var right:=foot
	var left:=foot
	var dark:=base.srgb_to_linear()*.28
	for j in range(1,8):
		var t:=j/7.
		var curve:=sin(t*PI)
		var arc:=foot+vec*t+Vector3.UP*(.023*curve+.019*t*t)
		var spread:=span*(.88 if j%2==0 else 1.12)*pow(maxf(0.,curve),.87)
		var mid:=arc+rib*curve
		var tint:=dark.lerp(base.srgb_to_linear(),t*.79)
		var tip:=tint.lerp(vein,.17+.18*t)
		for edge in [0,1]:
			var a:=right if edge==0 else left
			var b:=arc-spread if edge==0 else arc+spread
			if edge==1:tint*=.65
			for i in [0,1,2,2,1,3]:
				var axis:bool=(i%2)==0
				s.set_uv(Vector2(delay,0. if axis else 1.))
				s.set_color(tip if axis else tint)
				s.add_vertex((ridge if i==0 else mid) if axis else (a if i==1 else b))
		right=arc-spread
		left=arc+spread
		ridge=mid

static func blade(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,delay:float)->void:
	s.set_uv(Vector2(delay,.5))
	for v:Vector3 in [a,b,c,b,d,c]:
		s.set_color(color.srgb_to_linear().darkened(clampf(.39-v.y*.92,0.,.39)))
		s.add_vertex(v)
