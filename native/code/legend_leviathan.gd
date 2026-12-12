extends "res://code/legend_form.gd"

# Joint origins in saddle space. The three creatures use the same tack,
# but have separate silhouettes, gait attachments and flight surfaces.
const BRASS:=Color("c89b5a")
const IVORY:=Color("ebdbb3")
const INK:=Color("162333")
const LAGOON:=Color("278d8f")
const GLASS:=Color("81ead6")
const EMBER:=Color("ffa658")

func sculpt(id:int)->void:
	match id:
		30:_hippocamp()
		31:_luna()
		32:_hound()

func _eye(p:Vector3,s:float,r:float,hue:Color)->void:
	ball(p,Vector3(.68,1.,1.22)*r,INK)
	ring(p+Vector3.RIGHT*r*.45*s,Vector3.RIGHT,r*.85,r*.105,BRASS)
	ball(p+Vector3.RIGHT*r*.59*s,Vector3(.28,.65,.74)*r,hue,3)
	ball(p+Vector3.RIGHT*r*.82*s,Vector3(.14,.55,.18)*r,INK)
	ball(p+Vector3(.87*s,.4,.19)*r,Vector3.ONE*r*.12,Color.WHITE,3)

func _hippocamp()->void:
	var tide:=Color("25637a")
	tube([Vector3(0,.84,-1.),Vector3(0,.91,-.6),Vector3(0,.94,0),Vector3(0,1.08,.56),Vector3(0,1.77,.68),Vector3(0,2.1,1.02)],[.25,.408,.37,.45,.28,.21],tide,0,24)
	ball(Vector3(0,2.,1.12),Vector3(.28,.32,.4),LAGOON,0,Vector3(.41,0,0),22)
	ball(Vector3(0,1.85,1.45),Vector3(.214,.173,.305),tide,0,Vector3(.39,0,0))
	for i in 12:
		var t:=i/11.
		var a:=Vector3(0,1.38+.96*t,.32+.43*t*t)
		blade(a,a+Vector3(0,.36,-.45),a+Vector3(0,.22+.38*t,-.55+.33*t),.114,GLASS if i%3==0 else LAGOON,5,Vector3.RIGHT)
	for s:float in [-1.,1.]:
		_eye(Vector3(.245*s,2.06,1.22),s,.069,GLASS)
		ball(Vector3(.156*s,1.835,1.633),Vector3(.043,.034,.057),INK)
		tube([Vector3(.139*s,2.17,.962),Vector3(.231*s,2.45,.926),Vector3(.295*s,2.69,.75)],[.099,.062,.003],IVORY,2)
		tube([Vector3(.172*s,1.83,1.57),Vector3(.39*s,1.66,1.37),Vector3(.45*s,1.9,.95)],[.015,.026,.004],BRASS,2)
		for j in 8:
			var y:=1.03+.104*j
			var x:=s*(.406-.021*j)
			ball(Vector3(x,y,.556+.029*j),Vector3(.046,.124,.223),BRASS if j%3==0 else LAGOON,2,Vector3(-.25,0,0))
		part("wing_l" if s<0. else "wing_r",Vector3(.3*s,1.07,.43))
		for j in 13:
			var a:=j*.176
			var base:=Vector3(.319*s,1.14,.44)
			var tip:=base+Vector3((1.28+.5*cos(a))*s,.23+.24*sin(a*3.),.4-1.09*a)
			blade(base,tip.lerp(base,.56)+Vector3.UP*.38,tip,.174,LAGOON.lerp(GLASS,j/16.),5)
			tube([base,tip.lerp(base,.55)+Vector3.UP*.223,tip],[.031,.02,.004],BRASS if j%3==0 else IVORY,2,6)
		part("body")
	part("tail",Vector3(0,.87,-.81))
	var spine:=[]
	var widths:=[]
	for i in 39:
		var t:=i/38.
		var a:=t*TAU*1.14
		var r:=.68-.56*t
		var p:=Vector3(.09*sin(a),.86+.12*cos(a)-r*sin(a),-1.55+r*cos(a))
		spine.append(p)
		widths.append(.283-.245*t)
		if i%2==0:ring(p,Vector3(0,-cos(a),-sin(a)),.28-.245*t,.023,BRASS)
	tube(spine,widths,tide,0,16)
	ball(spine.back(),Vector3.ONE*.083,GLASS,3)

func _luna()->void:
	var iris:=Color("69528e")
	var dark:=Color("35294f")
	var dawn:=Color("dba7af")
	tube([Vector3(0,.76,-1.45),Vector3(0,.84,-.76),Vector3(0,.94,-.06),Vector3(0,1.09,.47)],[.045,.324,.37,.39],dark,1,24)
	for i in 9:
		var p:=Vector3(0,.712+i*.023,-1.38+i*.123)
		ring(p,Vector3.BACK,.104+.029*i,.032,BRASS if i%3==1 else iris)
	ball(Vector3(0,1.22,.81),Vector3(.389,.354,.33),IVORY,1)
	for s:float in [-1.,1.]:
		_eye(Vector3(.28*s,1.286,1.),s,.146,Color("d3c7ff"))
		for i in 14:
			var b:=Vector3((.138+.032*i)*s,1.436+.047*i,.832+.055*i)
			blade(b,b+Vector3(.13*s,.052,0),b+Vector3(.21*s,.085,-.034),.043,dawn,5)
		tube([Vector3(.13*s,1.4,.83),Vector3(.57*s,2.067,1.54)],[.038,.009],BRASS,2)
		for j in 3:
			part(("leg_l" if s<0 else "leg_r")+["f","m","b"][j],Vector3(.26*s,.88,.48-.53*j))
			var z:=.54-.57*j
			tube([Vector3(.24*s,.88,z),Vector3(.518*s,.70,z+.19),Vector3(.58*s,.18,z-.06),Vector3(.68*s,.052,z+.18)],[.09,.072,.036,.012],dark,2)
			ball(Vector3(.518*s,.7,z+.19),Vector3.ONE*.08,BRASS,2)
		part("wing_l" if s<0. else "wing_r",Vector3(.33*s,1.18,.16))
		var root:=Vector3(.32*s,1.18,.16)
		for j in 26:
			var t:=j/25.
			var a:=t*1.76-.4
			var length:=2.05+.47*cos(6.*t)+.64*pow(t,12)
			var tip:=root+Vector3(s*length*cos(a),.21+.53*cos(t*3.)+.45*t,-length*sin(a))
			var arc:=root.lerp(tip,.57)+Vector3.UP*.21
			blade(root,arc,tip,.22,iris.lerp(dawn,.36+.33*cos(t*11.)),5)
			tube([root,arc-Vector3.UP*.081,tip],[.017,.009,.002],BRASS if j%4==0 else dark,2,6)
			if j%2==0:ball(tip.lerp(arc,.32),Vector3(.045,.018,.062),IVORY,3)
		for j in 2:
			var p:=Vector3(s*(1.89-.83*j),1.89-.225*j,.31-1.18*j)
			var n:=Vector3(-.24*s,1.,-.14).normalized()
			ball(p,Vector3(.321,.058,.32),dark,5,Vector3(-.14,0,.24*s))
			for k in 3:ring(p+n*(.034+.012*k),n,.267-.091*k,.022,[BRASS,dawn,IVORY][k],2)
		tube([Vector3(1.02*s,1.36,-1.45),Vector3(.92*s,.95,-2.14),Vector3(.54*s,.7,-2.53),Vector3(.64*s,.88,-2.92)],[.103,.08,.062,.007],iris,5)
		part("body")

func _hound()->void:
	var mantle:=Color("373448")
	var copper:=Color("b66241")
	tube([Vector3(0,.94,-1.02),Vector3(0,1.02,-.66),Vector3(0,.976,0),Vector3(0,1.074,.57),Vector3(0,1.56,1.)],[.211,.38,.32,.44,.293],mantle,1,22)
	ball(Vector3(0,1.635,1.085),Vector3(.337,.335,.411),INK,1)
	tube([Vector3(0,1.58,1.23),Vector3(0,1.52,1.67),Vector3(0,1.55,1.784)],[.23,.134,.09],mantle,1,18)
	ball(Vector3(0,1.587,1.74),Vector3(.128,.093,.088),INK)
	for i in 3:
		ring(Vector3(0,1.33+i*.055,.75+i*.045),Vector3(0,.8,.67),.383-i*.013,.041,BRASS if i!=1 else copper,2)
	for s:float in [-1.,1.]:
		_eye(Vector3(.258*s,1.68,1.304),s,.066,EMBER)
		blade(Vector3(.182*s,1.77,1.04),Vector3(.371*s,2.09,.924),Vector3(.383*s,2.401,.84),.185,mantle,1,Vector3.BACK)
		gem(Vector3(.233*s,1.84,1.08),Vector3(.37*s,2.316,.926),.062,copper,2)
		ring(Vector3(.332*s,2.039,1.),Vector3.BACK,.078,.013,BRASS)
		for j in 10:
			var a:=j*.15
			var p:=Vector3(s*(.19+.129*sin(a)),1.73-.116*j,.856-.015*j)
			blade(p,p+Vector3(.26*s,.21,-.19),p+Vector3(.32*s,.14,-.577),.124,copper if j%3==0 else INK,1,Vector3.RIGHT)
		for j in 2:
			var z:=.581-1.25*j
			var d:=.15 if not j else -.17
			var x:=.272*s
			part(("leg_l" if s<0. else "leg_r")+("f" if not j else "b"),Vector3(x,.978,z))
			tube([Vector3(x,1.084,z),Vector3(x,.73,z+.025),Vector3(x,.474,z-d),Vector3(x,.089,z+.045)],[.14,.172,.095,.073],mantle,1,15)
			for k in 3:
				ring(Vector3(x,.205+k*.047,z+.045-(d+.045)*(.116+.047*k)/.385),Vector3.UP,.085,.014,BRASS if k!=1 else EMBER,2 if k!=1 else 3)
				ball(Vector3(x+(k-1)*.07,.094,z+.148),Vector3(.063,.078,.14),INK,1)
				gem(Vector3(x+(k-1)*.07,.081,z+.231),Vector3(x+(k-1)*.083,.042,z+.312),.03,IVORY,2)
		part("wing_l" if s<0. else "wing_r",Vector3(.312*s,1.212,.58))
		var pivot:=Vector3(.31*s,1.21,.58)
		for j in 17:
			var t:=j/16.
			var tip:=Vector3(s*(2.54-1.93*t*t),1.58+.37*cos(t*4.),.237-1.94*t)
			var mid:=pivot.lerp(tip,.636)+Vector3.UP*.226
			blade(pivot,mid,tip,.202,INK.lerp(copper,.23+.21*cos(j*2.)),1)
			blade(pivot,mid+Vector3.UP*.035,tip.lerp(mid,.142),.028,BRASS,2)
			blade(pivot,mid+Vector3.UP*.109,tip.lerp(mid,.89),.142,copper if j%2 else mantle,2)
		part("body")
	part("tail",Vector3(0,1.,-.881))
	tube([Vector3(0,1.,-.84),Vector3(0,1.14,-1.28),Vector3(0,1.62,-1.82),Vector3(0,1.61,-2.15),Vector3(0,1.43,-2.38)],[.146,.212,.24,.135,.007],mantle,1,18)
	for i in 12:
		var a:=TAU*i/12.
		blade(Vector3(0,1.26,-1.54),Vector3(.317*cos(a),1.57+.32*sin(a),-1.87),Vector3(.23*cos(a),1.51+.27*sin(a),-2.27),.106,copper if i%3==0 else INK,1)
