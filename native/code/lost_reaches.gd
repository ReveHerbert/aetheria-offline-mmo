extends Node3D
# The second expedition chart. Each place has a recognizable skyline
# from the entrance and a different silhouette against the northern water.
const Stone=preload("res://code/sea_stone.gd")
const B:=Stone.GOLD
const P:=Stone.PALE
const D:=Stone.DARK
const T:=Stone.OAK
const M:=Color("598080")
const K:=Color("7d948b")
static var cache:={}
var s:Stone
var light:Color

func build(id:int)->void:
	if not cache.has(id):
		s=Stone.new()
		light=Color(["eab267","80d6ba","acbbff","7fd9ec","ffcf7e"][id-5])
		match id:
			5:_ash()
			6:_ossuary()
			7:_lens()
			8:_ship()
			9:_vows()
		cache[id]=s.finish()
		s=null
	var piece:=MeshInstance3D.new()
	piece.name=["BurntChoir","Pearlwake","NightLens","TheStrandedCrown","Vespers"][id-5]
	piece.mesh=cache[id]
	add_child(piece)

func _ash()->void:
	# Two arcades with the vault caved in over a petrified tree.
	for tier in 2:
		var y:=-1.9+tier*6.8
		for i in 9:
			if tier==1 and i in [3,4,5]:continue
			var p:=Vector3(-19.+4.75*i,y,-16.-1.1*cos(i*.9))
			s.column(p,4.9,.61,Color("58473e"),K)
			if i>0 and (tier==0 or i!=6):
				s.arch(p+Vector3.UP*4.8,Vector3(p.x-4.75,y+4.8,-16.-1.1*cos((i-1)*.9)),2.22,.58,D)
			if not tier or i%2==0:s.lamp(p+Vector3(0,3.98,.93),light,.37)
	for i in 3:
		var p:=Vector3([1.2,-11.,24.5][i],-2.,[-13.8,-15.,.4][i])
		var w:=1. if i==0 else .7
		s.m.tube([p,p+Vector3(-1,5,0)*w,p+Vector3(1.,9.,-.4)*w,p+Vector3(.34,14.,-.2)*w],[2.2*w,1.08*w,.53*w,.06],D,0,13)
		for j in 17:
			var side:=1.-2.*(j%2)
			var a:=p+Vector3(-.69+.14*j,4.+.39*j,0)*w
			var b:=a+Vector3((2.+sin(j*.8))*side,1.2,-.8)*w
			var end:=b+Vector3((2.3+1.8*cos(j))*side,2.4+.22*j,.53)*w
			s.m.tube([a,b,b.lerp(end,.53)+Vector3(-.58*side,1.,0),end],[.34*w,.21*w,.1*w,.007],D,0,7)
			s.m.tube([b,end-Vector3(0,1.12,-.8)],[.18*w,.02],Color("866446"),0,6)
			if j%3==0:
				s.bar(b,b-Vector3.UP*1.25,.04,.04,B,2)
				s.lamp(b-Vector3.UP*1.62,light,.28)

func _ossuary()->void:
	# A broken spinal procession bends from the horizon towards the quay.
	for i in 23:
		var angle:=(i*.049)*PI-.32
		var forward:=Vector3(cos(angle),0,sin(angle))
		var p:=Vector3(1.+18.7*sin(angle),-1.6,-7.2-15.*cos(angle))
		if p.z> -13.6:p.x=23.8+(i-10)*.45
		var d:=Vector3.RIGHT if p.z< -13.6 else Vector3.FORWARD
		var h:=6.+6.2*pow(sin(i*PI/23.),2.)
		var spine:=p+Vector3.UP*h+forward*.46
		s.m.tube([p,p+Vector3.UP*h*.48+forward,spine,spine+Vector3.UP*1.38],[1.3,.57,.76,.05],P.darkened(.21),0,9)
		for sign_dir:float in [-1,1]:
			var q:=d*sign_dir
			s.m.tube([spine,spine+q*2.7-Vector3.UP*.1,spine+q*3.65-Vector3.UP*h*.31,spine+q*2.3-Vector3.UP*h*.63],[.34,.36,.25,.025],K.lightened(.23),0,8)
		if i%2==0:s.m.ring(spine,Vector3.UP,.76,.11,B)
	var focus:=Vector3(.8,5.25,-14.5)
	s.m.ball(focus,Vector3.ONE*1.51,light,3,Vector3.ZERO,28)
	for i in 15:
		var radial:=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/15.)
		s.m.blade(focus+radial*.96,focus+radial*3.34+Vector3.BACK*.9,focus+radial*(4.4+.55*cos(6.*i)),.65,P,0,Vector3.BACK)
	for r in [1.71,2.55]:s.m.ring(focus,Vector3.BACK,r,.094,B)

func _lens()->void:
	for j in 2:
		var center:=Vector3(1.7,7.88,-16.8) if j==0 else Vector3(24.,5.,-.2)
		var front:=Vector3.BACK if j==0 else Vector3.LEFT
		var right:=front.cross(Vector3.UP)
		var w:=1. if j==0 else .73
		for layer in 5:
			var axis:=front.rotated(right,-.25+layer*.13).rotated(Vector3.UP,(layer-2)*.24)
			var r:=(2.65+.95*layer)*w
			s.m.ring(center,axis,r,.128 if layer<4 else .41,B if layer%2==0 else K)
			for i in 28:
				var ray:=axis.cross(right).rotated(axis,TAU*i/28.)
				s.m.gem(center+ray*r,center+ray*(r+(.69 if i%7==0 else .24)),.14,light if i%7==0 else B,3 if i%7==0 else 2)
		var orb:=Vector3(2.2,2.2,.56) if j==0 else Vector3(.56,2.2,2.2)
		s.m.ball(center,orb*w,Color("385378"),2,Vector3.ZERO,32)
		s.m.ball(center+front*.51*w,orb*w*.35,light,3)
		for i:float in [-1,1]:
			var post:=center+right*i*w*6.7
			s.column(post-Vector3.UP*(post.y+2.),post.y+2.,.84,K,P)
			s.m.gem(post,post+Vector3.UP*4.*w,.78,B,2)
	for i in range(-4,5):
		var base:=Vector3(i*5.,-2.,-23.)
		s.column(base,13.-absf(i)*2.,.74,D,K)

func _ship()->void:
	var keel:=Vector3(0,0,-18.)
	var frame:=Basis(Vector3.BACK,.104)
	for i in 16:
		var x:=-18.+i*2.4
		var point:=keel+frame*Vector3(x,-1.7+.007*x*x,.3)
		var nose:=Vector3(0.,2.+.012*x*x,2.5-.004*x*x)
		s.m.tube([point,point+nose*.62,point+nose,point+nose+Vector3(0,1.,-.1)],[.44,.32,.24,.18],T,0,8)
		for j in 5:
			if i in [8,9] and j>1:continue
			s.block(point+nose*(.21+j*.153),Vector3(2.41,.4,.19),T.lightened(.045*j),0,frame)
		if i%2==0:s.lamp(point+nose+Vector3.UP*1.36,light,.286)
	for i in 3:
		var p:=keel+Vector3(-9.+9.*i,.0,-.1)
		var mast:=p+Vector3([1.8,.7,-3.3][i],10.+6.*sin(i*1.6),-.5)
		s.m.tube([p-Vector3.UP*2.,mast],[.423,.143],T,0,10)
		for h:float in [.56,.89]:
			var at:=p.lerp(mast,h)
			var r:=5.91-2.37*h
			s.bar(at-Vector3.RIGHT*r,at+Vector3.RIGHT*r,.24,.29,T)
			for a:float in [-1,1]:
				s.bar(at+Vector3.RIGHT*r*a,mast,.05,.05,B)
				s.bar(at+Vector3.RIGHT*r*a,p+Vector3.RIGHT*5.7*a,.063,.063,D)
			for j in 21:
				var u:=-1.+2.*j/21.
				var next:=u+2./21.
				if i==2 and j in [7,10,16]:continue
				var length:=2.05+.29*sin(j*.8)-.25*u*u
				var l:=at+Vector3.RIGHT*u*r
				var b:=at+Vector3.RIGHT*next*r
				var v:=Vector3(-.4,-length,.72)
				s.face(l,b,b+v,l+v,Color("879d93").darkened(.06*(j%3)))
	for i in 7:
		var d:=Vector3(22.5,0.,-13.+3.*i)
		s.column(d-Vector3.UP*2.4,4.7,.64,T,B)
		s.m.ring(d+Vector3.UP,Vector3.UP,.78,.126,P)
		if i>0:s.bar(d+Vector3.UP,d+Vector3(0.,1.,-3.),.4,.51,T)

func _vows()->void:
	for i in range(-5,6):
		var x:=float(i)*3.54
		var p:=Vector3(x,-2.,-15.-.023*x*x)
		var h:=7.+7.5*pow(cos(i*.3),2.)
		s.column(p,h,.7,K,P)
		s.m.gem(p+Vector3.UP*h,p+Vector3.UP*(h+3.41),.96,B,2)
		if i> -5:
			var prev:=p+Vector3(-3.54,0.,-.023*(12.5316-7.08*x))
			s.arch(prev+Vector3.UP*6.,p+Vector3.UP*6.,2.8,.482,M)
			s.m.ring(p+Vector3(-1.77,6.83,.41),Vector3.BACK,.95,.096,B)
			s.lamp(p+Vector3(-1.77,6.83,.47),light,.46)
	for i in 3:
		var p:=Vector3(22.6,-1.9,-8.+7.1*i)
		s.column(p,9.,1.02,D,M)
		s.m.tube([p+Vector3.UP*8.9,p+Vector3.UP*10.4],[2.05,1.1],B,2)
		s.m.ball(p+Vector3.UP*10.26,Vector3(1.19,1.41,1.19),light,3)
		for j in 7:
			var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/7.)
			s.m.gem(p+Vector3.UP*9.17+ray*1.71,p+Vector3.UP*12.01+ray*1.53,.39,K,0)

