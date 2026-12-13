extends "res://code/legend_form.gd"

# Solstice Ray. X is the span, +Z the swimmer's heading. The saddle tree
# seats against the high central ridge, clear of the moving shoulders.
const INK := Color("0d1924")
const INDIGO := Color("1f3249")
const HIDE := Color("463b48")
const SHALE := Color("577a78")
const PEARL := Color("c2d1bd")
const LEAD := Color("273e40")
const VERDIGRIS := Color("b76f39")
const COPPER := Color("aa7741")
const GILT := Color("d8b073")

# Glass pigments are sRGB with an independent transmission mask in alpha.
const NIGHT := Color("371c36df")
const COBALT := Color("862c30c9")
const AZURE := Color("d95226b9")
const PINE := Color("471a33d4")
const JADE := Color("da4a1dbd")
const SEA := Color("ff9c36b8")
const DAWN := Color("d78734de")
const HONEY := Color("ffd075cd")
const IVORY := Color("ffedb099")

# Each section gives z, waterline, half breadth and half depth. The ridge
# falls away sharply at the rider's calves then widens into the gill basket.
const SECTIONS := [
	Vector4(-1.54,.851,.058,.048), Vector4(-1.32,.859,.193,.112),
	Vector4(-1.03,.86,.382,.181), Vector4(-.72,.88,.531,.256),
	Vector4(-.42,.90,.627,.345), Vector4(-.11,.911,.688,.393),
	Vector4(.20,.909,.737,.379), Vector4(.52,.9,.796,.335),
	Vector4(.79,.896,.817,.297), Vector4(1.02,.891,.766,.256),
	Vector4(1.23,.89,.706,.221), Vector4(1.405,.889,.633,.175),
	Vector4(1.52,.888,.537,.111), Vector4(1.57,.899,.411,.052),
	Vector4(1.589,.915,.28,.018)
]

var _s:float
var _fin:String
var _glass:String

func sculpt(id:int) -> void:
	assert(id == 35)
	_mantle()
	_mouth()
	for s:float in [-1.,1.]:
		_s=s
		part("body")
		_orbit()
		_horn()
		_gills()
		_markings()
		_wing()
		_streamers()
	_whip()
	part("body")

func _section_at(t:float) -> Vector4:
	var last:=SECTIONS.size()-1
	var i:=clampi(floori(t),0,last-1)
	var a:Vector4=SECTIONS[i]
	return a.cubic_interpolate(SECTIONS[i+1],SECTIONS[maxi(i-1,0)],SECTIONS[mini(i+2,last)],clampf(t-i,0.,1.))

func _skin(row:Vector4,angle:float) -> Vector3:
	var x:=cos(angle)
	var h:=sin(angle)
	var crest:=smoothstep(-1.3,-.25,row.x)*(1.-smoothstep(.17,1.3,row.x))
	var height:=h*(1.-(.17+.49*crest)*x*x) if h>0. else h
	return Vector3(x*row.z,row.y+height*row.w,row.x)

func _mantle() -> void:
	const N:=48
	var steps:=(SECTIONS.size()-1)*3
	for i in steps+1:
		var t:=i/3.
		var row:=_section_at(t)
		var prev:=_section_at(t-.035)
		var next:=_section_at(t+.035)
		for j in N+1:
			var a:=TAU*j/N
			var p:=_skin(row,a)
			var along:=_skin(next,a)-_skin(prev,a)
			var across:=_skin(row,a+.01)-_skin(row,a-.01)
			var n:=across.cross(along).normalized()
			var x:=absf(p.x)
			var fleck:=.41*sin(x*23.+p.z*8.8)+.33*sin(p.z*31.-x*11.)+.26*cos(a*19.+p.z*15.)
			var throat:=1.-smoothstep(-.71,-.25,sin(a)+.11*fleck)
			var fin:=smoothstep(.6,.95,absf(cos(a)))
			var patch:=x-.45+.084*sin(4.2*p.z)+.058*fleck
			var mantle:=INDIGO.lerp(HIDE,.45+.26*fleck-.37*fin)
			var collar:=smoothstep(.48,.8,p.z)*(1.-smoothstep(1.,1.27,p.z))
			mantle=mantle.lerp(PEARL,collar*.72*(1.-smoothstep(.035,.167,absf(patch))))
			mantle=mantle.lerp(SHALE,.56*smoothstep(.43,.88,fleck))
			var shade:=mantle.lerp(PEARL,throat*(.78+.091*fleck))
			var k:=point(p,n,Vector2(j/float(N),i/float(steps)),shade,8)
			if i and j:_cell(k,N+1)
	# Both ends of the loft close inside the lip and the tail stock.
	for base in [0,steps*(N+1)]:
		for j in range(1,N-1):
			if base:tri(base,base+j+1,base+j)
			else:tri(base,base+j,base+j+1)

func _mouth() -> void:
	# A broad terminal gape under an overhanging lip. The lower jaw comes
	# forward at its corners and folds into the roots of the cephalic fins.
	var upper:=[]
	var lower:=[]
	var gauge:=[]
	for i in 13:
		var u:=(i-6.)/6.
		var corner:=u*u
		var rise:=Vector3(.58*u,.911-.04*corner,1.588-.153*corner*corner)
		var chin:=Vector3(.58*u,.793+.059*corner,1.569-.137*corner*corner)
		upper.append(rise)
		lower.append(chin)
		gauge.append(.023+.009*corner)
		for j in 5:
			var v:=j*.25
			var p:=chin.lerp(rise,v)-Vector3.BACK*(.014*sin(v*PI))
			var k:=point(p,Vector3.BACK,Vector2(i/12.,v),Color("090d15"),8)
			if i and j:_cell(k,5)
	ball(Vector3(0,.788,1.426),Vector3(.539,.062,.157),PEARL,8,Vector3.ZERO,20)
	tube(upper,gauge,INDIGO,8,7)
	tube(lower,gauge,PEARL.lerp(SHALE,.43),8,7)

func _orbit() -> void:
	var s:=_s
	var p:=Vector3(.724*s,.986,1.157)
	var n:=Vector3(.92*s,.194,.36).normalized()
	var along:=Vector3(-.36*s,0.,.92).normalized()
	var up:=n.cross(along)*-s
	# Low overhanging brow, sunken iris with a dark horizontal pupil.
	ball(p-n*.052,Vector3(.121,.112,.191),INDIGO,8,Vector3(-.066,.26*s,0.),18)
	ball(p+n*.034,Vector3(.049,.057,.086),INK,3,Vector3(0.,-.35*s,0.),16)
	ball(p+n*.072,Vector3(.017,.036,.047),GILT,3,Vector3(0.,-.35*s,0.),14)
	ball(p+n*.084,Vector3(.009,.013,.043),INK,8,Vector3(0.,-.35*s,0.),12)
	ball(p+n*.091+up*.014+along*.014,Vector3.ONE*.0057,PEARL,4,Vector3.ZERO,7)
	for lip:float in [-1.,1.]:
		var path:=[]
		var r:=[]
		for i in 7:
			var f:=(i-3.)/3.
			var arch:=1.-f*f
			path.append(p+n*(.016+.05*arch)+along*(.129*f)+up*(.043*lip*arch+.016*f))
			r.append(.004+(.025 if lip>0. else .015)*arch)
		tube(path,r,HIDE if lip>0. else INDIGO,8,8)
	# A spiracle just behind the eye, framed by the raised cranial ridge.
	var vent:=[Vector3(.722*s,1.005,1.09),Vector3(.761*s,1.002,.996),Vector3(.775*s,.98,.887),Vector3(.769*s,.973,.792)]
	tube(vent,[.009,.033,.026,.002],INK,8,9)
	for i in 2:
		var start:=Vector3((.46+.085*i)*s,1.019-.027*i,1.42)
		var arc:=Vector3((.64+.067*i)*s,1.09-.023*i,1.186)
		var end:=Vector3((.696+.053*i)*s,1.023-.018*i,.708-.21*i)
		tube([start,arc,arc.lerp(end,.48)+Vector3(.029*s,.009,.0),end],[.009,.03,.021,.002],SHALE if i==0 else HIDE,8,9)

func _horn() -> void:
	# A rolled feeding fin. The outer lip turns underneath itself on the
	# way forward, leaving an open channel with a pale inner edge.
	const N:=14
	const ROWS:=22
	var edge:=[]
	var width:=[]
	for i in ROWS+1:
		var t:=i/float(ROWS)
		var bow:=sin(t*PI)
		var c:=Vector3(_s*(.533+.169*bow+.163*t),.868-.146*bow+.155*t*t,1.29+1.052*t-.097*t*t)
		var axis:=Vector3(_s*(.169*PI*cos(t*PI)+.163),-.146*PI*cos(PI*t)+.31*t,1.052-.194*t).normalized()
		var right:=Vector3.RIGHT.slide(axis).normalized()*_s
		var up:=axis.cross(right)*_s
		var r:=.196*pow(1.-t,.63)+.005
		for j in N+1:
			var f:=j/float(N)
			var a:=(-1.41+f*(2.92+1.97*sin(PI*t*.84)))+.53*t
			var n:=right*cos(a)+up*sin(a)
			var p:=c+r*(right*cos(a)+up*sin(a)*.78)+axis*(.073*f*bow)
			var col:=INDIGO.lerp(SHALE,.22+.48*t+.12*cos(5.*a+.4*t))
			col=col.lerp(PEARL,smoothstep(.76,.99,f))
			var k:=point(p,n,Vector2(f,t),col,8)
			if j and i:_cell(k,N+1)
			if j==N and i%2==0:
				edge.append(p)
				width.append(.012*(1.-t)+.002)
	tube(edge,width,GILT,2,6)
	tube([Vector3(.491*_s,.86,1.231),Vector3(.594*_s,.847,1.425),Vector3(.691*_s,.798,1.551),Vector3(.793*_s,.759,1.683)],[.149,.122,.069,.004],HIDE,8,13)

func _gills() -> void:
	# Five paired curved slits follow the ventral surface of the disc.
	for j in 5:
		var slit:=[]
		var fold:=[]
		var r:=[]
		for i in 5:
			var t:=i/4.
			var arch:=sin(PI*t)
			var a:=-PI*.5+_s*(.24+.84*t-.027*j)
			var row:=9.52-.565*j-.51*t-.139*arch
			var p:=_skin(_section_at(row),a)
			var n:=Vector3(.42*cos(a),sin(a),.04).normalized()
			slit.append(p+n*.004)
			fold.append(p+n*.01+Vector3.BACK*.034)
			r.append(.002+.023*arch)
		tube(slit,r,INK,8,6)
		tube(fold,r,PEARL.lerp(SHALE,.26),8,6)

func _markings() -> void:
	# Paired flecks of nacre narrow into two patinated lines behind the seat.
	for j in 2:
		var line:=[]
		var r:=[]
		for i in 13:
			var t:=i/12.
			var angle:=PI*.5-_s*(.296+.244*j+.467*sin(t*PI))
			var row:=_section_at(1.22+t*11.3)
			var p:=_skin(row,angle)
			line.append(p)
			r.append(.002+sin(t*PI)*(.014-.007*j))
			if i%2!=j and i>0 and i<12:
				var q:=_skin(row,angle-.105*_s)
				ball(q,Vector3(.021,.014,.033+.013*cos(i*2.7)),PEARL,6,Vector3(.05,-.13*_s,0),7)
		tube(line,r,COPPER if j==0 else VERDIGRIS,2 if j==0 else 6,6)
	var root:=Vector3(.241*_s,.839,-.878)
	blade(root,root+Vector3(.403*_s,-.041,-.426),Vector3(.317*_s,.751,-1.784),.19,HIDE,8)
	blade(root,root+Vector3(.371*_s,-.08,-.41),Vector3(.388*_s,.747,-1.696),.069,SHALE,6)

# The leading and trailing edges have different sweeps. The chart remains
# continuous across rose, lancets and border, including on the underside.
func _fin_point(uv:Vector2) -> Vector3:
	var u:=uv.x
	var v:=uv.y
	var x:=.423+3.073*u-.316*v*v*(1.-u)*(1.-u)
	var leading:=.792+.164*u-.959*u*u-.855*u*u*u
	var trailing:=-1.273+1.141*u-.754*u*u+.092*sin(PI*u)
	var y:=.889+.121*sin(PI*u)+.464*u*u*u-.068*v*(1.-u)
	y+=sin(PI*v)*(.123-.11*u)-.083*sin(TAU*u)*v
	return Vector3(_s*x,y,lerpf(leading,trailing,v))

func _pane_point(uv:Vector2,tint:Color) -> int:
	var along:=_fin_point(uv+Vector2(.001,0))-_fin_point(uv-Vector2(.001,0))
	var across:=_fin_point(uv+Vector2(0,.001))-_fin_point(uv-Vector2(0,.001))
	var n:=along.cross(across).normalized()*_s
	return point(_fin_point(uv),n,uv,tint,6)

func _pane_tri(a:int,b:int,c:int) -> void:
	if _s>0.:tri(a,c,b)
	else:tri(a,b,c)

func _tile(a:Vector2,b:Vector2,c:Vector2,d:Vector2,pigment:Color) -> void:
	# Each piece is cast separately. The sharp boundaries survive at long
	# range even when the narrow bronze came is smaller than a screen pixel.
	var wash:=.048+.036*cos(a.x*47.+b.y*32.+_s)
	var k:=_pane_point(a,pigment.darkened(.165))
	_pane_point(b,pigment)
	_pane_point(c,pigment.lightened(wash))
	_pane_tri(k,k+1,k+2)
	if d!=a:
		_pane_point(d,pigment.darkened(.047))
		_pane_tri(k,k+2,k+3)

func _came(path:Array,wire:float,hue:Color,kind:int=2,loop:bool=false) -> void:
	# Diamond-section leadwork sits astride the sheet. Use exactly the
	# same polyline for glass and frame so tiny panes have no exposed cracks.
	part(_fin)
	var samples:=PackedVector3Array()
	for uv:Vector2 in path:samples.append(_fin_point(uv))
	var last:=samples.size()-1
	for i in samples.size():
		var before:=samples[last-1 if loop and i==0 else maxi(0,i-1)]
		var after:=samples[1 if loop and i==last else mini(last,i+1)]
		var axis:=(after-before).normalized()
		var up:=Vector3.UP.slide(axis).normalized()
		var edge:=axis.cross(up)
		var uv:Vector2=path[i]
		var salt:=.5+.5*cos(31.*uv.x+18.*uv.y)
		var width:=wire*(1.-.79*smoothstep(.72,1.,uv.x))
		for j in 5:
			var a:=TAU*j/4.
			var n:=edge*sin(a)+up*cos(a)
			var p:=samples[i]+width*(edge*sin(a)+up*cos(a)*.79)
			var tint:=hue.lerp(VERDIGRIS,.21*salt if kind==2 else .055)
			var k:=point(p,n,uv,tint.darkened(.17*absf(sin(a))),kind)
			if i and j:_cell(k,5)
	part(_glass)

const ROSE := Vector2(.349,.5)
const HALF := Vector2(.211,.399)
const SIDE := 24
const RAYS := 4*SIDE

func _rose_uv(i:int,band:int) -> Vector2:
	if band==0:return ROSE
	var angle:=TAU*(i%RAYS)/RAYS-PI*.25
	var dir:=Vector2(cos(angle),sin(angle))
	var finial:=1.-absf((i%8)*.25-1.)
	var petal:=sin(finial*1.3)
	var radius:float=[0.,.122,.182,.238+.093*petal,.369+.205*petal,
		.493+.246*petal,.551+.247*petal,.845,.903][mini(band,8)]
	if band<9:return ROSE+HALF*dir*radius
	# The final course changes from circular to square. Evenly spaced
	# vertices along each side meet the next window without T-junctions.
	var q:=int(i/SIDE)%4
	var t:=2.*(i%SIDE)/SIDE-1.
	var edge:Vector2=[Vector2(1,t),Vector2(-t,1),Vector2(-1,-t),Vector2(t,-1)][q]
	return ROSE+HALF*edge

func _rose() -> void:
	var rings:=[]
	for j in 10:
		var ring_uv:=[]
		for i in RAYS+1:ring_uv.append(_rose_uv(i,j))
		rings.append(ring_uv)
	for j in range(1,10):
		var inner:Array=rings[j-1]
		var outer:Array=rings[j]
		for i in RAYS:
			var tine:=i/8
			var lip:=i%8 in [0,7]
			var col:Color
			match j:
				1:col=IVORY if tine%2 else HONEY
				2:col=DAWN if tine%3 else HONEY
				3:col=NIGHT
				4:col=JADE if tine%2 else COBALT
				5:col=(JADE if lip else SEA) if tine%2 else (COBALT if lip else AZURE)
				6:col=HONEY if tine%3==0 else IVORY
				7:col=PINE if tine%2 else NIGHT
				8:col=DAWN if lip else (AZURE if tine%2 else JADE)
				_:col=COBALT if i%24 in [0,1,2,21,22,23] else PINE
			_tile(inner[i],outer[i],outer[i+1],inner[i+1],col)
		if j in [2,3,5,6,7,8]:
			var gold:=j in [2,6,8]
			_came(outer,.015 if gold else .009,GILT if gold else LEAD,2 if gold else 8,true)
	for i in range(0,RAYS,4):
		var arch:=[]
		var split:=i%8!=0
		for j in range(3 if split else 2,6 if split else 9):
			arch.append(rings[j][i])
		_came(arch,.006 if split else .013,LEAD if split else COPPER,8 if split else 2)

func _arch_uv(i:int,j:int) -> Vector2:
	var tip:=1.-absf((i%8)*.25-1.)
	var vault:=.69*tip+.31*sin(tip*PI*.5)
	var height:=1. if i>=8 and i<=16 else .75
	var t:=j/16.
	var arch:=.285*vault*height*sin(PI*t)
	var u:=lerpf(ROSE.x+HALF.x,1.,t+arch)
	return Vector2(u,ROSE.y-HALF.y+2.*HALF.y*i/SIDE)

func _lancets() -> void:
	var last:=[]
	for j in 17:
		var row:=[]
		for i in SIDE+1:row.append(_arch_uv(i,j))
		if j:
			for i in SIDE:
				var mid:=i/8==1
				var trim:=i%8 in [0,7]
				var col:Color
				match j:
					1:col=NIGHT
					2:col=HONEY if mid else DAWN
					3,4,5:col=COBALT if mid else PINE
					6,7,8:col=AZURE if mid else JADE
					9:col=IVORY if mid else HONEY
					10,11,12:col=JADE if mid else COBALT
					_:col=PINE if mid else NIGHT
				if trim:col=col.darkened(.35)
				_tile(last[i],row[i],row[i+1],last[i+1],col)
		if j in [0,2,5,8,9,12]:
			var gold:=j in [0,2,9]
			_came(row,.015 if gold else .009,COPPER if gold else LEAD,2 if gold else 8)
		last=row
	for i:int in [4,8,12,16,20]:
		var path:=[]
		for j in 17:path.append(_arch_uv(i,j))
		var rib:=i%8==0
		_came(path,.018 if rib else .009,GILT if rib else LEAD,2 if rib else 8)

func _margins() -> void:
	# Root panes run under a curved cuff of cartilage. The double border
	# closes all three windows and narrows with the tip of the wing.
	var left:=ROSE.x-HALF.x
	var right:=ROSE.x+HALF.x
	var front:=ROSE.y-HALF.y
	var back:=ROSE.y+HALF.y
	for i in SIDE:
		var a:=Vector2(.0,lerpf(front,back,i/float(SIDE)))
		var b:=Vector2(.0,lerpf(front,back,(i+1.)/SIDE))
		_tile(a,a+Vector2(left,0.),b+Vector2(left,0.),b,PINE if i%8<4 else NIGHT)
	var cuff:=[]
	for i in SIDE+1:cuff.append(Vector2(left,lerpf(front,back,i/float(SIDE))))
	_came(cuff,.022,COPPER)
	var spans:=[.0]
	for i in SIDE+1:spans.append(lerpf(left,right,i/float(SIDE)))
	for i in range(1,17):spans.append(_arch_uv(0,i).x)
	for trailing in [false,true]:
		var rows:=[back,.927,.968,1.] if trailing else [.0,.04,.074,front]
		var last:=[]
		for j in 4:
			var row:=[]
			for i in spans.size():
				row.append(Vector2(spans[i],rows[j]))
				if i and j:
					var col:=NIGHT if j!=2 else (HONEY if i%4==0 else JADE if trailing else COBALT)
					_tile(last[i-1],last[i],row[i],row[i-1],col)
			if (trailing and j==0) or (not trailing and j==3):
				_came(row,.019,GILT)
			elif j==2:_came(row,.009,LEAD,8)
			last=row

func _cartilage() -> void:
	# Solid, countershaded leading spar and a slim scalloped trailing edge.
	for rear in [false,true]:
		for i in 37:
			var u:=i/36.
			var v:=1. if rear else .0
			var uv:=Vector2(u,v)
			var p:=_fin_point(uv)
			var tangent:=(_fin_point(uv+Vector2(.001,0))-_fin_point(uv-Vector2(.001,0))).normalized()
			var out:=Vector3.UP.cross(tangent).normalized()*_s
			var up:=tangent.cross(out)*_s
			var r:=.014+(.036 if rear else .135)*pow(1.-u,2.4)
			if rear:r*=.86+.14*cos(u*PI*12.)
			for j in 9:
				var a:=j*TAU/8.
				var n:=out*cos(a)+up*sin(a)
				var q:=p+r*(out*cos(a)*1.21+up*sin(a)*.73)
				var col:=INDIGO.lerp(SHALE,.19+.26*absf(sin(a)))
				if sin(a)<-.3:col=col.lerp(PEARL,.62)
				var k:=point(q,n,Vector2(u,j/8.),col,8)
				if i and j:_cell(k,9)
	var rows:=[]
	for i in 21:
		var v:=i/20.
		var row:=[]
		for j in 7:
			var u:=j*.027
			var uv:=Vector2(u,v)
			var thick:=.008+.102*sin(v*PI)*pow(1.-j/6.,1.16)
			row.append([_fin_point(uv),thick])
		rows.append(row)
	for sign_y:float in [-1.,1.]:
		for i in 21:
			for j in 7:
				var pair:Array=rows[i][j]
				var p:Vector3=pair[0]+Vector3.UP*sign_y*pair[1]
				var n:=Vector3(.32*_s,sign_y,.11*cos(i*PI/20.))
				var col:=HIDE.lerp(PEARL,.52) if sign_y<0. else INDIGO.lerp(HIDE,.45+.25*cos(i*.92))
				var k:=point(p,n,Vector2(j/6.,i/20.),col,8)
				if i and j:_cell(k,7)

func _wing() -> void:
	var pivot:=Vector3(.59*_s,.89,.1)
	_fin="wing_l" if _s<0. else "wing_r"
	_glass="sail_l" if _s<0. else "sail_r"
	part(_fin,pivot)
	_cartilage()
	part(_glass,pivot)
	_rose()
	_lancets()
	_margins()
	part(_fin)
	# Four raised settings at the shoulders of the rose.
	for i in range(12,RAYS,SIDE):
		var p:=_fin_point(_rose_uv(i,8))
		ball(p,Vector3(.038,.027,.039),GILT,2,Vector3.ZERO,9)
		ball(p+Vector3.UP*.016,Vector3(.023,.026,.023),SEA,3,Vector3.ZERO,8)

func _whip() -> void:
	var root:=Vector3(0,.859,-1.279)
	part("tail",root)
	var spine:=[]
	var radii:=[]
	var seam:=[]
	var gauge:=[]
	for i in 23:
		var t:=i/22.
		var p:=root+Vector3(.323*t*sin(t*TAU-.59),-.221*sin(PI*t)+.104*t*t,.219-3.116*t)
		var r:=.003+.115*pow(1.-t,4.4)+.034*(1.-t)
		spine.append(p)
		radii.append(r)
		seam.append(p+Vector3.UP*r)
		gauge.append(.001+.011*(1.-t))
	tube(spine,radii,INDIGO,8,9)
	tube(seam,gauge,VERDIGRIS,6,5)
	var base:=Vector3(0,.931,-1.18)
	blade(base,Vector3(0,1.485,-1.473),Vector3(.013,1.302,-1.963),.189,HIDE,8,Vector3.RIGHT)
	blade(base,Vector3(.006,1.257,-1.48),Vector3(.029,.877,-1.876),.151,INDIGO,8,Vector3.RIGHT)
	tube([base,Vector3(0,1.24,-1.405),Vector3(0,1.329,-1.595),Vector3(.013,1.302,-1.961)],[.014,.016,.009,.002],COPPER,2,7)
	for i in [4,5,10,16]:
		var axis:Vector3=spine[i+1]-spine[i-1]
		ring(spine[i],axis,radii[i],.006 if i<8 else .003,GILT,2)
	for s:float in [-1.,1.]:
		var p:Vector3=spine[16]
		var bend:Vector3=spine[19]+Vector3(.104*s,.003,-.006)
		blade(p,bend,spine[22],.045,VERDIGRIS,6)

# The sun's two long coronal flares are anchored to the trailing edge.
func _streamers() -> void:
	part(_fin)
	for i in 2:
		var root:=_fin_point(Vector2(.42+.21*i,.98))
		var length:=1.85-.56*i
		var curve:=root+Vector3(_s*(.26+.2*i),-.17,-.55*length)
		var end:=root+Vector3(-_s*.57,.21+.16*i,-length)
		blade(root,curve,end,.111-.029*i,INDIGO,8,Vector3.UP)
		var p:=[]
		var radii:=[]
		for j in 17:
			var u:=float(j)/16.
			p.append(root.lerp(curve,u).lerp(curve.lerp(end,u),u)+Vector3.UP*.009)
			radii.append(.004+.024*(1.-u))
		tube(p,radii,COPPER,2,7)
		var jewel:=end+Vector3(-_s*.059,.054,-.082)
		gem(end,jewel,.035,HONEY,4)
		gem(jewel,jewel+Vector3(-.07*_s,.056,-.069),.032,DAWN,6)
