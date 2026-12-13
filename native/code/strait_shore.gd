extends RefCounted

# The pilot lights of the Strait. Only the brass chart is on the island.
# The two towers stand over a drowned viaduct on each side of the channel.
static var _chart: ArrayMesh
static var _shore: ArrayMesh

static func build(isle: Node3D,show_bearings:=true) -> void:
	if _chart == null:
		var alloy := ShaderMaterial.new()
		alloy.shader = preload("res://code/strait_shore.gdshader")
		alloy.set_shader_parameter("slate", preload("res://art/slate.webp"))
		alloy.set_shader_parameter("salt", preload("res://art/ossuary_limestone.webp"))
		var mason := Mason.new()
		mason.begin(alloy)
		mason.bearings()
		_chart = mason.finish()
		mason.begin(alloy)
		mason.harbor()
		_shore = mason.finish()
	for geometry: ArrayMesh in [_chart, _shore]:
		if not show_bearings and geometry==_chart:continue
		var piece := MeshInstance3D.new()
		piece.name = "PilotsChart" if geometry == _chart else "DrownedViaduct"
		piece.mesh = geometry
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		isle.add_child(piece)

class Mason:
	const UP := Vector3.UP
	const STONE := 0.
	const BRONZE := 1.
	const GLASS := 2.
	const INLAY := 3.
	const PEARL := 4.
	var batch: SurfaceTool

	func begin(material: Material) -> void:
		batch = SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(material)
		batch.set_smooth_group(-1)

	func finish() -> ArrayMesh:
		batch.generate_normals()
		batch.index()
		return batch.commit()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, finish_id: float) -> void:
		batch.set_uv(Vector2(finish_id, 0.))
		batch.add_vertex(a)
		batch.add_vertex(b)
		batch.add_vertex(c)
		batch.add_vertex(a)
		batch.add_vertex(c)
		batch.add_vertex(d)

	# Longitudinal bearings. The bronze fillets widen into split compass
	# needles at each end, stopping short of every contested disc.
	func bearing(side: float, lane: float, x: float, offset: float) -> Vector3:
		var bend := smoothstep(5.1, 15.2, x)
		return Vector3(side * x, .018, lane * (9.1 - 4.2 * bend) + offset)

	func bearings() -> void:
		for side: float in [-1., 1.]:
			for lane: float in [-1., 0., 1.]:
				var limit := 15.55 if lane == 0. else 13.41
				var repeat_count := 8 if lane == 0. else 7
				var step := (limit - 3.75) / repeat_count
				for i in repeat_count:
					var x := 3.75 + step * i
					for s: float in [-1., 1.]:
						var p := bearing(side, lane, x, s * .029)
						var q := bearing(side, lane, x + .26, s * .174)
						var r := bearing(side, lane, x + .33, s * .154)
						var t := bearing(side, lane, x + .115, s * .029)
						quad(p, q, r, t, INLAY)
						quad(bearing(side, lane, x + .34, s * .117),
							bearing(side, lane, x + step - .12, s * .074),
							bearing(side, lane, x + step - .12, s * .042),
							bearing(side, lane, x + .34, s * .065), INLAY)
					if i % 2 == 0:
						quad(bearing(side, lane, x + .19, 0.),
							bearing(side, lane, x + .35, .051),
							bearing(side, lane, x + .55, 0.),
							bearing(side, lane, x + .35, -.051), PEARL)

	func radial(angle: float) -> Vector3:
		return Vector3(cos(angle), 0., sin(angle))

	func shaft(base: Vector3, top: Vector3, r0: float, r1: float, finish_id: float, sides := 8) -> void:
		var axis := base.direction_to(top)
		var u := axis.cross(Vector3.RIGHT if absf(axis.x) < .85 else Vector3.BACK).normalized()
		var v := u.cross(axis)
		var last := u
		for j in range(1, sides + 1):
			var q := TAU * j / sides
			var ray := u * cos(q) + v * sin(q)
			quad(base + last * r0, base + ray * r0, top + ray * r1, top + last * r1, finish_id)
			last = ray

	func pier(p: Vector3, h: float, width: float) -> void:
		var crown := p + UP * h
		shaft(p, crown, width * 1.52, width, STONE)
		shaft(crown, crown + UP * .2, width, width * 1.24, BRONZE)
		shaft(crown + UP * .2, crown + UP * .47, width * 1.24, width * 1.16, STONE)
		shaft(crown + UP * .47, crown + UP * .97, width * 1.16, .012, STONE)

	# Each half of a lancet turns sharply at its apex. The inner bronze
	# web stands proud of the canted masonry and catches the horizon light.
	func arch(heel: Vector3, mid: Vector3, width: float) -> void:
		var span := (mid - heel).slide(UP)
		var high := mid.y - heel.y
		var face := span.normalized().cross(UP)
		var last := heel
		for i in range(1, 10):
			var t := i / 9.
			var next := heel + span * (t * t) + UP * high * (1.34 * t - .34 * t * t)
			shaft(last, next, width, width, STONE, 6)
			var rim := face * width * .91 - UP * width * .18
			shaft(last + rim, next + rim, width * .16, width * .16, BRONZE, 4)
			last = next

	func sentinel(origin: Vector3, scale: float) -> void:
		var y := UP * scale
		var old := Vector2(0., 2.45)
		for section: Vector3 in [Vector3(1.7, 2.21, STONE), Vector3(1.89, 2.29, BRONZE),
				Vector3(2.26, 1.85, STONE), Vector3(7.46, 1.12, STONE),
				Vector3(7.62, 1.33, BRONZE), Vector3(8.12, 1.81, STONE),
				Vector3(8.33, 1.81, BRONZE), Vector3(8.5, 1.14, STONE),
				Vector3(9.2, .37, BRONZE), Vector3(10.43, .56, GLASS),
				Vector3(11.57, .15, GLASS), Vector3(11.87, 1.63, BRONZE),
				Vector3(12.14, 1.35, STONE), Vector3(13.45, .54, STONE),
				Vector3(14.55, .21, BRONZE), Vector3(15.96, .014, BRONZE)]:
			shaft(origin + y * old.x, origin + y * section.x, old.y * scale, section.y * scale, section.z)
			old = Vector2(section.x, section.y)
		for i in 8:
			var angle := TAU * i / 8.
			var ray := radial(angle) * scale
			var foot := origin + ray * 2.71 + y * .21
			var knee := origin + ray * 2.18 + y * 4.18
			shaft(foot, knee, .54 * scale, .31 * scale, STONE, 5)
			shaft(knee, origin + y * 7.84 + ray * 1.4, .31 * scale, .12 * scale, STONE, 5)
			var cage := origin + y * 8.29 + ray * 1.38
			shaft(cage, cage + y * 3.71, .094 * scale, .066 * scale, BRONZE, 5)
			shaft(cage + y * 3.71, cage + y * 4.74, .11 * scale, .012 * scale, BRONZE, 5)
			for turn: float in [-1., 1.]:
				var tip := origin + radial(angle + turn * PI / 8.) * (scale * 1.28) + y * 11.74
				var spring := cage + y * 2.19
				var joint := spring.lerp(tip, .375) + y * .26 - (tip - spring).slide(UP) * .19
				shaft(spring, joint, .062 * scale, .055 * scale, BRONZE, 4)
				shaft(joint, tip, .055 * scale, .042 * scale, BRONZE, 4)
			# Thin, light-filled arrow slits sunk into each tower face.
			var cut := radial(angle + PI / 8.) * scale
			shaft(origin + cut * 1.56 + y * 3.76, origin + cut * 1.146 + y * 6.72,
				.057 * scale, .032 * scale, GLASS, 4)

	func harbor() -> void:
		for side: float in [-1., 1.]:
			var start := Vector3(side * 9.2, -2.57, -33.2)
			var run := Vector3(side * 6.34, 0., 3.11)
			sentinel(start, 1.11 if side < 0. else .95)
			sentinel(start + run * 3., .73 if side < 0. else .86)
			for i in 3:
				var a := start + run * i
				var b := a + run
				var peak := a.lerp(b, .5) + UP * (6.28 - .35 * i)
				if i > 0:
					pier(a, 5.86 - .33 * i, .79)
				arch(a + UP * 1.76, peak, .52)
				arch(b + UP * 1.76, peak, .52)
				shaft(peak, peak + UP * .68, .18, .043, BRONZE, 5)
				shaft(peak + UP * .68, peak + UP * 1.37, .1, .012, GLASS, 5)
			# Seaward markers echo the lit lanterns but stay below the deck.
			for i in 11:
				var a := (i - 5.) * .266
				var base := Vector3(side * 20.86 * cos(a), -1.96, 17.73 * sin(a))
				pier(base, .77, .39)
				shaft(base + UP * 1.05, base + UP * 1.13, .5, .49, GLASS)
