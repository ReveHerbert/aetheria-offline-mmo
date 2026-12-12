extends RefCounted

# Small indexed loft builder for the two sea creatures. All measurements
# are in the rest pose of their own joint. Colour stays in sRGB until the
# fragment stage to preserve the blue differences at the dark end.
const U:=Vector3.UP
const R:=Vector3.RIGHT
const F:=Vector3.BACK
var pos:=PackedVector3Array()
var normal:=PackedVector3Array()
var dye:=PackedColorArray()
var chart:=PackedVector2Array()
var code:=PackedVector2Array()
var faces:=PackedInt32Array()

func finish(material:Material) -> ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=pos
	data[Mesh.ARRAY_NORMAL]=normal
	data[Mesh.ARRAY_COLOR]=dye
	data[Mesh.ARRAY_TEX_UV]=chart
	data[Mesh.ARRAY_TEX_UV2]=code
	data[Mesh.ARRAY_INDEX]=faces
	var form:=ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	form.surface_set_material(0,material)
	pos=PackedVector3Array()
	normal=PackedVector3Array()
	dye=PackedColorArray()
	chart=PackedVector2Array()
	code=PackedVector2Array()
	faces=PackedInt32Array()
	return form

func put(p:Vector3,n:Vector3,c:Color,kind:int,uv:=Vector2.ZERO,weight:=.0) -> void:
	pos.append(p)
	normal.append(n.normalized())
	dye.append(c)
	code.append(Vector2(kind,weight))
	chart.append(uv)

func stitch(cols:int,closed:=false,opposite:=false) -> void:
	var start:=pos.size()-2*cols
	for i in (cols if closed else cols-1):
		var a:=start+i
		var b:=start+(i+1)%cols
		if opposite:
			var swap:=a
			a=b
			b=swap
		faces.append(a)
		faces.append(a+cols)
		faces.append(b)
		faces.append(b)
		faces.append(a+cols)
		faces.append(b+cols)

func bead(center:Vector3,wide:Vector3,up:Vector3,out:Vector3,tint:Color,kind:int,weight:=.0,rings:=7):
	var width:=wide.length_squared()
	var height:=up.length_squared()
	var depth:=out.length_squared()
	for i in rings+1:
		var t:=float(i)/rings
		var a:=(t-.5)*3.125
		for j in 2*rings:
			var b:=PI*j/rings
			var x:=wide*(cos(a)*cos(b))
			var y:=up*sin(a)
			var z:=out*(cos(a)*sin(b))
			put(center+x+y+z,x/width+y/height+z/depth,tint,kind,Vector2(.5*float(j)/rings,t),weight)
		if i:stitch(2*rings,true)

# Transport an elliptic section along a curve. Its thickness can be
# smaller than its face, as on a gill, a chipped tooth or the lip of a fin.
func cord(path:PackedVector3Array,a:float,b:float,tone:Color,tip:Color,kind:int,bulge:=.0,thickness:=1.,across:=U,facets:=7,from:=.0,to:=.0) -> void:
	var last:=path.size()-1
	for i in path.size():
		var t:=float(i)/last
		var d:=path[maxi(i-1,0)].direction_to(path[mini(i+1,last)])
		if absf(across.dot(d))>.985:across=R if absf(d.x)<.72 else F
		across=across.slide(d).normalized()
		var out:=d.cross(across)
		var radius:=lerpf(a,b,t)+bulge*sin(t*PI)
		var slope:=(b-a+bulge*PI*cos(t*PI))/maxf(.001,path[0].distance_to(path[last]))
		var pigment:=tone.lerp(tip,smoothstep(.03,.93,t))
		for j in facets:
			var v:=float(j)/facets
			var x:=across*cos(TAU*v)
			var y:=out*sin(TAU*v)
			var n:=x+y/thickness-d*slope
			put(path[i]+(x+y*thickness)*radius,n,pigment,kind,Vector2(t,v),lerpf(from,to,t))
		if i:stitch(facets,true)

func curl(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r0:float,r1:float,tone:Color,tip:Color,kind:int,bulge:=.0,thickness:=1.,across:=U,steps:=12,facets:=7,from:=.0,to:=.0) -> void:
	var path:=PackedVector3Array()
	for i in steps+1:path.append(a.bezier_interpolate(b,c,d,float(i)/steps))
	cord(path,r0,r1,tone,tip,kind,bulge,thickness,across,facets,from,to)

# Centripetal sampling isn't needed here. The artist-specified sections
# have approximately uniform spacing and a deliberate pinch at either end.
# x is the axial position, y the centre height, z and w the two radii.
func loft(sections:Array,steps:int,columns:int,back:Color,belly:Color,kind:int,flatten:=1.) -> void:
	var last:=sections.size()-1
	for j in last*steps+1:
		var i:=mini(j/steps,last-1)
		var t:=float(j)/steps-i
		var p:Vector4=sections[maxi(i-1,0)]
		var a:Vector4=sections[i]
		var b:Vector4=sections[i+1]
		var q:Vector4=sections[mini(i+2,last)]
		var center:=a.cubic_interpolate(b,p,q,t)
		var radius:=maxf(.001,center.z)
		var rise:=maxf(.001,center.w)
		var dy:=(b.y-a.y)/maxf(.001,b.x-a.x)
		var dr:=(b.z-a.z)/maxf(.001,b.x-a.x)
		var dh:=(b.w-a.w)/maxf(.001,b.x-a.x)
		for k in columns:
			var theta:=TAU*k/columns
			var c:=cos(theta)
			var s:=sin(theta)
			var x:=signf(s)*pow(absf(s),flatten)
			var y:=signf(c)*pow(absf(c),flatten)
			var nx:=signf(s)*pow(absf(s),2.-flatten)/radius
			var ny:=signf(c)*pow(absf(c),2.-flatten)/rise
			var n:=Vector3(nx,ny,-nx*dr*x-ny*(dy+dh*y))
			var hue:=back.lerp(belly,smoothstep(.10,.71,-y))
			var point:=Vector3(x*radius,center.y+rise*y,center.x)
			put(point,n,hue,kind,Vector2(atan2(s,c),center.x))
		if j:stitch(columns,true)
