extends "res://code/legend_form.gd"

# Fenwarden. The spine bends ahead of the saddle so that the entire crown
# can follow a small independent nod without pulling the tack off the chest.
const PEAT := Color("#403937")
const UMBER := Color("#76614a")
const FLAX := Color("#ceb788")
const CREAM := Color("#eadbb6")
const BARK := Color("#826d4d")
const BONE := Color("#deb978")
const SEDGE := Color("#849846")
const MOSS := Color("#405f36")
const PINE := Color("#21483c")
const BRASS := Color("#ba995e")
const DEW := Color("#88f6d5")
const INK := Color("#101a1a")
const CROWN := Vector3(0,1.976,1.168)

func sculpt(_id:int) -> void:
	part("body")
	tube([Vector3(0,1.085,-1.082),Vector3(0,1.062,-.975),Vector3(0,1.064,-.775),
		Vector3(0,1.047,-.56),Vector3(0,1.004,-.33),Vector3(0,.965,-.11),
		Vector3(0,.969,.155),Vector3(0,.99,.358),Vector3(0,1.02,.578),
		Vector3(0,1.045,.72),Vector3(0,1.119,.872)],
		[.032,Vector2(.242,.231),Vector2(.346,.326),Vector2(.326,.302),
		Vector2(.307,.299),Vector2(.341,.349),Vector2(.361,.37),
		Vector2(.38,.424),Vector2(.348,.449),Vector2(.313,.347),.144],UMBER,1,24)
	ball(Vector3(0,1.035,-.927),Vector3(.269,.253,.163),FLAX,1,Vector3.ZERO,16)
	ball(Vector3(0,.768,.13),Vector3(.257,.172,.51),UMBER.lerp(FLAX,.54),1,Vector3(-.06,0,0),16)
	for side:float in [-1.,1.]:
		ball(Vector3(.222*side,1.016,-.708),Vector3(.17,.335,.283),UMBER,1,Vector3(.187,0,0),16)
		ball(Vector3(.223*side,1.02,.515),Vector3(.181,.363,.245),UMBER,1,Vector3(-.33,0,0),16)
		for j in 17:
			var u:=float(j)/16.
			var dy:=.083*sin(j*2.39)
			var coat:=Vector3(.168*side*sqrt(maxf(.01,1.-pow((u-.5)*1.61,2.)-pow((.065+dy)/.335,2.))),.065+dy,(u-.5)*1.61*.283)
			var p:=Vector3(.222*side,1.016,-.708)+Basis(Vector3.RIGHT,.187)*coat
			ball(p,Vector3(.008,.009+.008*absf(sin(j)),.016+.009*absf(cos(j))),FLAX.lerp(UMBER,.24),1,Vector3(-.28,side*(u-.5)*-.8,0),6)
		_leg(side,true)
		_leg(side,false)
		part("body")
	part("tail",Vector3(0,1.178,-.976))
	tube([Vector3(0,1.19,-.949),Vector3(0,1.124,-1.09),Vector3(0,.992,-1.163),Vector3(0,.828,-1.151)],
		[.059,.086,.07,.009],PEAT,1,11)
	for j in 9:
		var s:=(j-4.)/4.
		blade(Vector3(s*.056,1.114,-1.098),Vector3(s*.126,.949,-1.237),Vector3(s*.061,.766+.104*absf(s),-1.144+.055*s*s),.033,CREAM if absf(s)>.55 else UMBER,1,Vector3.FORWARD)
	part("neck",Vector3(0,1.20,.595))
	_neck()
	for side:float in [-1.,1.]:
		_face(side)
		_rack(side)
	part("body")

func _neck() -> void:
	tube([Vector3(0,1.02,.48),Vector3(0,1.235,.643),Vector3(0,1.421,.786),
		Vector3(0,1.683,.934),Vector3(0,1.865,1.038),CROWN],
		[.27,Vector2(.303,.357),Vector2(.286,.345),Vector2(.237,.276),Vector2(.179,.211),.161],PEAT,1,22)
	# Long throat guard hairs, with a pale collar just below the jaw.
	for s:float in [-1.,1.]:
		for j in 13:
			var t:=j/12.
			var base:=Vector3(s*(.154+.108*t),1.828-.579*t,1.145-.293*t)
			var tip:=base+Vector3(.015*s,-.253-.11*t+.045*sin(j*5.1),-.064+.146*t)
			blade(base,base.lerp(tip,.45)+Vector3(s*.071,0,.076),tip,.065,PEAT.lerp(UMBER,.2+.21*cos(j*1.8)),1,Vector3(s,0,.43))
		for j in 7:
			var t:=j/6.
			var p:=Vector3(s*.184*t,1.728+t*.098,1.253-.149*t*t)
			blade(p,p+Vector3(.028*s,-.116,.038),p+Vector3(.025*s,-.222+.086*t,-.067),.038,FLAX.lerp(UMBER,t*.86),1,Vector3.BACK)
		var pin:=Vector3(.291*s,1.341,.812)
		tube([Vector3(.069*s,1.565,.526),Vector3(.247*s,1.465,.64),pin,Vector3(.229*s,1.186,.991),Vector3(0,1.062,1.053)],[.016,.031,.034,.027,.014],PINE,7,9)
		ring(pin+Vector3(.013*s,0,0),Vector3(s,.14,.12),.069,.009,BRASS)
		gem(pin,pin+Vector3(s*.068,.012,.008),.047,DEW)
		for j in 6:
			var p:=pin+Vector3(.022*s,.068*sin(j*PI/3.),.068*cos(j*PI/3.))
			ball(p,Vector3.ONE*.011,BRASS,2,Vector3.ZERO,6)
	# Long convex bridge, soft jowl, lip and rounded muzzle.
	var h:=CROWN
	tube([h+Vector3(0,.003,-.197),h+Vector3(0,.016,-.107),h,h+Vector3(0,-.013,.115),
		h+Vector3(0,-.076,.251),h+Vector3(0,-.156,.375),h+Vector3(0,-.207,.462),h+Vector3(0,-.251,.537)],
		[.079,Vector2(.18,.185),Vector2(.206,.218),Vector2(.183,.179),Vector2(.139,.15),
		Vector2(.107,.102),Vector2(.131,.091),.067],UMBER,1,22)
	tube([h+Vector3(0,-.123,-.097),h+Vector3(0,-.165,.07),h+Vector3(0,-.244,.236),
		h+Vector3(0,-.307,.415),h+Vector3(0,-.32,.511)],[.047,Vector2(.144,.102),Vector2(.099,.061),Vector2(.112,.059),.044],FLAX,1,14)
	ball(h+Vector3(0,-.235,.515),Vector3(.129,.085,.096),INK,8,Vector3(.51,0,0),16)
	tube([h+Vector3(0,.177,.122),h+Vector3(0,.076,.279),h+Vector3(0,-.094,.437),h+Vector3(0,-.177,.471)],
		[.018,.034,.021,.005],FLAX,1,8)
	gem(h+Vector3(0,.124,.133),h+Vector3(0,.189,.218),.044,DEW)

func _face(s:float) -> void:
	var h:=CROWN
	var temple:=h+Vector3(.178*s,.016,.136)
	var rot:=Vector3(-.131,1.103*s,.087*s)
	var basis:=Basis.from_euler(rot)
	ball(temple,Vector3(.077,.046,.026),INK,1,rot,14)
	ball(temple+basis.z*.017,Vector3(.053,.03,.021),Color("#142d2a"),3,rot,14)
	ball(temple+basis.z*.033,Vector3(.034,.024,.009),Color("#b7c870"),3,rot,14)
	ball(temple+basis.z*.039,Vector3(.026,.008,.004),INK,8,rot,12)
	ball(temple+basis*Vector3(-.011*s,.011,.043),Vector3.ONE*.0044,CREAM,4,Vector3.ZERO,7)
	for j in 3:
		var pts:=[]
		var radii:=[]
		for i in 6:
			var t:=i/5.
			var wave:=sin(t*PI)
			var y:=float([.026,-.023,.055][j])
			pts.append(temple+basis*Vector3((t-.5)*s*(.122 if j<2 else .174),wave*y+.022*t-.01,.045*wave-.011))
			radii.append(.002+(.009 if j<2 else .016)*wave)
		tube(pts,radii,[PEAT,FLAX,UMBER][j],1,7)
	var nose:=h+Vector3(s*.09,-.218,.569)
	ball(nose,Vector3(.038,.018,.011),Color("#070c0f"),7,Vector3(.17,s*.83,.29*s),10)
	tube([h+Vector3(0,-.312,.541),h+Vector3(s*.09,-.301,.495),h+Vector3(s*.115,-.26,.393),h+Vector3(s*.11,-.233,.326)],[.002,.007,.006,.001],INK,7,7)
	tube([temple+Vector3(-s*.012,-.021,.001),h+Vector3(.161*s,-.073,.203),h+Vector3(.121*s,-.12,.322)],[.008,.015,.003],PEAT,1,7)
	# A hollow blade of a mobile ear, nested concha and pale rim.
	var root:=h+Vector3(s*.124,.043,-.092)
	var end:=root+Vector3(.318*s,.181,-.168)
	blade(root,root+Vector3(.176*s,.047,-.09),end,.094,UMBER,1,Vector3.BACK)
	blade(root+Vector3(0,0,.014),root+Vector3(.182*s,.048,-.055),end+Vector3(-.032*s,-.021,.013),.061,FLAX,1,Vector3.BACK)
	blade(root+Vector3(0,0,.027),root+Vector3(.128*s,.05,-.015),end+Vector3(-.085*s,-.065,.044),.037,PEAT,1,Vector3.BACK)

func _leg(s:float,fore:bool) -> void:
	var socket:=Vector3(s*(.233 if fore else .236),1.01,.552 if fore else -.72)
	part(("leg_l" if s<0. else "leg_r")+("f" if fore else "r"),socket)
	var pts:=[socket+Vector3(0,.17,0),socket]
	var bends:=[[.787,-.018,.154],[.642,-.056,.109],[.454,.013,.067],[.375,.017,.068],[.201,-.015,.042],[.14,-.014,.06],[.073,.022,.053]]
	if not fore:
		bends=[[.79,.077,.179],[.647,.122,.133],[.425,-.128,.083],[.36,-.11,.062],[.211,-.074,.042],[.143,-.059,.063],[.069,-.01,.052]]
	var sizes:=[.059,.144]
	for bend in bends:
		pts.append(Vector3(socket.x,bend[0],socket.z+bend[1]))
		sizes.append(Vector2(bend[2]*.74,bend[2]))
	tube(pts,sizes,PEAT,1,13)
	ball(pts[2],Vector3(.126,.175,.149 if fore else .193),UMBER,1,Vector3(.18 if fore else -.38,0,0),12)
	tube([pts[4],pts[5],pts[6],pts[7]],[Vector2(.05,.071),Vector2(.049,.066),Vector2(.036,.048),Vector2(.047,.063)],UMBER.lerp(FLAX,.54),1,9)
	ring(pts[7],Vector3.UP,.055,.008,BRASS)
	for split:float in [-1.,1.]:
		var origin:=Vector3(socket.x+split*.033,0,socket.z+(.052 if fore else .025))
		# Each toe has a flat sole, chipped toe wall and recessed coronet.
		for j in 4:
			var height:=float([.0,.021,.063,.099][j])
			var width:=float([.033,.036,.034,.025][j])
			var depth:=float([.098,.097,.083,.051][j])
			for i in 11:
				var a:=TAU*i/10.
				var p:=origin+Vector3(width*cos(a)+split*(.003*sin(a)-height*.086),height,depth*sin(a)-height*.27)
				var normal:=Vector3(cos(a),.12*j,.46*sin(a)).normalized()
				var v:=point(p,normal,Vector2(i/10.,j/3.),INK.lerp(UMBER,.17*j),8)
				if i and j:_cell(v,11)
		var base:=int(_active.p.size())-44
		for i in range(1,9):
			tri(base,base+i,base+i+1)
			tri(base+33,base+34+i,base+33+i)
		gem(pts[7]+Vector3(split*.024,.003,-.04),pts[7]+Vector3(split*.026,-.036,-.074),.016,PEAT,8)

func _rack(s:float) -> void:
	# Two swept beams with forward brow tines, flared palms and open crowns.
	# Every fork grows from a spine sample, even at the uneven outer tips.
	var base:=CROWN+Vector3(.116*s,.124,-.026)
	var beam:=[base,Vector3(.19*s,2.273,1.083),Vector3(.299*s,2.402,.946),
		Vector3(.466*s,2.515,.824),Vector3(.711*s,2.604,.737),
		Vector3(.914*s,2.746,.74),Vector3(1.09*s,2.922,.831),Vector3(1.185*s,3.151+.027*s,1.024)]
	tube(beam,[.088,.071,.061,.063,.069,.055,.031,.002],BARK,8,11)
	ring(beam[1],Vector3(.48*s,.79,-.56),.072,.013,BRASS)
	for i in 3:
		var step:=i*.35
		var p:Vector3=beam[1].lerp(beam[2],step)
		ring(p,Vector3(.46*s,.57,-.62),.068-.012*step,.0046,BONE if i%2 else BARK,8)
	var tips:=[[1,.306,2.542,1.511],[2,.461,2.792,1.341],[3,.561,2.87,.709],[4,.697,3.084,.995],[4,.887,2.998,.533],[5,.976,3.199,1.215],[5,1.174,3.071,.665],[6,1.269,3.039,1.198]]
	for j in tips.size():
		var spec:Array=tips[j]
		var a:Vector3=beam[spec[0]]
		var tip:=Vector3(s*spec[1],spec[2]+s*.035*sin(2.4*j),spec[3])
		var b:=a.lerp(tip,.37)+Vector3(.024*s,-.048,-.064)
		var c:=a.lerp(tip,.71)+Vector3(.039*s,-.023,-.082)
		var size:=.042 if j<6 else .029
		# Worn tips fade to ivory on the same surface as the beam.
		var first:=int(_active.p.size())
		tube([a,b,c,tip],[size,size*.831,size*.473,.0015],BARK,8,8)
		for v in range(first,_active.p.size()):
			var uv:Vector2=_active.uv[v]
			_active.c[v]=BARK.lerp(BONE,uv.y).lerp(CREAM,smoothstep(.57,1.,uv.y))
		if j in [1,3,5]:
			tube([b,c+Vector3(.059*s,-.035,.037),tip+Vector3(.106*s,-.078,.044)],[.026,.018,.001],BONE,8,7)
	# Moss curtains, beaded droplets, reed plumes and spreading fern fans.
	for i in 17:
		var u:=i*.19
		var pick:=3+int(u)
		var p:Vector3=beam[pick].lerp(beam[pick+1],fmod(u,1.))
		p.z+=.035*sin(i*3.32)
		var drop:=.124+.284*(.5+.5*cos(i*2.236+.57*s))+.056*sin(i)
		var q:=p+Vector3(.033*s,-drop,.047*cos(i*1.78))
		var tint:=MOSS.lerp(SEDGE,.47+.41*cos(i*.95))
		tube([p,p.lerp(q,.31)+Vector3(.019*s,.029,.03),p.lerp(q,.72)+Vector3(-.011*s,.021,-.025),q],[.023,.014,.009,.001],tint,1,5)
		if i%4==0:
			ball(q,Vector3(.014,.019,.014),DEW,4,Vector3.ZERO,7)
	for j in 4:
		var root:Vector3=beam[3+j]
		ball(root,Vector3(.102,.068,.084),MOSS,1,Vector3(0,0,s*.65),10)
		_fern(root,Vector3(s*(.118+.083*sin(j*1.88)),.154+.078*cos(j*2.03),-.174+.128*sin(j*2.91)),s,j)
		for i in 3:
			var v:=Vector3(s*(.15*cos(2.12*i+j)),.162+.093*sin(j*3.03+i*1.61),.106*cos(i*1.72))
			blade(root,root+Vector3(0,v.y,.016),root+v,.019,SEDGE if i==0 else PINE,5,Vector3.BACK)
		if j==1 or j==3:
			var end:=root+Vector3(.129*s,.231,-.123)
			tube([root,root.lerp(end,.6)+Vector3(-.026*s,0,0),end],[.009,.006,.003],SEDGE,5,5)
			ball(end,Vector3(.014,.059,.014),BONE,1,Vector3(-.48,0,-.52*s),8)

func _fern(base:Vector3,offset:Vector3,s:float,variant:int) -> void:
	var side:=Vector3(-offset.z,0,offset.x).normalized()*s
	var last:=base
	for i in 8:
		var t:=(i+1.)/8.
		var p:=base+offset*t+Vector3.UP*(.092*sin(PI*t))
		tube([last,p],[.005-.003*t,.004-.003*t],MOSS,5,4)
		for way:float in [-1.,1.]:
			var sweep:=side*way*(.025+.075*sin(t*PI))*(1.-t*.6)
			var tip:=p+sweep+offset*.151+Vector3.UP*.021*sin(i*2.1+variant)
			var mid:=p.lerp(tip,.45)+Vector3.UP*.014
			var w:=offset.normalized()*(.008+.01*sin(t*PI))
			var col:=MOSS.lerp(SEDGE,.35+.56*t)
			var n:=Vector3(.23*s,.91,-.21).normalized()
			var v:=point(p,n,Vector2(.5,0),PINE,5)
			point(mid-w,n,Vector2(0,.45),col,5)
			point(mid+Vector3.UP*.007,n,Vector2(.5,.45),col.lightened(.11),5)
			point(mid+w,n,Vector2(1,.45),col,5)
			point(tip,n,Vector2(.5,1),col,5)
			tri(v,v+1,v+2)
			tri(v,v+2,v+3)
			tri(v+1,v+4,v+2)
			tri(v+2,v+4,v+3)
		last=p
