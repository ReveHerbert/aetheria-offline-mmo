extends RefCounted

# Tidelines. Fitted over the local shells of eight animated families.
# Call on a named boss after dressing it and before collecting pick meshes.
# The limb clip and the owner's scale are inherited from the fitted surface.
static var _forms:Dictionary={}
static var _alloy:StandardMaterial3D
const CAST_REVISION:="9228A8D3401C"

# Pull in only the current encounter. Check every attachment before sharing
# the set, so missing parts and older editions use the sculptor as a unit.
static func _restore(asset:String,site:int,anchors:Array)->void:
	var path:="res://assets/tideplate/%02d.res"%site
	# Four other captains use this same pier. Each has a different rig.
	if site==9 and asset!="beastD":path="res://assets/tideplate/wave_%s.res"%asset
	if not ResourceLoader.exists(path):return
	var castings:=load(path) as Resource
	if not castings or castings.get_meta("revision","")!=CAST_REVISION:return
	if castings.get_meta("asset","")!=asset or castings.get_meta("site",-1)!=site:return
	var parts=castings.get_meta("plates",{})
	if not parts is Dictionary or parts.size()!=anchors.size():return
	for number in anchors:
		var piece=parts.get(number)
		if not piece is ArrayMesh or piece.get_surface_count()!=1:return
		if not piece.surface_get_material(0) is StandardMaterial3D:return
	for number in anchors:
		_forms["%s/%d/%d"%[asset,site,number]]=parts[number]

var _p:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _idx:=PackedInt32Array()
var _iron:Color
var _lip:Color
var _inlay:Color
var _site:int
var _serial:=0

static func fit(figure:Node3D,asset:String,site:int)->void:
	if site<0 or site>=21:return
	# These are the visible imported mesh nodes, not the shared rest meshes.
	var anchors:Array
	match asset:
		"belldiver":anchors=[5,27,33]
		"beastC":anchors=[47,24,46]
		"beastD","beastW":anchors=[6,13]
		"beastS":anchors=[8]
		"beastJ":anchors=[3]
		"velis":anchors=[132]
		"vaelora":anchors=[15,21]
		_:return
	if not _forms.has("%s/%d/%d"%[asset,site,anchors[0]]):
		_restore(asset,site,anchors)
	for number in anchors:
		var parent:=figure.find_child("Joint%d"%number,true,false) as MeshInstance3D
		if not parent or not parent.visible or not parent.mesh:continue
		var label:="Tideplate%d"%number
		if parent.has_node(NodePath(label)):continue
		var key:="%s/%d/%d"%[asset,site,number]
		if not _forms.has(key):
			var artisan=new()
			_forms[key]=artisan._forge(asset,site,number)
		var shield:=MeshInstance3D.new()
		shield.name=label
		shield.mesh=_forms[key]
		parent.add_child(shield)

func _forge(asset:String,site:int,joint:int)->ArrayMesh:
	_site=site
	# Darkened nickel, sea bronze and worked shell. The ridges catch scene
	# lighting. The incised channels stay dull even under the portal light.
	_iron=Color("#354b56")
	_lip=Color("#ac976c")
	_inlay=Color("#719e92")
	if site==18:
		_iron=Color("166064")
		_lip=Color("eac581")
		_inlay=Color("98fff1")
	elif site==19:
		_iron=Color("513758")
		_lip=Color("ead7c0")
		_inlay=Color("da9def")
	elif site==20:
		_iron=Color("442f2b")
		_lip=Color("d9934c")
		_inlay=Color("ffc45a")
	elif site in [1,4,14,16,17]:
		_iron=Color("#384c66")
		_lip=Color("#b1beb9")
		_inlay=Color("#6594a5")
	elif site in [3,6,8,10,13]:
		_iron=Color("#27474a")
		_lip=Color("#a1a48e")
		_inlay=Color("#699989")
	var s:float=-1. if joint in [6,15,24,27] else 1.
	match asset:
		"belldiver":
			if joint==5:
				# The upper shell opens on Joint3. Leave the old bell free.
				for side in [-1.,1.]:
					_lames(Vector3(0,.01,-.08),Vector3(1.09,.49,.87),side,1.31,.78,1.13,1.33,3)
			else:
				_lames(Vector3(s*.326,.008,.283),Vector3(.326,.223,.43),s,1.45,.99,1.44,1.79,2)
		"beastC":
			if joint==47:
				# Leave the pearl valves and the moving crusher uncovered.
				for side in [-1.,1.]:
					_lames(Vector3(0,.033,.052),Vector3(1.098,.464,.837),side,1.04,.55,.99,1.12,2)
			else:
				_lames(Vector3(s*.30,.055,.123),Vector3(.32,.204,.254),s,1.31,1.08,1.51,1.78,2)
		"beastD":
			# The pauldron follows the foreleg through a turn. In particular,
			# site 14 keeps its existing wing and head clearance.
			_lames(Vector3(s*.171,.377,-.035),Vector3(.402,.376,.406),s,1.27,1.14,1.35,1.88,3)
			_lames(Vector3(s*.49,.127,-.36),Vector3(.259,.316,.329),s,1.57,.82,.59,1.21,2)
		"beastW":
			_lames(Vector3(s*.108,.063,-.054),Vector3(.237,.262,.245),s,1.33,1.14,1.37,1.97,3)
		"vaelora":
			# The Rimeheart lives on the neck and head, beyond these sockets.
			_lames(Vector3(s*.087,.05,-.015),Vector3(.318,.341,.351),s,1.25,1.16,1.34,2.13,4)
		"beastS":
			# Split gorget at three separate sections of the S-shaped neck.
			# Its forward seam opens below the moving mandible.
			for side in [-1.,1.]:
				_shell(Vector3(-.005,1.099,.266),Vector3(.489,.36,.484),side,1.035,.922,.36,.83)
				_shell(Vector3(-.025,1.303,.378),Vector3(.442,.32,.449),side,1.127,.918,.36,.91)
				_shell(Vector3(-.035,1.478,.446),Vector3(.361,.27,.39),side,1.246,.88,.36,.86)
		"beastJ","velis":
			# Broken arcs around the bell instead of a solid ring over the eye.
			var glass:=asset=="velis"
			var c:=Vector3(-.02,-.26,.012) if glass else Vector3(-.012,.874,.0)
			var r:=Vector3(1.386,1.32,1.386) if glass else Vector3(.589,.695,.589)
			for side in [-1.,1.]:
				for j in 3:
					var high:=.92 if glass else 1.19
					_lames(c,r,side,.795+.868*j,.423,high-.09*(j%2),.766+.063*j,2)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_p
	arrays[Mesh.ARRAY_NORMAL]=_n
	arrays[Mesh.ARRAY_COLOR]=_c
	arrays[Mesh.ARRAY_INDEX]=_idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if not _alloy:
		_alloy=StandardMaterial3D.new()
		_alloy.vertex_color_use_as_albedo=true
		_alloy.vertex_color_is_srgb=true
		_alloy.metallic=.59
		_alloy.roughness=.463
		_alloy.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,_alloy)
	return mesh

# Articulated courses overlap from crown to elbow. The successive rims
# retreat toward the rear so the silhouette breaks diagonally in profile.
func _lames(center:Vector3,r:Vector3,side:float,heading:float,arc:float,top:float,span:float,count:int)->void:
	var height:=span/count
	for j in range(count-1,-1,-1):
		var f:=float(j)/(count-1)
		_shell(center,r*(1.064-.047*f),side,heading+.104*f,arc*(1.-.104*f),top-j*height,height*1.225)

# Dished, double-beveled plate. The last two sections return the rolled
# lower lip into shadow. The pitch changes with the edge and the site.
const U:=[-1.,-.975,-.935,-.903,-.86,-.77,-.66,-.56,-.44,-.34,-.25,-.145,-.057,0.,.057,.145,.25,.34,.44,.56,.66,.77,.86,.903,.935,.975,1.]
const V:=[0.,.055,.133,.252,.407,.54,.676,.747,.778,.813,.844,.883,.914,.947,.982,1.,1.018,1.027]
const RELIEF:=[-.134,-.036,.013,.046,.069,.074,.072,.062,.047,.048,.067,.068,.054,.084,.093,.069,.001,-.127]

func _shell(center:Vector3,r:Vector3,s:float,az:float,arc:float,top:float,span:float)->void:
	var base:=_p.size()
	var width:=U.size()
	var size:=minf(r.x,minf(r.y,r.z))
	var seed:=_site*.91+_serial*1.327+s*.37
	var point:=.246+.052*sin(seed)
	_serial+=1
	for j in V.size():
		var v:float=V[j]
		for i in width:
			var u:float=U[i]
			var edge:=absf(u)
			var keeled:=maxf(0.,1.-edge*2.7)
			var sweep:=.149*v*v+.032*sin(seed)
			var a:=s*(az+arc*(u*(.935+.072*v-.173*maxf(0.,v-.72)*3.)+sweep))
			var notch:=.041*sin(9.*u+seed)*smoothstep(.72,.99,v)
			var b:=top-span*(v*(.913+point*keeled-.115*edge*edge+.161*u)+notch)
			var unit:=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
			var normal:Vector3=(unit/r).normalized()
			var lip:float=RELIEF[j]
			var patina:=.5+.5*sin(u*39.+seed*21.+j*.861)*sin(u*19.-v*11.)
			# Narrow folded arris and two chiselled flutes on each side.
			var flute:float=1. if i in [7,11,15,19] else 0.
			var relief:=lip+(.078*keeled-.032*flute+.005*sin(u*18.+.8*v)+.005*patina)*sin(PI*v)
			if edge>.99:relief-=.156
			elif edge>.97:relief-=.021
			elif edge>.92:relief+=.012
			var col:=_iron.lerp(_inlay,.18*patina).lightened(.081*keeled)
			if j in [2,3,4,5,6,7]:
				if flute>0.:col=col.darkened(.48)
				if i in [8,18]:col=col.lerp(_inlay,.49)
				if i==13:col=col.lerp(_lip,.8)
			if j in [8,9] or i in [3,width-4]:col=col.darkened(.53)
			if j==10 and edge<.68:col=_inlay
			if j in [13,14] or i in [2,width-3]:col=_lip.lerp(_inlay,.31*patina)
			if j>=16 or j<2 or edge>.97:col=_iron.darkened(.61)
			col=col.darkened(.084*patina)
			_put(center+unit*r+normal*(size*relief),normal,col)
			if i and j:_face(_p.size()-width-2,width,s)
	# Surface derivatives include the bevels, recesses and central arris.
	for j in V.size():
		for i in width:
			var k:=base+j*width+i
			var du:=_p[k+int(i<width-1)]-_p[k-int(i>0)]
			var dv:=_p[k+width*int(j<V.size()-1)]-_p[k-width*int(j>0)]
			var n:=dv.cross(du)*s
			if n.length_squared()>1e-16:_n[k]=n.normalized()
	for column in [6,20]:
		var k:int=base+6*width+column
		var cap:=minf(.022*size,.029*span*size)
		_stud(_p[k],_n[k],cap)

func _put(p:Vector3,n:Vector3,c:Color)->void:
	_p.append(p)
	_n.append(n)
	_c.append(c)

func _face(k:int,stride:int,s:float)->void:
	var a:=k+1 if s>0. else k+stride
	var b:=k+stride if s>0. else k+1
	_idx.append_array(PackedInt32Array([k,a,b,b,a,k+stride+1]))

func _stud(p:Vector3,n:Vector3,r:float)->void:
	var x:=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
	var y:=n.cross(x)
	for ring in 3:
		var radial:float=[1.,.79,.035][ring]
		var height:float=[-.21,.35,.572][ring]
		for i in 9:
			var q:Vector3=x*cos(TAU*i/8.)+y*sin(TAU*i/8.)
			_put(p+r*(n*height+radial*q),(n+q*radial).normalized(),_lip.darkened(.25 if not ring else .0))
			if i and ring:_face(_p.size()-11,9,-1.)
