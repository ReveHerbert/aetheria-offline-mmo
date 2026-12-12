extends RefCounted

# Head and mantle sockets use the bind coordinates of wizardheads3d.js and
# figures3d.js. Keep the two joints separate so the collar stays on the body.
const Tailor := preload("res://code/astral_regalia.gd")
const SILVER := Color("#c3c6c1")
const BRASS := Color("#b09a71")
const PEARL := Color("#e0d9c7")
static var cache := {}

var craft := Tailor.new()

static func fit(figure: Node3D, look: int) -> void:
	var body := figure.get_node_or_null(Tailor.BODY) as Node3D
	if not body or body.has_node("PortraitCollar") or look < 0 or look > 5:
		return
	var piece := body.get_node_or_null("Joint10/Headpiece") as MeshInstance3D
	if not piece or not piece.mesh or not piece.mesh.get_surface_count():
		return
	if look==0:
		preload("res://code/wanderer.gd").dress(body,cache,new())
	elif not cache.has(look):
		var maker := new()
		cache[look] = maker._make(look, piece.mesh.surface_get_material(0))
	var pair: Array = cache[look]
	# Swap only this instance's accessory. Never mutate the shared head mesh.
	piece.mesh = pair[0]
	if look in [0,1,4]:
		# The bake groups wool and metal by material. Replace only the high,
		# isolated hat and circlet groups, never skin, hair or a shared mesh.
		for child in piece.get_parent().get_children():
			var layer := child as MeshInstance3D
			if not layer or not layer.name.begins_with("Joint") or not layer.mesh:
				continue
			if layer.mesh.get_surface_count() != 1 or layer.mesh.get_aabb().position.y < .18:
				continue
			var base := layer.mesh.surface_get_material(0)
			if base is StandardMaterial3D and is_equal_approx(base.metallic,.61):
				layer.hide()
			elif base is ShaderMaterial and base.shader == preload("res://code/wizard_headwork.gdshader") and int(base.get_shader_parameter("kind")) != 0:
				layer.hide()
	Tailor._attach(body, "PortraitCollar", pair[1])

func _make(id: int, finish: Material) -> Array:
	craft.look = id
	var pair := []
	for construct in [_head, _shoulders]:
		craft.surface = SurfaceTool.new()
		craft.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		construct.call()
		craft.surface.index()
		craft.surface.generate_normals()
		var arrays := craft.surface.commit_to_arrays()
		if pair.is_empty():
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var flutter := PackedVector2Array()
			flutter.resize(verts.size())
			for i in verts.size():
				flutter[i] = Vector2(_wind(verts[i]),0.)
			arrays[Mesh.ARRAY_TEX_UV2] = flutter
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,finish)
		pair.append(mesh)
	return pair

# A continuous field keeps the two edges of every split seam together. The
# shader samples this once per vertex. Zero influence around eyes and roots.
func _wind(p: Vector3) -> float:
	var r := Vector2(p.x,p.z).length()
	var loose := smoothstep(.1,.31,r)
	var fall := 1.-smoothstep(-.18,.13,p.y)
	match craft.look:
		0,4:
			var brim := smoothstep(.163,.40,r)*smoothstep(.10,.23,p.y)
			var hook := smoothstep(.15,.36,absf(p.x))*smoothstep(.31,.45,p.y)
			return maxf(maxf(fall*.77,loose*.51),maxf(brim*.61,hook*.89))
		1:
			return loose*(1.-smoothstep(.16,.238,p.y))
		3,5:
			return loose*.42*fall
	return 0.

func _head() -> void:
	match craft.look:
		0, 4:
			_felt(craft.look == 4)
			_tresses()
			if craft.look == 0:
				_whiskers(true)
		1:
			_tresses()
			_frost()
		2:
			_whiskers(false)
			_curls()
		3:
			_wrap()
			_veil(false)
		5:
			_veil(true)
			_thorns()

# A swept lock, root or twig. Carry the flattened section around each turn.
func _lock(path: PackedVector3Array, width: float, tint: Color, metal := 0., depth := .64, taper := .06) -> void:
	craft._tint(tint, metal)
	var across := Vector3.RIGHT
	var last := PackedVector3Array()
	for i in path.size():
		var axis := path[maxi(0, i-1)].direction_to(path[mini(path.size()-1, i+1)])
		if absf(across.dot(axis)) > .96:
			across = Vector3.UP if absf(axis.y) < .8 else Vector3.BACK
		across = across.slide(axis).normalized()
		var t := float(i)/(path.size()-1)
		var u := across * width * lerpf(1., taper, t*t)
		var v := axis.cross(u)*depth
		var p := path[i]
		var row := PackedVector3Array([p+u,p+v,p-u,p-v])
		if i:
			for j in 4:
				craft._quad(last[j],row[j],row[(j+1)%4],last[(j+1)%4])
		last = row

func _bead(p: Vector3, r: float, tint: Color, gleam := .32, stretch := 1.15) -> void:
	craft._tint(tint, .26, gleam)
	var pole := Vector3.UP*r*stretch
	var step := pole*.39
	for j in 6:
		var a := TAU*j/6.
		var b := TAU*(j+1)/6.
		var u := p + Vector3(sin(a),0,cos(a))*r
		var v := p + Vector3(sin(b),0,cos(b))*r
		craft._quad(u-step,u+step,v+step,v-step)
		for point: Vector3 in [u+step,p+pole,v+step,v-step,p-pole,u-step]:
			craft.surface.add_vertex(point)

# Rolled, weather-torn felt. The lift and droop are asymmetric and strongest
# on the outer third, so the crown can sit firmly on the head.
func _brim(a: float, t: float, fen: bool) -> Vector3:
	var d := .056*sin(a*3.+craft.look)+.022*sin(a*7.-1.)
	var wear := .007*sin(19.*a)+.004*cos(47.*a)-.027*pow(maxf(0.,cos(13.*a)),19.)
	var edge := t+t*d+pow(t,6.)*wear*3.
	var x := lerpf(.107,.388 if fen else .363,edge)*sin(a)-.036*t
	var z := lerpf(.110,.302 if fen else .285,edge)*cos(a)-.015
	var lift := .048*sin(a)+.045*sin(a*2.-.79)+.047*cos(a)
	var y := .247+t*.009*sin(3.*a-.26)+pow(t,1.53)*lift
	y += pow(t,5.)*(wear+.014*sin(5.*a))
	return Vector3(x,y,z)

func _felt(fen: bool) -> void:
	var felt := Color("#343d3a") if fen else Color("#4b5057")
	var thread := Color("#74754d") if fen else Color("#968c79")
	var flip := -1. if fen else 1.
	var previous := PackedVector3Array()
	var courses := [0.,.26,.51,.73,.92,.986,1.]
	for row in courses.size():
		var ring := PackedVector3Array()
		for j in 113:
			ring.append(_brim(TAU*j/112.,courses[row],fen))
			if row and j:
				var lint := .019*cos(1.47*j)+.033*sin(.22*j)
				var tint := felt.lightened(lint+.008*row) if row < 6 else thread.darkened(.24)
				craft._tint(tint,0.)
				craft._quad(previous[j-1],previous[j],ring[j],ring[j-1])
		previous = ring
	for j in 62:
		var a := TAU*j/62.
		var p := _brim(a,1.,fen)
		var length := .007+.019*pow(.5+.5*cos(j*5.2),2.)
		if fen and absf(sin(a)) > .54 and j%4 != 1:
			length += .079+.067*sin(4.5*j)
		var bend := Vector3(-.007+.012*sin(j*2.7),-length,.011*cos(a))
		var mid := p+bend*.55+Vector3.RIGHT*.006
		_lock(PackedVector3Array([p,mid,p+bend]),.0017+.001*cos(5.1*j),thread)
		if length > .046:
			_lock(PackedVector3Array([mid,mid+Vector3(-.011,-.014,.003),mid+bend*.44]),.003,Color("#526141"))
			_lock(PackedVector3Array([p,p+bend*.17,p+bend*.57]),.010,Color("#505b3c"))
	# Fullness gathers into diagonal folds. The center line bends back on
	# itself near the end and the last remnant of cloth trails off sideways.
	var sections := [
		Vector4(0,.239,-.013,.138), Vector4(0,.274,-.016,.134),
		Vector4(-.004,.296,-.020,.142), Vector4(-.011,.303,-.022,.123),
		Vector4(-.013,.343,-.025,.125), Vector4(-.022,.354,-.032,.107),
		Vector4(-.038,.389,-.045,.116), Vector4(-.048,.400,-.054,.100),
		Vector4(-.081,.433,-.079,.102), Vector4(-.111,.453,-.097,.085),
		Vector4(-.159,.466,-.110,.079), Vector4(-.191,.456,-.118,.064),
		Vector4(-.226,.438,-.119,.062), Vector4(-.239,.404,-.116,.046),
		Vector4(-.247,.367,-.112,.043), Vector4(-.268,.344,-.104,.026),
		Vector4(-.307,.340,-.097,.016), Vector4(-.338,.351,-.089,.001)]
	var angles := [0.,.01,.04,.05,.10,.13,.19,.26,.49,.79,1.29,1.78,2.38,2.78,2.65,2.27,1.69,1.47]
	for i in sections.size():
		var s: Vector4 = sections[i]
		var turn: float = angles[i]
		var cross_axis := Vector3(flip*cos(turn),sin(turn),0.)
		var ring := PackedVector3Array()
		for j in 37:
			var a := TAU*j/36.
			var bulge := s.w*(1.+.045*sin(5.*a+.9*i)+.029*cos(9.*a-1.6*i))
			var p := Vector3(s.x*flip,s.y,s.z)+bulge*(cross_axis*sin(a)+Vector3.BACK*cos(a)*1.06)
			p.y += bulge*(.071*sin(a*2.+i*.65)+.137*sin(a+i*.27))*smoothstep(0.,3.,i)
			if fen:
				p.y += .079*smoothstep(4.,14.,i)
			ring.append(p)
			if i and j:
				var fold := .31 if i in [3,5,7,11,13,15] else .03*cos(a*5.+i)
				craft._tint(felt.darkened(fold),0.)
				craft._quad(previous[j-1],previous[j],p,ring[j-1])
		previous = ring
	# A doubled, spliced cord. A few dark strands fall from the torn hook.
	for k in 2:
		var line := PackedVector3Array()
		for i in 48:
			var a := TAU*i/48.
			line.append(Vector3(.143*sin(a),.265+.007*k+.004*cos(7.*a+k*PI)+.008*sin(a),.148*cos(a)-.015))
		craft._wire(line,.004 if fen else .0028,thread.darkened(.24*k),true)
	for i in 6:
		var p := Vector3(-flip*(.259+.009*i),.345+.079*int(fen),-.112+.005*i)
		_lock(PackedVector3Array([p,p+Vector3(-.024*flip,-.015,.009),p+Vector3(-.045*flip,-.02-.026*cos(i*1.72),.007)]),.0028,felt.lightened(.16))

# Broad ridged locks, shaped in cross section like a brush stroke. Keep the
# shadow side cool, a narrow ribbon of reflected light on one changing edge.
func _lock_of_hair(path: PackedVector3Array, width: float, tint: Color, phase: float) -> void:
	var last := PackedVector3Array()
	var across := Vector3.RIGHT
	# Soften sharp reversals at the tips without disturbing a lock's root.
	var smooth := path.duplicate()
	for i in range(1,path.size()-1):
		var bend := (path[i-1]+path[i+1])*.5
		smooth[i] = path[i].lerp(bend,.63)
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var axis := smooth[maxi(0,i-1)].direction_to(smooth[mini(path.size()-1,i+1)])
		if absf(across.dot(axis)) > .96:
			across = Vector3.UP if absf(axis.y) < .8 else Vector3.BACK
		across = across.slide(axis).normalized()
		var angle := phase+.49*sin(phase+t*6.)+1.25*t
		var r := width*(.79+.27*sin(PI*t))*(1.-.978*pow(t,2.38))
		var u := across.rotated(axis,angle)*r
		var v := axis.cross(u)*.72
		var p := smooth[i]
		var row := PackedVector3Array([p+u,p+u*.36+v,p-u*.21+v*1.07,p-u,p-v])
		if i:
			for j in 5:
				var pigment := tint.darkened(.21 if j >= 3 else .07)
				if j == 1:
					pigment = tint.lightened(.11+.051*cos(phase+t*8.))
				craft._tint(pigment,0.)
				craft._quad(last[j],row[j],row[(j+1)%5],last[(j+1)%5])
		last = row

func _tresses() -> void:
	var queen := craft.look == 1
	var fen := craft.look == 4
	var color := Color("#a5adba") if queen else Color("#413a36") if fen else Color("#94918e")
	for side: float in [-1.,1.]:
		for i in (15 if queen else 10):
			var line := PackedVector3Array()
			var phase := i*2.39+side*.6
			var a := .86+.137*i
			var length := (.387 if queen else .315)+.061*sin(phase)
			var wind := (.215 if queen else .112) if side < 0. else .027
			for k in 19:
				var t := k/18.
				var wave := t*(13. if queen else 10.)+phase
				var radius := .098+t*.084+(.009+.015*t)*sin(wave)
				var x := sin(a)*radius+wind*pow(t,1.77)
				var y := (.265 if queen else .226)-length*t
				var z := cos(a)*(.109+.11*t)-.008+.015*cos(wave)
				var lift := smoothstep(.49,1.,t)
				if i < 3:
					z += .185*smoothstep(.15,.83,t)
					x -= wind*.57*lift
				else:
					y += lift*(wind*.48+.023*cos(phase+2.*t))
					z -= .071*lift
				var seat := .85+.15*smoothstep(0.,.16,t)
				line.append(Vector3(side*x*seat,y,z*seat))
			var width := (.028 if queen else .020) if i%3 else .009
			_lock_of_hair(line,width,color.darkened(.10+.18*cos(phase)),phase)
		if queen:
			# Shorter, swept-back waves starting at the parting break up the
			# smooth hemisphere of the scalp above the diadem.
			for i in 7:
				var line := PackedVector3Array()
				var start := -.09-.29*i
				for k in 13:
					var t := k/12.
					var a := start+t*1.27
					var r := .105+.004*sin(8.*t+i)
					line.append(Vector3(side*r*sin(t*1.78),.230+.109*cos(t*1.69)+.005*sin(t*8.+i)-.035*cos(start),.103*cos(a)-.022-.095*t))
				_lock_of_hair(line,.023,color.darkened(.07+.12*sin(2.4*i)),i)
			for j in 4:
				var wisp := PackedVector3Array()
				for k in 16:
					var t := k/15.
					var u := t*1.83
					wisp.append(Vector3(side*(.106*sin(u)+.034*t*t),.263+.016*j+.036*sin(PI*t)-.116*t*t,.086*cos(u)-.01+.005*j))
				_lock_of_hair(wisp,.012,color.darkened(.045*j),.61*j)

func _whiskers(long_beard: bool) -> void:
	if not long_beard:
		for i in 26:
			var a := (i/25.-.5)*2.59
			var s := sin(a)
			var cheek := pow(absf(s),2.3)
			var top := .059+.071*cheek
			var root := Vector3(s*(.076+.014*cheek),top,.088-.055*cheek)
			var chin := Vector3(s*(.055+.023*cheek),-.016+.10*cheek+.005*sin(11.*a),.074-.049*cheek)
			var line := PackedVector3Array()
			for j in 7:
				var t := j/6.
				var curl := Vector3(.003*sin(t*10.+i),0.,.016*sin(PI*t))
				line.append(root.lerp(chin,t)+curl)
			_lock(line,.007,Color("#736e68") if i%5 == 0 else Color("#2e2a2a"),0.,.91)
		return
	# A shadow mass, broken middle lengths, then individual silver flyaways.
	# Two off-center eddies turn the locks back over the sides of the jaw.
	for i in 34:
		var s := ((i*13)%34)/33.*2.-1.
		var a := s*1.39
		var cheek := pow(absf(sin(a)),2.)
		var phase := i*2.32
		var top := .057+.083*cheek
		var tip := -.264+.123*cheek+.039*sin(phase)
		if i >= 14 and i < 25:
			tip += .106
		var path := PackedVector3Array()
		for j in 20:
			var t := j/19.
			var wave := phase+13.5*t
			var y := lerpf(top,tip,t)
			var x := sin(a)*(.082+.035*sin(PI*t)-.017*t*t)
			x += .008*sin(wave)+t*.020*sin(wave*.81)+.024*sin(t*4.3)*t
			y += .012*t*sin(wave*1.1)
			var z := .089-.047*cheek+.091*smoothstep(0.,.29,t)
			z += .51*maxf(0.,.026-y)+.023*sin(PI*t)+.014*t*cos(wave)
			if i in [3,5,11,15,20,24,28,30]:
				x += signf(s)*.041*t
			path.append(Vector3(x,y,z))
		var width := .031 if i < 14 else .022 if i < 25 else .005
		var tint := Color("#9b9891") if i < 14 else Color("#c7bdad")
		_lock_of_hair(path,width,tint.darkened(.08+.14*cos(phase)),phase)
	for side: float in [-1.,1.]:
		for i in 6:
			var cheek := PackedVector3Array()
			for j in 13:
				var t := j/12.
				var x := .064+i*.004+.017*sin(6.*t+.55*i)
				var y := .109+.005*i-.202*t
				var z := .062-.004*i+.159*t+.019*sin(PI*t)
				cheek.append(Vector3(side*x,y,z))
			_lock_of_hair(cheek,.014,Color("#afa492").darkened(.035*i),.71*i)
		var mustache := PackedVector3Array([Vector3(side*.004,.114,.104),Vector3(side*.025,.106,.112),
			Vector3(side*.049,.101,.109),Vector3(side*.061,.081,.122),Vector3(side*.064,.051,.137),
			Vector3(side*.073,.032,.144),Vector3(side*.088,.037,.139)])
		_lock_of_hair(mustache,.016,Color("#b7ad9e"),side*.58)

func _curls() -> void:
	# Gradually contract the courses of tight curls toward an asymmetric
	# high crown, with a much shorter taper at the temples.
	for row in 5:
		var count := 34-row*6
		for i in count:
			var a := TAU*(i+.37*row)/count
			var phase := i*3.48+row*2.39
			var lat := .22+row*.296+.083*cos(phase)
			var r := (.112+.006*cos(i*4.3))*cos(lat)*(.99+.12*sin(lat))
			var y := .238+.114*sin(lat)+.014*cos(a)+.006*sin(phase)
			var p := Vector3(r*sin(a)-.009*row*.25,y,(r+.009)*cos(a)-.008)
			var tangent := Vector3(cos(a),0.,-sin(a))
			var normal := Vector3(sin(a)*cos(lat),sin(lat),cos(a)*cos(lat))
			var spiral := PackedVector3Array()
			for j in 8:
				var b := 1.68*PI*j/7.+phase
				var lift := -.032+.037*sin(PI*j/7.)
				spiral.append(p+normal*lift+(tangent*sin(b)+normal.cross(tangent)*cos(b))*(.017-.00093*j))
			_lock(spiral,.011,Color("#292626").lightened(.025*cos(phase)),0.,.92,.66)

func _frost() -> void:
	for side: float in [-1.,1.]:
		for j in 2:
			var line := PackedVector3Array()
			for i in 23:
				var a := 2.67*i/22.
				line.append(Vector3(side*.121*sin(a),.224+.032*sin(a*1.7)+.018*j+.005*sin(9.*a),.124*cos(a)-.006))
			craft._wire(line,.0029,SILVER)
		# Each stem turns as it forks, like creeping frost on a window.
		for j in 6:
			var a := .37+j*.411
			var axis := Vector3(side*sin(a),0.,cos(a))
			var lateral := Vector3(side*cos(a),0.,-sin(a))
			var p := Vector3(0.,.236+.032*sin(a*1.7),-.006)+axis*.12
			var phase := side*.48+j*4.13
			var h := .151-.079*sin(a)+.045*sin(phase)
			var line := PackedVector3Array()
			for i in 9:
				var t := i/8.
				var q := p+axis*(.048+.117*sin(a))*t+Vector3.UP*(h*t+.015*sin(5.*t+phase)*t)
				q += lateral*(.013*sin(t*9.+phase)*t-.082*t*t)
				line.append(q)
				if i in [3,5,7]:
					var growth := lateral*.025*cos(i*2.)+axis*.009
					var joint := q+growth+Vector3.UP*.021
					var end := joint+axis*.018+Vector3.UP*.014-growth*.73
					_lock(PackedVector3Array([q,joint,end]),.0039,SILVER,1.,.86)
					_lock(PackedVector3Array([joint,joint+growth*.48+Vector3.UP*.024]),.0028,SILVER,1.)
					_bead(end,.0038,Color("#afcfd6"))
			_lock(line,.0067,SILVER,1.,.88)
	craft._hoop(Vector3(0.,.256,.123),Vector3.RIGHT*.018,Vector3.UP*.028,.0035,SILVER,14)
	craft._leaf(Vector3(0.,.226,.125),Vector3(0.,.29,.125),Vector3.RIGHT*.017,Vector3.BACK*.015,Color("#6095c5"),true)

func _wrap() -> void:
	# Different biases on the four cloth strips make them cross at the nose.
	for i in 4:
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		var tint := Color("#b5ab9b").darkened(.10*(i%2))
		for j in 37:
			var a := lerpf(-1.88,1.88,j/36.)
			var y := .127+.021*i+.026*cos(a*1.8)+.012*sin(a*2.1+i*.7)
			var p := Vector3((.109+.002*i)*sin(a),y,(.117+.002*i)*cos(a)+.009*exp(-a*a*17.)-.003)
			low.append(p)
			high.append(p+Vector3(0.,.035+.003*cos(a*7.),-.008))
			if j:
				craft._tint(tint,0.)
				craft._quad(low[j-1],high[j-1],high[j],low[j])
		_lock(low,.0029,Color("#c6beae"),0.,.91,.92)
	for side: float in [-1.,1.]:
		for j in 3:
			var plait := PackedVector3Array()
			for i in 43:
				var t := i/42.
				var a := TAU*(4.41*t+j/3.)
				var x := .087+.108*t+.016*sin(8.*t)+.026*smoothstep(.22,.62,t)
				var y := .182-(.427+.034*side)*t
				var z := .043+.24*smoothstep(.023,.53,t)-.047*smoothstep(.64,1.,t)
				var p := Vector3(side*x,y,z)
				var scale := .013+.006*sin(PI*t)
				plait.append(p+Vector3(scale*sin(a),0.,scale*sin(2.*a)))
				if j == 0 and i in [9,20,29,36]:
					_bead(plait[-1]+Vector3(0.,0.,.012),.0084,PEARL)
			_lock_of_hair(plait,.018,Color("#a29787").darkened(.13*j),j)

func _veil(dark: bool) -> void:
	var cloth := Color("#272935") if dark else Color("#9e9485")
	var radius := .112 if dark else .137
	var brow := .249 if dark else .233
	var trim := BRASS if dark else Color("#c2b49a")
	# A complete bias-cut hood rolls over the head and joins the two side
	# panels just above the temples, including the back of the neck.
	var previous := PackedVector3Array()
	for i in 13:
		var angle := i*1.568/12.
		var ring := PackedVector3Array()
		for j in 49:
			var a := TAU*j/48.
			var fold := .008*cos(11.*a+angle*3.1)+.004*sin(21.*a-angle*2.)
			var r := (radius+fold)*cos(angle)
			var p := Vector3(sin(a)*r,brow+(.110 if dark else .131)*sin(angle),cos(a)*r*1.17-.016)
			p.y += (.023*cos(a)+.012*sin(a*2.+angle*4.))*cos(angle)
			p.x -= .012*sin(angle)
			ring.append(p)
			if i and j:
				craft._tint(cloth.darkened(.12*cos(11.*a+angle*3.1)+.033*sin(5.*a)),0.)
				craft._quad(previous[j-1],previous[j],p,ring[j-1])
		if i in [2,4]:
			_lock(ring,.0028,trim,.72,.92,.89)
			if not dark and i == 2:
				for k in range(0,48,3):
					var p := ring[k]
					var q := ring[k+3]
					var drop := Vector3(0.,-.016,0.)
					_lock(PackedVector3Array([p,ring[k+1]+drop,ring[k+2]+drop,q]),.0028,trim,.47,.86,.97)
					_bead(p,.0055,PEARL)
		previous = ring
	for side: float in [-1.,1.]:
		for j in 21:
			var a := lerpf(.76,PI,j/20.)
			var line := PackedVector3Array()
			for i in 19:
				var t := i/18.
				var fold := .014*cos(11.*a+3.*t)+.006*sin(23.*a-t)
				var spread := radius+.164*t*t+.029*sin(PI*t)+fold
				var x := sin(a)*spread
				var y := lerpf(brow+.022*cos(a)+.022,-.108,t)+.029*t*cos(5.*a)+.004*sin(12.*a)
				var z := cos(a)*(spread+.018)-.016-.075*t+.111*t*t*exp(-.7*j)
				var p := Vector3(side*x,y,z)
				line.append(p)
				if i and j:
					craft._tint(cloth.darkened(.17*cos(11.*a+3.*t)),0.)
					craft._quad(previous[i-1],previous[i],p,line[i-1])
			if j in [0,2,7]:
				_lock(line,.0041,trim,.9 if dark else .28,.8,.58)
			if j in [2,7]:
				for m in range(2,17,2):
					var u := line[m]
					var v := line[m+1]+Vector3(side*.021,.003,-.012)
					craft._leaf(u,v,Vector3.UP*.007,Vector3(side*.004,0.,.004),trim)
			if not dark and j == 0:
				for k in 6:
					_bead(line[2+k*2],.006 if k%2 else .009,PEARL)
				var end := line[8]+Vector3(0.,-.068,0.)
				_lock(PackedVector3Array([line[8],end]),.0017,BRASS,1.)
				_bead(end,.0085,PEARL,.46,1.58)
			previous = line

func _thorns() -> void:
	for j in 2:
		var line := PackedVector3Array()
		for i in 48:
			var a := TAU*i/48.
			line.append(Vector3(.121*sin(a),.265+.012*j+.007*cos(9.*a+j),.134*cos(a)-.01))
		craft._wire(line,.0041,BRASS,true)
	for j in 15:
		var a := TAU*(j+.5)/15.
		var axis := Vector3(sin(a),0.,cos(a))
		var across := Vector3(cos(a),0.,-sin(a))
		var p := Vector3(0.,.267,-.009)+axis*.126
		var h := .071+.021*sin(j*4.2)+.034*sin(a)*sin(a)
		var q := p+axis*.026+Vector3.UP*.041
		var tip := p+axis*.058+Vector3.UP*h+across*.023*sin(3.54*j)
		_lock(PackedVector3Array([p,q,q.lerp(tip,.6)-across*.009,tip]),.0081,BRASS,1.,.92)
		_lock(PackedVector3Array([q,q+across*.014+Vector3.UP*.026]),.005,BRASS,1.)
	# Follow the model's malar arch and narrowing jaw in local coordinates.
	var fissures := [
		PackedVector3Array([Vector3(.043,.176,.085),Vector3(.048,.164,.092),Vector3(.047,.152,.093),
			Vector3(.052,.132,.083),Vector3(.048,.114,.081),Vector3(.050,.092,.077),
			Vector3(.048,.080,.076),Vector3(.050,.063,.069),Vector3(.044,.045,.065)]),
		PackedVector3Array([Vector3(.048,.080,.076),Vector3(.058,.082,.069),Vector3(.064,.096,.064),
			Vector3(.067,.104,.062),Vector3(.064,.111,.067)]),
		PackedVector3Array([Vector3(-.058,.173,.083),Vector3(-.062,.152,.085),Vector3(-.060,.140,.082),
			Vector3(-.061,.135,.078),Vector3(-.059,.120,.075),Vector3(-.064,.111,.067),
			Vector3(-.067,.104,.062),Vector3(-.064,.096,.064),Vector3(-.058,.082,.069)]),
		PackedVector3Array([Vector3(-.059,.120,.075),Vector3(-.048,.114,.081),Vector3(-.050,.092,.077)])]
	for seam: PackedVector3Array in fissures:
		_lock(seam,.0016,Color("#d0b680"),.92,.87,.39)

func _shoulders() -> void:
	match craft.look:
		0, 4:
			_fringe()
		1, 3, 5:
			_lace()
		2:
			_orrery()

func _fringe() -> void:
	var fen := craft.look == 4
	var cloth := Color("#384940") if fen else Color("#646869")
	for tier in 2:
		var previous := PackedVector3Array()
		for j in 99:
			var a := lerpf(.55,TAU-.55,j/98.)
			var wear := .013*sin(a*37.)+.019*cos(51.*a)
			var hem := .65+.19*tier
			var top := craft._shoulder(a,hem-.21,.046-.013*tier)
			var mid := craft._shoulder(a,hem-.053,.043-.013*tier)
			var edge := craft._shoulder(a,hem+.033,.037-.014*tier)
			edge.y += wear
			var line := PackedVector3Array([top,mid,edge])
			if j:
				craft._tint(cloth.lightened(.045*cos(18.*a)),0.)
				craft._quad(previous[0],top,mid,previous[1])
				craft._tint(cloth.darkened(.14),0.)
				craft._quad(previous[1],mid,edge,previous[2])
			if j%3 == 0:
				var tip := edge+Vector3(.018*sin(a),-.029+wear,.018*cos(a))
				_lock(PackedVector3Array([edge,tip]),.008,Color("#70805b") if fen else Color("#a49f91"))
			previous = line

func _lace() -> void:
	var thread := BRASS if craft.look == 5 else SILVER if craft.look == 1 else PEARL
	for side: float in [-1.,1.]:
		var hem := PackedVector3Array()
		for j in 41:
			var a := side*(.55+.061*j)
			var t := .557+.046*cos(j*.92)
			var p := craft._shoulder(a,t,.042)
			hem.append(p)
			if j%2 == 0:
				var end := craft._shoulder(a-.105*side,t-.15,.044)
				craft._leaf(p,end,Vector3(cos(a),0.,-sin(a))*.010,Vector3.UP*.009,thread)
				if craft.look == 3:
					_bead(p,.0076,PEARL)
		craft._wire(hem,.0033,thread)

func _orrery() -> void:
	for j in 3:
		var line := PackedVector3Array()
		for i in 49:
			var a := PI+TAU*i/48.
			var r := .186+.038*j+.009*sin(7.*a+j)
			var y := 1.668-.044*j-.102*cos(a)+.028*sin(2.*a+j*.86)
			line.append(Vector3(sin(a)*r*1.14,y,cos(a)*r))
		_lock(line,.043,Color("#263449").darkened(.087*j),0.,.84,1.)
	# Tilt the armillary into the same plane as the large mantle clasp.
	var n := Vector3(.22,.42,.88).normalized()
	var x := Vector3.UP.cross(n).normalized()
	var y := n.cross(x)
	var pin := Vector3(.193,1.527,.264)+n*.009
	# Bevel and dark inset keep the open-work orbits legible against velvet.
	for j in 28:
		var a := TAU*j/28.
		var b := TAU*(j+1)/28.
		var u := (x*cos(a)+y*sin(a))*.088
		var v := (x*cos(b)+y*sin(b))*.088
		craft._tint(Color("#504438"),.78)
		craft._quad(pin+u-n*.042,pin+u,pin+v,pin+v-n*.042)
		craft._tint(Color("#1b2636"),.64)
		craft.surface.add_vertex(pin+u)
		craft.surface.add_vertex(pin+n*.018)
		craft.surface.add_vertex(pin+v)
	craft._hoop(pin,x*.091,y*.091,.006,BRASS,28)
	craft._hoop(pin,x*.079,y*.079,.0029,BRASS,28)
	craft._hoop(pin,x*.084,(y*.74+n*.67)*.084,.0038,BRASS,24)
	craft._hoop(pin,(x*.61+n*.79)*.084,y*.084,.0038,BRASS,24)
	_lock(PackedVector3Array([pin+n*.014,pin+n*.062]),.012,BRASS,1.,1.,.89)
	_lock(PackedVector3Array([pin-x*.10+n*.012,pin+n*.054,pin+x*.10+n*.012]),.005,BRASS,1.,1.,.89)
	for j in 12:
		var a := TAU*j/12.
		var axis := x*cos(a)+y*sin(a)
		craft._leaf(pin+axis*.073,pin+axis*.094,n.cross(axis)*.004,n*.006,BRASS)
	_bead(pin+n*.063,.017,Color("#b8a47f"),.11)
	_bead(pin-y*.101,.011,BRASS,.15)
