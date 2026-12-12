extends Node3D
# North of the three causeways, a flooded monastery. The ruins are a
# single opaque batch. No collision, depth tricks, lights or processing.
const Stone = preload("res://code/sea_stone.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DEEP := Color("172431")
const SLATE := Color("344354")
const LEAD := Color("516072")
const VERDIGRIS := Color("265253")
const BRASS := Color("9b784d")
const GILT := Color("d2ad71")
const HONEY := Color("dbab69")
const PALE := Color("a6bbaa")
const THEMES := [
	["Vespers", "35706b", "8ccabe"],
	["The vitreous lantern", "2e6575", "88dedd"],
	["Stair of cinders", "39536c", "a7cedd"],
	["Pipes of the abyss", "346f68", "7ccabe"],
	["Lances of the hollow king", "456880", "a5d5f2"],
	["The ash reliquary", "57423e", "f7af65"],
	["House of the pearl", "43746e", "c6e5d8"],
	["Eclipsed orrery", "454c77", "b6c4fa"],
	["The high wreck", "295857", "86d4bc"],
	["The unbroken seal", "3e596c", "a4d5dc"]]
# World-scale ashlar courses fade at distance. Only a few panes still
# burn. Give their leadwork a dark edge even in a bright environment.
const FINISH := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 stone;
varying vec3 pole;
float grain(vec2 q){
	vec3 k=fract(vec3(q.xyx)*vec3(.1031,.1030,.0973));
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
void vertex(){stone=VERTEX;pole=NORMAL;}
void fragment(){
	vec3 p=stone;
	vec3 ax=abs(pole);
	vec2 uv=vec2(ax.x>ax.z?p.z:p.x,p.y);
	if(ax.y>.84)uv=p.xz;
	float k=UV2.x;
	float brass=step(1.5,k)*(1.-step(2.5,k));
	float glass=step(2.5,k);
	vec2 unit=uv*vec2(.81,1.58);
	unit.x+=floor(unit.y)*.413;
	float width=max(.001,max(fwidth(unit.x),fwidth(unit.y)));
	vec2 edge=.5-abs(fract(unit)-.5);
	float mortar=smoothstep(.0,.046+width,min(edge.x,edge.y));
	float salt=grain(floor(unit));
	float run=grain(floor(uv*vec2(4.,.23)));
	float wear=mix(.78,1.06,salt)*(.91+.14*run);
	wear*=mix(mix(.71,1.,mortar),1.,smoothstep(.15,.80,width));
	float wall=1.-step(.5,k);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	base*=mix(.48,1.,smoothstep(-2.,14.,p.y));
	base*=mix(1.,wear,wall);
	base=mix(base,vec3(.014,.064,.057),brass*.53*smoothstep(.56,.85,run));
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	NORMAL=n;
	ALBEDO=base;
	ROUGHNESS=.88-.38*brass-.3*glass;
	METALLIC=.53*brass;
	float rim=1.-abs(dot(n,VIEW));
	EMISSION=base*(.10+.16*rim*rim+glass*(.83+.18*salt));
}
"""
static var _finish:ShaderMaterial
static var _cache:={}
var _s:Stone
var _rng:=RandomNumberGenerator.new()
var _site:=0
var _hue:Color
var _shine:Color
var _basis:=Basis.IDENTITY
var _origin:=Vector3.ZERO
var _scale:=1.

func build(site:int)->void:
	if site<0 or site>=THEMES.size() or get_child_count()>0:return
	if not _finish:
		var shader:=Shader.new()
		shader.code=FINISH
		_finish=ShaderMaterial.new()
		_finish.shader=shader
	if not _cache.has(site):
		_site=site
		_hue=Color(THEMES[site][1])
		_shine=Color(THEMES[site][2])
		_rng.seed=61027+site*179
		_s=Stone.new()
		_ridge()
		_galleries()
		_chapter(Vector3(-62.,8.7,-36.),-.28,1.)
		_chapter(Vector3(-20.,8.4,-34.5),-.38,.86)
		var mesh:ArrayMesh=_s.m.finish().body[0]
		mesh.surface_set_material(0,_finish)
		if _cache.size()>=3:_cache.erase(_cache.keys()[0])
		_cache[site]=mesh
		_s=null
	var horizon:=MeshInstance3D.new()
	horizon.name=THEMES[site][0]
	horizon.mesh=_cache[site]
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(horizon)

func _frame(at:Vector3,angle:=0.,scale_factor:=1.)->void:
	_origin=at
	_basis=Basis(Y,angle)
	_scale=scale_factor

func _p(v:Vector3)->Vector3:
	return _origin+_basis*v*_scale

func _block(p:Vector3,d:Vector3,c:Color,k:=0)->void:
	_s.block(_p(p),d*_scale,c,k,_basis)

func _bar(a:Vector3,b:Vector3,w:float,c:Color,k:=0,depth:=0.)->void:
	var v:=a.direction_to(b)
	var x:=v.cross(Z if absf(v.z)<.96 else X).normalized()
	_s.block(_p((a+b)*.5),Vector3(w,depth if depth else w,a.distance_to(b))*_scale,c,k,_basis*Basis(x,v.cross(x),v))

func _pane(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color,k:=0)->void:
	_s.face(_p(a),_p(b),_p(c),_p(d),tone,k)

func _shaft(a:Vector3,b:Vector3,r:float,t:float,c:Color,k:=0,n:=6)->void:
	_s.m.tube([_p(a),_p(b)],[r*_scale,t*_scale],c,k,n)

func _jewel(center:Vector3,size:Vector3,tone:Color,k:=3)->void:
	_s.m.ball(_p(center),size*_scale,tone,k,Vector3.ZERO,10)

func _halo(at:Vector3,r:float,w:float,col:Color,k:=2,angle:=0.,flatten:=1.)->void:
	var a:=X.rotated(Z,angle)
	var b:=Y.rotated(Z,angle)*flatten
	var steps:=32 if r>2. else 16
	var prev:=a
	for i in range(1,steps+1):
		var rad:=TAU*i/steps
		var v:=a*cos(rad)+b*sin(rad)
		_pane(at+prev*(r-w),at+prev*r,at+v*r,at+v*(r-w),col,k)
		prev=v

# True pointed lancets. A concave line through each shoulder meets at
# the keystone. Masonry and the thin, leaded lights have separate depth.
func _ogive(a:Vector3,r:float,rise:float,w:float,c:Color,depth:float,ruin:=false)->void:
	for hand:int in [-1,1]:
		var edge:=X*r*hand
		var prev:=a+edge
		for i in range(1,5):
			if ruin and hand>0 and i>=3:break
			var t:=.25*i
			var p:=a+edge*(1.-t*t)+Y*rise*(1.55*t-.55*t*t)
			_bar(prev,p,w,c.lightened(.018*(i%2)),0,depth)
			prev=p

func _window(base:Vector3,r:float,h:float,lit:Color,broken:=false)->void:
	var crest:=base+Y*(h-r*1.72)
	var apex:=base+Y*h
	for hand:int in [-1,1]:
		var side:=X*r*hand
		var spring:=crest+side
		_bar(base+side,spring,.155*r,LEAD,0,.24*r)
		var window:=lit.darkened(.44) if broken and hand>0 else lit
		var front:=Z*.06
		_pane(base+side,base,crest,spring,window,3)
		_pane(spring,crest,apex,crest+side*.75+Y*(r*1.1),window.darkened(.18),3)
		_bar(crest+front,crest+side*.74+Y*(r*1.05)+front,.085*r,DEEP,1)
		if not broken or hand>0:
			_bar(base+side*.5+front,crest+side*.5+front,.066*r,DEEP,1)
	_ogive(crest,r,1.72*r,.185*r,LEAD,.25*r,broken)
	_bar(base+Z*.09,apex+Z*.09,.118*r,DEEP,1)
	for t:float in [.37,.76]:
		var row:=base.lerp(crest,t)+Z*.09
		_bar(row-X*r,row+X*r,.09*r,DEEP,1)
	_block(base,Vector3(2.5*r,.27*r,.55*r),LEAD)
	if r>1.:
		_halo(crest+Y*.64*r+Z*.12,r*.44,r*.075,BRASS)

func _spire(p:Vector3,r:float,h:float,tint:Color)->void:
	var cap:=p+Y*h
	_shaft(p-Y*r*.35,p,r*.83,r*1.09,LEAD)
	_shaft(p,p+Y*h*.18,1.1*r,.68*r,tint,1,8)
	_shaft(p+Y*h*.18,cap,.69*r,.035*r,tint,1,8)
	_shaft(p+Y*h*.12,p+Y*h*.17,.89*r,.77*r,BRASS,2,8)
	_shaft(cap-Y*r*.48,cap+Y*r*1.2,.11*r,.018*r,GILT,2,5)

func _ridge()->void:
	_frame(Vector3.ZERO)
	# Broken volcanic ledges, with the smaller choir roofs in silhouette
	# a full street behind the front of the abbey.
	for i in 29:
		var x:=-108.+i*4.12
		var z:=_rng.randf_range(-43.,-39.)
		var h:=_rng.randf_range(3.,11.)
		var base:=Vector3(x,-15.,z)
		var top:=Vector3(x+_rng.randf_range(-.7,.7),h,z)
		_shaft(base,top,4.35,_rng.randf_range(1.9,3.8),DEEP.lerp(SLATE,_rng.randf()),1,7)
		var toe:=Vector3(x,-14.,-31.)
		_shaft(toe,toe+Y*(16.+h*.42)+Z*1.6,4.28,_rng.randf_range(1.3,3.24),SLATE.darkened(.25),1,6)
		var y:=_rng.randf_range(8.,20.)+4.*sin(i*.79+_site)
		var house:=Vector3(x,y,-49.-_rng.randf_range(0.,6.))
		_block(house-Y*(y*.5+3.),Vector3(4.44,y+6.,5.42),DEEP.lightened(_rng.randf_range(.01,.085)))
		_spire(house,2.38,_rng.randf_range(3.2,12.),DEEP.lerp(_hue,.35))
		if i%2==0:
			for side:int in [-1,1]:
				_block(house+Vector3(.88*side,-1.96,2.74),Vector3(.48,2.12,.15),HONEY.darkened(.36),3)

func _galleries()->void:
	# Leave occasional chambers empty. Through these roofless sections the
	# far towers appear between the ribs of the nearer broken transept.
	for i in 16:
		var x:=-107.55+7.72*i
		var deep:=i in [2,5,6,8,11,12]
		var y:=_rng.randf_range(3.,6.4)
		if deep:y*=.62
		_frame(Vector3(x,y,-29.-.61*cos(i*1.3)))
		_block(-Y*(y*.5+3.),Vector3(7.76,y+6.,4.7),SLATE.darkened(.23))
		_block(Vector3.ZERO,Vector3(7.78,.53,5.04),LEAD)
		var level:=_rng.randf_range(3.,5.3)
		var pier:=Vector3(-3.78,level,1.98)
		_block(pier-Y*level*.5,Vector3(.96,level,1.24),SLATE)
		_block(pier,Vector3(1.37,.46,1.46),BRASS,2)
		_shaft(pier-Y*level+Z*.56,pier+Z*.47,.49,.21,LEAD)
		_spire(pier+Y*.42,.65,2.4+.98*(i%3),_hue)
		if deep:continue
		_ogive(Y*level+Z*1.98,3.75,4.27,.53,SLATE,.9,i%4==1)
		if i%4==1:
			_shaft(Y*level+X*3.78+Z*1.92,Y*(level+2.)+X*3.58+Z*1.94,.37,.22,SLATE)
			continue
		var crown:=level+4.5
		_block(Y*crown*.5-Z*1.22,Vector3(7.5,crown,3.21),DEEP.lightened(.025*(i%4)))
		for j:int in [-1,0,1]:
			var r:=.79 if j==0 else .67
			var glass:=HONEY if (i+j*3)%5==0 else _shine
			_window(X*j*2.04+Y*.6+Z*.46,r,level+(.0 if j else 2.4),glass.darkened(_rng.randf_range(.18,.73)),i%2==0)
		_block(Y*crown-Z*.93,Vector3(7.84,.48,4.4),LEAD)
		for j in 6:
			if _rng.randf()<.28:continue
			_block(Vector3(j*1.28-3.18,crown+.57,.77),Vector3(.65,.94,.75),SLATE)
		if i%3==0:
			_spire(Y*crown-Z*.96,2.34,4.8,VERDIGRIS)
	# Tall clustered piers and their upper flying bridges, visible in
	# profile when the shoulder camera follows the eastbound procession.
	for i in 6:
		var x:float=[-101.,-83.,-47.,-38.,-3.,8.][i]
		_frame(Vector3(x,0.,-37.-float(i%3)*2.),-.28+.14*(i%3))
		var h:=_rng.randf_range(15.8,23.5)
		_block(Y*(h*.5-2.),Vector3(5.4,h+4.,6.5),SLATE)
		_window(Vector3(0,h-8.,3.34),1.46,7.05,_shine.darkened(.42),i%2==1)
		for flank:int in [-1,1]:
			var side:=Vector3(flank*2.46,0.,2.83)
			_shaft(side,side+Y*h,.85,.58,LEAD)
			_spire(side+Y*h,.96,4.66,_hue)
			for j in 3:
				_block(Vector3(-2.73,h-4.2-j*3.24,flank*1.42),Vector3(.12,1.91,.37),HONEY.darkened(.38 if (i+j)%3 else .66),3)
		_block(Y*h,Vector3(6.23,.54,6.83),LEAD)
		_spire(Y*(h+.2),2.87,_rng.randf_range(6.1,10.8),_hue.darkened(.15))

func _chapter(at:Vector3,angle:float,factor:float)->void:
	_frame(at,angle,factor)
	_block(Y*-8.,Vector3(22.5,15.,9.85),SLATE)
	_block(-Y*.5,Vector3(23.,1.,10.4),LEAD)
	_block(-Y*.25+Z*5.25,Vector3(22.8,.18,.22),BRASS,2)
	for side:int in [-1,1]:
		var flank:=X*7.16*side
		var h:float=_rng.randf_range(11.9,14.4)+[.0,1.1,-.8,1.9,-1.,-.9,.2,1.7,-1.,1.4][_site]
		_block(flank+Y*h*.5,Vector3(3.9,h,7.9),SLATE)
		_window(flank+Y*.74+Z*4.06,1.20,h-1.6,_shine.darkened(.28),side>0)
		_block(flank+Y*h,Vector3(4.5,.87,8.48),LEAD)
		_block(flank+Y*(h+.43),Vector3(4.51,.22,8.52),BRASS,2)
		_spire(flank+Y*(h+.55),2.37,7.8+1.6*side,VERDIGRIS)
		for hand:int in [-1,1]:
			var buttress:=flank+X*hand*1.82+Z*3.8
			_shaft(buttress,buttress+Y*h,.65,.38,LEAD)
			_spire(buttress+Y*(h+.74),.68,3.73,_hue)
			for j in 3:
				_shaft(buttress+Y*(h*.29*j+.57),buttress+Y*(h*.29*j+.92),.69,.62,BRASS,2)
		var foot:=X*13.47*side+Z*.85
		_shaft(foot-Y*15.,foot+Y*5.7,1.8,.81,SLATE,0,8)
		_spire(foot+Y*5.7,1.08,5.24,VERDIGRIS)
		for j:int in [0,1]:
			var start:=foot+Y*(.3+j*3.5)
			var stop:=flank+Y*(5.6+j*3.85)
			var shoulder:=start.lerp(stop,.25)+Y*1.47
			_bar(start,shoulder,.77,LEAD,0,1.1)
			_bar(shoulder,stop,.64,SLATE,0,1.1)
			_bar(start+Y*.69,stop+Y*1.12,.19,BRASS,2)
	# A broken rose sits above the axial opening.
	_ogive(Y*9.5+Z*1.31,5.45,7.1,.88,LEAD,2.58,_site in [5,8])
	_ogive(Y*9.5+Z*2.64,5.51,7.36,.18,BRASS,.31,_site in [5,8])
	var rose:=Y*12.69+Z*2.73
	_bar(rose+Y*1.98,rose+Y*4.09,.32,LEAD,0,.68)
	for side:int in [-1,1]:
		var arm:=rose+X*1.92*side
		var foot:=rose+X*5.45*side-Y*3.1
		_bar(arm,foot,.25,LEAD,0,.51)
		_bar(arm,rose+X*4.59*side+Y*.29,.16,BRASS,2)
		_halo(arm+X*side*1.13-Y*.4,.65,.16,LEAD,0)
	_halo(rose,2.15,.33,LEAD,0)
	_halo(rose+Z*.05,1.81,.12,GILT)
	for i in 8:
		var v:=X.rotated(Z,i*PI*.25)
		_halo(rose+v*1.11, .69,.095,BRASS)
		_bar(rose,rose+v*1.88,.085,BRASS,2)
	_jewel(rose,Vector3(.56,.56,.27),HONEY)
	var p:=Y*5.98+Z*2.8
	if _site in [1,7]:
		_bar(p-Y*5.96,p-Y*4.12,.33,BRASS,2)
		_bar(p+Y*4.04,p+Y*4.86,.34,GILT,2)
	match _site:
		0:_bells(p)
		1:_glass(p)
		2:_pyre(p)
		3:_organ(p)
		4:_crown(p)
		5:_censer(p)
		6:_pearl(p)
		7:_orrery(p)
		8:_wreck(p)
		9:_book(p)

func _bells(p:Vector3)->void:
	_bar(p+Vector3(-5.4,4.,0.),p+Vector3(5.4,4.,0.),.56,BRASS,2)
	for hand:int in [-1,0,1]:
		var anchor:=p+X*3.47*hand+Y*4.
		var size:=.53 if hand else 1.21
		var b:=anchor-Y*(1.15 if hand else 1.46)
		_bar(anchor,b,.31,LEAD)
		_shaft(b,b-Y*.66*size,.44*size,1.26*size,GILT,2,12)
		_shaft(b-Y*.65*size,b-Y*2.9*size,1.21*size,1.51*size,BRASS,2,12)
		_shaft(b-Y*2.9*size,b-Y*3.6*size,1.49*size,1.98*size,BRASS,2,12)
		_shaft(b-Y*3.5*size,b-Y*3.76*size,1.98*size,2.*size,GILT,2,12)
		_jewel(b-Y*4.05*size,Vector3.ONE*.43*size,HONEY)
		_bar(b-Y*4.*size,b-Y*(4.*size+3.45),.073,BRASS,2)
		if hand:_halo(b-Y*(4.*size+3.45),.47,.15,GILT)

func _glass(p:Vector3)->void:
	_halo(p,4.35,.49,_hue,2)
	_halo(p+Z*.13,3.8,.14,GILT)
	for i in 12:
		var v:=X.rotated(Z,i*TAU/12.)
		var b:=p+v*1.6
		_s.m.gem(_p(b),_p(p+v*4.68),.52*_scale,_shine.darkened(.16+.27*(i%2)),3)
	_jewel(p,Vector3(1.82,1.82,.58),_hue,1)
	_jewel(p+Z*.52,Vector3(.34,1.45,.31),_shine)
	for hand:int in [-1,1]:
		_s.m.gem(_p(p+X*hand*4.4-Y*5.8),_p(p+X*hand*3.6+Y*.24),.83*_scale,VERDIGRIS,2)

func _pyre(p:Vector3)->void:
	for i in 13:
		var q:=p+X*(i*.71-4.26)-Y*(1.83+absf(i-6)*.57)
		_block(q-Y*1.48,Vector3(.73,3.,3.2),SLATE)
		_block(q,Vector3(.74,.27,3.45),GILT,2)
	_shaft(p-Y*2.,p-Y*.51,.8,2.52,BRASS,2,10)
	for i in 9:
		var b:=p+X*(i-4)*.43-Y*.52
		var end:=b+Y*(5.-absf(i-4)*.77)+X*_rng.randf_range(-.68,.78)
		_s.m.gem(_p(b),_p(end),.46*_scale,HONEY.darkened(.19*(i%2)),3)
	for hand:int in [-1,1]:
		_bar(p+X*hand*4.42-Y*4.9,p+X*hand*2.5+Y*2.92,.17,BRASS,2)

func _organ(p:Vector3)->void:
	for i in range(-6,7):
		var h:=4.47+absf(i)*.68+1.97*cos(i*1.9)
		var b:=p-Y*5.94+X*i*.75
		_shaft(b,b+Y*h,.32,.32,BRASS,2,8)
		_shaft(b+Y*h,b+Y*(h+.51),.31,.41,GILT,2,8)
		_block(b+Y*(h-.66)+Z*.312,Vector3(.38,.75,.08),DEEP,1)
		_block(b+Y*(h-1.11)+Z*.323,Vector3(.38,.13,.06),_shine,3)
		_bar(b+Y*(h+.62),p+Y*5.31+X*.57*i,.04,PALE,2)
	for j:float in [2.,3.8]:
		_bar(p-X*5.32-Y*j+Z*.37,p+X*5.32-Y*j+Z*.37,.22,_hue,2)

func _crown(p:Vector3)->void:
	var seat:=p-Y*4.
	_shaft(seat-Y*1.95,seat,2.7,3.72,LEAD,0,9)
	_shaft(seat,seat+Y*.72,3.69,3.74,BRASS,2,9)
	for i in range(-4,5):
		var b:=seat+X*.8*i+Z*(1.69-.09*i*i)
		var tip:=p+X*1.07*i+Y*(4.68-.45*absf(i)-1.44*absf(i%2))
		_s.m.gem(_p(b),_p(tip),.64*_scale,LEAD.lerp(_shine,.27),2)
		_bar(b+Z*.56,tip+Z*.1,.093,_shine,3)
	_halo(p+Z*2.29,1.71,.22,GILT)
	_s.m.gem(_p(p-Y*1.59+Z*2.3),_p(p+Y*1.52+Z*2.3),.78*_scale,_shine)

func _censer(p:Vector3)->void:
	_shaft(p-Y*2.77,p-Y*.54,.64,2.38,BRASS,2,10)
	_shaft(p-Y*.6,p-Y*.24,2.48,2.45,HONEY,3,10)
	_shaft(p-Y*.28,p+Y*1.32,2.43,.57,_hue,2,10)
	_jewel(p-Y*2.97,Vector3(.32,.68,.32),HONEY)
	for hand:int in [-1,1]:
		var stem:=p+X*4.57*hand-Y*5.9
		_bar(p+X*2.36*hand-Y*.4,p+Y*5.+X*hand*.49,.087,GILT,2)
		_shaft(stem,stem-X*.72*hand+Y*6.3,.51,.21,DEEP,1)
		for j in 5:
			var a:=stem+Y*(1.+j*1.01)-X*.13*j*hand
			var b:=a+Vector3((.63 if j%2 else -.76)*hand,1.79,.24)
			_shaft(a,b,.23,.09,SLATE,1)
			_shaft(b,b+Y*1.43-X*.61*hand,.112,.018,DEEP,1)
			_shaft(b-Y*.54,b+Y*.44+X*.69*hand,.076,.02,DEEP,1)

func _pearl(p:Vector3)->void:
	var base:=p-Y*4.31
	_shaft(base-Y*1.6,base,2.08,.87,_hue,2)
	for i in range(-6,7):
		var d:=Y.rotated(Z,i*.185)
		var q:=base+d*(8.61-.049*i*i)
		var t:=base+d.rotated(Z,.185)*(8.61-.049*(i+1)*(i+1))
		if i<6:_pane(base+d,base+d.rotated(Z,.185),t,q,VERDIGRIS.lerp(PALE,.08*(i%3)),2)
		_shaft(base+Z*.09,q+Z*.32,.126,.31,PALE,2)
		_jewel(q+Z*.32,Vector3.ONE*.33,_shine.darkened(.25))
	_jewel(p+Z*1.5,Vector3.ONE*2.31,PALE,2)
	_jewel(p+Vector3(-.44,.55,3.69),Vector3.ONE*.42,_shine)
	_halo(p+Z*1.71,2.95,.16,GILT,2,.22,.46)

func _orrery(p:Vector3)->void:
	_bar(p-Y*6.,p+Y*5.,.26,BRASS,2)
	_halo(p,4.67,.35,VERDIGRIS)
	_halo(p+Z*.08,4.16,.11,GILT)
	for i in 3:
		var theta:=i*PI/3.+.24
		_halo(p+Z*(.27+i*.09),4.33,.195,GILT,2,theta,.46)
		var q:=p+X.rotated(Z,theta)*4.14+Z*.52
		_jewel(q,Vector3.ONE*(.64-i*.09),_shine)
	_jewel(p+Z*.64,Vector3.ONE*1.79,DEEP,1)
	_halo(p+Z*.74,2.,.18,_shine,3)
	for i in 23:
		var spoke:=X.rotated(Z,TAU*i/23.)
		_bar(p+spoke*4.65,p+spoke*5.01,.14,BRASS,2)

func _wreck(p:Vector3)->void:
	# A listing stern wedged between the pier towers. The shrouds
	# survive in silhouette above a ragged lateen sail.
	var a:=p-X*4.72-Y*1.43
	var b:=p+X*5.26-Y*3.2
	_pane(a,b,b-X*2.31-Y*1.83,a+X*2.-Y*2.42,SLATE)
	_bar(a,b,.52,BRASS,2)
	for i in 7:
		var foot:=a.lerp(b,(i+2)/10.)-Y*1.24
		_block(foot+Z*.14,Vector3(.47,.37,.11),HONEY,3)
	for i in 2:
		var foot:=a.lerp(b,.25+.43*i)
		var top:=foot+Y*(5.68+2.39*i)+X*1.2
		_shaft(foot,top,.21,.091,BRASS,2)
		_bar(a,top,.071,LEAD)
		_bar(top,b,.061,LEAD)
		var yard:=top-Y*1.18
		_bar(yard-X*1.86,yard+X*1.68,.13,LEAD)
		for j in 6:
			if j==i+1:continue
			var t:=yard+X*(j*.51-1.62)
			var low:=t+Vector3(-.66,-2.36-.61*i+.87*sin(j*2.1),-.54)
			_pane(t,t+X*.52,low+X*.57,low,VERDIGRIS.lightened(.07),1)
		_jewel(top,Vector3(.33,.51,.33),HONEY)

func _book(p:Vector3)->void:
	_block(p-Y*5.18,Vector3(8.15,1.69,2.66),SLATE)
	_bar(p-Y*4.,p+Y*4.25,.38,GILT,2)
	for hand:int in [-1,1]:
		var v:=X*hand
		for i in 4:
			var a:=p+v*(i+.1)+Y*sin(i*.75)*.83-Z*(.21*i)
			var b:=p+v*(i+1.1)+Y*sin((i+1)*.75)*.83-Z*(.21*(i+1))
			_pane(a-Y*3.38,b-Y*3.38,b+Y*3.38,a+Y*3.38,PALE.darkened(.28),1)
			for y:float in [-3.47,3.47]:_bar(a+Y*y,b+Y*y,.23,BRASS,2)
			for j in 8:
				if (i+j)%7==0:continue
				var row:=Z*.07+Y*(j*.67-2.27)
				_bar(a+row,b+row,.108,SLATE,1)
	_halo(p+Z*.22,1.71,.33,BRASS)
	_jewel(p+Z*.32,Vector3(1.46,1.46,.46),VERDIGRIS,2)
	_s.m.gem(_p(p-Y*1.33+Z*.81),_p(p+Y*1.33+Z*.81),.6*_scale,HONEY)
