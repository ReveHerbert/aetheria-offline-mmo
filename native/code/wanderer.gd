extends "res://code/astral_regalia.gd"

# The Wanderer at the Last Hour. Geometry lives in the same animated
# sockets as the other travelers. The two robe dyes and the two staves
# can still replace the ordinary pieces independently in the atelier.
const NIGHT:=Color("#29334d")
const FELT:=Color("#252f42")
const STORM:=Color("#334357")
const KELP:=Color("#344949")
const SALT:=Color("#adbac1")
const SILVER:=Color("#acaa9d")
const BRASS:=Color("#a69774")
const PEARL:=Color("#c4d2d7")
const GLASS:=Color("#609e9e")
const HEEL:=Vector3(.102,-1.052,.23)
const PIVOT:=Vector3(.201,.637,.295)

static func dress(body:Node3D,kit:Dictionary,portrait)->void:
	if not kit.has(0):
		var maker:=new()
		kit[0]=maker._assemble(portrait)
	var pieces:Array=kit[0]
	body.get_node("StarMantle").mesh=pieces[2]
	# The school token should read as a clasp behind the raised collar.
	# It shares its mesh with other Wizards. Adjust this socket alone.
	if not body.child_entered_tree.is_connected(_clasp):
		body.child_entered_tree.connect(_clasp)
	var relic:=body.get_node_or_null("ShoulderRelic")
	if relic:_clasp(relic)
	var instrument:=body.find_child("Orrery",true,false) as MeshInstance3D
	if not instrument:return
	instrument.mesh=pieces[3]
	for part in instrument.get_parent().get_children():
		if not part is MeshInstance3D or part==instrument:continue
		part.mesh=pieces[5 if part.position.is_equal_approx(FOCUS) else 4]

static func _clasp(part:Node)->void:
	if part.name!=&"ShoulderRelic" or not part is MeshInstance3D:return
	part.position=Vector3(-.442,1.58,-.235)
	part.scale=Vector3.ONE*.505

func _assemble(portrait)->Array:
	look=0
	gold=BRASS
	cloth=STORM
	stone=GLASS
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://code/wanderer.gdshader")
	mat.set_shader_parameter("wool",preload("res://art/vestment_0.webp"))
	mat.set_shader_parameter("etch",preload("res://art/etching.webp"))
	portrait.craft=self
	var pieces:=[]
	for cut in [_crown,_reefer,_coat,_armillary,_grip,_teardrop]:
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		cut.call()
		if pieces.is_empty():
			# The beard, jaw and loose hair stay on their original hinge.
			portrait._tresses()
			portrait._whiskers(true)
		surface.index()
		surface.generate_normals()
		var data:=surface.commit_to_arrays()
		if pieces.is_empty():
			var flutter:=PackedVector2Array()
			for p:Vector3 in data[Mesh.ARRAY_VERTEX]:
				flutter.append(Vector2(portrait._wind(p),0.))
			data[Mesh.ARRAY_TEX_UV2]=flutter
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		m.surface_set_material(0,mat)
		pieces.append(m)
	return pieces

func _sphere(at:Vector3,width:Vector3,c:Color,metal:=.18,gloss:=.63,sides:=7)->void:
	_tint(c,metal,gloss)
	var previous:=PackedVector3Array()
	for i in 6:
		var b:=PI*i/5.
		var line:=PackedVector3Array()
		for j in sides:
			var a:=TAU*j/sides
			var n:=Vector3(sin(b)*cos(a),cos(b),-sin(b)*sin(a))
			line.append(at+n*width)
		if i:
			for j in sides:_quad(previous[j-1],previous[j],line[j],line[j-1])
		previous=line

func _brim(a:float,t:float)->Vector3:
	# A wind-bent sweep over the brow, a low shoulder behind the left
	# ear and a long upturn over the bare side of the crown.
	var s:=sin(a)
	var c:=cos(a)
	var tears:=.006*sin(29.*a)+.004*cos(47.*a)-.021*pow(maxf(0.,cos(15.*a)),14.)
	var wave:=.06*sin(3.*a-.9)-.022*cos(5.*a+.72)
	var edge:=t*(1.+wave)+pow(t,5.)*tears
	var x:=s*lerpf(.107,.418,edge)+.044*t
	var z:=c*lerpf(.108,.341,edge)-.015
	# Uncover the weather eye in the front three-quarter view. The lip
	# catches the light on the windward side and dips behind the ear.
	var lift:=.042*s+.038*sin(2.*a+.71)+.057*c+.034*sin(4.*a-.53)
	lift+=.074*smoothstep(.42,.91,c)
	var y:=.245+.012*t*sin(3.*a+.34)+pow(t,1.48)*lift
	y+=pow(t,4.)*(tears-.021+.007*sin(9.*a))
	return Vector3(x,y,z)

func _crown()->void:
	var previous:=PackedVector3Array()
	for v:float in [.0,.22,.46,.74,.91,.969,.996,1.]:
		var line:=PackedVector3Array()
		for j in 145:
			var a:=TAU*j/144.
			var p:=_brim(a,v)
			line.append(p)
			if v>0. and j:
				var lint:=.023*cos(2.4*j)+.032*sin(.44*j)+.016*sin(.18*j)
				var tint:=FELT.lerp(NIGHT,v).lightened(lint)
				_tint(tint if v<.99 else STORM.lerp(SALT,.29),.0)
				_quad(previous[j-1],previous[j],p,line[j-1])
		previous=line
	var thread:=PackedVector3Array()
	for j in 128:thread.append(_brim(j*TAU/128.,.978)+Vector3.UP*.0017)
	_wire(thread,.0042,BRASS,true)
	for j in 59:
		var a:=TAU*j/59.
		if j%11 in [6,7]:continue
		var stitch:=PackedVector3Array()
		for i in 4:
			var t:=i/3.
			var p:=_brim(a+.065*t,.943+.018*sin(PI*t))
			p.y+=.004+.005*sin(PI*t)
			stitch.append(p)
		_wire(stitch,.0024,SALT if j%4 else SILVER)
	# The pearls are sewn into the exposed crescent. Several pairs are
	# missing and a few individual salt icicles hang from the reverse.
	for j in 64:
		var a:=lerpf(-1.85,.74,j/63.)
		if j in [3,8,9,10,19,33,49,50,59]:continue
		var radius:=.0062+.0054*pow(.5+.5*cos(j*2.39),2.)+.0055*pow(maxf(0.,cos(.34*j)),4.)
		var p:=_brim(a,.987)+Vector3.UP*radius*.31
		var hue:=PEARL.lerp(SILVER,.56*pow(cos(2.18*j),2.))
		_sphere(p,Vector3(radius,radius*1.04,radius),hue,.12,.87)
	for j in 39:
		var a:=j*TAU/39.
		if a>.1 and a<.55:continue
		var p:=_brim(a,1.)
		var length:=.005+.038*pow(.5+.5*sin(j*3.97),3.)
		var tip:=p+Vector3(.003*cos(j*2.),-length,.004*cos(a))
		_leaf(p,tip,Vector3(.0026,0,0),Vector3.BACK*.0026,SALT)
		if length>.027:_sphere(tip,Vector3(.002,.003,.002),SALT,.07,.61,5)
	# A torn, sunken secondary fold points down behind the main hook.
	var sections:=[
		Vector4(0,.229,-.015,.141),Vector4(-.004,.271,-.018,.148),
		Vector4(-.009,.279,-.018,.129),Vector4(-.026,.317,-.025,.146),
		Vector4(-.037,.329,-.026,.129),Vector4(-.044,.378,-.033,.136),
		Vector4(-.049,.394,-.038,.106),Vector4(-.051,.419,-.046,.104),
		Vector4(-.044,.443,-.052,.074),Vector4(-.073,.466,-.054,.079),
		Vector4(-.079,.49,-.059,.063),Vector4(-.118,.516,-.062,.062),
		Vector4(-.15,.531,-.068,.047),Vector4(-.194,.523,-.058,.033),
		Vector4(-.225,.49,-.044,.018),Vector4(-.226,.46,-.047,.006),
		Vector4(-.243,.44,-.055,.001)]
	var angles:=[.0,.03,.08,.14,.12,.13,.09,-.02,-.05,.17,.27,.68,1.4,1.97,2.38,2.6,2.73]
	for k in sections.size():
		var p:Vector4=sections[k]
		var angle:float=angles[k]
		var axis:=Vector3(cos(angle),sin(angle),0)
		var line:=PackedVector3Array()
		for j in 49:
			var a:=TAU*j/48.
			var gather:=.102*sin(4.*a+.8*k)+.048*sin(13.*a-.88*k)+.037*cos(7.*a+.4*k)
			var r:=p.w*(1.+gather)
			var point:=Vector3(p.x,p.y,p.z)+(axis*sin(a)+Vector3.BACK*cos(a)*1.12)*r
			point.y+=r*.119*sin(3.*a+.37*k)*smoothstep(1.,5.,k)
			line.append(point)
			if k and j:
				var fold:=.18 if k in [2,4,6,8,10,13] else .03*cos(a*3.+k)
				_tint(NIGHT.lightened(.021*cos(a*5.)+.52*gather).darkened(fold),0.)
				_quad(previous[j-1],previous[j],point,line[j-1])
		previous=line
	for k in 13:
		var u:=k/12.
		var p:=Vector3(-.121,.382,-.073)
		var q:=Vector3(-.278,.439,-.12)
		var r:=Vector3(-.195,.296,-.106)
		var end:=Vector3(-.245,.268-.023*cos(k*.78),-.083)
		var last:=PackedVector3Array()
		for j in 12:
			var t:=j/11.
			var v:=p.bezier_interpolate(q,r,end,t)
			var spread:=(1.-t*.97)*sin(u*PI)
			v.z+=(u-.5)*.136*(1.-t*.83)
			v.y+=.025*spread
			v.x+=.006*sin(4.*PI*u+t)
			last.append(v)
			if j and k:
				_tint(STORM.darkened(.13+.21*cos(u*4.)),.0)
				_quad(previous[j-1],previous[j],v,last[j-1])
		previous=last
	for k in 2:
		var cord:=PackedVector3Array()
		for j in 65:
			var a:=TAU*j/65.
			cord.append(Vector3(.151*sin(a)-.004,.257+.011*k+.015*sin(a+.4)+.003*cos(a*7.),.16*cos(a)-.018))
		_wire(cord,.0047,KELP.lightened(.09*k),true)

# A rolled sea-green collar. The astrolabe hangs on the near shoulder
# from a single split ring, clear of the beard and the opposite hand.
func _reefer()->void:
	var last:=PackedVector3Array()
	for i in 8:
		var t:=i/7.
		var line:=PackedVector3Array()
		for j in 71:
			var u:=j/70.
			var a:=lerpf(.78,TAU-.78,u)
			var neck:=Vector3(.171*sin(a),1.612,.174*cos(a)-.037)
			var up:=pow(maxf(0.,sin(PI*u)),.78)
			var shell:=Vector3((.228+.042*up)*sin(a),1.661+.122*up+.013*sin(9.*a)*up,.247*cos(a)-.038)
			var p:=neck.lerp(shell,t)+Vector3(sin(a),.12,cos(a))*.033*sin(t*PI)
			line.append(p)
			if i and j:
				_tint(KELP.lerp(STORM,.28+.24*sin(t*9.+a)),.0)
				_quad(last[j-1],last[j],p,line[j-1])
		last=line
	_wire(last,.0071,SILVER)
	var n:=Vector3(-.41,.4,.82).normalized()
	var x:=Vector3.UP.cross(n).normalized()
	var y:=n.cross(x)
	var at:=Vector3(-.298,1.552,.27)
	var silver:=SILVER.darkened(.13)
	var top:=at+.101*y
	_wire([last[-7],top+Vector3.UP*.009,top-y*.018],.006,silver)
	_hoop(top,x*.016,y*.018,.005,BRASS,16)
	for layer in 3:
		var radius:=.083-.009*layer
		_hoop(at+n*(layer*.004),x*radius,y*radius,.004 if layer!=1 else .006,BRASS if layer!=1 else OXIDE,36)
	for j in 24:
		var a:=TAU*j/24.
		var radius:=x*cos(a)+y*sin(a)
		var next:=x*cos(a+TAU/24.)+y*sin(a+TAU/24.)
		var b:=at+radius*.069
		var c:=at+next*.069
		_tint(PEARL.lerp(GLASS,.31+.19*sin(a*3.)),.25,.75)
		_quad(at+n*.012,b,c,at+n*.012)
		_wire([at+radius*.064+n*.014,at+radius*(.094 if j%6==0 else .078)+n*.011],.0018,silver)
	for i in 2:
		var u:Vector3=x if i==0 else y
		_wire([at-u*.078+n*.015,at+u*.078+n*.015],.0028,silver)
	_sphere(at+n*.018,Vector3.ONE*.018,BRASS,.86,.07)
	_sphere(at+n*.033,Vector3.ONE*.012,GLASS,.11,.73)

func _lapels()->void:
	# Two turned-back leaves meet just above the buckle. The lacing
	# sits on raised pads where the layers overlap under the straps.
	for side:float in [-1.,1.]:
		var prev:=PackedVector3Array()
		var edge:=PackedVector3Array()
		var seam:=PackedVector3Array()
		for i in 25:
			var t:=i/24.
			var center:=Vector3(side*(.023+.109*pow(1.-t,2.)),1.615-.507*t,.19+.032*sin(PI*t)+.06*pow(1.-t,4.))
			var line:=PackedVector3Array()
			for j in 9:
				var u:=j/8.
				var p:=center+Vector3(side*u*(.064+.056*(1.-t)),.047*u,-.086*u*u)
				p.z+=.012*sin(u*PI*3.)+.009*cos(t*25.+u*2.7+side)
				line.append(p)
				if i and j:
					_tint(KELP.lerp(NIGHT,u).lightened(.047*cos(u*8.-1.1)),0.)
					_quad(prev[j-1],prev[j],p,line[j-1])
			edge.append(line[0])
			seam.append(line[2]+Vector3.BACK*.003)
			if i in [8,12,16,20]:
				var pin:=line[1]+Vector3.BACK*.008
				_sphere(pin,Vector3(.023,.023,.011),OXIDE,.86,.06,9)
				_sphere(pin+Vector3.BACK*.011,Vector3(.015,.016,.009),BRASS,.74,.12)
			prev=line
		_wire(edge,.0057,SILVER)
		_wire(seam,.0032,GLASS)

func _coat()->void:
	_harness()
	_lapels()
	for tier in 3:
		var previous:=PackedVector3Array()
		var ends:=PackedVector3Array()
		for row in 9:
			var t:=row/8.
			var line:=PackedVector3Array()
			for j in 91:
				var u:=j/90.
				var a:=lerpf(.215+tier*.11,TAU-.24-tier*.10,u)
				var hem:=1.-tier*.173
				var p:=_shoulder(a,.024+t*(hem-.024),.007+tier*.019)
				var wave:=.014*sin(12.*a+2.*t)+.014*cos(21.*a+tier*.6)
				p+=Vector3(sin(a),.39,cos(a))*(wave*t+.026*pow(t,3.))
				var rip:=.018*sin(19.*a+.5*tier)+.014*cos(39.*a)-.033*pow(maxf(0.,cos(15.*a)),8.)
				p.y+=pow(t,3.)*rip
				line.append(p)
				if row and j:
					var hue:Color=[FELT,KELP,STORM][tier]
					_tint(hue.lightened(.051*cos(9.*a+3.*t)+.029*sin(14.*a)+2.*wave),.0)
					_quad(previous[j-1],previous[j],p,line[j-1])
			ends.append(line[-1])
			previous=line
		_wire(ends,.0049,BRASS)
		_wire(previous,.0048 if tier!=1 else .0062,[SILVER,BRASS,GLASS][tier])
		for j in range(1,90):
			var at:=previous[j]
			var alpha:=pow(.5+.5*cos(j*2.7+tier),2.)
			var tip:=at+Vector3(.006*sin(j*3.7),-.012-.046*alpha,.008*cos(j))
			if j%3!=0:
				_leaf(at,tip,Vector3.RIGHT*.006+Vector3.BACK*.005,Vector3.BACK*.006,STORM.lerp(SALT,alpha*.67))
			if j%6==1:
				_sphere(at,Vector3(.012,.014,.011),SALT,.07,.65,6)
				var hinge:=at.lerp(previous[j+1],.26)
				_sphere(hinge,Vector3(.004,.006,.003),PEARL,.09,.33,5)

# The binding spirals around the shaft below the cage, leaving the grip
# at y=-.35 clear. Its centers are the actual grip and jewel bind points.
func _grip()->void:
	var axis:=HEEL.direction_to(PIVOT)
	var x:=Vector3.BACK.cross(axis).normalized()
	var z:=axis.cross(x)
	var last:=PackedVector3Array()
	for i in 45:
		var t:=i/44.
		var p:=HEEL.lerp(PIVOT,t)
		var line:=PackedVector3Array()
		for k in 10:
			var a:=k*TAU/10.+t*9.
			var r:=.022+.004*cos(t*4.82)+.006*smoothstep(.55,1.,t)+.002*cos(3.*a+14.*t)
			line.append(p+r*(x*cos(a)+z*sin(a)))
		if i:
			for k in 10:
				var c:=GLASS.lerp(OXIDE,.36+.27*sin(21.*t+k*2.8))
				_tint(c,.16,.31)
				_quad(last[k-1],last[k],line[k],line[k-1])
		last=line
	for segment in [Vector2(.035,.304),Vector2(.451,.958)]:
		for k in 3:
			var strand:=PackedVector3Array()
			for j in 39:
				var u:=j/38.
				var t:=lerpf(segment.x,segment.y,u)
				var a:=k*TAU/3.+t*32.
				var p:=HEEL.lerp(PIVOT,t)
				var r:=.024+.007*t+.003*sin(k*2.+t*27.)
				strand.append(p+r*(x*cos(a)+z*sin(a)))
			_wire(strand,.005 if k else .003,SILVER if k==1 else OXIDE)
	for t:float in [.018,.308,.32,.44,.455,.95,.963,.981,.99]:
		var radius:=.031 if t<.92 else .044
		_hoop(HEEL.lerp(PIVOT,t),x*radius,z*radius,.006,BRASS if t<.981 else SILVER,14)

func _armillary()->void:
	var x:=Vector3(.88,.431,.198).normalized()
	var y:=Vector3.UP
	var z:=x.cross(y).normalized()
	var up:=z.cross(x)
	# Tilted, chased brass equator with open-work notches, a broken
	# meridian and tiny hinge pins. Only the glass drop inherits the cast.
	var last:=PackedVector3Array()
	for i in 65:
		var a:=TAU*i/64.
		var arm:=x*cos(a)+z*sin(a)
		var middle:=FOCUS+up*.041
		var ring:=PackedVector3Array([middle+arm*.189+up*.017,middle+arm*.19-up*.017,
			middle+arm*.178-up*.016,middle+arm*.178+up*.018])
		if i:
			for j in 4:
				_tint(BRASS if j==1 else (SILVER if j==0 else OXIDE))
				_quad(last[j-1],last[j],ring[j],ring[j-1])
		last=ring
		if i%4==0:
			_sphere(middle+arm*.191,Vector3.ONE*.006,SILVER,.9,.09,6)
		else:
			var h:=.012 if i%2==0 else .007
			_wire([middle+arm*.192-up*.016,middle+arm*.192+up*(h-.016)],.0014,OXIDE)
	for i in 2:
		var line:=PackedVector3Array()
		var u:=Vector3(.946,0,.323) if i==0 else Vector3(-.43,0,.903)
		for j in 47:
			var a:=lerpf(-1.27,4.24,j/46.)
			line.append(FOCUS+(u*cos(a)+y*sin(a))*(.16 if i==0 else .141))
		_wire(line,.006 if i==0 else .004,SILVER if i==0 else BRASS)
		_sphere(line[-1],Vector3.ONE*.009,BRASS,.8,.18)
	_wire([FOCUS+y*.18,FOCUS+y*.047],.0027,SILVER)
	for h:float in [.053,.076,.143,.17,.184]:
		_sphere(FOCUS+y*h,Vector3.ONE*(.006 if h<.14 else .012),BRASS,.82,.16)
	_hoop(FOCUS+y*.067,Vector3.RIGHT*.012,y*.012,.0032,SILVER,14)
	_wire([PIVOT,FOCUS-y*.139],.023,BRASS)
	_hoop(PIVOT,x*.041,z*.041,.007,SILVER)
	_hoop(PIVOT-y*.017,x*.045,z*.045,.005,BRASS)

func _teardrop()->void:
	# The native clip already stretches this joint 1.65 times vertically.
	# Its facets are closed at the base and rise to a single silver hook.
	var previous:=PackedVector3Array()
	for i in 19:
		var t:=i/18.
		var h:=lerpf(-.038,.036,t)
		var r:=.044*pow(maxf(0.,sin(PI*t)),.61)*(1.36-1.11*t)
		var line:=PackedVector3Array()
		for j in 24:
			var a:=TAU*j/24.
			line.append(Vector3(r*cos(a),h,-r*sin(a)))
		if i:
			for k in 24:
				_tint(GLASS.lerp(PEARL,.16+.15*cos(k*2.73+i*.86)),.12,1.5)
				_quad(previous[k-1],previous[k],line[k],line[k-1])
		previous=line
