extends Node3D
# Each bank is entirely north of the gallery. The floor, bridge and combat
# bounds come from the expedition. No lights or colliders are added here.
const Stone=preload("res://code/sea_stone.gd")
const U:=Vector3.UP
const R:=Vector3.RIGHT
const F:=Vector3.BACK
const DARK:=Color("172936")
const IVORY:=Color("d4cbb1")
const GOLD:=Color("ce995f")
const BRASS:=Color("9e8058")
const WOOD:=Color("563b32")
const SILVER:=Color("abc6cf")
const SEA:=Color("387573")
const WARM:=Color("ffc280")
const BANK:=[
	["30535f","9ddbf7","TheSubmergedBell","FloodRose"],
	["313f54","c8a9e3","NightWatch","WinterWreck"],
	["394b58","96ccd3","TheQuietVerdict","TheWingedLaw"],
	["1d5451","6aceb1","WhaleboneLyre","MotherOfPearls"],
	["36375a","bfa6ed","TheSilverTide","UnclaimedDiadem"],
	["334d6b","b4defc","FallenOculus","CaptiveComet"],
	["436579","b6e3ff","TheSextons","FuneralKeel"],
	["384364","c3bbfc","TheStarReader","VaelorasSign"]]

static var _archive:={}
var _wall:Stone
var _moving:Stone
var _rock:Color
var _glow:Color
var _body:MeshInstance3D
var _pivot:=Vector3.ZERO
var _axis:=F
var _sway:=0.
var _drift:=0.
var _elapsed:=0.

func build(site:int,leg:int)->void:
	if site<10 or site>17 or leg<0 or leg>1 or get_child_count()>0:return
	var palette:Array=BANK[site-10]
	_rock=Color(palette[0])
	_glow=Color(palette[1])
	var key:=2*(site-10)+leg
	if not _archive.has(key):
		_wall=Stone.new()
		_moving=Stone.new()
		_foreshore(site,leg)
		match key:
			0:_belfry()
			1:_rose()
			2:_lantern()
			3:_wreck()
			4:_verdict()
			5:_dragon()
			6:_lyre()
			7:_bloom()
			8:_tides()
			9:_diadem()
			10:_dome()
			11:_comet()
			12:_sextons()
			13:_longboat()
			14:_telescope()
			15:_constellation()
		_archive[key]=[_wall.finish(),_moving.finish(),_pivot,_axis,_sway,_drift]
		_wall=null
		_moving=null
	var bank:Array=_archive[key]
	_install(bank[0],palette[leg+2])
	_body=_install(bank[1],"TidalMechanism")
	_pivot=bank[2]
	_axis=bank[3]
	_sway=bank[4]
	_drift=bank[5]
	_elapsed=float(key)*.68
	_process(0.)

func _install(mesh:ArrayMesh,title:String)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.name=title
	piece.mesh=mesh
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece

func _process(dt:float)->void:
	if not _body:return
	_elapsed+=dt
	var basis_now:=Basis(_axis,sin(_elapsed*.68)*_sway)
	_body.transform=Transform3D(basis_now,_pivot-basis_now*_pivot+U*_drift*sin(_elapsed*.84))

func _motion(center:Vector3,swing:float,lift:=0.,axis:=F)->void:
	_pivot=center
	_axis=axis
	_sway=swing
	_drift=lift

# Low island shelf, interrupted by drift and saltwater. Each stretch of
# shore has its own strand line rather than a repeating rim of scenery.
func _foreshore(site:int,leg:int)->void:
	var tide:=RandomNumberGenerator.new()
	tide.seed=27311*site+631*leg
	for i in range(-8,9):
		var phase:=i*1.72+site*.8+leg*2.
		var p:=Vector3(i*1.5,-1.34,-16.3+1.23*cos(phase))
		var h:=tide.randf_range(.72,2.4)+absf(i)*.084
		if site==11:h*=.57
		if site==15:h*=.86
		var r:=Vector3(tide.randf_range(1.38,2.41),h,1.96)
		var rot:=Vector3(.32*cos(phase),.22,.22*sin(phase))
		_wall.m.ball(p,r,_rock.darkened(.17+.14*sin(phase)),0,rot,7)
		var q:=p+Vector3(.14,.37,1.16)
		_wall.m.gem(q-U*1.28,q+Vector3(.74*sin(phase),h,.18),1.27,_rock,0)
		if site==16:_wall.m.ball(p+U*h*.64,r*Vector3(.82,.43,.83),SILVER,0,rot,7)
	for j in 10:
		var t:=j*.74+site*1.4+leg
		var p:=Vector3((j-4.5)*2.65+tide.randf_range(-.51,.51),-.42,-13.7-.81*cos(t))
		var h:=tide.randf_range(.65,2.49)
		var dir:=R if sin(t)>0. else -R
		var v:=Vector3(tide.randf_range(-.34,.34),1.,.11)
		var tip:=p+v*h
		match site:
			10:
				_wall.block(p,Vector3(2.07,h*1.73,1.33),_rock,0,Basis(F,.26*sin(t)))
				if j%2==leg:
					_wall.m.tube([p-U,tip+U*.63],[.51,.42],_rock.lightened(.17),0,8)
					_wall.m.ring(tip+U*.41,U,.43,.077,BRASS)
					_wall.m.gem(tip+U*.6,tip+U*1.28,.21,_glow)
			11:
				if j in [3,4,7]:continue
				_wall.m.tube([p-U*2.,tip],[.23,.16],WOOD,0,7)
				_wall.m.tube([tip-v*.31,tip-v*.19],[.22,.21],GOLD,2,7)
				if j%2==0:
					_wall.m.gem(tip,tip+U*.56,.19,WARM)
					_wall.m.tube([tip+U*.44,tip+U*.66],[.24,.04],BRASS,2,6)
					_wall.bar(tip-U*.67,p+dir*1.97-U*.74,.19,.31,WOOD)
			12:
				_wall.m.tube([p-U*1.68,tip],[.97,.78],_rock,0,6)
				_wall.m.tube([tip-U*.07,tip+U*.28],[.93,.89],IVORY,0,6)
				_wall.m.gem(tip+F*.86,tip+F*.86-U*.74,.13,GOLD,2)
			13:
				for k in 3:
					var d:=dir*(k-1.)*.44
					_wall.m.tube([p-U+d,p+d*1.4+U*.6,tip+d*2.+U*.32*k],[.35,.24,.012],IVORY.darkened(.12*k),0,7)
				_wall.m.ball(tip,Vector3.ONE*.15,_glow,3,Vector3.ZERO,7)
			14:
				_wall.m.ball(p,Vector3(1.61,.87,1.13),_rock,0,Vector3.ZERO,8)
				for k in 4:
					var d:=R.rotated(U,k*PI*.5)
					_wall.m.blade(p,p+d*1.2,p+d*1.32+U*h*.67,.64,SILVER,0,U)
				_wall.m.ball(p+U*.81,Vector3.ONE*.36,_glow,3,Vector3.ZERO,9)
			15:
				_wall.m.gem(p-U*1.12,tip,.78,_rock.lightened(.17),0)
				for k in 2:
					var stone:=tip+Vector3(.23*k,.78+k*1.19,.13)
					var radius:=.61-.36*k
					_wall.block(stone,Vector3.ONE*radius,BRASS if k else _rock,2 if k else 0,Basis.from_euler(Vector3(t,t*.47,t*.39)))
			16:
				_wall.m.gem(p-U*1.7,tip+U*h*.94,.86,SILVER,0)
				_wall.m.gem(p+F*.69-U,tip+F*.69+dir*.55,.39,_glow.darkened(.39),3)
			17:
				_wall.block(p-U*.69,Vector3(2.34,h+.48,1.92),_rock,0,Basis(F,.12*cos(t)))
				if j%3!=1:
					_wall.m.gem(p-U,tip,.53,BRASS,2)
					_flare(_wall,tip,.29,_glow)

func _plinth(at:Vector3,w:float,d:float,h:float)->void:
	_wall.block(at+U*(h*.5-1.6),Vector3(w,h+3.2,d),_rock.darkened(.26))
	_wall.block(at+U*(h-.25),Vector3(w+.62,.54,d+.6),_rock)
	_wall.block(at+U*(h-.53),Vector3(w+.27,.12,d+.28),BRASS,2)
	var count:=maxi(1,floori(w/1.35))
	for i in count:
		var p:=at+Vector3(((i+.5)/count-.5)*w,h-.71,d*.5+.062)
		_wall.m.gem(p,p-U*minf(1.7,h),.19 if i%2 else .26,SILVER,2)

func _pier(p:Vector3,h:float,w:=1.)->void:
	_wall.column(p-U*1.3,h+1.3,w,_rock,_rock.lightened(.23))
	var top:=p+U*h
	_wall.m.tube([top,top+U*.36*w],[w*1.21,w*.89],BRASS,2,8)
	_wall.m.gem(top+U*.34*w,top+U*2.8*w,w*.79,_rock.lightened(.29),0)
	_wall.m.gem(top+F*w*1.12-U*.13,top+F*w*1.12-U*1.47*w,.21*w,_glow)

func _drop(p:Vector3,fall:float,r:float,hue:Color)->void:
	var end:=p-U*fall
	_wall.m.tube([p,end],[.032,.029],BRASS,2,5)
	_wall.m.gem(end+U*.08,end-U*(r*3.1),r,hue)
	_wall.m.ring(end-U*r*.36,U,r*.87,r*.18,GOLD)

func _flare(s:Stone,o:Vector3,scale_:float,hue:Color)->void:
	s.m.ball(o,Vector3.ONE*scale_*.39,hue,3,Vector3.ZERO,8)
	for i in 8:
		var ray:=R.rotated(F,i*PI*.25)
		s.m.gem(o,o+ray*scale_*(.68 if i%2 else (1.42 if i%4==2 else 1.)),scale_*.12,hue)

func _cord(a:Vector3,b:Vector3,drop:float,links:bool=false)->void:
	var mid:=a.lerp(b,.5)-U*drop
	_wall.m.tube([a,mid,b],[.054,.05,.054],BRASS,2,5)
	if not links:return
	for i in range(1,12):
		var t:=i/12.
		var p:=a.lerp(b,t)-U*drop*(1.-pow(2.*t-1.,2.))
		_wall.m.ball(p,Vector3(.13,.16,.13),GOLD if i%3 else _glow,2 if i%3 else 3,Vector3.ZERO,6)

# Abbey. A working bell, followed by its answering wheel of salt glass.
func _belfry()->void:
	var o:=Vector3(-1.,0.,-17.8)
	_plinth(o,9.3,5.2,2.1)
	for side:float in [-1.,1.]:
		var pier:=o+R*4.02*side
		_pier(pier,11.65,.83)
		_wall.bar(pier-U+R*2.65*side+F*2.4,pier+U*7.9,.86,.92,_rock)
		_wall.bar(pier+U*11.37,o+U*16.1,1.26,1.27,SILVER)
		_wall.bar(pier+U*11.63+F*.71,o+U*16.32+F*.71,.16,.19,GOLD,2)
		for j in 3:
			var pt:=o+Vector3(side*(7.2+j*2.52),0.,-2.)
			_pier(pt,7.3-j*1.4,.51)
			_drop(pt+U*(6.7-j*1.4)+F*.95,1.1,.19,_glow)
	_wall.arch(o-R*4.+U*8.6,o+R*4.+U*8.6,4.61,.62,IVORY)
	_wall.block(o+U*10.4,Vector3(8.43,.68,.89),WOOD)
	_wall.m.ring(o+U*13.88,F,.82,.16,GOLD)
	_flare(_wall,o+U*13.88,.6,_glow)
	var hinge:=o+U*10.4
	_motion(hinge,.104)
	var bell:=hinge-U*5.86
	var profile:=[2.5,2.55,2.22,1.93,1.51,1.39,1.37,1.26,.62,.57]
	var heights:=[.0,.22,.52,.9,2.04,3.8,4.17,4.49,4.96,5.77]
	for i in profile.size()-1:
		_moving.m.tube([bell+U*heights[i],bell+U*heights[i+1]],[profile[i],profile[i+1]],GOLD if i in [0,5,7] else BRASS.darkened(.23),2,24)
	_moving.m.tube([bell-U*.87,bell+U*.08],[.2,.19],DARK,2)
	_moving.m.ball(bell-U*.87,Vector3(.46,.51,.46),_glow,3)
	for i in 18:
		var out:=F.rotated(U,TAU*i/18.)
		_moving.m.gem(bell+out*1.41+U*3.76,bell+out*1.61+U*1.99,.148,GOLD if i%3 else _glow,2 if i%3 else 3)

func _rose()->void:
	var o:=Vector3(0.,8.55,-18.5)
	_plinth(o-U*8.55,17.,4.1,2.24)
	for side:float in [-1.,1.]:
		var p:=Vector3(7.85*side,0.,-17.26)
		_pier(p,13.,.84)
		_pier(p+Vector3(side*4.,0.,2.),6.38,.67)
		_wall.bar(p+Vector3(side*4.,5.7,2.),p+U*10.8,.41,.62,SILVER)
		_wall.bar(p+U*10.24,o+U*8.37,.64,.92,IVORY)
		for j in 3:
			var tube:=p+Vector3(side*(1.72+j*.58),0,-2.43)
			var h:=12.5-j*1.93
			_wall.m.tube([tube-U,tube+U*h],[.35,.24],BRASS,2,8)
			_wall.m.ring(tube+U*h,U,.27,.078,GOLD)
	_wall.m.ring(o,F,6.53,.39,_rock.lightened(.17),0)
	_wall.m.ring(o+F*.38,F,6.46,.092,GOLD)
	_wall.m.ring(o+F*.25,F,4.32,.16,IVORY,0)
	_wall.m.ring(o,F,1.55,.18,GOLD)
	for i in 16:
		var u:=U.rotated(F,i*TAU/16.)
		var v:=u.rotated(F,PI/16.)
		_wall.m.blade(o+u*1.46,o+u*3.4-F*.72,o+u*6.46,.83,_glow.darkened(.28) if i%2 else SEA,3,F)
		_wall.bar(o+v*1.46,o+v*6.37,.13,.18,IVORY)
		_wall.m.ring(o+u*5.37,F,.83,.088,GOLD)
		_wall.m.gem(o+u*5.02,o+u*5.93,.19,WARM)
	_motion(o,.42)
	_flare(_moving,o,1.07,WARM)

# Starless Sea. The old beacon still burns beyond the capstan. Its lost
# sister hangs from the last standing mast of a wrecked merchantman.
func _lantern()->void:
	var focus:=Vector3(-1.,15.4,-17.9)
	for s:float in [-1.,1.]:
		var root:=Vector3(-1.+10.*s,-1.7,-18.)
		_wall.m.tube([root,root+Vector3(-s,8.,-.44),focus+Vector3(4.7*s,-.62,0.),focus],[1.68,1.14,.65,.36],_rock,0,9)
		_wall.m.tube([root+F*1.35,root+Vector3(-s,8.,.65),focus+Vector3(4.7*s,-.56,.7),focus+F*.37],[.19,.16,.12,.08],BRASS,2,7)
		var pin:=root+Vector3(-s,8.,.74)
		_wall.m.ring(pin,F,1.64,.18,GOLD)
		_wall.m.ring(pin,F,1.19,.28,DARK)
		_wall.lamp(pin+F*.7,_glow,.72)
		_cord(pin+U*1.3,focus,2.7,true)
		var ledge:=Vector3(6.7*s,0.,-13.2)
		_wall.m.gem(ledge-U*1.7,ledge+U*5.2,.96,_rock,0)
		_wall.m.gem(ledge+U*.6+F,ledge+U*3.+F,.23,_glow)
	_motion(focus,.076)
	var o:=focus-U*8.01
	_moving.m.tube([focus,o+U*3.1],[.12,.14],BRASS,2,8)
	_moving.m.ring(focus-U*1.1,F,.73,.11,GOLD)
	_moving.m.ball(o,Vector3(1.33,2.66,1.33),_glow.darkened(.11),3,Vector3.ZERO,18)
	for s:float in [-1.,1.]:
		var p:=o+U*s*2.83
		_moving.m.tube([p,p+U*s*.24,p+U*s*1.72],[2.65,2.49,.22],_rock,2,12)
		_moving.m.ring(p,U,2.67,.17,GOLD)
		_moving.m.ring(p+U*s*1.1,U,1.21,.1,BRASS)
		_moving.m.gem(p+U*s*1.45,p+U*s*2.62,.43,WARM)
	for i in 12:
		var edge:=F.rotated(U,i*TAU/12.)
		var p:=o+edge*2.46
		_moving.m.tube([p-U*2.9,p+edge*.38,p+U*2.9],[.16,.11,.16],GOLD,2,7)
		_moving.m.gem(p+edge*.43+U*.62,p+edge*.43-U*.62,.22,WARM)

func _wreck()->void:
	var o:=Vector3(.44,0.,-17.4)
	var last:=Vector3.ZERO
	for i in range(-10,11):
		var t:=i*.1
		var height:=2.8+1.25*t+1.38*t*t
		var p:=o+R*i*1.1
		var rim:=p+U*height+F*(2.88-1.93*t*t)
		_wall.m.tube([p-U*1.83,p+F*1.6-U*.13,rim,rim+U*.48],[.28,.25,.19,.16],WOOD,0,7)
		if i>-10:
			for j in 4:
				if (i in [-4,-3,6] and j<3) or (i< -7 and j==2):continue
				_wall.bar(last-U*j*.64,rim-U*j*.64,.22,.59,WOOD.lightened(.025*j))
			_wall.bar(last+U*.25,rim+U*.25,.27,.15,BRASS,2)
		if i%2==0:
			_wall.m.ring(rim-U*.85+F*.2,F,.27,.069,GOLD)
			_wall.m.ball(rim-U*.85+F*.19,Vector3(.23,.23,.09),DARK)
		last=rim
	for index in 3:
		var p:=o+Vector3(-6.+index*6.,1.,-.6)
		var h:float=[6.,15.45,11.31][index]
		var tip:=p+U*h+R*(index*1.95-2.6)
		_wall.m.tube([p-U*2.,tip],[.44,.14],WOOD,0,10)
		var yard:=tip-U*2.2
		_wall.bar(yard-R*3.77-U*.75,yard+R*3.77+U*.75,.21,.21,WOOD)
		for s:float in [-1.,1.]:
			_cord(tip,yard+R*3.67*s+U*.75*s,.25)
			_cord(yard+R*3.67*s+U*.75*s,p+R*3.4*s+F*2.2+U*1.9,.55)
		if index==0:continue
		for i in 11:
			var frac:=(i-5.)/5.
			var a:=yard+R*3.3*frac+U*.64*frac+F*.08
			var b:=a+Vector3(.63,.12,0.)
			var cloth:=Color("37545c") if index==1 else Color("42384f")
			for j in 4:
				var fall:=1.1+.14*sin(i*.36)
				var drop:=Vector3(.22,-fall,.54*cos(j*.88))
				var end:=drop if j<3 else drop*(.46+.47*sin(i*1.91))
				_wall.face(a,b,b+end,a+drop,cloth.lightened(.04*(j%3)),0)
				if i%3==0:_wall.bar(a,a+drop,.047,.048,BRASS,2)
				a+=drop
				b+=drop
	_wall.bar(o+R*9.+U*4.,o+R*13.8+U*7.9,.3,.34,WOOD)
	_cord(o+R*13.7+U*7.83,o+R*7.3+U*12.16,.55)
	var hook:=o+Vector3(-4.37,12.58,-.6)
	_motion(hook,.189)
	_moving.m.tube([hook+R*.44,hook-U*3.88],[.06,.08],BRASS,2,6)
	_moving.lamp(hook-U*4.68,_glow,.95)

# Ivory Synod. The scales have begun to tip. Beyond them is the relief
# of the first judge, with swept horns and bronze flight feathers.
func _verdict()->void:
	var p:=Vector3(0.,0.,-18.42)
	_plinth(p,6.5,4.,1.93)
	_pier(p,10.34,1.1)
	var fulcrum:=p+U*10.35+F*1.85
	_wall.m.ring(fulcrum,F,1.65,.23,IVORY,0)
	_wall.m.ring(fulcrum,F,1.19,.09,GOLD)
	_wall.bar(p+U*10.35,fulcrum,.66,.62,BRASS,2)
	_motion(fulcrum,.087)
	_moving.bar(fulcrum-R*10.,fulcrum+R*10.,.41,.4,BRASS,2)
	_moving.m.ball(fulcrum+F*.38,Vector3(.7,.74,.3),_glow,3)
	for s:float in [-1.,1.]:
		var hook:=fulcrum+R*8.43*s
		var plate:=hook-U*5.75
		_moving.m.tube([fulcrum+U*3.,hook-U*.15],[.19,.11],IVORY,0)
		_moving.m.gem(hook-U*.47,hook+U*1.87,.42,GOLD,2)
		_moving.m.tube([plate-U*.61,plate],[.77,2.6],BRASS,2,18)
		_moving.m.ring(plate,U,2.61,.14,GOLD)
		for i in 4:
			var v:=R.rotated(U,i*PI*.5+.71)
			_moving.m.tube([hook,plate+v*2.47],[.044,.067],GOLD,2,5)
		for i in 5:
			var v:=R.rotated(U,i*TAU*.2)
			_moving.m.gem(plate+v*.63,plate+U*(1.71+s*.72)+v*1.6,.47,IVORY if i else _glow,0 if i else 3)
		_pier(p+Vector3(12.37*s,0.,-2.),7.34,.74)
		_wall.m.blade(p+Vector3(11.9*s,4.4,-1.),p+Vector3(9.*s,7.6,-1.),p+Vector3(11.6*s,12.3,-1.),.87,IVORY,0,F)

func _dragon()->void:
	var p:=Vector3(0.,8.15,-17.77)
	_plinth(p-U*8.15,10.3,4.,3.45)
	_wall.m.ring(p-F*.8,F,5.23,.27,BRASS)
	_wall.m.ring(p-F*.8,F,4.87,.096,_glow,3)
	_wall.m.ball(p,Vector3(2.36,2.95,1.74),IVORY,0,Vector3.ZERO,14)
	_wall.m.ball(p+Vector3(0,-1.69,2.),Vector3(1.46,1.75,1.61),IVORY)
	_wall.m.ball(p+Vector3(0,-3.15,2.),Vector3(1.31,.69,1.24),IVORY.darkened(.19))
	for s:float in [-1.,1.]:
		var side:=R*s
		for j in 9:
			var a:=p+side*(1.24+j*.16)-U*(.7+j*.29)
			var b:=p+side*(12.22-j*.71)+U*(6.35-j*1.47)
			var control:=p+side*(7.8-j*.47)+U*(.3-j*.9)
			_wall.m.blade(a,control,b,.96,IVORY.darkened(j*.033),0,F)
			_wall.m.tube([a+F*.28,control+F*.29+U*.82,b],[.074,.095,.023],GOLD,2,5)
		_wall.m.tube([p+side*1.17+U*1.3,p+side*3.36+U*4.6,p+side*2.96+U*7.54],[.87,.53,.03],IVORY,0,9)
		_wall.m.blade(p+side*.35+F*1.84,p+side*2.21+F*2.15,p+side*3.09+U*1.29,.49,BRASS,2,F)
		_wall.m.ball(p+side*1.31+F*1.56-U*.36,Vector3(.56,.44,.33),DARK)
		_wall.m.ball(p+side*1.31+F*1.88-U*.36,Vector3(.3,.18,.07),WARM,3)
		_wall.m.ball(p+side*.63+F*3.38-U*1.9,Vector3(.23,.22,.14),DARK)
		_wall.m.gem(p+side*.93+F*2.95-U*2.55,p+side*.85+F*3.24-U*3.93,.19,GOLD,2)
		_pier(p-U*8.15+side*12.,5.3,.77)
	_motion(p,.05,.16)
	_flare(_moving,p+U*3.4+F*2.3,.87,_glow)


# Bone Orchard. The strings of the first instrument are stretched across
# the ribs of a whale. Follow its vertebrae to the oyster in full bloom.
func _lyre()->void:
	var o:=Vector3(0.,2.8,-18.54)
	_plinth(o-U*2.8,13.21,3.8,1.1)
	for i in range(-9,10):
		var k:=absf(i/9.)
		var p:=o+R*i*1.24+U*k*k*5.6+F*sin(i*.36)
		_wall.m.ball(p,Vector3(.88,.81,.76),IVORY.darkened(.24*k),0,Vector3(.12,.0,i*.09),9)
		_wall.m.gem(p-F*.23,p+U*2.36-R*i*.1,.46,IVORY,0)
		if i%2==0:
			_wall.m.tube([p,p+F*2.8-U*.4,p+F*4.6-U*2.1,p+F*4.2-U*6.86],[.53,.39,.27,.04],IVORY.darkened(.17),0,8)
		if absi(i)>6:continue
		var b:=o+R*i*1.26+U*(10.7+1.6*k)
		_wall.m.tube([p+F*.42,b],[.047,.031],GOLD,2,5)
		_wall.m.ball(p+F*.44,Vector3(.19,.31,.16),_glow,3,Vector3.ZERO,7)
		_moving.m.gem(p.lerp(b,.55)+F*.29+U*sin(i*1.74),p.lerp(b,.55)+F*.29+U*(sin(i*1.74)+.86),.14,_glow)
	for s:float in [-1.,1.]:
		_wall.m.tube([o+R*s*8.+U*2.9,o+R*s*10.+U*6.4,o+R*s*8.15+U*11.74,o+R*s*9.3+U*14.42],[1.05,.82,.59,.032],IVORY,0,9)
		_wall.m.tube([o+U*10.66,o+R*s*8.35+U*11.8],[.37,.49],BRASS,2,8)
	_motion(o,.0,.58)

func _bloom()->void:
	var base:=Vector3(0.,1.4,-17.83)
	_wall.m.tube([base-U*4.,base,base+U*2.4],[2.23,1.1,2.1],_rock,0,11)
	for j in 17:
		var v:=R.rotated(F,(j+1)*PI/18.)
		var p:=base+v*1.22-F*1.13
		var rim:=base+v*(11.2+.65*cos(j*PI))+U*2.8-F*2.24
		_wall.m.blade(p,base+v*7.+U*4.-F*3.1,rim,1.74,IVORY.darkened(.22+.12*cos(j*PI)),0,F)
		_wall.m.tube([p+F*.17,base+v*6.+U*2.5-F*1.68,rim],[.17,.094,.03],GOLD,2,6)
		_wall.m.ball(rim,Vector3.ONE*.24,_glow,3,Vector3.ZERO,8)
	for i in 12:
		var v:=R.rotated(U,i*TAU/12.)
		var p:=base+U*2.+v*.76
		_wall.m.blade(p,p+v*4.9-U*1.2,p+v*5.04+U*(1.54+cos(i*PI)),1.9,SEA.lightened(.23),0,U)
	for s:float in [-1.,1.]:
		var root:=base+R*s*9.35
		for i in 4:
			var p:=root+R*s*(i*.95)+F*(3.25-i*1.35)
			_wall.m.tube([p-U*4.,p+U*(2.+.7*i),p-R*s*1.55+U*(5.17+i*1.44)],[.84,.49,.032],IVORY,0,8)
			_drop(p-R*s*1.52+U*(5.17+i*1.44),1.01+i*.33,.19,_glow)
	var pearl:=base+U*6.56
	_motion(pearl,.14,.33)
	_moving.m.ball(pearl,Vector3.ONE*2.37,IVORY.lerp(_glow,.47),3,Vector3.ZERO,23)
	_moving.m.ring(pearl,Vector3(.31,.72,.28),2.72,.092,GOLD)
	for j in 9:
		var ray:=U.rotated(F,j*TAU/9.)
		_moving.m.gem(pearl+ray*2.69,pearl+ray*3.43,.14,WARM)

# Throne of the Moon. The tide gauge measures the heirs against one
# another. Their abandoned regalia still circle a missing stone.
func _tides()->void:
	var o:=Vector3(-.9,8.36,-17.71)
	_plinth(o-U*8.36,8.35,4.,1.91)
	for i in 31:
		var t:=float(i)/30.
		var v:=R.rotated(F,-1.03-PI*1.29*t)
		var u:=R.rotated(F,-1.03-PI*1.29*(t+1./30.))
		var width:=.12+2.35*sin(t*PI)
		_wall.bar(o+v*(6.78-width*.5),o+u*(6.78-width*.5),1.84,width,IVORY.darkened(.026*(i%4)))
		_wall.bar(o+v*6.76+F*.96,o+u*6.76+F*.96,.14,.15,GOLD,2)
		if i%3==0:
			_wall.m.gem(o+v*6.52+F*.97,o+v*(6.52-width*.6)+F*1.11,.141,_glow)
	for s:float in [-1.,1.]:
		for j in 3:
			var h:=12.1-j*2.37
			var p:=Vector3((8.65+j*2.)*s,0.,-16.24-j*1.65)
			_pier(p,h,.55)
			for k in 6:
				_wall.block(p+U*(1.+k*h*.132)+F*.65,Vector3(.74 if k%2 else .41,.065,.09),GOLD,2)
			_wall.m.ring(p+U*h*.67,U,.87,.15,_glow,3)
	_motion(o,.19,.14)
	_moving.m.ring(o,F,2.24,.19,BRASS)
	_moving.m.ring(o,F,1.92,.077,WARM,3)
	_moving.m.ball(o,Vector3(1.48,1.48,.76),_glow,3,Vector3.ZERO,18)
	_moving.m.tube([o-R*3.08,o+R*8.08],[.26,.052],BRASS,2,9)
	_moving.m.gem(o+R*7.77,o+R*10.14,.42,GOLD,2)

func _diadem()->void:
	var p:=Vector3(0.,5.8,-17.25)
	_plinth(p-U*5.8,12.,5.45,2.23)
	for s:float in [-1.,1.]:
		var pier:=Vector3(s*10.4,0.,-18.2)
		_pier(pier,12.5,.9)
		_wall.m.ring(pier+U*10.2+F*1.4,F,1.54,.18,GOLD)
		_cord(pier+U*10.2+F*1.4,p+R*5.2*s,2.2,true)
		var banner:=pier+U*9.3+F*1.9
		_wall.face(banner-R*1.24,banner+R*1.24,banner+R*1.24-U*5.85+F*.65,banner-R*1.24-U*4.89+F*.65,Color("644269") if s>0 else SEA)
		_wall.m.gem(banner-U*1.1+F*.37,banner-U*4.+F*.57,.53,BRASS,2)
	for i in 15:
		var v:=F.rotated(U,TAU*i/15.)
		var next:=F.rotated(U,TAU*(i+1)/15.)
		var rad:=4.68
		var h:=2.17+1.42*cos(i*TAU/3.)
		var a:=p+v*rad
		if i not in [1,13]:
			_wall.bar(a,p+next*rad,1.31,.48,BRASS,2)
			_wall.m.tube([a-U*.64,p+next*rad-U*.64],[.18,.18],GOLD,2,6)
		_wall.m.blade(a-U*.5,a+U*h+v*1.48,a+U*(h+1.97)+v*.62,1.16,GOLD,2,v)
		_wall.m.gem(a+v*.39,a+v*.77+U*1.64,.36,_glow)
	var center:=p+U*6.1
	_motion(center,.09,.38)
	_moving.m.ball(center,Vector3(2.94,2.94,1.13),Color("151328"),2,Vector3.ZERO,27)
	_moving.m.ring(center,F,3.13,.14,_glow,3)
	_moving.m.ring(center,F,3.59,.094,GOLD)
	for i in 12:
		var v:=U.rotated(F,i*PI/6.)
		_moving.m.gem(center+v*3.56,center+v*(4.35 if i%2 else 4.99),.19,WARM)


# Broken Firmament. Most of the observatory dome is gone. One sky stone
# has been caught on the way down by four chains of cold iron.
func _dome()->void:
	var o:=Vector3(0.,6.32,-14.94)
	for j in 17:
		var theta:=PI*j/16.
		var v:=R.rotated(U,theta)
		var a:=o+v*Vector3(11.9,1.,7.53)
		var end:=1.+.32*cos(j*2.7)
		if j%2==0:
			_wall.m.tube([a-U*8.46,a],[.8,.59],_rock,0,9)
			_wall.m.ring(a-U*.41,U,.78,.13,BRASS)
		var last:=a
		if j in [5,6,11]:continue
		for k in 6:
			var u:=(k+1.)/6.*end
			var b:=o+(a-o)*cos(u)+U*10.48*sin(u)
			_wall.bar(last,b,.28,.41,IVORY)
			_wall.bar(last+F*.21,b+F*.21,.074,.073,GOLD,2)
			if k in [0,2]:
				var w:=R.rotated(U,theta+PI/16.)
				if j<16:_wall.bar(b,o+w*Vector3(11.9,1.,7.53)*cos(u)+U*10.48*sin(u),.23,.26,BRASS,2)
			last=b
		if j%3:_drop(last,2.4+sin(theta)*2.,.19,_glow)
	var eye:=o+U*10.52-F*1.1
	_motion(eye,.07,.29,R)
	_moving.m.ring(eye,U,3.54,.41,_rock,0)
	_moving.m.ring(eye-U*.34,U,3.44,.097,GOLD)
	for i in 12:
		var v:=R.rotated(U,i*TAU/12.)
		var p:=eye+v*3.35
		_moving.m.gem(p,p-U*(1.9+cos(i*4.44)),.21,_glow)
	for i in 11:
		var at:=o+Vector3((i-5)*1.12,3.34+2.42*sin(i*1.33),-3.1)
		_moving.m.gem(at+U*1.1,at-U*1.27+R*.34,.23,WARM if i%4==0 else _glow)

func _comet()->void:
	var o:=Vector3(-1.5,8.,-17.5)
	var axis:=Vector3(.68,.73,-.12).normalized()
	var wing:=Vector3(-axis.y,axis.x,0)
	for s:float in [-1.,1.]:
		for j in 2:
			var root:=Vector3((10.4+j*2.)*s,-1.,-14.4-5.3*j)
			var top:=root-R*s*1.47+U*(5.2+j*4.96)
			_wall.m.tube([root-U*3.1,top],[1.56,1.08],_rock,0,6)
			_wall.m.gem(top-U*.81,top+U*5.25+R*1.41*s,1.07,SILVER,0)
			_wall.m.ring(top,F,1.48,.21,GOLD)
			_cord(top,o,.87+j*.47,true)
	_motion(o,.057,.12)
	_moving.m.ball(o,Vector3(3.21,3.61,3.1),_rock.darkened(.24),0,Vector3(.46,.19,-.63),9)
	for i in 12:
		var v:=wing.rotated(axis,i*TAU/12.)
		var p:=o+v*(2.48+.38*cos(i*9.41))
		var tail:=p+axis*(5.34+2.21*sin(i*5.61))
		_moving.m.gem(p+axis*1.76,p-axis*2.98,.97,_rock.lightened(.19),0)
		_moving.m.blade(p,tail+v*2.04,tail+axis*1.89,.41,_glow.darkened(.12) if i%3 else WARM,3,v.cross(axis))
		_moving.m.gem(p+v*.85-axis*1.96,p+v*.4+axis*3.14,.18,_glow)
	for i in 8:
		var p:=o+Vector3(7.+i*.72,5.16+sin(i*3.34)*2.1,sin(i)*1.73)
		_moving.m.gem(p,p+axis*(2.+.42*sin(i)),.31,_glow)

# Sepulcher. Snow collects on the empty hoods and the sail has been
# replaced with a bier. The dragon prow still carries a light for the king.
func _sextons()->void:
	for i in range(-2,3):
		var k:=1.4-.23*absf(i)
		var p:=Vector3(i*5.58,0.,-17.6-2.1*cos(i*PI*.5))
		_plinth(p,4.14,3.31,1.72)
		var hood:=p+U*8.52*k
		_wall.m.tube([p+U*1.71,p+U*4.2*k,hood-U*1.3*k],[1.69*k,1.18*k,1.48*k],_rock,0,9)
		for j in range(-3,4):
			var v:=F.rotated(U,j*.46)
			_wall.m.tube([p+v*1.68*k+U*1.74,hood-U*3.71*k+v*1.17*k,hood-U*1.39*k+v*1.36*k],[.24,.15,.13],_rock.lightened(.14),0,6)
		_wall.m.ball(hood,Vector3(1.47,1.95,1.32)*k,_rock.lightened(.18))
		_wall.m.ball(hood+F*.84*k,Vector3(.97,1.34,.73)*k,DARK)
		_wall.m.blade(hood-F*1.2*k,hood+U*3.69*k,hood+F*1.91*k+U*.52*k,1.93*k,SILVER,0,U)
		_wall.m.ring(hood-F*.69,F,2.07*k,.14,BRASS)
		for s:float in [-1.,1.]:
			var arm:=hood+Vector3(1.28*s,-1.47,.36)*k
			_wall.m.tube([arm,arm+Vector3(.16*s,-2.,.44)*k,hood+Vector3(.41*s,-2.61,2.46)*k],[.61*k,.56*k,.39*k],SILVER.darkened(.22),0,8)
			_wall.m.gem(arm+F*.64,arm+F*.74-U*2.4,.15,_glow)
		_moving.lamp(hood+F*2.34*k-U*2.11*k,_glow,.55*k)
	_motion(Vector3.ZERO,.0,.13)

func _longboat()->void:
	var o:=Vector3(0.,3.91,-17.24)
	for s:float in [-1.,1.]:
		var last:=o+F*2.47
		for i in 11:
			var t:=i*.1
			var x:=o+R*i*1.09*s
			var next:=x+F*(2.47-1.42*t*t)+U*4.55*t*t*t
			_wall.m.tube([x-U*4.81,next-U*2.21,next],[.58,.65,.42],WOOD.darkened(.16),0,7)
			if i:
				_wall.bar(last,next,.4,.29,SILVER)
				_wall.bar(last-U*.52,next-U*.52,.24,.25,BRASS,2)
			if i%2==1:
				var shield:=next+F*.55-U*.44
				_wall.m.ball(shield,Vector3(1.,1.,.32),_rock,2,Vector3.ZERO,10)
				_wall.m.ring(shield+F*.19,F,.96,.072,GOLD)
				_wall.m.gem(shield+F*.46+U*.67,shield+F*.46-U*.67,.21,_glow)
				_wall.m.gem(next-U*1.42,next-U*(2.63+t),.25,SILVER,0)
			last=next
		_wall.m.tube([last-U*.55,last+U*2.31,last+U*3.97-R*s,last+U*3.04-R*s*2.67],[.63,.43,.73,.38],BRASS,2,9)
		_wall.m.gem(last+U*3.77-R*s,last+U*5.86+R*s*.24,.39,SILVER,0)
		_wall.m.ball(last+U*3.77-R*s*1.38+F*.61,Vector3.ONE*.15,_glow,3)
		var hook:=last+U*3.02-R*s*2.6
		_wall.m.tube([hook,hook-U*2.47],[.05,.05],GOLD,2,5)
		_moving.lamp(hook-U*3.04,WARM,.51)
		for j in 4:
			var x:=o+R*(4.4+j*1.8)*s-F*3.83
			_wall.m.gem(x-U*5.7,x+U*(7.42+3.46*cos(j*1.6))+R*s,1.33,SILVER,0)
	_wall.block(o+U*.18,Vector3(11.4,1.31,3.71),_rock)
	_wall.block(o+U*.89,Vector3(11.91,.37,4.),SILVER)
	_wall.m.ball(o+U*1.62,Vector3(4.21,.86,1.37),_rock.lightened(.17))
	for i in range(-3,4):
		var p:=o+U+R*i*1.3
		_wall.m.ring(p,R,1.61,.086,GOLD)
	_motion(o,.0,.094)


# Last Constellation. Follow the line of sight from the giant refractor
# to a star map of Vaelora. Its outline remains open against the real sky.
func _telescope()->void:
	var o:=Vector3(.32,8.64,-17.85)
	var axis:=Vector3(.87,.44,.2).normalized()
	_plinth(o-U*8.64,9.81,5.4,2.65)
	for s:float in [-1.,1.]:
		var pin:=o+F*2.35*s
		_wall.m.ring(pin,F,3.54,.21,BRASS)
		for j:float in [-1.,1.]:
			_wall.bar(pin,pin-U*6.+R*3.23*j,.72,.91,_rock)
		_wall.m.tube([pin,pin+F*.38*s],[1.32,.81],BRASS,2,14)
		_wall.m.gem(pin+F*.33*s,pin+F*1.17*s,.54,_glow)
		_pier(Vector3(11.9*s,0.,-19.2),7.8+s*1.8,.72)
	for i in 17:
		var v:=R.rotated(F,i*PI/16.)
		var p:=o+F*2.36
		_wall.bar(p+v*3.32,p+v*(4.41 if i%4==0 else 3.91),.11,.12,GOLD,2)
	_motion(o,.079)
	for j in 6:
		var a:=o+axis*(j*2.84-8.52)
		var b:=a+axis*2.83
		var r:=.81+.22*j
		_moving.m.tube([a,b],[r,r+.13],_rock.lightened(.11 if j%2 else .0),2,16)
		_moving.m.ring(a,axis,r+.11,.13,GOLD)
		_moving.m.ring(b-axis*.36,axis,r+.18,.044,_glow,3)
	_moving.m.tube([o+axis*8.48,o+axis*8.83],[2.43,2.52],BRASS,2,16)
	_moving.m.ball(o+axis*8.76,Vector3(1.,2.15,2.15),_glow,3,Vector3(.0,-.22,.47),18)
	_moving.m.ring(o+axis*8.85,axis,2.48,.13,GOLD)
	for i in 6:
		var p:=o+axis*(9.32+i*.62)
		_moving.m.gem(p,p+axis*.38,.065,WARM)

func _constellation()->void:
	var p:=Vector3(0.,8.1,-17.8)
	for s:float in [-1.,1.]:
		var plinth:=Vector3(12.1*s,0.,-17.71)
		_plinth(plinth,3.45,3.1,2.55)
		_wall.m.gem(plinth+U*2.55,plinth+U*13.9,1.66,_rock,0)
		_wall.m.gem(plinth+U*3.+F*.98,plinth+U*11.87+F*1.54,.31,_glow)
		_wall.m.ring(plinth+U*11.8,F,2.1,.14,GOLD)
		_cord(plinth+U*8.+F*1.38,Vector3(4.2*s,1.2,-14.4),.84,true)
	for j in 11:
		var q:=Vector3((j-5)*1.6,.02,-21.2)
		_wall.m.tube([q-U*3.2,q+U*(2.2+1.23*sin(j*4.6))],[.93,.77],_rock,0,6)
	_motion(p,.032,.24)
	var spine:=[Vector2(-10.,-3.),Vector2(-8.,-4.9),Vector2(-4.4,-5.7),Vector2(.6,-4.7),Vector2(2.6,-2.),Vector2(.1,.2),Vector2(-2.2,1.03),Vector2(-3.65,3.8),Vector2(-2.5,6.1),Vector2(-.9,6.8),Vector2(1.46,5.97),Vector2(3.2,4.52)]
	_sign(p,spine,.45)
	_sign(p,[spine[8],Vector2(-4.2,8.92),spine[9],Vector2(-.17,8.55),spine[10]],.29)
	_sign(p,[spine[11],Vector2(1.65,4.06),Vector2(-.36,5.14),spine[8]],.25)
	_sign(p,[spine[5],Vector2(3.74,2.94),Vector2(7.46,9.),Vector2(10.47,6.16),Vector2(11.54,1.1),Vector2(8.36,2.22),Vector2(8.48,-1.47),Vector2(5.5,.1),Vector2(5.17,-2.36),spine[4]],.39)
	_sign(p,[spine[6],Vector2(-6.9,6.73),Vector2(-9.68,4.57),Vector2(-11.1,.42),Vector2(-8.14,1.4),Vector2(-8.25,-1.71),Vector2(-5.4,-.23),Vector2(-5.11,-2.66),spine[5]],.34)
	for tooth in [Vector2(8.36,2.22),Vector2(5.5,.1)]:
		_sign(p,[Vector2(7.46,9.),tooth,spine[5]],.1)
	for tooth in [Vector2(-8.14,1.4),Vector2(-5.4,-.23)]:
		_sign(p,[Vector2(-6.9,6.73),tooth,spine[6]],.1)
	_flare(_moving,p+Vector3(.23,5.76,.36),.49,WARM)
	for j in 39:
		var seed:=Vector3(10.*sin(j*3.51),7.7*cos(j*2.76)+1.2,-1.2-.81*cos(j*3.84))
		_moving.m.ball(p+seed,Vector3.ONE*(.06+.05*sin(j)),_glow,3,Vector3.ZERO,6)

func _sign(p:Vector3,chart:Array,r:float)->void:
	var prev:=Vector3.ZERO
	for pos:Vector2 in chart:
		var point:=p+Vector3(pos.x,pos.y,0.)
		if not prev.is_zero_approx():
			_moving.m.tube([prev,point],[.056,.058],SILVER if r>.1 else BRASS,2,6)
		if r>.1:
			_moving.m.ball(point,Vector3.ONE*r*.64,_glow,3,Vector3.ZERO,8)
			_moving.m.gem(point-U*r*1.47,point+U*r*1.42,r*.33,WARM)
		prev=point

