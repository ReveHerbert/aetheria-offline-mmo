extends "res://code/legend_form.gd"

# Heavy curved horns, a high open crown, lacquered elytra and a pleated bell.
# All four profiles leave the same contact patch around the rider's seat.
const _BONE:=Color("#94a6aa")
const _BRASS:=Color("#637675")
const _EDGE:=Color("#9aaea8")
const _SLATE:=Color("#243647")
const _INK:=Color("#0c1726")
const _SHALE:=Color("#3a5369")
const _RIME:=Color("#879ba8")
const _SABLE:=Color("#2d4051")
const _ASH:=Color("#57696e")
const _AQUA:=Color("#63928c")
const _DUSK:=Color("#1c3554")
const _SEA:=Color("#234a54")
const _GLASS:=Color("#44677a")
const _FOAM:=Color("#75aba2")

func sculpt(id:int) -> void:
	match id:
		26:_grazer(false)
		27:_grazer(true)
		28:_scarab()
		29:_sovereign()
	part("body")

func _grazer(stag:bool) -> void:
	var coat:=_SABLE if stag else _BONE
	var throat:=_ASH if stag else _SLATE
	var h:=Vector3(0,1.922,1.154) if stag else Vector3(0,1.419,1.219)
	var w:=.885 if stag else 1.129
	# Different crests of the back and profiles of the breast. On the ram,
	# the poll sits low under the horn spirals. The stag carries its head high.
	tube([Vector3(0,1.048,-1.15),Vector3(0,1.041,-.997),Vector3(0,1.038,-.787),
		Vector3(0,1.003,-.525),Vector3(0,.977,-.144),Vector3(0,.949,.18),
		Vector3(0,.966,.481),Vector3(0,1.026,.689),Vector3(0,1.172,.823),
		Vector3(0,h.y*.681+.131,.945),h+Vector3(0,-.158,-.114),h],
		[.014,Vector2(.23,.257)*w,Vector2(.355,.367)*w,Vector2(.331,.334)*w,
		Vector2(.325,.364),Vector2(.347,.39),Vector2(.384,.437)*w,Vector2(.348,.413)*w,
		Vector2(.315,.331)*w,Vector2(.251,.28)*w,Vector2(.189,.237)*w,.163*w],coat,1,24)
	# Continuous nasal bridge, steep premaxilla and an underslung jaw.
	var muzzle:=h+Vector3(0,-.249,.565) if stag else h+Vector3(0,-.297,.483)
	var face:=coat if stag else _SLATE
	var fur:=face.lerp(_RIME,.34)
	tube([h+Vector3(0,.01,-.213),h+Vector3(0,.008,-.11),h,h+Vector3(0,-.019,.126),
		h.lerp(muzzle,.55)+Vector3(0,.022,0),muzzle+Vector3(0,.041,-.116),
		muzzle+Vector3(0,.014,-.051),muzzle,muzzle+Vector3(0,-.023,.046)],
		[.034,Vector2(.178,.183)*w,Vector2(.218,.209)*w,Vector2(.204,.191)*w,Vector2(.142,.147)*w,
		Vector2(.111,.105)*w,Vector2(.126,.086)*w,Vector2(.106,.066)*w,.039],face,1,24)
	tube([h+Vector3(0,-.119,-.048),h+Vector3(0,-.163,.071),h.lerp(muzzle,.57)-Vector3.UP*.096,
		muzzle+Vector3(0,-.071,-.102),muzzle+Vector3(0,-.089,-.024),muzzle+Vector3(0,-.07,.028)],
		[.046,Vector2(.168,.103)*w,Vector2(.112,.069)*w,Vector2(.096,.058)*w,Vector2(.089,.043)*w,.025],face.lerp(fur,.42),1,15)
	tube([muzzle+Vector3(0,.041,-.081),muzzle+Vector3(0,.014,-.022),muzzle+Vector3(0,.002,.033),muzzle+Vector3(0,-.027,.058)],
		[.048,Vector2(.119,.067)*w,Vector2(.092,.044)*w,.022],_INK,8,18)
	for s:float in [-1.,1.]:
		var nose:=muzzle+Vector3(.081*w*s,.017,.024)
		var rot:=Vector3(-.2,.835*s,.25*s)
		var frame:=Basis.from_euler(rot)
		ball(nose,Vector3(.047,.021,.014),Color("#040912"),7,rot,16)
		tube([nose+frame*Vector3(-s*.041,-.009,.003),nose+frame*Vector3(-s*.022,.022,.005),
			nose+frame*Vector3(s*.024,.017,.005),nose+frame*Vector3(.046*s,-.013,-.009)],[.002,.01,.012,.002],face,8,9)
		var lip:=muzzle+Vector3(s*.106*w,-.042,-.067)
		tube([muzzle+Vector3(0,-.054,.054),muzzle+Vector3(s*.082*w,-.061,.012),lip,
			lip+Vector3(.008*s,.031,-.108),lip+Vector3(.013*s,.078,-.149)],[.003,.009,.007,.005,.001],_INK,7,7)
		var temple:=h+Vector3(s*.183*w,.014,.137)
		var orbital:=Basis.from_euler(Vector3(-.07,1.052*s,.128*s))
		var eye:=temple+orbital.z*.014
		ball(temple,Vector3(.075,.049,.024),_INK,7,orbital.get_euler(),18)
		ball(eye,Vector3(.047,.023,.016),Color("#081822"),3,orbital.get_euler(),18)
		ball(eye+orbital.z*.012,Vector3(.025,.018,.006),_AQUA if stag else _RIME,3,orbital.get_euler(),16)
		ball(eye+orbital.z*.017,Vector3(.021,.007,.004),_INK,7,orbital.get_euler(),14)
		ball(eye+orbital*Vector3(-s*.012,.006,.02),Vector3.ONE*.0026,_EDGE,4,Vector3.ZERO,7)
		# Raised orbit shaded by a swept brow, with a second crease below.
		for j in 4:
			var arc:=[]
			var radii:=[]
			for i in 9:
				var u:=i/8.
				var arch:=sin(PI*u)
				var dy:=float([.021,-.021,.053,-.044][j])
				arc.append(eye+orbital*Vector3((u-.5)*s*(.113 if j<2 else .169),dy*arch-.014+.025*u,.033*arch-.019))
				radii.append(.002+float([.009,.005,.025,.009][j])*arch)
			tube(arc,radii,face if j==0 else fur.lerp(face,.47),1,8)
		var cheek:=h+Vector3(s*.174*w,-.066,.093)
		tube([temple+Vector3(-s*.021,-.037,.044),cheek+Vector3(s*.022,-.011,0),
			cheek+Vector3(.018*s,-.012,-.103),h+Vector3(.111*s,-.103,-.183)],[.007,.043,.061,.008],face,1,11)
		tube([temple+Vector3(-.053*s,.039,.096),h.lerp(muzzle,.593)+Vector3(.135*w*s,.042,.005),
			muzzle+Vector3(.11*w*s,.025,-.091)],[.006,.019,.004],fur,1,8)
		for j in 27:
			var p:=cheek+Vector3(.019*s*sin(j*2.7),.053-j*.007,.017*cos(j*.977))
			var tip:=p+Vector3(.018*s,-.083-.041*sin(j*1.71),-.145-.061*sin(j*.7))
			blade(p,p.lerp(tip,.42)+Vector3(.044*s,.016,.018),tip,.009+.011*absf(sin(.72*j)),
				face.lerp(fur,.41+.32*sin(1.39*j)),1,Vector3(s,.182,.194))
		var root:=h+Vector3(s*.141*w,.063,-.089)
		var tip:=root+Vector3(.321*s,.191 if stag else -.139,-.143)
		var c:=root.lerp(tip,.546)+Vector3(0,.038,.073)
		blade(root,c,tip,.126,coat,1,Vector3.BACK)
		blade(root+Vector3(0,0,.016),c+Vector3(0,0,.039),tip-Vector3(.035*s,.012,0),.076,throat,1,Vector3.BACK)
		if stag:_prism_rack(s,h)
		else:_geode(s,h)
		_mantle(s,stag,h)
		_bristles(s,h,muzzle,w,stag)
		_breast(s,h,w,stag)
	if not stag:
		for i in 9:
			var a:=(i-4.)/4.
			var root:=muzzle+Vector3(.079*a,-.093,-.126)
			blade(root,root+Vector3(.05*a,-.21,.084),root+Vector3(.063*a,-.339+.14*a*a+.039*sin(i*1.79),-.078),
				.036,_ASH.lerp(_BRASS,.26*absf(a)),1,Vector3.BACK)
	for s:float in [-1.,1.]:
		_hoof(s,true,stag)
		_hoof(s,false,stag)
	var root:=Vector3(0,1.155,-.972)
	part("tail",root)
	for j in 9:
		var t:=(j-4.)/4.
		var end:=root+Vector3(.142*t,.28-.176*absf(t),-.587+.06*cos(3.21*j)) if stag else root+Vector3(.116*t,-.375+.099*t*t,-.246)
		blade(root,root.lerp(end,.48)+Vector3(0,.107,-.113),end,
			.086,_BONE.lerp(coat,absf(t)),5 if stag else 1,Vector3(0,1,-1))

func _bristles(s:float,h:Vector3,muzzle:Vector3,w:float,stag:bool)->void:
	# The blaze tapers down the frontal bone between the two orbits.
	# Short tufts split the pale centre into a broken feathered edge.
	var ivory:=_BONE.lerp(_EDGE,.543)
	var dye:=_SLATE if not stag else _SABLE
	var n:=Vector3(.32*s,.89,.41).normalized()
	for i in 15:
		var t:=i/14.
		var width:=(.063+.022*sin(PI*t)-.059*t)*w
		var rise:=(.195-.114*t+.026*sin(PI*t))*w
		var p:=h.lerp(muzzle,.048+.783*t)+Vector3(width*.349*s,rise,.007)
		var tip:=p+Vector3(width*.828*s,.016+.031*(1.-t),-.077-.024*cos(i*2.347))
		var tint:=dye.lerp(ivory,(.514+.186*cos(i*2.781))*(1.-.454*t))
		blade(p-n*.021,p.lerp(tip,.5)+n*.037,tip,width*.812,tint,1,n)
		var q:=p+Vector3(width*.83*s,.012,0)
		blade(q-n*.017,q+n*.022,q+Vector3(width*.451*s,.021,-.077),width*.273,ivory.darkened(.281*t),1,n)
	for j in 17:
		var t:=j/16.
		var root:=h+Vector3(s*(.012+t*.151)*w,.144+.037*cos(2.81*t),.013-.032*t)
		var bend:=root+Vector3(s*.084,.103+.041*sin(j*2.721),-.061)
		var end:=root+Vector3(s*(.123+.047*t),.108-.098*t,-.197-.107*cos(1.69*j))
		blade(root,bend,end,.032+.012*sin(2.126*j),ivory.lerp(dye,.218+.194*cos(3.616*t)),1,n)
	# Fine guard hairs under the eye and the individual whisker roots.
	var orbit:=h+Vector3(s*.184*w,.014,.137)
	var out:=Vector3(s*.879,.043,.481)
	for j in 12:
		var t:=j/11.
		var p:=orbit+Vector3(-.037*s+.067*s*t,.044+.021*sin(PI*t),.064-.117*t)
		var q:=p+Vector3(.043*s,.031+.023*t,-.084-.042*t)
		blade(p-out*.018,p.lerp(q,.49)+out*.019,q,.011+.003*cos(2.417*j),dye.lerp(_RIME,.44+.21*t),1,out)
	for i in 11:
		var t:=i/10.
		var lip:=muzzle+Vector3((.108+.014*sin(t*PI))*s*w,-.037+.016*cos(i*2.803),-.024-.087*t)
		var end:=lip+Vector3(s*(.074+.029*sin(1.63*i)),-.042+.031*sin(4.729*i),.061-.156*t)
		tube([lip,lip.lerp(end,.447)+Vector3(.024*s,.014,0),end],[.0024,.0016,.00027],_RIME,1,4)

func _breast(s:float,h:Vector3,w:float,stag:bool)->void:
	var n:=Vector3(.707*s,-.056,.707)
	var light:=Color("89c6bd") if stag else Color("afafa1")
	var dark:=Color("284454") if stag else Color("596977")
	# Cascading locks grow in opposing directions at the breastbone.
	# A stag has long, dark guard hairs with pale tips. The ram has
	# heavier curls with a second layer over the outer shoulders.
	for j in 16:
		var t:=j/15.
		var p:=h.lerp(Vector3(0,1.005,.838),t)
		var angle:=.781+.342*t
		var size:=(.181+.093*t)*w
		for i in 4:
			var a:=angle-.402+i*.413+.053*cos(1.63*j)
			var ray:=Vector3(s*sin(a),.0,cos(a))
			var q:=p+ray*size*.864+Vector3(.0,-.153+.046*sin(i+1.67*j),-.086)
			var span:=.127+.088*t+.053*sin(1.197*j+i)
			var end:=q+Vector3((.028+.092*sin(a))*s,-span-.079,.094*cos(a)-.084*t)
			var bow:=q+ray*(.131+.027*sin(i+2.18*j))+Vector3.UP*.021
			var tone:=dark.lerp(light,.13+.294*absf(sin(i+1.74*j)))
			blade(q,bow,end,.063+.017*sin(i*2.92+j),tone,1,ray)
			if i==1 or (i==2 and j%2==0):
				var mid:=q.lerp(bow,.329)
				var thin:=end+Vector3(.014*s,-.071,.017)
				blade(mid,bow+ray*.087,thin,.026,tone.lerp(light,.477),1,n)
	# Concentric, drooping tufts delineate the sternum below the jaw.
	for i in 11:
		var t:=i/10.
		var p:=Vector3((.031+.246*t)*s,1.026+.084*t,1.061-.164*t)
		var mid:=p+Vector3(.052*s,-.084,.178-.053*t)
		var end:=p+Vector3(.071*s,-.414+.171*t+.036*sin(1.496*i),.034-.092*t)
		blade(p,mid,end,.078,dark.lerp(light,.721-.511*t),1,n)
		blade(p,mid+n*.038,end+Vector3.DOWN*.058,.023,light.darkened(.139*sin(i*.783)),1,n)
	if not stag:return
	# A broken double row of fallow spots, each a tapered lock of fur.
	for i in 14:
		var t:=i/13.
		var q:=Vector3(s*(.145+.176*t),1.649-.527*t,1.037-.261*t)
		var r:=.018+.009*pow(cos(i*2.347),2.)
		for j in 2:
			var a:=q+Vector3(s*.019*j,-.016*j,.052*j)
			var tip:=a+Vector3(.073*s,-.057-.014*j,-.063)
			blade(a,a.lerp(tip,.477)+n*.067,tip,r,light.lerp(_RIME,.123+.358*j),1,n)

func _hoof(s:float,fore:bool,stag:bool) -> void:
	var w:=.89 if stag else 1.14
	var pivot:=Vector3(s*.253*w,1.075,.575 if fore else -.731)
	part(("leg_l" if s<0. else "leg_r")+("f" if fore else "b"),pivot)
	var knee:=pivot+Vector3(s*.032,-.41,-.083 if fore else .235)
	var hock:=Vector3(s*.328*w,.413,pivot.z+(.023 if fore else -.085))
	var pastern:=Vector3(s*.331*w,.185,pivot.z+(.095 if fore else -.03))
	var foot:=pastern+Vector3(0,-.094,.093)
	var coat:=_SABLE if stag else _BONE
	var metal:=_ASH if stag else _BRASS
	tube([pivot+Vector3(-.091*s,.207,0),pivot+Vector3(-.033*s,.069,0),pivot,pivot.lerp(knee,.456),knee,
		knee.lerp(hock,.533),hock,hock.lerp(pastern,.543),pastern,foot],
		[.011,.147*w,Vector2(.152,.197)*w,Vector2(.147,.189)*w,.093*w,.069*w,.073*w,.049*w,.061*w,.048*w],coat,1,14)
	tube([hock+Vector3(0,.016,0),hock.lerp(pastern,.649),pastern,foot],[.073*w,.058*w,.066*w,.056*w],_SLATE,7,12)
	ring(hock,hock.direction_to(pastern),.075*w,.015,metal,2)
	ring(pastern,pastern.direction_to(foot),.067*w,.008,metal,2)
	for d:float in [-1.,1.]:
		var toe:=foot+Vector3(.044*d*w,.006 if stag else .011,.031)
		tube([toe+Vector3(-.011*d,.071,-.056),toe+Vector3(0,.025,-.018),toe+Vector3(0,-.048,.016),toe+Vector3(0,-.07,.024)],
			[Vector2(.028,.057)*w,Vector2(.043,.079)*w,Vector2(.044,.094)*w,Vector2(.04,.087)*w],_INK,8,11)
		tube([toe+Vector3(.03*d*w,.023,.023),toe+Vector3(.038*d*w,.003,.051),
			toe+Vector3(.042*d*w,-.036,.068)],[.007,.008,.001],metal,2,5)
	if not stag:
		for j in 6:
			var a:=TAU*j/6.
			var v:=Vector3(cos(a),0,sin(a))
			blade(knee+v*.083,knee+v*.149-Vector3.UP*.096,hock+v*.109-Vector3.UP*.036,.087,_BONE,1,v)

func _mantle(s:float,stag:bool,h:Vector3) -> void:
	var highest:=h+Vector3(0,-.074,-.193)
	for i in 39:
		var t:=i/38.
		var root:=highest.lerp(Vector3(0,1.105,.736),t)+Vector3(s*(.139+.182*t),0,.039*sin(i*1.6))
		var tip:=root+Vector3(s*(.071+.058*t+.035*cos(i*2.71)),-.142-.147*t+.087*cos(i*1.21),-.248+.073*t+.071*sin(i*1.81))
		blade(root,root.lerp(tip,.446)+Vector3(s*.078,.067,.006),tip,.034+.017*cos(i*2.22),
			(_ASH.lerp(_SABLE,t) if stag else _BONE).darkened(.14+.126*sin(i*1.11)),1,Vector3(s,.42,.3))
	if not stag:
		for j in 48:
			var z:=-.913+.031*j
			var p:=Vector3(s*(.309+.053*cos(j*.131)-.074*pow(j/47.,10.)),1.16+.053*sin(j*.949),z)
			for k in 5:
				var a:=p-Vector3.UP*.079*k
				var end:=a+Vector3(.046*s,-.127-.05*cos(3.19*j+k),-.087-.032*sin(1.18*j))
				blade(a-Vector3(.112*s,0,0),a.lerp(end,.396)+Vector3(.193*s,.011,0),end,
					.036+.012*sin(2.6*j+k),_BONE.lerp(_BRASS,.164+.137*sin(3.14*k+j)),1,Vector3(s,0,.23))

func _geode(s:float,h:Vector3) -> void:
	# A growth annulus is a ridge in the horn itself. Successive winters
	# compress toward the worn tip, where the edge is polished pale.
	var prev:=h+Vector3(.108*s,.123,-.01)
	var across:=Vector3.UP
	var stride:=25
	var strata:=[]
	var sizes:=[]
	for i in 124:
		var t:=i/123.
		var a:=.761+5.88*t+.064*s*t
		var r:=.413-.261*pow(t,1.21)
		var p:=h+Vector3(s*(.221+.496*pow(t,.737)),.038+r*sin(a),-.074+r*cos(a))
		if i<8:p=prev.lerp(p,.24+.099*i)
		var dir:=(p-prev).normalized()
		across=across.slide(dir).normalized()
		var spoke:=dir.cross(across)
		var radius:=.155*pow(1.-t,.73)+.002
		var year:=.5+.5*cos(t*116.+1.47*sin(t*24.)+.42*s)
		for j in stride:
			var u:=j/24.
			var b:=TAU*u+t*1.65
			var outward:=across*cos(b)+spoke*sin(b)
			var fluting:=1.+.081*cos(3.*b)+.021*cos(11.*b)
			var ridge:=pow(year,2.1)*(.081+.049*sin(b*4.))
			var v:=p+outward*radius*(fluting+ridge)
			var tint:=_SLATE.lerp(_RIME,.064+.63*pow(t,3.)+ridge+.14*year+.08*cos(4.*b))
			# Strata are grown along the horn's actual flutes.
			# Weathered recesses separate the nacre from the darker horn.
			var fault:=sin(b*3.+t*9.711+s*.417)
			if j in [3,11,19]:
				tint=tint.lerp(Color("989680"),.314+.163*fault)
			if j==3 and i%3==0:
				strata.append(v+outward*.003*(1.-t))
				sizes.append(.0002+.0058*sqrt(1.-t))
			var k:=point(v,outward+dir*(.17*sin(116.*t)+.071),Vector2(u,t),tint,8)
			if i and j:_cell(k,stride)
		if i>7 and i<74 and i%9==0:
			var n:=Vector3(s*.47,sin(a),cos(a)).normalized()
			blade(p+n*radius*.69,p+n*radius*1.54,p+n*radius*1.62-dir*.096,.045,_SHALE.lerp(_RIME,.32+.14*cos(i)),3,dir)
		prev=p
	tube(strata,sizes,Color("a69774"),2,5)
	for i in range(10,95,11):
		var t:=i/123.
		var a:=.761+5.88*t+.064*s*t
		var r:=.413-.261*pow(t,1.21)
		var p:=h+Vector3(s*(.221+.496*pow(t,.737)),.038+r*sin(a),-.074+r*cos(a))
		var n:=Vector3(.739*s,sin(a),cos(a)).normalized()
		var axis:=Vector3(.316*s,cos(a),-sin(a)).normalized()
		var radius:=.155*pow(1.-t,.73)+.002
		var foot:=p+n*radius*.723
		for j in 3:
			var tip:=foot+n*(.073+.057*(1.-t)+.017*cos(i+j))+axis*(.081-.039*j)
			gem(foot-axis*j*.021,tip,.023-.003*j,_GLASS.lerp(_EDGE,.193+.227*j),3)

func _prism_rack(s:float,h:Vector3) -> void:
	var branch:=[h+Vector3(.124*s,.109,-.061),Vector3(.239*s,2.222,1.028),
		Vector3(.491*s,2.354,.89),Vector3(.828*s,2.484,.831),Vector3(1.11*s,2.745,.969),
		Vector3(1.205*s,3.051,1.131),Vector3(1.094*s,3.318+.036*s,1.216)]
	var radii:=[.093,.082,.059,.055,.041,.027,.002]
	tube(branch,radii,_ASH,8,15)
	# Pale annual striations divide the palm of the antler into
	# polished channels. The colour gathers along the forward edge.
	for i in 3:
		var path:=[]
		var widths:=[]
		for j in branch.size()-1:
			var a:Vector3=branch[j]
			var b:Vector3=branch[j+1]
			var v:=a.direction_to(b)
			for k in 4:
				var q:=k*.25
				var p:=a.cubic_interpolate(b,branch[maxi(0,j-1)],branch[mini(j+2,branch.size()-1)],q)
				var n:=Vector3.BACK.slide(v).normalized().rotated(v,s*(.291*i+.219*sin((j+q)*2.1)))
				path.append(p+n*lerpf(radii[j],radii[j+1],q))
				widths.append(.0023+.004*(1.-(j+q)/6.))
		tube(path,widths,_AQUA.lerp(_EDGE,.34*i),3 if i else 6,4)
	for j in range(1,6):
		var p:Vector3=branch[j]
		var d:=Vector3((.183 if j%2==0 else -.131)*s,.413+.137*cos(2.07*j+s*.27),.276+.147*sin(j*2.3))
		if j==5:d=Vector3(s*.231,.208,.166)
		var mid:=p+d*.44+Vector3(-.051*s,-.067,.083)
		var end:=p+d
		tube([p,mid,end-d*.174,end],[.061-.004*j,.038,.016,.001],_BRASS,8,11)
		if j in [1,3,4]:
			var q:=mid+Vector3(s*.133,.153+.057*cos(j),-.213)
			tube([mid,mid.lerp(q,.47)+Vector3(.028*s,-.037,0),q],[.029,.015,.001],_RIME,8,8)
			var tip:=q+Vector3(s*.013,.027,-.038)
			gem(mid.lerp(q,.331),tip,.029,_AQUA,3)
			for n in 4:
				var a:=p.lerp(mid,.261+.129*n)
				var ray:=Vector3(s*(.037+.027*n),.073+.016*n,-.081+.032*n)
				blade(a,a+ray*.827+Vector3.UP*.067,a+ray*1.643,.029,_GLASS.lerp(_AQUA,.182*n),3,Vector3.BACK)
		for i in 5:
			var n:=Vector3(s*cos(i*1.08),.18,sin(i*1.08))
			blade(p+n*radii[j]*.64,p+n*radii[j]*1.76,mid.lerp(end,.22+.143*cos(i*1.48)),.011+.008*absf(sin(i+j)),_GLASS.lerp(_RIME,.42+.31*sin(j+i)),3,n)
		for i in 9:
			var n:=Vector3(s*cos(i*2.4),.15,sin(i*2.4))
			var skin:Vector3=p+n*radii[j]
			blade(skin,skin+n*.023,skin+(p-branch[j-1])*.36-n*.021,.017,_ASH.darkened(.17*sin(j+i)),8,n)

func _scarab() -> void:
	# The dark abdomen remains underneath the open forewings. The shell
	# segments decrease in size at the tail and meet a gold median seam.
	ball(Vector3(0,.886,-.432),Vector3(.687,.433,.989),_INK,8,Vector3.ZERO,24)
	for j in 8:
		var t:=j/7.
		var w:=sqrt(1.-pow(t*.902,2))
		var p:=Vector3(0,.876,-.351-t*.951)
		ball(p,Vector3(.703*w,.462*w,.263),_DUSK.lerp(_SEA,.061*j),8,Vector3.ZERO,18)
		var arc:=[]
		var radii:=[]
		for k in 17:
			var a:=k*PI/16.
			arc.append(p+Vector3(.704*w*cos(a),.464*w*sin(a),-.023))
			radii.append(.009)
		tube(arc,radii,_BRASS,2,6)
	ball(Vector3(0,.951,.394),Vector3(.659,.455,.66),_SEA,8,Vector3.ZERO,22)
	ball(Vector3(0,.942,.924),Vector3(.473,.332,.452),_DUSK,8,Vector3(.091,0,0),20)
	for s:float in [-1.,1.]:
		var orb:=Vector3(.317*s,1.021,1.162)
		_sunvault(s)
		var rot:=Vector3(-.168,s*.777,.296*s)
		var frame:=Basis.from_euler(rot)
		ball(orb,Vector3(.174,.089,.059),_INK,8,rot,18)
		for j in range(-4,5):
			for k in range(-3,4):
				var u:=j*.205
				var v:=k*.277+.123*(j%2)
				var d:=1.-u*u-v*v
				if d<.08:continue
				var lens:=orb+frame*Vector3(.149*u,.072*v,.058*sqrt(d))
				ball(lens,Vector3(.017,.012,.007),_INK.lerp(_AQUA,.16+.19*d+.09*sin(j*2.4+k)),3,rot,7)
		for j in 4:
			var start:=orb+frame*Vector3(-s*.141,.017+.044*j,-.024)
			var end:=orb+Vector3(.132*s,.079+.056*j,-.314+.052*j)
			blade(start,orb+frame*Vector3(.034*s,.151+.036*j,.124),end,.085,_SLATE.lerp(_SEA,.22*j),8,frame.z)
		var cheek:=Vector3(.357*s,.941,1.132)
		blade(cheek,cheek+Vector3(.122*s,-.027,.049),cheek+Vector3(.148*s,-.148,-.174),.071,_GLASS,8,frame.z)
		var fang:=Vector3(s*.23,.817,1.218)
		tube([fang,fang+Vector3(.138*s,-.067,.222),fang+Vector3(.079*s,-.067,.476),
			fang+Vector3(-.103*s,.079,.559)],[.085,.067,.041,.002],_BRASS,2,11)
		for j in 3:
			var p:=fang+Vector3(.114*s,-.061,.188+.069*j)
			blade(p,p+Vector3(-.085*s,.012,.073),p+Vector3(-.112*s,.072,.126),.038,_ASH,8,Vector3.UP)
		var feeler:=Vector3(.177*s,1.127,1.284)
		var fork:=feeler+Vector3(.436*s,.219,.124)
		tube([feeler,feeler+Vector3(.133*s,.137,.086),fork,fork+Vector3(.216*s,.069,-.183)],[.028,.018,.012,.001],_SLATE,8,9)
		var start:=Vector3(.095*s,1.223,1.151)
		var top:=Vector3(.171*s,1.798,1.352)
		tube([start,Vector3(s*.244,1.336,1.392),Vector3(.283*s,1.564,1.437),top],
			[Vector2(.095,.106),Vector2(.076,.081),.044,.003],_BRASS,2,12)
		for j in 4:
			var p:=Vector3(s*(.104+.076*j),1.378-.022*j,.418)
			var q:=Vector3(.641*s,1.037,.447-.139*j)
			var c:=p.lerp(q,.507)+Vector3(.117*s,.108,-.011)
			blade(p,c,q,.083,_DUSK,8,Vector3(s*.484,1,0))
			tube([p,p.lerp(c,.5).lerp(c.lerp(q,.5),.5),q],[.007,.014,.003],_EDGE,2,5)
		var root:=Vector3(s*.081,.937,1.297)
		blade(root,root+Vector3(s*.053,-.129,.162),root+Vector3(-s*.061,-.225,.125),.092,_SLATE,8,Vector3.BACK)
		for j in 5:
			var ridge:=Vector3(s*(.024+.034*j),1.297,1.161-.009*j)
			blade(ridge,ridge+Vector3(s*.029,-.102,.277),root+Vector3(.028*s*j,-.027,.076-.009*j),.052,_SEA.lerp(_SLATE,.182*j),8,Vector3.BACK)
	# A sliver of light caught behind the dark face of an eclipse.
	var sun:=Vector3(0,1.575,1.411)
	ball(sun,Vector3(.182,.189,.067),_INK,3,Vector3.ZERO,30)
	for j in 2:
		var arc:=[]
		var radii:=[]
		for i in 15:
			var a:=.26+j*3.1+i*.192
			arc.append(sun+Vector3(cos(a)*.177,sin(a)*.184,.015))
			radii.append(.002+.006*sin(PI*i/14.))
		tube(arc,radii,_FOAM,4,6)
	for s:float in [-1.,1.]:
		for j in 3:_insect_leg(s,j)
		_elytron(s)

func _sunvault(s:float)->void:
	# Hammered bronze rims inset into the ellipsoidal pronotum. The
	# arch of each level follows the living shell all the way to its edge.
	var core:=Vector3(0,.951,.394)
	var radii:=Vector3(.659,.455,.66)
	var brass:=Color("ad925d")
	for lane in 6:
		var phase:=lane*.114
		var path:=[]
		var widths:=[]
		for i in 12:
			var t:=i/11.
			var a:=.16+t*1.164
			var b:=.293+.189*sin(t*PI)+phase
			var ray:=Vector3(s*sin(a)*cos(b),cos(a)*cos(b),sin(b))
			var normal:=(ray/radii).normalized()
			var p:=core+ray*radii
			path.append(p+normal*.011)
			widths.append(.004+.008*sin(PI*t))
			if i in [0,11]:continue
			var tangent:=Vector3(.713*s,-.468,-.328).slide(normal).normalized()
			var tip:=p+tangent*(.127+.026*cos(lane*2.83+i))+normal*.038
			var color:=_SEA.lerp(Color("3c8b87"),.26+.117*lane+.159*sin(i*.783))
			blade(p-normal*.019,p.lerp(tip,.429)+normal*.043,tip,.059,color,8,normal)
			if lane in [1,4] and i%2==0:
				tube([p,p.lerp(tip,.427)+normal*.041,tip],[.007,.005,.002],_FOAM,6,5)
		tube(path,widths,brass if lane%2==0 else _GLASS,2 if lane%2==0 else 3,6)
	var sun:=Vector3(0,1.575,1.411)
	for i in 9:
		var angle:=s*(.179+.333*i)
		var dir:=Vector3(sin(angle),cos(angle),.0)
		var start:=sun+dir*.182+Vector3.BACK*.022
		var tip:=sun+dir*(.222+.016*cos(i*2.61))+Vector3.BACK*.037
		gem(start,tip,.013,brass,2)
	var feeler:=Vector3(.177*s,1.127,1.284)
	var fork:=feeler+Vector3(.436*s,.219,.124)
	for i in 7:
		var p:=fork+Vector3(.023*s*i,.008*i,-.017*i)
		var tip:=p+Vector3(.073*s,.036+.018*sin(i*1.71),.128-.027*i)
		blade(p,p.lerp(tip,.552)+Vector3.UP*.021,tip,.021,_BRASS.lerp(_EDGE,.114*i),8,Vector3.UP)

func _insect_leg(s:float,j:int) -> void:
	var z:=.697-.696*j
	var p:=Vector3(.456*s,.819,z)
	var key:String=["f","m","b"][j]
	part(("leg_l" if s<0. else "leg_r")+key,p)
	var reach:=float(1-j)
	var elbow:=Vector3(s*(.932+.127*(j%2)),1.066-.044*j,z+.339*reach)
	var ankle:=elbow+Vector3(s*.182,-.685,.23*reach)
	var heel:=ankle+Vector3(s*.058,.105-ankle.y,.076*reach)
	var toe:=heel+Vector3(s*.086,-.073,.161)
	tube([p,p.lerp(elbow,.518),elbow],[.108,.105,.057],_DUSK,8,11)
	tube([elbow,elbow.lerp(ankle,.193),elbow.lerp(ankle,.644),ankle,heel],
		[.065,.082,.058,.046,.026],_SEA,8,11)
	for k in 6:
		var a:=elbow.lerp(ankle,.131+k*.142)
		var tip:=a+Vector3((.184-.012*k)*s,.144+.067*sin(k*2.1),-.056)
		blade(a,a+Vector3(.131*s,.026,-.074),tip,.084-.008*k,_ASH.lerp(_SLATE,k*.16),8,Vector3(s,.8,0))
	tube([heel,heel.lerp(toe,.519),toe],[.048,.033,.016],_BRASS,2,9)
	for t:float in [-1.,1.]:
		tube([toe,toe+Vector3(.04*t,.023,.049),toe+Vector3(.051*t,-.026,.106)],
			[.021,.014,.002],_INK,8,6)

func _elytron(s:float) -> void:
	var p:=Vector3(s*.481,1.235,.214)
	part("wing_l" if s<0. else "wing_r",p)
	# Fan veins are sampled from the same analytic surface as the membrane,
	# so that reflected highlights follow the moving wing all the way out.
	for layer in 2:
		var hard:=layer==1
		var rows:=23
		var cols:=14
		for i in rows+1:
			var t:=float(i)/rows
			for j in cols+1:
				var u:=float(j)/cols
				var q:=_wing_point(p,s,t,u,hard)
				var a:=_wing_point(p,s,minf(t+.002,1.),u,hard)-_wing_point(p,s,maxf(t-.002,0.),u,hard)
				var b:=_wing_point(p,s,t,minf(u+.002,1.),hard)-_wing_point(p,s,t,maxf(u-.002,0.),hard)
				var n:=a.cross(b).normalized()
				if n.y<0.:n=-n
				var col:=_SEA.lerp(_DUSK,.327+.517*sin(u*PI)) if hard else _BRASS.lerp(_EDGE,.33+.5*t)
				var k:=point(q,n,Vector2(t,u),col,8 if hard else 5)
				if i and j:
					if s>0.:
						tri(k-cols-2,k-1,k)
						tri(k-cols-2,k,k-cols-1)
					else:
						tri(k-cols-2,k-cols-1,k)
						tri(k-cols-2,k,k-1)
		for j in (5 if hard else 9):
			var u:=float(j)/(4 if hard else 8)
			var path:=[]
			var radii:=[]
			for i in 12:
				var t:=i/11.
				path.append(_wing_point(p,s,t,u,hard))
				radii.append(.017 if j==0 or u==1. else .008)
			tube(path,radii,_BRASS if hard else _DUSK,2 if hard else 8,6)
		if hard:
			_wing_inlay(p,s)
			for i in 7:
				var q:=_wing_point(p,s,.238+.093*i,.5,true)
				blade(q,q+Vector3(s*.051,.083,-.113),q+Vector3(s*.11,.081,-.228),.044-.003*i,_GLASS,8,Vector3.UP)

func _wing_inlay(p:Vector3,s:float)->void:
	# Concentric eyespots are laid into the convex forewing, so their
	# contours roll over its camber when the wing opens in flight.
	var bronze:=Color("bc9b61")
	for row in 2:
		for j in 4:
			var t:=.243+.141*j+.052*row
			var u:=.233+.539*row
			var width:=.121+.023*sin(j*.91+row*.721)
			var height:=.049+.008*sin(j*1.951)
			var n:=Vector3(-.263*s,.816,.39).normalized()
			for i in 5:
				var r:float=[1.,.844,.681,.376,.089][i]
				var shade:Color=[bronze,_INK,_AQUA,_DUSK,_FOAM][i]
				for k in 17:
					var a:=TAU*k/16.
					var x:=cos(a)
					var y:=sin(a)
					var q:=_wing_point(p,s,t+x*r*height,u+y*r*width*(.896+.248*x),true)
					var v:=point(q+n*(.011+.004*i),n,Vector2(k/16.,r),shade,2 if i==0 else 3)
					if i and k:_cell(v,17)
			var path:=[]
			var sizes:=[]
			for k in 7:
				var f:=k/6.
				path.append(_wing_point(p,s,t+height+.064*f,u+.062*sin(f*PI),true)+n*.011)
				sizes.append(.004+.003*sin(f*PI))
			tube(path,sizes,bronze,2,5)

func _wing_point(p:Vector3,s:float,t:float,u:float,hard:bool) -> Vector3:
	var d:=u*2.-1.
	var h:=pow(maxf(.0004,sin(t*PI)),.613)
	var w:=(.38 if hard else .489)*h+.006
	if hard:
		return p+Vector3(s*(1.145*t+w*d*.912),.903*t+.218*h*(1.-d*d)-.101*d*h,-1.757*t+w*d*.551)
	return p+Vector3(s*(2.149*t+w*d*.387),.335*t+.149*h*(1.-d*d)+.018*sin(u*TAU*8.)*h,-1.097*t+w*d*.915)

# Jelly sovereign. Twenty meridians gather a single bell into scallops.
# Its trailing oral arms and the radial luminescent filaments are separate
# from the fixed saddle surface and sweep from six soft peripheral pivots.
func _bell_point(a:float,t:float) -> Vector3:
	var h:=t*PI*.506
	var r:=sin(h)*(1.+(.026*cos(10.*a+.71*t)+.018*cos(20.*a)+.008*sin(41.*a))*pow(t,3.))
	var lobes:=cos(10.*a)*.049+cos(20.*a)*.032+.017*cos(41.*a)+.039*sin(3.*a)
	var y:=.717+.631*cos(h)+pow(t,4.)*lobes
	return Vector3(1.134*r*cos(a),y,1.296*r*sin(a)-.014)

func _sovereign() -> void:
	var cols:=160
	var rows:=16
	for j in rows+1:
		var t:=.007+.993*j/rows
		for i in cols+1:
			var a:=TAU*i/cols
			var p:=_bell_point(a,t)
			var tangent:=_bell_point(a+.002,t)-_bell_point(a-.002,t)
			var slope:=_bell_point(a,t+.002)-_bell_point(a,t-.002)
			var n:=tangent.cross(slope).normalized()
			var ripple:=.5+.5*cos(a*20.+.56*sin(17.*a)+2.*sin(t*3.1))
			var c:=_INK.lerp(_DUSK,.23+.43*sin(t*PI)+.17*sin(a*8.+t*4.))
			c=c.lerp(_GLASS,.37*pow(ripple,4.)*t+.11*smoothstep(.86,1.,t))
			var k:=point(p,n,Vector2(i/float(cols),t),c,6)
			if i and j:
				tri(k-cols-2,k-1,k)
				tri(k-cols-2,k,k-cols-1)
	ball(Vector3(0,.743,-.014),Vector3(1.069,.263,1.209),_DUSK,6,Vector3.ZERO,32)
	ball(Vector3(0,.601,-.014),Vector3(.653,.272,.729),_SEA,6,Vector3.ZERO,26)
	# Faint radial canals break into tributaries below a chipped nacre rim.
	for j in 24:
		var a:=j*TAU/24.+.032*sin(j*1.54)
		var path:=[]
		var radii:=[]
		for i in 12:
			var t:=.251+.745*i/11.
			var p:=_bell_point(a+.082*sin(t*PI+.127*j),t)
			path.append(p)
			radii.append(.002+.006*sin(PI*i/11.))
		tube(path,radii,_GLASS if j%3 else _SEA,3 if j%3 else 4,6)
		for k in 6:
			var angle:=a+.041*k
			var foot:=_bell_point(angle,.966-.017*sin(j+k))
			var d:=Vector3(cos(angle),0,sin(angle))
			var tangent:=Vector3(-d.z,0,d.x)
			var tip:=foot+d*(.056+.097*cos(j*.713))+.087*tangent-Vector3.UP*(.121+.11*cos(.82*j+k*.51))
			blade(foot,foot+d*.142+tangent*.049,tip,.05+.017*cos(j*.91+1.26*k),_DUSK.lerp(_AQUA,.33+.287*cos(j*.89+k)),6,d)
		for k in 9:
			var angle:=a+.069*sin(2.177*k+j*.521)
			var t:=.544+.359*absf(sin(.632*j+k*2.894))
			var p:=_bell_point(angle,t)
			var n:=Vector3(cos(angle),cos(t*1.43),sin(angle)).normalized()
			var end:=_bell_point(angle+.023,t+.053+.031*cos(j+k*1.891))
			blade(p-n*.006,p.lerp(end,.39)+n*.023,end-n*.008,.009+.011*absf(cos(j+k)),_GLASS.lerp(_RIME,.39+.32*sin(j+1.84*k)),3,n)
	# Three overlapping folds flare into a crest toward the forward edge.
	for i in range(-4,5):
		var a:=PI*.5+i*.132
		var p:=_bell_point(a,.598+.029*sin(i))
		var across:=Vector3(cos(a),0,sin(a))
		var tip:=p+across*.163+Vector3(.073*sin(i*1.22),.594-.089*absf(i)+.053*cos(1.63*i),.071)
		var mid:=p.lerp(tip,.53)+across*.269
		blade(p,mid,tip,.161-.015*absf(i),_DUSK.lerp(_SEA,.33+.31*cos(i*1.29)),6,across)
		var q:=p.lerp(mid,.5).lerp(mid.lerp(tip,.5),.5)
		blade(p+across*.005,mid+across*.052,tip,.035,_GLASS,3,across)
		tube([p,q+across*.018,tip],[.003,.006,.001],_AQUA,4,5)
	for s:float in [-1.,1.]:
		for j in 3:_threads(s,j)
	var root:=Vector3(0,.576,-.82)
	part("tail",root)
	for j in range(-4,5):
		var u:=j*.25
		var path:=[]
		var radii:=[]
		for i in 17:
			var t:=i/16.
			var x:=u*(.502+.123*cos(8.*t))+.165*sin(t*TAU*1.117+u)
			var y:=.573-.256*sin(t*PI)+.147*t*cos(9.*t+u*2.)
			path.append(Vector3(x,y,-.731-(2.836-.636*absf(u))*t))
			radii.append(.001+.02*(1.-t))
		tube(path,radii,_GLASS if j%2==0 else _AQUA,6 if j%2==0 else 4,7)
		if j%2==0:
			for i in range(0,14,2):
				var root_pos:Vector3=path[i]
				var q:Vector3=path[i+3]
				blade(root_pos,root_pos.lerp(q,.36)+Vector3(.069*sin(i+j),.106*cos(.71*i+j),0),q,
					.081-.004*i,_GLASS.lerp(_DUSK,.4+.39*sin(i+j)),6,Vector3(1,.4,0))

func _threads(s:float,j:int) -> void:
	var a:=(1-j)*.819
	var n:=Vector3(s*cos(a),0,sin(a))
	var across:=Vector3(-s*sin(a),0,cos(a))
	var root:=Vector3(.916*n.x,.694,1.119*n.z)
	var key:String=["f","m","b"][j]
	part(("leg_l" if s<0. else "leg_r")+key,root)
	for k in range(-3,4):
		var path:=[]
		var radii:=[]
		for i in 15:
			var t:=i/14.
			var sway:=.113*sin(7.7*t+.273*k+1.12*j+.83*s)
			var drop:=.426+.094*cos(1.97*k+j+s*.29)
			var p:=root+n*(.216*t+sway)+across*(k*.114+.04*sin(t*TAU+.6*k))
			p+=Vector3(0,-drop*sin(t*PI*.782)-.036*t,-(.643+.246*j+.106*cos(k*1.8))*t*t)
			path.append(p)
			radii.append(.001+(.024 if k%2==0 else .009)*(1.-t))
		tube(path,radii,_GLASS if k%2==0 else _AQUA,6 if k%2==0 else 4,7)
		if k%2==0:
			for m in range(0,12,2):
				var q:Vector3=path[m]
				var end:Vector3=path[m+3]
				var c:=q.lerp(end,.45)+across*(.117*cos(m*1.22+j+s))
				blade(q,c,end,.067-.003*m,_DUSK.lerp(_GLASS,.36+.28*cos(m+j)),6,n)
				if m<8:
					tube([q,q.lerp(c,.5).lerp(c.lerp(end,.5),.5),end],[.001,.003,.001],_AQUA,3,5)



