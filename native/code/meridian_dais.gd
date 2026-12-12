extends Node3D

# Three copies of the same elevated cloister share a single cut-stone mesh.
# All paving and inlay are batched together. Only the glass emits light.
const Mason=preload("res://code/sea_stone.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const INK:=Color("152930")
const SEA:=Color("224b50")
const JADE:=Color("347373")
const SLATE:=Color("485359")
const MARBLE:=Color("b8b59f")
const SALT:=Color("ded2ae")
const BRONZE:=Color("81603c")
const GILT:=Color("bc955a")
const FLAME:=Color("ffc37b")
static var _rose:ArrayMesh
static var _gallery:ArrayMesh
var _a

func _ready()->void:
	if not _rose:
		_a=Mason.new()
		_paving()
		_rose=_a.finish()
	if not _gallery:
		_a=Mason.new()
		_landing()
		_gallery=_a.finish()
	_a=null
	_piece("WindRose",_rose,0.)
	_piece("NorthGallery",_gallery,PI*.5)
	_piece("EastGallery",_gallery,0.)
	_piece("WestGallery",_gallery,PI)

func _piece(title:String,mesh:ArrayMesh,heading:float)->void:
	var o:=MeshInstance3D.new()
	o.name=title
	o.mesh=mesh
	o.rotation.y=heading
	add_child(o)

func _polar(r:float,a:float,y:float=0.)->Vector3:
	return Vector3(r*sin(a),y,-r*cos(a))

func _facet(a:Vector3,b:Vector3,c:Vector3,tint:Color,kind:=0)->void:
	var k:int=_a.m.point(a,U,Vector2.ZERO,tint,kind)
	_a.m.point(b,U,Vector2.RIGHT,tint,kind)
	_a.m.point(c,U,Vector2.DOWN,tint,kind)
	if (b-a).cross(c-a).y<0.:_a.m.tri(k,k+1,k+2)
	else:_a.m.tri(k,k+2,k+1)

func _band(r:float,w:float,y:float,tint:Color,kind:=2,n:=192)->void:
	for i in n:
		var a:=TAU*i/n
		var b:=TAU*(i+1)/n
		_a.face(_polar(r-w,a,y),_polar(r+w,a,y),_polar(r+w,b,y),_polar(r-w,b,y),tint,kind)

func _paving()->void:
	# Recess the grout below the radial marble joints. The paving is level
	# right under the turning foot, including the dark centre of the pin.
	for i in 192:
		_facet(-U*.014,_polar(13.,TAU*i/192.,-.014),_polar(13.,TAU*(i+1)/192.,-.014),INK)
	var rings:=[.0,.38,.72,1.58,2.38,3.54,4.78,5.63,6.31,6.86,7.89,8.94,10.,11.1,12.23,12.98]
	for j in range(1,rings.size()):
		var inner:float=rings[j-1]+.007
		var outer:float=rings[j]-.007
		var count:=16 if j<4 else (32 if j<9 else 64)
		for i in count:
			var shade:=.53+.23*sin(i*7.9+j*.96)+.16*cos(j*6.+i*2.7)
			var stone:=INK.lerp(SEA,shade)
			if j in [3,5,7,10,12,14]:stone=SEA.lerp(SLATE,shade)
			if j in [2,8,15]:stone=MARBLE.lerp(SLATE,.28+.28*shade)
			if j==9:stone=INK.lerp(JADE,.19+.3*shade)
			var start:=(i+(j%2)*.5)*TAU/count
			var trim:=.006/maxf(.25,outer)
			var slices:=192/count
			for k in slices:
				var a:=start+trim+(TAU/count-2.*trim)*k/slices
				var b:=start+trim+(TAU/count-2.*trim)*(k+1)/slices
				_a.face(_polar(inner,a),_polar(outer,a),_polar(outer,b),_polar(inner,b),stone)
	# Halved blades of a compass rose, each outlined by a bronze bevel.
	# North is picked out in pale shell and carries a three-lobed head.
	for i in 16:
		var a:=i*TAU/16.
		var d:=_polar(1.,a)
		var side:=U.cross(d)
		var r:=5.42 if i%4==0 else (4.39 if i%2==0 else 3.18)
		var w:=.42 if i%2==0 else .222
		for s:float in [-1.,1.]:
			var root:=d*.43+U*.004
			var mid:=d*1.52+side*w*s+U*.004
			var tip:=d*r+U*.004
			_facet(root,mid,tip,BRONZE,2)
			var light:=SALT if i%4==0 else (GILT if i%2==0 else JADE)
			var shade:=JADE if i%4==0 else INK
			_facet(root+d*.29+U*.003,mid-side*s*.065+U*.003,tip-d*.35+U*.003,light if s<0. else shade)
			if i==0:
				_facet(tip+side*s*.074-d*.76,tip+side*s*.463-d*.409,tip+side*s*.188-d*.87,GILT,2)
	for pair in [[.37,.043],[.68,.024],[1.55,.032],[5.59,.065],[5.77,.018],[6.26,.051],[6.84,.041],[7.89,.025],[12.25,.04],[12.78,.025]]:
		_band(pair[0],pair[1],.011,GILT)
	for i in 96:
		var angle:=i*TAU/96.
		var long:=i%6==0
		_facet(_polar(6.76,angle-.009,.008),_polar(6.76,angle+.009,.008),
			_polar(6.37 if long else 6.56,angle,.008),SALT if long else GILT,2)
	# A double braided course curling around the outer edge, woven in flat
	# strips so no raised geometry obstructs the rotating staircase.
	for i in 384:
		var a:=TAU*i/384.
		var b:=TAU*(i+1)/384.
		for s:float in [-1.,1.]:
			var r0:=11.67+s*.362*sin(16.*a)
			var r1:=11.67+s*.362*sin(16.*b)
			var y:=.006+.002*s*cos(16.*a)
			_a.face(_polar(r0-.046,a,y),_polar(r0+.046,a,y),_polar(r1+.046,b,y),_polar(r1-.046,b,y),GILT if s>0 else JADE,2)
	for i in 32:
		var a:=TAU*(i+.5)/32.
		for s:float in [-1.,1.]:
			_facet(_polar(11.45,a,.006),_polar(11.67,a+s*.022,.006),_polar(11.89,a,.006),SALT if s>0. else BRONZE,2)

func _landing()->void:
	var centre:=Vector3(10.45,5.4,0.)
	_a.block(centre-U*.258,Vector3(4.8,.482,4.62),SLATE)
	_a.block(centre-U*.537,Vector3(4.64,.133,4.47),MARBLE)
	_a.block(centre-U*.458,Vector3(4.76,.058,4.57),BRONZE,2)
	for i in 6:
		for j in 6:
			var p:=centre+X*(i-2.5)*.8+Z*(j-2.5)*.764
			var stone:=MARBLE.lerp(SLATE,.21+.061*cos(4.1*i+j))
			if j in [0,5]:stone=SEA
			_a.block(p-U*.04,Vector3(.793,.08,.758),stone)
	for s:float in [-1.,1.]:
		for z in [1.46,1.58]:
			_a.block(centre+Z*z*s,Vector3(4.792,.01,.036),GILT,2)
		var a:=Vector3(8.81,0.,s*1.973)
		var b:=Vector3(12.13,0.,s*1.973)
		_column(a)
		_column(b)
		_vault(a,b,SEA)
		_rail(s)
	for x in [8.81,12.13]:
		_vault(Vector3(x,0.,-1.973),Vector3(x,0.,1.973),SLATE)
	# A shell-shaped keystone under the lip of the threshold.
	var key:=Vector3(8.343,4.94,0.)
	for i in range(-4,5):
		var d:=U.rotated(X,i*.263)
		_a.m.blade(key-U*.264,key-X*.087+d*.12,key+d*.33,.092,GILT if i%2==0 else MARBLE,2,-X)
	_a.m.gem(key-X*.015,key-X*.107,.123,JADE,3)

func _column(at:Vector3)->void:
	_a.column(at,3.19,.254,SLATE,MARBLE)
	for i in 4:
		var axis:=X.rotated(U,(i+.5)*PI*.5)
		var p:=at+axis*.271
		_a.m.tube([p+U*.46,p+U*2.76],[.074,.059],SEA,0,8)
		_a.m.blade(p+U*2.6,p+U*3.+axis*.128,p+U*3.18+axis*.171,.123,GILT,2,axis)
	_a.block(at+U*3.137,Vector3(.908,.116,.908),MARBLE)
	_a.block(at+U*3.217,Vector3(.817,.056,.817),GILT,2)

func _vault(left:Vector3,right:Vector3,tone:Color)->void:
	# Paired pointed ribs rise from a clustered shaft. Each voussoir
	# extends up to the soffit, with a second gold line on both faces.
	var centre:=(left+right)*.5+U*4.616
	var face:=(right-left).normalized().cross(U)
	for start:Vector3 in [left,right]:
		var low:=start+U*3.19
		var bend:=low+U*.89+(centre-low).slide(U)*.138
		for j in 9:
			var t:=j/9.
			var u:=(j+1)/9.
			var a:=low.lerp(bend,t).lerp(bend.lerp(centre,t),t)
			var b:=low.lerp(bend,u).lerp(bend.lerp(centre,u),u)
			var tint:=tone.lerp(MARBLE,.23+.08*sin(j*4.))
			_a.bar(a,b,.411,.28,tint)
			var midpoint:=(a+b)*.5
			var h:=4.84-midpoint.y
			_a.bar(midpoint,midpoint+U*h,.188,.243,tint.darkened(.19))
			for s:float in [-1.,1.]:
				var lip:=face*s*.204
				_a.bar(a+lip,b+lip,.043,.052,GILT,2)
	_a.block(centre,Vector3(.368,.536,.368),MARBLE)
	_a.m.gem(centre-U*.158,centre-U*.467,.129,GILT,2)

func _rail(s:float)->void:
	var base:=Vector3(8.252,5.4,2.18*s)
	var end:=base+X*4.30
	for y in [.084,.827,.924]:
		var r:=.159 if y==.924 else .125
		_a.bar(base+U*y,end+U*y,r,.087,GILT if y==.827 else SEA,2 if y==.827 else 0)
	for i in 9:
		var foot:=base+X*(4.30*i/8.)
		var tall:=i%4==0
		var r:=.117 if tall else .064
		_a.m.tube([foot,foot+U*.958],[r,r*.83],MARBLE,0,8)
		if tall:
			_a.block(foot+U*.945,Vector3(.26,.126,.26),BRONZE,2)
			if i==4:_a.m.gem(foot+U*.978,foot+U*1.278,.121,JADE,3)
			else:_a.lamp(foot+U*1.232,FLAME,.167)
		if i<8:
			var crown:=foot+X*.269+U*.802
			for side:float in [-1.,1.]:
				var low:=crown+X*.26*side-U*.46
				var p:=low+U*.22-X*.057*side
				_a.m.tube([low,p,crown],[.032,.041,.026],GILT,2,6)
			_a.m.ring(crown-U*.505,Z,.154,.024,BRONZE,2)
