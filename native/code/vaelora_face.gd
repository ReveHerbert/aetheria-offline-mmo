extends "res://code/veil_carver.gd"
# Vaelora. All anatomy is sculpted directly in the original head and jaw
# pivots. The seven independent plates of each Rimeheart remain free to
# open in the hollow below the eye. +Z runs down the snout.
enum { SKIN, PLATE, HORN, DENTINE, THROAT, LENS, LID, RIM, SCAR, FILAMENT, ICE }
const DUSK:=Color("#485464")
const NAVY:=Color("#2b3c52")
const SLATE:=Color("#445872")
const COLD:=Color("#566c85")
const STEEL:=Color("#758595")
const RIDGE:=Color("#899cac")
const SMOKE:=Color("#545157")
const BONE:=Color("#beb194")
const LIP:=Color("#202d3f")
const SOOT:=Color("#111623")
const WATER:=Color("#6a94b4")
const ORBIT:=Vector3(.269,.096,.226)
static var library:={}
static var enamel:ShaderMaterial

static func sculpt()->Dictionary:
	if not library.is_empty():return library
	enamel=ShaderMaterial.new()
	enamel.shader=preload("res://code/vaelora_face.gdshader")
	enamel.set_shader_parameter("flake",preload("res://art/slate_scales.png"))
	enamel.set_shader_parameter("chipping",preload("res://art/ossuary_limestone.webp"))
	enamel.set_shader_parameter("grooves",preload("res://art/ossuary_limestone_normal.png"))
	enamel.set_shader_parameter("filaments",preload("res://art/membrane.webp"))
	var work:=new()
	work._cranium()
	library["Joint10"]=work.finish(enamel)
	work._lower()
	library["Joint6"]=work.finish(enamel)
	for s:float in [-1.,1.]:
		work._eye(s)
		library["Joint8" if s<0. else "Joint9"]=work.finish(enamel)
	work._crown()
	library["StormVault"]=work.finish(enamel)
	work._beard()
	library["ThroatThorns"]=work.finish(enamel)
	return library

func _eye(s:float):
	var center:=ORBIT*Vector3(s,1.,1.)
	var out:=Vector3(s*.814,.191,.524).normalized()
	var along:=Vector3(-s*.537,-.176,.841).slide(out).normalized()
	var up:=U.slide(out).slide(along).normalized()
	# The cornea is part of the skull's silhouette even from the front.
	# Rings below the lower lid sag under the weight of the brow.
	bead(center-out*.044,along*.134,up*.102,out*.06,SLATE,SKIN,.0,11)
	for j in 35:
		var u:=j/17.-1.
		var a:=sqrt(maxf(.0001,1.-u*u))
		for k in 21:
			var v:=k*.1-1.
			var y:=v*a
			var h:=sqrt(maxf(.001,1.-.81*u*u-.77*y*y))
			var bubble:=.017+.038*h
			var p:=center+along*(u*.095)+up*(.043*y)+out*bubble
			var n:=out*h+along*u*.59+up*y*.82
			put(p,n,WATER,LENS,Vector2(u,y),s)
		if j:stitch(21)
	for sign_y:float in [-1.,1.]:
		var upper:=sign_y>0.
		var crescent:=.68 if upper else .58
		var brow:=.076 if upper else .061
		# Three surfaces of one lid cross the cornea. The wet waterline
		# travels with the skin, tapering to zero at both canthi.
		for j in 35:
			var u:=j/17.-1.
			var open:=sqrt(maxf(.00001,1.-u*u))
			var height:=.049*open*crescent*(.96-.118*u+.047*sin(4.4*u+s))
			var water:=center+along*.097*u+up*height*sign_y+out*(.034+.016*open)
			for k in 9:
				var v:=k/8.
				var p:=water+up*sign_y*(.003+brow*open)*v
				p+=out*(.015*sin(PI*v)-.062*v*v+.006*open+.0019*sin(17.*u+4.1*v))
				p-=along*.011*sin(PI*v)*open
				var n:=out+up*sign_y*(-.2+1.97*v)
				var tint:=LIP.lerp(STEEL,.42+.14*sin(16.*v))
				if k==0:tint=WATER.darkened(.21)
				if k==1:tint=SOOT
				var shift:=(-height*sign_y-.007*open)*(1.-v)
				put(p,n,tint,RIM if k==0 else LID,Vector2(u,v),shift)
			if j:stitch(9)
		for f in 4:
			var arc:=PackedVector3Array()
			for i in 23:
				var u:=i/11.-1.
				var t:=sqrt(maxf(.0,1.-u*u))
				var edge:=(.045+.015*f)*t+.012
				var p:=center+along*(.129*u-.016*f)+up*sign_y*edge+out*(.034-.014*f+.008*t)
				p+=up*.003*sin(i*1.1+f)
				arc.append(p)
			cord(arc,.007,.003,NAVY,STEEL,SKIN,.008-.0015*f,.77,up,7)
	# Suborbital scales fold over the tear groove. The scarred side has
	# two shorter plates where the crescent was torn.
	for j in 9:
		var u:=j/4.-1.
		var edge:=sqrt(maxf(.0,1.-u*u))
		var a:=center+along*(u*.107)-up*(.018+.046*edge)+out*(.024+.009*edge)
		var d:=a-along*(.059+.024*cos(j*2.7))-up*.041-out*.039
		var width:=.021 if s<0. and j in [1,2] else .031
		_scute(a,a+out*.008-along*.016,d+out*.012+up*.017,d,up,width,DUSK,STEEL,8)
	# The outer shelf tilts down toward the nose. A raised tear groove
	# trails back from each eye and one healed cut interrupts the left brow.
	var front:=center+along*.081+up*.026+out*.005
	var end:=Vector3(s*.387,.179,-.112)
	curl(front,front+up*.088-along*.031,end+F*.088+U*.117,end,.022,.007,DUSK,COLD,SKIN,.054,.73,up,18,11)
	for i in 4:
		var a:=front+up*.019-along*.045*i+out*.014
		var tip:=Vector3(s*(.29+i*.027),.221+.019*i,-.039-.049*i)
		_scute(a,a+up*.061-along*.059,tip+U*.059+F*.066,tip,up,.039+.011*i,SLATE,STEEL,12)
	for i in 3:
		var a:=center-along*(.046+.011*i)-up*(.036+.012*i)
		var b:=Vector3(s*(.351+.011*i),.071-.017*i,-.097-.016*i)
		curl(a,a-along*.067+out*.039,b+U*.064,b,.006,.003,DUSK,COLD,SKIN,.013,.59,up,11)
	if s<0.:
		var a:=center+up*.042-along*.041+out*.047
		var b:=Vector3(-.195,.294,.105)
		curl(a,a+up*.047+along*.042,b+F*.116-R*.011,b,.004,.002,SMOKE,STEEL,SCAR,.006,.51,along,12)
		curl(a+R*.014,a+up*.034+along*.032,b+F*.105,b,.003,.001,COLD,SLATE,SCAR,.002,.67,along,10)

# A convex lozenge with two rough side channels, chipped shoulders and
# an underside. The overlapping edge has real depth in profile.
func _scute(a:Vector3,b:Vector3,c:Vector3,d:Vector3,wide:Vector3,w:float,root:Color,tip:Color,steps:=9):
	var salt:=a.dot(Vector3(29.83,41.57,-13.7))
	for i in steps+1:
		var t:=float(i)/steps
		var spine:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		if absf(axis.dot(wide))>.971:wide=F if absf(axis.z)<.83 else R
		wide=wide.slide(axis).normalized()
		var up:=axis.cross(wide)
		var radius:=w*(.057+.47*(1.-t)+.527*sin(pow(t,.71)*PI))
		radius*=1.+.081*sin(19.*t+salt)+.047*cos(37.*t+1.37*salt)
		for j in 12:
			var theta:=TAU*j/12.
			var x:=cos(theta)
			var y:=sin(theta)
			var cov:=.21+.32*(1.-absf(x))
			var cut:=.71 if i==steps-3 and (j==0 or j==11) else 1.
			var p:=spine+radius*(wide*x*cut+up*y*cov)
			var n:=wide*x+up*y/cov+axis*(.17*t)
			var pigment:=root.lerp(tip,smoothstep(.04,1.,t)*(.69+.112*cos(salt)))
			if j%3:pigment=pigment.darkened(.13)
			put(p,n,pigment,PLATE,Vector2(t,x),salt)
		if i:stitch(12,true)

func _cranium():
	loft([Vector4(-.383,.022,.072,.062),Vector4(-.278,.036,.221,.199),
		Vector4(-.143,.047,.317,.231),Vector4(-.025,.052,.334,.242),
		Vector4(.101,.044,.305,.212),Vector4(.214,.035,.272,.17),
		Vector4(.317,.017,.24,.15),Vector4(.429,.009,.211,.134),
		Vector4(.55,-.006,.187,.116),Vector4(.66,-.018,.152,.093),
		Vector4(.747,-.041,.087,.072),Vector4(.797,-.091,.033,.043),
		Vector4(.811,-.122,.01,.014)],4,49,NAVY,LIP,SKIN,.86)
	# Old layers along the nasal bridge. The ridges fall away from the
	# overhanging nasal hook, leaving a hollow for each breathing slit.
	for i in 10:
		var f:=i/9.
		var z:=.686-.79*f
		var h:=.066+.218*f
		var p:=Vector3(.0,h-.016,z)
		var end:=p+Vector3(.009*sin(i*3.1),.061+.086*f,-.128-.127*f)
		_scute(p,p+U*.064,end+F*.07-U*.046,end,R,.055+.065*f,DUSK,STEEL,12)
	for s:float in [-1.,1.]:
		for i in 5:
			var f:=i/4.
			var a:=Vector3((.072+.102*f)*s,.032+.048*f,.629-.288*f)
			var tip:=Vector3((.132+.051*f)*s,.141+.061*f,.49-.316*f)
			_scute(a,a+U*.084,tip+F*.072,tip,R,.049+.031*f,DUSK,COLD,10)
		_nostril(s)
		_gums(s)
		# Behind the eye the anatomy breaks up into ragged weather-beaten
		# scutes. Pull the roots back to leave room for the opening rime gill.
		for i in 6:
			var f:=i/5.
			var start:=Vector3(.282*s,.184-.265*f,-.076-.048*f)
			var end:=Vector3((.55+.093*sin(i*3.67))*s,.388-.623*f,-.41+.129*sin(i*.88))
			_scute(start,start+R*s*.181-U*.041,end+F*.109-U*.057,end,U,.097-.031*f,NAVY,COLD,13)
		for i in 4:
			var a:=Vector3(s*(.272+.013*i),.067-.067*i,-.083)
			var d:=Vector3(s*(.54+.046*i),.19-.097*i,-.637+.03*i)
			_scute(a,a+R*.183*s,d+F*.18-U*.066,d,U,.106-.01*i,SLATE,STEEL,12)
	curl(Vector3(.0,.037,.642),Vector3(.0,.005,.807),Vector3(.0,-.076,.838),
		Vector3(.0,-.185,.811),.076,.003,DUSK,STEEL,HORN,.015,.81,R,19,15)

func _nostril(s:float):
	var center:=Vector3(.133*s,.012,.681)
	var out:=Vector3(s*.619,.376,.634).normalized()
	var x:=Vector3(.307*s,.702,-.68).slide(out).normalized()
	var y:=x.cross(out)
	bead(center-out*.009,x*.069,y*.035,out*.025,SOOT,THROAT,.0,9)
	var channel:=PackedVector3Array()
	for i in 29:
		var a:=TAU*i/28.
		channel.append(center+out*.014+x*.061*cos(a)+y*.031*sin(a)*(.92+.21*cos(a)))
	cord(channel,.009,.008,COLD,SLATE,SKIN,.007,.67,out,8)
	for j in 3:
		var a:=center-x*.047+y*s*(.029+.014*j)
		curl(a,a+U*.054+R*s*.027,a+x*.096,a+Vector3(.017*s,.089,-.142),.003,.002,DUSK,COLD,SKIN,.008)

func _gums(s:float):
	var a:=Vector3(.247*s,-.067,.214)
	var b:=Vector3(.13*s,-.102,.704)
	curl(a,Vector3(.237*s,-.076,.38),Vector3(.166*s,-.114,.611),b,.041,.018,LIP,DUSK,SKIN,.014,.68,U,17,9)
	curl(a-U*.036,Vector3(.229*s,-.117,.38),Vector3(.162*s,-.143,.61),b-U*.024,.012,.007,SOOT,LIP,THROAT,.009)
	for i in 8:
		var t:=i/7.
		var start:=a.lerp(b,t)+R*(.013*s*sin(t*PI))-U*.017
		var n:float=.083+.083*pow(absf(sin(i*1.47+s*.18)),4.)
		if i==5 and s<0.:n*=.36
		var tip:=start-U*n-F*.038+R*.006*s
		curl(start,start+R*.037*s-U*n*.33,tip+U*.037+F*.025,tip,.021,.002,SMOKE,BONE,DENTINE,.004,.83,R,12,9)
		bead(start+U*.011,R*.029,U*.031,F*.031,DUSK,SKIN,.0,5)

func _lower():
	loft([Vector4(-.133,-.047,.063,.071),Vector4(-.057,-.054,.182,.101),
		Vector4(.039,-.073,.223,.118),Vector4(.157,-.092,.218,.092),
		Vector4(.291,-.098,.189,.067),Vector4(.432,-.086,.164,.056),
		Vector4(.571,-.081,.143,.055),Vector4(.689,-.079,.096,.056),
		Vector4(.75,-.086,.051,.041),Vector4(.795,-.1,.003,.008)],4,37,NAVY,LIP,SKIN,.87)
	bead(Vector3(.0,-.045,.382),R*.14,U*.029,F*.331,SOOT,THROAT)
	for s:float in [-1.,1.]:
		var root:=Vector3(.191*s,-.038,.117)
		var end:=Vector3(.089*s,-.034,.671)
		curl(root,root+F*.148+R*.037*s,end-F*.221+R*.087*s,end,.024,.015,DUSK,LIP,SKIN,.006,.69,R,16)
		for j in 8:
			var t:=j/7.
			var p:=root.lerp(end,t)+R*.021*s-U*.027
			var tip:=p+Vector3(.042*s,-.103+.054*t,-.144)
			_scute(p,p+R*.053*s,tip+U*.013+F*.036,tip,U,.045-.012*t,NAVY,COLD,8)

func _beard():
	for s:float in [-1.,1.]:
		for i in 6:
			var f:=i/5.
			var start:=Vector3(s*(.19-.102*f),-.105,.119+.535*f)
			var tip:=start+Vector3(s*(.172-.132*f),-.181+.054*f+.039*cos(i*4.77),-.28+.173*f)
			_scute(start,start-U*.097+F*.012,tip+F*.104,tip,R,.049-.012*f,DUSK,STEEL)
		for i in 5:
			var f:=i/4.
			var root:=Vector3(s*(.174-.053*f),-.12,.136+.24*f)
			var tip:=Vector3(s*(.35+.061*i),-.57-.063*sin(1.7*i),-.71+.086*i)
			curl(root,root+Vector3(.196*s,-.19,-.06),tip+F*.267+U*.257,tip,
				.009,.0009,DUSK,RIDGE,FILAMENT,.0,.67,R,19,6,.0,1.)
		var chin:=Vector3(s*.056,-.114,.662)
		curl(chin,chin-U*.114,chin-U*.136-F*.213,chin-U*.164-F*.176,.033,.002,NAVY,STEEL,HORN)

# A longitudinally furrowed horn with old growth rings. The far tip
# broke years ago. A dark worn stub interrupts the paired silhouette.
func _horn(a:Vector3,b:Vector3,c:Vector3,d:Vector3,w:float,scar:bool):
	var wide:=R
	for j in 40:
		var step:=j/39.
		var t:=step
		if scar and j>=30:t=.77+.071*(j-30)/9.
		var p:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		wide=wide.slide(axis).normalized()
		var up:=axis.cross(wide)
		var r:float=w*(.013+pow(1.-t,.78)*(.92+.13*sin(t*PI)+.061*sin(48.*t)))
		if scar and j>36:r*=maxf(.015,1.-(j-36)*.33)
		for k in 21:
			var v:=k/21.
			var theta:=TAU*v+.36*t+.04*sin(t*19.)
			var x:=wide*cos(theta)
			var y:=up*sin(theta)
			var n:=x+y*1.17
			var chisel:=.94+.086*sin(theta*7.+t*.73)+.047*cos(theta*12.-t*.71)
			var offset:=r*chisel*(x+y*.83)
			var cap:=smoothstep(.76,.845,t) if scar else .0
			var point:=p+offset+axis*cap*.041*cos(theta*2.7+.66)
			var tint:=LIP.lerp(COLD,.39*t+.157*(k%3))
			if scar:tint=tint.lerp(BONE,cap*.74)
			put(point,n+axis*.14,tint,HORN,Vector2(t,v),cap)
		if j:stitch(21,true)

func _crown():
	for s:float in [-1.,1.]:
		var root:=Vector3(s*.189,.167,.033)
		var tip:=Vector3(s*.831,.676+.042*s,-1.288)
		_horn(root,Vector3(s*.303,.471,-.141),Vector3(s*.654,.81,-.726),tip,.17,s>0.)
		_horn(root+Vector3(-s*.083,.013,.046),Vector3(s*.134,.42,-.151),Vector3(s*.16,.37,-.43),Vector3(s*.131,.699,-.613),.083,false)
		# Swept, layered vault ribs. Several are long enough to pull away
		# from the trunk, exposing the sliver of sky under the broken arch.
		for i in 6:
			var t:=i/5.
			var p:=Vector3(s*(.221+.105*t),.223+.176*t,.144-.412*t)
			var end:=Vector3(s*(.476+.042*i),.52+.079*sin(i*1.63)+.079*t,-.291-.131*i)
			_scute(p,p+U*.16-R*s*.018,end+F*.22-U*.147,end,R,.091-.017*t,DUSK,STEEL,14)
			if i%2==0:
				var across:=Vector3(.045*s,.043,-.021)
				curl(p,p+U*.171,end+F*.157+across,end,.026,.002,NAVY,STEEL,HORN,.003,.63,U,12)
		for i in 5:
			var p:=Vector3(s*(.192+.03*i),.215+.017*i,.12-.097*i)
			var end:=p+Vector3(.347*s,.133+.04*sin(i),-.476-.064*i)
			_scute(p,p+R*.128*s+U*.102,end+F*.221+U*.141,end,U,.075+.01*i,NAVY,COLD,12)
		for i in 4:
			var p:=Vector3(.278*s,.132-.023*i,-.063-.027*i)
			var end:=p+Vector3((.393+.051*i)*s,.16-.092*i,-.661-.057*i)
			curl(p,p+R*.214*s+U*.076,end+F*.268+U*.11,end,.012,.001,COLD,STEEL,FILAMENT,.003,.57,U,20,5,.0,1.)
	for i in 4:
		var p:=Vector3(.0,.215+.02*i,.196-.126*i)
		var d:=p+Vector3(.027*sin(i*2.),.191+.107*sin(.41+1.81*i),-.299-.087*i)
		_scute(p,p+U*.152,d+F*.13-U*.156,d,R,.079,NAVY,COLD,10)
