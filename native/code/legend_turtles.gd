extends "res://code/legend_form.gd"

# Three ancient snapping turtles. A reef with limestone quays, a broken
# submarine caldera, and a long-necked turtle carrying a sighting ring.
# Absolute coordinates are in the saddle frame. +Z points toward the beak.
const _BONE := Color("#969b8d")
const _INK := Color("#0b1720")
const _BRASS := Color("#726e61")
const _FOAM := Color("#647d79")
const _SLATE := Color("#364760")
const _TIDE := Color("#426365")
var _breed:int
var _width:float
var _depth:float
var _height:float
var _skin:Color
var _back:Color
var _edge:Color

func sculpt(id:int) -> void:
	assert(id>=19 and id<=21)
	_breed=id
	_width=[1.20,1.235,1.01][id-19]
	_depth=[1.42,1.36,1.52][id-19]
	_height=[.53,.515,.50][id-19]
	_skin=[Color("#37464c"),Color("#333940"),Color("#314348")][id-19]
	_back=[Color("#354b55"),Color("#252d37"),Color("#254842")][id-19]
	_edge=[Color("#697c7e"),Color("#535d67"),Color("#516e66")][id-19]
	part("body")
	_carapace()
	_weathering()
	_neck_and_skull()
	match id:
		19:_reef_city()
		20:_caldera()
		21:_jade_astrolabe()
	for s:float in [-1.,1.]:
		_limb(s,true)
		_limb(s,false)
	_stern()
	part("body")

# The same ellipsoid locates the base of every separate keratin plate.
# The deep central seams open into progressively thinner edge growth rings.
func _dome(q:Vector2,lift:=0.) -> Vector3:
	return Vector3(q.x*_width,.81+lift+_height*sqrt(maxf(.0,1.-q.length_squared())),q.y*_depth-.12)

# Insert a worn fracture directly into the growth rings. The split closes
# partway across the plate. Its two lips expose different layers of keratin.
func _shield(centre:Vector2,border:Array,tone:Color,seed:float) -> void:
	var salt:=seed*13.657+_breed*2.39+centre.x*47.7+centre.y*16.8
	var margin:=centre.length_squared()>.78
	var cut:=int(floorf(absf(sin(salt))*59.))%border.size()
	if margin:cut=1 if cos(salt*2.)<.0 else 2
	var outline:Array[Vector2]=[]
	var fracture:Array[float]=[]
	var cleft:=.52+.2*sin(salt*2.)
	var extent:=.124+.053*cos(salt*5.2)
	var wear:=.54+.43*sin(salt*1.77)
	for i in border.size():
		var a:Vector2=border[i]
		var b:Vector2=border[(i+1)%border.size()]
		outline.append(a)
		fracture.append(0.)
		if i!=cut or wear<.16:continue
		for k:float in [-1.,-.28,.001,.16,1.]:
			outline.append(a.lerp(b,cleft+extent*k))
			fracture.append(k)
	var size:=outline.size()
	var last:=0
	var crest:=.027 if _breed==21 else .048
	var slope:=Vector2(.016*sin(seed),-.041)
	var bands:=[1.,.952,.87,.824,.75,.66,.42,.18]
	var offsets:=[-.014,.015,.022,.018,.026,.023,.032,crest]
	for band in bands.size():
		var start:=0
		for i in size:
			var q:Vector2=centre.lerp(outline[i],bands[band])+slope*(1.-bands[band])
			var worn:=.0041*sin(q.x*39.+q.y*26.+salt)
			var groove:=clampf((float(bands[band])-.79+wear*.36)*4.,0.,1.)
			var strike:=fracture[i]
			# One point deep in the fissure and two flanking bevels.
			if strike!=0.:
				worn-=groove*(.017+.024*wear)*(1.-pow(absf(strike),.32))
			var p:=_dome(q,offsets[band]+worn)
			var n:=Vector3(q.x/_width,(p.y-.81)/(_height*_height),q.y/_depth).normalized()
			if band<2:n=(n+Vector3(q.x-centre.x,0,q.y-centre.y)*2.1).normalized()
			var hue:=tone.lerp(_edge,(.16 if band in [1,3,5] else .03)+.05*cos(seed+i))
			if strike!=0.:
				var tangent:=Vector3(outline[i].x-centre.x,0.,outline[i].y-centre.y).normalized().cross(n)
				n=(n+signf(strike)*tangent*groove*(1.-absf(strike))*.78).normalized()
				if strike==.001:hue=hue.darkened(.72*groove)
				elif absf(strike)<.5:hue=hue.lerp(_edge.lerp(_BONE,.34),groove*(.54 if strike<0. else .22))
			var v:=point(p,n,q*.5+Vector2(.5,.5),hue.darkened(.41) if band==0 else hue,8)
			if not i:start=v
		if band:
			for i in size:
				var j:=(i+1)%size
				tri(last+i,last+j,start+j)
				tri(last+i,start+j,start+i)
		last=start
	var peak:=point(_dome(centre+slope,crest+.003),Vector3.UP,centre*.5+Vector2(.5,.5),tone,8)
	for i in size:tri(last+i,last+(i+1)%size,peak)

func _carapace() -> void:
	ball(Vector3(0,.65,-.095),Vector3(_width*.91,.38,_depth*.93),_skin,0,Vector3.ZERO,32)
	ball(Vector3(0,.81,-.12),Vector3(_width,_height,_depth),_back.darkened(.42),8,Vector3.ZERO,44)
	ball(Vector3(0,.463,-.07),Vector3(_width*.77,.176,_depth*.78),_edge.lerp(_BONE,.21),8,Vector3.ZERO,26)
	# Five neural shields down the back and the paired costals. The rear
	# points of the shields sit between their neighbours like dovetails.
	for i in 5:
		var y:=-.656+.328*i
		var span:=sqrt(1.-y*y)
		var x:=span*.302
		var q:=Vector2(0,y)
		var corners:=[Vector2(0,-.191),Vector2(x,-.103),Vector2(x,.105),Vector2(0,.165),Vector2(-x,.105),Vector2(-x,-.103)]
		for j in corners.size():corners[j]+=q
		_shield(q,corners,_back.lerp(_edge,.086*(i%3)),float(i))
		for s:float in [-1.,1.]:
			var mid:=Vector2(.535*s*span,y)
			var edge:=[Vector2(x*s,y-.106),Vector2(.68*s*sqrt(maxf(.01,1.-pow(y-.16,2.))),y-.16),Vector2(.842*s*span,y-.006),Vector2(.70*s*sqrt(maxf(.01,1.-pow(y+.15,2.))),y+.15),Vector2(x*s,y+.103)]
			if s<0.:edge.reverse()
			_shield(mid,edge,_back.lerp(_edge,.098+.064*sin(i+2.6*s)),float(i)+s*.37)
	# Broad marginal facets wrap under the lip, breaking the oval outline.
	var count:=30 if _breed==21 else 26
	for i in count:
		var a:=TAU*i/count
		var step:=PI/count
		var direction:=Vector2(sin(a),cos(a))
		var salt:=float(i)*3.91+_breed*.73
		var chip:=.022*sin(salt)+.012*cos(i*12.7)
		var broken:=(i in [3,4,9,16,21,23]) if _breed==20 else sin(salt*2.731)>.747
		var rim:=[Vector2(sin(a+step),cos(a+step))*.82,Vector2(sin(a+step*.91),cos(a+step*.91))*.976,direction*(.972 if broken else .995),Vector2(sin(a-step*.91),cos(a-step*.91))*.976,Vector2(sin(a-step),cos(a-step))*.82,direction*.749]
		_shield(direction*.907,rim,_back.lerp(_edge,.26+chip*3.),i*.917)
		var root:=_dome(direction*.94,-.069)
		var fin:=Vector3(direction.x,-.20,direction.y)
		var overhang:=.33+chip+.041*sin(salt*1.39)
		if _breed==20:
			var end:=root+fin*overhang-Vector3.BACK*.137
			if broken:
				_chip_spur(root,end,salt)
			else:
				blade(root,root+fin*.112+Vector3.UP*(.041+chip),end,.16,_edge.lerp(_back,.45),8)
		else:
			var q:=_dome(direction*.975,-.043)
			var n:=Vector3(direction.x,.14,direction.y)
			var pigment:=_edge.lerp(_back,.61)
			if broken:
				var side:=Vector3.UP.cross(n).normalized()
				_tile(q+side*.055,n,Vector3.UP,.115,.098,.047,pigment,i*2.61)
				_tile(q-side*.088+Vector3.DOWN*.039,n,Vector3.UP,.074,.061,.031,pigment.lerp(_BONE,.14),salt)
			else:
				_tile(q,n,Vector3.UP,.181,.105,.049+chip*.32,pigment,i*2.61)
		# Surviving bronze staples are flush with the shell.
		if _breed==21 and not broken and i%3==1:
			var hinge:=_dome(direction*.943,.028)
			ball(hinge,Vector3(.013,.009,.041),_BRASS.lerp(_back,.36),2,Vector3(.76,a,.05),8)

# Snapped marginal tooth. Its break is an oblique, rough, pale cross section
# with the base buried under the shell. Matches the neighbours' blade width.
func _chip_spur(root:Vector3,end:Vector3,salt:float) -> void:
	var axis:=(end-root).normalized()
	var side:=axis.cross(Vector3.UP).normalized()
	var top:=side.cross(axis)
	var reach:=.562+.084*cos(salt)
	var tilt:=.107*sin(salt)
	var last:=0
	var face:=0
	for j in 4:
		var start:=0
		for i in 8:
			var a:=TAU*i/8.
			var x:=sin(a)
			var y:=cos(a)
			var stop:=reach+tilt*x+.045*sin(i*2.45+salt)
			var t:float=[0.,.286,stop-.025,stop][j]
			var width:float=[.082,.141,.112,.104][j]
			var p:=root.lerp(end,t)+top*.035*sin(PI*t)
			p+=width*(side*x+top*(y*.25-.16*absf(x)))
			var n:=(side*x*.35+top*y).normalized()
			if j==3:n=(n*.48+axis).normalized()
			var hue:=_edge.lerp(_back,.44).darkened(.14-.11*y)
			if j==3:hue=hue.lerp(_BONE,.19+.058*sin(a+salt))
			var v:=point(p,n,Vector2(.5+x*.4,t),hue,8)
			if i==0:start=v
		if j:
			for i in 8:
				var k:=(i+1)%8
				tri(last+i,last+k,start+k)
				tri(last+i,start+k,start+i)
		last=start
	face=point(root.lerp(end,reach)+top*.025,axis,Vector2(.5,reach),_back,8)
	for i in 8:tri(last+i,last+(i+1)%8,face)

func _neck_and_skull() -> void:
	var long:=_breed==21
	var snap:=_breed==20
	var jaw:=Vector3(0.,1.06 if long else (.752 if snap else .928),2.02 if long else (1.652 if snap else 1.703))
	var width:=.235 if long else (.346 if snap else .296)
	var base:=Vector3(0.,.628,.795)
	var nape:=jaw-Vector3(0,.067,.175)
	var neck:=(nape-base).normalized()
	var vertical:=neck.cross(Vector3.RIGHT)
	# Compressed skin along the neck. Thick transverse folds thin and split
	# as the throat stretches forward under the weight of the jaw.
	var last:=0
	for i in 48:
		var t:=i/47.
		var p:=base.lerp(nape,t)-Vector3.UP*(.063*sin(t*PI))
		var radius:=lerpf(.318,width*.844,t)
		var first:=0
		for j in 35:
			var a:=TAU*j/34.
			var n:=vertical*cos(a)+Vector3.RIGHT*sin(a)
			var phase:=t*42.+sin(a*2.7+t*6.)*.53+.91*cos(a)
			var ridge:=sin(phase)+.27*sin(2.*phase-.6)+.19*sin(t*9.+a*11.)
			var tone:=_skin.lerp(_edge,.095+.121*ridge).darkened(.087*(1.-cos(a)))
			var normal:=(n-neck*(.41*cos(phase)+.2*cos(2.*phase-.6))).normalized()
			var idx:=point(p+n*(radius+.012*ridge),normal,Vector2(j/34.,t),tone,0)
			if not j:first=idx
			elif i:
				tri(last+j-1,last+j,idx)
				tri(last+j-1,idx,idx-1)
		last=first
	for s:float in [-1.,1.]:
		for i in 7:
			var t:=.32+i*.091
			var p:=base.lerp(nape,t)-Vector3.UP*(.063*sin(t*PI))
			for j in 3:
				var a:=1.13+j*.39+.061*sin(i*3.1)
				var n:=Vector3.RIGHT*(s*sin(a))+vertical*cos(a)
				var r:=lerpf(.318,width*.844,t)
				var v:=p+n*(r-.006+.006*cos(i+j))
				_tile(v,n,-neck,.039,.058,.022+.011*sin(i-j),_skin.lerp(_back,.47),i*2.14+j+s)
		# A barbel and the irregular fringe at the angle of the jaw.
		for i in 8:
			var x:=(.38+.595*sin(i*.36))
			var v:=jaw+Vector3(s*x*width,-.185+.082*x,.091-i*.031)
			var l:=(.078+.052*cos(4.29*i+1.6*s))*(1.15 if snap else .86)
			tube([v,v+Vector3(.028*s,-.047,-.021),v+Vector3(.038*s,-l,-.091+.029*sin(i))],[.03,.019,.0015],_skin.lerp(_edge,.131),0,6)
		_profile(jaw,width,s,true)
		_profile(jaw,width,s,false)
		_eyelids(jaw,width,s)
		_bucklers(jaw,width,s)
		_beak_growth(jaw,width,s)
		_temple(jaw,width,s)

# Thin growth lines, laminated cutting edges and folds in the soft skin
# beneath the bite. Follow the actual stations of the beak all the way round.
func _beak_growth(jaw:Vector3,w:float,s:float)->void:
	for j in 6:
		var line:=[]
		var radii:=[]
		var lower:=j>=3
		for i in 14:
			var u:=i/13.
			var z:=lerpf(.035 if lower else .185,.448,u)
			var t:=(.045+.109*(j-3) if lower else .897+.046*j)+.031*sin(11.*u+.77*j)
			var n:=Vector3(s,-.45 if lower else .16,.23+.48*u).normalized()
			line.append(jaw+_cheek(w,s,z,t,not lower)+n*.003)
			radii.append(.001+.0048*sin(PI*u)*(.81+.24*cos(7.*u+j)))
		var tone:=_skin.lerp(_BONE,.38+.29*cos(j*2.9))
		tube(line,radii,tone,8,6)
	for j in 10:
		var z:=.022+j*.035
		var p:=jaw+_cheek(w,s,z,.46,false)
		var n:=Vector3(s,-.67,z*1.52).normalized()
		_tile(p,n,Vector3.DOWN,.017,.041,.013+.006*sin(j*2.84),_skin.lerp(_BONE,.19+.11*sin(5.*j)),j+s)

func _temple(jaw:Vector3,w:float,s:float)->void:
	# All three skulls carry a different silhouette behind the eyes.
	var ink:=_skin.lerp(_INK,.59)
	for j in 7:
		var u:=j/6.
		var p:=jaw+_cheek(w,s,.116-.29*u,.306+.073*sin(j*1.8))
		var n:=Vector3(.58*s,.91,.23-.5*u).normalized()
		var ridge:=sin(PI*(.03+.89*u))
		match _breed:
			19:
				# Hollow limestone acorn barnacles, surrounded by small recruits.
				var r:=.03+.014*ridge
				var rim:=p+n*(.051+.024*cos(j*2.7))
				tube([p-n*.017,p+n*.026,rim],[r*1.24,r,r*.79],_edge.lerp(_BONE,.54),8,9)
				ring(rim,n,r*.68,.006,_BONE,8)
				ball(rim-n*.005,Vector3.ONE*r*.57,ink,8,Vector3.ZERO,8)
				for k in 4:
					var d:=Vector3.FORWARD.slide(n).normalized().rotated(n,k*TAU/4.+j*.22)
					var foot:=p+d*r*.98
					tube([foot-n*.003,foot+n*.016,rim+d*r*.76],[.013,.009,.002],_BONE,8,6)
				var sprout:=p+Vector3.RIGHT*s*.058
				_tile(sprout,n,Vector3.FORWARD,.029,.035,.041,_edge,j)
			20:
				# Backward projecting basalt scales. The warm fracture follows
				# the actual arch rather than crossing the sockets.
				var tip:=p+Vector3(s*(.087+.076*ridge),.059+.17*ridge,-.109-.11*u)
				var bow:=p+n*(.109+.075*ridge)
				tube([p-n*.035,p,bow,tip],[.047,.062,.032,.002],_back,8,8)
				var side:=Vector3(.82*s,.07,.7)*.043
				tube([p+side,bow+side*.65,tip],[.009,.013,.001],_edge,8,7)
				if j%2==0:
					var spur:=p+side-Vector3.UP*.024
					gem(spur,spur+Vector3(.064*s,.091,-.042),.028,Color("#ce7953"),3)
			21:
				# A swept, veined jade fin in three overlapping laminae.
				var tip:=p+Vector3(s*(.076+.065*u),.094+.118*ridge,-.261-.039*u)
				var bow:=p+n*.163+Vector3.FORWARD*.057
				var base:=_skin.lerp(Color("#4b8c75"),.42+.45*ridge)
				blade(p-n*.029,bow,tip,.059,base,8,Vector3(s,.42,0.))
				for k in 3:
					var v:=Vector3(s,.36,0.)*.008+Vector3.UP*.018*(k-1)
					var mid:=p.lerp(bow,.5).lerp(bow.lerp(tip,.5),.5)
					tube([p+v*.23,mid+v,tip],[.004,.005,.001],base.lerp(_BONE,.34),8,5)
	if _breed==21:
		var root:=jaw+_cheek(w,s,.282,.37,false)
		for j in 3:
			var bow:=root+Vector3(s*(.154+.05*j),-.091-.037*j,.018)
			var tail:=jaw+Vector3(s*(.422+.053*j),-.224-.056*j,-.396-.096*j)
			tube([root,bow,bow.lerp(tail,.56)+Vector3.DOWN*.056,tail],[.018,.012,.008,.001],_edge.lerp(_BONE,.36),8,8)

# Orthogonal sections from nape to hooked cutting edge. Each station gives
# Z, relative half breadth, the top, the bite and the floor of the jaw.
const _SKULL := [
	[-.351,.56,.045,-.081,-.196],[-.244,.89,.142,-.088,-.217],
	[-.133,1.016,.185,-.081,-.223],[-.018,1.0,.191,-.052,-.212],
	[.061,.921,.177,-.072,-.205],[.137,.789,.145,-.097,-.203],
	[.208,.65,.116,-.113,-.203],[.279,.528,.092,-.088,-.187],
	[.349,.388,.079,-.067,-.159],[.397,.24,.051,-.079,-.098],
	[.431,.14,.015,-.116,-.125],[.455,.08,-.027,-.17,-.174],
	[.463,.029,-.084,-.201,-.202],[.466,.002,-.161,-.205,-.206]]
func _section_at(z:float) -> Vector4:
	var k:=0
	while k<_SKULL.size()-2 and z>_SKULL[k+1][0]:k+=1
	var f:=clampf(inverse_lerp(_SKULL[k][0],_SKULL[k+1][0],z),0.,1.)
	var a:Array=_SKULL[k]
	var b:Array=_SKULL[k+1]
	return Vector4(a[1],a[2],a[3],a[4]).lerp(Vector4(b[1],b[2],b[3],b[4]),f)

func _cheek(w:float,s:float,z:float,t:float,upper:=true) -> Vector3:
	var h:=_section_at(z)
	var a:=clampf(t,0.,1.)*PI*.5
	var x:=w*h.x*(1.+smoothstep(.17,.39,z)*(.34 if _breed==20 else .22))
	var rise:=.93 if _breed==21 else (1.092 if _breed==20 else 1.)
	var grain:=.0026*sin(76.*z+7.*t+s)*sin(t*39.-4.*z)+.0018*sin(133.*z+5.*t)
	var y:=h.z
	if upper:
		var arch:=sin(a)
		var d:=Vector2((z-.172)/.081,(t-.636)/.185)
		var hollow:=.033*exp(-d.length_squared()*1.97)
		var brow:=exp(-pow((z-.148)/.129,2.)-pow((t-.464-.063*sin(12.*(z-.144)))/.112,2.))
		hollow-=.043*brow
		y+=.016*brow
		x=x*pow(arch,.85)-hollow+.011*exp(-pow((z+.068)/.124,2.))*sin(a*2.)
		y+=(h.y-h.z)*pow(maxf(.0,cos(a)),1.28)
		x+=grain*arch*clampf((.419-z)*21.,0.,1.)
		y+=grain*.58*arch
		# The front is blunt across the nares. Only a short central hook
		# projects beneath the shear, deepest on the caldera animal.
		var bill:=smoothstep(.314,.47,z)
		y+=bill*(.017 if _breed==20 else (.054 if _breed==19 else .04))
		y-=.035*smoothstep(.22,.38,z)*(1.-t)
		y-=.044*bill*t
	else:
		x*=pow(maxf(.0,cos(a)),.86)*(.947+.029*sin(a*3.))
		y+=(h.w-h.z)*sin(a)-.009
		y+=smoothstep(.314,.47,z)*(-.027 if _breed==20 else (.01 if _breed==19 else -.004))
		x+=grain*cos(a)
	var muzzle:=z-maxf(0.,z-.325)*(.167 if _breed==20 else (.249 if _breed==19 else .081))
	return Vector3(s*x,rise*y,muzzle)

func _profile(jaw:Vector3,w:float,s:float,upper:bool) -> void:
	var last:=0
	var count:=(_SKULL.size()-1 if upper else 9)*4
	var bands:=21 if upper else 12
	for i in count+1:
		var k:=mini(i/4,count/4-1)
		var z:=lerpf(_SKULL[k][0],_SKULL[k+1][0],float(i-4*k)*.25)
		var first:=0
		for j in bands+1:
			var t:=float(j)/bands
			var p:=_cheek(w,s,z,t,upper)
			var along:=_cheek(w,s,z+.004,t,upper)-_cheek(w,s,z-.004,t,upper)
			var across:=_cheek(w,s,z,t+.014,upper)-_cheek(w,s,z,t-.014,upper)
			var n:=along.cross(across).normalized()*s
			if n.length_squared()<.2:n=Vector3.RIGHT*s
			var lip:=t if upper else 1.-t
			var horn:=smoothstep(.056,.335,z+lip*.089)
			var cut:=smoothstep(.86,1.,lip)
			var stain:=.5+.24*sin(142.*z+6.*t)+.19*sin(t*21.+41.*z+s)
			var col:=_skin.lerp(_back,.32).lerp(_edge.lerp(_BONE,.115+.106*stain),horn*(.53+.22*stain))
			col=col.lerp(_BONE,.223*cut).darkened(.098*stain+(.0 if upper else .17))
			if upper:
				var d:=Vector2((z-.172)/.077,(t-.636)/.149)
				col=col.darkened(.68*exp(-d.length_squared()))
			var idx:=point(jaw+p,n,Vector2(z+.4,t),col,8 if z>.087 else 0)
			if not j:first=idx
			elif i:
				tri(last+j-1,last+j,idx)
				tri(last+j-1,idx,idx-1)
		last=first
	# Shadow inside the undercut. Both strips turn in toward the palate.
	var row:=0
	var seam:=0
	for i in count+1:
		var k:=mini(i/4,count/4-1)
		var z:=lerpf(_SKULL[k][0],_SKULL[k+1][0],float(i-4*k)*.25)
		var edge:=_cheek(w,s,z,1. if upper else 0.,upper)
		var inward:=Vector3.DOWN if upper else Vector3.UP
		var idx:=point(jaw+edge,inward,Vector2(z,0),_INK,7)
		point(jaw+Vector3(0,edge.y,edge.z),inward,Vector2(z,1),_INK,7)
		if i:
			tri(row,row+1,idx+1)
			tri(row,idx+1,idx)
		row=idx
		if not upper:
			var top:=_cheek(w,s,z,1.,true)
			var across:=Vector3.RIGHT*s
			var join:=point(jaw+top,across,Vector2(z,0),_INK,7)
			point(jaw+edge,across,Vector2(z,1),_INK,7)
			if i:
				tri(seam,seam+1,join)
				tri(join,seam+1,join+1)
			seam=join
	# Turn the short end of each closed section into the mouth.
	var cap:=jaw+_cheek(w,s,.466 if upper else .397,.61,upper)
	cap.x=0.
	var cap_index:=point(cap,Vector3.BACK,Vector2(.5,.5),_skin.darkened(.44),8)
	for i in bands:tri(last+i,last+i+1,cap_index)
	tri(last+bands if upper else last,cap_index,row+1)

func _eyelids(jaw:Vector3,w:float,s:float) -> void:
	# Sink the orbit into the skull. The pigment of the iris is visible only
	# through the narrow opening between the two heavy folds of skin.
	var z:=.172
	var normal:=Vector3(s,.36,.51).normalized()
	var axis:=Vector3.BACK.slide(normal).normalized()
	var up:=(axis.cross(normal)*s).normalized()
	var bed:=jaw+_cheek(w,s,z,.636)+normal*.021
	var scale:=w*.98+.694
	var last:=0
	var radii:=[Vector3(.104,.054,.007),Vector3(.091,.046,.023),Vector3(.066,.035,.025),Vector3(.051,.029,.024),Vector3(.040,.019,.016),Vector3(.036,.015,.013),Vector3(.029,.013,.012),Vector3(.017,.012,.014),Vector3(.011,.011,.015),Vector3(.007,.008,.016)]
	var iris:=_BONE.lerp(_edge,.61).darkened(.23)
	var palette:=[_skin,_skin.lerp(_back,.23),_skin.lerp(_edge,.31),_skin.darkened(.36),_edge.lerp(_skin,.58),_INK,_INK,_edge.darkened(.21),iris,_INK]
	for j in radii.size():
		var r:Vector3=radii[j]
		var first:=0
		for i in 24:
			var a:=TAU*i/24.
			var x:=cos(a)
			var y:=sin(a)*(1.-.22*absf(x))
			if y>0. and j<6:y*=.81+.061*sin(15.*a)
			var relief:=.01*y-.015*x*x-.013 if j<2 else (.009*y-.007*x*x if j<5 else 0.)
			var p:=bed+scale*(axis*r.x*x+up*(r.y*y-r.x*x*.135)+normal*(r.z+relief))
			var n:=(normal+(.21 if j<3 else -.21)*(axis*x+up*y)).normalized()
			var c:Color=palette[j]
			var idx:=point(p,n,Vector2(.5+x*.43,.5+y*.43),c.darkened(.051*cos(i*1.72)+.073),7 if j>4 else 0)
			if not i:first=idx
		if j:
			for i in 24:
				var k:=(i+1)%24
				tri(last+i,last+k,first+i)
				tri(last+k,first+k,first+i)
		last=first
	var centre:=point(bed+normal*.017*scale,normal,Vector2(.5,.5),_INK,7)
	for i in 24:tri(last+i,last+(i+1)%24,centre)
	for j in 3:
		var arc:Array=[]
		for i in 6:
			var f:=i/5.
			var v:=_cheek(w,s,.022+.219*f,.678+.071*j+.093*sin(f*PI))
			arc.append(jaw+v+normal*.001)
		tube(arc,[.001,.005,.006,.003,.004,.001],_skin.lerp(_edge,.094*j),0,5)
	# Paired nares above the bill and grain along the growth direction.
	var nose:=jaw+_cheek(w,s,.364,.24)
	ball(nose,Vector3(.013,.007,.023),_INK,7,Vector3(.46,-.37*s,.33*s),12)
	for i in 16:
		var f:=i/16.
		var a:=.222+.172*f
		var p:=jaw+_cheek(w,s,a,.737+.114*sin(i*1.1))
		var q:=jaw+_cheek(w,s,a+.016,.931)
		tube([p,p.lerp(q,.51)+normal*.002,q],[.0005,.0029,.0006],_edge.lerp(_BONE,.083).darkened(.12+.166*sin(i*1.37)),8,4)

func _bucklers(jaw:Vector3,w:float,s:float) -> void:
	var snap:=_breed==20
	# Asymmetric postorbital scutes run back into the neck. The longest
	# belong to the obsidian animal and follow the break of the jaw.
	for j in 6:
		for i in 8:
			var z:=-.224+.062*i+.009*sin(j*6.37+i+s)
			var t:=.041+j*.151+.024*sin(i*3.8+j)
			if z>.067 and t>.34:continue
			var p:=jaw+_cheek(w,s,z,t)
			var n:=Vector3(s*sin(t*1.56),cos(t*1.56),z*1.74).normalized()
			var wear:=.51+.23*cos(i*2.71+j)+.21*sin(j*7.51+s)
			var tone:=_skin.lerp(_edge,wear*.329)
			var depth:=(.023 if snap else .012)+.019*wear
			_tile(p,n,Vector3.FORWARD,.047+.009*wear,.049+.015*wear,depth,tone,i*1.74+j*9.31+s)
			if (i==1 and j in [2,4,5]) or (i==3 and j==4 and snap):
				var end:=p+Vector3(s*(.021+.042*wear),.053-.009*j,-(.089+.12*wear)*(.94 if snap else (.47 if _breed==21 else .59)))
				tube([p,p.lerp(end,.36)+n*.012,end],[.039,.028,.002],tone.darkened(.08),8,7)
	# A healed cut runs obliquely from the cheekbone into the cutting edge.
	if (s<0.)!=(_breed==21):
		for j in 3:
			var line:Array=[]
			for i in 10:
				var f:=i/9.
				var z:=.058+.104*f+.004*sin(i*2.74)+.006*(j-1)
				var t:=.709+.286*f
				line.append(jaw+_cheek(w,s,z,t)+Vector3(s,.19,.16)*.005)
			var c:=_INK if j==1 else _skin.lerp(_BONE,.39)
			tube(line,[.001,.004,.003,.004,.005,.003,.004,.003,.003,.0004],c,0,5)


# The waterline has reached the horse-sized basalt plates. A fracture
# exposes a cold luminous lip under each broken outer mantle.
func _caldera() -> void:
	var vent:=Vector3(-.073,1.116,-1.082)
	var bore:=Color("#4f9098")
	for bank in 2:
		var count:=15 if bank==0 else 10
		for i in count:
			var a:=TAU*i/count+.213*bank
			var d:=Vector3(sin(a),0,cos(a))
			var flare:=.383 if bank==0 else .229
			var p:=vent+d*flare
			var h:=.441+.147*sin(a*2.7+.61)+.091*cos(i*19.4)+.097*bank
			if bank==0:h*=.57
			h-=.079*d.z
			var peak:=p+d*(.051+.047*sin(i*1.14))+Vector3.UP*h
			var tilt:=Vector3(.034*cos(i),.006,-.028*sin(i*7.4))
			var base:=p-Vector3.UP*.243
			var stone:=_back.lerp(_edge,.35+.23*sin(i*17.23))
			tube([base,p,peak-Vector3.UP*.058,peak+tilt],[.178,.135,.11,.086],stone,8,6)
			var vein:=peak-Vector3.UP*.057-d*.056
			tube([vein,vein+tilt+Vector3.UP*.035,peak+tilt-d*.053],[.019,.011,.004],bore,3,5)
	# A dark, sunken vent avoids a glowing flat cap.
	ball(vent+Vector3.UP*.238,Vector3(.258,.078,.254),_INK,8,Vector3.ZERO,18)
	ring(vent+Vector3.UP*.298,Vector3.UP,.122,.009,bore,4)
	for s:float in [-1.,1.]:
		for i in 8:
			var a:=-.978+i*.259
			var q:=Vector2(cos(a)*s,sin(a))*.797
			var foot:=_dome(q,-.085)
			var end:=foot+Vector3(s*(.161+.077*sin(4.3*i)),.111+.317*sin(PI*(i+.33)/8.),-.268)
			var facet:=_back.lerp(_edge,.24+.19*sin(i+s))
			tube([foot,end.lerp(foot,.38),end],[Vector2(.146,.159),Vector2(.139,.086),Vector2(.016,.029)],facet,8,6)
			var g:=foot+Vector3(.085*s,.101,.078)
			tube([g,foot.lerp(end,.53)+Vector3(.107*s,.031,.061),end-Vector3.UP*.03],[.011,.008,.001],bore,3,5)


func _limb(s:float,front:bool) -> void:
	var basalt:=_breed==20
	var web:=_breed==19 and front
	var dir:=1. if front else -1.
	var pivot:=Vector3(_width*.518*s,.656,.65 if front else -.747)
	var foot:=Vector3((_width*.78+(.17 if web else .0))*s,.152,(.986 if front else -1.04))
	var elbow:=Vector3(_width*.88*s,.40,pivot.z+dir*.023)
	part(("leg_l" if s<0. else "leg_r")+("f" if front else "b"),pivot)
	var power:=1.147 if basalt else (.912 if _breed==21 else 1.)
	tube([pivot,elbow.lerp(pivot,.38),elbow,foot+Vector3(0,.098,-.054*dir),foot],[.255*power,.238*power,.201*power,.197*power,.18*power],_skin,0,16)
	ball(foot,Vector3(.241*power,.152,.298),_skin,0,Vector3.ZERO,16)
	for j in 5:
		for i in 6:
			var t:=.32+.127*j
			var a:=-1.74+.591*i+.074*sin(j)
			var n:=Vector3(s*sin(a),.23,cos(a)*dir).normalized()
			var head:=pivot.lerp(elbow,t)
			var p:=head+n*(.217*power)
			_tile(p,n,Vector3.DOWN,.08,.102,.033,_skin.lerp(_edge,.26),a+j*6.2)
	for j in 4:
		for i in 4:
			var a:=-1.02+i*.66
			var n:=Vector3(sin(a)*s,.42,cos(a)*dir).normalized()
			var p:=elbow.lerp(foot,.22+j*.206)+n*.193*power
			_tile(p,n,Vector3.DOWN,.071,.089,.028,_skin.lerp(_edge,.24),a+j*6.2)
	for i in 4:
		var a:=(i-1.5)*.117
		var b:=foot+Vector3(a*s,-.011,.156*dir)
		var t:=b+Vector3(a*.31*s,-.12,(.197-.37*absf(a))*dir)
		ball(b,Vector3(.084,.106,.114),_edge.darkened(.24),8,Vector3.ZERO,10)
		tube([b,b.lerp(t,.61)+Vector3.UP*.037,t],[.065,.039,.004],_BONE.lerp(_edge,.62 if basalt else .28),8,8)
	# Graduated shingles fold with the arm. Feathered margins on the
	# reef turtle's leading limbs turn the foreleg into a broad paddle.
	for i in 5:
		for j in 3:
			var base:=elbow.lerp(foot,.175*i)
			var a:=(j-.83)*.6+.12*sin(2.2*i)
			var n:=Vector3(s*cos(a),.25,sin(a)*dir).normalized()
			var p:=base+n*(.162*power)
			var b:=p+Vector3(s*.078,-.063,-dir*.105)
			var tip:=p+Vector3(s*.092,-.132,-dir*(.182+.048*sin(i*.88+j)))
			blade(p,b+n*.046,tip,.106,_back.lerp(_edge,.29+.23*sin(2.1*i+j)),8,n)
	if web:
		for j in 6:
			var p:=elbow.lerp(foot,.133*j)+Vector3(.143*s,.063,.151-.059*j)
			var bend:=p+Vector3(s*.241,.006,-.08)
			blade(p,bend,p+Vector3(s*(.513-.042*j),-.109,-.429),.123,_edge,8)
			tube([p,bend,p+Vector3(s*(.482-.042*j),-.096,-.398)],[.018,.012,.003],_FOAM,8,6)
# A tapered, five-band shield fitted to a local surface, with a folded rim.
func _tile(p:Vector3,n:Vector3,run:Vector3,w:float,span:float,depth:float,pigment:Color,salt:float) -> void:
	var up:=n.normalized()
	var front:=run.slide(up).normalized()
	var cross_axis:=front.cross(up)
	var first:=0
	var old:=0
	var radii:=[1.,.959,.913,.787,.45]
	var raised:=[-.39,.12,.43,.306,.82]
	for j in 5:
		for i in 9:
			var turn:=i*TAU/9.
			var cut:=.97+.084*sin(salt+turn*3.)
			var x:=cos(turn)*cut*(1.-sin(turn)*.226)
			var z:=sin(turn)*cut
			var h:float=depth*(raised[j]-.47*absf(x)*radii[j]+.096*sin(4.9*i+salt))
			var v:Vector3=p+(cross_axis*w*x+front*span*z)*radii[j]+up*h
			var normal:=(up+(cross_axis*x+front*z)*(.68 if j<2 else .22)).normalized()
			var hue:=pigment.lerp(_edge,.38 if j==2 else .035).darkened(.32 if j==0 else .03*(i%3))
			var idx:=point(v,normal,Vector2(.5+x*.43,.5+z*.43),hue,8)
			if not i:first=idx
		if j:
			for i in 9:
				var k:=(i+1)%9
				tri(old+i,old+k,first+i)
				tri(old+k,first+k,first+i)
		old=first
	var top:=point(p+up*depth+front*span*.15,up,Vector2(.5,.53),pigment,8)
	for i in 9:tri(first+i,first+(i+1)%9,top)

func _weathering() -> void:
	# Fan corals grow from the older, trailing surfaces of the reef city.
	# The jade plates instead hold long, paired navigational marks.
	for s:float in [-1.,1.]:
		for i in 12:
			var a:=-1.18+.207*i
			var ray:=Vector2(s*cos(a),sin(a))
			if _breed==21:
				var line:Array=[]
				for j in 5:
					var f:=j/4.
					var angle:=a+.027*sin(f*PI)
					line.append(_dome(Vector2(s*cos(angle),sin(angle))*(.814-.336*f),.057-.008*cos(f*PI)))
				tube(line,[.003,.009,.006,.005,.001],_BRASS,2,5)
				continue
			if _breed==20:
				var q:=_dome(ray*.782,-.045)
				var main:=q+Vector3(.104*s,.073+.056*sin(i),-.13)
				var stone:=_edge.lerp(_back,.42)
				_tile(main,Vector3(.67*s,.71,.12),Vector3.FORWARD,.13,.197,.082,stone,float(i))
				continue
			var anchor:=_dome(ray*(.733+.055*sin(i*1.6+s)),.018)
			var coral:=_edge.lerp(_BONE,.29)
			for j in (2 if i%3 else 4):
				var root:=anchor+Vector3(.053*s*cos(j*2.4),.0,.049*sin(j*2.4))
				var r:=.025+.016*sin(i*2.9+j*2.1)
				var n:=Vector3(.46*s,.71,.22*sin(a)).normalized()
				var lip:=root+n*r*1.74
				tube([root-n*.044,lip],[.038,r],coral.darkened(.19),8,7)
				ring(lip,n,r,.005,coral,8)
				ball(lip+n*.001,Vector3(r*.77,.005,r*.83),_INK,0,Vector3(0,0,-.52*s),7)
			if i in [3,6,9]:
				var stalk:=anchor+Vector3(.046*s,.164+.043*sin(i*5.),-.115)
				tube([anchor,stalk,stalk+Vector3(.085*s,.145,-.113)],[.033,.017,.002],coral,8,7)
				for k in 6:
					var root:=anchor.lerp(stalk,.48+.13*k)
					var tip:=root+Vector3(.079*s*sin(k*2.4),.128-.035*cos(k),-.107+.08*cos(4.2*k))
					tube([root,root.lerp(tip,.53)+Vector3(.026*s,0.,.036),tip],[.012,.011,.002],coral,8,5)

func _stern() -> void:
	var root:=Vector3(0,.64,-1.075)
	part("tail",root)
	var end:=Vector3(.215,.237,-2.62 if _breed==20 else -2.175)
	var mid:=Vector3(.019,.465,-1.65)
	tube([root,mid.lerp(root,.39),mid,mid.lerp(end,.48)+Vector3(-.136,-.044,-.062),end],[.241,.183,.127,.067,.002],_skin,0,14)
	for i in 9:
		var t:=i/9.
		var p:=mid.lerp(end,t)+Vector3(-.127*sin(PI*t),.091*(1.-t),-.042*sin(PI*t))
		blade(p,p+Vector3(0,.097,-.119),p+Vector3(.006,.123*(1.-t),-.215),.078*(1.-t),_edge,8)
	if _breed==21:
		for s:float in [-1.,1.]:
			blade(mid,mid+Vector3(s*.183,.148,-.288),end+Vector3(.136*s,.086,-.338),.194,_TIDE,6)


# Five tidal wells. Each shaft is hollow, with flared bronze collars,
# open lancets and a pale mineral growing inside its cup.
func _reef_city() -> void:
	var wells: Array[Vector3] = [
		Vector3(-1.045, .986, .034), Vector3(-.914, .945, -.708),
		Vector3(-.251, .930, -1.287), Vector3(.538, .939, -1.133),
		Vector3(.896, 1.012, -.432)]
	var sizes: Array[Vector2] = [
		Vector2(.107,.468), Vector2(.198,1.061), Vector2(.128,.586),
		Vector2(.123,.487), Vector2(.183,.789)]
	var mouths: Array[int] = [3,5,4,3,5]
	for i in wells.size():
		_reef_well(wells[i], sizes[i], mouths[i], i)
		if i == 0: continue
		var a: Vector3 = wells[i-1]+Vector3.UP*(sizes[i-1].y*.46)
		var b: Vector3 = wells[i]+Vector3.UP*(sizes[i].y*.46)
		_reef_arcade(a,b,i)

func _reef_well(base: Vector3, size: Vector2, bays: int, seed: int) -> void:
	var basalt: Color = Color("#192e37")
	var sea: Color = Color("#356064")
	var bronze: Color = Color("#827557")
	var pearl: Color = Color("#aac2b8")
	var lean: Vector3 = Vector3(base.x*.247, 0., base.z*.127)*size.y
	var sides: int = bays*6
	# Radial distance, axial fraction. The last rows descend inside the bell.
	var shape: Array[Vector2] = [
		Vector2(1.32,-.082),Vector2(1.16,.135),Vector2(.86,.248),
		Vector2(.88,.306),Vector2(.998,.334),Vector2(.942,.367),
		Vector2(.797,.409),Vector2(.707,.576),Vector2(.798,.726),
		Vector2(.967,.774),Vector2(.945,.802),Vector2(.647,.842),
		Vector2(.342,.932),Vector2(.271,.956),Vector2(.19,.935),
		Vector2(.216,.898),Vector2(.574,.794),Vector2(.624,.726),
		Vector2(.563,.576),Vector2(.643,.409),Vector2(.438,.346),Vector2(.024,.324)]
	var grid: Array[int] = []
	for j in shape.size():
		var slope: Vector2 = shape[mini(j+1,shape.size()-1)]-shape[maxi(j-1,0)]
		for i in sides:
			var angle: float = TAU*float(i)/float(sides)+seed*1.739
			var ray: Vector3 = Vector3(cos(angle),0.,sin(angle))
			var arch: float = sin(PI*clampf((float(i%6)-1.)*.25,0.,1.))
			var fold: float = cos(angle*bays+.25*seed)
			var h: float = shape[j].y
			if j==7 or j==18: h+=.109*arch
			if j==6 or j==19: h-=.039*arch
			h+=.013*sin(angle*3.+seed)+.049*sin(angle+seed)*smoothstep(.77,1.,h)
			var width: float = shape[j].x*size.x*(1.+.066*fold+.041*sin(2.*angle+.7*seed))
			var pos: Vector3 = base+Vector3.UP*(size.y*h)+lean*(h*h)+ray*width
			var n: Vector3 = (ray*slope.y*size.y-Vector3.UP*(slope.x*size.x)).normalized()
			var trim: bool = j==4 or j==5 or j==9 or j==10 or j==13
			var tint: Color = basalt.lerp(sea,.36+.17*fold+.15*sin(angle*3.+h*6.))
			if j>14: tint=basalt.darkened(.28)
			if j==11 or j==12: tint=sea.lerp(pearl,.39+.26*fold)
			if trim: tint=bronze.lerp(sea,.23+.17*fold)
			grid.append(point(pos,n,Vector2(angle/TAU,h),tint,2 if trim else 8))
	for j in range(1,shape.size()):
		for i in sides:
			var k: int = (i+1)%sides
			var below: int = (j-1)*sides
			var above: int = j*sides
			if j==7 or j==18:
				if i%6>0 and i%6<5: continue
			tri(grid[below+i],grid[above+i],grid[above+k])
			tri(grid[below+i],grid[above+k],grid[below+k])
	# The vaulted heads and sills return into the inner wall.
	for j in [6,7]:
		for i in sides:
			if i%6==0 or i%6==5: continue
			var a: int = j*sides+i
			var b: int = (25-j)*sides+i
			tri(grid[a],grid[b],grid[b+1])
			tri(grid[a],grid[b+1],grid[a+1])
	for i in sides:
		if i%6!=1 and i%6!=5: continue
		tri(grid[6*sides+i],grid[7*sides+i],grid[18*sides+i])
		tri(grid[6*sides+i],grid[18*sides+i],grid[19*sides+i])
	var cup: Vector3 = base+Vector3.UP*(size.y*.345)+lean*.18
	tube([cup,cup+Vector3.UP*(size.y*.319)],[size.x*.203,size.x*.063],sea,8,7)
	var wick: Vector3 = cup+Vector3.UP*(size.y*.163)
	tube([wick,wick+Vector3.UP*(size.y*.127)],[size.x*.166,size.x*.106],Color("#68928b"),3,7)
	for i in bays:
		var phi: float = TAU*(float(i)+.5)/float(bays)+seed*1.739
		var out: Vector3 = Vector3(cos(phi),0.,sin(phi))
		var rim: Vector3 = base+lean*.619+Vector3.UP*(size.y*.785)
		var tip: Vector3 = base+lean*1.36+Vector3.UP*size.y*(1.051+.153*sin(phi+seed))
		blade(rim+out*size.x*.817,rim+out*size.x*1.319+Vector3.UP*size.y*.208,tip+out*size.x*.48,size.x*.147,pearl.lerp(sea,.46),8,out)

func _reef_arcade(a: Vector3,b: Vector3,seed: int) -> void:
	var outward: Vector3 = Vector3(a.x+b.x,0.,a.z+b.z).normalized()
	var stone: Color = Color("#376368")
	var copper: Color = Color("#84795d")
	var crown: Vector3 = (a+b)*.5+outward*.115+Vector3.UP*(.121+.029*sin(seed*2.7))
	tube([a,a.lerp(crown,.45)+Vector3.UP*.044,crown,b.lerp(crown,.45)+Vector3.UP*.044,b],[.047,.031,.023,.031,.047],stone,8,7)
	var foot: Vector3 = (a+b)*.5+outward*.031-Vector3.UP*.152
	tube([foot,foot.lerp(crown,.61)-outward*.018,crown],[.071,.024,.016],stone,8,7)
	for side: Vector3 in [a,b]:
		var root: Vector3 = foot.lerp(crown,.438)
		tube([root,root.lerp(side,.387)+Vector3.UP*.071,side],[.02,.013,.028],copper,2,6)


func _jade_astrolabe() -> void:
	# The meridian is split above the saddle. The turtle carries the
	# instrument low on its carapace, with a clear view through the centre.
	var bronze:=Color("#706b59")
	var pale:=Color("#89826f")
	var patina:=Color("#476d67")
	var nephrite:=Color("#103942")
	var shade:=Color("#0c212e")
	var nacre:=Color("#abc3bf")
	var c:=Vector3(0.,1.665,-1.13)
	var u:=Vector3(.817,.09,.121)
	var v:=Vector3(-.071,.598,-.119)
	var face:=u.cross(v).normalized()
	_jade_arc(c,u,v,120.,409.,.045,.027,nephrite,8,66)
	_jade_arc(c,u*1.044,v*1.058,120.,409.,.009,.013,bronze,2,66)
	_jade_arc(c,u*.957,v*.947,120.,409.,.007,.012,patina,2,66)
	# Bronze divisions stand proud on the aft face. Every sixth one
	# continues past the inner lip, ending in a worn bronze rivet.
	for j in 49:
		var a:=deg_to_rad(122.+5.93*j)
		var pos:=c+u*cos(a)+v*sin(a)-face*.027
		var tangent:=(v*cos(a)-u*sin(a)).normalized()
		var outward:=tangent.cross(face).normalized()
		var major:=j%6==0
		var reach:=.056 if major else (.028 if j%3==0 else .009)
		_jade_mark(pos,tangent,outward,face,reach,pale if major else bronze)
		if major and (j<18 or j>30):
			var pin:=pos-outward*.052
			tube([pin+face*.007,pin-face*.014],[.009,.008],patina,2,6)
	# Inclined ecliptic and a finer, almost horizontal latitude circle.
	var e:=Vector3(.04,1.56,-1.19)
	var f:=Vector3(.727,-.149,.128)
	var h:=Vector3(.12,.366,.099)
	_jade_arc(e,f,h,125.,377.,.021,.013,bronze,2,54)
	_jade_arc(e,f*.943,h*.907,132.,357.,.006,.008,patina,2,46)
	var equator:=Vector3(0.,1.41,-1.116)
	var east:=Vector3(.738,.108,.056)
	var pole:=Vector3(-.05,.146,-.226)
	_jade_arc(equator,east,pole,-23.,216.,.013,.009,pale,2,49)
	# A dark, pearl-edged lunar phase indicator fixed to the tilted ring.
	var t:=deg_to_rad(133.)
	var moon:=e+f*cos(t)+h*sin(t)
	ball(moon,Vector3(.092,.092,.032),shade,8,Vector3.ZERO,12)
	_jade_arc(moon,Vector3.RIGHT*.091,Vector3.UP*.091,0.,360.,.009,.012,bronze,2,30)
	_jade_arc(moon+Vector3(0.,0.,-.019),Vector3.RIGHT*.068,Vector3.UP*.068,106.,281.,.014,.012,nacre,3,18)
	# The sight is a narrow annulus with an upper and lower index.
	var sight:=c+u*.88*cos(deg_to_rad(403.))+v*.88*sin(deg_to_rad(403.))
	_jade_arc(sight,Vector3.RIGHT*.062,Vector3.UP*.062,0.,360.,.011,.019,pale,2,24)
	for s:float in [-1.,1.]:
		tube([sight+Vector3.UP*s*.061,sight+Vector3.UP*s*.017],[.011,.002],patina,2,6)
		# Splayed sockets tie both meridians into the rear scutes.
		var foot:=Vector3(.47*s,1.006,-.91)
		var bearing:=deg_to_rad(322. if s>0. else 215.)
		var brace:=c+u*cos(bearing)+v*sin(bearing)
		var bearing_e:=deg_to_rad(367. if s>0. else 217.)
		var bearing_q:=deg_to_rad(-23. if s>0. else 216.)
		var pivot:=e+f*cos(bearing_e)+h*sin(bearing_e)
		var hinge:=equator+east*cos(bearing_q)+pole*sin(bearing_q)
		tube([foot,foot+Vector3(.039*s,.137,-.022),brace],[.072,.053,.019],patina,2,7)
		tube([brace,hinge,pivot],[.019,.016,.011],bronze,2,6)
		ball(brace,Vector3(.049,.046,.048),bronze,2,Vector3.ZERO,8)

func _jade_mark(p:Vector3,tangent:Vector3,outward:Vector3,face:Vector3,reach:float,col:Color) -> void:
	var first:=0
	for i in 2:
		var at:=p+outward*(.026 if i==0 else -reach)
		for k in 4:
			var n:=tangent*cos(k*PI*.5)+face*sin(k*PI*.5)
			var ix:=point(at+n*(.006 if i==0 else .0035),n,Vector2(float(k)/4.,float(i)),col,2)
			if i==0 and k==0:first=ix
	for k in 4:
		var a:=first+k
		var b:=first+(k+1)%4
		tri(a,b,a+4)
		tri(b,b+4,a+4)
	tri(first,first+2,first+1)
	tri(first,first+3,first+2)
	tri(first+4,first+5,first+6)
	tri(first+4,first+6,first+7)

func _jade_arc(c:Vector3,u:Vector3,v:Vector3,start_deg:float,end_deg:float,w:float,d:float,col:Color,kind:int,steps:int) -> void:
	var face:=u.cross(v).normalized()
	var first:=0
	for j in steps+1:
		var t:=float(j)/float(steps)
		var a:=deg_to_rad(lerpf(start_deg,end_deg,t))
		var at:=c+u*cos(a)+v*sin(a)
		var outwards:=(v*cos(a)-u*sin(a)).cross(face).normalized()
		for k in 8:
			var angle:=TAU*float(k)/8.
			var side:=outwards*cos(angle)
			var depth:=face*sin(angle)
			var n:=(side*d+depth*w).normalized()
			var ix:=point(at+side*w+depth*d,n,Vector2(t,float(k)/8.),col,kind)
			if k==0:first=ix
		if j>0:
			for k in 8:
				var x:=first+k
				var y:=first+(k+1)%8
				tri(x-8,y-8,x)
				tri(y-8,y,x)
		if end_deg-start_deg<359.99 and (j==0 or j==steps):
			for k in range(1,7):
				if j==0:tri(first,first+k,first+k+1)
				else:tri(first,first+k+1,first+k)

