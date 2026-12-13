extends "res://code/legend_form.gd"

# Cathedral Ray. A pelagic mantle with nacre countershading, tapered
# cephalic rolls and two vaulted rose windows cut into the pectoral fins.
const INK := Color("0d192e")
const DEEP := Color("172e45")
const SEA := Color("2f7178")
const FOAM := Color("a9c8b7")
const SILVER := Color("c8dac8")
const NACRE := Color("f5e5bb")
const BRASS := Color("c79857")
const VERDIGRIS := Color("407376")
const GLOW := Color("78f1da")
const LEAD := Color("283545")
const LAPIS := Color("395eae")
const IRIS := Color("7061ab")
const AQUA := Color("30bebb")
const ICE := Color("81cdee")
const HONEY := Color("ebb65a")
const JADE := Color("279681")
const PROFILE := [
	Vector4(-1.32,.904,.018,.016),Vector4(-1.14,.912,.211,.116),
	Vector4(-.91,.939,.396,.193),Vector4(-.55,.951,.589,.258),
	Vector4(-.11,.962,.656,.311),Vector4(.27,.96,.734,.316),
	Vector4(.65,.94,.768,.302),Vector4(.93,.938,.715,.256),
	Vector4(1.165,.941,.631,.215),Vector4(1.324,.937,.492,.159),
	Vector4(1.396,.918,.313,.098),Vector4(1.418,.914,.058,.021)
]
const ROSE := Vector2(.43,.5)
const FRAME := Vector2(.245,.43)
const CUTS := 32
var _sign := 1.0

func sculpt(id:int) -> void:
	assert(id==33)
	_mantle()
	_mouth()
	for s:float in [-1.,1.]:
		_sign=s
		part("body")
		_cephalic()
		_watch()
		_branchiae()
		_livery()
		_pectoral()
	_whip()
	part("body")

# Each anatomical section is a relaxed ellipse. The high dorsal keel sits
# inside the existing silk saddle without moving its rider socket.
func _profile(t:float) -> Vector4:
	var k:=clampi(floori(t),0,PROFILE.size()-2)
	var row:Vector4=PROFILE[k]
	return row.cubic_interpolate(PROFILE[k+1],PROFILE[maxi(k-1,0)],PROFILE[mini(k+2,PROFILE.size()-1)],clampf(t-k,0.,1.))

func _skin(t:float,a:float) -> Vector3:
	var h:=_profile(t)
	var d:=cos(a)
	var y:=h.y+h.w*d
	y+=.026*pow(maxf(0.,d),12.)*smoothstep(.0,1.8,t)*(1.-smoothstep(7.,10.,t))
	return Vector3(h.z*sin(a),y,h.x)

func _mantle() -> void:
	const N:=40
	const STEPS:=33
	for i in STEPS+1:
		var t:=i/3.
		var aft:=_profile(maxf(0.,t-.04))
		var fore:=_profile(minf(11.,t+.04))
		var section:=_profile(t)
		for j in N+1:
			var a:=TAU*j/N
			var x:=sin(a)
			var y:=cos(a)
			var p:=_skin(t,a)
			var dz:=maxf(.0001,fore.x-aft.x)
			var along:=Vector3(x*(fore.z-aft.z),fore.y-aft.y+y*(fore.w-aft.w),dz)
			var n:=along.cross(Vector3(section.z*y,-section.w*x,0)).normalized()
			var cloud:=.23*sin(9.*p.x+5.4*p.z)+.31*cos(12.*p.z+sin(18.*p.x))+.23*sin(27.*p.x-17.*p.z)
			var freeboard:=.08*sin(p.z*7.-p.x*4.)+.126*cloud
			var hue:=DEEP.lerp(SEA,.19+.22*cloud+.29*absf(x))
			hue=hue.lerp(FOAM,.89*(1.-smoothstep(-.47+freeboard,-.19+freeboard,y)))
			var streak:=smoothstep(.17,.61,y)*smoothstep(.46,.79,absf(x))*(.2+.22*cos(t*2.7+x*3.1))
			hue=hue.lerp(SILVER,streak)
			var k:=point(p,n,Vector2(j/float(N),i/float(STEPS)),hue,8)
			if i and j:_cell(k,N+1)
	for j in range(1,N-1):
		tri(0,j+1,j)
		var base:=STEPS*(N+1)
		tri(base,base+j,base+j+1)

func _mouth() -> void:
	# Oval feeding slit, raised lower lip, recessed corners.
	var lip:=[]
	var crease:=[]
	var gauge:=[]
	for i in 9:
		var u:=(i-4.)/4.
		var p:=Vector3(.456*u,.903+.019*u*u,1.418-.082*u*u)
		lip.append(p+Vector3(0,-.045+.029*u*u,-.019))
		crease.append(p)
		gauge.append(.048-.039*u*u)
	tube(lip,gauge,FOAM,8,9)
	tube(crease,gauge,INK,7,10)
	for s:float in [-1.,1.]:
		tube([Vector3(0,.944,1.413),Vector3(.202*s,.941,1.402),Vector3(.406*s,.933,1.358),Vector3(.518*s,.884,1.293)],[.017,.021,.015,.006],SEA,8,7)

func _cephalic() -> void:
	# A flared pair of rolled funnels. Varying the twist down the lobe
	# reveals the pale lining at the mouth, with a much darker outer lip.
	var s:=_sign
	var profile:=[Vector3(.489*s,.956,1.159),Vector3(.528*s,.927,1.341),Vector3(.579*s,.898,1.533),Vector3(.579*s,.913,1.718),Vector3(.497*s,.974,1.913),Vector3(.432*s,1.041,2.033)]
	var inner:=[]
	var outer:=[]
	var scales:=[]
	const SECTIONS:=16
	const LINES:=12
	for i in SECTIONS+1:
		var t:=i/float(SECTIONS)
		var u:=t*5.
		var j:=mini(int(u),4)
		var c:Vector3=profile[j]
		var p:=c.cubic_interpolate(profile[j+1],profile[maxi(0,j-1)],profile[mini(5,j+2)],u-j)
		var r:=.159*pow(1.-t,.63)+.005
		for k in LINES+1:
			var v:=k/float(LINES)
			var a:=-2.78+.68*t+(4.14+1.24*t)*v
			var n:=Vector3(s*cos(a),sin(a),-.13*t).normalized()
			var q:=p+n*Vector3(r,r*.87,0.)+Vector3(0,0,.042*sin(PI*v)*t)
			var enamel:=smoothstep(.58,.94,v)
			var tint:=DEEP.lerp(SEA,.12+.54*sin(PI*v)).lerp(FOAM,enamel)
			var idx:=point(q,n,Vector2(t,v),tint,8)
			if i and k:_cell(idx,LINES+1)
			if i%4==0:
				if k==0:inner.append(q)
				if k==LINES:outer.append(q)
		if i%4==0:scales.append(.004+.024*(1.-t))
	tube(inner,scales,FOAM,8,6)
	tube(outer,scales,BRASS,2,6)
	var tip:Vector3=profile.back()
	gem(tip-Vector3.UP*.021,tip+Vector3(-.052*s,.067,.064),.024,GLOW,4)
	blade(Vector3(.565*s,.854,1.302),Vector3(.697*s,.743,1.547),Vector3(.591*s,.872,1.871),.064,SEA,6)

func _watch() -> void:
	var s:=_sign
	var p:=Vector3(.627*s,1.01,1.103)
	var gaze:=Vector3(.844*s,.261,.47).normalized()
	var trim:=Vector3(.27*s,.21,-.808)
	var r:=.078
	ball(p,Vector3(.109,.112,.156),DEEP,8,Vector3(.11,.23*s,-.14*s),14)
	var iris:=p+gaze*.079
	ball(iris,Vector3.ONE*r,INK,3,Vector3.ZERO,14)
	ring(iris+gaze*.049,gaze,.063,.009,BRASS)
	ball(iris+gaze*.052,Vector3.ONE*.056,GLOW,4,Vector3.ZERO,12)
	ball(iris+gaze*.085,Vector3(.022,.035,.025),INK,7,Vector3(.19,.62*s,0),12)
	ball(iris+gaze*.105+Vector3.UP*.021,Vector3.ONE*.009,NACRE,4,Vector3.ZERO,7)
	var brow:=p+Vector3(.058*s,.072,.054)
	tube([brow-gaze*.045,brow,brow+trim*.157,brow+trim*.284],[.014,.045,.032,.004],SEA,8,8)
	tube([brow,brow+trim*.119+Vector3.UP*.033,brow+trim*.259],[.008,.013,.001],BRASS,2,6)
	for i in 4:
		var mark:=brow+trim*(.062*i)+Vector3(.01*s,.03,-.013)
		ball(mark,Vector3(.014,.013,.024),SILVER,3,Vector3.ZERO,6)

func _branchiae() -> void:
	# Five staggered gill slits on each side of the ventral surface.
	for i in 5:
		var t:=7.37-.527*i
		var row:=[]
		var lip:=[]
		for j in 3:
			var a:=_sign*(2.15+.306*j+.041*i)
			var p:=_skin(t+.097*sin(j*1.472),a)+Vector3.DOWN*.008
			row.append(p)
			lip.append(p+Vector3(0,-.002,.021))
		tube(row,[.002,.023,.002],INK,7,5)
		tube(lip,[.003,.022,.001],FOAM,8,5)

func _dapple(t:float,a:float,w:float,pigment:Color,tag:int) -> void:
	# Flush chips of shell with a convex face, tilted to the actual skin.
	var p:=_skin(t,a)
	var axis:=(_skin(t+.025,a)-_skin(t-.025,a)).normalized()
	var normal:=axis.cross(_skin(t,a+.025)-_skin(t,a-.025)).normalized()
	var across:=normal.cross(axis)
	var peak:=point(p+normal*.011,normal,Vector2(.5,.5),pigment,tag)
	for i in 8:
		var phase:=TAU*i/8.
		var x:=cos(phase)
		var y:=sin(phase)
		var edge:=across*x+axis*y
		var pos:=p+(across*x+axis*y*1.57)*w-normal*.002
		point(pos,normal+edge*.32,Vector2(x,y)*.5+Vector2(.5,.5),pigment.darkened(.21),tag)
	for i in 8:
		tri(peak,peak+i+1,peak+1+(i+1)%8)

func _livery() -> void:
	var s:=_sign
	# Inlaid arcs taper into natural dappling beside the saddle.
	for row in 2:
		var path:=[]
		var widths:=[]
		for i in 13:
			var t:=1.52+.682*i
			var a:=s*(.582+.201*row+.178*sin((t-1.6)*.68))
			var p:=_skin(t,a)+Vector3.UP*.008
			path.append(p)
			widths.append(.004+.01*sin(PI*i/12.))
			if i in [3,4,5]:continue
			for k in 2:
				var w:=.021-.012*k+.007*sin(i*7.+row)
				_dapple(t-.125*k,a+s*(.097+.041*k),maxf(.007,w),FOAM if row else GLOW,3 if row else 4)
		tube(path,widths,VERDIGRIS if row else BRASS,2,6)
	# Symmetric nave over the nose and a brow pendant.
	for j in 3:
		var a:=_skin(8.82-j*.531,.085*s)
		var b:=_skin(8.13-j*.521,.31*s)+Vector3.UP*.067
		var c:=_skin(7.21-j*.413,.522*s)
		blade(a,b,c,.057,BRASS if j==0 else SEA,2 if j==0 else 6)
	var crown:=_skin(7.89,0.)
	tube([crown,_skin(7.16,s*.24)+Vector3.UP*.012,_skin(6.48,s*.49)],[.021,.014,.003],BRASS,2,7)
	if s<0.:
		ring(crown,Vector3(0,1,.252),.087,.014,BRASS)
		gem(crown-Vector3.UP*.012,crown+Vector3(0,.112,.022),.072,GLOW,3)

func _whip() -> void:
	var root:=Vector3(0,.91,-1.05)
	part("tail",root)
	var tail:=[]
	var widths:=[]
	for i in 17:
		var u:=i/16.
		var p:=root+Vector3(.118*sin(4.7*u)*u,.162*u-.144*sin(u*4.82),.174-2.53*u)
		tail.append(p)
		widths.append(.019+.151*pow(1.-u,3.8))
	tube(tail,widths,DEEP,8,10)
	for s:float in [-1.,1.]:
		blade(root+Vector3(s*.056,.015,.132),root+Vector3(s*.291,.041,-.131),root+Vector3(s*.347,-.085,-.457),.108,SEA,6)
		var spine:=[]
		var thin:=[]
		for i in 17:
			spine.append(tail[i]+Vector3(s*.742,.671,0.)*widths[i])
			thin.append(.012-.008*i/16.)
		tube(spine,thin,BRASS,2,5)
		var end:Vector3=tail.back()
		blade(tail[14],end+Vector3(.139*s,.189,.088),end+Vector3(.121*s,.146,-.104),.046,SEA,6)
	blade(root+Vector3(0,.035,.228),root+Vector3(0,.497,-.065),root+Vector3(0,.289,-.502),.189,DEEP,8,Vector3.RIGHT)
	tube([root+Vector3(0,.162,.126),root+Vector3(0,.309,-.046),root+Vector3(0,.342,-.238),root+Vector3(0,.289,-.502)],[.024,.016,.013,.002],SEA,6,6)
	for j in [3,7,13,16]:
		var axis:Vector3=tail[j]-tail[j-1]
		ring(tail[j],axis,widths[j],.008,BRASS)
	gem(tail.back(),tail.back()+Vector3(0,.078,-.23),.038,GLOW,4)

# The same map drives the living wing, metal bars and cut glass. The
# vaulted leading edge and the ruffled hem meet in one upswept point.
func _surface(chart:Vector2) -> Vector3:
	var u:=clampf(chart.x,0.,1.)
	var v:=chart.y
	var chord:=.019+2.357*pow(1.-u,.722)
	var leading:=1.171-1.621*(.32*u+.68*pow(u,1.36))
	var ripple:=.062*sin(PI*u)*sin(11.*u+4.8*v)*v*v
	var camber:=.133*sin(PI*pow(clampf(v,0.,1.),.78))*pow(1.-u,.52)
	var y:=.911+.52*pow(u,2.1)-.113*sin(PI*u)+camber+ripple
	return Vector3(_sign*(.182+2.988*u),y,leading-v*chord)

func _face(chart:Vector2) -> Vector3:
	var x:=Vector2(.001,0)
	var y:=Vector2(0,.001)
	return ((_surface(chart+x)-_surface(chart-x)).cross(_surface(chart+y)-_surface(chart-y))*_sign).normalized()

func _pectoral() -> void:
	var s:=_sign
	var pivot:=Vector3(.42*s,.965,.08)
	part("wing_l" if s<0. else "wing_r",pivot)
	_shoulder()
	_spar(0.,.122,.017,SEA,8)
	_spar(1.,.049,.011,DEEP,8)
	for v in [.021,.071,.93,.983]:
		_spar(v,.023 if v<.5 else .014,.005,BRASS if v in [.071,.93] else GLOW,2 if v in [.071,.93] else 4)
	_hinge(.213,.065)
	_hinge(.686,.052)
	var tip:=_surface(Vector2(1.,.53))
	gem(tip-Vector3(.077*s,.039,-.012),tip+Vector3(.081*s,.038,-.051),.024,GLOW,4)
	# Trailing ribbons stretch in the direction of flight.
	for j in 6:
		var u:=.148+j*.137
		var p:=_surface(Vector2(u,.944))
		var l:=.16+.189*pow(1.-u,2.)+.057*cos(2.1*j)
		var a:=p+Vector3(.121*s,.046,-l*.66)
		var b:=p+Vector3(.104*s,-.028,-l)
		blade(p,a,b,.081-.044*u,SEA.lerp(DEEP,.126*j),6)
		tube([p,a.lerp(p.lerp(b,.5),.5),b],[.01,.008,.001],BRASS,2,5)
	# Rose boss is rigid, while its lead-framed panes inherit the same
	# bind pivot in the translucent sail child.
	var origin:=_surface(ROSE)
	var n:=_face(ROSE)
	ring(origin,n,.092,.014,BRASS)
	ball(origin,Vector3(.079,.038,.079),VERDIGRIS,2,Vector3(.03,0.,s*.13),10)
	gem(origin,origin+n*.108,.063,HONEY,4)
	gem(origin,origin-n*.072,.047,ICE,3)
	_glazing(false)
	part("sail_l" if s<0. else "sail_r",pivot)
	_glazing(true)

func _shoulder() -> void:
	# Two faces with a true thickness at the root and a feathered rim.
	const ROWS:=9
	const COLS:=16
	for sign_y:float in [-1.,1.]:
		for i in ROWS+1:
			var u:=.185*i/ROWS
			for j in COLS+1:
				var v:=float(j)/COLS
				var chart:=Vector2(u,v)
				var n:=_face(chart)
				var f:=1.-i/float(ROWS)
				var thickness:=.006+.171*pow(f,.62)*sin(PI*v)
				var hue:=DEEP.lerp(SEA,.19+.34*(1.-f)+.22*cos(24.*v+7.*u))
				if sign_y<0.:hue=hue.lerp(FOAM,.6*f)
				var idx:=point(_surface(chart)+n*sign_y*thickness,n*sign_y,chart,hue,8)
				if i and j:_cell(idx,COLS+1)
	for i in 7:
		var v:=.115+.123*i
		var p:=_surface(Vector2(.097,v))+Vector3.UP*(.108*sin(PI*v))
		var q:=_surface(Vector2(.186,v+.028))
		var arch:=p.lerp(q,.62)+Vector3.UP*.089
		blade(p,arch,q,.076,VERDIGRIS if i%2 else SEA,2 if i%2 else 6)
		gem(q,q+Vector3.UP*.047,.026,NACRE,3)

func _spar(v:float,root_radius:float,end_radius:float,pigment:Color,tag:int) -> void:
	var path:=[]
	var widths:=[]
	for i in 11:
		var u:=i/10.
		var r:=lerpf(root_radius,end_radius,u)
		var p:=_surface(Vector2(u,v))
		if v>0. and v<1.:
			p.y+=.002+(.088 if v<.04 else .016 if v<.5 else .034 if v>.95 else .011)*(1.-u)
		path.append(p)
		widths.append(r)
	tube(path,widths,pigment,tag,8 if tag==8 else 5)

func _hinge(u:float,r:float) -> void:
	var chart:=Vector2(u,0.)
	var a:=_surface(chart)
	var axis:=(_surface(chart+Vector2(.012,0))-_surface(chart-Vector2(.012,0))).normalized()
	var size:=.122-u*.105
	for s:float in [-1.,1.]:
		ring(a+axis*(s*r*1.52),axis,size+.004,.013,BRASS)
		var left:=a+axis*(s*r*1.86)
		var right:=a+axis*(s*r*4.44)
		blade(left+Vector3.UP*size,left.lerp(right,.38)+Vector3.UP*(size+.041),right+Vector3.UP*size,.047,VERDIGRIS,2)
	var pivot:=a+Vector3.UP*size
	ball(pivot,Vector3(r*1.9,r*.66,r*1.65),BRASS,2,Vector3(0,.32*_sign,0),10)
	ring(pivot+Vector3.UP*(r*.54),Vector3.UP,r*.91,.012,LEAD)
	gem(pivot+Vector3.UP*.017,pivot+Vector3.UP*(r*1.48),r*.78,ICE)
	for j in 4:
		var angle:=j*PI*.5+.28
		var bolt:=pivot+Vector3(r*1.22*cos(angle),r*.486,r*1.22*sin(angle))
		ball(bolt,Vector3.ONE*.013,NACRE,2,Vector3.ZERO,6)

func _rose_point(i:int,layer:int) -> Vector2:
	# Sixteen lancets in eight interlocked pairs. At the outer edge
	# the rosette is inscribed into a quadrangle without sliver panes.
	var k:=posmod(i,CUTS)
	var angle:=TAU*k/CUTS
	var axis:=Vector2.from_angle(angle)
	match layer:
		0:return ROSE+axis*FRAME*.132
		1:return ROSE+axis*FRAME*(.356 if k%2==0 else .236)
		2:return ROSE+axis*FRAME*.443
		3:return ROSE+axis*FRAME*(.593 if k%2==0 else .752)
		4:return ROSE+axis*FRAME*(.894 if k%2==0 else .805)
		5:return ROSE+axis*FRAME*.962
		_:return ROSE+axis*FRAME/maxf(absf(axis.x),absf(axis.y))

func _pane_shade(i:int,layer:int) -> Color:
	var k:=posmod(i,CUTS)
	var bloom:=(k+1)%4<2
	match layer:
		0:return HONEY if bloom else NACRE
		1:return IRIS if bloom else LAPIS
		2:return ICE if bloom else JADE
		3:return AQUA if bloom else IRIS
		4:return LAPIS if bloom else Color("174566")
		_:return HONEY if k%4==0 else ICE.lerp(AQUA,.35)

func _glazing(glass:bool) -> void:
	for i in CUTS:
		if glass:
			# Seal the foot of the boss against the rose in either view.
			var root:=point(_surface(ROSE),_face(ROSE),ROSE,BRASS,3)
			for j in 2:
				var q:=_rose_point(i+j,0)
				point(_surface(q),_face(q),q,HONEY,3)
			tri(root,root+1,root+2)
		for j in 6:
			var a:=_rose_point(i,j)
			var b:=_rose_point(i+1,j)
			var c:=_rose_point(i+1,j+1)
			var d:=_rose_point(i,j+1)
			if glass:
				_pane(a,b,c,d,_pane_shade(i,j))
			else:
				_lead(a,b,.012 if j in [0,2,5] else .007,j in [0,2,5])
				_lead(a,d,.009 if i%2==0 else .006,i%4==0)
				if j==5:_lead(d,c,.011,true)
	# The inner edge meets the shoulder directly, the far side fans out in
	# four long arcade bays, and short bands seal the front and back edges.
	for side:int in [0,1,3]:
		var steps:=4 if side==0 else 1
		for i in 8:
			var k:=side*8+i-4
			var a:=_rose_point(k,6)
			var b:=_rose_point(k+1,6)
			for j in steps:
				var p:=_arch(a,side,j,i)
				var q:=_arch(b,side,j,i+1)
				var t:=_arch(b,side,j+1,i+1)
				var r:=_arch(a,side,j+1,i)
				if glass:
					var hue:Color=[AQUA,LAPIS,JADE,ICE][(i+j+side)%4]
					_pane(p,q,t,r,hue)
				else:
					_lead(p,r,.009,i%2==0)
					if i==7:_lead(q,t,.009,true)
					if j+1<steps:_lead(r,t,.009,j==1)
	# Close the two corners between the narrow border and far tip.
	for edge in 2:
		var a:=_rose_point(-4+8*edge,6)
		var b:=Vector2(a.x,float(edge))
		for j in 4:
			var p:=_arch(a,0,j,edge*8)
			var q:=_arch(a,0,j+1,edge*8)
			var c:=Vector2(q.x,float(edge))
			if glass:_pane(p,q,c,b,JADE if j%2==0 else LAPIS)
			else:_lead(q,c,.008,true)
			b=c

func _arch(a:Vector2,side:int,step:int,i:int) -> Vector2:
	if step==0:return a
	if side==0:
		var reach:float=[0.,.081,.161,.238,.325][step]
		return a+Vector2(reach+(.029 if i%2==1 and step!=4 else .0),0.)
	if side==1:return Vector2(a.x,1.)
	return Vector2(a.x,0.)

func _pane(a:Vector2,b:Vector2,c:Vector2,d:Vector2,hue:Color) -> void:
	var center:=(a+b+c+d)*.25
	var n:=_face(center)
	var glass:=hue.lerp(NACRE,.036+.061*sin(31.*center.x+54.*center.y))
	var apex:=point(_surface(center)+n*.003,n,center,glass.lightened(.112),3)
	for corner:Vector2 in [a,b,c,d]:
		var dir:=_face(corner)
		var stain:=.11+.087*sin(corner.x*63.-corner.y*18.)
		point(_surface(corner),dir,corner,glass.darkened(stain),3)
	for j in 4:
		tri(apex,apex+1+j,apex+1+(j+1)%4)

# A folded metal seam has two differently lit faces. Both are visible
# from below, through the glass and when the wings rise in a bank.
func _lead(a:Vector2,b:Vector2,w:float,gilded:bool) -> void:
	var start:=_surface(a)
	var end:=_surface(b)
	var delta:=end-start
	if delta.length_squared()<.0000001:return
	var n:=_face((a+b)*.5)
	var side:=n.cross(delta).normalized()
	var shade:=BRASS if gilded else LEAD
	var p:=point(start-side*w,n-side*.52,a,LEAD,2)
	point(start+n*w*.94,n,a,shade,2)
	point(start+side*w,n+side*.52,a,LEAD,2)
	point(end-side*w,n-side*.52,b,LEAD,2)
	point(end+n*w*.94,n,b,shade,2)
	point(end+side*w,n+side*.52,b,LEAD,2)
	_cell(p+4,3)
	_cell(p+5,3)
