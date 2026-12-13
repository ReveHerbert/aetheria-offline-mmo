extends "res://code/legend_form.gd"

# The hart carries a frosted winter coat. The pale throat and the insides
# of the antlers stay legible in silhouette from behind the rider.
const INK := Color("101920")
const DUSK := Color("22313e")
const STORM := Color("354d60")
const MIST := Color("718daa")
const FLAX := Color("dceaff")
const HORN := Color("5e779c")
const OLD_GOLD := Color("bb995f")
const GRIP := Color("34282a")
const BRONZE := Color("586d9a")
const REED := Color("7bbfe2")
const WICK := Color("b5f1ff")

func sculpt(id:int) -> void:
	if id != 36:
		return
	part("body")
	_trunk()
	_head()
	for s:float in [-1.,1.]:
		_mantle(s)
		_rack(s)
		_hoarfrost(s)
		_tack(s)
		_leg(s,true)
		_leg(s,false)
		part("body")
	_tail()
	part("body")

# A section stores the station, vertical centre, half width and half depth.
# On descending limbs the same section uses -Y as station and +Z for depth.
# Derive the normals from neighbouring sections to follow the shoulder ridges.
func _loft(sections:Array, shades:Array, sides:int, x:float=0., down:bool=false, material:int=1) -> void:
	var axis:=Vector3.DOWN if down else Vector3.BACK
	var top:=Vector3.BACK if down else Vector3.UP
	var bands:Array[Vector4]=[]
	var hues:Array[Color]=[]
	var last:=sections.size()-1
	for i in last*3+1:
		var j:=mini(i/3,last-1)
		var t:=(i-j*3)/3.
		var a:Vector4=sections[j]
		var c:Color=shades[j]
		bands.append(a.cubic_interpolate(sections[j+1],sections[maxi(j-1,0)],sections[mini(last,j+2)],t))
		hues.append(c.lerp(shades[j+1],t))
	for i in bands.size():
		var a:=bands[i]
		var d:=bands[mini(i+1,bands.size()-1)]-bands[maxi(i-1,0)]
		for j in sides+1:
			var u:=float(j)/sides
			var h:=cos(TAU*u)
			var v:=sin(TAU*u)
			var p:=axis*a.x+Vector3.RIGHT*(x+a.z*h)+top*(a.y+a.w*v)
			var slope:=axis*d.x+Vector3.RIGHT*(d.z*h)+top*(d.y+d.w*v)
			var n:=(-Vector3.RIGHT*(a.z*v)+top*(a.w*h)).cross(slope)
			var c:=hues[i].lerp(INK,.19*absf(v))
			if not down:
				c=c.lerp(MIST,.21*maxf(0.,-v)*maxf(0.,-v))
			var k:=point(p,n,Vector2(u,float(i)/(bands.size()-1)),c,material)
			if i and j:_cell(k,sides+1)
		if i==0 or i==bands.size()-1:
			var cap:=int(_active.p.size())-sides-1
			for j in range(1,sides-1):
				if i:tri(cap,cap+j+1,cap+j)
				else:tri(cap,cap+j,cap+j+1)

# Fur locks, fern pinnae and lichen all have a central fold, but differ in
# length, rake, thickness and how much light reaches their outer edges.
func _frond(a:Vector3,b:Vector3,end:Vector3,r:float,n:Vector3,c:Color,kind:int=1) -> void:
	var side:=(end-a).cross(n).normalized()
	if side.length_squared()<.5:return
	for i in 5:
		var t:=i*.25
		var q:=a.lerp(b,t).lerp(b.lerp(end,t),t)
		var normal:=side.cross((b-a).lerp(end-b,t)).normalized()
		var width:=r*(.016+(.4+.92*sin(PI*t))*(1.-t))
		for j in 3:
			var offset:=float(j-1)
			var p:=q+width*(side*offset-normal*.44*absf(offset))
			var v:=point(p,normal+side*.54*offset,Vector2(.5*j,t),c.lightened(.061*t if j==1 else .018*t),kind)
			if i and j:_cell(v,3)

func _trunk() -> void:
	# Croup, narrow flank, girth, withers and the deep brisket.
	_loft([Vector4(-.968,1.05,.043,.066),Vector4(-.894,1.049,.192,.208),
		Vector4(-.739,1.062,.282,.287),Vector4(-.58,1.083,.302,.288),
		Vector4(-.38,1.087,.271,.242),Vector4(-.16,1.054,.277,.261),
		Vector4(.038,1.033,.307,.298),Vector4(.22,1.035,.312,.336),
		Vector4(.418,1.05,.306,.38),Vector4(.554,1.067,.282,.38),
		Vector4(.701,1.079,.226,.312),Vector4(.81,1.143,.156,.202),
		Vector4(.868,1.195,.044,.059)],
		[MIST,MIST,STORM,STORM,DUSK,STORM,STORM,STORM,DUSK,DUSK,DUSK,INK,INK],32)
	_loft([Vector4(-1.985,.962,.088,.089),Vector4(-1.915,.913,.143,.152),
		Vector4(-1.817,.851,.159,.178),Vector4(-1.697,.791,.161,.228),
		Vector4(-1.548,.737,.191,.281),Vector4(-1.401,.677,.233,.334),
		Vector4(-1.25,.633,.266,.357),Vector4(-1.098,.626,.262,.326),
		Vector4(-.96,.628,.216,.28),Vector4(-.823,.651,.136,.178),
		Vector4(-.755,.648,.052,.064)],
		[DUSK,DUSK,STORM,STORM,STORM,DUSK,DUSK,DUSK,DUSK,DUSK,INK],28,0.,true)
	# The breast clasp is set over the keel where both traces meet.
	var seat:=Vector3(0,1.043,.952)
	ball(seat,Vector3(.1,.13,.033),BRONZE,2,Vector3(.27,0,0),16)
	ring(seat+Vector3.BACK*.024,Vector3(0,-.27,1),.072,.009,OLD_GOLD)
	gem(seat+Vector3(0,.063,.029),seat+Vector3(0,-.098,.044),.046,REED)
	gem(seat+Vector3(0,.021,.065),seat+Vector3(0,-.068,.078),.016,WICK,4)

func _mantle(s:float) -> void:
	# The shoulder blade follows the slope down from the withers.
	ball(Vector3(s*.199,1.13,.418),Vector3(.127,.263,.165),STORM,1,Vector3(-.46,0,.19*s),18)
	ball(Vector3(s*.192,1.058,-.647),Vector3(.129,.247,.245),STORM,1,Vector3(.29,0,.11*s),18)
	var out:=Vector3.RIGHT*s
	for j in 47:
		var t:=j/46.
		var z:=.354+.432*pow(t,1.44)
		var p:=Vector3(s*(.073+.064*sin(j*2.71)),1.395+.5*t,z)
		var q:=p+Vector3(.03*s,.026+.022*sin(1.7*j),-.095+.035*t)
		var end:=q+Vector3(.018*s,-.103+.042*sin(j*1.43),-.033-.039*cos(1.36*j))
		_frond(p+Vector3.BACK*.067,q,end,.023+.012*cos(2.68*j),out,DUSK.lerp(MIST,.16+.15*sin(j*1.6)))
	# Guard hair follows the jugular groove, then parts at the sternum.
	for j in 21:
		var t:=j/20.
		var y:=1.786-.774*t
		for k in 8:
			var a:=.057+.201*k+.056*sin(j*2.17+k*.7)+.52*smoothstep(.43,.79,t)*(1.-k/7.)
			var ray:=Vector3(s*sin(a),0,cos(a))
			var breadth:=.15+.112*sin(t*1.8)
			var p:=Vector3(0,y,.84-.23*sin(1.58*t))+ray*Vector3(breadth,0,.19+.172*sin(PI*.79*t))
			var length:=.131+.027*t+.044*cos(j*2.58+k*7.75)
			var tip:=p+ray*(.037+.02*t)+Vector3(.011*s,-length,-.054-.087*sin(a)-.043*t)
			var c:=DUSK.lerp(MIST,.16+.12*sin(j*4.6+k)+.51*pow(1.-sin(a),3.))
			_frond(p-ray*.036,p+ray*(.061+.027*t)-Vector3.UP*.053,tip,.035+.013*cos(j*7.7+k),ray,c)
	for j in 15:
		var t:=j/14.
		var p:=Vector3((.099+.072*sin(t*PI))*s,1.258-.337*t,-.853)
		var q:=p+Vector3(.042*s,-.056,-.109+.023*cos(j*2.1))
		_frond(p,q,q+Vector3(.01*s,-.04-.029*cos(1.72*j),.023),.027,out,MIST.lerp(STORM,.28+.36*t))

func _tail() -> void:
	var root:=Vector3(0,1.224,-.838)
	part("tail",root)
	tube([root,Vector3(0,1.176,-.982),Vector3(0,1.05,-1.043),Vector3(0,.875,-1.044)],
		[.05,Vector2(.095,.062),Vector2(.082,.074),.01],DUSK,1,14)
	for j in 17:
		var u:=(j-8.)/8.
		var p:=root+Vector3(.048*u,0,-.04)
		var q:=Vector3(u*.128,1.132,-1.196+.077*absf(u))
		var tip:=Vector3(u*.067,.82+.12*absf(u)+.043*sin(1.59*j),-1.026)
		_frond(p,q,tip,.039,Vector3.FORWARD,DUSK.lerp(MIST,.18+.71*absf(u)))

func _head() -> void:
	# Frontal crest, orbital ridge, tapering nasal bridge and flared upper lip.
	_loft([Vector4(.804,1.906,.051,.056),Vector4(.858,1.911,.121,.133),
		Vector4(.947,1.907,.154,.167),Vector4(1.039,1.889,.157,.16),
		Vector4(1.109,1.865,.138,.136),Vector4(1.195,1.818,.096,.116),
		Vector4(1.291,1.751,.077,.102),Vector4(1.362,1.706,.084,.085),
		Vector4(1.411,1.683,.072,.052),Vector4(1.427,1.676,.033,.031)],
		[DUSK,DUSK,DUSK,STORM,STORM,STORM,DUSK,MIST,MIST,DUSK],24)
	_loft([Vector4(.908,1.807,.071,.047),Vector4(1.026,1.773,.121,.091),
		Vector4(1.146,1.74,.095,.07),Vector4(1.264,1.675,.066,.059),
		Vector4(1.358,1.632,.069,.042),Vector4(1.409,1.627,.048,.024)],
		[DUSK,MIST,MIST,MIST,FLAX,MIST],18)
	ball(Vector3(0,1.699,1.405),Vector3(.082,.049,.051),INK,3,Vector3(.535,0,0),18)
	for s:float in [-1.,1.]:
		var frame:=Basis.from_euler(Vector3(-.25,.78*s,.24*s))
		var p:=Vector3(.057*s,1.706,1.438)
		ball(p,Vector3(.026,.011,.007),Color("050910"),8,frame.get_euler(),12)
		tube([p+frame*Vector3(-.028*s,.001,0),p+frame*Vector3(-.013*s,.014,0),
			p+frame*Vector3(.016*s,.012,0),p+frame*Vector3(.027*s,-.013,-.009)],
			[.002,.005,.006,.001],DUSK,3,7)
		tube([Vector3(0,1.646,1.426),Vector3(.058*s,1.641,1.395),Vector3(.077*s,1.656,1.352),
			Vector3(.073*s,1.684,1.281),Vector3(.088*s,1.716,1.218)],[.002,.004,.006,.004,.001],INK,1,7)
		tube([Vector3(.115*s,1.971,1.111),Vector3(.094*s,1.884,1.18),
			Vector3(.073*s,1.802,1.26),Vector3(.074*s,1.743,1.342)],[.007,.014,.006,.002],MIST,1,8)
		for i in 12:
			var t:=i/11.
			var a:=Vector3(s*(.139-.02*t),1.893-.135*t,1.062-.055*t)
			var q:=a+Vector3(.045*s,.016,-.086)
			_frond(a,q,a+Vector3(.015*s,-.067,-.16+.032*cos(2.61*i)),.022,Vector3.RIGHT*s,STORM.lerp(MIST,t*.73))
		_eye(s)
		_ear(s)

func _eye(s:float) -> void:
	var rot:=Vector3(-.112,1.254*s,.07*s)
	var frame:=Basis.from_euler(rot)
	var orbit:=Vector3(.138*s,1.912,1.093)
	var eye:=orbit+frame.z*.012
	ball(orbit,Vector3(.053,.03,.018),INK,1,rot,14)
	ball(eye,Vector3(.034,.016,.012),Color("101719"),3,rot,16)
	ball(eye+frame.z*.009,Vector3(.016,.012,.004),Color("adfaff"),4,rot,14)
	ball(eye+frame.z*.012,Vector3(.014,.004,.002),INK,8,rot,12)
	ball(eye+frame*Vector3(-.007*s,.005,.014),Vector3.ONE*.002,FLAX,4,Vector3.ZERO,6)
	for j in 3:
		var arc:=[]
		var sizes:=[]
		var width:float=[.079,.077,.141][j]
		for i in 6:
			var t:=i/5.
			var arch:=sin(t*PI)
			var h:float=[.016,-.014,.042][j]
			arc.append(eye+frame*Vector3(s*(t-.5)*width,h*arch+.017*(t-.46),-.015+.024*arch))
			sizes.append(.001+float([.006,.004,.017][j])*arch)
		tube(arc,sizes,[INK,MIST,STORM][j],1,7)

func _ear(s:float) -> void:
	var base:=Vector3(.111*s,1.947,.887)
	var tip:=base+Vector3(.294*s,.118+.044*s,-.105+.029*s)
	var normal:=Vector3(.18*s,.08,1).normalized()
	var fold:=(tip-base).cross(normal).normalized()
	blade(base,base.lerp(tip,.5)+normal*.021,tip,.103,DUSK,1,normal)
	_frond(base+normal*.01,base.lerp(tip,.52)+normal*.075,tip-normal*.004,.067,normal,INK)
	for edge:float in [-1.,1.]:
		tube([base,base.lerp(tip,.32)+fold*.076*edge+normal*.017,
			base.lerp(tip,.69)+fold*.055*edge+normal*.017,tip],[.007,.014,.008,.001],MIST,1,7)
		for j in 7:
			var t:=.08+.042*j
			var p:=base.lerp(tip,t)+fold*edge*(t+.14)*.123+normal*.021
			_frond(p,p+normal*.04,p+Vector3(s*.056,.013,.024),.01,normal,MIST)

func _leg(s:float,fore:bool) -> void:
	var x:=s*(.214 if fore else .206)
	var z:=.498 if fore else -.614
	var lead:=s*(.052 if fore else -.062)
	var foot:=(.564 if fore else -.692)+lead
	var limb:=("l" if s<0. else "r")+("f" if fore else "b")
	part("leg_"+limb,Vector3(x,1.045,z))
	# The stifle projects toward the ribs, the hock lies behind the hip.
	# Keep the front carpus slightly ahead of the elbow at rest.
	var upper:=[
		Vector4(-1.217,.46,.046,.069),Vector4(-1.111,.487,.096,.16),
		Vector4(-.994,.525,.116,.193),Vector4(-.884,.479,.106,.166),
		Vector4(-.779,.439,.081,.118),Vector4(-.656,.487+.22*lead,.063,.089),
		Vector4(-.521,.552+.45*lead,.043,.054),Vector4(-.462,.548+.58*lead,.045,.06),
		Vector4(-.389,.538+.67*lead,.033,.038)] if fore else [
		Vector4(-1.231,-.641,.063,.078),Vector4(-1.126,-.64,.112,.19),
		Vector4(-1.012,-.631,.134,.231),Vector4(-.882,-.574,.13,.222),
		Vector4(-.775,-.543,.103,.155),Vector4(-.666,-.625+.25*lead,.083,.114),
		Vector4(-.534,-.742+.52*lead,.046,.073),Vector4(-.466,-.777+.64*lead,.052,.08),
		Vector4(-.38,-.766+.76*lead,.034,.044)]
	upper.append_array([Vector4(-.258,foot-.055,.03,.035),Vector4(-.182,foot-.052,.041,.054),
		Vector4(-.141,foot-.028,.036,.045),Vector4(-.108,foot,.048,.053),Vector4(-.083,foot+.007,.036,.038)])
	var coat:=[STORM,STORM,STORM,DUSK,STORM,STORM,MIST,STORM,DUSK,DUSK,STORM,DUSK,INK,INK]
	var joint:Vector4=upper[7]
	var knee:=Vector3(x,-joint.x,joint.y)
	_loft(upper.slice(0,8),coat.slice(0,8),16,x,true)
	part("shin_"+limb,knee)
	ball(knee,Vector3(joint.z,.049,joint.w)*1.025,STORM,1,Vector3.ZERO,12)
	_loft(upper.slice(7),coat.slice(7),16,x,true)
	# Raised tendons track down the cannon and above the dewclaws.
	var ankle:=Vector3(x,.183,foot-.054)
	tube([Vector3(x+.027*s,-joint.x,joint.y-.025),Vector3(x+.025*s,.332,lerpf(joint.y,foot-.054,.53)-.02),
		ankle+Vector3(.024*s,0,-.021)],[.012,.008,.01],MIST,1,7)
	for j in 2:
		var p:=ankle+Vector3(0,.044+.026*j,-.001)
		ring(p,Vector3.UP,.039,.006 if j==0 else .004,OLD_GOLD if j==0 else BRONZE)
	for toe:float in [-1.,1.]:
		tube([ankle+Vector3(.02*toe,0,-.021),ankle+Vector3(.029*toe,-.028,-.047),
			ankle+Vector3(.026*toe,-.06,-.045)],[.012,.015,.002],HORN,8,7)
	var trace:=ankle+Vector3(.034*s,.048,0)
	gem(trace,trace+Vector3(.016*s,-.041,-.027),.011,WICK,4)
	for j in 4:
		var p:=trace+Vector3(.01*s,-.027+.009*j,-.021)
		var end:=p+Vector3(.012*s,-.053-.009*j,-.084+.031*cos(j*2.7))
		_frond(p,p+Vector3(.025*s,.006,-.086),end,.011,Vector3.RIGHT*s,REED,6)

	var heel:=Vector3(x,.108,foot)
	part("hoof_"+limb,heel)
	ball(heel,Vector3(.048,.038,.053),INK,8,Vector3.ZERO,12)
	for toe:float in [-1.,1.]:
		var mid:=x+.028*toe
		_loft([Vector4(-.115,foot,.019,.036),Vector4(-.093,foot+.006,.026,.057),
			Vector4(-.047,foot+.026,.028,.08),Vector4(-.012,foot+.034,.027,.088),
			Vector4(0.,foot+.034,.024,.083)],[DUSK,INK,INK,DUSK,HORN],12,mid,true,8)

# A diagonal pair bears the rider while the other folds and reaches forward.
# Map each sculpted link onto its two sockets. In flight, blend the rotations
# rather than the endpoints so the bones do not collapse into the belly.
static func _link(rest:Vector3,aim:Vector3,fold:float,air:float)->Basis:
	var scaled:=Vector3(rest.x,-sqrt(maxf(.001,aim.length_squared()-rest.x*rest.x-rest.z*rest.z)),rest.z)
	var turn:=Basis(Quaternion(scaled.normalized(),aim.normalized()))
	if air>0.:turn=turn.slerp(Basis(Vector3.RIGHT,fold),air)
	return turn.scaled_local(Vector3(1.,lerpf(scaled.y/rest.y,1.,air),1.))

static func stride(leg:Node3D,shin:Node3D,hoof:Node3D,level:Transform3D,fore:bool,wave:float,pace:float,air:float,tuck:float)->void:
	var hip:Vector3=leg.get_meta("rest")
	var knee:Vector3=shin.get_meta("rest")
	var heel:Vector3=hoof.get_meta("rest")
	if air==0. and pace==0. and level.is_equal_approx(Transform3D.IDENTITY):
		leg.transform=Transform3D(Basis.IDENTITY,hip)
		shin.transform=Transform3D(Basis.IDENTITY,knee)
		hoof.transform=Transform3D(Basis.IDENTITY,heel)
		return
	var high_fold:=(-.84 if fore else 1.13)*tuck
	var low_fold:=(1.57 if fore else .78)*tuck
	if air==1.:
		leg.transform=Transform3D(Basis(Vector3.RIGHT,high_fold),hip)
		shin.transform=Transform3D(Basis(Vector3.RIGHT,low_fold),leg.transform*(knee-hip))
		hoof.transform=Transform3D(Basis(Vector3.RIGHT,tuck+.23),shin.transform*(heel-knee))
		return
	var reach:=.365*pace*sin(wave)
	var lift:=maxf(0.,cos(wave))
	lift*=lift*pace
	var goal:=level*(heel+Vector3(0.,.132*lift,reach))
	# The shoulder rolls with the stride. The fore knee and hock flex in
	# opposite directions, keeping the pastern clear of the return stroke.
	var roll:=Vector3.BACK*reach*(.19 if fore else .12)
	var axis:=goal-hip-roll
	var rest:=heel-hip
	var size:=rest.length()
	var reach_error:=axis.length()-clampf(axis.length(),.947*size,1.05*size)
	roll+=axis.normalized()*reach_error
	axis=goal-hip-roll
	# Keep the hock on its side of the hip-to-hoof line even under load.
	var at:=(knee-hip).dot(rest)/rest.length_squared()
	var bow:=(knee-hip-rest*at).length()
	var offset:=bow+(.232 if fore else .136)*lift
	var bend:=axis*lerpf(at,.66,lift)+Vector3.BACK.slide(axis.normalized()).normalized()*offset*(1. if fore else -1.)
	var high:=_link(knee-hip,bend,high_fold,air)
	var low:=_link(heel-knee,axis-bend,low_fold,air)
	leg.transform=Transform3D(high,hip+roll*(1.-air))
	shin.transform=Transform3D(low,leg.transform*(knee-hip))
	var sole:=level.basis*Basis(Vector3.RIGHT,.46*lift)
	if air>0.:sole=sole.slerp(Basis(Vector3.RIGHT,tuck+.23),air)
	hoof.transform=Transform3D(sole,shin.transform*(heel-knee))

# Fine longitudinal fluting fades into the polished ivory of each tine.
func _beam(path:Array,radii:Array,sides:int=11) -> void:
	var start:int=_active.p.size()
	tube(path,radii,HORN,8,sides)
	for i in range(start,_active.p.size()):
		var uv:Vector2=_active.uv[i]
		var t:=uv.y
		var radius:float=radii[mini(radii.size()-1,roundi(t*(radii.size()-1)))]
		var grain:=sin(uv.x*TAU*4.+3.3*t)*.35+.65*cos(uv.x*TAU*5.-2.4*t)
		var c:=HORN.lerp(BRONZE,.31+.24*grain).lerp(FLAX,.17+smoothstep(.39,1.,t)*.83)
		_active.p[i]+=_active.n[i]*radius*.091*grain
		_active.c[i]=c.darkened(.24*(1.-grain)*(1.-t))

func _rack(s:float) -> void:
	var stock:=Vector3(.09*s,2.006,.958)
	var burr:=Vector3(.133*s,2.093,.94)
	var brow:=Vector3(.204*s,2.164,.932)
	var beam:=Vector3(.41*s,2.265,.827)
	var fork:=Vector3((.604+.039*s)*s,2.378,.695)
	var palm:=Vector3(.765*s,2.492+.036*s,.531)
	var crown:=Vector3(.866*s,2.676+.024*s,.467)
	_beam([stock,burr,brow,Vector3(.302*s,2.219,.905),beam,fork,palm,crown,
		Vector3(.837*s,2.848,.424),Vector3((.727-.057*s)*s,3.027+.063*s,.445)],
		[.061,.068,.054,.047,.051,.041,.046,.032,.019,.0014],16)
	_beam([brow,Vector3(.235*s,2.174,1.063),Vector3(.237*s,2.23,1.241),
		Vector3(.19*s,2.355+.039*s,1.378)],[.038,.029,.017,.001])
	_beam([beam,Vector3(.463*s,2.34,.903),Vector3(.468*s,2.462,.996),
		Vector3(.424*s,2.631-.033*s,1.03+.069*s)],[.038,.03,.017,.001])
	_beam([fork,Vector3(.599*s,2.482,.668),Vector3(.542*s,2.668,.72),
		Vector3(.482*s,2.824+.033*s,.827)],[.038,.031,.015,.001])
	_beam([palm,Vector3(.865*s,2.553,.617),Vector3(.957*s,2.655,.765),
		Vector3(.96*s,2.84+.035*s,.809)],[.035,.028,.016,.001])
	var snag:=Vector3(.963*s,2.747,.409)
	_beam([crown,snag,Vector3(1.052*s,2.861,.364),
		Vector3((1.078+.048*s)*s,3.001-.064*s,.392)],[.029,.023,.013,.001])
	if s<0.:
		_beam([snag,Vector3(-1.086,2.769,.471),Vector3(-1.173,2.87,.526)],[.02,.013,.001],8)
	else:
		# Broken spur on the older beam.
		_beam([palm,Vector3(.833,2.496,.413),Vector3(.844,2.533,.36)],[.025,.016,.01],9)
	var axis:=(brow-stock).normalized()
	var frame:=_axes(axis)
	ring(burr,axis,.065,.009,BRONZE)
	ring(burr-axis*.021,axis,.066,.005,OLD_GOLD)
	for i in 16:
		var angle:=i*TAU/16.
		var p:=burr+(frame.x*cos(angle)+frame.y*sin(angle))*.065
		ball(p+axis*.012,Vector3.ONE*(.009+.004*cos(2.23*i)),HORN,8,Vector3.ZERO,6)
	var tuft:=beam.lerp(fork,.44)
	_fern(tuft,Vector3(.082*s,.172,-.058),s)
	_fern(palm,Vector3(.18*s,.082,-.078),s)
	_lichen(beam,s,.174+.053*s)
	_lichen(palm,s,.338-.051*s)
	_lichen(snag,s,.179+.072*s)

func _fern(base:Vector3,reach:Vector3,s:float) -> void:
	var tip:=base+reach
	var curve:=base.lerp(tip,.51)+Vector3.UP*.049
	tube([base,curve,tip],[.007,.004,.001],REED,1,6)
	var normal:=Vector3(s*.23,.19,1.).normalized()
	var side:=reach.cross(normal).normalized()
	for j in 8:
		var t:=.08+.108*j
		var p:=base.lerp(tip,t)+Vector3.UP*.049*sin(t*PI)
		for f:float in [-1.,1.]:
			var q:=p+(side*f*.064+reach*.23)*(.35+.65*sin(PI*t))*(1.-.52*t)
			_frond(p,p.lerp(q,.41)+normal*.017,q,.012,normal,REED.lerp(FLAX,.32*t))
	_frond(curve,curve.lerp(tip,.4)+normal*.015,tip+reach*.132,.009,normal,WICK,6)

func _lichen(base:Vector3,s:float,drop:float) -> void:
	for i in 7:
		var f:=(i-3.)/3.
		var p:=base+Vector3(.035*s*f,0,-.021*f)
		var q:=p+Vector3(.041*s*(1.+f),-drop*(.76+.24*cos(i*2.7+s)),-.051+.047*sin(i*1.6))
		var mid:=p.lerp(q,.47)+Vector3(-.024*s,-.022,.028)
		var c:=REED.lerp(FLAX,.24+.19*sin(i*2.79))
		tube([p,mid,q],[.009,.005,.0008],c,1,5)
		_frond(p,mid+Vector3(.033*s,0,0),q,.015,Vector3.BACK,c,6 if i==3 else 1)
		if i==2 or i==6:
			gem(q,q+Vector3(0,-.027,-.004),.008,WICK,4)

func _tack(s:float) -> void:
	# Oxidised bronze cheek plates meet the broad leather breast strap.
	var disc:=Vector3(.353*s,1.129,.489)
	var trace:=[Vector3(.315*s,1.296,.057),Vector3(.336*s,1.218,.249),
		disc,Vector3(.31*s,1.093,.708),Vector3(.211*s,1.073,.896),Vector3(.046*s,1.046,.947)]
	tube(trace,[.039,.044,.043,.039,.037,.036],GRIP,7,10)
	for edge:float in [-1.,1.]:
		var seam:=[]
		for i in trace.size():
			var n:=Vector3(s*cos(i*.283),0,sin(i*.283))
			seam.append(trace[i]+n*.028+Vector3.UP*.029*edge)
		tube(seam,[.004,.005,.006,.005,.004,.004],OLD_GOLD,2,6)
	ball(disc,Vector3(.032,.096,.096),BRONZE,2,Vector3.ZERO,16)
	ring(disc+Vector3.RIGHT*s*.024,Vector3.RIGHT,.077,.009,OLD_GOLD)
	gem(disc+Vector3.RIGHT*s*.029,disc+Vector3.RIGHT*s*.071,.046,REED)
	for i in 8:
		var angle:=i*TAU/8.
		var pos:=disc+Vector3(s*.031,.058*sin(angle),.058*cos(angle))
		ball(pos,Vector3.ONE*.008,OLD_GOLD,2,Vector3.ZERO,6)
	# The crupper curves around the rump and passes under the tail.
	var hip:=Vector3(.332*s,1.096,-.625)
	var belt:=[Vector3(.363*s,1.236,-.317),Vector3(.319*s,1.146,-.439),
		hip,Vector3(.287*s,1.09,-.806),Vector3(.158*s,1.125,-.935),Vector3(0,1.141,-.957)]
	tube(belt,[.03,.026,.029,.025,.02,.016],GRIP,7,9)
	for i in belt.size():
		belt[i]+=Vector3(s*cos(.315*i)*.02,.014,-sin(.315*i)*.018)
	tube(belt,[.004,.005,.005,.004,.004,.003],OLD_GOLD,2,6)
	ring(hip+Vector3.RIGHT*s*.023,Vector3.RIGHT,.042,.007,OLD_GOLD)
	gem(hip+Vector3.RIGHT*s*.023,hip+Vector3.RIGHT*s*.058,.031,REED)
	_fern(hip,Vector3(.066*s,.137,-.187),s)
	_lichen(hip+Vector3.RIGHT*s*.026,s,.192)

# Each tine carries a distinct group of icicles, clear of the rider.
func _hoarfrost(s:float) -> void:
	for i in 3:
		var crown:Vector3=[Vector3(.41*s,2.265,.827),Vector3(.765*s,2.492+.036*s,.531),Vector3(.963*s,2.747,.409)][i]
		for k in 5:
			var u:float=(k-2.)*.5
			var root:=crown+Vector3(.046*s*u,.021*u,-.018*u)
			var tip:=root+Vector3(.018*s*u,-.095-.113*(.5+.5*cos(k*2.46+s+i*1.4)),.024*u)
			var shade:=WICK.lerp(BRONZE,.52+.24*sin(u*1.65))
			var neck:=root.lerp(tip,.28)
			tube([root,neck,tip],[.009,.014,.001],shade,6,6)
			if k%2==0:
				ball(tip,Vector3.ONE*.005,FLAX,4,Vector3.ZERO,6)
	var crown:=Vector3(.133*s,2.093,.94)
	for k in 3:
		var start:=crown+Vector3(.042*s*k,.01*k,-.007*k)
		gem(start,start+Vector3(.012*s,.129+.042*cos(k*2.),.025),.029,REED.lerp(WICK,k*.36),6)
