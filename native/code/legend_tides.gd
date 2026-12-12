extends "res://code/legend_form.gd"

# A migrating court. All four float clear of the stones, even at rest.
const INK:=Color("#0c1529")
const MILK:=Color("#eaf5e9")
const GILT:=Color("#968566")
const BRASS:=Color("#8d623b")
const STAR:=Color("#81f9e1")
const INDIGO:=Color("#242044")
const SUN:=Color("#b0d1b5")
var deep:Color
var mid:Color
var frost:Color
var light:Color
var breed:int

func sculpt(id:int) -> void:
	breed=id
	deep=[Color("#0e2031"),Color("#203439"),Color("#172334"),Color("#151e2f")][id-22]
	mid=[Color("#3b5863"),Color("#82795c"),Color("#325969"),Color("#354451")][id-22]
	frost=[Color("#89a39d"),Color("#8b9b93"),Color("#7fa4ad"),Color("#a29580")][id-22]
	light=[STAR,SUN,Color("#88c7ff"),Color("#9eaeb1")][id-22]
	if id==25:
		_spiral()
	else:
		_swimmer()
		for s:float in [-1.,1.]:
			_watch(s)
			_flipper(s)
		_fluke()
	part("body")

func _swimmer() -> void:
	var rows:Array
	match breed:
		22:rows=[[-1.67,.85,.138,.119],[-1.33,.87,.29,.232],[-.83,.919,.491,.379],[-.35,.93,.527,.42],[.0,.925,.515,.426],[.408,.96,.611,.505],[.89,.971,.633,.565],[1.36,.975,.52,.52],[1.655,.89,.34,.355],[1.826,.779,.181,.17],[1.847,.759,.011,.01]]
		23:rows=[[-1.36,1.,.084,.18],[-.899,.94,.228,.299],[-.53,.968,.337,.37],[-.114,.944,.407,.4],[.245,.967,.458,.439],[.678,.96,.464,.496],[1.044,1.02,.377,.394],[1.385,1.058,.253,.251],[1.561,1.064,.122,.106],[1.596,1.054,.02,.025]]
		_:rows=[[-1.84,1.,.107,.11],[-1.23,.99,.233,.237],[-.74,.945,.381,.36],[-.157,.946,.461,.403],[.36,.939,.472,.425],[.948,.93,.513,.421],[1.417,.93,.429,.293],[1.881,.939,.262,.181],[2.247,.992,.079,.062],[2.328,1.029,.005,.004]]
	var path:=[]
	var dims:=[]
	for row in rows:
		path.append(Vector3(0,row[1],row[0]))
		dims.append(Vector2(row[2],row[3]))
	_mantle(path,dims)
	if breed==22:
		# Ivory jaw and the bearers of the bell. Each little tongue swings
		# beneath its own brass dome, between two curved supporting wires.
		ball(Vector3(0,.655,1.195),Vector3(.442,.216,.639),frost.lerp(deep,.29),8,Vector3(-.12,0,0),32)
		for i in 21:
			var arc:=[]
			var a:=(i-10.)*.134
			for j in 13:
				var t:=.41+1.02*j/12.
				var pt:=Vector3(.448*sin(a)*cos(t),-.223*cos(a)*cos(t),.643*sin(t))
				arc.append(Vector3(0,.655,1.195)+pt.rotated(Vector3.RIGHT,-.12))
			tube(arc,[.002,.007,.008,.009,.009,.009,.008,.007,.006,.005,.004,.003,.001],deep.lerp(frost,.39+.05*sin(6.7*i)),8,6)
		blade(Vector3(0,1.197,-.715),Vector3(.074,1.961,-.65),Vector3(.16,2.1,-1.564),.286,mid,8,Vector3.RIGHT)
		for s:float in [-1.,1.]:
			ball(Vector3(.535*s,1.18,1.148),Vector3(.044,.075,.246),frost.lerp(deep,.29),8,Vector3(-.15,-s*.345,0),18)
			tube([Vector3(.311*s,.61,1.462),Vector3(.55*s,.608,.875),Vector3(.45*s,.668,-.529),Vector3(.2*s,.777,-1.35)],[.035,.112,.059,.013],frost,8)
			tube([Vector3(.399*s,1.325,.74),Vector3(.672*s,1.018,.739),Vector3(.593*s,.617,.843),Vector3(.272*s,.415,1.05),Vector3(0,.403,1.11)],[.021,.038,.03,.021,.022],GILT,2)
			for i in 4:
				var p:=Vector3(s*(.161+.117*i),.424+.025*i*i,1.105-.096*i)
				tube([p,p+Vector3.DOWN*.058],[.012,.013],BRASS,2,6)
				tube([p+Vector3.DOWN*.047,p+Vector3.DOWN*.074,p+Vector3.DOWN*.136],[.023,.047,.061],GILT,2,12)
				ball(p+Vector3.DOWN*.155,Vector3.ONE*.025,light,4,Vector3.ZERO,8)
			for j in 3:
				var a:=Vector3(s*(.121+.11*j),1.396-.031*j,1.298-.212*j)
				gem(a,a+Vector3(.091*s,.394-.049*j,-.29),.088,frost)
		# A broken comb sweeps back along the whale's crown.
		for i in 8:
			var a:=Vector3(0.,1.43+.021*sin(1.7*i),1.308-.089*i)
			var b:=a+Vector3(.03*sin(5.3*i),.134+.068*sin(2.49*i),-.171)
			var d:=b+Vector3(.033*cos(i*3.1),.043,-.182)
			tube([a,a.lerp(b,.6)+Vector3.UP*.021,b,d],[.047,.042,.019,.001],mid.lerp(frost,.13+.04*i),8,9)
	elif breed==23:
		# Offset rows follow the taper of the fish. The markings follow
		# the longitude and break up into small individual scales.
		for s:float in [-1.,1.]:
			for i in 16:
				var z:=-1.108+.131*i
				var j:=0
				while j<rows.size()-2 and z>rows[j+1][0]:j+=1
				var w:float=(z-path[j].z)/(path[j+1].z-path[j].z)
				var center:Vector3=path[j].lerp(path[j+1],w)
				var radii:Vector2=dims[j].lerp(dims[j+1],w)
				for k in 9:
					var f:=(k-4.+(i%2)*.48)*.268
					var n:=Vector3(s*cos(f),sin(f),0)
					var p:=center+Vector3(radii.x*n.x,radii.y*n.y,0.)
					var tide:=sin(8.*z-1.6*f)+.77*sin(f*3.1+z*2.7+s)
					var colour:Color=deep if tide>.4 else mid if tide>-.44 else frost
					var r:=.049+.106*radii.x
					blade(p+Vector3.BACK*.087-n*.04,p+n*.077,p+Vector3.FORWARD*.136+n*.006,r,colour,8,n)
			var snout:=Vector3(.11*s,1.063,1.529)
			for k in 2:
				tube([snout,snout+Vector3(.217*s,.015,.182),snout+Vector3(s*(.474+.157*k),-.22,.05),snout+Vector3(.58*s,-.219-.14*k,-.583),snout+Vector3(.702*s,-.091,-.893-.194*k)],[.022,.019,.016,.009,.002],GILT if k==0 else frost,2 if k==0 else 6,8)
			for k in 6:
				var a:=Vector3(s*(.071+.058*k),1.315-.017*k,1.22-.098*k)
				blade(a,a+Vector3(.061*s,.42,-.073),a+Vector3(.09*s,.485-.05*k,-.375),.074,GILT,2,Vector3.BACK)
				gem(a+Vector3.UP*.097,a+Vector3(.052*s,.387-.038*k,-.129),.05,light)
		ball(Vector3(0,1.036,1.562),Vector3(.079,.026,.037),INK,7)
		for s:float in [-1.,1.]:
			tube([Vector3(0,1.059,1.591),Vector3(.079*s,1.045,1.582),Vector3(.151*s,1.023,1.51),Vector3(.187*s,1.011,1.431)],[.012,.013,.012,.002],mid.lerp(frost,.58),8,9)
			for j in 4:
				var root:=Vector3(s*(.313+.022*j),1.191,1.124-.062*j)
				var edge:=root+Vector3(.108*s,-.133,-.068)
				var end:=root+Vector3(.004*s,-.391,-.176)
				tube([root,edge,edge.lerp(end,.48)+Vector3.RIGHT*s*.024,end],[.004,.029,.022,.002],mid.lerp(deep,.2+.123*j),8,10)
	else:
		blade(Vector3(0,1.18,-.744),Vector3(.034,2.122,-.705),Vector3(.015,2.19,-1.51),.347,mid,8,Vector3.RIGHT)
		for s:float in [-1.,1.]:
			# Slim swept, blade-shaped gills. Teeth sit on the jaw line,
			# decreasing independently toward the corner of the mouth.
			for i in 5:
				var p:=Vector3(s*(.478+.009*i),.912,.422+.084*i)
				blade(p+Vector3(0,-.157,-.099),p+Vector3(s*.078,.018,-.015),p+Vector3(0,.22,.036),.046,mid,8,Vector3.RIGHT*s)
				tube([p+Vector3(.024*s,-.109,-.062),p+Vector3(.041*s,.02,-.02),p+Vector3(0,.193,.023)],[.008,.016,.005],light,4,7)
			tube([Vector3(0,.758,1.936),Vector3(.235*s,.744,1.809),Vector3(.393*s,.778,1.364),Vector3(.433*s,.817,1.211)],[.029,.062,.035,.008],INK,7,9)
			for j in 12:
				var u:=float(j)/11.
				var p:=Vector3(s*(.043+.335*sin(1.429*u)),.797-.033*sin(u*PI),1.926-.576*u)
				gem(p,p+Vector3(.013*s,-.061-.024*sin(PI*u),-.026),.019,MILK,8)
			var brow:=Vector3(.28*s,1.101,1.54)
			for k in 4:
				var p:=brow+Vector3(.044*k*s,.013*k,-.184*k)
				blade(p,p+Vector3(.168*s,.316,-.206),p+Vector3(.271*s,.443-.04*k,-.702),.084,mid,3,Vector3.RIGHT*s)
				tube([p,p+Vector3(.177*s,.222,-.265),p+Vector3(.268*s,.438-.045*k,-.708)],[.022,.012,.002],GILT,2,7)
		for s:float in [-1.,1.]:
			var start:=Vector3(.121*s,1.198,1.481)
			for i in 5:
				var a:=start+Vector3(.053*s*i,.009*i,-.102*i)
				var b:=a+Vector3(s*.121,.153+.087*sin(i*1.6),-.24)
				blade(a,b,b+Vector3(.027*s,-.026,-.197),.076,deep.lerp(frost,.18+.118*i),8,Vector3(s,.41,.26))

# Pigment is embedded in the same loft as the muscles. A mottled tide line
# separates the dark saddle from the pale countershading under the chin.
func _mantle(path:Array,dims:Array)->void:
	const N:=72
	const D:=9
	var first:int=_active.p.size()
	var last:=path.size()-1
	for i in last*D+1:
		var j:=mini(i/D,last-1)
		var t:=i/float(D)-j
		var a:Vector3=path[j]
		var b:Vector3=path[j+1]
		var center:=a.cubic_interpolate(b,path[maxi(0,j-1)],path[mini(last,j+2)],t)
		var radii:Vector2=dims[j].lerp(dims[j+1],t)
		var z:=center.z
		var slope:Vector2=(dims[j+1]-dims[j])/maxf(.018,b.z-a.z)
		for k in N+1:
			var u:=float(k)/N
			var x:=cos(TAU*u)
			var y:=sin(TAU*u)
			var foam:=sin(13.*x+7.13*z+3.*sin(4.7*y-z))*.42+.33*cos(21.*z-19.*x)+.25*sin(34.15*x+43.*y+15.*z)
			var line:=.085*sin(z*4.3+1.63*x)+.129*foam
			var belly:=1.-smoothstep(-.65+line,-.24+line,y)
			var mantle:=.105+.14*foam+.243*smoothstep(-.27,.94,y)
			var dye:=deep.lerp(mid,clampf(mantle,.0,.76)).lerp(frost,belly*(.43+.13*foam))
			if breed==23:dye=dye.lerp(frost,.39+.124*foam)
			var salt:=smoothstep(.428,.789,foam)*smoothstep(.67,1.22,z)
			var normal:=Vector3(x/radii.x,y/radii.y,-(x*x*slope.x/radii.x+y*y*slope.y/radii.y)).normalized()
			var q:=center+Vector3(x*radii.x,y*radii.y,0.)
			var idx:=point(q+normal*salt*.003,normal,Vector2(u,float(i)/(last*D)),dye.lerp(frost,salt*.42),8)
			if k and i:_cell(idx,N+1)
	for s:float in [-1.,1.]:_rostrum(first,N+1,s)

# Scutes have an undercut lip, convex nacre and a raised central line.
# Fitting each tangent to the animal's loft keeps the scales against skin.
func _nacre(p:Vector3,n:Vector3,reach:Vector3,w:float,l:float,h:float,shade:Color,salt:float)->void:
	var axis:=reach.slide(n).normalized()
	var side:=axis.cross(n).normalized()
	for i in 8:
		var t:=i/7.
		var r:=w*(.117+.94*sin(PI*pow(t,.82)))*(.92+.07*cos(salt+t*TAU))
		for j in 7:
			var b:=(j-3.)/3.
			var curve:=1.-absf(b)
			var rise:=(.47+.53*curve)*sin(t*PI)+.37*t-.22
			var hollow:=.067*sin(19.*t-5.*absf(b)+salt)
			var normal:=(n+side*b*.42+axis*(t-.5)*.51).normalized()
			var pos:=p+axis*(t-.4)*l+side*b*r+n*h*(rise+hollow)
			var dye:=shade.lerp(frost,.23*curve+.14*rise).lerp(deep,.38*absf(b)+.21*(1.-t))
			if i==6:dye=dye.lerp(frost,.29)
			var v:=point(pos,normal,Vector2(t,j/6.),dye,8)
			if i and j:_cell(v,7)

func _rostrum(first:int,stride:int,s:float)->void:
	# Raised callosities on the whale, a fan of overlapping scales on the
	# koi, and a double line of hydrodynamic denticles on the long shark.
	var top:=18
	for row in (4 if breed!=23 else 5):
		var seam:=[]
		var gauge:=[]
		for j in 11:
			var spread:=row*3+2
			var section:=55+j*2
			var v:=Vector3.FORWARD
			var size:=.036
			match breed:
				22:
					section=54+j*2
					spread+=roundi(1.7*sin(j*.435))
				23:
					section=45+j*2+row%2
					spread+=roundi(j*.37)
					v+=Vector3(.32*s,-.41,0.)
					size=.032
				24:
					section=54+j*2
					spread=4+row*3-roundi(sin(j*.42))
					size=.021
			var k:=first+section*stride+top-int(s)*spread
			var p:Vector3=_active.p[k]
			var n:Vector3=_active.n[k]
			var salt:=j*3.47+row*4.77+s
			var tone:=mid.lerp(deep,.39+.26*sin(salt))
			if breed==22:
				var r:=size*(.84+.23*sin(salt))
				_nacre(p,n,v,r*1.14,r*2.7,r*1.21,tone,salt)
				if (j+row*2)%4==0:
					var a:=p+n*r*.87
					ring(a,n,r*.51,.005,frost,8)
					ball(a,Vector3.ONE*r*.25,light,3,Vector3.ZERO,7)
			elif breed==23:
				tone=mid.lerp(frost,.25+.21*cos(salt))
				if cos(.89*j+.61*row)>0.:tone=tone.lerp(BRASS,.64)
				_nacre(p,n,v,size,.104,.026,tone,salt)
			else:
				_nacre(p,n,v,size,.154,.032,tone,salt)
			seam.append(p+n*(.016 if breed==24 else .014))
			gauge.append(.001+.005*sin(PI*j/10.))
		if breed==24 and row in [1,3]:tube(seam,gauge,light.lerp(mid,.53),3,6)
	if breed==22:
		# Twin ivory feelers emerging from the heavy lower jaw. Fine
		# grooves spiral toward each tip with a subtle change in pitch.
		var p:=Vector3(.283*s,.682,1.568)
		var arc:=Vector3(.535*s,.551,1.956)
		var tip:=Vector3(.548*s,.902,2.161)
		for i in 27:
			var u:=i/26.
			var center:=p.lerp(arc,u).lerp(arc.lerp(tip,u),u)
			var tangent:=(arc-p).lerp(tip-arc,u).normalized()
			var side:=Vector3.RIGHT.slide(tangent).normalized()
			var r:=.091*pow(1.-u,.85)+.001
			for j in 17:
				var a:=j*TAU/16.
				var n:=side.rotated(tangent,a)
				var line:=cos(a*4.+u*11.)
				var tint:=mid.lerp(MILK,.23+.57*u+.088*line)
				var k:=point(center+n*r*(1.+.04*line),n,Vector2(u,j/16.),tint,8)
				if i and j:_cell(k,17)
	elif breed==23:
		for i in 9:
			var p:=Vector3(s*(.29+.016*i),1.019-.027*i,1.164-.037*i)
			var arc:=p+Vector3(s*.23,-.074,-.068)
			var end:=p+Vector3(s*(.37-.016*i),-.058-.027*i,-.37+.018*i)
			blade(p,arc,end,.041,mid.lerp(frost,.16+.061*i),5,Vector3(s,.53,.0))
			tube([p,p.lerp(arc,.5).lerp(arc.lerp(end,.5),.5),end],[.005,.009,.001],GILT,2,6)
	else:
		for i in 5:
			var p:=Vector3(.222*s,.893-.012*i,1.893-.036*i)
			var midp:=p+Vector3(.099*s,-.017,-.12)
			tube([p,midp,midp+Vector3(.073*s,.067,-.218)],[.001,.008,.001],deep.lerp(frost,.52-.068*i),8,6)

func _socket(p:Vector3,n:Vector3,r:float) -> void:
	var side:=n.cross(Vector3.UP).normalized()
	var vertical:=side.cross(n)
	var iris:=Color("#487067") if breed!=23 else Color("#996628")
	# The pupil sits behind the forward rim of a thick asymmetric orbit.
	ball(p,Vector3.ONE*r*1.12,INK,7,Vector3.ZERO,18)
	ball(p+n*r*.63,Vector3.ONE*r*.64,iris,3,Vector3.ZERO,16)
	ball(p+n*r*.978,Vector3.ONE*r*.394,INK,7)
	ball(p+n*r*1.281+vertical*r*.18-side*r*.08,Vector3.ONE*r*.08,MILK,4,Vector3.ZERO,8)
	for s:float in [-1.,1.]:
		var upper:=s>0.
		var arc:=[]
		var dims:=[]
		for i in 9:
			var u:float=(i-4.)/4.
			var ridge:=sin(i*PI/8.)
			var h:float=(.47 if upper else -.55)*ridge-.136*u*signf(n.x)
			arc.append(p+r*(side*u*1.45+n*(.286+.616*ridge)+vertical*h))
			dims.append(r*(.18+(.263 if upper else .09)*ridge))
		tube(arc,dims,deep if upper else mid.lerp(deep,.62),8,12)
		for j in 3:
			var wrinkle:=[]
			for i in 9:
				wrinkle.append(arc[i]+vertical*s*r*(.31+j*.21)-n*(.14+.09*j)*r)
			tube(wrinkle,[.0004,.002,.003,.004,.004,.003,.003,.002,.0004],mid.lerp(deep,.36+.17*j),8,6)

func _watch(s:float) -> void:
	var p:Vector3=[Vector3(.456*s,1.003,1.452),Vector3(.296*s,1.129,1.258),Vector3(.38*s,1.004,1.553)][breed-22]
	var n:=Vector3(s,.109,.46).normalized()
	_socket(p,n,.046 if breed!=24 else .036)
	# Brow shields sweep back to the operculum, leaving the tear duct open.
	for i in 5:
		var t:=i*.25
		var root:=p+Vector3(-.053*s,.019+.057*t,.047-.06*i)
		var arc:=root+Vector3(.162*s,.102+.045*t,-.127)
		var tip:=root+Vector3(.148*s,.188-.121*t,-.258-.038*i)
		blade(root,arc,tip,.05,mid.lerp(deep,.19*i),8,n)
		if i==1 or i==4:
			tube([root,root.lerp(arc,.58),root.lerp(arc,.5).lerp(arc.lerp(tip,.5),.5),tip],[.007,.012,.008,.001],BRASS,2,7)
	if breed==22:
		# Tapered lower lip and break between the rostrum and the cheek.
		var jaw:=[Vector3(.006*s,.776,1.846),Vector3(.203*s,.755,1.802),Vector3(.361*s,.739,1.61),Vector3(.472*s,.764,1.36),Vector3(.51*s,.815,1.2)]
		tube(jaw,[.009,.013,.017,.01,.001],INK,7,8)
		for i in 3:
			var cut:Vector3=Vector3(.559*s,1.002-.04*i,1.265-.073*i)
			tube([cut,cut+Vector3(.023*s,-.067,-.058),cut+Vector3(.038*s,-.096,-.17)],[.001,.005,.001],frost.lerp(deep,.54),8,6)
	# Map chipped, partially buried bony shields to the back instead of
	# distributing repeated jewels on a ring around the body.
	if breed!=23:
		for j in 3:
			for i in 10:
				var t:float=(i+.28*j)/10.
				var z:=-.413-1.071*t
				var x:=lerpf(.481 if breed==22 else .432,.178,t)*(1.-.086*j)
				var h:float=.967+.152*j*(1.-t*.71)-.069*t
				var a:=Vector3(x*s,h,z)
				var norm:=Vector3(s,.33+.38*j,-.31)
				var len0:=.252-.092*t+.033*cos(i*4.74+j)
				blade(a-norm*.091,a+norm*.089,a+Vector3(-.042*s,.048+.012*j,-len0),.089-.027*t,mid.lerp(deep,.54+.23*sin(i*1.21+j)),8,norm)
		for j in 8:
			var u:=float(j)/7.
			var h:=1.363-.179*u
			var root:=Vector3(.016*s,h-.123,-.48-.637*u)
			var point0:=root+Vector3(.032*s,.127+.522*u,-.164-.003*j*j)
			blade(root,point0,point0+Vector3(-.035*s,.091,-.173),.088-.026*u,mid.lerp(deep,.54),8,Vector3(s,.1,0))
			tube([root,root.lerp(point0,.74),point0],[.008,.016,.003],BRASS,2,7)

func _flipper(s:float) -> void:
	var origin:=Vector3(.371*s,.833,.468)
	part("wing_l" if s<0. else "wing_r",origin)
	if breed==23:
		for i in 14:
			var u:=i/13.
			var tip:=Vector3(s*(1.526-.673*u),.743+.228*sin(u*TAU),-.061-1.361*u)
			var midp:=origin.lerp(tip,.5)+Vector3(.216*s,-.411,.066)
			blade(origin,midp,tip,.11,mid.lerp(frost,u),5)
			tube([origin,origin.lerp(midp,.53),origin.lerp(midp,.5).lerp(midp.lerp(tip,.5),.5),tip],[.012,.01,.006,.003],GILT,2,6)
	else:
		var tip:=Vector3(s*(1.681 if breed==22 else 1.988),.288 if breed==22 else .694,-.678 if breed==22 else -.922)
		var center:=origin.lerp(tip,.48)+Vector3(.079*s,-.217,.063)
		tube([origin,center,tip.lerp(center,.26),tip],[Vector2(.186,.129),Vector2(.306,.074),Vector2(.192,.055),Vector2(.014,.007)],deep,8,20)
		for i in 4:
			var u:=i/4.
			blade(origin,center+Vector3(.044*s,.129,-.328*u),tip+Vector3(-.328*s*u,.054,-.082*u),.109 if i else .067,mid if i else frost,8 if i else 6)
	part("body")

func _fluke() -> void:
	var root:Vector3=[Vector3(0,.85,-1.657),Vector3(0,1.,-1.345),Vector3(0,1.,-1.82)][breed-22]
	part("tail",root)
	var stem:=root+Vector3(.147,-.028,-.456)
	tube([root+Vector3.BACK*.22,root,stem],[.095,.148,.085],mid,8,16)
	for s:float in [-1.,1.]:
		if breed==23:
			for i in 14:
				var u:=i/13.
				var p:=stem+Vector3(.347*s*sin(u*4.),s*(.99-.901*u)*(.72 if s<0. else 1.),-1.25+.607*u)
				blade(stem,stem+Vector3(.282*s,.742*s*(1.-u)*(.72 if s<0. else 1.),-.311),p,.122,mid.lerp(frost,u),5,Vector3.RIGHT)
				blade(stem,stem+Vector3(.282*s,.742*s*(1.-u)*(.72 if s<0. else 1.),-.311),p+Vector3(.013,.036,0.),.026,GILT,2,Vector3.RIGHT)
		elif breed==24:
			var end:=stem+Vector3(.12,s*(.971+.262*s),-.634-.257*s)
			blade(stem,stem+Vector3(.07,.572*s,-.129),end,.293,mid,8,Vector3.RIGHT)
			blade(stem,stem+Vector3(.068,.611*s,-.072),end+Vector3.UP*.045,.052,light,6,Vector3.RIGHT)
		else:
			var end:=stem+Vector3(1.193*s,.161,-.82)
			blade(stem,stem+Vector3(.555*s,.107,.009),end,.42,deep,8)
			blade(stem,stem+Vector3(.54*s,.219,-.097),end,.124,frost,8)
			blade(stem,stem+Vector3(.476*s,.185,-.237),end+Vector3(-.357*s,-.074,-.25),.074,light,6)

func _spiral() -> void:
	# Two nested logarithmic whorls on either face of a porcelain shell.
	ball(Vector3(0,.847,-.223),Vector3(.667,.547,.974),deep,8,Vector3.ZERO,32)
	ball(Vector3(0,.847,.794),Vector3(.497,.367,.454),mid,8,Vector3.ZERO,26)
	for s:float in [-1.,1.]:
		var origin:=Vector3(.703*s,.88,-.25)
		var path:=[]
		var radii:=[]
		for j in 82:
			var t:=float(j)/81.
			var a:=t*TAU*1.85
			var r:=.067*exp(2.222*t)
			var p:=origin+Vector3(-s*.086*t,sin(a)*r*.762,cos(a)*r*1.267)
			path.append(p)
			radii.append(r*.224)
			if j%3==0:
				var n:=Vector3(.8*s,.51*sin(a),.51*cos(a)).normalized()
				gem(p,p+n*r*.334,r*.088,BRASS if j%2 else mid,2 if j%2 else 8)
		tube(path,radii,frost,8,12)
		ring(origin,Vector3.RIGHT,.084,.013,BRASS)
		gem(origin,origin+Vector3(s*.096,0,0),.056,STAR)
		var eye:=Vector3(.386*s,.918,1.045)
		_socket(eye,Vector3(s,.04,.84).normalized(),.053)
		_hood(s)
		for i in 18:
			var t:=float(i)/17.
			var a:=Vector3(s*.026,.823+.142*t,1.192-.098*t)
			var b:=a+Vector3(s*(.153+.11*t),.051+.047*t,-.041)
			var end:=Vector3(s*(.416+.091*t),.743+.504*t,.896-.293*t)
			blade(a,b,end,.021+.015*t,deep.lerp(frost,.171+.108*sin(i*1.73)),8,Vector3(s*.41,.37,1.))
		for j in 36:
			var a:=TAU*j/36.+.086*sin(j*2.7)
			var base:=Vector3(.49*s,.847+.31*sin(a),-.223+.544*cos(a))
			var tip:=base+Vector3(-.212*s,.167*sin(a+.144),.329*cos(a+.144))
			var bow:=base.lerp(tip,.43)+Vector3(s*.092,.029*sin(a),.057*cos(a))
			tube([base,bow,tip],[.007,.014+.005*sin(j*3.41),.002],mid.lerp(frost,.157+.083*sin(1.77*j)),8,7)
		for j in 6:
			var t:=j/5.
			var p:=Vector3(s*(.03+.292*t),1.112,.913-.098*t)
			blade(p,p+Vector3(.166*s,.557,.028),p+Vector3(s*(.089+.411*t),.78-.381*t,-.374),.074,frost,8,Vector3.BACK)
			gem(p+Vector3.UP*.122,p+Vector3(.196*s,.619-.263*t,-.19),.076,light)
		part("wing_l" if s<0. else "wing_r",Vector3(.278*s,.7,.87))
		# The first curl opens into a fan. Suckers follow the arm itself
		# through the bend, including its out-of-plane twist.
		for j in 10:
			var t:=j/9.
			var p:=Vector3(.254*s,.573+.273*t,.831+.071*t)
			var phase:=j*2.72+.48*s
			var end:=Vector3(s*(1.45-.516*t+.243*sin(phase)),.46+.242*sin(j*2.71),-1.16-1.087*t+.28*sin(3.2*j))
			var q:=[p,p+Vector3((.135+.093*t)*s,-.035-.136*t,.416+.131*sin(phase)),
					Vector3(s*(.674+.531*t),.285+.032*j+.128*sin(phase),.692+.126*cos(phase)),
					Vector3((1.17+.236*sin(j*1.68))*s,.346+.027*j+.139*cos(phase),-.127-.38*t),
					end+Vector3(.381*s*cos(j),.126*sin(j),.546),end]
			var width:=.73+.281*cos(phase*1.71)
			var shade:=mid.lerp(frost,.223+.23*cos(phase))
			tube(q,[.052*width,.058*width,.042*width,.038*width,.013*width,.001],shade,6 if j%3==0 else 8,12)
			if width<.65:continue
			for i in 16:
				var u:=i/8.
				var k:=1+floori(u)
				var a:Vector3=q[k]
				var center:=a.cubic_interpolate(q[k+1],q[k-1],q[k+2],u-floorf(u))
				var axis:Vector3=a.direction_to(q[k+1])
				var out:=Vector3(s*cos(u*1.39),-.792,.59).slide(axis).normalized()
				var r:=.018*width*(1.-.196*u)
				var edge:=center+out*width*(.054-.008*u)
				ball(edge,Vector3.ONE*r,mid.lerp(frost,.64),8,Vector3.ZERO,8)
				ball(edge+out*r*.674,Vector3.ONE*r*.583,deep,8,Vector3.ZERO,6)
		part("body")

func _hood(s:float)->void:
	# The nautilus carries an overlapping porcelain hood above the eyes.
	# A flared siphon below the cheek has an actual recessed opening.
	var core:=Vector3(0,.847,.794)
	for i in 10:
		var a:=i*.103+.054
		for j in 6:
			var b:=.21+.171*j+i%2*.063
			var n:=Vector3(s*sin(a),cos(a)*cos(b),cos(a)*sin(b))
			var p:=core+n*Vector3(.497,.367,.454)
			var radial:=Vector3(0,-sin(b),cos(b))
			_nacre(p,n,radial,.039,.127,.053,mid.lerp(frost,.28+.21*sin(i*.78+j*1.13)),i*1.81+j)
	var base:=Vector3(s*.31,.731,.954)
	var turn:=base+Vector3(.144*s,-.089,.09)
	var end:=turn+Vector3(.069*s,.017,.123)
	var axis:=(end-turn).normalized()
	tube([base,turn,end-axis*.031,end,end-axis*.03],[.075,.054,.061,.084,.056],mid,8,18)
	ring(end,axis,.076,.011,frost,8)
	ball(end-axis*.061,Vector3.ONE*.059,deep,8,Vector3.ZERO,12)
	for k in 6:
		var dir:=Vector3.UP.slide(axis).normalized().rotated(axis,TAU*k/6.)
		tube([turn+dir*.049,end+dir*.081,end+dir*.064+axis*.008],[.004,.008,.001],frost,8,6)



