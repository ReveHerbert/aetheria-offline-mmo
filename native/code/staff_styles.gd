extends "res://code/astral_regalia.gd"

const MOONWAKE := 1
const DEEP_CURRENT := 2
const HEEL := Vector3(.102,-1.052,.23)
const SOCKET := Vector3(.201,.637,.295)
const SILVER := Color("#d1e2ea")
const NIELLO := Color("#25394e")
const PEARL := Color("#bce7ff")
const PATINA := Color("#376765")
const BRONZE := Color("#ac9b74")
const GLASS := Color("#4cceba")
const ORIGINAL := &"original_staff_mesh"
static var styles := {}

static func apply(figure: Node3D, style: int) -> void:
	var orrery := figure.find_child("Orrery",true,false) as MeshInstance3D
	if orrery == null:
		return
	var custom := style in [MOONWAKE, DEEP_CURRENT]
	if custom and not styles.has(style):
		var maker := new()
		styles[style] = maker._forge(style)
	# All six rigs have a fixed shaft and a separately animated jewel.
	# Retain both nodes and their local transforms, including during casts.
	orrery.visible = not custom
	for part in orrery.get_parent().get_children():
		if not part is MeshInstance3D or part == orrery:
			continue
		if custom:
			if not part.has_meta(ORIGINAL):
				part.set_meta(ORIGINAL, part.mesh)
			part.mesh = styles[style][int(part.position.is_equal_approx(FOCUS))]
		elif part.has_meta(ORIGINAL):
			part.mesh = part.get_meta(ORIGINAL)
			part.remove_meta(ORIGINAL)

func _forge(style: int) -> Array:
	finish = ShaderMaterial.new()
	finish.shader = preload("res://code/staff_enamel.gdshader")
	finish.set_shader_parameter("etching",preload("res://art/etching.webp"))
	var pair := []
	for jewel in [false,true]:
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if jewel:
			_focus_stone(style)
		else:
			_haft(style)
			if style == MOONWAKE:
				_moonwake()
			else:
				_deep_current()
		surface.index()
		surface.generate_normals()
		surface.set_material(finish)
		pair.append(surface.commit())
	return pair

# Profiles run from the staff heel towards the socket. The casting joint
# stretches the stone by 1.65 at rest, so the moon is turned oblate here.
func _focus_stone(style: int) -> void:
	var moon := style == MOONWAKE
	var cuts := 32 if moon else 7
	var steps := 20 if moon else 5
	var last := PackedVector3Array()
	for i in steps+1:
		var t := float(i)/steps
		var y := -.041*cos(PI*t) if moon else lerpf(-.047,.082,t)
		var radius := .068*sin(PI*t) if moon else .062*pow(sin(PI*t),.77)*(1.32-.8*t)
		var row := PackedVector3Array()
		for j in cuts:
			var a := TAU*j/cuts + (0. if moon else t*1.43)
			row.append(Vector3(cos(a)*radius,y,-sin(a)*radius))
		if i>0:
			for j in cuts:
				var k := (j+1)%cuts
				var hue := PEARL.lerp(Color.WHITE,t*.66) if moon else GLASS.lightened(.16*cos(j*3.1)+t*.24)
				_tint(hue,0.,.95 if moon else 1.22)
				_quad(last[j],row[j],row[k],last[k])
		last = row

func _haft(style: int) -> void:
	var moon := style == MOONWAKE
	var axis := HEEL.direction_to(SOCKET)
	var x := Vector3.BACK.cross(axis).normalized()
	var z := axis.cross(x)
	var trim := SILVER if moon else BRONZE
	var ground := NIELLO if moon else Color("#16373f")
	_wire([HEEL,SOCKET],.021,ground)
	# Leave the grip plain. Jacketing above and below it follows the lean
	# of the original shaft, keeping the wrist and closed fingers clear.
	for interval in [Vector2(.025,.312),Vector2(.453,.965)]:
		for j in 3:
			var strand := PackedVector3Array()
			for i in 41:
				var t := lerpf(interval.x,interval.y,i/40.)
				var a := TAU*(j/3.+t*(.43 if moon else 2.45))
				var r := .021 if moon else .021+.014*smoothstep(.70,.96,t)
				strand.append(HEEL.lerp(SOCKET,t)+(x*cos(a)+z*sin(a))*r)
			_wire(strand,.003 if moon else .009,trim if moon or j==0 else PATINA)
	for t: float in [.012,.029,.306,.449,.702,.928,.953]:
		var at := HEEL.lerp(SOCKET,t)
		var radius := .026 if moon else .031
		_hoop(at,x*radius,z*radius,.008,ground,16)
		_hoop(at+axis*.009,x*radius,z*radius,.005,trim,16)
	for j in 6:
		var a := TAU*j/6.
		var radial := x*cos(a)+z*sin(a)
		_leaf(HEEL+axis*.13,HEEL-axis*.013,axis.cross(radial)*.018,radial*.036,trim)
		_leaf(SOCKET-axis*.20,SOCKET+radial*.058,axis.cross(radial)*.024,radial*.033,trim)

# Inset lunar calendar. The second boundary of the illuminated area is
# an ellipse seen in projection, moving across the disc with each phase.
func _phase(center: Vector3, phase: int, face: float) -> void:
	var r := .018 if absi(phase)<3 else .014
	var normal := Vector3.BACK*face
	_hoop(center,Vector3.RIGHT*r,Vector3.UP*r,.0028,SILVER,18)
	var side := Vector3.RIGHT if phase<=0 else Vector3.LEFT
	var edge := center-Vector3.UP*r
	var shadow := edge
	_tint(PEARL,0.,.94)
	for j in range(1,17):
		var a := PI*j/16.
		var at := center-Vector3.UP*cos(a)*r+normal*.001
		var limb := at+side*sin(a)*r
		var terminator := at+side*sin(a)*r*(-1.+absi(phase)*.50)
		_quad(edge,limb,terminator,shadow)
		edge = limb
		shadow = terminator

func _moonwake() -> void:
	# A hollow silver crescent with a blackened recess on either face.
	# Match the lower point to the ferrule and sweep the upper one ahead.
	var horn := FOCUS+Vector3(.099,.253,0.)
	for face: float in [-1.,1.]:
		var last := PackedVector3Array()
		for i in 65:
			var a := PI*(i/64.-.5)
			var arc := FOCUS+Vector3(.05+.049*sin(a)-.205*cos(a),-.002+.255*sin(a),0.)
			var x := Vector3.RIGHT*cos(a)*.055
			var z := Vector3.BACK*face*sqrt(maxf(0.,cos(a)))
			var row := PackedVector3Array([arc-x,arc-x*.72+z*.032,arc-x*.58+z*.024,
					arc+x*.58+z*.024,arc+x*.72+z*.032,arc+x])
			if i>0:
				for j in 5:
					_tint(NIELLO if j==2 else SILVER,1.,.0 if j==2 else .12)
					_quad(last[j],row[j],row[j+1],last[j+1])
			last = row
		for phase in range(-3,4):
			var a := phase*.273
			var at := Vector3(.05+.049*sin(a)-.205*cos(a),-.002+.255*sin(a),face*.027*sqrt(cos(a)))
			_phase(FOCUS+at,phase,face)
	# A suspended lodestar at the long horn and a bright thread leading
	# from the shorter point into the split silver ferrule.
	var star := horn-Vector3.UP*.135
	_wire([horn,star],.0032,SILVER)
	_leaf(star-Vector3.UP*.054,star+Vector3.UP*.045,Vector3.RIGHT*.014,Vector3.BACK*.012,PEARL,true)
	_leaf(star-Vector3.RIGHT*.036,star+Vector3.RIGHT*.036,Vector3.UP*.01,Vector3.BACK*.01,SILVER)
	_wire([SOCKET-Vector3.UP*.153,FOCUS+Vector3(-.011,-.251,0.),FOCUS+Vector3(-.086,-.229,0.)],.014,SILVER)

func _deep_current() -> void:
	# Six weathered bronze ribs spiral up from one root. The front and
	# rear points broke away, exposing the long, rotating drop inside.
	for j in 6:
		var height: float = [.523,.38,.215,.49,.42,.24][j]
		var last := PackedVector3Array()
		var ridge := PackedVector3Array()
		var root := SOCKET-Vector3.UP*.126
		for i in 33:
			var t := i/32.
			var a := TAU*j/6. + t*1.4 - 1.08
			var radial := Vector3(cos(a),0.,sin(a))
			var side := Vector3(-sin(a),0.,cos(a))
			var spread := .022+.145*smoothstep(.05,.69,t)+.051*sin(PI*t)-.026*t
			var hub := root+Vector3.UP*height*t+radial*spread
			var swell := pow(maxf(0.,sin(PI*t)),.69)
			var x := side*(.008+.040*swell)*(1.-pow(t,8.))
			var z := radial*(.015+.025*swell)*(1.-pow(t,8.))
			var row := PackedVector3Array([hub-x,hub-x*.58+z*.53,hub-x*.28+z*.87,
					hub+x*.28+z*.87,hub+x*.58+z*.53,hub+x,hub-z*.62,hub-x])
			if i>0:
				for k in 7:
					if k==2:
						_tint(GLASS,0.,.82)
					elif k==0 or k==4:
						_tint(BRONZE)
					else:
						_tint(PATINA)
					_quad(last[k],row[k],row[k+1],last[k+1])
			last = row
			ridge.append(hub-z*.61)
			if i==18 and height>.3:
				var barb := hub+radial*.078+Vector3.UP*.106-side*.048
				_leaf(hub,barb,side*.018,radial*.025,BRONZE)
				_leaf(hub+radial*.023,barb+Vector3.UP*.03,side*.012,radial*.013,GLASS,true)
		_wire(ridge,.005,BRONZE)
