extends "res://code/legend_form.gd"
const _GIRDLE=preload("res://code/dragon_girdle.gd")

# A spine in saddle space. The balance point stays under the Wizard even on
# the long-necked drakes. Forearms become wings on the wyvern and both birds.
const _ENAMEL := [
	["08121c","1e3741","68858c","a4b5ac","72ecd8","294957"],
	["110f16","302733","696161","a0937e","bd8ec9","443c51"],
	["0b1423","253c56","638ba7","b1c6cd","85cddf","28455f"],
	["202539","586171","9babb4","cfcec1","c4d2e6","454b58"],
	["0d1017","282834","725c82","957255","c097d8","42334f"],
	["0b1421","203747","457479","afae85","c3eacf","2d444b"],
	["101b23","1d3639","407568","a6936e","bdd3ac","384340"]
]
const _BLACK := Color("#090b19")
const _BONE := Color("#b2a288")
const _BRASS := Color("#725337")
const _STEEL := Color("#8da7b7")

var _breed:int
var _dark:Color
var _base:Color
var _light:Color
var _edge:Color
var _soul:Color
var _under:Color
var _skin:int
var _bird:bool
var _bone:bool
var _biped:bool
var _head:Vector3
var _cervical:Array[Vector3]=[]
var _breadth:Array[Vector2]=[]

func sculpt(id:int) -> void:
	_breed=id
	var hues:Array=_ENAMEL[id-12]
	_dark=Color(hues[0])
	_base=Color(hues[1])
	_light=Color(hues[2])
	_edge=Color(hues[3])
	_soul=Color(hues[4])
	_under=Color(hues[5])
	_bird=id>=17
	_bone=id==13
	_biped=_bird or id==15
	_skin=5 if _bird or id==15 else (6 if id==12 else (8 if id==13 or id==16 else 0))
	_head=[Vector3(0,1.181,2.254),Vector3(0,1.116,2.541),Vector3(0,1.131,2.341),
			Vector3(0,1.161,2.496),Vector3(0,1.183,3.019),Vector3(0,1.98,1.12),Vector3(0,2.17,1.15)][id-12]
	part("body")
	if not _bird:_profile()
	_trunk()
	if _bird:_beak()
	else:_muzzle()
	for side:float in [-1.,1.]:
		_watch(side)
		if _bird:
			_coronet(side)
			_ruff(side)
		else:
			_brow(side)
			_gill(side)
		# Each pair of blades grows out of a separate breast plate.
		_gorget(side)
	for side:float in [-1.,1.]:
		if not _biped:_leg(side,true)
		_leg(side,false)
		_wing(side)
	if _bird:_train()
	elif _breed==16:_mineral_river()
	else:_tail_spine()
	part("body")
	if not _bird:
		var points:PackedVector3Array=_active.p
		for i in points.size():points[i]=_GIRDLE.barrel(points[i])
		_active.p=points

# Keep the original low skull line and the wing, sail and saddle anchors
# together. The legs have their own load-bearing pivots at the new height.
func finish()->Dictionary:
	var pieces:=super.finish()
	if not _bird:
		for key:String in pieces:
			if key.begins_with("leg_"):continue
			pieces[key][1]+=Vector3.UP*(.38 if key=="tail" else .30)
			if key=="tail":pieces[key][1]-=_GIRDLE.HIND
			elif key.begins_with("wing_") or key.begins_with("sail_"):pieces[key][1]+=_GIRDLE.FRONT
	return pieces

# Measured from the forward edge of the shoulder girdle to the occiput.
# The heavy ventral mass leaves the breast first. The nape then carries a
# shallow arch over the narrow throat before fanning into the jaw hinge.
func _profile()->void:
	_cervical.clear()
	_breadth.clear()
	var broad:=_breed in [14,16]
	var root:=Vector3(0,1.055,.52)
	var rise:=.041 if _breed==16 else (.018 if _breed==15 else .0)
	var chest:=1.18 if broad else 1.
	var girth:=1.106 if broad else (.943 if _breed==15 else 1.)
	var knots:=[
		Vector4(.0,.0,.49*chest,.419),
		Vector4(.124,-.026,.428*chest,.39),
		Vector4(.236,-.055,.347*girth,.335),
		Vector4(.354,-.053,.286*girth,.283),
		Vector4(.48,-.008,.245*girth,.242),
		Vector4(.611,.063+rise,.216*girth,.211),
		Vector4(.732,.099+rise,.202*girth,.194),
		Vector4(.844,.073,.213*girth,.202),
		Vector4(.931,.018,.242*girth,.214),
		Vector4(1.,.0,.141,.129)]
	for k:Vector4 in knots:
		var center:=root.lerp(_head,k.x)+Vector3.UP*k.y
		if _bone:center.y+=.17*pow(1.-k.x,2.)
		_cervical.append(center)
		_breadth.append(Vector2(k.z,k.w))

func _center_at(t:float)->Vector3:
	var last:=_cervical.size()-1
	var f:=clampf(t,.0,1.)*last
	var i:=mini(floori(f),last-1)
	return _cervical[i].cubic_interpolate(_cervical[i+1],_cervical[maxi(0,i-1)],_cervical[mini(i+2,last)],f-i)

func _section_at(t:float)->Vector2:
	var last:=_breadth.size()-1
	var f:=clampf(t,.0,1.)*last
	var i:=mini(floori(f),last-1)
	return _breadth[i].lerp(_breadth[i+1],f-i)

func _along(t:float)->Vector3:
	return _center_at(t-.012).direction_to(_center_at(t+.012))

# A long mass beneath the jaw and a much flatter strap running from the
# shoulder blade to the ear. Both surfaces sink into the body at the ends.
func _tendons(side:float)->void:
	for lane in 2:
		var spine:=[]
		var sizes:=[]
		for i in 10:
			var t:=.021+.102*i
			var lift:=_along(t).cross(Vector3.RIGHT)
			var width:=_section_at(t)
			var phase:=(-.486+.418*t) if lane==0 else (.21+.469*t)
			var root:=_center_at(t)+Vector3.RIGHT*side*width.x*cos(phase)*.868+lift*width.y*sin(phase)*.86
			spine.append(root)
			var swell:=.18+.82*sin(PI*i/9.)
			sizes.append(Vector2(width.x*(.216 if lane==0 else .19),width.y*.319)*swell)
		tube(spine,sizes,_base.lerp(_under if lane==0 else _light,.24),_skin,10)
	# A broken line of small protective scales follows the lower masseter
	# into the shoulder, dissolving into the larger shields underneath.
	for j in 13:
		var t:=.132+.061*j
		var tangent:=_along(t)
		var lift:=tangent.cross(Vector3.RIGHT)
		var width:=_section_at(t)
		var phase:=-.464+.412*t+.044*sin(j*2.7)
		var normal:=Vector3.RIGHT*side*cos(phase)+lift*sin(phase)
		var p:=_center_at(t)+Vector3.RIGHT*side*width.x*cos(phase)*1.043+lift*width.y*sin(phase)
		var tip:=p-tangent*(.127-.026*t)+normal*.021-lift*.022
		_scute(p,tip,normal,width.x*.172,_under.lerp(_light,.32+.148*sin(j*2.39)),_skin)
	# Tight folds sweep into the occipital crest rather than sticking out
	# at the same angle all the way along the neck.
	for j in 7:
		var t:=.14+j*.116
		var forward:=_along(t)
		var up:=forward.cross(Vector3.RIGHT)
		var size:=_section_at(t)
		var normal:=(Vector3.RIGHT*side*.78+up*.62).normalized()
		var start:=_center_at(t)+Vector3.RIGHT*side*size.x*.779+up*size.y*.612
		var end:=start-forward*(.171+.39*size.x)+normal*(.039+.046*t)
		_scute(start,end,normal,.034+.16*size.x,_base.lerp(_light,.32+.14*t),_skin)

func _vertebrae(back:Vector3)->void:
	var chain:=[back-Vector3(0,0,.26),back,Vector3(0,1.265,.04)]
	var sizes:=[.032,.15,.13]
	for i in _cervical.size():
		chain.append(_cervical[i])
		sizes.append(.123-.058*sin(i*PI/9.))
	tube(chain,sizes,_light,8,12)
	# Articulated centra, paired transverse processes and the channel
	# beneath the dorsal arches. Leave slivers of space between vertebrae.
	for j in 12:
		var t:=.027+.078*j
		var center:=_center_at(t)
		var forward:=_along(t)
		var up:=forward.cross(Vector3.RIGHT)
		var radius:=.116+.059*(1.-t)+.018*cos(TAU*t)
		var length:=.088+.021*sin(t*PI)
		var rot:=Vector3(-atan2(forward.y,forward.z),0,0)
		ball(center,Vector3(radius*.83,radius*.79,length),_edge.lerp(_light,.32),8,rot,10)
		var ridge:=center+up*radius*.63
		_spur(ridge,ridge+up*.069-forward*.017,ridge+up*radius*.75-forward*.105,
			.061-.021*t,_edge,8,7)
		for s:float in [-1.,1.]:
			var out:=Vector3.RIGHT*s
			var end:=center+out*radius*.91-up*.032-forward*length
			_scute(center+out*radius*.52+up*.064,end,out,radius*.54,_edge,8)
			_spur(center+out*radius*.39-up*.021,center+out*radius*.83-up*.084,
				center+out*radius*.74-up*radius*.93-forward*.104,radius*.24,_edge,8,6)
			ball(end+up*.035,Vector3(.013,.014,.026),_soul,6,rot,6)

func _trunk()->void:
	var h:=_head
	var thick:=1.18 if _breed==16 or _breed==14 else (.83 if _bird else 1.)
	var back:=Vector3(0,1.04 if _bird else 1.12,-.77)
	var shoulder:=Vector3(0,1.055,.52)
	var throat:=h+Vector3(0,-.165,-.195)
	if _bone:
		# A hollow cage with a separate heart, sternum and rib tips. Leave
		# empty space between the ribs so the other side catches the light.
		_vertebrae(back)
		tube([back,Vector3(0,.745,-.36),Vector3(0,.714,.49),Vector3(0,.95,.89)],
				[.05,.083,.086,.04],_light,8)
		ball(Vector3(0,1.014,.334),Vector3(.158,.198,.205),_soul,4)
		for s:float in [-1.,1.]:
			var hip:=Vector3(.346*s,1.095,-.692)
			var scapula:=Vector3(.346*s,1.015,.614)
			tube([back,hip+Vector3(-.121*s,.083,.05),hip,Vector3(0,.745,-.36)],
					[.093,.114,.095,.047],_edge,8,11)
			tube([Vector3(0,1.235,.356),scapula+Vector3(-.093*s,.146,-.087),
					scapula,Vector3(0,.714,.49)],[.083,.112,.098,.053],_light,8,11)
		for j in 13:
			var u:=float(j)/12.
			var z:=lerpf(-.72,.72,u)
			var radius:=.385+.12*sin(PI*u)
			for s:float in [-1.,1.]:
				var p:=Vector3(0,1.16+.1*sin(PI*u),z)
				tube([p,p+Vector3(s*radius*.68,.066,-.037),Vector3(s*radius,1.,z-.132),
						Vector3(s*.295,.774,z-.188),Vector3(s*(.055+.065*cos(5.*u)),.733,z-.097)],
						[.063,.052,.04,.034,.019],_edge.lerp(_light,.22*cos(u*PI)*cos(u*PI)),8,8)
	else:
		var ribs:=.49*thick
		var line:=[Vector3(0,back.y+.003,-1.092),back,Vector3(0,1. if _bird else 1.024,-.423),Vector3(0,.979,-.106),
				Vector3(0,1.01,.209)]
		var sizes:=[Vector2(.035,.05),Vector2(.383*thick,.328),Vector2(.385,.342),Vector2(.352,.337),
				Vector2(.398,.37)]
		if _bird:
			line.append_array([shoulder,Vector3(0,1.251,.74),throat,h])
			sizes.append_array([Vector2(ribs,.463),Vector2(ribs*.846,.463*.938),
				Vector2(.214*thick,.225),Vector2(.118,.118)])
		else:
			line.append_array(_cervical)
			sizes.append_array(_breadth)
		tube(line,sizes,_base,_skin,20)
		_bib(line,sizes)
		for s:float in [-1.,1.]:
			if _bird:
				for j in 7:
					var t:=j/6.
					var p:=Vector3(0,1.17,.71).lerp(throat,t)
					var off:=Vector3(s*lerpf(.388*thick,.201*thick,t),.055,0)
					var end:=p+off+Vector3(.085*s,.14+.058*t,-.28-.057*cos(j*2.7))
					var color:=_dark.lerp(_light,.28+.36*t)
					blade(p+off*.65,p+off+Vector3(.093*s,.023,-.042),end,.126-.041*t,color,_skin,Vector3(s,.36,0))
			else:
				_tendons(s)
				# Sloping oblique plates wrap the flank from the girdle
				# down towards the sternum. Leave the cinch exposed.
				for j in 10:
					if j==6:continue
					var z:=-.458+.091*j
					var w:=.355+.039*smoothstep(.15,.43,-z)+(.137*thick)*smoothstep(.046,.496,z)
					var a:=Vector3(s*w*.91,1.079+.04*sin(j*.91),z)
					var d:=a+Vector3(.023*s,-.258-.026*cos(j*1.94),-.101)
					_scute(a,d,Vector3(s,-.137,.087),.105,_base.lerp(_light,.22+.07*sin(j*1.72)),_skin)
			for j in 4:
				var p:=back+Vector3(.239*s,.203-.08*j,.303)
				blade(p,p+Vector3(.214*s,.044,-.29),p+Vector3(.133*s,.033,-.623+.05*j),.106,
						_base.lerp(_light,.62-.118*j),_skin,Vector3(s,.28,0))
			if _breed==12:
				# The outer tips trail away from the crown like a ribbon of mist.
				for j in 9:
					var a:=_center_at(.835-.066*j)+Vector3(.142*s,.098-.024*j,0)
					var b:=a+Vector3(.209*s,.216,-.314)
					var d:=a+Vector3((.227+.062*cos(j*2.41))*s,.118-.039*j,-.688-.123*sin(j*3.49))
					blade(a,b,d,.081-.004*j,_base.lerp(_light,.61-.039*j),6,Vector3(s,.14,0))
					tube([a,a.lerp(b,.74),d.lerp(b,.6)+Vector3.UP*.048,d],
						[.009,.008,.005,.001],_soul,6,6)
			if _breed==16:
				for j in 5:
					var a:=Vector3(.441*s,1.151-.089*j,.565-.019*j)
					var d:=a+Vector3(.236*s,.066,-.226-.063*j)
					gem(a,d,.099,_dark.lerp(_light,.171+.102*j))
					gem(a,a.lerp(d,.767)+Vector3(.089*s,.029,.136),.062,_edge)
		if _breed==14:
			for j in 6:
				var t:=j/5.
				var neck:=.094+.711*t
				var p:=_center_at(neck)+_along(neck).cross(Vector3.RIGHT)*_section_at(neck).y*.78
				gem(p,p+Vector3(.03*sin(j*6.),.336+.067*sin(j*3.),-.309),.112-.031*t,_light)
				for s:float in [-1.,1.]:
					var a:=p+Vector3(.099*s,-.056,.036)
					var tip:=a+Vector3(.276*s,.199+.071*sin(j*1.74),-.307-.091*t)
					gem(a,tip,.091,_base.lerp(_light,.411+t*.53))
					gem(a.lerp(tip,.407),tip+Vector3(.094*s,-.026,.092),.038,_soul)
	# The leather band passes below the crease of the saddle.
	for s:float in [-1.,1.]:
		tube([Vector3(.285*s,1.307,.064),Vector3(.409*s,1.012,.09),Vector3(.208*s,.713,.15),Vector3(0,.663,.154)],
				[.036,.039,.037,.028],_dark,7,8)
		ring(Vector3(.412*s,1.02,.089),Vector3.RIGHT,.049,.008,_BRASS)

# Resolve the same three stations per span as the loft, then turn the
# leading edge of each chevron out a little over the next row.
func _bib(line:Array,sizes:Array)->void:
	var stations:Array[Vector3]=[]
	var radii:Array[Vector2]=[]
	var last:=line.size()-1
	for i in range(4,last):
		var p:Vector3=line[i]
		var r:Vector2=sizes[i]
		for j in 3:
			stations.append(p.cubic_interpolate(line[i+1],line[i-1],line[mini(i+2,last)],j/3.))
			radii.append(r.lerp(sizes[i+1],j/3.))
	stations.append(line[last])
	radii.append(sizes[last])
	var row_count:=21 if _breed==16 else (11 if _bird else 16)
	for row in row_count:
		var t:=float(row)/(row_count-1)
		var f:=3.33+(5.88+3.*(last-8))*t
		var band:=floori(f)
		var p:=stations[band].lerp(stations[band+1],f-band)
		var size:=radii[band].lerp(radii[band+1],f-band)
		var dir:=stations[band-1].direction_to(stations[band+1]).lerp(
				stations[band].direction_to(stations[band+2]),f-band).normalized()
		var out:=Vector3.RIGHT.cross(dir).normalized()
		if not _bird:
			# Staggered rows of cervical shields, each worn at a different angle.
			for j in 10:
				var phase_l:=j*.607+.116*sin(row*2.35+j*6.2)+.133*(row%2)
				var normal:=Vector3.RIGHT*cos(phase_l)-out*sin(phase_l)
				if normal.dot(out)>.437:continue
				var q:=p+Vector3.RIGHT*cos(phase_l)*size.x-out*sin(phase_l)*size.y
				var extent:=.92+.19*cos(j*2.4+row*1.73)
				var d:=q-dir*(.167-.049*t)*extent+normal*(.019+.013*extent)
				var tint:=_base.lerp(_light,.22+.183*sin(row*1.9+j*2.14))
				_scute(q,d,normal,size.y*.314*extent,tint)
		if _breed==16 and row>=3:
			var top:=p-out*size.y*.795
			var rake:=.223+.083*sin(row*2.489)+.035*t
			var tip:=top-out*rake-dir*(.181+.093*t)
			_spur(top,top.lerp(tip,.522)-out*.084,tip,.106-.027*t,_light.lerp(_soul,.277+.169*cos(row*2.71)),3,9)
			for s:float in [-1.,1.]:
				var a:=p+Vector3.RIGHT*s*size.x*.697-out*size.y*.421
				var d:=a+Vector3.RIGHT*s*(.163-.034*t)-out*rake*.461-dir*.181
				gem(a,d,.061-.009*t,_under.lerp(_light,.545+.287*sin(row*2.3)))
				_spur(a,a.lerp(d,.382)+out*.076,d+out*.061,.04,_light,8,6)
				var b:=p+Vector3.RIGHT*s*size.x
				blade(b,b+Vector3.RIGHT*s*.091-dir*.128,b-dir*.211+out*.079,.091,_base.lerp(_edge,.35),8,Vector3.RIGHT*s)
		var angle:=1.199-.208*t
		var wash:=_light.lerp(_edge,.067+.211*t)
		if _bird:
			for j in 9:
				var a:=(j-4)*angle/4.+(.048 if row%2==1 else -.048)
				var q:=p+Vector3.RIGHT*sin(a)*size.x+out*cos(a)*size.y
				var n:=out*cos(a)+Vector3.RIGHT*sin(a)
				var end:=q-dir*(.227-.063*t)+n*(.081-.039*t)
				var hue:=_base.lerp(wash,.251+.216*cos(j*2.7+row)+.238*t)
				blade(q-dir*.019-n*.024,q-dir*.058+n*.115,end,.106-.051*t,hue,5,n)
				if j==4 or j==2 or j==6:
					blade(q+n*.012,q+n*.124-dir*.051,end,.009,_under,5,n)
			continue
		# A gradual V-shaped arc, brighter at the raised lip of each plate.
		for i in 5:
			var v:=i/4.
			for j in 19:
				var u:=(j-9.)/9.
				var n:=out*cos(angle*u)+Vector3.RIGHT*sin(angle*u)
				var q:=p+Vector3.RIGHT*sin(angle*u)*size.x+out*cos(angle*u)*size.y
				var heft:=1.-.75*pow(absf(u),4.)
				q+=n*heft*(.019*sin(v*PI*.834)+.006*v-.004+.009*exp(-absf(u)*9.))
				q+=dir*(.066*absf(u)+.055-.121*v)*heft
				var tint:=_dark.lerp(wash,(.136+.5*v+.153*heft)*(.95+.05*cos(row*3.1)))
				if j==9:tint=tint.lerp(_edge,.26)
				var idx:=point(q,n+dir*(.35-v*.64),Vector2(u*.5+.5,v),tint,8)
				if i and j:_cell(idx,19)

# Curved chipped horn, with a triangular keel and irregular growth rings.
# Unlike a faceted jewel its edges follow the sweep of the bone underneath.
func _spur(start:Vector3,bend:Vector3,end:Vector3,r:float,hue:Color,kind:=8,steps:=9)->void:
	var seed:=start.dot(Vector3(29.33,71.2,-37.51))
	var across:=Vector3.RIGHT
	for i in steps+1:
		var t:=float(i)/steps
		var p:=start.lerp(bend,t).lerp(bend.lerp(end,t),t)
		var d:=(bend-start).lerp(end-bend,t).normalized()
		across=across.slide(d)
		if across.length_squared()<.0001:across=Vector3.BACK.slide(d)
		across=across.normalized()
		var up:=d.cross(across)
		var width:=r*pow(maxf(.0004,1.-t),.808)*(.946+.156*sin(PI*t)+.079*sin(32.*t+seed))
		var growth:=smoothstep(.172,.95,t)
		var stain:=_dark.lerp(hue,.16+.771*growth)
		for j in 9:
			var u:=j/8.
			var a:=u*TAU
			var x:=cos(a)
			var y:=sin(a)
			var edge:=.9+.144*cos(3.*a+.413*t)+.031*sin(TAU*11.*u+seed)
			var q:=p+(across*x+up*y)*width*edge
			var n:=across*(x+.081*cos(4.*a))+up*y+d*(.151+.127*sin(28.*t+seed))
			var c:=stain.lerp(_edge,.067+.081*y*y+.041*sin(t*24.-seed))
			var v:=point(q,n,Vector2(u,t),c,kind)
			if i and j:_cell(v,9)

# A scute rises from a dark root, folds along the midline, then thins to
# broken keratin. The root is deliberately buried below the underlying skin.
func _scute(a:Vector3,d:Vector3,n:Vector3,r:float,hue:Color,kind:=8)->void:
	var seed:=a.dot(Vector3(51.67,-77.92,36.31))
	var axis:=a.direction_to(d)
	var w:=axis.cross(n).normalized()
	var up:=w.cross(axis)
	for i in 6:
		var t:=i*.2
		var ridge:=sin(PI*t)
		var width:=r*(.78+.413*ridge)*pow(maxf(.001,1.-t),.648)
		var p:=a.lerp(d,t)+up*r*(.46*ridge-.196*(1.-t))
		for j in 7:
			var u:=j/3.-1.
			var x:=absf(u)
			var q:=p+w*width*u+up*width*(.22-.493*x+.114*cos(7.*u)+.051*sin(17.*t+seed))
			var norm:=up+w*signf(u)*(.48+.19*(1.-x))+axis*(.61*t-.243)
			var tint:=_dark.lerp(hue,.235+.412*t+.213*(1.-x)+.057*sin(t*21.+seed))
			if j==3:tint=tint.lerp(_edge,.114+.103*t)
			var v:=point(q,norm,Vector2(j/6.,t),tint,kind)
			if i and j:_cell(v,7)

func _gorget(s:float)->void:
	if _bone:return
	# Fine oxidised fittings, buried in the shoulder. Leave the chest free
	# of pendants so the neck reads as one continuous anatomical shape.
	var root:=Vector3(.302*s,1.226,.07)
	var anchor:=Vector3(.494*s,1.118,.471)
	tube([root,Vector3(.423*s,1.13,.306),anchor,Vector3(.396*s,.859,.674)],
		[.024,.029,.026,.018],_dark,7,8)
	for i in 3:
		var a:=anchor+Vector3(0,-.074*i,.042*i)
		_scute(a,a+Vector3(.045*s,-.067,-.218),Vector3.RIGHT*s,.073,_edge,2)

func _jaw(rows:Array,top:bool,w:float,length:float)->void:
	const N:=24
	var seed:=1.567*_breed
	for i in 3*(rows.size()-1)+1:
		var j:=mini(i/3,rows.size()-2)
		var section:Vector4=rows[j].cubic_interpolate(rows[j+1],rows[maxi(0,j-1)],rows[mini(rows.size()-1,j+2)],i/3.-j)
		var prev:Vector4=rows[j]
		var after:Vector4=rows[j+1]
		var slope:=(prev.y+prev.z-after.y-after.z)/(2.*length*(after.x-prev.x))
		for k in N+1:
			var a:=TAU*k/N
			var y:=cos(a)
			var x:=sin(a)
			var f:=(1.+y)*.5
			# Ridge over the nasal cavity, nearly flat along the tooth row.
			var dx:=signf(x)*pow(absf(x),.817)*section.w*w
			var dy:=lerpf(section.z,section.y,f)+.0041*sin(i*1.65+seed+k)*absf(x)
			if top:dy+=.032*pow(maxf(0.,y),12.)*sin(f*PI*.634)
			var p:=_head+Vector3(dx,dy,section.x*length)
			var normal:=Vector3(x/(maxf(.061,absf(dx))+.112),y*4.74,slope*y*3.1)
			var stain:=_base if not _bone else _edge
			var tint:=_dark.lerp(stain,.271+.642*f+.061*sin(k*.927+seed+i*.457))
			if not top:tint=tint.lerp(_light,.32)
			var v:=point(p,normal,Vector2(k/float(N),section.x),tint,_skin)
			if i and k:_cell(v,N+1)

func _muzzle()->void:
	var h:=_head
	var w:=1.159 if _breed==16 else (1.142 if _breed==14 else 1.)
	var nose:=.864 if _bone or _breed==12 else (.883 if _breed==16 else .737)
	_jaw([Vector4(-.47,.061,-.109,.046),Vector4(-.31,.228,-.119,.243),
		Vector4(-.136,.302,-.142,.347),Vector4(.063,.282,-.134,.361),
		Vector4(.223,.217,-.125,.286),Vector4(.402,.16,-.134,.228),
		Vector4(.571,.116,-.127,.211),Vector4(.76,.114,-.142,.206),
		Vector4(.89,.106,-.16,.172),Vector4(.968,.065,-.191,.096),
		Vector4(1.,-.095,-.222,.041),Vector4(1.004,-.218,-.223,.003)],true,w,nose)
	_jaw([Vector4(-.328,-.032,-.062,.08),Vector4(-.124,-.006,-.221,.239),
		Vector4(.068,-.076,-.26,.298),Vector4(.243,-.137,-.282,.242),
		Vector4(.441,-.201,-.287,.171),Vector4(.703,-.203,-.293,.155),
		Vector4(.841,-.197,-.284,.132),Vector4(.923,-.188,-.263,.084),
		Vector4(.942,-.205,-.211,.004)],false,w,nose)
	tube([h+Vector3(0,-.136,.007),h+Vector3(0,-.174,nose*.5),h+Vector3(0,-.173,nose*.927)],
		[Vector2(.213,.065),Vector2(.167*w,.044),Vector2(.08,.035)],_BLACK,7,12)
	for s:float in [-1.,1.]:
		var root:=h+Vector3(.269*w*s,-.091,.164)
		var tip:=h+Vector3(.085*w*s,-.183,nose*.951)
		var lip:=_base.lerp(_light,.22)
		if _bone:lip=_edge.lerp(_dark,.43)
		tube([root+Vector3(-.012*s,.012,-.04),root,h+Vector3(.212*w*s,-.103,nose*.443),
			h+Vector3(.191*w*s,-.123,nose*.684),h+Vector3(.175*w*s,-.129,nose*.793),tip],
			[.008,.026,.021,.016,.018,.006],lip,8,12)
		# The commissure closes around the molars. The edge breaks into
		# uneven scales that shelter the roots of the larger teeth.
		for j in 17:
			var t:=j*.052+.038
			var lip_z:=nose*lerpf(.216,.863,t)
			var u:=.238-.075*t+.006*sin(16.1*t+s)
			var p:=h+Vector3(s*u*w,-.069-.05*t,lip_z)
			var hinge:=p+Vector3(s*.017,-.053+.008*sin(3.2*j+s),-.027)
			_scute(p,hinge,Vector3(s,-.29,.17),.03+.009*cos(j*2.35+s),lip.lerp(_edge,.131))
		var nostril:=h+Vector3(.194*w*s,.001,nose*.816)
		ball(nostril,Vector3(.019,.046,.078),_BLACK,7,Vector3(-.278,.301*s,0),12)
		tube([nostril+Vector3(-.02*s,.012,.078),nostril+Vector3(.007*s,.048,.014),
				nostril+Vector3(.011*s,.037,-.071),nostril+Vector3(-.015*s,-.013,-.092)],
				[.011,.023,.014,.005],_light,8,7)
		# Uneven teeth, including a broken one over the rear lower fang.
		for j in 10:
			var t:=.279+.591*j/9.+.008*sin(j*1.72+s)
			var p:=h+Vector3(s*w*lerpf(.218,.149,(t-.279)*1.69),-.106-.052*t,nose*t)
			var fang:=(.154 if j in [1,8] else .078+.022*sin(j*2.4))*(1.12 if _bone else .835)
			if j==6 and s<0.:fang*=.367
			var enamel:=_BONE.lerp(_dark,.224+.111*sin(7.13*j+s))
			var drift:=.011+.018*cos(1.87*j+s)
			tube([p,p+Vector3(s*.004,-fang*.375,.006),p+Vector3(-s*.003,-fang*.749,-drift*.36),p+Vector3(-.015*s,-fang,-drift-.013)],
					[.019,.015,.008,.0014],enamel,9,10)
			if j in [3,5,7]:
				var tooth:=p+Vector3(.007*s,-.119,-.018)
				_spur(tooth,tooth+Vector3(.021*s,.049,.016),tooth+Vector3(.017*s,.103,-.022),.019,enamel,9,8)
		for row in 3:
			for j in 7:
				var t:=j/6.
				var a:=h+Vector3(s*w*(.165+.073*t-.041*row),-.033+.061*row+.042*t,nose*(.739-.383*t))
				var end:=a+Vector3(.041*s,.036,-.119-.032*sin(j*2.7))
				_scute(a,end,Vector3(s,.201+.307*row,0),.041,_light.lerp(_base,.413+.19*sin(j*2.474)))
		# The cheek breaks into swept, chipped keratin spines behind the ear.
		for k in 6:
			var p:=h+Vector3(s*w*(.288-.013*k),.108-.054*k,.021+.015*k)
			var end:=p+Vector3(s*(.261+.066*sin(k*2.37)),.177-.075*k,-.541+.037*k-.088*sin(k*1.61))
			_spur(p,p.lerp(end,.36)+Vector3(.138*s,.043,.01),end,.089-.007*k,_light,8,11)
		var chin:=h+Vector3(.143*s,-.237,.484)
		_spur(chin,chin+Vector3(.026*s,-.097,-.086),chin+Vector3(.083*s,-.106,-.304),.049,_light)
		if _breed==12:
			tube([nostril,nostril+Vector3(.222*s,-.19,-.19),h+Vector3(.593*s,-.274,-.12),
					h+Vector3(.731*s,-.454,-.37),h+Vector3(.64*s,-.68,-.58+.154*s)],
				[.017,.014,.011,.008,.0019],_light,6,6)
		elif _breed==16:
			_spur(root,root+Vector3(.123*s,-.276,.14),root+Vector3(.137*s,-.412,.101),.071,_light,3)
			var whisker:=[nostril,h+Vector3(.381*s,-.061,.689),h+Vector3(.608*s,-.198,.452),
					h+Vector3(.739*s,-.422,-.017),h+Vector3(.741*s,-.391,-.462),h+Vector3(.577*s,-.261,-.697)]
			tube(whisker,[.023,.017,.013,.01,.008,.003],_under,6,7)
		elif _bone:
			ball(h+Vector3(.218*s,.047,nose*.474),Vector3(.015,.056,.091),_BLACK,7,Vector3(.26,.26*s,0),10)
	for j in 6:
		var t:=j*.2
		var p:=h+Vector3(0,.101+.137*t*t,nose*(.894-.609*t))
		_scute(p,p+Vector3(0,.033+.028*t,-.191),Vector3.UP,.086+.051*t,_light)

# The five dragons keep one closed set of eye surfaces per cheek. Four
# labels per animal distinguish glass, skin, the wet edge and the folds.
# Only the near edge travels the full distance at the close of a blink.
func _orbital(p:Vector3,s:float)->void:
	const N:=36
	var tag:=20+4*(_breed-12)
	var out:=Vector3(.857*s,.128,.5).normalized()
	var forward:=Vector3(-.49*s,-.324,.83).slide(out).normalized()
	var up:=forward.cross(out)*s
	var iris:=_breed-12
	var age:float=[.17,.54,.243,.13,.374][iris] if s<0. else .054
	var height:float=[1.05,.873,.957,1.116,.938][iris]
	var scale:float=[1.14,1.327,1.201,1.041,1.229][iris]
	var tone:=_base.lerp(_light,.32)
	var span:=.096 if _breed in [14,16] else .089
	for layer in [0,1,-1,2,-2,3,-3]:
		var lid:=signf(layer)
		var surface:=absi(layer)
		var rows:int=[12,10,5,7][surface]
		for i in N+1:
			var u:=float(i)/N
			var x:=2.*u-1.
			var arch:=pow(maxf(.0001,1.-x*x),.81)
			var nick:=exp(-pow((x+.41)/.181,2.))*age
			var upper:=(.0238-.0053*x)*arch*height*(1.-nick)-.0028
			var lower:=-(.026-.0036*x)*arch-.0031
			var border:=upper if lid>0. else lower
			var seal:=-.003-.005*arch-.0018*lid*arch
			for j in rows+1:
				var v:=float(j)/rows
				var y:=border
				var z:=.0
				var reach:=x*span
				var travel:=.0
				var normal:=out
				var ink:=tone
				var uv:=Vector2(u,v)
				if surface==0:
					y=lerpf(lower,upper,v)
					uv=Vector2(.5,.5)+Vector2(x*.5,y/(2.*span))*scale
				elif surface==1:
					var ridge:=.0016*(sin(26.*x+3.*v)+.42*cos(51.*x-7.*v))
					y+=lid*v*(.013+(.032+.008*lid)*arch+ridge)
					z=.0034+.009*sin(PI*v)-.014*v*v+ridge*v-.021*nick*v
					reach+=.017*x*v
					normal=out+up*lid*(v-.24*cos(TAU*v))+forward*.57*x
					ink=_dark.lerp(tone,smoothstep(.0,.32,v)).lerp(_base,v*v)
					travel=(seal-border)*(1.-v)
				elif surface==2:
					normal=out*cos(TAU*v)+up*sin(TAU*v)
					z=.0038
					travel=seal-border
					ink=_dark
				else:
					var stria:=.003*cos(x*23.+v*4.)+.0017*sin(13.*x-8.*v)
					reach+=x*(.027+.026*v)
					y+=lid*(.019+v*(.026+.044*arch)+stria*v)
					z=.007*arch+.004*sin(17.*v+3.*x)*arch-.038*v*v
					normal=out+up*lid*(v+.23*cos(17.*v+3.*x))+forward*x*.69
					ink=_base.lerp(_light,.18+.14*sin(16.*v+3.*x)-.16*nick)
				var lens:=sqrt(maxf(.0001,.0159-reach*reach-y*y))-.072
				var q:=p+forward*reach+up*y+out*(lens+z)
				if surface==0:normal=q-p+out*.072
				if surface==2:q+=normal*arch*(.0013 if lid>0. else .0018)
				var index:=point(q,normal,uv,ink,tag+surface)
				_active.tags[index]=Vector2(tag+surface,travel)
				if i and j:_cell(index,rows+1)

func _watch(s:float)->void:
	var cheek:=.327
	if _breed==16:cheek=.381
	if _breed==14:cheek=.377
	if _bird:cheek=.207
	# Seat the orbital rim over the upper jaw, clear of the leading
	# horn plate. Keep the lid, tear line and the cornea in one frame.
	var p:=_head+Vector3(s*(cheek+(.017 if _bird else .021)),.063 if not _bird else .036,.131 if not _bird else .092)
	var n:=Vector3(s,.026,.426).normalized()
	var along:=Vector3(-.426*s,-.237,1.).normalized()
	var tilt:=Vector3(.23,-.392*s,0)
	var a:=.056 if not _bird else .042
	if _bird:
		ball(p,Vector3(.042,a*1.14,a*1.953),_BLACK,7,tilt,14)
		var iris:=Color("cf9852") if _breed==17 else Color("4cb9a6")
		ball(p+n*.025,Vector3(.029,a*.638,a*1.071),iris,3,tilt,18)
		for i in 19:
			var angle:=TAU*i/19.
			var ray:=along*cos(angle)+Vector3.UP*sin(angle)*.724
			var base:=p+n*.047+ray*.019
			tube([base,base+ray*.016-n*.004],[.0019,.0006],iris.lerp(_soul,.194+.472*sin(2.4*i)*sin(2.4*i)),3,4)
		ball(p+n*.049,Vector3(.011,a*.558,a*.49),_BLACK,7,tilt,14)
		ball(p+n*.059+Vector3.UP*.007+along*.005,Vector3.ONE*.0038,_edge,4,tilt,8)
		for d:float in [1.,-1.]:
			var start:=p+along*(a*1.633)
			var end:=p-along*(a*1.843)
			var arch:=Vector3.UP*a*d
			tube([start,p+n*.047+along*(a*.57)+arch*.414,p+n*.048-along*(a*.3)+arch*.687,end],
					[.007,.014,.017,.007],_BLACK if d>0 else _base,7,7)
	else:_orbital(p,s)
	for j in 6:
		var q:=p+along*(.076-.032*j)-Vector3.UP*.044
		_scute(q,q+n*.033-along*.129-Vector3.UP*(.109-.01*j),n,.028,_base.lerp(_light,.53-.071*j),_skin)
	var rear:=p-along*.236+Vector3(.032*s,.057,0)
	var ledge:=p+along*.117+Vector3.UP*.011
	_spur(ledge,p+n*.128+Vector3.UP*(.076 if _bird else .127),rear,.043 if _bird else .062,_light,8,13)
	_scute(ledge+Vector3.UP*.014,rear+Vector3.UP*.073,n,.091 if not _bird else .058,_base)
	if not _bird:
		for i in 5:
			var q:=_head+Vector3(s*(.066+.042*i),.241-.018*i,.19-.054*i)
			_scute(q,q+Vector3(s*.114,.048,-.337),Vector3(.21*s,1.,0.),.079,_base.lerp(_light,.31+.09*i))
		var split:=p+Vector3(.002*s,.066,.094)
		tube([split,split+Vector3(-.04*s,.042,-.018),split+Vector3(-.091*s,.106,.017)],
			[.009,.008,.003],_dark,7,5)

# Separate rays support a scalloped operculum. The spectral rays carry
# canals, the winter breeds have ice laminae or a fan of guard feathers.
func _gill(s:float)->void:
	var side:=Vector3.RIGHT*s
	var h:=_head
	var broad:=_breed in [14,16]
	var socket:=.365 if broad else .316
	var rear:=h+side*(socket-.061)+Vector3(0,.026,-.036)
	var jaw:=h+side*(socket-.127)+Vector3(0,-.209,.147)
	var rim:=rear+Vector3(.146*s,-.133,-.088)
	tube([rear,rim,jaw],[.052,.063,.021],_edge if _bone else _base,8,11)
	var previous:PackedVector3Array=[]
	for i in 8:
		var t:=i/7.
		var sweep:=sin(PI*t)
		var a:=rear.lerp(jaw,t)+side*(.139*sweep)
		var span:=.77+.173*sweep-.238*t+.047*sin(i*1.767+s)
		var tip:=a+Vector3((.31+.139*sweep)*s,.191-.576*t,-span)
		if _breed in [14,16]:
			# Short, cloudy breaks interrupt the edge of the longest facets.
			var fractured:=.5+.5*cos(i*3.47+s*.717+_breed)
			tip=tip.lerp(a,.238*fractured*fractured)
			tip.y+=.061*sin(i*2.293+s*.526)
		var bow:=a.lerp(tip,.416)+Vector3(.131*s,.071-.098*t,.058)
		if _breed==12:
			# Thin, slightly ragged web behind the antlers. A translucent
			# vein splits just before it reaches the trailing edge.
			var row:=PackedVector3Array()
			for j in 10:
				var u:=j/9.
				var q:=a.lerp(bow,u).lerp(bow.lerp(tip,u),u)
				row.append(q)
				if not i:continue
				for k in 5:
					var v:=k*.25
					var web:=q.lerp(previous[j],v)
					var flex:=sin(v*PI)
					web+=side*.036*flex*sin(u*PI)+Vector3.BACK*pow(u,3.)*flex*.153
					var col:=_under.lerp(_light,.123+.246*u+.136*flex)
					if j==9:col=_soul.lerp(_light,.37)
					var index:=point(web,side+Vector3(0,.226-t,.516-.237*flex),Vector2(v,u),col,6)
					if j and k:_cell(index,5)
			previous=row
			tube([a,bow,tip],[.024,.016,.001],_edge,8,6)
			tube([row[3],row[6]+side*.015,row[9]],[.004,.008,.001],_soul,4,5)
			if i in [3,5,7]:
				var end:=tip+Vector3(-.233*s,-.12-.031*i,-.467)
				tube([tip+Vector3.BACK*.119,tip,tip.lerp(end,.48)-Vector3.UP*.171,end],
						[.009,.014,.007,.001],_soul.lerp(_base,.271),6,6)
		elif _bone:
			# Hollow struts connect the jaw to the vestige of its gills.
			var end:=a.lerp(tip,.577)
			var arch:=a.lerp(end,.624)+Vector3(.145*s,.061,-.041)
			tube([a,arch,end],[.038,.029,.008],_edge,8,8)
			tube([end,arch+side*.033-Vector3.UP*.011,a],[.002,.007,.013],_soul.lerp(_under,.412),6,5)
		elif _breed==14:
			_spur(a,bow,tip,.092-.006*t,_light,8,11)
			# Each fracture has a cloudy core and a narrow, clearer lip.
			var q:=a.lerp(bow,.627)+side*.069
			gem(q,tip+side*.102,.057,_soul.lerp(_light,.25+.14*sin(i*3.1)),3)
			gem(q+side*.013,tip.lerp(bow,.334)+Vector3(.138*s,.061,-.057),.027,_edge,3)
			tube([a,bow+side*.078,tip],[.008,.007,.001],_soul,6,5)
		elif _breed==15:
			var hue:=_edge.lerp(_light,.179+.32*t)
			_vane(a,bow,tip,.119-.023*t,hue,_dark,Vector3(s,.347,.66),i*1.093)
			for j in 3:
				var p:=a.lerp(bow,.21*j)
				var end:=p+Vector3(.168*s,-.143*t+.052,-.274+.027*sin(j*4.3))
				blade(p,p.lerp(end,.52)+side*.071,end,.037,hue.lerp(_base,.141+.18*j),5,side)
		else:
			# Copper pressure seams show between growing amethyst plates.
			var amethyst:=_light.lerp(Color("926ea6"),.427+.314*cos(i*2.7))
			_scute(a,tip,side+Vector3.BACK*.31,.111,amethyst,8)
			var edge:=bow+side*.047
			gem(a.lerp(bow,.346),tip,.075,amethyst,3)
			tube([a,edge,tip],[.021,.014,.002],_edge,2,6)
			for j in 3:
				var c:=edge.lerp(tip,j*.191)
				gem(c-side*.042,c+Vector3(.091*s,.072-.037*j,-.187+.031*j),.035,_soul.lerp(amethyst,.264*j))
	# A keel on each nasal ridge. Its filaments echo the colour at
	# the eye, stopping short of the movable lids and the nostril.
	var length:=.864 if _bone or _breed==12 else (.883 if _breed==16 else .737)
	for i in 9:
		var t:=i/8.
		var rise:=.121+.096*pow(1.-t,1.67)
		var p:=h+Vector3((.083+.045*(1.-t))*s,rise,length*(.236+.511*t))
		var tip:=p+Vector3(.047*s,.012+.018*(1.-t),-.132+.043*t)
		var color:=_light.lerp(_edge,.131+.214*sin(i*2.179)*sin(i*2.179))
		_scute(p-Vector3.UP*.033,tip,Vector3(.467*s,.91,.109),.052-.009*t,color,8)
		if i%2==0:
			var q:=p.lerp(tip,.373)
			tube([q,q+Vector3(.011*s,.029,-.021),tip],[.009,.005,.001],_soul,6,5)
	if _bone:_funeral_arc(s)

func _funeral_arc(s:float)->void:
	# Space between the vertebrae remains visible through the broken
	# basket of cervical ribs. Each fork carries a luminous marrow channel.
	var last:=Vector3.ZERO
	for i in 8:
		var t:=.151+i*.084
		var root:=_center_at(t)
		var forward:=_along(t)
		var rise:=forward.cross(Vector3.RIGHT)
		var breadth:=.25+.157*(1.-t)
		var a:=root+Vector3.RIGHT*s*.091+rise*.046
		var b:=a+Vector3.RIGHT*s*breadth*.679+rise*.046-forward*.041
		var c:=b-rise*(.219+.047*sin(i*.889))+forward*.059
		var q:=root+Vector3.RIGHT*.116*s-rise*(.331+.044*sin(i*3.139+s))-forward*.121
		if i==5 and s<0.:q=c.lerp(q,.286)
		tube([a,b,c,q],[.046,.028,.021,.009],_edge.lerp(_light,.199),8,8)
		tube([b,c+Vector3.RIGHT*s*.021,q],[.009,.004,.002],_soul,6,5)
		if i:
			var mid:=last.lerp(b,.581)-rise*.047
			tube([last,mid,b],[.003,.009,.004],_soul.lerp(_base,.41),6,5)
		last=b

func _brow(s:float)->void:
	var h:=_head
	var foot:=h+Vector3(.171*s,.185,-.133)
	var normal:=Vector3(s,.36,.15)
	match _breed:
		12:
			var beam:=[foot,foot+Vector3(.183*s,.222,-.292),foot+Vector3(.421*s,.331,-.623),
				foot+Vector3(.668*s,.467,-.81),foot+Vector3(.807*s,.747,-1.062)]
			tube(beam,[.117,.088,.061,.041,.002],_light,8,12)
			for j in 3:
				var p:Vector3=beam[j+1]
				var top:=p+Vector3((-.041+.063*j)*s,.581-.063*j+.031*s,-.124-.17*j)
				var fork:=p.lerp(top,.56)+Vector3(-.054*s,0,-.038)
				_spur(p,fork,top,.061-.006*j,_edge,8,13)
				_spur(fork,fork+Vector3(-.068*s,.079,-.027),top+Vector3(-.15*s,-.053,-.119),.031,_light)
				_spur(p,p+Vector3(.15*s,.114,-.244),p+Vector3(.316*s,.091,-.493),.053,_edge)
				for k in 3:
					var v:=p+Vector3(s*(.012+.023*k),.024*k,-.044*k)
					_spur(v,v+Vector3(s*.086,.036,-.089),v+Vector3(.121*s,.044,-.186),.024,_dark.lerp(_light,.67),8,5)
			_spur(foot,foot+Vector3(.092*s,.507,-.227),foot+Vector3(.163*s,.767,-.629),.084,_light,8,14)
		13:
			# A broken horn on the left. The surviving arc sweeps around the jaw.
			var arc:=[foot,foot+Vector3(.197*s,.217,-.261),foot+Vector3(.368*s,.058,-.448),
				foot+Vector3(.419*s,-.194,-.343),foot+Vector3(.368*s,-.287,-.1),foot+Vector3(.294*s,-.165,.038)]
			tube(arc if s>0 else arc.slice(0,4),[.11,.104,.083,.061,.034,.003] if s>0 else [.11,.104,.081,.063],_edge,8,12)
			for j in 3:
				var k:Vector3=arc[j]
				var aim:Vector3=arc[j+1]-k
				ring(k,aim,.107-.011*j,.013,_under)
			if s<0.:gem(arc[3],arc[3]+Vector3(-.024,-.1,.05),.037,_soul,4)
		14:
			for j in 6:
				var p:=foot+Vector3(.013*j*s,-.052*j,.012*j)
				var end:=p+Vector3(s*(.191+.076*j),.519-.117*j,-1.082+.124*j+.069*sin(j*3.48))
				var bend:=p.lerp(end,.562)+Vector3(.11*s,.186-.041*j,-.122)
				_spur(p,bend,end,.147-.014*j,_light.lerp(_edge,j*.13),8,13)
				gem(p.lerp(bend,.371),end+Vector3(.096*s,-.04,.061),.056,_light)
				for k in 3:
					var a:=p.lerp(bend,.256+.215*k)
					gem(a,a+Vector3(.148*s,.105,-.273-.082*sin(1.37*k)),.046,_light.lerp(_soul,k*.16))
			for j in 5:
				var p:=h+Vector3(s*(.161-.009*j),-.144-.015*j,.217+.086*j)
				gem(p,p+Vector3(.017*s,-.206-.106*sin(j*1.497),-.083),.029,_light.lerp(_edge,.622))
			_spur(h+Vector3(.077*s,.115,.352),h+Vector3(.105*s,.219,.369),
					h+Vector3(.137*s,.347,.216),.079,_light,8,11)
		15:
			for j in 8:
				var p:=foot+Vector3(.021*j*s,-.054*j,.024*j)
				var tip:=p+Vector3(s*(.063+.041*j),.313-.072*j,-.839+.04*j)
				blade(p,p.lerp(tip,.55)+Vector3(.082*s,.141,.04),tip,.093,_edge.lerp(_base,j/9.),5,normal)
		16:
			# The ridges are seams of dark quartz breaking through a horn
			# sheath. Spires grow diagonally along each pressure fracture.
			var horn:=foot+Vector3(.418*s,.744,-1.099)
			var bend:=foot+Vector3(.469*s,.376,-.38)
			_spur(foot,bend,horn,.175,_light,8,19)
			_spur(foot+Vector3(-.106*s,.011,.029),bend+Vector3(-.173*s,.241,-.118),horn+Vector3(-.136*s,.201,.322),.099,_under,3,14)
			for j in 9:
				var u:=.04+j*.083
				var a:=foot.lerp(bend,u).lerp(bend.lerp(horn,u),u)
				var d:=a+Vector3(.116*s,.201+.193*sin(2.07*j),-.277+.131*sin(3.68*j))
				_spur(a,a.lerp(d,.44)+Vector3(.071*s,.079,-.027),d,.071-.004*j,_light,3,6)
				if j%2==1:gem(a,a+Vector3(.032*s,.231,-.124),.034,_soul)
			for j in 6:
				var p:=h+Vector3((.239+.014*j)*s,.191-.049*j,-.108)
				var end:=p+Vector3((.244+.056*j)*s,.186-.05*j,-.703+.04*j)
				gem(p,end,.086-.006*j,_under.lerp(_light,.266+.153*cos(j*2.7)))
				_spur(p,p.lerp(end,.592)+Vector3(.046*s,.11,0),end+Vector3(.078*s,.042,-.13),.057,_light,8,7)
	for j in 3:
		var root:=h+Vector3(.201*s,-.113-.038*j,.077*j)
		blade(root,root+Vector3(.191*s,-.016,-.127),root+Vector3(.211*s,-.11*j,-.46+.086*j),
				.075,_light if j==1 else _dark,_skin,normal)

func _beak()->void:
	var h:=_head
	tube([h+Vector3(0,-.116,-.287),h+Vector3(0,.034,-.163),h+Vector3(0,.016,.028),h+Vector3(0,.008,.204)],
		[Vector2(.146,.086),Vector2(.251,.221),Vector2(.244,.203),Vector2(.132,.116)],_base,5,18)
	# The hooked upper mandible passes the lower one and closes at a point.
	tube([h+Vector3(0,.034,.124),h+Vector3(0,.03,.225),h+Vector3(0,-.002,.344),
			h+Vector3(0,-.103,.451),h+Vector3(0,-.252,.423)],
			[Vector2(.123,.078),Vector2(.14,.099),Vector2(.085,.069),Vector2(.051,.046),Vector2(.004,.004)],
			_BRASS,8,14)
	_spur(h+Vector3(0,-.06,.431),h+Vector3(0,-.181,.503),h+Vector3(0,-.267,.411),.066,_BLACK,8,12)
	tube([h+Vector3(0,-.106,.094),h+Vector3(0,-.09,.22),h+Vector3(0,-.11,.379)],
			[Vector2(.089,.052),Vector2(.128,.041),Vector2(.04,.018)],_BRASS,8,12)
	for s:float in [-1.,1.]:
		ball(h+Vector3(.116*s,.036,.28),Vector3(.014,.019,.036),_BLACK,7,Vector3(.13,s*.44,0),8)
		tube([h+Vector3(.196*s,-.019,.117),h+Vector3(.127*s,-.054,.253),h+Vector3(.026*s,-.117,.397)],
				[.016,.01,.004],_BLACK,7,6)
		for j in 5:
			var p:=h+Vector3(.146*s,-.102-.031*j,.079-.03*j)
			blade(p,p+Vector3(.113*s,-.018,-.133),p+Vector3(.061*s,-.103,-.376+.026*j),
					.067,_light.lerp(_edge,j/6.),5,Vector3.RIGHT*s)
	for j in 5:
		var p:=h+Vector3(0,-.178-.073*j,.123-.054*j)
		blade(p,p+Vector3(0,-.076,.054),p+Vector3(0,-.207,-.028),.105,_edge.lerp(_under,j/5.),5,Vector3.BACK)

func _ruff(s:float)->void:
	# Coverts hug the side of the skull, then sweep back with the crest.
	# Ashfall shows embers under charcoal. On the other bird a field of
	# bronze-tipped feathers turns into the little eyes of the train.
	var solar:=_breed==18
	var down:=Color("254c52") if solar else Color("313442")
	var bronze:=Color("b69055") if solar else Color("b97642")
	var flash:=Color("50bfa9") if solar else Color("edbd77")
	var normal:=Vector3(.874*s,.16,.492)
	for row in 3:
		for i in 9:
			var t:=i/8.
			var phase:=.014*sin(i*1.711+row*.413)
			var p:=_head+Vector3((.17+.059*sin(t*PI)-.021*row)*s,.153-.294*t-.058*row,-.011-.041*row+phase)
			var tip:=p+Vector3((.146+.062*row+.081*t)*s,.107-.342*t,-.267-.122*row-.044*sin(i*2.311))
			var bend:=p.lerp(tip,.479)+Vector3(.073*s,.072,-.021)
			var tint:=down.lerp(_light,.053+.347*t+.281*sin(i*2.4))
			blade(p,bend,tip,.071-.012*row,tint,5,normal)
			var mid:=p.lerp(bend,.434).lerp(bend.lerp(tip,.434),.434)
			var keel:=mid+normal*.011
			tube([p,keel,tip],[.007,.009,.001],bronze.lerp(_edge,.38*t),2 if solar else 5,4)
			if row==2 and i%2==0:
				var q:=keel.lerp(tip,.513)
				blade(q,tip+normal*.017,tip+Vector3(.016*s,.016,-.087),.019,flash,6 if solar else 4,normal)
	var nape:=_head+Vector3(.084*s,.176,-.04)
	for j in 4:
		var a:=nape+Vector3(.031*j*s,-.013*j,-.029*j)
		var end:=a+Vector3((.166+.066*j)*s,.328-.091*j,-.931+.11*j)
		var apex:=a+Vector3(.177*s,.342-.045*j,-.291)
		_vane(a,apex,end,.075,bronze.lerp(flash,.27+.21*sin(j*4.1)),down,Vector3(s,.58,.236),j*.784)
		if not solar:
			blade(a,apex+Vector3.UP*.021,end+Vector3(.046*s,.105,-.134),.018,flash,4,normal)
	for j in 10:
		var t:=j/9.
		var a:=_head+Vector3(.128*s,-.126-.433*t,-.013-.234*t)
		var mid:=a+Vector3((.159+.031*sin(j*2.42))*s,.057,-.132)
		var q:=mid+Vector3((.057+.071*t)*s,-.182-.147*t,-.174-.104*t)
		blade(a,mid,q,.133-.034*t,down.lerp(bronze,.272+.263*t),5,normal)
		blade(a+normal*.014,mid+normal*.037,q+normal*.013,.054,bronze.lerp(_edge,.571*t),5,normal)
	# Fine cap on the leading beak sweeps into the waxy cere.
	tube([_head+Vector3(.103*s,.079,.173),_head+Vector3(.091*s,.081,.271),
			_head+Vector3(.034*s,-.003,.396),_head+Vector3(.011*s,-.107,.479)],
			[.009,.013,.008,.001],_edge.lerp(bronze,.461),2,7)

func _coronet(s:float)->void:
	for j in 14:
		var t:=j/13.
		var a:=_head+Vector3((.034+.18*t)*s,.191-.293*t,-.008-.056*t)
		var b:=a+Vector3(s*(.05+.19*t),.371-.29*t,-.184)
		var d:=a+Vector3(s*(.103+.226*t),.339-.478*t+.12*cos(j*2.7),-.993+.271*t)
		var tint:=_under.lerp(_edge,.251+.128*sin(j*3.413))
		if _breed==18:
			d.y+=.232*(1.-t)
			tint=_dark.lerp(_light,.637+.18*sin(j*1.867))
		_vane(a,b,d,.094-.042*t,tint,_dark,Vector3(s,.39,.247),j+s)
		if j%3==0:_spur(a,b+Vector3.UP*.031,d+Vector3(0,.077,-.121),.019,_edge,5,8)

# The elbow points back. The rear stifle and the long, elevated heel
# form the opposed angles of the hind leg. A wyvern balances farther
# forward on two large feet, beneath the centre of its breast.
func _dragon_leg(s:float,front:bool)->void:
	var out:=Vector3.RIGHT*s
	var z:=-.86 if _biped else (.614+_GIRDLE.SPAN if front else -.692-_GIRDLE.PELVIS)
	var x:=.268 if _biped else .346
	var hip:=Vector3(s*x,1.338 if _biped else (1.315 if front else 1.395),z)
	part(("leg_l" if s<0. else "leg_r")+("f" if front else "b"),hip)
	var knee:=Vector3(s*(x+.112),.813 if front else .838,z+(-.202 if front else .286))
	var heel:=Vector3(s*(x+.136),.362 if front else .459,z+(.041 if front else -.154))
	var palm:=Vector3(s*(x+.132),.136,z+(.184 if _biped else .082))
	var mid:=hip.lerp(knee,.456)+out*.023
	var calf:=knee.lerp(heel,.307)+out*.024
	var width:=(.235 if front else .283)*(1.09 if _breed in [14,15,16] else 1.)
	var horn:=_edge.lerp(_BONE,.384)
	if _bone:
		# The marrow is visible through the split ulna and radius.
		tube([hip,mid,knee],[.105,.056,.084],_edge,8,11)
		tube([knee,calf,heel,palm],[.073,.048,.053,.041],_edge,8,10)
		tube([knee,calf+Vector3(.048*s,0,-.071),heel+out*.047,palm],
				[.035,.029,.026,.022],_light,8,8)
		tube([hip,mid+out*.079,knee,calf+out*.054,heel,palm],
				[.023,.014,.028,.011,.018,.009],_soul,6,6)
		for joint:Vector3 in [hip,knee,heel]:
			for j:float in [-1.,1.]:
				ball(joint+out*j*.042,Vector3(.068,.086,.083),horn,8,Vector3.ZERO,9)
			ball(joint+out*.102,Vector3(.018,.034,.04),_soul,6,Vector3.ZERO,7)
	else:
		# Deep muscle bellies fade to a pair of taut cords below the knee.
		tube([hip+Vector3(-.117*s,.229,-.042),hip+Vector3(-.048*s,.127,-.017),
				hip,mid,knee,calf,heel.lerp(calf,.23),heel,heel.lerp(palm,.62),palm],
				[.048,Vector2(.146,.205),Vector2(.19,width),Vector2(.189,width*.883),
				Vector2(.148,.168),Vector2(.141,.159),.093,.096,.073,.092],_base,_skin,15)
		tube([hip+Vector3(0,.084,.093),mid+Vector3(.074*s,.042,.076),
				knee+Vector3(.058*s,0,.065),calf+out*.076],
				[.105,.141,.082,.036],_base.lerp(_light,.107),_skin,10)
		for k:float in [-1.,1.]:
			tube([knee+out*.082,calf+Vector3(.11*s,0,.056*k),heel+Vector3(.077*s,0,.04*k),
					palm+out*.062],[.057,.05,.024,.021],_base.lerp(_light,.236),_skin,8)
		# Interlocking rows of overlapping plates follow the muscle fibres.
		for j in 5:
			var t:=j*.181
			var p:=hip.lerp(knee,t)+out*(.141+.031*sin(PI*t))
			for k:float in [-1.,0.,1.]:
				var a:=p+Vector3(-.028*s*absf(k),-.041*absf(k),width*.484*k)
				var tip:=a+Vector3(.075*s,-.184+.009*j,-.142+.028*k)
				_scute(a,tip,Vector3(s,.083,k*.713),.104-.008*j,_base.lerp(_light,.486-.06*j),_skin)
		for j in 6:
			var t:=j*.155
			var a:=knee.lerp(heel,t)+out*(.124-.046*t+.044*sin(t*PI))
			_scute(a,a+Vector3(.038*s,-.137,-.093),out,.072-.004*j,_base.lerp(_light,.253))
	# The leading spur grows from the point of the elbow or calcaneus.
	var root:=(knee if front else heel)+out*.058
	_spur(root,root+Vector3(.087*s,.042,-.18),root+Vector3(.139*s,.167,-.305),.069,horn)
	if _breed in [14,16]:
		for j in 3:
			var a:=hip.lerp(mid,.148+j*.29)+out*.14
			gem(a,a+Vector3(.128*s,.112-.033*j,-.267+.032*j),.068-.008*j,_light.lerp(_soul,.23))
	elif _breed==12:
		_spur(root+Vector3(.063*s,.049,-.129),root+Vector3(.128*s,.139,-.143),
				root+Vector3(.13*s,.202,-.176),.029,_soul,6)
	elif _biped:
		for j in 5:
			var p:=mid.lerp(knee,.19*j)+out*.116
			blade(p,p+Vector3(.127*s,-.05,-.278),p+Vector3(.088*s,-.21,-.44+.046*j),
					.081,_light.lerp(_edge,.35),5,out)
	# Knuckled digits finish in hooked nails just clear of the ground.
	ball(palm-Vector3.UP*.031,Vector3(.137,.101,.139),_edge if _bone else _dark,8,Vector3.ZERO,12)
	for digit in range(-1,2):
		var ray:=Vector3(digit*.124,0,.301-.038*absf(digit))
		var toe:=palm+ray*.68-Vector3.UP*.073
		var knuckle:=palm+ray*.479-Vector3.UP*.047
		tube([palm+ray*.162-Vector3.UP*.035,knuckle,toe],[.052,.065,.05],_edge if _bone else _base,8,9)
		_scute(knuckle+Vector3.UP*.053,toe+Vector3.UP*.038,Vector3.UP,.055,_light)
		tube([toe,toe+ray*.169+Vector3.UP*.016,palm+ray-Vector3.UP*.131],
				[.048,.035,.002],horn,8,9)
	var dew:=palm+Vector3(-.053*s,.064,-.037)
	_spur(dew,dew+Vector3(-.084*s,.055,-.126),dew+Vector3(-.085*s,-.093,-.177),.041,horn)

func _leg(s:float,front:bool)->void:
	if not _bird:
		_dragon_leg(s,front)
		return
	var z:=(.603 if front else -.653) if not _biped else -.217
	var x:=.368 if not _biped else .274
	var hip:=Vector3(s*x,1.015,z)
	part(("leg_l" if s<0. else "leg_r")+("f" if front else "b"),hip)
	var knee:=hip+Vector3(s*.088,-.346,-.152 if front else .246)
	var hock:=hip+Vector3(s*.056,-.59,.094 if front else -.084)
	var foot:=Vector3(s*(x+.085),.132,z+(.193 if _biped else .089))
	if _bone:
		tube([hip,knee,hock,foot],[.073,.051,.041,.028],_edge,8,9)
		tube([knee,hock+Vector3(.048*s,0,-.063),foot],[.031,.02,.018],_light,8,7)
		for joint:Vector3 in [knee,hock]:ball(joint,Vector3(.087,.077,.083),_edge,8,Vector3.ZERO,9)
	else:
		var width:=.174 if front else .218
		tube([hip+Vector3(0,.174,0),hip,knee,hock,foot],
				[.064,width,.138 if front else .159,.078,.062],_base,_skin,12)
		for j in 3:
			var p:=hip.lerp(knee,j*.27)+Vector3(width*.65*s,0,0)
			blade(p,p+Vector3(.067*s,-.067,-.058),p+Vector3(.022*s,-.181,-.178),.081,
					_edge.lerp(_base,.23+j*.28),_skin,Vector3.RIGHT*s)
		tube([hock,foot],[.084,.055],_BRASS if _bird else _dark,8,9)
		for j in 5:
			var u:=.079+j*.169
			var p:=hock.lerp(foot,u)+Vector3(.069*s,.035,.01)
			_scute(p,p+Vector3(.011*s,-.116,-.064),Vector3(s,.039,.127),.055,_base.lerp(_light,.421))
	ball(foot-Vector3.UP*.031,Vector3(.133,.101,.148),_edge if _bone else _dark,8,Vector3.ZERO,10)
	for digit in range(-1,2):
		var aim:=Vector3(digit*.099,0,.202-.035*absf(digit))
		var apex:=foot+aim+Vector3.DOWN*.045
		tube([foot+aim*.249-Vector3.UP*.055,foot+aim*.673-Vector3.UP*.071,apex],
				[.054,.059,.035],_BRASS if _bird else _light,8,7)
		tube([apex,apex+aim*.38+Vector3.DOWN*.017,apex+aim*.481+Vector3.DOWN*.082],
				[.037,.024,.002],_BLACK if _bird else _BONE,8,7)
	if _biped:tube([foot,foot+Vector3(0,.023,-.145),foot+Vector3(0,-.052,-.212)],[.035,.029,.001],_BLACK,8,7)

# Primary feathers have a raised rachis and a narrower outer vane. The shafts
# and eyes of the train live on the same curved grid as the barbs.
func _vane(start:Vector3,bend:Vector3,end:Vector3,width:float,outer:Color,inner:Color,normal:Vector3,seed:float,ocellus:=false)->void:
	var rows:=34 if ocellus else 19
	var half:=9 if ocellus else 4
	var width_axis:=(end-start).cross(normal).normalized()
	var stripe:=.681+.038*sin(seed*3.1)
	for i in rows+1:
		var t:=float(i)/rows
		var p:=start.lerp(bend,t).lerp(bend.lerp(end,t),t)
		var axis:=(bend-start).lerp(end-bend,t).normalized()
		var up:=width_axis.cross(axis).normalized()
		var lateral:=axis.cross(up).normalized()
		var ramp:=maxf(.006,sin(PI*pow(t,1.67 if ocellus else 1.15)))
		var span:=width*pow(ramp,.49 if ocellus else .58)
		if ocellus:span*=.32+.81*smoothstep(.35,.8,t)
		var tint:=inner.lerp(outer,smoothstep(.09,.89,t))
		for j in 2*half+1:
			var u:=(j-half)/float(half)
			var edge:=absf(u)
			var x:=u*(1.+.117*u)
			var groove:=sin(92.*t-5.7*edge+seed)
			var notch:=pow(maxf(0.,sin(37.*t+seed+u*.88)),12.)*pow(edge,4.)
			var q:=p+lateral*span*x*(1.-.206*notch)
			q+=up*span*(.125-.26*edge+.031*groove+.064*x*sin(t*4.3+seed))
			q-=axis*span*edge*.265
			var n:=up+lateral*(.265*signf(u)-.042*groove)+axis*.041*groove
			var col:=tint.lerp(_dark,edge*.27+.111-.095*groove)
			if not ocellus:
				var chevron:=1.-smoothstep(.0,.062,absf(t-stripe-.049*edge))
				col=col.lerp(_edge,.38*chevron)
			if j==half:col=col.lerp(_edge,.53)
			if ocellus:
				var oval:=Vector2(u*1.52,(t-.762)*7.22).length()
				if oval<1.17:col=_dark
				if oval<1.048:col=_edge
				if oval<.838:col=_light
				if oval<.617:col=Color("#16648c")
				if Vector2(u*1.52,(t-.786)*7.22).length()<.428:col=_BLACK
				if j==half+1 and i==roundi(.81*rows):col=_soul
			elif _breed==17 and t>.78 and j==half:
				col=_soul
			var v:=point(q,n,Vector2(.5*u+.5,t),col,5)
			if i and j:_cell(v,2*half+1)

func _wing(s:float)->void:
	# The leg socket sits at (+/- .456,1.377,.111). Move the shoulder
	# forward before sweeping back so the rising stroke misses the shin.
	var root:=Vector3(s*.32,1.184,.615)
	part("wing_l" if s<0. else "wing_r",root)
	var elbow:=Vector3(s*1.04,1.351,.15)
	var palm:=Vector3(s*1.492,1.881,.348)
	if _breed==13:palm+=Vector3(s*.081,.228,.121)
	if _breed==15:palm+=Vector3(s*.21,-.19,.249)
	if _breed==16:palm+=Vector3(s*.056,.158,-.223)
	var shoulder:=_edge if _bone else _base
	_wrist(s,elbow,palm)
	tube([root,root.lerp(elbow,.44)+Vector3.UP*.064,elbow,elbow.lerp(palm,.46)+Vector3.UP*.063,palm],
			[.093,.082,.068,.052,.04] if _bone else [.171,.154,.103,.097,.076],shoulder,_skin,12)
	ball(elbow,Vector3(.126,.102,.127),shoulder,_skin,Vector3.ZERO,10)
	for i in 9:
		var t:=.011+.105*i
		var p:=elbow.lerp(palm,t)+Vector3.UP*(.121*sin(PI*t)+.042)
		var rear:=p+Vector3(.228*s,.11+.067*t,-.211-.141*t)
		_scute(p,rear,Vector3(.36*s,.721,.624),.119-.032*t,_light if _bone else _base,5 if _bird else 8)
	if not _biped:
		_spur(palm,palm+Vector3(.099*s,.249,.109),palm+Vector3(.318*s,.33,-.141),.115,_light,8,14)
		_spur(palm,palm+Vector3(-.051*s,.081,.271),palm+Vector3(.071*s,-.072,.446),.062,_edge)
		for j in 9:
			var p:=root.lerp(elbow,j/9.)+Vector3(.023*s,.103,0.)
			var tip:=p+Vector3(s*(.268+.073*sin(j*2.319)),.01+.117*sin(j*2.3),-.209-.018*j)
			_scute(p,tip,Vector3(.245*s,.907,.37),.089,_light.lerp(_dark,j/12.))
			if j%2==1:_spur(p,p+Vector3(.092*s,.084,-.127),tip,.037,_base)
	# Anchor the wing at the wrist. The leading arm is clear of the rider.
	if _biped:
		var normal:=Vector3(-.25*s,1.,.165).normalized()
		for j in 17:
			var t:=j/16.
			var anchor:=palm.lerp(elbow,smoothstep(.34,1.,t))
			var span:=1.52+1.23*cos(t*PI*.737)
			var rise:=.98+.97*pow(1.-t,1.3)+.057*sin(j*.99)
			var sweep:=.167-2.37*sin(PI*t*.821)
			if _breed==15:
				span+=.26*(1.-t)
				sweep+=.306
			if _breed==17:
				rise+=.41*cos(t*PI*.8)
				sweep-=.171*sin(j*2.7)
			var tip:=Vector3(s*span,rise,sweep)
			var control:=anchor.lerp(tip,.507)+Vector3(s*.219,.294+.051*sin(j),.068)
			var color:=_edge.lerp(_light,.22+.38*t)
			if _breed==17:color=_light.lerp(_edge,.44+.29*cos(j*1.37))
			if _breed==18:color=_under.lerp(_edge,.15+.111*sin(j))
			_vane(anchor,control,tip,.208-.051*t,color,_dark,normal,j+.23*s)
			if _breed==17 and j%2==0:
				blade(anchor,control+Vector3.UP*.066,tip+Vector3(s*.12,.218,-.301),.041,_soul,4,normal)
		# Two stepped rows of coverts with different root positions.
		for row in 2:
			for j in 11:
				var t:=j/10.
				var a:=root.lerp(palm,t)+Vector3(0,.041,.046)
				var d:=a+Vector3(s*(.446+.33*t),.047+.113*t,-.481-.371*sin(t*PI))*(1.-.32*row)
				var b:=a.lerp(d,.48)+Vector3(.112*s,.135+.071*row,.061)
				var c:=_base.lerp(_light,.243+.212*row+.173*sin(j*2.515))
				blade(a,b,d,.16-.036*row,c,5,normal)
		if _breed==15:
			for j in 3:
				var a:=palm+Vector3(s*.05*j,.024*j,-.042*j)
				tube([a,a+Vector3(s*.074,.141,.15),a+Vector3(s*.09,.03,.365-.043*j)],[.051,.034,.002],_STEEL,8,7)
		return
	var tips:=[Vector3(2.642*s,2.24,-.053),Vector3(2.533*s,1.663,-.991),Vector3(2.179*s,1.38,-1.617),
				Vector3(1.686*s,1.052,-1.893),Vector3(1.173*s,.965,-1.563),Vector3(.687*s,.918,-1.003),elbow]
	var controls:Array[Vector3]=[]
	for j in tips.size():
		var p:Vector3=tips[j]
		if _breed==12:
			p.y+=.171*cos(j*.873)
			p.z-=.274*sin(.583*j)
		if _bone:p.y+=.201*sin(j*1.61)
		if _breed==14:p+=Vector3(s*(.13 if j%2==0 else -.029),.231-.056*j,-.089*j)
		if _breed==16:p=elbow.lerp(p,.881)+Vector3(.087*s,.12*sin(j*2.),0)
		if j==tips.size()-1:p=elbow
		tips[j]=p
		var k:=palm.lerp(p,.47)+Vector3(.193*s,.321-.041*j,.084)
		if j==tips.size()-1:k=elbow.lerp(palm,.46)+Vector3.UP*.063
		controls.append(k)
		tube([palm,k,p],[.078 if j==0 else .045,.046 if j==0 else .033,.009],_edge if _bone else _light,8,8)
		if j<6:
			var d:=(p-k).normalized()
			if _breed in [14,16]:
				_spur(p-d*.217,p+d*.119,p+d*.274+Vector3(.019*s,-.173,-.119),.053,_light,3)
				gem(p-d*.226,p+d*.097+Vector3(.011*s,.036,-.111),.023,_light)
			else:
				tube([p-d*.09,p+d*.088,p+d*.201+Vector3.DOWN*.142],[.024,.018,.001],_edge,8,7)
		if j>0:
			part("sail_l" if s<0. else "sail_r",root)
			_sail(palm,controls[j-1],tips[j-1],k,p,j,s)
			part("wing_l" if s<0. else "wing_r",root)
	for j in 5:
		var a:=_ray(palm,controls[0],tips[0],.146*j)
		var top:=a+Vector3(.231*s,.247-.027*j,-.021)
		_spur(a,a+Vector3(.074*s,.148,.099),top-Vector3.UP*.061,.066-.007*j,_light,8,7)

func _wrist(s:float,elbow:Vector3,palm:Vector3)->void:
	# Raised cords trace the extensor into the thumb. All relief lives
	# on the wing joint and travels with the bones beneath the membrane.
	var length:=elbow.direction_to(palm)
	var upper:=Vector3.UP.slide(length).normalized()
	var leading:=Vector3.BACK.slide(length).normalized()
	for lane in 3:
		var out:=upper.lerp(leading,.418*lane).normalized()
		var path:=[]
		var sizes:=[]
		for i in 7:
			var t:=i/6.
			var p:=elbow.lerp(palm,t)+Vector3.UP*sin(t*PI)*.059
			path.append(p+out*lerpf(.065 if _bone else .106,.063,t))
			sizes.append(.004+.012*sin(t*PI))
		tube(path,sizes,_light if lane else _edge,8 if lane else 2,6)
	for j in 8:
		var t:=.071+.108*j
		var p:=elbow.lerp(palm,t)+leading*(.071-.027*t)+upper*.035
		var tip:=p+leading*(.161-.063*t)+length*.172+upper*lerpf(.068,.123,t)
		if _breed in [14,16]:
			gem(p,tip,.039+.011*cos(2.71*j),_light.lerp(_soul,.338))
		elif _biped:
			var gold:=Color("b18954") if _breed==18 else _edge
			blade(p,p.lerp(tip,.443)+upper*.069,tip,.074,_light.lerp(gold,.193+.43*t),5,upper)
			blade(p+upper*.008,p.lerp(tip,.443)+upper*.096,tip+upper*.021,.022,gold,5,upper)
		else:
			_spur(p,p.lerp(tip,.422)+leading*.038,tip,.026,_edge,8,6)
			tube([p,tip],[.009,.002],_soul,6,5)

func _sail(palm:Vector3,b:Vector3,end:Vector3,c:Vector3,tip:Vector3,cell:int,s:float)->void:
	const M:=16
	const N:=22
	# Interpolate along each phalanx with the same cubic curve used by tube().
	for i in M+1:
		for j in N+1:
			var u:=float(j)/N
			var v:=(.023+.977*i/M)
			var bow:=sin(PI*u)
			var cut:=.151+.062*sin(cell*1.79)+.023*sin(17.*u+cell)+.011*sin(31.*u-cell)
			if _bone:cut=.335+.229*sin(cell*6.37+18.*u)+.065*sin(48.*u)
			if _breed==16:cut=.152+.074*absf(sin(9.42*u))
			var t:=v*(1.-bow*cut)
			var a:=_ray(palm,b,end,t)
			var d:=_ray(palm,c,tip,t)
			var forward:=_ray(palm,b,end,t+.004).lerp(_ray(palm,c,tip,t+.004),u)-a.lerp(d,u)
			var n:=(d-a).cross(forward).normalized()*s
			if n.y<0.:n=-n
			var p:=a.lerp(d,u)
			var fold:=sin(u*18.85+.22*sin(t*7.))
			p+=n*(.111*sin(PI*t)+.009*fold)*bow
			var col:=_dark.lerp(_under,.259+.53*t)
			var fissure:=absf(sin((t-.203*absf(u-.48)+.018*sin(u*13.+cell))*19.5))
			col=col.lerp(_light,.181*(1.-smoothstep(.0,.176,fissure)))
			col=col.lerp(_light,.122*bow*(1.+fold))
			var tag:=6 if _breed in [12,13] else 3
			if j==0 or j==N:col=_light
			if i==M or (_breed==12 and i==M-2):col=_soul.lerp(_base,.54)
			var idx:=point(p,n+(d-a).normalized()*(.31*cos(PI*u)+.054*fold),Vector2(u,v),col,tag)
			if i and j:_cell(idx,N+1)

func _ray(a:Vector3,b:Vector3,c:Vector3,t:float)->Vector3:
	if t<.5:return a.cubic_interpolate(b,a,c,t*2.)
	return b.cubic_interpolate(c,a,c,t*2.-1.)

# Three turns of the tail expose different crystal faces to the light.
# Transport the side axis down the entire arc to keep the dorsal points
# upright even where the tangent reverses in front of the last bend.
func _mineral_river()->void:
	var root:=Vector3(0,1.04,-.752)
	part("tail",root)
	var guide:=[root,Vector3(.091,.991,-1.167),Vector3(.446,.837,-1.639),
		Vector3(.794,.751,-1.977),Vector3(.699,.682,-2.324),Vector3(.203,.557,-2.511),
		Vector3(-.562,.514,-2.582),Vector3(-1.082,.625,-2.817),Vector3(-1.28,.884,-3.184),
		Vector3(-1.101,1.118,-3.504),Vector3(-.579,1.226,-3.558),Vector3(.071,1.138,-3.497),
		Vector3(.647,.982,-3.437),Vector3(1.043,.918,-3.594),Vector3(1.202,1.066,-3.882),
		Vector3(1.153,1.317,-4.178),Vector3(.929,1.596,-4.286),Vector3(.534,1.742,-4.241)]
	for k in guide.size():guide[k].z-=.45*smoothstep(.0,8.,float(k))
	var centers:Array[Vector3]=[]
	var radii:=[]
	for i in guide.size()-1:
		var p:Vector3=guide[i]
		for j in 3:
			var t:=j/3.
			centers.append(p.cubic_interpolate(guide[i+1],guide[maxi(0,i-1)],guide[mini(guide.size()-1,i+2)],t))
			var radius:=.316*pow(1.-(i+t)/(guide.size()-1),1.61)+.048
			radii.append(Vector2(radius,radius*.861))
	centers.append(guide.back())
	radii.append(Vector2(.043,.043))
	tube(centers,radii,_base,8,15)
	var runs:=[[],[]]
	var sizes:=[]
	for i in range(1,centers.size()-1):
		var f:=i/float(centers.size()-1)
		var p:=centers[i]
		var axis:=centers[i-1].direction_to(centers[i+1])
		var side:=axis.cross(Vector3.UP).normalized()
		var up:=side.cross(axis)
		var r:float=radii[i].x
		var height:=(.214+.117*sin(i*2.519)+.16*(1.-f))*(1.-.514*f)
		var top:=p+up*r*.658
		var b:=top+up*height-axis*(.174-.079*f)
		gem(top,b,.064*(1.-.641*f),_light.lerp(_soul,.433+.331*sin(i*3.13)))
		for j in 2:
			var s:=2.*j-1.
			var base:=p+up*r*.339+side*(s*r*.571)
			var reach:=base-axis*(.273-.141*f)+(up+side*s)*(.246-.203*f)
			gem(base,reach,.076-.053*f,_under.lerp(_light,.5+.331*sin(i*1.433)))
			runs[j].append(p+side*(s*r*1.011))
		sizes.append(.014-.009*f)
		if i%6==0:ring(p,axis,r*1.003,.009-.004*f,_BRASS)
	for run:Array in runs:tube(run,sizes,_soul,6,6)
	var tip:=centers[-1]
	var dir:=centers[-2].direction_to(tip)
	var tangent:=dir.cross(Vector3.UP).normalized()
	for i in 8:
		var theta:=TAU*i/8.
		var outer:=tangent*cos(theta)+tangent.cross(dir)*sin(theta)
		_spur(tip,tip+dir*.278+outer*.121,tip+dir*(.381+.143*sin(i*2.6))+outer*.231,.054,_light if i%2 else _under,3,7)
	gem(tip,tip+dir*.571,.078,_under)
	_spur(tip,tip+dir*.267+Vector3.UP*.129,tip+dir*.668,.083,_light,3)

func _tail_spine()->void:
	var root:=Vector3(0,1.04,-.752)
	part("tail",root)
	var nodes:=[]
	var radii:=[]
	var reach:=3.64 if _breed in [12,13] else 3.42
	for i in 21:
		var u:=i/20.
		var wave:=.584 if _breed in [12,14] else .327
		var p:=root+Vector3(wave*sin(5.45*u)*u,-.523*sin(PI*u)+u*u*.244+.082*sin(TAU*u),-reach*u)
		nodes.append(p)
		radii.append((.125 if _bone else .35)*pow(1.-u,1.4)+.021)
		if i<2:continue
		var along:Vector3=(p-nodes[i-1]).normalized()
		var r:float=radii[i]
		if _bone:
			ball(p,Vector3(r*1.55,r*1.55,.069),_edge,8,Vector3.ZERO,8)
			for s:float in [-1.,1.]:gem(p,p+Vector3((r+.089)*s,.079,-.083),.034,_light,8)
		elif _breed==15:
			for s:float in [-1.,1.]:
				var d:=p+Vector3(.204*s,.039,-.342)
				blade(p,p.lerp(d,.51)+Vector3.UP*.093,d,.084,_edge.lerp(_under,u*.56),5)
		else:
			var a:=p+Vector3.UP*r*.77
			var b:=a+along*.146+Vector3.UP*(.121+.048*sin(i*.68))
			_spur(a,a+Vector3.UP*.173,b+along*.097,.062,_light,6 if _breed==12 else 3)
			for s:float in [-1.,1.]:
				var q:=p+Vector3(.746*s,.318,0)*r
				var d:=q+along*.281+Vector3(.133*s,.067,0)*(1.-u*.673)
				_scute(q,d,Vector3(.711*s,.734,0),.137-.092*u,_light)
				if i%2==1:_spur(q,q+Vector3(.074*s,.124,-.086),d+along*.079,.034,_light)
	tube(nodes,radii,_edge if _bone else _base,_skin,12)
	var tip:Vector3=nodes.back()
	var aim:Vector3=(tip-nodes[-2]).normalized()
	if _breed==12:
		for j in 7:
			var f:=(j-3.)/3.
			var p:=tip-aim*.197
			var d:=tip+Vector3(.372*f,.345+.22*sin(j*3.4),-.328+.103*absf(f))
			blade(p,tip+Vector3(.122*f,.261,-.077),d,.069,_dark.lerp(_soul,.421+.314*sin(j*4.)),6,Vector3.BACK)
			_spur(p,tip+Vector3(.099*f,.211,-.157),d+Vector3.UP*.096,.027,_light,6,7)
	else:
		gem(tip-aim*.095,tip+aim*.398,.092,_edge,8 if _bone else 3)

func _train()->void:
	var root:=Vector3(0,1.034,-.839)
	part("tail",root)
	var sun:=_breed==18
	# Two staggered rows make a full train without a flat fan at the base.
	for row in 2:
		var count:=15 if row==0 else 10
		for i in count:
			var f:=(float(i)/(count-1)-.5)*2.
			var angle:=f*(.902 if sun else .497)
			var length:=(2.51 if sun else 2.19)-.654*row-.323*f*f+.119*sin(i*2.39)
			var p:=root+Vector3(f*.157,.079*row,0)
			var tip:=p+Vector3(sin(angle)*length,.691+.359*row-.469*f*f,-cos(angle)*length)
			if not sun:tip+=Vector3(.18*sin(i*3.),.268*sin(i*1.453),-.365*(i%2))
			var c:=p+Vector3(.385*length*sin(angle),-.668+.129*row,-length*.641)
			var tint:=_light if sun else _light.lerp(_edge,.45+.343*cos(2.44*i))
			_vane(p,c,tip,.238 if sun else .169,tint,_dark,Vector3(.219*f,1.,.358),i+row*.43,sun)
			if not sun:
				blade(p,c+Vector3.UP*.118,tip+Vector3(.081*f,.336,-.35),.034,_soul,4)
	for i in 9:
		var t:=(i-4.)/4.
		var p:=root+Vector3(.22*t,.031,.2)
		blade(p,p+Vector3(.133*t,.18,-.411),p+Vector3(.454*t,-.005,-.882),.146,_edge.lerp(_light,absf(t)),5)


