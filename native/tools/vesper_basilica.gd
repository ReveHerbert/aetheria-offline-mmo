extends SceneTree
# Bake the two carvings for the Court. All measurements use the college's
# local origin. Leave the existing doorway, its walkable sill and the sky
# lane over the terrace intact. The game loads only finished geometry.
const GOLD:=Color("d9a761")
const BRASS:=Color("907146")
const BONE:=Color("b8ad89")
const STONE:=Color("635e53")
const SLATE:=Color("303637")
const BLACK:=Color("202826")
const COPPER:=Color("435b52")
const OIL:=Color("ffb456")
const UP:=Vector3.UP
const DEPTH:=Vector3.BACK
var surface:SurfaceTool
var count:=0
var finish:ShaderMaterial

func _initialize()->void:
	if DisplayServer.get_name()!="headless":
		quit(2)
		return
	finish=ShaderMaterial.new()
	finish.shader=load("res://code/vesper_bronze.gdshader")
	finish.set_shader_parameter("flake",load("res://art/slate.webp"))
	finish.set_shader_parameter("grain",load("res://art/ossuary_limestone.webp"))
	_begin()
	for side:float in [-1.,1.]:_portal(side)
	_cartouche()
	if not _store("vesper_portal"):return
	_begin()
	_dome(Vector3(0,7.85,-25.5),1.)
	for side:float in [-1.,1.]:
		_dome(Vector3(side*14.77,6.6,-22.),.68)
		_valley(side)
	if not _store("vesper_horizon"):return
	# A ruined abbey on the eastward horizon of the raid court.
	_begin()
	_valley(1.)
	_dome(Vector3(61.,6.5,-39.),.74)
	if not _store("vesper_estuary"):return
	quit(0)

func _begin()->void:
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(finish)
	count=0

func _store(label:String)->bool:
	var mesh:=surface.commit()
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var least:=INF
	for v in vertices:
		if v.y<15.:least=minf(least,Vector2(v.x,v.z).length())
	print(label," ",mesh.get_aabb()," clearance ",least," vertices ",vertices.size()," triangles ",mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3)
	if least<18.42 or ResourceSaver.save(mesh,"res://art/"+label+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return false
	return true

func _v(p:Vector3,n:Vector3,c:Color)->void:
	# Set the east and west brackets behind the walkable lip.
	p.z-=.62
	surface.set_normal(n)
	surface.set_color(c.srgb_to_linear())
	var metal:=.76 if c==GOLD or c==BRASS else .44 if c==COPPER else .04
	surface.set_uv(Vector2(metal,2.1 if c==OIL else .075 if c==GOLD else .01))
	surface.add_vertex(p)
	count+=1

func _link(n:int)->void:
	var start:=count-n*2
	for i in n:
		var a:=start+i
		var b:=start+(i+1)%n
		for k:int in [a,a+n,b,b,a+n,b+n]:surface.add_index(k)

# A lathe with separate profile rings for each cornice. The high ridges
# fill out in the centre of a drum and disappear at the foot of the capital.
func _turn(center:Vector3,rows:Array,c:Color,n:=20,flutes:=0)->void:
	for i in rows.size():
		var pair:Vector2=rows[i]
		var slope:Vector2=rows[maxi(0,i-1)].direction_to(rows[mini(i+1,rows.size()-1)])
		var depth:=.055 if i>0 and i<rows.size()-1 else 0.
		for j in n:
			var a:=j*TAU/n
			var ray:=Vector3(cos(a),0,sin(a))
			var ridge:=cos(flutes*a)
			var radius:=pair.y*(1.+depth*(ridge-1.))
			var normal:Vector3=ray*slope.x-UP*slope.y
			if flutes>0:normal+=Vector3(-ray.z,0,ray.x)*sin(flutes*a)*.48
			_v(center+ray*radius+UP*pair.x,normal.normalized(),c)
		if i:_link(n)

func _band(p:Vector3,r:float,h:float,c:Color,n:=24)->void:
	_turn(p,[Vector2(-h,r*.77),Vector2(-h*.68,r*.97),Vector2(.44*h,r),Vector2(h,r*.83)],c,n)

func _cord(points:PackedVector3Array,r:float,c:Color,taper:=.0,facets:=7)->void:
	var back:=DEPTH
	for i in points.size():
		var t:=float(i)/(points.size()-1)
		var heading:=points[maxi(i-1,0)].direction_to(points[mini(i+1,points.size()-1)])
		if absf(heading.dot(back))>.997:back=UP if absf(heading.y)<.98 else Vector3.RIGHT
		back=back.slide(heading).normalized()
		var outward:=back.cross(heading)
		for j in facets:
			var a:=TAU*j/facets
			var normal:=outward*cos(a)+back*sin(a)
			_v(points[i]+normal*r*lerpf(1.,.04+sin(t*PI)*.96,taper),normal,c)
		if i:_link(facets)

func _scroll(center:Vector3,side:float,span:float,sign_y:=1.)->void:
	var path:=PackedVector3Array()
	var wire:=PackedVector3Array()
	for i in 42:
		var t:=float(i)/41.
		var a:=-1.24+t*TAU*1.52
		var r:=span*(.073+pow(1.-t,1.52))
		var p:=center+Vector3(side*cos(a)*r,sign_y*sin(a)*r,.13*sin(PI*t))
		path.append(p)
		wire.append(p+DEPTH*span*.104)
	_cord(path,span*.116,BRASS,.55,9)
	_cord(wire,span*.039,GOLD,.68,6)
	_band(path[-1],span*.132,span*.155,BONE,12)

func _portal(s:float)->void:
	# Two nested orders of coupled columns flank the old seven-tide gate.
	for j in 2:
		var p:=Vector3(s*(6.78+j*1.31),0.,-18.7-j*.42)
		var h:=6.34-j*.76
		_turn(p,[Vector2(-1.32,.81),Vector2(.25,.95),Vector2(.41,.78),Vector2(.87,.75),Vector2(1.05,.64),Vector2(1.18,.52)],SLATE,12)
		_turn(p,[Vector2(1.,.54),Vector2(1.44,.58),Vector2(2.1,.57),Vector2(h-.78,.47),Vector2(h,.54)],STONE,48,12)
		for y:float in [.19,.97,1.19,h-.46,h-.27,h]:_band(p+UP*y,.65 if y<h-.6 else .59,.067,GOLD)
		_turn(p+UP*h,[Vector2(-.27,.44),Vector2(.23,.66),Vector2(.44,.8),Vector2(.56,.74)],BONE,36,9)
		_band(p+UP*(h+.56),.87,.15,BLACK,12)
		_band(p+UP*(h+.74),.94,.09,GOLD,12)
		for leaf in 10:
			var a:=TAU*leaf/10.
			var d:=Vector3(cos(a),0.,sin(a))
			_cord([p+d*.53+UP*(h-.33),p+d*.67+UP*(h+.16),p+d*.94+UP*(h+.39)],.097,GOLD,.9,5)
		for hand:float in [-1.,1.]:_scroll(p+UP*(h+.23)+Vector3(hand*.51,0,.7),hand,.34)
		# Three votive cups, suspended from a scroll.
		for j2 in 3:
			var q:=p+Vector3(s*(j2-1)*.43,2.25+.36*(j2%2),1.01)
			_cord([p+DEPTH*.44+UP*1.63,q-UP*.33,q],.077,BRASS,.2)
			_band(q,.205,.083,GOLD,12)
			_turn(q,[Vector2(.06,.046),Vector2(.18,.093),Vector2(.36,.024),Vector2(.53,.004)],OIL,8)
	# A broken pediment curves upward and curls back over itself.
	for j in 4:
		var path:=PackedVector3Array()
		for k in 27:
			var t:=k/26.
			path.append(Vector3(s*(8.18-6.49*t),6.37+3.78*sin(t*1.47)+j*.238,-18.54-.68*t+.12*sin(PI*t)))
		_cord(path,[.31,.16,.29,.097][j],[SLATE,BRASS,STONE,GOLD][j],.05,10)
	_scroll(Vector3(2.37*s,10.61,-18.79),s,1.24)
	_scroll(Vector3(5.33*s,7.91,-18.36),-s,.86,-1.)
	# Cast leaves flanking the centre of the choir.
	for j in 11:
		var p:=Vector3(s*(1.9+.38*j),9.2-.084*j-.018*j*j,-18.69)
		_cord([p,p+Vector3(.34*s,.48,.26),p+Vector3(.86*s,.61,.09)],.169,BONE if j%3 else GOLD,.98,7)

func _cartouche()->void:
	var p:=Vector3(0.,11.80,-18.96)
	for j in 47:
		var a:=TAU*j/47.
		var d:=Vector3(cos(a),sin(a),0.)
		var h:=1.69+.87*pow(absf(sin(a*4.)),6.)+.2*(j%3)
		_cord([p+d*.74,p+d*1.25+DEPTH*.15,p+d*h],.093 if j%2 else .057,GOLD if j%3 else BONE,.97,6)
	for j in 3:
		var path:=PackedVector3Array()
		for k in 49:
			var a:=TAU*k/48.
			path.append(p+Vector3(.9*cos(a),1.18*sin(a),.22)*(1.+j*.18))
		_cord(path,.106 if j!=1 else .185,SLATE if j==1 else GOLD,.0,9)
	# Carved scallop shell in a sunburst.
	for i in range(-6,7):
		var a:=i*.154
		var end:=p+Vector3(sin(a)*1.02,cos(a)*1.09-.12,.41)
		_cord([p+Vector3(0,-.96,.28),p+Vector3(.54*sin(a),-.25,.68),end-Vector3.UP*.15,end],.142,BONE if i%2 else GOLD,.61,7)
	_band(p+Vector3(0,-.67,.67),.32,.32,OIL,16)

func _dome(center:Vector3,k:float)->void:
	# Dark copper ribs over an arcaded drum, with an open lantern.
	_turn(center,[Vector2(1.46 if k==1. else -9.93,6.)*k,Vector2(0,6.49)*k,Vector2(2.,6.16)*k,Vector2(10.3,5.98)*k],BLACK,32)
	for y:float in [1.71,2.11,9.78,10.38,11.02]:_band(center+UP*y*k,6.74*k,.22*k,BRASS if y==10.38 or y==2.11 else STONE,32)
	for j in 16:
		var a:=TAU*j/16.
		var ray:=Vector3(cos(a),0,sin(a))
		var across:=Vector3(-sin(a),0,cos(a))
		var p:=center+ray*6.17*k
		_turn(p,[Vector2(2,.48)*k,Vector2(2.47,.38)*k,Vector2(9.4,.32)*k,Vector2(9.79,.52)*k],STONE,10)
		_band(p+UP*9.39*k,.55*k,.15*k,GOLD,10)
		var arch:=PackedVector3Array()
		var side:=ray.rotated(UP,-PI/16.)
		var origin:=center+side*6.14*k+UP*7.52*k
		for i in 13:
			var angle:=PI*i/12.
			arch.append(origin+across.rotated(UP,-PI/16.)*cos(angle)*1.12*k+UP*sin(angle)*1.44*k)
		_cord(arch,.135*k,BRASS,.0,6)
		for m in 3:
			var q:=center+side*6.11*k+across.rotated(UP,-PI/16.)*(m-1)*.385*k
			_cord([q+UP*3.35*k,q+UP*(7.58+(m%2)*.73)*k],.067*k,OIL if (j*7)%11<4 else BRASS,.0,5)
	var drum:=[Vector2(10.62,6.68),Vector2(11.45,6.52),Vector2(13.71,6.01),Vector2(16.6,4.87),Vector2(18.47,3.54),Vector2(20.1,1.57),Vector2(20.48,.99)]
	for i in drum.size():drum[i]*=k
	_turn(center,drum,COPPER,48,16)
	for j in 16:
		var rib:=PackedVector3Array()
		var a:=TAU*j/16.
		for v:Vector2 in drum:rib.append(center+Vector3(cos(a)*v.y,v.x,sin(a)*v.y))
		_cord(rib,.123*k,GOLD,.19,7)
	_band(center+UP*20.36*k,1.94*k,.36*k,STONE,24)
	_band(center+UP*20.72*k,1.84*k,.1*k,GOLD,24)
	for i in 8:
		var angle:=i*TAU/8.
		var p:=center+Vector3(cos(angle),0,sin(angle))*1.36*k
		_cord([p+UP*20.51*k,p+UP*23.9*k],.16*k,BONE,.1)
	_turn(center,[Vector2(23.74,2.)*k,Vector2(24.68,1.74)*k,Vector2(25.8,.38)*k,Vector2(26.,.08)*k],COPPER,24,8)
	_turn(center,[Vector2(25.4,.27)*k,Vector2(26.,.43)*k,Vector2(26.63,.18)*k,Vector2(29.,.022)*k],GOLD,12)

func _outcrop(p:Vector3,w:float,h:float,rng:RandomNumberGenerator)->void:
	var drift:=Vector3(rng.randf_range(-.53,.61),0.,rng.randf_range(-.32,.37))
	var ridge:=rng.randf_range(.37,1.)
	for i in 4:
		for j in 9:
			var a:=TAU*j/9.
			var ring:=Vector3(cos(a),0,sin(a))
			var bias:=sin(a*2.+ridge)*.39+cos(a*3.+ridge)*.28
			var r:float=[1.43,1.12,.84,.15][i]*(1.+bias*.42)
			var level:float=[-3.,.57*h,h,h+1.23][i]
			var v:=p+ring*w*r+UP*(level+bias*1.8)+drift*(i*.95)
			_v(v,(ring+UP*(i*.14+bias*.37)).normalized(),SLATE if i==3 or bias>.32 else BLACK)
		if i:_link(9)

func _valley(s:float)->void:
	# Broken arcades run seaward. Clear the grove and all flight paths.
	var rng:=RandomNumberGenerator.new()
	rng.seed=83 if s>0. else 101
	for j in 10:
		var span:=9.4
		var base:=Vector3(s*(26.7+j*span),-2.7,-36.-.79*j)
		var h:=18.-.82*j+2.6*cos(j*.84)
		# Basalt shelves below the spans, cut into unequal beds.
		var peak:=clampf(4.1+cos(1.22*j+1.83*s)*4.3+sin(j*.8)*2.1,1.16,11.)
		if j==4 or j==9:peak+=10.
		for q in 7:
			var p:=base+Vector3(rng.randf_range(-6.,6.),-1.2,rng.randf_range(-5.,3.))
			var w:=rng.randf_range(1.78,4.62)
			var top:=peak*rng.randf_range(.41,1.23)
			_outcrop(p,w,top,rng)
		if j==4 or j==8:
			for u in 4:
				var p:=base+Vector3(rng.randf_range(-3.,4.),0.,rng.randf_range(-2.,2.))
				var apex:=rng.randf_range(1.3,1.76)*h
				_turn(p,[Vector2(1.,2.3),Vector2(apex-4.,1.13),Vector2(apex-3.85,1.38),Vector2(apex,.32),Vector2(apex+4.4,.04)],BLACK,8)
		var broken:=j==4 or j==8
		_turn(base,[Vector2(0,2.63),Vector2(4.,1.98),Vector2(h*.52,1.12),Vector2(h,1.16),Vector2(h+.17,1.55)],SLATE,10)
		_band(base+UP*h,1.7,.25,STONE,12)
		if j%3==0:
			_turn(base,[Vector2(h,1.28),Vector2(h+3.,1.),Vector2(h+4.,1.36),Vector2(h+10.3,.04)],BLACK,8)
		if j==9:break
		for hand:float in [-1.,1.]:
			var path:=PackedVector3Array([base+UP*(h-5.3)])
			for i in (3 if broken else 9):
				var t:=PI*.5*i/8.
				var x:=4.75*(1.-cos(t))
				if hand>0.:x=span-x
				var next:=18.-.82*(j+1)+2.6*cos((j+1)*.84)
				var y:=lerpf(h,next,x/span)
				var v:=base+Vector3(s*x,y-5.4+5.4*sin(t),-.79*x/span)
				if not i:path[0]=v-UP*2.
				path.append(v)
			_cord(path,.94,SLATE,.08,7)
			for i in path.size():path[i]+=DEPTH*.85
			_cord(path,.133,BONE,.25,5)
