extends Node3D
# Static architecture only. All four reliefs share the same seven finishes.
enum { DEEP, STONE, SILVER, ICE, TEAL, LIGHT, BRONZE }
static var _meshes:Dictionary = {}
static var _finishes:Array[StandardMaterial3D] = []
var _piece:MeshInstance3D
var _batches:Array[SurfaceTool] = []
var _used := PackedInt32Array()

func build(site:int) -> void:
	if site < 14 or site > 17:
		if is_instance_valid(_piece): _piece.hide()
		return
	if not _meshes.has(site):
		if _finishes.is_empty(): _prepare_finishes()
		_used = PackedInt32Array()
		for finish in _finishes:
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(finish)
			_batches.append(surface)
			_used.append(0)
		match site:
			14: _moon14()
			15: _sky15()
			16: _ice16()
			17: _stars17()
		_northern_edge(site)
		var relief := ArrayMesh.new()
		for i in _batches.size():
			if _used[i]: _batches[i].commit(relief)
		_batches.clear()
		_meshes[site] = relief
	if not is_instance_valid(_piece):
		_piece = MeshInstance3D.new()
		_piece.name = "AstralRelief"
		_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_piece)
	_piece.mesh = _meshes[site]
	_piece.show()

static func _prepare_finishes() -> void:
	var erosion := FastNoiseLite.new()
	erosion.seed = 35297
	erosion.frequency = .056
	erosion.fractal_octaves = 5
	var grain := erosion.get_seamless_image(192,192)
	grain.convert(Image.FORMAT_RGB8)
	grain.adjust_bcs(1.,.51,1.)
	grain.adjust_bcs(1.48,1.,1.)
	grain.generate_mipmaps()
	var skin := ImageTexture.create_from_image(grain)
	var tones := ["263e59","57718a","bad3da","99d4ed","397d80","9de5d9","968d76"]
	for i in tones.size():
		var finish := StandardMaterial3D.new()
		finish.albedo_color = Color(tones[i])
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		finish.roughness = [.89,.72,.36,.25,.38,.31,.52][i]
		finish.metallic = [.08,.12,.43,.09,.19,.04,.64][i]
		if i == LIGHT:
			finish.emission_enabled = true
			finish.emission = Color("7edccc")
			finish.emission_energy_multiplier = .52
		else:
			finish.albedo_texture = skin
			finish.uv1_triplanar = true
			finish.uv1_scale = Vector3(.21,.32,.21)
		_finishes.append(finish)

func _facet(a:Vector3,b:Vector3,c:Vector3,mat:int) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < 1.e-14: return
	var out := _batches[mat]
	out.set_normal(n.normalized())
	out.add_vertex(a)
	out.add_vertex(b)
	out.add_vertex(c)
	_used[mat] = 1

func _beam(a:Vector3,b:Vector3,r0:float,r1:float,mat:int,sides:int=7) -> void:
	var d := a.direction_to(b)
	if d.is_zero_approx(): return
	var u := d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	# Shallow ridges leave no coincident end discs where the drums meet.
	var cap_a := a-d*minf(.018,r0*.035)
	var cap_b := b+d*minf(.018,r1*.035)
	var p := u
	for i in sides:
		var theta := TAU*(i+1)/sides
		var q := u if i+1 == sides else u*cos(theta)+v*sin(theta)
		var l := a+p*r0
		var r := a+q*r0
		var s := b+p*r1
		var t := b+q*r1
		_facet(l,s,r,mat)
		_facet(r,s,t,mat)
		_facet(cap_a,l,r,mat)
		_facet(cap_b,t,s,mat)
		p = q

func _panel(p:Vector3,u:Vector3,v:Vector3,mat:int) -> void:
	_facet(p-u-v,p-u+v,p+u-v,mat)
	_facet(p+u-v,p-u+v,p+u+v,mat)

func _block(p:Vector3,size:Vector3,mat:int,yaw:float=0.) -> void:
	var u := Vector3.RIGHT.rotated(Vector3.UP,yaw)*size.x*.5
	var v := Vector3.UP*size.y*.5
	var w := Vector3.BACK.rotated(Vector3.UP,yaw)*size.z*.5
	_panel(p+w,u,v,mat)
	_panel(p-w,v,u,mat)
	_panel(p+u,v,w,mat)
	_panel(p-u,w,v,mat)
	_panel(p+v,w,u,mat)
	_panel(p-v,u,w,mat)

func _arc(center:Vector3,axis_x:Vector3,axis_y:Vector3,start:float,end:float,radius:float,mat:int,steps:int=32) -> void:
	var plane := axis_x.cross(axis_y).normalized()
	var prev := PackedVector3Array()
	var loop := is_equal_approx(absf(end-start),TAU)
	for i in steps+1:
		var a := start if loop and i == steps else lerpf(start,end,float(i)/steps)
		var p := center + axis_x*cos(a)+axis_y*sin(a)
		var tangent := (axis_y*cos(a)-axis_x*sin(a)).normalized()*signf(end-start)
		var radial := plane.cross(tangent)
		var row := PackedVector3Array()
		for j in 6:
			var b := TAU*j/6.
			row.append(p+(radial*cos(b)+plane*sin(b))*radius)
		for j in 6:
			var k := (j+1)%6
			if i:
				_facet(prev[j],row[j],prev[k],mat)
				_facet(prev[k],row[j],row[k],mat)
			if not loop and i == 0: _facet(p,row[j],row[k],mat)
			if not loop and i == steps: _facet(p,row[k],row[j],mat)
		prev = row

func _moon14() -> void:
	# Two nacre shells with empty seats. The smaller faces across the tide.
	_moon14_shell(Vector3(-2.,0.,-20.4),Vector3.RIGHT,Vector3.BACK,1.)
	_moon14_shell(Vector3(26.,0.,-2.8),Vector3.BACK,Vector3.LEFT,.84)
	for i in 19:
		var t := float(i-9)
		var foot := Vector3(2.17*t,-1.,-25.+.027*t*t)
		var h := 2.92+absf(t)*.61+1.6*sin(i*1.72)
		_beam(foot,foot+Vector3.UP*h,1.61,1.18,DEEP,8)
		_beam(foot+Vector3.UP*h,foot+Vector3(.34,h+1.82,-.81),1.22,.08,STONE,8)
		var joint := foot+Vector3.BACK*1.25
		_beam(joint,joint+Vector3.UP*(h-.26),.34,.19,TEAL)
		_beam(joint+Vector3.BACK*.29,joint+Vector3(0.,h-.24,.16),.054,.024,SILVER,5)

func _moon14_shell(o:Vector3,x:Vector3,f:Vector3,s:float) -> void:
	var y := Vector3.UP*s
	x *= s
	f *= s
	var center := o+y*7.84
	for i in 5:
		var h := .53*i
		_beam(o+y*(h-.81),o+y*(h-.33),s*(6.8-.67*i),s*(6.43-.67*i),STONE if i%2 else DEEP,28)
		_beam(o+y*(h-.33),o+y*(h-.28),s*(6.45-.67*i),s*(6.42-.67*i),SILVER,28)
	# Cut the lunar limb to a wedge, leaving a hollow between the two cusps.
	var prev := PackedVector3Array()
	for i in 73:
		var t := i/72.
		var a := PI*(.38+1.56*t)
		var d := x*cos(a)+y*sin(a)
		var w := pow(maxf(0.,sin(PI*t)),.84)
		var rim := center+d*8.46
		var row := PackedVector3Array([rim,rim+(f*1.27-d*.93)*w,rim+(f*1.54-d*2.88)*w,rim-d*4.03*w,rim-(f*1.94+d*2.1)*w])
		if i:
			for j in 5:
				var k := (j+1)%5
				var hue:int = [SILVER,STONE,TEAL,DEEP,STONE][j]
				_facet(prev[j],row[j],prev[k],hue)
				_facet(prev[k],row[j],row[k],hue)
			_beam(prev[2],row[2],.067*s,.067*s,SILVER,5)
			if i%4 == 2:
				_beam(row[1],row[2],.057*s,.044*s,BRONZE,5)
		prev = row
	# Pleats open behind the empty central seat, one from each low step.
	for side:float in [-1.,1.]:
		for i in 8:
			var root := o+x*side*(1.16+i*.61)+f*(3.28-.31*i)+y*.59
			var apex := root+x*side*(1.6+.44*i)+y*(5.2+.67*i+side*.61)-f*3.49
			var keel := root.lerp(apex,.41)+f*1.05-x*side*.68
			var edge := apex.lerp(root,.46)+x*side*.62
			var back := edge-f*1.37
			_facet(root,keel,edge,STONE)
			_facet(keel,apex,edge,SILVER)
			_facet(root,edge,back,DEEP)
			_facet(edge,apex,back,TEAL)
			_facet(root,back,keel,TEAL)
			_facet(keel,back,apex,STONE)
			_beam(root,keel,.11*s,.07*s,SILVER)
			_beam(keel,apex,.074*s,.009*s,ICE)
			if i%3 == 0: _beam(keel,keel.lerp(apex,.43)+f*.064,.051*s,.016*s,LIGHT,5)
	_beam(o+y*1.71,o+y*2.98,s*1.42,s*2.11,TEAL,18)
	_beam(o+y*2.98,o+y*3.13,s*2.11,s*1.95,SILVER,18)
	_arc(o+y*3.14,x*1.86,f*1.86,0.,TAU,.052*s,LIGHT,36)


func _sky15() -> void:
	# The nave has opened along a diagonal fault. The springers still stand,
	# but the detached stone at each crown hangs below its former seat.
	_sky15_pier(Vector3(-13.1,0.,-19.6),Vector3.RIGHT,Vector3.BACK,10.8,15.9,0)
	_sky15_pier(Vector3(12.2,0.,-21.3),Vector3.LEFT,Vector3.BACK,9.1,12.9,1)
	_sky15_pier(Vector3(26.4,0.,-14.4),Vector3.BACK,Vector3.LEFT,9.3,16.3,2)
	_sky15_pier(Vector3(28.1,0.,4.7),Vector3.FORWARD,Vector3.LEFT,6.0,11.1,3)
	_sky15_key(Vector3(-.2,11.3,-20.3),Vector3.RIGHT,Vector3.BACK,1.08)
	_sky15_key(Vector3(27.5,9.6,-3.3),Vector3.BACK,Vector3.LEFT,.84)
	# Receding remnants of the aisle beyond the open vault.
	for i in 9:
		var foot:=Vector3(-19.+4.8*i,0.,-25.3)
		var h:float=[6.7,9.2,7.3,3.8,1.9,2.4,4.2,7.8,10.1][i]
		_beam(foot-Vector3.UP,foot+Vector3.UP*h,1.05,.64,DEEP,6)
		_block(foot+Vector3.UP*(h-.43),Vector3(1.61,.32,1.54),STONE)
		if i in [0,1,6,7]:
			_beam(foot+Vector3.UP*(h*.68),foot+Vector3(4.8,h+.5,0.),.41,.28,DEEP,6)

func _sky15_pier(o:Vector3,d:Vector3,f:Vector3,span:float,h:float,seed:int) -> void:
	var up:=Vector3.UP
	var yaw:=0. if absf(d.x)>.5 else PI*.5
	var spring:=h*.39
	var neck:=o+up*spring
	var crown:=o+up*(h-1.3)-d*.63
	# A stepped plinth, clustered shafts and an outer flying buttress.
	_block(o-up*.36,Vector3(5.,1.28,4.3),DEEP,yaw)
	_block(o+up*.48,Vector3(4.36,.41,3.95),STONE,yaw)
	_beam(o,crown,2.13,1.02,DEEP,8)
	_beam(o-d*3.47-up,crown-d*.35-up*1.85,1.52,.46,STONE,6)
	_beam(o-d*3.47+up*.58,neck-d*.62,1.03,.59,DEEP,6)
	for j in 5:
		var side:=float(j-2)
		var start:=o+f*(1.84-.18*absf(side))+d*side*.73+up*.64
		var cap:=crown+f*.95+d*side*.49-up*(absf(side)*1.12+.31*((j+seed)%3))
		_beam(start,cap,.37,.22,STONE if j%2==0 else TEAL,6)
		_beam(start.lerp(cap,.12),start.lerp(cap,.15),.41,.41,BRONZE,6)
		_beam(cap,cap+up*(.5+.32*((j+seed)%4))-d*.17,.25,.018,STONE,5)
		if j%2:
			_beam(start+f*.34,cap+f*.19,.027,.014,SILVER,4)
	for y:float in [spring-.28,spring+.12,h-3.1]:
		var width:=3.96 if y<spring+1. else 2.64
		_block(o+up*y-d*(y*.04),Vector3(width,.29,width*.94),STONE,yaw)
		_block(o+up*(y+.17)-d*(y*.04),Vector3(width+.1,.065,width*.94+.1),BRONZE,yaw)
	# Each stone narrows to the broken end. The course above it is a
	# second, straighter load path with daylight between the two ribs.
	var lower:=neck+d*.64
	var upper:=lower+up*2.18
	var rail:=crown+d*.38
	for i in 8:
		var t:=float(i+1)/8.
		var x:=lerpf(.64,span,t*t*.69+t*.31)
		var y:=lerpf(spring,h-2.27,1.-pow(1.-t,1.58))
		var end:=o+d*x+up*y
		var top:=end+up*(2.18-t*.82)
		var next:=crown+d*(x+.27)+up*(.27*t)
		var depth:=1.52-.43*t
		var split:=d*.021
		if i==7:
			end-=d*.39
			top+=d*.32
		_sky15_stone(lower+split,end-split,top-split,upper+split,f*depth,STONE if (seed+i)%3 else DEEP)
		for side:float in [-1.,1.]:
			var lip:=f*(depth+.05)*side
			_beam(lower+lip,end+lip,.19,.155,DEEP,6)
			_beam(lower+lip+up*.18,end+lip+up*.18,.055,.05,SILVER,5)
		_beam(upper+f*depth,top+f*depth,.095,.078,BRONZE,5)
		if i<6:
			_beam(rail,next,.42,.35,STONE,6)
			if next.y>top.y+.21:
				_beam(top,next,.24,.14,DEEP,5)
				_beam(top+f*.32,next+f*.32,.055,.04,TEAL,5)
		if i in [2,4,5,7]:
			var tip:=end-up*(.37+.31*((i+seed)%4))-d*.16
			_beam(end,tip,.28,.036,TEAL,5)
			_beam(end+f*.19,tip+f*.04,.024,.009,LIGHT,4)
		lower=end
		upper=top
		rail=next
	# Different fracture planes on the forward and rear skins.
	for k in 5:
		var offset:=f*(float(k-2)*.41)
		var base:=lower.lerp(upper,.43)+offset
		var tip:=base+d*(.42+.26*((k+seed)%4))-up*(.24+.32*((k*2+seed)%3))
		_beam(base,tip,.36,.025,STONE if k%2==0 else TEAL,5)
		if k==2:_beam(base+up*.22,tip+up*.04,.048,.018,LIGHT,4)
	# A torn diagonal brace below the principal span.
	var elbow:=o+d*(span*.34)+up*(spring+.82)
	_beam(o+up*1.23+d*.75,elbow,.81,.44,DEEP,6)
	_beam(elbow,o+d*(span*.47)+up*(spring+1.98),.47,.07,STONE,5)

func _sky15_stone(a:Vector3,b:Vector3,c:Vector3,d:Vector3,half:Vector3,mat:int) -> void:
	var ring:=[a,b,c,d]
	for i in 4:
		var p:Vector3=ring[i]
		var q:Vector3=ring[(i+1)%4]
		var edge:=DEEP if i==0 else mat
		_facet(p-half,q-half,q+half,edge)
		_facet(p-half,q+half,p+half,edge)
	for offset:Vector3 in [half,-half]:
		_facet(a+offset,b+offset,c+offset,mat)
		_facet(a+offset,c+offset,d+offset,mat)

func _sky15_key(o:Vector3,d:Vector3,f:Vector3,s:float) -> void:
	var up:=Vector3.UP*s
	var apex:=o+up*2.38+d*.38*s
	var tip:=o-up*2.61-d*.68*s
	var ridge:=o+up*.68
	_sky15_stone(tip,ridge+d*1.12*s,apex,ridge-d*1.08*s,f*.69*s,DEEP)
	for sign_side:float in [-1.,1.]:
		var face:=f*.705*s*sign_side
		_facet(apex+face,ridge+face+d*.43*s,tip+face,TEAL)
		_facet(apex+face,ridge+face-d*.37*s,tip+face,STONE)
		_beam(apex+face,tip+face,.041*s,.014*s,LIGHT,5)
	for k in 4:
		var at:=tip-up*(.7+.51*k)+d*(.13*((k*5)%3)-.2)
		_beam(at,at-up*.31,.145*s,.026*s,ICE if k==1 else STONE,5)


func _ice16() -> void:
	# The oldest ribs still meet at the vault. Younger breaks expose the
	# coffin through the opened breast, with one entire flank calved away.
	var up := Vector3.UP
	var east := Vector3.RIGHT
	var south := Vector3.BACK
	for i in 6:
		var depth := -25.1 + i * 1.84
		for side:float in [-1., 1.]:
			var height := 14.8 - .65 * i - .19 * i * i + .47 * side
			var loss := .99 - (.18 if i >= 4 and side > 0. else .017 * i)
			var root := Vector3(side * (6.4 + .67 * i), -.53, depth)
			_ice16_rib(root, east * side, south, height, 1. + .046 * i, loss, i)
			_beam(root - up * .45, root + up * 1.34 + east * side * .99, 1.23, .79, DEEP)
		var bone := Vector3(.38 * sin(i), .02, depth)
		_beam(bone - south * .88, bone + south * .88, 1.31, .87, STONE, 9)
		_beam(bone, bone + up * (2.7 + .28 * i) - south * .68, .69, .06, TEAL)

	var tomb := Vector3(-.72, 0., -18.4)
	_block(tomb - up * .42, Vector3(12.1, 1.16, 5.34), DEEP)
	_block(tomb + up * .38, Vector3(10.47, .54, 4.86), STONE)
	_block(tomb + up * .75, Vector3(9.93, .22, 4.34), TEAL)
	_block(tomb + up * .93, Vector3(9.74, .14, 4.22), SILVER)
	# The body is a single ice lens with a recessed foot, high shoulders
	# and a deep sloping crown. Only a narrow cut catches light on the keel.
	_ice16_coffin(tomb + up, 1., ICE)
	for side:float in [-1., 1.]:
		var p := tomb + east * side * 3.48 + up * .94
		_ice16_coffin(p, .49, TEAL)
		for i in 5:
			var foot := tomb + east * side * (4.71 + i * .81) + south * (1.43 * sin(i * 2.4)) - up * .87
			var rise := 2.7 + 1.72 * sin(i * 1.9 + side) + .21 * i
			_beam(foot, foot + up * rise + east * side * .92, .79, .37, STONE, 5)
			_beam(foot + up * rise + east * side * .92, foot + up * (rise + 1.43) + east * side * 1.27, .38, .018, TEAL, 5)

	# A second whale has fallen on its side across the eastern shelf.
	# An exposed spine leads from the deep water to the suspended flukes.
	var last := Vector3(33.8, .43, -18.8)
	for i in 12:
		var t := i / 11.
		var at := Vector3(32.75 + 1.27 * cos(t * 5.4), .39 + 5.52 * t * t, -17.51 + 20.86 * t)
		var radius := 1.19 - .63 * t
		_beam(last, at, radius * .85, radius * .82, STONE, 8)
		_beam(at - south * .22, at + south * .24, radius * 1.32, radius, SILVER, 8)
		_beam(at, at + up * (2.81 - 1.7 * t) + south * .65, .51, .036, TEAL, 5)
		if i < 8:
			_ice16_rib(at - up * .4, -east, south, 6.8 + 4.5 * sin(i * .49), 1.36 - .068 * i, .80 + .11 * sin(i), i)
		last = at
	for side:float in [-1., 1.]:
		var tip := last + east * (4.61 * side - 1.4) + south * 4.27 + up * (4.71 - side)
		var bend := last + east * (3.4 * side - .98) + south * .95 + up * 3.27
		var edge := last + south * 3.98 + up * 1.77
		_beam(last, bend, .68, .34, STONE)
		_beam(bend, tip, .34, .018, SILVER)
		_facet(last, bend, edge, TEAL)
		_facet(edge, bend, tip, ICE)

func _ice16_rib(root:Vector3, out:Vector3, drift:Vector3, height:float, spread:float, loss:float, index:int) -> void:
	var previous := root
	var width := .79
	var seam := root + drift * .74
	for step in range(1, 14):
		var t := loss * step / 13.
		var bow := spread * (5.62 * sin(PI * t) - 5.49 * t * t)
		var point := root + out * bow + Vector3.UP * (height * sin(1.54 * t))
		point += drift * (1.14 * t + .33 * sin(4.3 * t + index))
		var size := .79 - .41 * t - .27 * t * t
		_beam(previous, point, width, size, STONE if step < 4 else SILVER, 8)
		var line := point + drift * size * .96
		if step > 3 and index % 2 == 0:
			_beam(seam, line, .067, .043, ICE, 4)
		seam = line
		previous = point
		width = size
	_beam(previous, previous - out * .31 + drift * .09, width * 1.02, .014, ICE, 5)

func _ice16_coffin(foot:Vector3, scale_:float, material:int) -> void:
	var previous := PackedVector3Array()
	for cut:Vector3 in [Vector3(1.02, 0., .73), Vector3(1.57, 4.74, 1.14),
			Vector3(2.06, 6.42, 1.23), Vector3(1.36, 7.63, .88), Vector3(.04, 8.67, .04)]:
		var row := PackedVector3Array()
		for j in 8:
			var q := TAU * j / 8.
			row.append(foot + Vector3(cos(q) * cut.x, cut.y, sin(q) * cut.z) * scale_)
		if not previous.is_empty():
			for j in 8:
				var k := (j + 1) % 8
				var hue := material if j == 1 or j == 2 or cut.y > 7. else TEAL
				_facet(previous[j], previous[k], row[k], hue)
				_facet(previous[j], row[k], row[j], hue if j != 2 else TEAL)
				if j < 5 and cut.y < 8.:
					_beam(previous[j], row[j], .074 * scale_, .065 * scale_, LIGHT if j == 2 else SILVER, 5)
				if j < 4 and cut.y > 5. and cut.y < 8.:
					_beam(row[j], row[k], .062 * scale_, .062 * scale_, SILVER, 5)
		previous = row


func _stars17() -> void:
	# The meridian is split open above the pivot. Its last reading hangs
	# beyond the lip of the stone, between the dial and the eastern sight.
	var center := Vector3(-4.8, 7.65, -20.6)
	var u := Vector3(1., 0., .16).normalized()
	var v := Vector3.UP * .956 + u.cross(Vector3.UP) * -.293
	var face := u.cross(v).normalized()
	var foot := Vector3(-5.65, 0., -20.6)
	_beam(foot - Vector3.UP, foot + Vector3.UP * .34, 6.1, 5.65, DEEP, 16)
	_beam(foot + Vector3.UP * .34, foot + Vector3.UP * .55, 5.68, 5.53, SILVER, 16)
	_beam(foot + Vector3.UP * .55, foot + Vector3.UP * 1.15, 5.52, 4.86, STONE, 16)
	_beam(foot + Vector3.UP * 1.15, foot + Vector3.UP * 1.28, 4.86, 4.84, BRONZE, 16)
	# Two bevels and recessed joints cut into the graduated stone limb.
	var x := u * 10.85
	var y := v * 8.53
	var begin := deg_to_rad(104.)
	var finish := deg_to_rad(342.)
	for i in 42:
		var a := lerpf(begin, finish, i / 42.)
		var b := lerpf(begin, finish, (i + 1.) / 42.)
		var s := .0027 if i % 3 == 0 else .0004
		var l := _stars17_cut(center, x * cos(a + s) + y * sin(a + s), face, a + s)
		var r := _stars17_cut(center, x * cos(b) + y * sin(b), face, b)
		for k in 6:
			var j := (k + 1) % 6
			var mat := STONE
			if k == 0: mat = SILVER
			if k in [2, 4, 5]: mat = DEEP
			if k == 1 and i % 3 == 1: mat = TEAL
			_facet(l[k], l[j], r[j], mat)
			_facet(l[k], r[j], r[k], mat)
		if i % 3 == 0 or i == 41:
			for j in range(1, 5):
				_facet(l[0], l[j], l[j+1], DEEP)
				_facet(r[0], r[j], r[j+1], DEEP)
		var d := x * cos(a) + y * sin(a)
		var major := i % 3 == 0
		var tick := center + face * .53 + d * .976
		_beam(tick, tick - d.normalized() * (.67 if major else .28), .052 if major else .025, .019, SILVER if major else BRONZE, 5)
	_arc(center + face * .58, x * .985, y * .985, begin, finish, .066, BRONZE, 48)
	_arc(center + face * .71, x * .748, y * .748, begin + .16, finish + .32, .105, BRONZE, 44)
	_arc(center + face * .72, x * .722, y * .722, begin + .16, finish + .32, .031, SILVER, 44)
	for angle in [121., 159., 197., 235., 273., 311., 338.]:
		var a := deg_to_rad(angle)
		var d := x * cos(a) + y * sin(a)
		var p := center + face * .7 + d * .746
		_beam(center + d * .935, p, .26, .12, BRONZE)
		_beam(p - face * .14, p + face * .16, .235, .198, SILVER, 8)
		_beam(p + face * .16, p + face * .21, .134, .12, DEEP)
	# Counterweighted pivot, its two flanks carved to a knife edge.
	var pivot := center + face * 1.16 - u * 1.4 - v * .72
	for sign_x in [-1., 1.]:
		var base := foot + u * (float(sign_x) * 2.92) + Vector3.UP * 1.08
		_beam(base - face * .93, pivot - face * 1.7, .96, .41, DEEP, 6)
		_beam(base + face * 1.27, pivot - face * .46, .74, .31, STONE, 6)
		_beam(base + face * 1.96, pivot + face * .04, .125, .06, SILVER)
	var needle := (u * .805 + v * .593).normalized()
	var edge := face.cross(needle)
	var tip := pivot + needle * 11.8
	var tail := pivot - needle * 5.85
	for k in [-1., 1.]:
		var cheek := pivot + edge * float(k) * .78
		_facet(cheek, tip, pivot + face * .52, SILVER if k == 1. else TEAL)
		_facet(cheek, tail, pivot + face * .52, STONE)
		_facet(cheek, tip, pivot - face * .48, DEEP)
		_facet(cheek, tail, pivot - face * .48, DEEP)
		_beam(cheek, tip, .088, .015, BRONZE)
	_beam(tail, tail + needle * 1.48, .54, .82, TEAL, 8)
	_beam(tail + needle * 1.34, tail + needle * 1.53, .86, .86, BRONZE, 8)
	_beam(pivot - face * 2., pivot + face * .65, 1.36, 1.19, DEEP, 18)
	_beam(pivot + face * .65, pivot + face * .82, 1.2, 1.06, BRONZE, 18)
	_beam(pivot + face * .82, pivot + face * .91, .94, .87, TEAL, 18)
	_arc(pivot + face * .93, u * .69, v * .69, 0., TAU, .039, SILVER, 24)
	_stars17_crystal(pivot + face * 1.04, .32)
	# A single broken-backed constellation. The gnomon points at its elbow.
	var points := [
		Vector3(-10.2, 12.35, -20.8), Vector3(-6.9, 14.15, -21.4),
		Vector3(-2.2, 12.58, -22.1), Vector3(.65, 15.93, -23.),
		pivot + needle * 13.42, Vector3(8.7, 9.46, -21.5),
		Vector3(13.45, 10.82, -19.8), Vector3(16.8, 7.06, -19.65)]
	var sizes := [.22, .39, .29, .45, .71, .31, .46, .24]
	for i in points.size():
		_stars17_crystal(points[i], sizes[i])
		if i > 0:
			_beam(points[i-1], points[i], .028, .028, LIGHT, 5)
	# Low azimuth table on the east ledge, facing back toward the dial.
	var bank := Vector3(27.5, 0., -3.4)
	var axis := Vector3(-.925, 0., -.38).normalized()
	var across := axis.cross(Vector3.UP)
	_beam(bank - Vector3.UP, bank + Vector3.UP * .8, 5.6, 5.12, DEEP, 14)
	_beam(bank + Vector3.UP * .8, bank + Vector3.UP, 5.14, 4.94, SILVER, 14)
	_beam(bank + Vector3.UP, bank + Vector3.UP * 1.85, 4.94, 4.6, STONE, 14)
	var table := bank + Vector3.UP * 1.87
	_arc(table, axis * 4.3, across * 4.3, 0., TAU, .089, BRONZE, 40)
	_arc(table, axis * 3.55, across * 3.55, 0., TAU, .04, SILVER, 36)
	for i in 36:
		var a := TAU * i / 36.
		var radial := axis * cos(a) + across * sin(a)
		_beam(table + radial * 4.27, table + radial * (3.57 if i % 3 == 0 else 3.94), .044, .022, BRONZE, 5)
	var spindle := table + Vector3.UP * 3.63
	var line := (axis + Vector3.UP * .31).normalized()
	for k in [-1., 1.]:
		var p := table + across * (float(k) * 2.25)
		var bearing := spindle + across * (float(k) * 1.19)
		_beam(p, bearing, 1.12, .57, DEEP, 6)
		_beam(p + axis * .95, bearing + axis * .5, .28, .079, SILVER, 6)
		_beam(bearing, bearing + Vector3.UP * (4.4 if k < 0. else 2.2) - axis * .84, .58, .048, STONE, 6)
	_beam(spindle - across * 1.85, spindle + across * 1.85, .32, .32, BRONZE, 10)
	_beam(spindle - line * 3.3, spindle + line * 4.16, .43, .95, TEAL, 12)
	for i: int in [0, 1, 4, 5, 8, 9]:
		var p := spindle + line * (-3.3 + i * .83)
		var radius := .52 + i * .058
		_beam(p - line * .1, p + line * .11, radius, radius, BRONZE if i % 2 == 0 else SILVER, 12)
	_beam(spindle + line * 4.25, spindle + line * 4.32, .81, .8, DEEP, 12)
	_beam(spindle + line * 4.32, spindle + line * 4.46, .48, .31, ICE, 12)

func _stars17_cut(c: Vector3, d: Vector3, n: Vector3, a: float) -> Array[Vector3]:
	var width := .106 + .125 * pow(sin((a - deg_to_rad(104.)) * PI / deg_to_rad(238.)), 2.)
	var p := c + d
	var q := p - d * width
	return [p + n * .28, p - d * .021 + n * .51, q + d * .022 + n * .51, q + n * .23, q - n * 1.12, p - n * 1.12]

func _stars17_crystal(p: Vector3, radius: float) -> void:
	var top := p + Vector3.UP * radius * 1.74
	var bottom := p - Vector3.UP * radius * 2.06
	for i in 6:
		var a := TAU * i / 6. + .24
		var l := p + Vector3(cos(a), 0., sin(a)) * radius
		var r := p + Vector3(cos(a + PI / 3.), 0., sin(a + PI / 3.)) * radius
		_facet(l, r, top, LIGHT if i % 3 == 0 else ICE)
		_facet(r, l, bottom, TEAL if i % 2 == 0 else SILVER)
		_beam(l, r, radius * .061, radius * .061, BRONZE, 5)

# A near section of the northern relief sits below the high silhouette.
# The opening camera sees the cuts on its front and upper edges.
func _northern_edge(site:int) -> void:
	var u := Vector3.RIGHT
	var v := Vector3.UP
	var f := Vector3.BACK
	var base := Vector3(2.56,-.39,-13.24)
	match site:
		14:
			# The nacre has grown in overlapping leaves along one lip.
			for i in 12:
				var t := float(i)/11.
				var a := base+u*(4.83*t-1.42)-f*.76
				var crown := base+u*(6.61*t-2.37)+v*(1.12+1.77*sin(t*PI*.93))-.22*f
				var edge := crown+u*.44-v*(.17+.085*sin(i))
				var cheek := a.lerp(crown,.56)+f*.46-u*.26
				var furrow := edge.lerp(a,.53)+u*.33
				var root := a+u*.56
				_facet(a,cheek,furrow,DEEP)
				_facet(root,a,furrow,TEAL)
				_facet(cheek,crown,edge,SILVER)
				_facet(cheek,edge,furrow,STONE)
				_facet(crown,edge,edge-.7*f,TEAL)
				_facet(crown,edge-.7*f,a-.48*f,DEEP)
				_facet(crown,cheek,a-.48*f,STONE)
				_facet(cheek,a,a-.48*f,DEEP)
				_beam(a,cheek,.109,.131,TEAL,6)
				_beam(cheek,crown,.132,.034,SILVER,6)
				_beam(crown,edge,.077,.022,ICE,5)
				_beam(root-f*.48,crown-f*.28,.51,.21,DEEP,6)
		15:
			# Fallen spring stones split over a slender fault. Opposing
			# inclinations carry the eye to the suspended keystone above.
			for i in 8:
				var right := i>=4
				var loss := absf(float(i)-3.5)
				var a := base+u*(.81*i-3.19)-f*(.041*(i%3))
				if right:a+=u*.28
				var b := a+u*.774
				var drift := u*(.24 if right else -.24)
				var c := b+drift+v*(3.28-loss*.41-.22*cos(i))
				var d := a+drift+v*(3.24-loss*.37+.19*sin(i))
				_sky15_stone(a-f*.8,b-f*.8,c-f*.8,d-f*.8,f*.79,STONE if i%2 else DEEP)
				_beam(c,d,.076,.089,SILVER,5)
				_beam(a.lerp(d,.22)+u*.16,d+u*.16,.053,.036,TEAL,5)
				_beam(b.lerp(c,.31)-u*.14,c-u*.14,.028,.018,BRONZE,4)
				if i==3 or i==4:
					var crack := b if i==3 else a
					var end := c if i==3 else d
					_beam(crack,end,.052,.021,ICE,5)
					_beam(end,end+v*.54-drift*.71-f*.17,.104,.019,TEAL,6)
			_sky15_key(base+v*1.77-f*.23,u,f,.29)
		16:
			# A lower jaw, with the old ice still wedged into the sockets.
			var last := base-u*2.83-f*.81
			for i in 11:
				var t := float(i)/10.
				var socket := base+u*(t*6.37-2.16)+v*(.83+.41*sin(PI*t))-f*.58
				var elbow := socket+v*(.41+.36*sin(i*1.27))+u*.32+f*.23
				var tip := elbow+v*(.52+.81*sin(PI*t))+u*(.19-.53*t)+f*.26
				_beam(last,socket,.53,.49,STONE,8)
				_beam(socket-v*.86,socket,.51,.42,DEEP,7)
				_beam(socket,elbow,.37,.31,TEAL,6)
				_beam(elbow,tip,.31,.018,ICE if i%3 else SILVER,6)
				_beam(elbow+f*.287,tip+f*.022,.039,.013,SILVER,4)
				if i%2==0:
					_beam(socket+u*.17-f*.49,tip-u*.54-f*.69,.51,.045,TEAL,5)
				last=socket
		17:
			# The foot of a second meridian lies sheared across the ledge.
			# A sloping brass sight line grazes the last inlaid star.
			var a := base-u*3.06-v*.27
			var b := a
			for i in 19:
				var angle := PI*(1.-i/18.)
				var foot := base+u*(3.06*cos(angle))-v*.31
				var top := foot+v*(.74+2.42*sin(angle))
				if i:
					var cut := u*.014
					var offset := f*(.55+.021*(i%3))
					_sky15_stone(a+cut-offset,foot-cut-offset,top-cut-offset,b+cut-offset,f*.54,STONE if i%3 else DEEP)
					_beam(b,top,.078,.073,BRONZE,6)
					var mark := top.lerp(b,.5)
					_beam(mark,mark-v*(.24 if i%3 else .57),.048,.027,SILVER,5)
				a=foot
				b=top
			_arc(base+v*.43+f*.06,u*2.73,v*2.06,.08,PI-.08,.043,SILVER,24)
			var l := base-u*2.07+v*.61+f*.073
			var r := base+u*1.04+v*2.12+f*.073
			_beam(l,r,.068,.029,BRONZE,6)
			for i in 4:
				var stud := l.lerp(r,i/3.)
				_beam(stud-f*.31,stud+f*.044,.18,.128,TEAL,8)
				_beam(stud+f*.044,stud+f*.07,.094,.035,LIGHT if i==3 else SILVER,7)
