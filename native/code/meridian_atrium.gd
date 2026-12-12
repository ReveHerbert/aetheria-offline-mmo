extends Node3D
# The Meridian Atrium. Four procession gates and a hull hung below an
# inverted rib vault. The moving stair, landing slabs and floor are separate.
const Stone=preload("res://code/sea_stone.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const BAYS:=20
const R:=13.10
const BRONZE:=Color("ad7947")
const GOLD:=Color("dfb974")
const NIGHT:=Color("142b32")
const BASALT:=Color("263e44")
const MARBLE:=Color("667e77")
const CREAM:=Color("c4c6aa")
const WOOD:=Color("574038")
const JADE:=Color("23635d")
const SEA:=Color("23957c")
const GLASS:=Color("68d5b7")
const MINT:=Color("a7efd1")
const SUN:=Color("ffd491")
static var _cache:Array[ArrayMesh]=[]
var _s:Stone
var _canopy:Stone
var _north:Stone
var _out:=Z
var _side:=X
var _basis:=Basis.IDENTITY
var _half:=R*tan(PI/BAYS)

func _ready()->void:
	if _cache.is_empty():
		_north=Stone.new()
		_canopy=Stone.new()
		for i in BAYS:
			_out=Z.rotated(Y,TAU*i/BAYS)
			_side=Y.cross(_out)
			_basis=Basis(_side,Y,_out)
			_s=_north if _out.z<.01 else _canopy
			_bay(i)
		_cache.append(_north.finish())
		_cache.append(_canopy.finish())
		_s=Stone.new()
		_dome()
		_votive()
		_cache.append(_s.finish())
		_s=null
		_north=null
		_canopy=null
	var roof:=Node3D.new()
	roof.name="Canopy"
	add_child(roof)
	for i in 3:
		var part:=MeshInstance3D.new()
		part.name=["MeridianGalleries","SouthernGalleries","GalleonVault"][i]
		part.mesh=_cache[i]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i==0:add_child(part)
		else:roof.add_child(part)

# x increases along the tangent. Positive depth recedes from the room.
func _p(x:float,y:float,d:=0.)->Vector3:
	return _side*x+Y*y+_out*(R+d)

func _beam(x:float,y:float,d:float,w:float,h:float,depth:float,col:Color,kind:=0)->void:
	_s.block(_p(x,y,d),Vector3(w,h,depth),col,kind,_basis)

func _panel(a:Vector2,b:Vector2,c:Vector2,d:Vector2,z:float,tone:Color,kind:=0)->void:
	_s.face(_p(a.x,a.y,z),_p(b.x,b.y,z),_p(c.x,c.y,z),_p(d.x,d.y,z),tone,kind)

func _ring(x:float,y:float,d:float,r:float,w:float,hue:Color,kind:=2,n:=24)->void:
	var o:=Vector2(x,y)
	for i in n:
		var a:=Vector2.from_angle(TAU*i/n)
		var b:=Vector2.from_angle(TAU*(i+1)/n)
		_panel(o+a*r,o+b*r,o+b*(r-w),o+a*(r-w),d,hue,kind)

# Ribbed soffit, individually carved voussoirs and an inset line of brass.
func _arch(x:float,y:float,r:float,rise:float,d:float,width:float,tone:Color,count:=13)->void:
	for i in count:
		var lo:=PI*i/count
		var hi:=PI*(i+1)/count
		var a:=Vector2(cos(lo)*r,sin(lo)*rise)
		var b:=Vector2(cos(hi)*r,sin(hi)*rise)
		var start:=_p(x+a.x,y+a.y,d)
		var stop:=_p(x+b.x,y+b.y,d)
		var along:=start.direction_to(stop)
		var keystone:=i==count/2
		_s.block((start+stop)*.5,Vector3(start.distance_to(stop)*1.025,width*(1.41 if keystone else 1.),width*1.52),GOLD if keystone else tone.lightened(.025*(i%3)),2 if keystone else 0,Basis(along,_out.cross(along),_out))
		var e:=Vector2(x,y)
		_panel(e+a*.946,e+b*.946,e+b*.979,e+a*.979,d-width*.81,BRONZE,2)

func _bay(i:int)->void:
	var gate:=i%5==0
	var south:=i==0
	var statue:=i in [2,8,12,18]
	var mural:=i in [3,7,13,17]
	# The side gates straddle the cut at z=2. Keep the two small reveals
	# and the end pilaster on the removable side of that line.
	var w:=1.995 if i in [5,15] else _half+.005
	if not gate:
		_beam(0.,7.53,.81,w*2.,15.2,.72,BASALT)
	elif not south:
		_beam(0.,2.55,.59,w*2.,5.42,.78,BASALT)
	if gate:
		var sill:=.0 if south else 5.4
		_portal(sill,w)
		if south:_window(5.58,4.52,0)
		else:_window(.42,4.27,i)
	elif mural:
		_sails(i)
	elif statue:
		_keeper(i)
	else:
		_window(.46,4.21,i)
		_window(5.62,4.42,i+1)
	if not statue and not mural:
		_beam(0.,5.06,.02,w*2.,.43,.83,JADE)
		_beam(0.,4.81,-.19,w*2.,.1,.52,BRONZE,2)
		_beam(0.,5.29,-.16,w*2.,.13,.56,CREAM)
	if not south:
		_beam(0.,.21,-.03,w*2.,.42,.65,MARBLE)
		_beam(0.,.41,-.09,w*2.,.085,.64,BRONZE,2)
	# Upper balcony and openwork balustrade.
	_beam(0.,10.44,.0,w*2.,.52,1.14,MARBLE)
	_beam(0.,10.23,-.28,w*2.,.1,.55,GOLD,2)
	_beam(0.,10.69,-.22,w*2.,.14,.86,JADE)
	_beam(0.,11.62,-.51,w*2.,.105,.18,GOLD,2)
	_beam(0.,13.14,.18,w*2.,4.96,.29,NIGHT)
	for j in 9:
		var x:=(j-4)*.442
		_beam(x,11.16,-.51,.072,.85,.094,BRONZE,2)
		if j%2==0:
			_s.m.gem(_p(x,11.,-.51),_p(x,11.45,-.51),.111,GOLD,2)
	for s:float in [-1.,1.]:
		var x:=s*.88
		_beam(x,12.41,.006,1.44,2.77,.035,JADE.darkened(.21),3)
		_arch(x,13.37,.82,1.07,-.2,.139,CREAM,9)
		for j in 3:
			_beam(x+(j-1)*.34,12.61,-.042,.057,2.63,.085,BRONZE,2)
		_ring(x,13.64,-.105,.41,.068,GOLD)
		_s.m.gem(_p(x,13.99,-.119),_p(x,13.32,-.119),.117,GLASS)
	_beam(0.,12.51,-.24,.17,3.54,.22,MARBLE)
	_beam(0.,14.95,.0,w*2.,.69,.82,JADE)
	_beam(0.,15.14,-.27,w*2.,.135,.51,GOLD,2)
	# Shared pilaster at the clockwise end of this bay.
	var old:=_s
	var q:=_p(_half,0.,-.03)
	_s=_canopy if q.z>1.55 else _north
	_s.m.tube([q,q+Y*15.3],[.372,.296],MARBLE,0,9)
	for h:float in [.32,4.77,5.27,10.36,11.66,14.7]:
		_s.m.tube([q+Y*h,q+Y*(h+.16)],[.478,.431],BRONZE,2,9)
	_s.m.tube([q-_out*.36+Y*.5,q-_out*.29+Y*14.77],[.048,.039],CREAM,0,6)
	_s=old

func _portal(sill:float,w:float)->void:
	var spring:=sill+2.86
	var span:=1.67
	var rise:=1.55
	# Deep door reveal. The glimmer sits behind the crossing plane.
	_beam(0.,spring-.62,1.86,3.85,4.6,.15,NIGHT)
	_beam(0.,spring-.62,1.76,3.19,4.27,.03,JADE.darkened(.33),3)
	for s:float in [-1.,1.]:
		var x:=s*span
		_beam(s*(w-.12),sill+2.19,.74,.24,4.37,2.,MARBLE)
		_beam(x,sill+1.43,-.04,.34,2.88,.59,JADE)
		_beam(x,sill+1.43,-.36,.097,2.88,.08,GOLD,2)
		_beam(x,sill+.28,-.05,.48,.56,.81,CREAM)
		_beam(x,spring,-.07,.51,.28,.8,BRONZE,2)
		_beam(s*1.47,sill+1.69,1.73,.038,3.32,.08,GLASS,3)
		_s.m.gem(_p(s*1.34,sill+.28,1.68),_p(s*1.34,sill+3.39,1.68),.077,SUN)
		_s.m.gem(_p(x,spring-.31,-.457),_p(x,spring-1.11,-.457),.119,SUN)
	_arch(0.,spring,span,rise,-.09,.34,CREAM,17)
	for i in 17:
		var a:=Vector2.from_angle(i*PI/17.)*Vector2(span,rise)+Vector2(0,spring)
		var b:=Vector2.from_angle((i+1)*PI/17.)*Vector2(span,rise)+Vector2(0,spring)
		_panel(a,b,Vector2(b.x,sill+4.91),Vector2(a.x,sill+4.91),.21,JADE)
	_s.m.gem(_p(0.,spring+1.8,-.4),_p(0.,spring+1.05,-.4),.18,GLASS)
	_ring(0.,sill+2.29,1.65,.94,.045,GOLD)
	for i in 8:
		var a:=i*PI*.25
		var o:=_p(0.,sill+2.29,1.58)
		var v:=_side*cos(a)+Y*sin(a)
		_s.m.gem(o+v*.12,o+v*(.65 if i%2 else 1.16),.071,SUN)

func _window(y:float,h:float,i:int)->void:
	var crown:=y+h-1.35
	_beam(0.,y+h*.5,.34,3.58,h,.18,NIGHT)
	_arch(0.,crown,1.5,1.33,-.073,.18,MARBLE)
	for j in 5:
		var x:=(j-2.)*.562
		var height:=h-.23-.116*(j-2)*(j-2)
		var shade:=SEA if (j+i)%2 else JADE
		_beam(x,y+height*.5,.172,.51,height,.09,shade,3)
		_beam(x,y+height*.44,.114,.044,height*.83,.066,BRONZE,2)
		_s.m.gem(_p(x,y+.22,.06),_p(x,y+height*.53,.06),.124,GLASS if j%2 else SEA)
		_s.m.gem(_p(x,y+height*.8,.06),_p(x,y+height*.5,.06),.14,SUN if j==2 else GLASS)
	_ring(0.,crown+.18,-.086,.81,.098,GOLD)
	_ring(0.,crown+.18,-.096,.631,.051,CREAM)
	for k in 6:
		var v:=_side*cos(k*TAU/6.)+Y*sin(k*TAU/6.)
		var p:=_p(0.,crown+.18,-.11)
		_s.m.gem(p+v*.04,p+v*.56,.091,SUN if k%2 else GLASS)
	for sign_side:float in [-1.,1.]:
		_beam(1.5*sign_side,y+(h-1.35)*.5,-.05,.16,h-1.35,.35,CREAM)

# Tall narrative glass. Golden hulls under sea-green moons.
func _sails(i:int)->void:
	var moon:=.55 if i<10 else -.55
	_beam(0.,5.25,.25,3.54,9.81,.16,NIGHT)
	for j in 7:
		var x:=(j-3)*.466
		var h:=9.21-absf(j-3)*.32
		_beam(x,.66+h*.5,.1,.433,h,.08,SEA.darkened(.11+.13*(j%3)),3)
		for k in 6:_beam(x,.57+k*1.41,.044,.445,.035,.038,BRONZE,2)
	_arch(0.,8.18,1.67,1.71,-.031,.22,CREAM)
	_ring(moon,7.69,-.04,1.02,.16,GLASS,3)
	_ring(moon,7.69,-.06,.89,.12,SUN,3)
	for j in 3:
		var x:=(j-1)*.92
		var top:=7.99-absf(x)*1.03
		_beam(x,(top+3.46)*.5,-.13,.061,top-3.46,.06,GOLD,2)
		for row in 2:
			var y:=top-.35-row*1.49
			var w:=.29+.082*row
			_panel(Vector2(x-w,y),Vector2(x+w,y+.12),Vector2(x+w+.11,y-1.11),Vector2(x-w+.065,y-1.25),-.158,MINT if (j+row)%2==0 else SUN,3)
			_s.bar(_p(x-w-.09,y,-.19),_p(x+w+.15,y+.12,-.19),.045,.047,BRONZE,2)
			_s.bar(_p(x,y+.07,-.19),_p(x+.09,y-1.14,-.19),.041,.033,BRONZE,2)
	_panel(Vector2(-1.51,3.83),Vector2(1.51,3.89),Vector2(.97,2.77),Vector2(-1.02,2.77),-.22,WOOD)
	for j in 7:_beam((j-3)*.333,3.43,-.251,.146,.26,.049,SUN,3)
	for row in 4:
		for j in 12:
			var x:=-1.52+j*.25
			var y:=1.04+row*.48
			var v:=.14*sin(j*.91+row*.86)
			var next:=.14*sin((j+1)*.91+row*.86)
			_s.bar(_p(x,y+v,-.16),_p(x+.25,y+next,-.16),.083,.073,GLASS if row%2 else GOLD,3 if row%2 else 2)

# A divided cloak opens over each pilot's lantern.
func _keeper(i:int)->void:
	_beam(0.,1.16,.0,3.26,1.63,.93,BASALT)
	_beam(0.,2.,.0,3.35,.24,1.1,BRONZE,2)
	_beam(0.,5.89,.34,3.47,7.73,.11,JADE)
	_arch(0.,8.01,1.69,1.8,-.16,.23,CREAM)
	_ring(0.,7.14,.11,1.31,.102,GOLD)
	_ring(0.,7.14,.096,1.13,.048,SUN,3)
	_s.m.tube([_p(0,2.13,.45),_p(0,4.7,.44),_p(0,6.21,.41)],[.98,.67,.88],MARBLE,0,10)
	for j in range(-4,5):
		var x:=j*.205
		_s.m.tube([_p(x,2.1,-.28+.18*x*x),_p(x*.68,4.33,-.146),_p(x*.91,5.83,-.2)],[.148,.082,.107],CREAM.darkened(.11 if j%2 else .21),0,6)
	_s.m.ball(_p(.0,7.09,.24),Vector3(.61,.94,.61),MARBLE,0,Vector3.ZERO,10)
	_s.m.ball(_p(.0,7.,-.093),Vector3(.397,.593,.397),NIGHT,0,Vector3.ZERO,10)
	_s.m.gem(_p(.0,7.24,-.464),_p(.0,6.89,-.524),.094,BRONZE,2)
	for side:float in [-1.,1.]:
		var shoulder:=_p(side*.57,6.,.12)
		var elbow:=_p(side*1.08,5.34,-.16)
		var hand:=_p(side*.26,5.03,-.36)
		_s.m.tube([shoulder,elbow,hand],[.45,.31,.167],CREAM,0,8)
		_s.m.blade(shoulder,_p(side*1.86,5.67,-.23),_p(side*1.27,2.33,-.25),.39,MARBLE,0,_out)
		_s.m.tube([_p(side*.22,7.8,-.19),_p(side*.48,7.12,-.39),_p(side*.33,6.36,-.28)],[.18,.107,.041],CREAM,0,8)
		_s.m.gem(_p(side*.14,7.17,-.46),_p(side*.196,7.087,-.462),.036,SUN)
		_s.m.gem(_p(side*.14,7.54,-.414),_p(side*.86,8.29,-.23),.116,GOLD,2)
	_s.lamp(_p(0.,5.28,-.38),SUN if i<10 else MINT,.346)

func _dome()->void:
	var foot:=Y*15.3
	for i in BAYS:
		var a:=Z.rotated(Y,(i-.5)*TAU/BAYS)
		var b:=Z.rotated(Y,(i+.5)*TAU/BAYS)
		var radius:=R/cos(PI/BAYS)
		for j in 8:
			var t:=j*.125
			var next:=(j+1)*.125
			var v:=foot+Y*6.37*sin(t*1.47)
			var w:=foot+Y*6.37*sin(next*1.47)
			var r:=radius-(radius-2.37)*t
			var q:=radius-(radius-2.37)*next
			_s.face(v+a*r,v+b*r,w+b*q,w+a*q,JADE.darkened(.32 if (j+i)%2 else .45))
			_s.bar(v+a*r,w+a*q,.246,.31,BRONZE if i%5==0 else MARBLE,2 if i%5==0 else 0)
			_s.bar(v+a*r-Y*.156,w+a*q-Y*.156,.059,.067,GOLD,2)
			if j in [2,6]:_s.bar(v+a*r,v+b*r,.104,.123,GOLD,2)
			if j==7:
				_s.face(w+a*q,w+b*q,Y*21.99+b*.1,Y*21.99+a*.1,SEA if i%2 else GLASS,3)
				_s.bar(w+a*q,Y*21.99+a*.1,.081,.099,BRONZE,2)
	_s.m.ring(Y*21.55,Y,2.34,.14,GOLD)
	_s.m.ring(Y*21.63,Y,1.68,.083,BRONZE)
	_s.m.ball(Y*21.92,Vector3(.43,.11,.43),SUN,3)

func _stay(a:Vector3,b:Vector3,width:=.032)->void:
	_s.m.tube([a,a.lerp(b,.5)-Y*.19,b],[width,width*.82,width],BRONZE,2,5)

# The suspended model ship carries stitched sails and gilded strakes.
func _votive()->void:
	var o:=Y*15.61
	for side:float in [-1.,1.]:
		var last:=Vector3.ZERO
		for i in 17:
			var t:=(i-8.)/8.
			var keel:=o+X*3.68*t+Y*(.091+.44*t*t)
			var rim:=keel+Z*side*(.21+.68*(1.-t*t))+Y*(.86+.34*t*t)
			if i:
				var prior:=t-.125
				var a:=o+X*3.68*prior+Y*(.091+.44*prior*prior)
				_s.face(a,keel,rim,last,WOOD)
				for k in 4:
					var f:=.22+k*.26
					_s.bar(a.lerp(last,f),keel.lerp(rim,f),.054,.05,BRONZE if k<3 else GOLD,2)
			if i%2:_s.m.ball(rim.lerp(keel,.255)+Z*side*.029,Vector3(.091,.077,.053),SUN,3,Vector3.ZERO,7)
			last=rim
		_s.bar(o+X*3.56*side+Y*1.4,o+X*4.86*side+Y*5.6,.049,.049,BRONZE,2)
		_s.lamp(o+X*3.45*side+Y*1.92,SUN,.29)
	_s.m.tube([o-X*3.67+Y*.53,o+Y*.102,o+X*3.67+Y*.53],[.107,.145,.107],GOLD,2,7)
	for j in range(-1,2):
		var h:=5.28-.97*absf(j)
		var mast:=o+X*2.15*j
		_s.bar(mast+Y*.43,mast+Y*h,.119,.113,WOOD)
		for row in 2:
			var top:=mast+Y*(h-.29-row*1.44)
			var width:=.8+.214*row
			_s.bar(top-X*(width+.17),top+X*(width+.17),.083,.086,BRONZE,2)
			for side:float in [-1.,1.]:_stay(top+X*side*width,mast+Z*side*.72+Y,.024)
			for k in 8:
				var t:=k*.125
				var nt:=t+.125
				var a:=top-Y*1.27*t+Z*.46*sin(PI*t)
				var b:=top-Y*1.27*nt+Z*.46*sin(PI*nt)
				var v:=X*width*(.85+.17*t)
				var w:=X*width*(.85+.17*nt)
				_s.face(a-v,a+v,b+w,b-w,CREAM if j else JADE)
				_s.bar(a-v,b-w,.032,.033,GOLD,2)
				_s.bar(a+v,b+w,.032,.033,GOLD,2)
				if not j:_s.bar(a+Z*.038,b+Z*.038,.118,.053,GOLD,2)
		for s:float in [-1.,1.]:_stay(mast+Y*h,o+X*3.74*s+Y*1.81)
	_s.block(o+Y*.84,Vector3(5.72,.17,1.24),WOOD)

