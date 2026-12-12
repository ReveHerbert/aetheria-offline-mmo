extends RefCounted

# A tide clock, a pair of silk gaiters and a moonlit reliquary.
# Add last, after dressing the figure and fitting the riding pose.
const TORSO:=^"Joint0/Joint1/Joint2"
const VIOLET:=Color("#513d72")
const IRIS:=Color("#866daa")
const SHADE:=Color("#201d32")
const SILVER:=Color("#acb9bf")
const BRASS:=Color("#b28a52")
const PALE:=Color("#dfc892")
const OCHRE:=Color("#c98539")
const BRONZE:=Color("#60452a")
const INK:=Color("#142b31")
const JADE:=Color("#306563")
const SEA:=Color("#80b7aa")
const PEARL:=Color("#e2e8dd")
static var _cache:Dictionary={}
static var _paints:Dictionary={}
var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _ix:=PackedInt32Array()

static func dress(figure:Node3D,mask:int)->void:
	if not is_instance_valid(figure):return
	var chest:=figure.get_node_or_null(TORSO) as Node3D
	if not chest:return
	var hip:=chest.get_node_or_null(^"Joint3/Joint4") as Node3D
	var mantle:Node3D
	for child in chest.get_children():
		if child is Node3D and not child is MeshInstance3D and child.position.is_equal_approx(Vector3(0,1.52,-.122)):
			mantle=child
			break
	var silk:bool=(mask&64)!=0
	var seated:=figure.has_node(^"RiderPose")
	_attach(chest,"SeasonBreast",bool(mask&128))
	_attach(mantle,"SeasonMoon",bool(mask&256))
	if not hip:return
	_attach(hip.get_node_or_null(^"Joint5"),"SeasonLeft",silk)
	_attach(hip.get_node_or_null(^"Joint7"),"SeasonRight",silk)
	_attach(hip.get_node_or_null(^"Joint9"),"SeasonPleats",silk and not seated)

static func _attach(pivot:Node3D,label:String,equipped:bool)->void:
	if not pivot:return
	var old:=pivot.get_node_or_null(NodePath(label))
	if not equipped:
		if old:old.free()
		return
	if old:return
	if not _cache.has(label):
		var maker=new()
		_cache[label]=maker._cast(label)
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=_cache[label]
	pivot.add_child(part)

func _cast(label:String)->ArrayMesh:
	match label:
		"SeasonBreast":_cuirass()
		"SeasonMoon":_moon()
		"SeasonPleats":_panels()
		_ :_gaiter(-1. if label=="SeasonLeft" else 1.)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=_p
	a[Mesh.ARRAY_NORMAL]=_n
	a[Mesh.ARRAY_COLOR]=_c
	a[Mesh.ARRAY_INDEX]=_ix
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var metal:=label in ["SeasonBreast","SeasonMoon"]
	if not _paints.has(metal):
		var paint:=StandardMaterial3D.new()
		paint.vertex_color_is_srgb=true
		paint.vertex_color_use_as_albedo=true
		paint.metallic=.63 if metal else .125
		paint.roughness=.352 if metal else .62
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		_paints[metal]=paint
	mesh.surface_set_material(0,_paints[metal])
	return mesh

# Rings of vertices, with separate normal seams at rolled edges.
func _v(p:Vector3,n:Vector3,c:Color)->void:
	_p.append(p)
	_n.append(n.normalized())
	_c.append(c)

func _join(first:int,stride:int,reverse:=false)->void:
	for k in range(first,first+stride-1):
		var b:=k+stride if reverse else k+1
		var c:=k+1 if reverse else k+stride
		_ix.append_array(PackedInt32Array([k,b,c,c,b,k+stride+1]))

func _wire(path:Array,r:float,hue:Color,sides:=5,taper:=.0)->void:
	var x:=Vector3.ZERO
	for j in path.size():
		var d:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		if not j:x=d.cross(Vector3.UP if absf(d.y)<.85 else Vector3.RIGHT).normalized()
		else:x=(x-d*x.dot(d)).normalized()
		var z:=d.cross(x)
		var radius:=r*(1.-taper*pow(float(j)/(path.size()-1),2.))
		for k in sides+1:
			var a:=TAU*k/sides
			var n:=x*cos(a)+z*sin(a)
			_v(path[j]+n*radius,n,hue)
		if j:_join(_p.size()-2*(sides+1),sides+1,true)

func _pearl(p:Vector3,r:Vector3,hue:Color,segments:=9)->void:
	for j in 7:
		var b:=lerpf(-1.544,1.544,j/6.)
		for k in segments+1:
			var a:=TAU*k/segments
			var n:=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
			_v(p+n*r,n/r,hue)
		if j:_join(_p.size()-2*(segments+1),segments+1,true)

# Four deep repoussé courses. The narrower low plate slips under the belt.
func _breast(u:float,t:float)->Vector3:
	var a:=u*1.196
	var w:=.226+.083*t
	var y:=1.066+.412*t+(.038-.072*t)*absf(u)
	var z:=(.214+.084*t)*cos(a)+.03+.013*pow(1.-absf(u),3.)
	return Vector3(w*sin(a),y,z)

func _cuirass():
	for band in 4:
		var border:=[]
		var seam:=[]
		var etch:=[]
		for j in 10:
			var v:=j/9.
			for i in 41:
				var u:=(i-20)/20.
				var t:=(band+v*1.15)/4.-.077*(1.-absf(u))
				var p:=_breast(u,t)
				var n:=Vector3(sin(u*1.33),.16*sin(v*PI),cos(u*1.33))
				var lip:=.007+.012*(1.-v)+.006*sin(v*PI)+.0023*cos(22.*u+.8*v)
				p+=n*(lip if j else -.009)
				var c:=BRONZE.lerp(OCHRE,.48+.17*cos(21.*u)+.17*v)
				if j in [1,8]:c=BRASS
				if j==0 or j==9:c=BRONZE.darkened(.29)
				if absf(u)>.89:c=c.darkened(.42)
				_v(p,n+Vector3.UP*(.19-.26*v),c)
				if j==1:border.append(p+.002*n)
				if j==2:seam.append(p+.001*n)
				if j==3:etch.append(p+n*(.001+.001*sin(u*37.)))
			if j:_join(_p.size()-82,41,true)
		_wire(border,.0056,PALE,6)
		_wire(seam,.0027,INK)
		_wire(etch,.0018,BRASS)
	for s in [-1.,1.]:
		var binding:=[]
		for j in 17:
			var t:=j/16.
			var p:=_breast(.91*s,t)+Vector3(.013*s,.0,.013)
			binding.append(p)
			if j%4==2:_pearl(p+Vector3(.002*s,0,.007),Vector3.ONE*.008,PALE)
		_wire(binding,.009,BRONZE,7)
		# Swept ribs grow from either side of the enamel well.
		for j in 5:
			var rib:=[]
			for i in 13:
				var t:=i/12.
				var u:float=s*(.096+.746*t)
				var h:=.238+.096*j+.314*t+.067*sin(PI*t)
				rib.append(_breast(u,h)+Vector3(.019*u,0,.025-.01*absf(u)))
			_wire(rib,.0057 if j%2==0 else .0038,PALE if j%2==0 else BRASS,6,.71)
	# Patinated tide dial. Its raised inner crescent sits below the beard.
	var center:=Vector3(0,1.227,.317)
	_pearl(center,Vector3(.081,.091,.026),INK,18)
	for r in [.079,.067,.041]:
		var ring:=[]
		for j in 41:
			var a:=TAU*j/40.
			var p:Vector3=center+Vector3(sin(a)*r,cos(a)*r*1.11,.018+(.079-r)*.204)
			ring.append(p)
			if r==.067 and j<40 and j%5==0:_pearl(p,Vector3.ONE*.0046,PEARL,6)
		_wire(ring,.005 if r==.079 else .0027,BRASS if r!=.041 else SEA)
	_pearl(center+Vector3(0,0,.025),Vector3(.023,.037,.013),JADE,12)
	_pearl(center+Vector3(-.006,.007,.036),Vector3(.006,.013,.003),SEA,7)

func _boot(t:float,a:float)->Vector3:
	var y:=-.418+t*.422
	var fold:=.003*cos(a*7.+t*9.)+.002*sin(t*21.+a)
	var r:=.072+.019*t+.008*smoothstep(.72,1.,t)+fold
	return Vector3(sin(a)*r,y,-.002-.018*t+cos(a)*(r*.875))

func _gaiter(s:float):
	# A gathered silk knee above an indigo leather boot.
	for j in 26:
		var t:=j/25.
		for k in 25:
			var a:=TAU*k/24.
			var p:=_boot(t,a)
			var n:=Vector3(sin(a),.094*sin(t*21.+a),cos(a))
			var hue:=SHADE.lerp(VIOLET,.21+.51*t)
			if j>=16:hue=VIOLET.lerp(IRIS,.35+.21*sin(a*7.+2.*t))
			if j in [3,14,16,24]:hue=IRIS
			if j==25:p.x*=.8;p.z*=.68;p.y-=.008
			_v(p,n,hue)
		if j:_join(_p.size()-50,25,true)
	for t in [.114,.556,.658,.921]:
		var rim:=[]
		for k in 29:
			var a:=TAU*k/28.
			rim.append(_boot(t,a)+.003*Vector3(sin(a),0,cos(a)))
		_wire(rim,.0034,SILVER if t!=.658 else BRASS)
	for side in [-1.,1.]:
		var lace:=[]
		for k in 28:
			var t:=k/27.
			var a:float=s*.44+.26*side*sin(t*PI*3.)
			lace.append(_boot(.115+.79*t,a)+Vector3(.003*sin(a),0,.005*cos(a)))
		_wire(lace,.0026,IRIS if side==s else SILVER,5)
	# A scalloped vamp above the original sole. Its underside stays clear.
	for j in 10:
		var t:=j/9.
		var z:=.074+.15*t
		var h:float=-.393-.071*sqrt(t)
		for k in 17:
			var a:=(k-8)*.184
			var w:=.079-.018*t*t
			var p:=Vector3(w*sin(a)-s*.016*t,h-.041*(1.-cos(a)),z)
			_v(p,Vector3(sin(a),cos(a),.23),SILVER if j in [3,8] else VIOLET.lerp(SHADE,.14+.32*t))
		if j:_join(_p.size()-34,17)

# Lapped, split overskirt facings show the trouser embroidery below the
# long coat on foot. The seated cut exposes the two separate leg pieces.
func _panel(t:float,u:float,s:float)->Vector3:
	var phi:=s*(.47+.159*(1.-t)+u*(.29-.065*t))
	var y:=.181+.829*t+.045*absf(u)*(1.-t)
	var width:=lerpf(.498,.247,t)
	var z:=lerpf(.354,.218,t)
	return Vector3(width*sin(phi),y,z*cos(phi)+.023+.008*sin(u*7.+1.9*t))

func _panels():
	for s in [-1.,1.]:
		for j in 17:
			var t:=j/16.
			for k in 13:
				var u:=(k-6)/6.
				var p:=_panel(t,u,s)
				var c:=VIOLET.lerp(SHADE,.36+.17*sin(u*7.+1.9*t))
				if k in [0,12] or j in [0,16]:c=SHADE
				if k in [1,11]:c=IRIS
				_v(p,Vector3(.49*s+.17*u,.18,1.),c)
			if j:_join(_p.size()-26,13,s>0.)
		for e in [-1.,1.]:
			var line:=[]
			var strand:=[]
			for k in 49:
				var t:=k/48.
				line.append(_panel(t,.861*e,s)+Vector3(0,0,.004))
				strand.append(_panel(t,.50*e*sin(t*PI*6.),s)+Vector3(0,0,.006))
			_wire(line,.0031,SILVER)
			_wire(strand,.0032,IRIS if e==s else SEA)
		for i in 6:
			var t:=(i+.5)/6.
			_pearl(_panel(t,0.,s)+Vector3(0,0,.003),Vector3(.009,.021,.006),SILVER if i%2 else JADE,7)

# Closed ceremonial scabbard. All details move with the cloak pivot.
func _axis(t:float)->Vector3:
	return Vector3(-.291+.622*t,-.126-.759*t,-.306-.113*t-.021*sin(t*PI))

func _moon():
	var forward:=(_axis(1.)-_axis(0.)).normalized()
	var normal:=Vector3.FORWARD
	var side:=forward.cross(normal).normalized()
	normal=side.cross(forward).normalized()
	var ends:=[-.025,.0,.033,.052,.095,.135,.275,.49,.695,.84,.9,.928,.953,.974,1.]
	var widths:=[.039,.056,.055,.049,.048,.045,.043,.039,.037,.032,.029,.03,.021,.014,.002]
	for j in ends.size():
		var t:float=ends[j]
		for k in 17:
			var a:=TAU*k/16.
			var n:=side*sin(a)+normal*cos(a)
			var p:Vector3=_axis(t)+widths[j]*(side*sin(a)+.598*normal*cos(a))
			var hue:=PEARL if j in [1,3,11,13,14] else SILVER.lerp(PEARL,.52)
			if j in [2,10]:hue=BRASS
			if j in [0,4,12]:hue=INK
			_v(p,n,hue)
		if j:_join(_p.size()-34,17)
	for s in [-1.,1.]:
		var channel:=[]
		for k in 33:
			var t:=.04+.866*k/32.
			var w:=.046-.015*t
			channel.append(_axis(t)+normal*(.66*w)+side*(s*w*(.41+.20*sin(t*PI*7.))))
		_wire(channel,.0037,JADE,6,.42)
	# A pale lunar crescent curved back around the cabochon.
	var center:=_axis(-.028)
	for j in 33:
		var a:=(j-16)*.136
		var sweep:=side*sin(a)+forward*cos(a)
		var p:=center+side*.119*sin(a)+forward*(.065*cos(a)-.039)
		var w:=.024*pow(sin(PI*j/32.) if j not in [0,32] else .0,.66)+.002
		for k in 11:
			var b:=TAU*k/10.
			var n:=sweep*cos(b)+normal*sin(b)
			_v(p+n*w,n,PALE if k in [0,5,10] else PEARL)
		if j:_join(_p.size()-22,11)
	_wire([_axis(-.225),_axis(-.14),center],.022,INK,12)
	for k in 9:
		var ring:=[]
		for j in 13:
			var b:=TAU*j/12.
			ring.append(_axis(-.203+.018*k)+.023*(side*cos(b)+normal*sin(b)))
		_wire(ring,.0037,PALE if k in [0,8] else SILVER)
	_pearl(_axis(-.233),Vector3(.034,.042,.032),PEARL)
	_pearl(center+normal*.026,Vector3(.032,.032,.023),BRASS)
	_pearl(center+normal*.041,Vector3(.022,.022,.017),JADE)
	for t in [.18,.64]:
		# Short dark keepers into the folds, with a pair of brass rivets.
		for s in [-1.,1.]:
			var p:Vector3=_axis(t)+side*s*.034
			_wire([p+normal*.014,p+side*s*.036,p+side*s*.047-normal*.154],.012,INK,7)
			_pearl(p+normal*.025,Vector3.ONE*.008,PALE,6)
