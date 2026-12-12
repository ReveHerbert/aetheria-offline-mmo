extends Node3D
# The three altars occupy the sea wall behind the play area. Local axes
# face the entrance. Small copies of the central motif sit at deck level.
const Stone=preload("res://code/sea_stone.gd")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const G:=Stone.GOLD
const P:=Stone.PALE
const HUE:=[Color("52e1d2"),Color("e5b3fc"),Color("ff993b")]
const ROCK:=[Color("22525c"),Color("443458"),Color("52342b")]
static var relief:={}
var wheel:MeshInstance3D
var velocity:=0.

func build(site:int)->void:
	var i:=site-18
	var hue:Color=HUE[i]
	var ash:Color=ROCK[i]
	if not relief.has(i):
		var wall:=Stone.new()
		var inner:=Stone.new()
		_portico(wall,i,ash,hue)
		match i:
			0:_engine(inner,ash,hue)
			1:_moth(inner,ash,hue)
			2:_kiln(inner,ash,hue)
		relief[i]=[wall.finish(),inner.finish()]
	var plinth:=MeshInstance3D.new()
	plinth.mesh=relief[i][0]
	plinth.name="Reliquary"
	add_child(plinth)
	for index in 5:
		var gem:=MeshInstance3D.new()
		gem.mesh=relief[i][1]
		gem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gem)
		if index==0:
			wheel=gem
			wheel.name=["Escapement","Silkmoth","Sunforge"][i]
			wheel.position=Vector3(0,6.1,-13.99)
			velocity=[.11,0.,-.048][i]
		else:
			var side:float=1. if index%2 else -1.
			gem.position=Vector3((4.8 if index<3 else 13.2)*side,2.38,-13.13)
			gem.scale=Vector3.ONE*.237
	set_process(velocity!=0.)

func _process(dt:float)->void:
	wheel.rotation.z=wrapf(wheel.rotation.z+dt*velocity,-PI,PI)

func _portico(a:Stone,i:int,ash:Color,h:Color)->void:
	var o:=Vector3(0,0,-15.24)
	var mid:=o+U*6.1
	a.block(o+U*.35,Vector3(36.,2.2,2.9),ash)
	for k in 4:
		a.m.ring(mid+Z*.13*k,Z,5.47-.22*k,.202 if k%2==0 else .094,G if k%2 else ash,2 if k%2 else 0)
	for j in 36:
		var d:=U.rotated(Z,j*TAU/36.)
		a.block(mid+d*5.82,Vector3(.58,.68 if j%3 else 1.53,.61),ash.lightened(.11),0,Basis(Z,j*TAU/36.))
		if j%3==0:a.lamp(mid+d*5.55+Z*.59,h,.165)
	for s:float in [-1.,1.]:
		for j in 4:
			var base:=o+X*s*(6.74+j*3.13)
			var height:=10.1+2.8*cos(1.47*j+.85*i)
			a.column(base,height,.56,ash,P)
			a.m.tube([base+U*height,base+U*(height+1.),base+U*(height+5.33-j*.31)],[1.23,.86,.036],ash,0,9)
			a.m.ring(base+U*(height+.55),U,1.05,.112,G)
			a.lamp(base+U*(height+5.27-j*.31),h,.219)
			if j==3:continue
			for story in 2:
				var p:=base+U*(2.9+3.54*story)+Z*.39
				a.arch(p,p+X*s*3.13,2.6,.38,ash.lightened(.1))
				var top:=p+X*s*1.564+U*2.35
				a.bar(top,top-U*1.65,.046,.046,G,2)
				a.lamp(top-U*1.99,h,.31)
		for j in 5:
			var x:=s*(2.4+3.3*j)
			var base:=Vector3(x,0.,-13.29)
			a.column(base,2.3+.48*cos(j*2.1),.341,ash,P)
			a.lamp(base+U*(2.61+.48*cos(j*2.1)),h,.27)
		for j in 5:
			var pier:=Vector3(22.7,0.,-14.+j*5.)
			if s<0.:pier.x+=4.
			pier.x+=s*.42
			a.column(pier,8.+3.6*(j%2),.62,ash,P)
			if j<4:a.arch(pier+U*5.,pier+U*5.+Z*5.,4.7,.58,ash)

func _engine(a:Stone,c:Color,h:Color)->void:
	for r in [1.32,2.95,4.14]:a.m.ring(Vector3.ZERO,Z,r,.136,G)
	for j in 36:
		var theta:=j*TAU/36.
		var d:=U.rotated(Z,theta)
		a.block(d*4.29,Vector3(.359,.648,.42),G,2,Basis(Z,theta))
		if j%3:continue
		a.bar(d*.84,d*4.25,.25,.13,c)
		a.m.ring(d*2.2,U*0.+Z,.72,.08,G)
		a.m.gem(d*1.61,d*2.81,.234,h,3)
		a.m.ball(d*3.56,Vector3.ONE*.19,P,2)
	a.m.ball(Vector3.ZERO,Vector3.ONE*.96,h,3,Vector3.ZERO,28)
	for j in 8:
		var d:=U.rotated(Z,j*TAU/8.)
		a.m.blade(d*.38+Z*.92,d*1.13+Z,d*1.41,.215,P,2,Z)

func _moth(a:Stone,c:Color,h:Color)->void:
	for s:float in [-1.,1.]:
		for j in 22:
			var t:=j/21.
			var d:=X*s*cos((t-.38)*2.65)-U*sin((t-.38)*2.65)
			var ray:=4.36-.93*sin(PI*t*2.2)**2 if t<.45 else 3.38+.94*sin(t*8.)
			var tip:=d*ray
			a.m.blade(X*.14*s,d*2.88+Z*.22,tip,.423,h.lerp(c,.27+.36*sin(t*PI)),3 if j%4 else 0,Z)
			a.m.tube([X*.17*s+Z*.12,d*2.37+Z*.24,tip],[.047,.061,.024],G,2,6)
		for j in 2:
			var p:=X*s*(2.39-j*1.07)+U*(1.11-j*3.31)+Z*.32
			a.m.ball(p,Vector3(.71,.71,.13),c)
			for k in 3:a.m.ring(p+Z*(.083+k*.043),Z,.69-k*.226,.049,[G,P,h][k],2 if k!=2 else 3)
		a.m.tube([U*1.6,U*2.52+X*s*.42,U*3.65+X*s*1.68],[.128,.074,.032],P)
		a.lamp(U*3.7+X*s*1.71,h,.185)
	a.m.ball(Z*.25,Vector3(.384,2.58,.326),G,2)
	for j in 7:a.m.ring(Z*.25+U*(j-3)*.466,U,.402,.074,h,3)

func _kiln(a:Stone,c:Color,h:Color)->void:
	for j in 24:
		var d:=U.rotated(Z,TAU*j/24.)
		var tip:=d.rotated(Z,.422)*(4.51 if j%2 else 3.72)
		a.m.blade(d*1.31,d*3.94,tip,.595,c.lightened(.22),0,Z)
		a.m.blade(d*1.35+Z*.09,d*3.73+Z*.119,tip,.246,h,3,Z)
		a.m.gem(d*2.19+Z*.26,d*2.74+Z*.32,.132,G,2)
	for j in 5:a.m.ring(Z*.068*j,Z,1.95-.144*j,.09,h if j%2 else G,3 if j%2 else 2)
	a.m.ball(Vector3.ZERO,Vector3(1.45,1.45,.64),Color("ffce70"),3,Vector3.ZERO,32)
