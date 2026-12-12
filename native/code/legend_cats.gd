extends "res://code/legend_form.gd"

# A low, sprung digitigrade gait for the cats, a longer planted palm for
# the bears. Each paw, its markings and its cuffs move as a single piece.
const _COATS := [
	# guard hair, underfur, mask, metal, light, signature pigment
	["23353e","788688","121b24","8b8b7b","63988d","406c70"],
	["1f2021","504b45","100f11","95613f","b78349","654131"],
	["98968b","d6cdb9","3a3532","896e4f","968ba1","555265"],
	["30444b","abbab1","101a23","ae7840","77bcae","3c736e"],
	["a9aca5","d9d3c4","3d4143","667377","5c978f","3b6865"],
	["4e3729","987858","291f19","976c3b","c18951","515b5c"],
	["2e241f","ab7245","181716","a17346","b68b53","436a70"],
]
const _INK := Color("#101222")
const _MILK := Color("#fff9e6")
const _FANG := Color("#e0d6b8")
var _breed:int
var _bear:bool
var _hair:Color
var _belly:Color
var _mask:Color
var _metal:Color
var _fire:Color
var _dye:Color
var _head:Vector3
var _bulk:float
var _breadth:float
var _snout:float
var _brow:float
var _skull:=PackedVector3Array()

func sculpt(id:int) -> void:
	_breed=id
	_bear=id>=9
	var palette:Array=_COATS[id-5]
	_hair=Color("#"+palette[0])
	_belly=Color("#"+palette[1])
	_mask=Color("#"+palette[2])
	_metal=Color("#"+palette[3])
	_fire=Color("#"+palette[4])
	_dye=Color("#"+palette[5])
	_bulk=[.95,1.,1.02,1.179,1.18,1.29,1.09][id-5]
	_breadth=[.281,.299,.322,.389,.312,.369,.348][id-5]
	_snout=[.468,.474,.451,.509,.626,.561,.519][id-5]
	_brow=[1.283,1.261,1.32,1.315,1.244,1.212,1.269][id-5]
	_head=Vector3(0,_brow,[1.422,1.451,1.369,1.434,1.479,1.389,1.316][id-5])
	_backbone()
	_mask_and_jowls()
	for s:float in [-1.,1.]:
		_ear_and_eye(s)
		_side(s)
		match id:
			5:_mist(s)
			6:_eclipse(s)
			7:_opal(s)
			8:_tiger_face(s)
			9:_aurora(s)
			10:_shrine(s)
			11:_reef(s)
	_chest()
	for s:float in [-1.,1.]:
		_leg(s,true)
		_leg(s,false)
	_brush()
	part("body")

func _backbone() -> void:
	var w:=_bulk
	var neck:=.256*w
	var first:int=_active.p.size()
	var rise:=.101 if _bear else .018
	# Radius at the saddle is independent of the shoulder build.
	tube([Vector3(0,1.01,-1.157),Vector3(0,1.02,-1.045),Vector3(0,1.01,-.832),
		Vector3(0,1.,-.602),Vector3(0,.993,-.312),Vector3(0,.958,-.089),
		Vector3(0,.966,.176),Vector3(0,.994,.414),Vector3(0,1.024,.667),
		Vector3(0,1.082+rise*.35,.87),Vector3(0,1.153+rise*.7,1.044),
		_head+Vector3(0,-.074,-.134),_head+Vector3(0,-.018,.027)],
		[Vector2(.025,.038),Vector2(.225,.216)*w,Vector2(.33,.344)*w,
		Vector2(.325,.322)*w,Vector2(.308,.313),Vector2(.329,.355),
		Vector2(.352,.383),Vector2(.373,.396)*w,Vector2(.369,.409)*w,
		Vector2(.335,.374)*w,Vector2(.282,.315)*w,Vector2(neck,neck*.98),Vector2(.199,.196)],_hair,1,24)
	if _breed==8:
		for s:float in [-1.,1.]:
			for j in 12:
				var row:=4.12+2.35*j
				_tiger_ribbon(first,24,s,row,.419*sin(j*2.7),false,false)
				if j%3!=0:_tiger_ribbon(first,24,s,row,.419*sin(j*2.7),false,true)
	var chin:=_head+Vector3(0,-.197,.088)
	tube([Vector3(0,.666,.293),Vector3(0,.636-rise,.6),Vector3(0,.68-rise,.895),
		Vector3(0,.84-rise*.31,1.127),chin,chin+Vector3(0,.04,.108)],
		[.008,Vector2(.137,.068),Vector2(.209,.1),Vector2(.212,.116),Vector2(.163,.088),.014],
		_belly.lerp(_hair,.41),1,14)
	if _breed==10:
		ball(Vector3(0,1.31,.581),Vector3(.456,.383,.483),_hair.lightened(.052),1,Vector3(-.15,0,0),20)
	if _breed==8:
		ball(Vector3(0,1.269,.834),Vector3(.399,.366,.461),_mask,1,Vector3(-.11,0,0),18)

func _mask_and_jowls() -> void:
	# The poll flattens behind the brow. The arches flare out below the
	# sockets and pull back sharply onto the flanks of the nasal bridge.
	var b:=_breadth
	var n:=_snout
	var rows:=[
		Vector4(-.328,-.071,.432,.379),Vector4(-.224,-.032,.767,.668),
		Vector4(-.099,-.012,.937,.782),Vector4(.013,-.009,.963,.749),
		Vector4(.121,-.029,.914,.695),Vector4(.192,-.055,.813,.603),
		Vector4(.254,-.079,.626,.491),Vector4(.67*n,-.093,.501,.414),
		Vector4(.82*n,-.107,.488,.376),Vector4(.937*n,-.119,.454,.31),
		Vector4(.986*n,-.117,.391,.242),Vector4(n,-.118,.163,.189),Vector4(n+.003,-.129,.003,.003)]
	var sides:=56
	var along:=(rows.size()-1)*5
	var grid:=PackedVector3Array()
	var dye:=PackedColorArray()
	for i in along+1:
		var j:=mini(i/5,rows.size()-2)
		var q:Vector4=rows[j].cubic_interpolate(rows[j+1],rows[maxi(j-1,0)],rows[mini(j+2,rows.size()-1)],i*.2-j)
		for k in sides+1:
			var a:=TAU*k/sides
			var x:=cos(a)
			var y:=sin(a)
			var arc:=absf(x)
			var jaw:=smoothstep(.0,.63,-y)
			var ridge:=exp(-pow((q.x-.135)/.135,2.))
			var socket:=exp(-pow((q.x-.219)/.069,2.)-pow((y-.493)/.277,2.))
			var pad:=smoothstep(.285,n*.834,q.x)
			var snarl:=exp(-pow((arc-.616)/.164,2.)-pow((q.x-.254)/.076,2.))
			var width:=b*q.z*(1.+.179*ridge*jaw-.146*socket-.061*snarl)
			var r:=.875-.278*pad
			var xx:=signf(x)*pow(arc,r)*width
			var yy:=q.y+signf(y)*pow(absf(y),.83-.213*pad)*b*q.w
			yy+=.021*ridge*(1.-arc)-.031*socket-.013*snarl
			if _bear:yy+=.024*(1.-arc)*smoothstep(.27,.466,q.x)
			var chin:=smoothstep(.102,.38,q.x)*smoothstep(.04,.794,-y)
			var silver:=.089*ridge+.057*jaw+.451*chin+pad*(.29 if _bear else .217)
			var tint:=_hair.lerp(_belly,silver).lerp(_mask,.66*socket+.32*snarl)
			# Hair changes direction along the bridge. Pigment lies within
			# the coat itself, leaving a soft mask and shadow under the arch.
			var bridge:=smoothstep(.102,.262,q.x)*smoothstep(.12,.77,y)
			var hollow:=exp(-pow((absf(xx)-.532*b)/.074,2.)-pow((yy-.026)/.054,2.)-pow((q.x-.225)/.147,2.))
			var fleck:=.5+.5*sin(56.*a+59.*q.x+1.6*cos(a*14.34+71.*q.x))
			var band:=pow(maxf(.0,cos(74.*q.x+4.*arc+1.11*sin(23.*xx))),4.)
			var forehead:=smoothstep(.39,.89,y)*smoothstep(.25,.42,arc)*(1.-smoothstep(.177,.298,q.x))
			tint=tint.lerp(_mask,minf(.91,.729*hollow+.28*bridge+forehead*band*(.19 if _bear else .56)))
			tint=tint.lerp(_belly,.073*fleck+.109*ridge*arc*(1.-hollow))
			# The two whisker pads are contours of the skull surface. Shadows
			# fall into a shallow fold just above the lower jaw.
			var lip_height:=yy+.209+.014*(1.-pad)
			var mouth:=exp(-pow(lip_height/.015,2.))*smoothstep(.206,.341,q.x)
			var cheek:=exp(-pow((yy+.163)/.053,2.))*pad
			xx+=signf(x)*(.018*cheek-.007*mouth)*arc
			yy-=.013*jaw*pad*arc
			tint=tint.lerp(_mask,.55*mouth).lerp(_hair,.293*cheek)
			yy+=bridge*(.011-.056*pad*(.68 if _bear else 1.))
			grid.append(_head+Vector3(xx,yy,q.x))
			dye.append(tint)
	var first:int=_active.idx.size()
	for i in along+1:
		for j in sides+1:
			var k:=i*(sides+1)+j
			var d:=grid[mini(along,i+1)*(sides+1)+j]-grid[maxi(0,i-1)*(sides+1)+j]
			var a:=grid[i*(sides+1)+(j+1)%sides]-grid[i*(sides+1)+(j+sides-1)%sides]
			var v:=point(grid[k],a.cross(d).normalized(),Vector2(j/float(sides),i/float(along)),dye[k],1)
			if i and j:
				tri(v-sides-2,v-sides-1,v)
				tri(v-sides-2,v,v-1)
	for i in range(first,_active.idx.size()):_skull.append(_active.p[_active.idx[i]])
	_crown_fur(grid,sides+1)
	# Lower jaw and lip trough stay behind the canines. The nose leather
	# is broad at the bridge, with a folded rim over each nostril.
	var h:=_head
	var m:=h+Vector3(0,-.116,n)
	tube([h+Vector3(0,-.111,-.051),h+Vector3(0,-.174,.134),h+Vector3(0,-.217,n*.635),
		m+Vector3(0,-.129,-.099),m+Vector3(0,-.126,-.043),m+Vector3(0,-.114,-.01)],
		[.074,Vector2(.628*b,.101),Vector2(.479*b,.07),Vector2(.366*b,.061),Vector2(.298*b,.049),.011],
		_belly.lerp(_hair,.732),1,19)
	_leather(m)
	for s:float in [-1.,1.]:
		for j in 17:
			var row:=floori(j/6.)
			var t:=(j%6+.247*sin(j*4.11))/5.
			var p:=_profile(b*s*(.221+.232*t-.022*row),-.186+.018*row-.018*t+.004*sin(3.41*j))
			var shade:=_hair.lerp(_belly,.239)
			ball(p,Vector3(.003,.002,.003),_mask.lerp(shade,.17),1,Vector3.ZERO,6)
			if _bear or j%2:continue
			var reach:=.204+.102*sin(2.4*j+s)
			tube([p,p+Vector3(.066*s,.008+.006*row,.034),p+Vector3(.145*s,-.014+.025*row,.02),
				p+Vector3(reach*s,-.066+.038*row-.063*t,-.051-.046*cos(3.1*j))],
				[.00154,.0012,.00077,.00015],shade.lerp(_hair,.24),1,5)

# The upper edge rolls back into the bridge. Both nostrils are depressed
# in the same wet leather rather than attached at the tip of the nose.
func _leather(m:Vector3)->void:
	var size:=.106 if _bear else .082
	var samples:=48
	for i in 25:
		var t:=i/24.
		for j in samples+1:
			var u:=j/24.-1.
			var a:=absf(u)
			var width:=size*(.16+.91*pow(maxf(.0001,sin(t*2.7)),.693))
			var y:=lerpf(-.062,.062 if _bear else .036,t)+(.023-.06*t)*a*a
			var slit:=exp(-pow((a-.592-.187*(t-.5))/.217,2.)-pow((t-.496-.224*a)/.158,2.))
			var stain:=.5+.5*sin(141.*u+118.*t+1.22*sin(42.*u))
			var z:=.024+.022*sin(PI*t)-.072*pow(t,6.)-.046*pow(a,3.)-.014*slit+.001*stain
			var p:=m+Vector3(u*width,y,z)
			var norm:=Vector3(1.34*u,.79*t-.22,1.)
			var ink:=Color("59646a").lerp(Color("1d242c"),.21*a+.41*stain)
			var v:=point(p,norm,Vector2(u,t),ink.lerp(Color("03070c"),smoothstep(.195,.645,slit)),8)
			if i and j:_cell(v,samples+1)
	tube([m+Vector3(0,-.049,.03),m+Vector3(0,-.063,.008),m+Vector3(0,-.093,-.012)],
		[.004,.003,.001],_INK,8,6)

# Short guard hairs follow the very same sections as the skull. The part
# opens over the eyes and divides into two fans on the sides of the head.
func _crown_fur(grid:PackedVector3Array,stride:int)->void:
	var lift:float=[.029,.018,.036,.039,.043,.073,.028][_breed-5]
	var length:float=[.116,.069,.089,.129,.143,.178,.081][_breed-5]
	for s:float in [-1.,1.]:
		for row in 9:
			for j in 18:
				var seed:=j*3.771+row*2.293+s*.7
				var u:=(j+.37+.29*cos(seed))/18.
				var f:=row/8.
				var angle:=14.-s*(u*(13.9-9.6*f*f))
				var section:=7.+f*20.+.74*sin(seed*.54)-3.4*u*f
				var k:=floori(section)*stride+floori(angle)
				var a:=grid[k].lerp(grid[k+1],fposmod(angle,1.))
				var b:=grid[k+stride].lerp(grid[k+stride+1],fposmod(angle,1.))
				var p:=a.lerp(b,fposmod(section,1.))
				var n:=Vector3(s*sin(u*1.47),cos(u*1.42),.59*f-.19).normalized()
				var wind:=Vector3(s*(.19+.38*u+.15*sin(seed)),-u*u*.86,-1.).normalized()
				var reach:=length*(.55+.47*u+.135*cos(seed*1.17))
				var h:=lift*(.64+.44*u+.19*cos(seed*.713))
				var tone:=_hair.lerp(_belly,.105+.078*cos(seed*1.31))
				match _breed:
					5: # Thin sea-green parting widening into smoke at the temples.
						tone=tone.lerp(_fire,.64*exp(-pow((u-.56+.31*f)/.084,2.)))
					6:
						tone=tone.lerp(_dye,.56*exp(-pow((f-.28-.32*u*u)/.087,2.)))
					7:
						var spot:=Vector2(u*4.,f*3.5+u*.44).posmod(1.)-Vector2.ONE*.5
						tone=tone.lerp(_mask,.84*(1.-smoothstep(.049,.18,absf(spot.length()-.26))))
					8:
						var slash:=sin(21.*f+4.4*u+.93*sin(6.7*u))
						tone=tone.lerp(_mask,smoothstep(.22,.91,slash)).lerp(_fire,.48*smoothstep(.89,.99,-slash))
					9:tone=tone.lerp(_dye,.22*u*u+.14*(1.-f))
					10:tone=tone.lerp(_mask,.61*pow(absf(sin(4.4*u+f)),3.))
					11:tone=tone.lerp(_belly,.66*exp(-pow((f-.67-.2*sin(PI*u))/.113,2.)))
				var crest:=p+wind*reach*.46+n*h
				var end:=p+wind*reach+n*h*.51
				_lock(p-n*.006,crest,end,n,.014+.005*u,tone)
				if j%3==row%3:
					_lock(p,crest+n*.004,end+wind*.018,n,.005,tone.lerp(_belly,.27))

func _ear_and_eye(s:float) -> void:
	var b:=_breadth
	var root:=_head+Vector3(s*b*.692,b*.443,-.139)
	var end:=root+Vector3(.114*s,.138 if _bear else .199,-.132)
	var u:=Vector3(.93*s,-.39,.16).normalized()
	var normal:=Vector3(s*.394,.173,.903).normalized()
	var middle:=root.lerp(end,.539)+Vector3(-.014*s,.022,0)
	for layer in 2:
		for i in 12:
			var t:=i/11.
			var crest:=root.lerp(middle,t).lerp(middle.lerp(end,t),t)
			var r:=(.107 if _bear else .119)*pow(maxf(.0001,1.-t*t),.421)*(.851+.183*sin(t*PI))
			for j in 13:
				var v:=j/6.-1.
				var cup:=.042*v*v-.024-.014*t
				var p:=crest+u*v*r+normal*(cup-.037*layer)
				var tint:=_mask.lerp(_hair,smoothstep(.22,.96,absf(v))*.759+.113*t) if layer==0 else _hair
				var k:=point(p,(normal*(1.-2.*layer)-u*v*.801).normalized(),Vector2(t,v),tint,1)
				if i and j:
					tri(k-14,k-13,k)
					tri(k-14,k,k-1)
	for d:float in [-1.,1.]:
		tube([root+u*.091*d-normal*.012,middle+u*.081*d-normal*.024,end+u*.047*d-Vector3.UP*.023-normal*.017,end-normal*.022],
			[.021,.014,.012,.007],_hair,1,8)
	for i in 8:
		var p:=root+u*(.068*sin(4.09*i))
		blade(p,p+normal*.028+Vector3.UP*.048,p+normal*.012+Vector3(s*.074,.05+.041*sin(i),-.044),
			.011,_belly.lerp(_hair,.686),1,normal)
	# Frayed helix, conch folds and a dark rim against the sky.
	var fringe:float=[.089,.061,.118,.053,.041,.067,.039][_breed-5]
	for j in 19:
		var t:=.23+.72*j/18.
		var p:=root.lerp(middle,t).lerp(middle.lerp(end,t),t)
		var reach:=fringe*(.47+.41*t+.18*cos(j*2.74+s))
		var rim:=p+u*(.096*sqrt(1.-t*t))
		var d:=Vector3(s*(.83-.5*t),.31+.46*t,-.55)
		_lock(rim-normal*.014,rim+d*reach*.73+normal*.007,rim+d*reach,normal,.012,_mask.lerp(_hair,.46+.32*sin(4.1*j)))
		var fold:=p-u*(.061*sqrt(1.-t*t))
		_lock(fold-normal*.016,fold+u*.022+normal*.013,fold+u*(.033+.016*cos(j*3.))+Vector3.UP*.019,normal,.008,_hair.lerp(_belly,.32+.14*cos(j)))
	_ruffs(s)
	_orbit(s)
	_cheek_fur(s)

func _ruffs(s:float)->void:
	# Long split feathers on the ghost, a thin swept ruff on the eclipse,
	# a snow leopard's round cheek, and broad black bars on the tiger.
	var flare:float=[.126,.074,.115,.173,.077,.124,.091][_breed-5]
	var length:float=[.25,.152,.182,.239,.237,.305,.178][_breed-5]
	for j in 14:
		var t:=j/13.
		var n:=Vector3(s,.36-.92*t,.39).normalized()
		var p:=_head+Vector3(s*_breadth*(.81+.143*sin(PI*t)),.104-.266*t,.071-.041*t)
		var arc:=sin(PI*t)
		var fall:=length*(.4+.84*t+.091*cos(j*2.7))
		var tip:=p+Vector3(s*flare*(.64+.63*arc),-fall,-.193-.047*cos(j*1.81))
		var mid:=p+Vector3(s*flare*(1.07+.38*arc),-.24*fall,-.028)
		var tint:=_hair.lerp(_belly,.14+.53*t)
		match _breed:
			5:
				tip+=Vector3(.06*s,.122,-.145)
				tint=tint.lerp(_fire,.5*arc)
			6:tint=_mask.lerp(_dye,.31*(1.-t))
			7:tint=_hair.lerp(_belly,.22+.62*arc)
			8:tint=tint.lerp(_mask,.87 if j%5 in [1,2] else .0)
			9:
				tip.x-=s*.084*t
				tint=_belly.lerp(_dye,.21*t)
			10:
				tip.z+=.196*t
				tint=tint.lerp(_mask,.45+.205*cos(2.84*j))
			11:tint=_mask.lerp(_belly,.89*pow(arc,5.))
		blade(p-n*.018,mid,tip,.045,tint,1,n)
		for k in 6:
			var drift:=Vector3(.008*s*cos(k*4.),(k-2.5)*.011,.023*sin(2.9*k+j))
			var tuft:=tint.lerp(_belly,.064+.057*sin(j*.81+k*4.))
			_lock(p+drift*.46,mid+drift+n*.017,tip+drift*1.41+Vector3.DOWN*.026,n,.009,tuft)
		if _breed==5 and j%4==0:blade(p,mid+n*.022,tip+Vector3.FORWARD*.136,.014,_fire,6,n)

func _orbit(s:float) -> void:
	var b:=_breadth
	var w:=.033 if _bear else .041
	var radius:=.018 if _bear else .022
	var x:=b*(.52 if _bear else .533)
	var y:=.038 if _bear else .029
	var col:=Color(["819e91","c6aa72","889d9c","80b1a2","78684d","926e46","a08753"][_breed-5])
	var upper:=[]
	var lower:=[]
	var brow:=[]
	var widths:=[]
	var radii:=[]
	var shade:=_hair.lerp(_mask,.443)
	# Iris fibres radiate across a convex lens in the hollow of the
	# orbital arch. The upper lid cuts through the top of the pupil.
	for i in 37:
		var t:=i/36.
		var arc:=pow(maxf(.0001,sin(PI*t)),.688)
		var xc:=x+(t-.5)*w*2.
		var yc:=y+(.011 if _bear else .018)*(t-.5)
		var up:=_profile(s*xc,yc+radius*arc*.829)
		var down:=_profile(s*xc,yc-radius*arc)
		var lid:=Vector3(.003*s,0,.006)
		upper.append(up+lid)
		lower.append(down+lid)
		widths.append(.002+.018*arc)
		radii.append(.001+.0048*arc)
		brow.append(up+Vector3(.004*s,.016+.006*t,.003))
		for j in 17:
			var v:=j/16.
			var p:=down.lerp(up,v)+lid+Vector3(.004*s,0,.008)*arc*sin(PI*v)
			var q:=Vector2((xc-x)*1.21+.002,p.y-_head.y-yc)/radius
			var r:=q.length()
			var a:=q.angle()
			var flash:=sin(27.*a+sin(7.*r)+3.*s)
			var iris:=col*(.773+.173*flash+.091*cos(14.*a+18.*r))
			var pupil:=Vector2(q.x*(1.089 if _bear else 1.24),q.y).length()
			var hue:=_INK.lerp(iris,smoothstep(.561,.662,pupil)*(1.-smoothstep(.88,1.12,r)))
			hue=hue.darkened(.431*v*v)
			var gleam:=exp(-pow(q.distance_to(Vector2(.328*s,.23))/.122,2.))
			hue=hue.lerp(Color("bcd3d5"),.837*gleam)
			hue.a=1.
			var normal:=Vector3(s*(.55+.33*q.x),.059+.52*q.y,1.).normalized()
			var k:=point(p,normal,Vector2(t,v),hue,4)
			if i and j:_cell(k,17)
	tube(upper,radii,_INK,8,7)
	tube(lower,radii,shade,1,7)
	tube(brow,widths,shade,1,9)
	var temple:=_head+Vector3(s*b*.932,.065,.044)
	var a:Vector3=brow[10]
	tube([brow[0],a+Vector3(0,.01,-.013),brow[25]+Vector3(s*.032,.02,-.029),
		temple+Vector3(-.031*s,.034,.027),temple+Vector3(-.051*s,.034,-.088)],
		[.003,.022,.035,.021,.004],_hair,1,11)
	for j in 13:
		var p:Vector3=lower[3+j*2]
		_lock(p,p+Vector3(.019*s,-.011,.006),p+Vector3(.053*s,-.024-.011*cos(j*3.),-.034),
			Vector3(.522*s,.15,.822),.008,shade.lerp(_belly,.34+.143*sin(j*2.7)))

func _cheek_fur(s:float) -> void:
	var b:=_breadth
	var accent:=_belly if _breed in [7,8,9] else _belly.lerp(_hair,.333)
	for j in 17:
		var t:=j/16.
		var near:=_head+Vector3(s*b*(.53+.073*sin(3.71*j)),.039-.209*t,.126-.038*t+.043*cos(2.7*j))
		var q:=near+Vector3((.136+.047*cos(2.89*j))*s,.004-.103*t+.023*sin(j),-.109)
		var end:=near+Vector3(s*(.138+.037*sin(PI*t)+.034*sin(j*4.29)),-.058-.141*t+.044*sin(j*4.2),-.193-.063*cos(2.21*j))
		var dye:=_hair.lerp(accent,.064+.601*t+.136*sin(j*1.41))
		blade(near,q,end,.041+.011*sin(1.84*j),dye,1,Vector3(s,.083,.46))
		for k in 3:
			var u:=(k-1.)*.019+.017*sin(3.14*j+4.41*k)
			var p:=near+Vector3(0,u,0)
			_lock(p,q+Vector3(.017*s,u,.013),end+Vector3(.024*s,u-.029,-.028),Vector3(s,.16,.47),.012,dye.darkened(.117+.114*cos(k*8.46+j)))

# Anchor the eyeliner and filigree directly on the sculpted muzzle.
func _profile(x:float,y:float) -> Vector3:
	var origin:=_head+Vector3(x,y,.76)
	for i in range(0,_skull.size(),3):
		var hit=Geometry3D.ray_intersects_triangle(origin,Vector3.FORWARD,_skull[i],_skull[i+1],_skull[i+2])
		if hit!=null and hit.z>_head.z:return hit
	return _head+Vector3(x,y,.136)

# Split strands share the base tone of the pelt. Slightly changing the
# length and parting at every row breaks the edge without a separate mesh.
func _lock(p:Vector3,c:Vector3,tip:Vector3,n:Vector3,r:float,tone:Color) -> void:
	var across:=(tip-p).cross(n).normalized()
	for i in 5:
		var u:=i*.25
		var m:=p.lerp(c,u).lerp(c.lerp(tip,u),u)
		var radius:=r*(.58+.46*sin(PI*u))*pow(maxf(.0001,1.-u),.83)
		for j in 3:
			var d:=j-1.
			var col:=tone.darkened(.094*d*d+.11*u)
			var k:=point(m+across*d*radius+n*(1.-d*d)*radius*.334,
				(n+across*.47*d).normalized(),Vector2(j*.5,u),col,1)
			if i and j:
				tri(k-4,k-3,k)
				tri(k-4,k,k-1)

func _side(s:float) -> void:
	var n:=Vector3(s,.206,.368).normalized()
	var count:=41 if _bear else 36
	for j in count:
		var t:=float(j)/(count-1)
		var arc:=sin(PI*t)
		var skip:=.5+.5*sin(j*4.71+.55*s+.821*cos(j*.991))
		var end_x:=.143+.11*arc+.016*sin(2.61*j)
		var p:=Vector3(s*end_x*_bulk,1.382-.523*t+.054*cos(j*2.7),1.122-.083*t+.162*sin(1.33*j))
		var c:=p+Vector3(s*(.162+.039*cos(1.45*j)),.018-.118*t+.053*cos(1.49*j),-.038-.096*skip)
		var end:=p+Vector3(s*(.147+.043*arc+.057*sin(4.2*j)),-.029-.234*t-.081*skip,-.182-.14*skip-.067*cos(2.593*j))
		var tint:=_hair.lerp(_belly,.087+.261*arc+.119*sin(j*2.345))
		blade(p,c,end,.033+.028*skip,tint,1,n)
		for k in 5:
			var u:=(k-2.)*.01
			var offset:=Vector3(.028*s,0,.033)
			var fiber:=Vector3(s*.038*sin(4.213*j+k),u+.038*cos(3.21*k+j),-.057-.074*sin(j*.91+1.93*k))
			_lock(p+Vector3(0,u,0),c+offset,end+fiber,n,.013,tint.lightened(.101*sin(j*.774+k)))
	# Shorter, swept guard hair along the underside of the neck.
	for j in 42:
		var t:=float(j)/41.
		var p:=Vector3(s*(.035+.215*t),.752+.038*cos(j*2.19),1.174-.144*t)
		var q:=p+Vector3(.038*s,-.103,.051)
		var tip:=p+Vector3(.066*s,-.189-.052*sin(j*4.),-.081-.036*cos(j))
		_lock(p,q,tip,Vector3(.366*s,0,.931),.019,_belly.lerp(_hair,.51+.224*sin(j*4.37)))
	var root:=Vector3(s*.104,1.405,.491)
	var clasp:=Vector3(s*.422*_bulk,1.097,.495)
	var sling:=Vector3(s*.296*_bulk,.807,1.07)
	var front:=Vector3(0,.782,1.221)
	tube([root,clasp+Vector3(-s*.033,.197,-.03),clasp,sling,front],
		[.045,.049,.043,.039,.037],_mask,7,10)
	tube([clasp+Vector3(s*.029,.166,.003),clasp+Vector3(s*.039,.009,.019),
		sling+Vector3(.022*s,.007,.033),Vector3(.155*s,.745,1.228),front+Vector3(0,0,.031)],[.014,.016,.012,.014,.014],_metal,2,7)
	var stud:=clasp+Vector3(.036*s,0,0)
	ball(stud,Vector3(.026,.06,.058),_metal,2)
	ball(stud+Vector3(s*.027,0,0),Vector3(.014,.032,.039),_mask,7,Vector3.ZERO,10)
	ring(stud+Vector3(s*.025,0,0),Vector3.RIGHT,.042,.006,_metal,2)

func _leg(s:float,fore:bool) -> void:
	var x:=(.269 if fore else .245)*_bulk
	var z:=.658 if fore else -.8
	var pivot:=Vector3(s*x,1.087,z)
	part(("leg_l" if s<0. else "leg_r")+("f" if fore else "b"),pivot)
	var knee:=Vector3(s*(x+.035),.633,z+(-.112 if fore else .188))
	var hock:=Vector3(s*(x+.041),.34,z+(.007 if fore else -.113))
	var foot:=Vector3(s*(x+.062),.107,z+(.126 if fore else -.012))
	var w:=_bulk*(1.105 if _bear else 1.)
	var r:=.221*w if fore else .233*w
	var tip:=pivot+Vector3(-s*.123,.247,.026)
	var palm:=foot+Vector3(0,.04,-.076)
	var first:int=_active.p.size()
	tube([tip,pivot+Vector3(0,.087,0),pivot,pivot.lerp(knee,.494),knee,
		knee.lerp(hock,.46),hock,palm,foot],
		[.049,r*.807,Vector2(.82*r,1.137*r),Vector2(.798*r,1.163*r),Vector2(.126,.154)*w,
		Vector2(.111,.126)*w,Vector2(.084,.106)*w,minf(.122,.104*w),minf(.084,.086*w)],_hair,1,16)
	var outside:=Vector3(s,.066,-.226).normalized()
	for j in 26:
		var t:=j*.04
		var p:=pivot+Vector3(s*r*(.479+.17*sin(PI*t)),.153-.461*t,(-.092 if fore else -.134)+.041*sin(j*3.1))
		var c:=p+Vector3(s*.052,-.043,-.084)
		var end:=p+Vector3(s*.03,-.104-.028*sin(j*4.2),-.106-.041*cos(3.7*j))
		var tint:=_hair.lerp(_belly,.091+.061*sin(j))
		_lock(p,c,end,outside,.023,tint)
		_lock(p,c+outside*.027,end+outside*.028+Vector3.DOWN*.039,outside,.012,tint.darkened(.108))
	if _breed==8:
		for j in 5:_tiger_ribbon(first,16,s,4.31+2.751*j,.366*sin(1.7*j),true,false)
		w*=1.108
	var coat:=_belly if _breed in [7,9] else _mask.lerp(_hair,.41)
	tube([foot+Vector3(0,.034,-.142*w),foot+Vector3(0,.003,-.079*w),foot,
		foot+Vector3(0,-.021,.096*w),foot+Vector3(0,-.045,.159*w)],
		[Vector2(.061*w,.059),Vector2(.097*w,.082),Vector2(.127*w,.082),
		Vector2(.148*w,.062),Vector2(.121*w,.035)],coat,1,14)
	var toes:=5 if _bear else 4
	for j in toes:
		var u:=float(j)-.5*(toes-1)
		var p:=foot+Vector3(u*(.074 if _breed==8 else .062)*w,-.037,.143*w-.025*absf(u))
		tube([p+Vector3(-.012*u,.013,-.089*w),p+Vector3(-.007*u,.009,-.026*w),p,
			p+Vector3(.008*u,-.011,.053*w),p+Vector3(.011*u,-.022,.083*w)],
			[Vector2(.029*w,.044),Vector2(.045*w,.068),Vector2(.041*w,.066),
			Vector2(.038*w,.053),Vector2(.021*w,.029)],coat.lerp(_hair,.096*absf(u)),1,10)
		if _breed!=8:
			tube([p+Vector3(0,.017,.05*w),p+Vector3(.011*u,.017,.089*w),
				p+Vector3(.016*u,-.019,.126*w),p+Vector3(.016*u,-.054,.143*w)],
				[.019,.017,.009,.001],_mask.lerp(_FANG,.236 if _bear else .395),8,7)
		for i in 4:
			var q:=p+Vector3(.018*(i-2),.061,-.017)
			_lock(q,q+Vector3(0,.008,.047),q+Vector3(.011*u,-.019,.079-.014*cos(i)),
				Vector3.UP,.012,coat.lightened(.111-.074*cos(i)))
	var axis:=knee.direction_to(hock)
	var cuff:=knee.lerp(hock,.68)
	var jewel:=cuff+Vector3(.113*w*s,0,0)
	if fore or _breed in [8,10]:
		for j in 2:
			ring(cuff+axis*(j*.039),axis,(.111-.004*j)*w,.012,_metal,2)
		gem(jewel+Vector3(0,.023,0),jewel+Vector3(s*.019,-.051,-.017),.029,_metal,2)
	if _breed==8:
		_tiger_cuff(s,fore,foot,axis,cuff,w)
		return
	for j in 3:
		var p:=pivot+Vector3(s*r*.793,.014-.087*j,.054)
		if _breed==7:
			_rosette(p,Vector3(s,0,.23),.045-.004*j,float(j))
		elif _breed in [5,6,8]:
			tube([p+Vector3(-s*.077,.067,.108),p+Vector3(s*.022,-.006,.011),
				p+Vector3(-.061*s,-.091,-.177)],[.003,.022,.001],_dye,6 if _breed==5 else 1,7)
		else:
			blade(p,p+Vector3(s*.063,-.074,-.1),p+Vector3(s*.01,-.233,-.212),
				.081,_hair.lerp(_belly,.16),1,Vector3(s,0,0))

func _brush() -> void:
	var p:=Vector3(0,1.076,-.998)
	part("tail",p)
	if _bear:
		ball(p+Vector3(0,.007,-.131),Vector3(.123,.14,.146)*_bulk,_hair,1)
		for j in 5:
			var a:=TAU*float(j)/5.
			var off:=Vector3(.084*cos(a),.084*sin(a),-.183)
			blade(p+off*.496,p+off,p+off+Vector3(.061*cos(a),-.107,-.13),
				.059,_hair.lerp(_belly,.17),1,Vector3(cos(a),sin(a),0))
		return
	if _breed==7:
		var pts:=[p,Vector3(.127,.909,-1.266),Vector3(.288,.562,-1.535),
			Vector3(.512,.34,-1.797),Vector3(.881,.394,-1.938),Vector3(1.026,.65,-1.847),
			Vector3(.936,.863,-1.72),Vector3(.789,.893,-1.698)]
		tube(pts,[.101,.113,.124,.143,.152,.151,.135,.071],_belly,1,16)
		for j in range(1,pts.size()-1):
			var axis:Vector3=pts[j-1].direction_to(pts[j+1])
			ring(pts[j],axis,.094+.009*minf(4.,j),.027,_mask,1)
		ball(pts.back(),Vector3(.104,.112,.104),_mask,1)
	elif _breed==8:
		_tiger_tail(p)
	else:
		var e:=Vector3(-.546,1.364,-2.208)
		var pts:=[p,Vector3(-.074,.96,-1.277),Vector3(-.23,.65,-1.564),
			Vector3(-.492,.525,-1.82),Vector3(-.711,.742,-2.059),Vector3(-.704,1.158,-2.164),e]
		tube(pts,[.093,.079,.064,.061,.071,.061,.036],_hair,1,14)
		ring(pts[5],pts[4].direction_to(e),.062,.012,_metal,2)
		if _breed==5:
			for j in 4:
				var from:Vector3=pts[4].lerp(pts[5],.218*j)
				var end:=e+Vector3(.066*j,.213+.106*sin(1.1*j),-.26-.083*j)
				blade(from,e+Vector3(.014*j,.086,-.041*j),end,.032,_dye.lerp(_fire,.099*j),6,Vector3(0,0,-1))
		else:
			var orb:=e+Vector3(.035,.06,0)
			ring(orb,Vector3(0,0,1),.093,.016,_metal,2)
			ball(orb,Vector3(.048,.048,.048),_fire,4,Vector3.ZERO,10)

# The veil parts along the brow, then flows back over both shoulders.
func _mist(s:float) -> void:
	for j in 6:
		var t:=j*.171
		var p:=_head+Vector3(s*(.087+.184*t),.201-.309*t,-.056)
		var c:=p+Vector3(s*(.211+.136*t),.365-.581*t,-.285)
		var end:=p+Vector3(s*(.132+.28*t),.153-.425*t+.118*sin(2.84*j),-.897+.271*t)
		blade(p,c,end,.049,_dye.lerp(_fire,.052*j),6,Vector3(s,.53,.42))
		tube([p,p.lerp(c,.5).lerp(c.lerp(end,.5),.5),end],[.003,.005,.001],_dye,6,5)
	for j in 5:
		var z:=.239-.19*j
		var x:=(.36-.04*sin(PI*j/4.))*s
		tube([Vector3(s*.207,1.235,z+.083),Vector3(x,1.079,z),
			Vector3(x,.972,z-.083),Vector3(x*.636,.776,z-.112)],[.001,.023,.014,.001],_dye,6,7)
		var p:=Vector3(.45*s,1.193-.051*j,-.852-.07*j)
		ball(p,Vector3(.013,.029,.013),_fire,4,Vector3(-.385,0,0),7)

func _eclipse(s:float) -> void:
	var ear:=_head+Vector3(.236*s,.18,-.155)
	tube([ear,ear+Vector3(.131*s,.14,-.095),ear+Vector3(.041*s,.37,-.157),
		ear+Vector3(-.166*s,.43,-.144)],[.044,.034,.018,.002],_metal,2,10)
	for j in 4:
		var p:=Vector3(.316*s,1.267-.082*j,.833)
		var end:=p+Vector3(s*(.216+.032*j),.134-.084*j,-.442)
		blade(p,p.lerp(end,.493)+Vector3(.134*s,.066,.038),end,.126,_mask,8,Vector3(s,0,.32))
		tube([p,p.lerp(end,.478)+Vector3(.078*s,.047,.018),end],[.012,.013,.001],_metal,2,6)
	if s<0.:return
	# A dark disc with a rim of light rises between the two horn tips.
	var sun:=_head+Vector3(0,.499,-.257)
	ball(sun,Vector3(.139,.139,.028),_INK,7,Vector3.ZERO,20)
	ring(sun,Vector3.BACK,.145,.012,_fire,4)
	ring(sun,Vector3.BACK,.181,.009,_metal,2)
	for j in 12:
		var a:=TAU*j/12.
		var dir:=Vector3(cos(a),sin(a),0)
		gem(sun+dir*.176,sun+dir*(.218 if j%3 else .283),.018,_metal,2)

func _rosette(p:Vector3,n:Vector3,r:float,phase:float) -> void:
	# Hand-broken arcs avoid perfect polka dots on the winter coat.
	var y:=Vector3.UP.slide(n.normalized()).normalized()
	var x:=n.cross(y).normalized()
	for j in 3:
		var a:=phase+2.0944*j
		var pts:=[]
		for i in 4:
			var u:=a+.466*i
			pts.append(p+(x*cos(u)*1.09+y*sin(u))*(r*(.83+.109*sin(4.*u+phase))))
		tube(pts,[.002,.316*r,.267*r,.002],_mask,1,5)

func _opal(s:float) -> void:
	for j in 7:
		var z:=.287-.152*j
		var w:=.317+.042*maxf(0.,1.-j*.333)+.021*maxf(0.,j*.5-2.)
		for k in 3:
			var a:=(k-1)*.434+.077*cos(2.1*j+k)
			var n:=Vector3(s*cos(a),sin(a),0)
			var p:=Vector3(w*n.x,.99+.33*n.y,z-.061*(k%2))
			_rosette(p,n,.041+.011*sin(1.7*j+k),j*.87+k)
	for j in 5:
		var p:=_profile(s*(.071+.026*j),.157-.017*j+.016*cos(j*4.74+s))
		ball(p,Vector3(.009,.005,.009),_mask.lerp(_hair,.451),1,Vector3(.49,s*.39,-.59*s),8)
	for j in 3:
		var p:=_head+Vector3(.225*s,.138-.041*j,-.115)
		var tip:=p+Vector3((.132+.062*j)*s,.251-.089*j,-.354-.039*j)
		gem(p,tip,.052,_dye.lerp(_fire,.33*j),3)
		ring(p.lerp(tip,.685),p.direction_to(tip),.051,.007,_metal,2)

# The bands trace the same sampled sections as the pelt. Each endpoint
# tapers independently, with fine forks over the scapula and haunch.
func _tiger_ribbon(start:int,sides:int,s:float,row:float,phase:float,limb:bool,fork:bool) -> void:
	var along:=17
	for layer in 2:
		var col:=_mask if layer==0 else _dye.lerp(_fire,.29+.154*sin(phase))
		var kind:=1 if layer==0 else 6
		for i in along+1:
			var u:=float(i)/along
			var t:=lerpf(.371,.811,u) if fork else u
			var angle:=0.
			var station:=row
			if limb:
				angle=(.0 if s>0. else PI)+s*lerpf(-1.392,1.352,t)
				station+=.981*sin(PI*t)+.456*sin(6.7*t+phase)
			else:
				angle=PI*.5-s*lerpf(.016,2.371+.227*cos(phase),t)
				station+=.671*sin(PI*t)+.492*sin(6.032*t+phase)-.229*t
			if fork:station-=u*.923
			var envelope:=pow(maxf(.0001,sin(PI*u)),.671)
			var radius:=(.406 if limb else .451)*envelope*(.873+.127*sin(4.*u+phase))
			if layer:radius*=.47
			if fork:radius*=.527
			var v:=fposmod(angle,TAU)*sides/TAU
			var j:=floori(v)
			for k in 5:
				var pos:=station+radius*(.5*k-1.)
				var ring_id:=floori(pos)
				var idx:=start+ring_id*(sides+1)+j
				var next:=idx+sides+1
				var a:Vector3=_active.p[idx].lerp(_active.p[idx+1],v-j)
				var b:Vector3=_active.p[next].lerp(_active.p[next+1],v-j)
				var n:Vector3=_active.n[idx].lerp(_active.n[idx+1],v-j)
				var m:Vector3=_active.n[next].lerp(_active.n[next+1],v-j)
				var normal:=n.lerp(m,pos-ring_id).normalized()
				var q:=a.lerp(b,pos-ring_id)+_center
				var lift:=.0026+.0022*layer+.0016*envelope*sin(PI*k/4.)
				var value:=col.lerp(_fire,.084*envelope if layer else 0.)
				var p:=point(q+normal*lift,normal,Vector2(k*.25,u),value,kind)
				if i and k:
					tri(p-6,p-5,p)
					tri(p-6,p,p-1)

func _tiger_tail(root:Vector3) -> void:
	var path:=[root,Vector3(-.052,1.021,-1.198),Vector3(-.136,.857,-1.374),
		Vector3(-.228,.702,-1.563),Vector3(-.304,.632,-1.776),Vector3(-.389,.661,-1.988),
		Vector3(-.471,.772,-2.163),Vector3(-.528,.948,-2.261),Vector3(-.539,1.128,-2.273),
		Vector3(-.488,1.267,-2.209),Vector3(-.365,1.338,-2.118)]
	var widths:=[.119,.097,.083,.074,.071,.071,.073,.074,.076,.073,.044]
	tube(path,widths,_hair,1,16)
	for i in range(1,10):
		var axis:Vector3=path[i-1].direction_to(path[i+1])
		ring(path[i],axis,widths[i]-.012,.019,_dye if i%2 else _fire,6)
		if i in [3,8]:
			ring(path[i]+axis*.036,axis,widths[i]-.004,.009,_metal,2)
	ball(path.back(),Vector3(.059,.061,.069),_belly,1)
	for i in 3:
		var p:Vector3=path.back()
		blade(p,p+Vector3(.147,.045+.079*i,-.058),p+Vector3(.264-.012*i,.048+.096*i,-.288-.074*i),
			.047,_fire.lerp(_hair,.224*i),6,Vector3(.24,0,-1))

func _tiger_cuff(s:float,fore:bool,foot:Vector3,axis:Vector3,cuff:Vector3,w:float) -> void:
	var n:=Vector3(s,0,0)
	var front:=Vector3.BACK.slide(axis).normalized()
	for i in 7:
		var t:=(i-3.)/3.
		var dir:=n*cos(t*1.436)+front*sin(t*1.436)
		var base:=cuff+dir*.112*w
		var point_up:=base-axis*(.089-.041*absf(t))+dir*.022
		gem(base,point_up,.031,_metal,2)
		if i%2==1:gem(base+dir*.019,point_up+dir*.012,.009,_mask,7)
	for j in 4:
		var t:=float(j)-1.5
		var q:=foot+Vector3(t*.074*w,-.037,.143*w-.025*absf(t))
		var start:=q+Vector3(-.003*t,.069,-.143)
		var end:=q+Vector3(.008*t,.054,.047)
		tube([start,start.lerp(end,.513)+Vector3(0,.034,0),end],
			[.009,.022 if fore else .017,.001],_belly,1,7)
		tube([q+Vector3(0,.048,.045*w),q+Vector3(0,.026,.097*w),
			q+Vector3(t*.008,-.038,.141*w)],[.024,.016,.001],_FANG,8,8)

func _tiger_face(s:float) -> void:
	var jaw:=_head+Vector3(.146*s,-.177,_snout-.069)
	tube([jaw,jaw+Vector3(.012*s,-.082,.041),jaw+Vector3(.028*s,-.21,.028),
		jaw+Vector3(.031*s,-.303,-.026),jaw+Vector3(.024*s,-.397,-.114)],
		[Vector2(.043,.061),Vector2(.041,.059),Vector2(.032,.049),Vector2(.018,.032),.002],_FANG,8,16)
	ring(jaw+Vector3(.013*s,-.064,.038),Vector3.UP,.051,.007,_metal,2)
	for j in 3:
		var a:=_head+Vector3(.181*s,.014-.057*j,.182)
		var c:=a+Vector3(.198*s,-.011,-.107)
		var tip:=a+Vector3(s*.273,-.09-.052*j,-.29)
		blade(a,c,tip,.037,_mask,1,Vector3(s,.3,.38))
		blade(a,c+Vector3(.021*s,0,.004),tip,.011,_dye,6,Vector3(s,.3,.38))
	# A broken line of gilding catches the light on the upper edge of the
	# collar. The two metal sprigs sit behind the whisker bed.
	for i in 5:
		var p:=Vector3(s*(.273+.111*sin(i*.671)),1.413-.124*i,.913)
		var tip:=p+Vector3(s*(.196+.017*i),.093-.06*i,-.353-.059*i)
		var arc:=p.lerp(tip,.43)+Vector3(.082*s,.041,-.027)
		blade(p,arc,tip,.079,_mask.lerp(_dye,.134),1,Vector3(s,.344,0))
		tube([p,arc.lerp(p,.5).lerp(arc.lerp(tip,.5),.5)+Vector3(s*.016,.012,0),tip],
			[.005,.009,.001],_metal,2,6)

func _aurora(s:float) -> void:
	for j in 8:
		var t:=j/7.
		var p:=Vector3(s*(.286+.149*t),1.348-.246*t,.768-.56*t)
		var tip:=p+Vector3(s*(.174+.091*t),.295+.283*sin(t*PI),-.256-.309*t)
		gem(p,tip,.087,_dye.lerp(_metal,t),3)
		gem(p.lerp(tip,.591),tip+Vector3(.011*s,.138,-.114),.041,_fire,6)
	for j in 3:
		var a:=_head+Vector3(.254*s,.087-.044*j,-.076)
		var c:=a+Vector3(.433*s,.429-.161*j,-.708)
		var end:=Vector3(s*(.593+.139*j),1.224+.133*j,-1.364-.162*j)
		blade(a,c,end,.092,_fire.lerp(_dye,j*.317),6,Vector3(s,0,.41))

func _shrine(s:float) -> void:
	# Braided cord carries the small folded banners, below the rider's shin.
	var end:=Vector3(.551*s,.936,.663)
	for j in 3:
		var points:=[]
		var radii:=[]
		for k in 12:
			var t:=k/11.
			var a:=j*TAU/3.+t*TAU*2.7
			var p:=end.lerp(Vector3(0,.746,1.227),t)
			p+=Vector3(s*(.146*sin(t*PI)+.019*cos(a)),.021*sin(a),.089*sin(t*PI)+.017*cos(a))
			points.append(p)
			radii.append(.019)
		tube(points,radii,_metal if j==1 else _dye,2 if j==1 else 7,7)
	for j in 5:
		var t:=(j+.474)/5.
		var p:=end.lerp(Vector3(0,.746,1.227),t)+Vector3(.146*s*sin(PI*t),0,.089*sin(PI*t))
		var v:=Vector3(.028*s,-.161-.051*(j%2),.019)
		tube([p,p+v*.49,p+v*.514+Vector3(.041*s,0,.019),p+v],[.029,.026,.026,.021],_FANG,5,4)
	for j in 6:
		var a:=j*.214
		var p:=Vector3(s*(.279+.104*sin(a)),1.533-.225*a,.646-.204*a)
		blade(p,p+Vector3(.182*s,.096,-.213),p+Vector3(.191*s,-.021,-.408),.118,_hair.lightened(.041*j),1,Vector3(s,.91,0))
	var mark:=_profile(.055*s,.176)
	tube([mark,_profile(.139*s,.133),_profile(.215*s,.119)],[.006,.023,.003],_dye,7,7)

func _reef(s:float) -> void:
	var start:=Vector3(.289*s,1.279,.815)
	var crown:=start+Vector3(.396*s,.525,-.229)
	tube([start,start+Vector3(.174*s,.116,-.143),start+Vector3(.235*s,.305,-.096),
		crown-Vector3.UP*.139,crown],[.081,.072,.054,.037,.021],_dye,8,11)
	for j in 5:
		var t:=(j+1.)/6.
		var p:=start.lerp(crown,t)+Vector3(.068*s,.028,-.038)
		var x:=s*(-.127 if j%2 else .158)
		var tip:=p+Vector3(x,.139+.045*sin(j*4.),-.109)
		tube([p,p+Vector3(.73*x,.037,-.031),tip],[.045,.033,.019],_dye.lerp(_belly,t*.438),8,9)
		var bud:=tip+Vector3(.03*s,.022,.03)
		ball(tip,Vector3(.026,.033,.026),_fire,3,Vector3.ZERO,8)
		tube([tip-Vector3(0,.042,-.021),bud,bud+Vector3(.008*s,.064,0)],[.019,.016,.009],_belly,8,7)
	var ear:=_head+Vector3(.367*s,.181,-.156)
	ring(ear,Vector3(s*.97,0,.25),.082,.011,_metal,2)
	for j in 3:
		var p:=ear+Vector3(0,-.071,.046*(j-1))
		gem(p,p+Vector3(.02*s,-.115+.043*absf(j-1),.01),.026,_dye,8)
	# The characteristic crescent of a sun bear, high across the breast.
	tube([Vector3(0,.856,1.224),Vector3(.153*s,.907,1.193),Vector3(.269*s,1.021,1.117),
		Vector3(.261*s,1.131,1.026)],[.056,.058,.044,.002],_belly,1,11)

func _chest() -> void:
	var p:=Vector3(0,.779,1.222)
	if _breed==10:
		var bell:=p+Vector3(0,-.173,.026)
		ring(p,Vector3.BACK,.063,.015,_metal,2)
		tube([p-Vector3.UP*.048,bell+Vector3.UP*.076,bell,bell-Vector3.UP*.036],
			[.042,.077,.102,.136],_metal,2,18)
		ring(bell-Vector3.UP*.037,Vector3.UP,.131,.012,_metal,2)
		ball(bell-Vector3.UP*.079,Vector3(.037,.042,.037),_fire,3)
	else:
		ring(p,Vector3.BACK,.054,.009,_metal,2)
		ball(p+Vector3(0,0,.017),Vector3(.042,.042,.019),_mask,7)
		gem(p-Vector3.UP*.049,p+Vector3(0,-.143,.021),.024,_metal,2)
		if _breed==11:
			for j in 12:
				var a:=j*TAU/12.
				var d:=Vector3(sin(a),cos(a),0)
				gem(p+d*.086,p+d*.156,.022,_metal,2)
