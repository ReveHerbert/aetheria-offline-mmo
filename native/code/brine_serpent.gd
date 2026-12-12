extends "res://code/brine_anatomy.gd"

# Brine Serpent, wild rig beastS. The weight of the animal lies in a tight
# rising S. Two pectoral fans carry its body on the old swimming tracks.
const FIN:=[^"Joint3/Joint4",^"Joint6/Joint7"]
const STERN:=Color("1b3444")
const NACRE:=Color("a7b3af")
const GREY:=Color("707f86")
const HUSH:=Color("4e7578")
const JET:=Color("172835")
const TEAL:=Color("619592")
const SPINE:=[
	[1.141,.968,-3.104,.009,.014],[.972,.816,-3.002,.063,.071],
	[.812,.592,-2.833,.099,.111],[.574,.388,-2.708,.113,.132],
	[.249,.319,-2.657,.137,.159],[-.182,.297,-2.641,.16,.172],
	[-.582,.311,-2.444,.201,.19],[-.79,.366,-2.037,.217,.217],
	[-.803,.426,-1.591,.234,.245],[-.643,.502,-1.146,.269,.306],
	[-.37,.594,-.842,.295,.339],[-.074,.678,-.645,.324,.351],
	[.108,.771,-.407,.374,.387],[.144,.863,-.183,.397,.426],
	[.074,.972,.091,.453,.475],[.0,1.127,.287,.467,.459],
	[-.025,1.316,.377,.402,.41],[-.035,1.49,.446,.317,.347],
	[-.026,1.649,.563,.29,.298],[.0,1.788,.741,.27,.273],
	[.0,1.88,.94,.229,.237],[.0,1.924,1.106,.151,.133]
]
static var ink:ShaderMaterial
static var parts:={}
static var skull:ArrayMesh
static var jaw:ArrayMesh

static func dress(figure:Node3D) -> void:
	if parts.is_empty():
		var mason:=new()
		mason._shape()
	var chest:=figure.get_node("Joint0/Joint1") as Node3D
	var tide:=_muscles(figure,"BrineTide",ink,jaw,Vector3(.0,1.886,1.312),.215)
	tide.crown(chest,skull)
	_mount(chest,parts,tide)
	for i in 2:
		var lens:=chest.get_node("Joint2" if i==0 else "Joint5") as MeshInstance3D
		lens.scale*=.246
		lens.position=Vector3(-.105 if i==0 else .105,2.034,1.256)
		lens.material_override=tide.skin

func _shape():
	ink=_skin(true)
	_begin(ink)
	_neck(SPINE,STERN,Mark.HIDE,38)
	_scutes()
	_sounding_comb()
	_fluke()
	parts[^"Joint8"]=_done()
	_begin(ink)
	_thinker()
	skull=_done()
	_begin(ink)
	_chin()
	jaw=_done()
	for i in 2:
		_begin(ink)
		_pectoral(-1. if i==0 else 1.)
		parts[FIN[i]]=_done()

# Thin, overlapping transverse plates follow the changing tangent of the
# neck. Each half winds back toward a line of tiny vents at the throat.
func _scutes():
	var wide:=Vector3.RIGHT
	for i in range(2,20):
		var r:Array=SPINE[i]
		var point:=Vector3(r[0],r[1],r[2])
		var prev:Array=SPINE[i-1]
		var after:Array=SPINE[i+1]
		var axis:=Vector3(after[0]-prev[0],after[1]-prev[1],after[2]-prev[2]).normalized()
		wide=wide.slide(axis).normalized()
		var up:=axis.cross(wide)
		var breadth:float=r[3]
		var height:float=r[4]
		var growth:=smoothstep(.078,.444,breadth)
		for s:float in [-1.,1.]:
			# The rear body has one leading row. Three spreading rows
			# develop under the gills, but leave the flipper sockets free.
			for row in (3 if i>11 else 2 if i>6 else 1):
				var t:=sin(i*4.44+row*.771+s*.801)
				var angle:=s*(.47+row*.523+.076*t)
				var n:=wide*sin(angle)+up*cos(angle)
				var w:=.056+.091*growth
				var p:=point+(wide*breadth*sin(angle)+up*height*cos(angle))*.898
				var d:=-axis*(.206+.188*growth+.077*t)+n*(.047+.097*growth)
				var hook:=wide*s*.041
				_sickle(p,p+d*.28+n*w,p+d*.68+hook+n*.091,p+d+hook,n,w,.037+.039*growth,HUSH,9,10,Mark.MASK,.083)
				if row==0 and i>6:
					_sickle(p,p+d*.21+n*(w+.043),p+d*.66+n*.137+hook,p+d+hook+n*.017,n,.016,.018,GREY,9,8,Mark.RIM)
			if i>12:
				var p:=point-up*height*.872
				var n:=-up*.69+s*wide*.47
				var d:=-axis*.158+wide*s*breadth
				_sickle(p,p+d*.27-up*.113,p+d*.72-up*.114,p+d+up*.065,n,.139,.058,HUSH,15,12,Mark.THROAT)
		if i>12:
			var p:=point-up*height*.947
			_sickle(p,p-up*.059-axis*.083,p-up*.043-axis*.138,p-axis*.179,-up,.031,.023,TEAL,12,10,Mark.GLOW)

# A narrow dorsal comb of joined fin rays. Stretch membranes between
# exact cubic bones so they remain connected when the tail flexes.
func _fan_web(base:Vector3,tips:Array,bend:Vector3,out:Vector3,wide:float,tone:Color,seed:float,fullness:float):
	for i in tips.size():
		var end:Vector3=tips[i]
		var a:=base.lerp(end,.33)+bend
		var b:=base.lerp(end,.71)+bend*.35
		var size:=wide*(1. if i==0 or i==tips.size()-1 else .641+.144*cos(i*4.11))
		_reed([base,a,b,end],size,.003,tone,Mark.MASK,19,8)
		if i:
			_panel(base,tips[i-1],end,bend,seed+.8*i,fullness,.188,.041)
		if i%2==0:
			var root:=base.bezier_interpolate(a,b,end,.233)
			_sickle(root,root.lerp(b,.55)+out*.023,b+out*.019,end+end.direction_to(b)*-.064,out,size*.41,size*.33,HUSH,14,8,Mark.RIM)

func _sounding_comb():
	var root:=Vector3(-.023,1.283,.241)
	var tips:=[Vector3(-.037,1.867,.664),Vector3(-.114,2.129,.287),Vector3(-.19,2.066,-.139),
		Vector3(-.16,1.796,-.525),Vector3(.045,1.573,-.791),Vector3(.114,1.423,-.99),
		Vector3(-.052,1.264,-1.218),Vector3(-.276,.979,-1.276),Vector3(-.056,.947,-.613)]
	_fan_web(root,tips,Vector3(.015,.237,-.011),Vector3.RIGHT,.056,STERN,.25,.061)
	for i in range(5,13):
		var r:Array=SPINE[i]
		var p:=Vector3(r[0],r[1]+r[4]*.766,r[2])
		var t:=i/12.
		var q:Array=SPINE[i-1]
		var end:=Vector3(q[0],p.y+.11+.136*t+.064*cos(i*2.7),q[2]-.073)
		_sickle(p,p+Vector3(.0,.088,-.032),p.lerp(end,.67)+Vector3(.013,.079,.0),end,Vector3.UP,.055,.064,SKIN,11,10,Mark.MASK)

func _fluke():
	# One lobe is long and fine. The trailing lobe is shorter, partly
	# folded back and nicked along its pale leading ray.
	var root:=Vector3(.727,.512,-2.781)
	var tips:=[Vector3(.851,1.351,-2.964),Vector3(1.047,1.286,-3.167),
		Vector3(1.213,1.102,-3.336),Vector3(1.355,.815,-3.336),Vector3(1.452,.551,-3.221),
		Vector3(1.436,.283,-3.041),Vector3(1.332,.184,-2.67)]
	var bow:=Vector3(-.058,.136,-.113)
	_fan_web(root,tips,bow,Vector3(.64,.058,.74),.062,STERN,3.8,.062)
	_sickle(root,Vector3(.644,.94,-2.882),Vector3(.821,1.286,-3.068),Vector3(.946,1.441,-3.016),Vector3.RIGHT,.085,.057,HUSH,18,12,Mark.KERATIN,.239)
	for i in 4:
		var from:Vector3=tips[i+1]
		var tip:=from+Vector3(.151,.238-.124*i,-.192)
		_reed([from,from.lerp(tip,.51)+Vector3(.0,.027,.0),tip,tip+Vector3(.034,.076,-.155)],.009,.0004,HUSH,Mark.WHISKER,16,6,true)

func _pectoral(s:float):
	var tips:=[Vector3(s*1.22,.43,.207),Vector3(s*1.394,.228,-.119),Vector3(s*1.378,.015,-.483),
		Vector3(s*1.292,-.087,-.839),Vector3(s*1.122,-.132,-1.176),Vector3(s*.813,-.156,-1.409),
		Vector3(s*.512,-.124,-1.446),Vector3(s*.197,-.103,-1.224),Vector3(-.075*s,-.072,-.638)]
	var rise:=Vector3(s*.118,.264,.049)
	_fan_web(Vector3.ZERO,tips,rise,Vector3.UP,.109,SKIN,2.15*s,.094)
	var finger:Vector3=tips[0]
	var a:=finger*.33+rise
	var b:=finger*.71+rise*.35
	_sickle(Vector3(-.024*s,-.017,.0),a,b+Vector3(.0,.037,.021),finger+Vector3(.111*s,.151,-.086),Vector3.UP,.136,.092,STERN,23,14,Mark.MASK)
	for i in 5:
		var p:=Vector3.ZERO.bezier_interpolate(a,b,finger,.074+.136*i)
		var d:=Vector3(s*(.29-.017*i),.099-.012*i,.041-.033*i)
		_sickle(p,p+d*.33+Vector3(.0,.076,.054),p+d*.731+Vector3(.0,.052,.071),p+d,Vector3(.0,.84,.48),.094-.007*i,.056,SCUTE,14,10,Mark.KERATIN,.164)
	# Glass filaments trail the broken edges; never grow the single fan
	# into a wing large enough to hide a neighbouring enemy's hit shape.
	for i in range(2,7):
		var p:Vector3=tips[i]
		var q:=p+Vector3(.147*s,.053,-.325)
		_reed([p,p.lerp(q,.51)+Vector3(.0,-.077,.057),q,q+Vector3(-.142*s,.117,-.183)],.009,.0002,TEAL,Mark.WHISKER,16,6,true)

func _thinker():
	# Recess the neck inside a muscular nuchal collar that can turn
	# without exposing its cut surface. The nose is long and slightly
	# downturned. A loose cheek keeps the eye unhurried and watchful.
	_neck([[.0,1.716,.617,.131,.116],[.0,1.883,.854,.286,.274],[.0,2.002,1.016,.296,.298],
		[.0,2.084,1.218,.352,.272],[.0,2.064,1.4,.336,.258],[.0,2.026,1.541,.26,.196],
		[.0,1.982,1.699,.195,.143],[.0,1.941,1.88,.174,.121],[.0,1.923,2.021,.18,.114],
		[.0,1.89,2.126,.111,.084],[.0,1.836,2.18,.042,.053],[.0,1.787,2.195,.006,.007]],HUSH,Mark.MASK,36)
	_neck([[0,1.848,1.215,.137,.094],[0,1.841,1.541,.206,.083],
		[0,1.837,1.737,.142,.053],[0,1.825,2.042,.147,.05],[0,1.809,2.133,.026,.008]],NIGHT,Mark.INK,24)
	for s:float in [-1.,1.]:
		_lyre(s)
		_witness(s)
		_narial(Vector3(s*.148,1.951,2.071),s,Vector3(s*.72,.41,.58),.062)
		var nozzle:=Vector3(s*.047,1.927,2.047)
		_sickle(nozzle,nozzle+Vector3(s*.083,.139,-.086),Vector3(s*.132,2.092,1.77),Vector3(s*.126,2.237,1.495),Vector3(s*.44,.846,.07),.049,.039,GREY,17,12,Mark.MASK,.091)
		_neck([[.122*s,1.994,1.321,.087,.11],[.176*s,1.948,1.494,.084,.11],
			[.151*s,1.919,1.646,.074,.108],[.133*s,1.9,1.806,.063,.103],
			[.106*s,1.887,1.976,.061,.084],[.069*s,1.874,2.091,.055,.07],
			[.017*s,1.861,2.136,.032,.048]],BROW,Mark.MASK,22)
		# The recurved fangs fold outside the narrower lower lip. Their
		# swept points remain visible even with the jaw fully closed.
		for i in 4:
			var p:=Vector3(s*(.216-.019*i),1.89-.015*i,1.592+.122*i)
			var reach:=.148+.034*cos(3.41*i+.16*s)
			_sickle(p,p+Vector3(s*.049,-.038,.017),p+Vector3(.058*s,-reach*.734,.025),
				p+Vector3(.036*s,-reach,-.037),Vector3(s,.11,.053),.023,.022,GREY,16,12,Mark.BONE)
		# Paired sensory whiskers spring from opposite sides of the snout.
		for i in 3:
			var p:=Vector3(s*(.112+.018*i),1.89+.017*i,2.016-.106*i)
			var end:=Vector3(s*(1.171+.127*i),1.318+.179*i+.081*s,.946-.21*i)
			_reed([p,p+Vector3(.364*s,.013+.092*i,.151),Vector3(.921*s,1.449+.121*i,1.847-.088*i),end],
				.008-.001*i,.0002,HUSH,Mark.WHISKER,27,6,true)
	for j in 3:
		var p:=Vector3(.0,2.028+.076*j,1.841-.177*j)
		_sickle(p,p+Vector3(.0,.124,-.121),p+Vector3(.0,.199,-.292),p+Vector3(.0,.314+.085*j,-.449),Vector3.UP,.073+.014*j,.068,STERN,14,12,Mark.MASK)

func _witness(s:float):
	var eye:=Vector3(s*.309,2.099,1.478)
	var normal:=Vector3(s*.799,.081,.598)
	_gaze(eye,s,normal,.128,.049,.043,.018)
	var rim:=Vector3(s*.103,2.038,1.691)
	_sickle(rim,Vector3(s*.303,2.221,1.589),Vector3(s*.423,2.236,1.368),Vector3(s*.529,2.224,1.083),normal,.059,.054,BROW,22,14,Mark.MASK)
	_sickle(Vector3(s*.096,2.087,1.689),Vector3(s*.219,2.217,1.544),Vector3(s*.414,2.287,1.364),Vector3(s*.591,2.38,1.06),Vector3(s,.55,.06),.068,.055,SCUTE,19,12,Mark.KERATIN,.18)
	_sickle(Vector3(s*.127,1.908,1.635),Vector3(s*.326,1.948,1.489),Vector3(s*.444,2.016,1.23),Vector3(s*.775,2.115,.922),normal,.072,.054,BROW,18,12,Mark.MASK)
	# Vary the shape of the plates behind each eye. The gill cover is
	# chipped on the seaward side, with a smaller inner fan beneath.
	var root:=Vector3(s*.213,2.007,1.257)
	var tips:=[Vector3(.784*s,2.338,.718),Vector3(.981*s,2.118,.477),
		Vector3(.992*s,1.833,.413),Vector3(.84*s,1.594,.465),Vector3(.711*s,1.397,.661)]
	_fan_web(root,tips,Vector3(.124*s,.057,-.054),Vector3(s,.16,.09),.058,STERN,5.711*s,.037)
	for j in 5:
		var p:=root+Vector3(.011*s,.196-.089*j,.053+.031*j)
		var end:Vector3=tips[j]
		var a:=p+Vector3(.269*s,.154-.044*j,-.101)
		var b:=p.lerp(end,.751)+Vector3(.0,.071,-.016)
		_sickle(p,a,b,end,normal,.129-.011*j,.07-.005*j,HUSH,16,12,Mark.MASK,.22)
		_sickle(p,a+normal*.057,b+normal*.026,end+normal*.036,normal,.015,.013,SCUTE,13,8,Mark.RIM)
	for j in 4:
		var p:=Vector3(s*.197,1.94-.031*j,1.341-.134*j)
		var d:=Vector3(.356*s,-.358-.027*j,-.313)
		_reed([p,p+d*.33+Vector3(.119*s,-.039,.021),p+d*.81,p+d],.013,.002,TEAL,Mark.WHISKER,17,6,true)

func _lyre(s:float):
	var root:=Vector3(.179*s,2.211,1.264)
	var crown:=Vector3(1.204*s,2.38,1.04)
	var bow:=Vector3(1.036*s,3.004,.502)
	var point:=Vector3((.657+.039*s)*s,3.174-.096*s,.165)
	var out:=Vector3(s*.944,.138,.37)
	_sickle(root,crown,bow,point,out,.136,.131,GREY,39,22,Mark.KERATIN,.142)
	# Raised fluting splits into two narrow prongs halfway around each
	# arc, exposing an open pocket of air between the mother-of-pearl ribs.
	_sickle(root,crown+Vector3(.037*s,.169,.05),bow+Vector3(-.129*s,-.063,.0),point+Vector3(.036*s,-.185,.044),out,.08,.096,STERN,30,16,Mark.KERATIN,.163)
	_sickle(root,Vector3(.533*s,2.417,1.161),Vector3(.581*s,2.778,.703),Vector3(.319*s,2.974,.531),out,.124,.088,SKIN,26,14,Mark.KERATIN,.12)
	_sickle(root,Vector3(.263*s,2.501,1.027),Vector3(.176*s,2.696,.741),Vector3(.09*s,2.833,.537),out,.078,.073,HUSH,24,12,Mark.KERATIN,.171)
	for j in 5:
		var v:=.126+.112*j
		var p:=root.bezier_interpolate(crown,bow,point,v)
		var axis:=root.bezier_derivative(crown,bow,point,v).normalized()
		var reach:=.153+.038*sin(12.61*v)
		_sickle(p,p+axis*reach*.296+out*.091,p+axis*reach*.83+out*.119,p+axis*reach+out*.084,Vector3.BACK,.064,.043,STERN,12,10,Mark.MASK,.31)

func _chin():
	_neck([[0,1.857,1.133,.104,.099],[0,1.847,1.27,.268,.127],[0,1.798,1.483,.236,.119],
		[0,1.774,1.664,.171,.09],[0,1.761,1.881,.151,.078],[0,1.755,2.041,.149,.061],
		[0,1.772,2.126,.098,.041],[0,1.776,2.152,.008,.008]],BROW,Mark.MASK,28)
	for s:float in [-1.,1.]:
		var root:=Vector3(.107*s,1.739,1.994)
		_sickle(root,root+Vector3(.082*s,-.033,-.157),Vector3(.263*s,1.662,1.476),Vector3(.406*s,1.795,1.209),Vector3(s,-.59,.094),.076,.071,HUSH,17,12,Mark.MASK)
		for j in 5:
			var p:=Vector3(.036*s,1.727,2.041-.088*j)
			var bend:=sin(2.81*j+1.156*s)
			var end:=Vector3((.266+.074*j+.092*bend)*s,.862+.073*j+.117*bend,.837-.11*j+.109*s)
			_reed([p,p+Vector3((.134+.049*bend)*s,-.271,.085),Vector3((.338+.074*bend)*s,.992+.065*j,1.596+.213*bend),end],
				.019-.0025*j,.0002,BROW,Mark.WHISKER,24,8,true)
