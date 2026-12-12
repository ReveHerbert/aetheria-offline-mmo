extends RefCounted

# One indexed mesh per animated joint. All sculptors work in saddle space.
var _forms := {}
var _active: Dictionary
var _center := Vector3.ZERO

func _init() -> void:
	part("body")

func part(key:String,pivot:Vector3=Vector3.ZERO) -> void:
	if not _forms.has(key):
		_forms[key]={"pivot":pivot,"p":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"tags":PackedVector2Array(),"c":PackedColorArray(),"idx":PackedInt32Array()}
	_active=_forms[key]
	_center=_active.pivot

func point(p:Vector3,n:Vector3,uv:Vector2,col:Color,kind:int) -> int:
	var i:int=_active.p.size()
	_active.p.append(p-_center)
	_active.n.append(n.normalized() if n.length_squared()>.0000001 else Vector3.UP)
	_active.uv.append(uv)
	_active.tags.append(Vector2(kind,0))
	_active.c.append(col)
	return i

func tri(a:int,b:int,c:int) -> void:
	_active.idx.append(a)
	_active.idx.append(b)
	_active.idx.append(c)

func _cell(i:int,stride:int) -> void:
	tri(i-stride-1,i-stride,i)
	tri(i-stride-1,i,i-1)

func ball(p:Vector3,radii:Vector3,col:Color,kind:int=0,rot:Vector3=Vector3.ZERO,sides:int=14) -> void:
	var basis:=Basis.from_euler(rot)
	var r:=radii.abs().max(Vector3.ONE*.0001)
	var rows:=maxi(4,(sides+1)/2)
	for j in rows+1:
		var t:=float(j)/rows
		var h:=(t-.5)*PI
		for i in sides+1:
			var u:=float(i)/sides
			var d:=Vector3(cos(u*TAU)*cos(h),sin(h),sin(u*TAU)*cos(h))
			var v:=point(p+basis*(d*r),basis*(d/r),Vector2(u,t),col,kind)
			if i and j:
				if j>1:tri(v-sides-2,v-sides-1,v)
				if j<rows:tri(v-sides-2,v,v-1)

func _section(r:Variant) -> Vector2:
	return r if r is Vector2 else Vector2.ONE*float(r)

func tube(points:Array,radii:Array,col:Color,kind:int=0,sides:int=10) -> void:
	assert(points.size()==radii.size() and points.size()>1)
	var last:=points.size()-1
	var sub:=3 if last>1 else 1
	var spine:=PackedVector3Array()
	var widths:=PackedVector2Array()
	for i in last*sub+1:
		var a:=mini(i/sub,last-1)
		var t:=float(i-a*sub)/sub
		var p:Vector3=points[a]
		spine.append(p.cubic_interpolate(points[a+1],points[maxi(a-1,0)],points[mini(a+2,last)],t))
		widths.append(_section(radii[a]).lerp(_section(radii[a+1]),t).max(Vector2.ONE*.00015))
	var right:=Vector3.RIGHT
	var forward:=Vector3.BACK
	for i in spine.size():
		var l:=maxi(i-1,0)
		var h:=mini(i+1,spine.size()-1)
		var tangent:=spine[h]-spine[l]
		if tangent.length_squared()>.0000001:forward=tangent.normalized()
		right=right.slide(forward)
		if right.length_squared()<.0001:
			right=(Vector3.UP if absf(forward.y)<.9 else Vector3.BACK).slide(forward)
		right=right.normalized()
		var up:=forward.cross(right)
		var r:=widths[i]
		var slope:=(widths[h]-widths[l])/maxf(.0001,tangent.length())
		for j in sides+1:
			var u:=float(j)/sides
			var x:=cos(u*TAU)
			var y:=sin(u*TAU)
			var n:=right*x/r.x+up*y/r.y-forward*(x*x*slope.x/r.x+y*y*slope.y/r.y)
			var v:=point(spine[i]+right*x*r.x+up*y*r.y,n,Vector2(u,float(i)/(spine.size()-1)),col,kind)
			if i and j:_cell(v,sides+1)
		if i==0 or i==spine.size()-1:
			var cap:=int(_active.p.size())-sides-1
			for j in range(1,sides-1):
				if i:tri(cap,cap+j+1,cap+j)
				else:tri(cap,cap+j,cap+j+1)

func blade(a:Vector3,control:Vector3,tip:Vector3,width:float,col:Color,kind:int=0,normal:Vector3=Vector3.UP) -> void:
	var side:=(tip-a).cross(normal)
	if side.length_squared()<.00001:side=(tip-a).cross(Vector3.BACK if absf((tip-a).normalized().z)<.85 else Vector3.RIGHT)
	side=side.normalized()
	for i in 9:
		var t:=i/8.
		var p:=a.lerp(control,t).lerp(control.lerp(tip,t),t)
		var axis:=(control-a).lerp(tip-control,t).normalized()
		var top:=side.cross(axis).normalized()
		var radius:=width*(.28+.86*sin(PI*pow(t,.82)))*pow(maxf(.00005,1.-t),.56)
		for j in 7:
			var theta:=TAU*j/6.
			var dx:=sin(theta)
			var dy:=cos(theta)
			var edge:=absf(dx)
			var q:=p+radius*(side*dx+top*(dy*.19-.16*edge))
			var n:=top*dy+side*(dx*.38+.32*signf(dx)*dy)
			var v:=point(q,n,Vector2(j/6.,t),col.lerp(Color.WHITE,.085*maxf(0.,dy)),kind)
			if i and j:_cell(v,7)

func _axes(axis:Vector3) -> Basis:
	var z:=axis.normalized()
	var x:=(Vector3.UP if absf(z.y)<.9 else Vector3.RIGHT).cross(z).normalized()
	return Basis(x,z.cross(x),z)

func gem(base:Vector3,tip:Vector3,radius:float,col:Color,kind:int=3) -> void:
	var b:=_axes(tip-base)
	for i in 6:
		var angle:=i*PI/3.
		var edge:=b.x*cos(angle)+b.y*sin(angle)
		var other:=b.x*cos(angle+PI/3.)+b.y*sin(angle+PI/3.)
		var normal:=(edge+other).normalized()
		var a:=base+edge*radius*.72
		var d:=base+other*radius*.72
		var p:=base.lerp(tip,.68)+edge*radius
		var q:=base.lerp(tip,.68)+other*radius
		var tint:=col.lerp(Color.WHITE,.054*(i%3))
		var v:=point(a,normal,Vector2(0,0),tint,kind)
		point(d,normal,Vector2(1,0),tint,kind)
		point(q,normal,Vector2(1,.68),tint,kind)
		point(p,normal,Vector2(0,.68),tint,kind)
		tri(v,v+1,v+2)
		tri(v,v+2,v+3)
		var peak:=(q-p).cross(tip-p).normalized()
		v=point(p,peak,Vector2(0,.68),tint,kind)
		point(q,peak,Vector2(1,.68),tint,kind)
		point(tip,peak,Vector2(.5,1),col.lerp(Color.WHITE,.44),kind)
		tri(v,v+1,v+2)
		v=point(base,-b.z,Vector2.ZERO,col,kind)
		tri(v,v-6,v-7)

func ring(center:Vector3,axis:Vector3,radius:float,wire:float,col:Color,kind:int=2) -> void:
	var frame:=_axes(axis)
	var steps:=32 if radius>.12 else 18
	for i in steps+1:
		var u:=float(i)/steps
		var outward:=frame.x*cos(TAU*u)+frame.y*sin(TAU*u)
		for j in 7:
			var n:=outward*cos(TAU*j/6.)+frame.z*sin(TAU*j/6.)
			var v:=point(center+outward*radius+n*wire,n,Vector2(u,j/6.),col,kind)
			if j and i:_cell(v,7)

func finish() -> Dictionary:
	var built:={}
	for key in _forms:
		var f:Dictionary=_forms[key]
		if f.idx.is_empty():continue
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=f.p
		arr[Mesh.ARRAY_NORMAL]=f.n
		arr[Mesh.ARRAY_TEX_UV]=f.uv
		arr[Mesh.ARRAY_TEX_UV2]=f.tags
		arr[Mesh.ARRAY_COLOR]=f.c
		arr[Mesh.ARRAY_INDEX]=f.idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		built[key]=[mesh,f.pivot]
	return built

