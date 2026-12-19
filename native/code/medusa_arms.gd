extends RefCounted

# Mouth folds hang from the center. The fine stinging threads originate
# separately, in groups of three around the margin of the swimming bell.
const FOLDS := 20
const LINKS := 12
const PLEATS := 6
const SIDES := 4

static func sculpt(tool: SurfaceTool) -> void:
	for i in 4:
		_oral_arm(tool,TAU*(i+.22)/4.,fposmod(.21+.618*i,1.))
	for i in 12:
		_filament(tool,TAU*i/12.,fposmod(.32+.618*i,1.),i%3 == 0)

static func _oral_arm(tool: SurfaceTool, angle: float, tone: float) -> void:
	var radial := Vector3(sin(angle),0.,cos(angle))
	var side := Vector3.UP.cross(radial)
	var phase := TAU*tone
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	# The inner seam hardly ripples. Surplus tissue along each outer
	# margin gathers into alternating flutes as the whole arm spirals.
	for row in FOLDS+1:
		var v := float(row)/FOLDS
		var twist := 1.24*(v-.5)+.46*sin(phase+v*5.)
		var across := side*cos(twist)+radial*sin(twist)
		var front := radial*cos(twist)-side*sin(twist)
		var spread := .103+.23*v+.057*v*sin(phase+v*6.4)
		var center := radial*spread + side*(.075*v*sin(phase+v*4.9))
		center.y = 1.107-(.936+.057*tone)*v
		var breadth := .048*(1.-v)+.114*sin(PI*v)+.008
		for col in PLEATS+1:
			var u := 2.*col/PLEATS-1.
			var crest := sin(phase+v*28.+u*2.4+.68*sin(v*9.))
			var fan := u*breadth*(1.+.117*u*u*crest)
			var curl := (.48+.39*crest)*u*u-.11*(1.-absf(u))
			points.append(center+across*fan+front*(breadth*curl))
	# Take the normal from the deformed cloth, including the free edges.
	var stride := PLEATS+1
	for row in FOLDS+1:
		for col in stride:
			var k := row*stride+col
			var across := points[k+mini(1,PLEATS-col)]-points[k-mini(1,col)]
			var down := points[k+stride*mini(1,FOLDS-row)]-points[k-stride*mini(1,row)]
			normals.append(down.cross(across).normalized())
	_strip(tool,points,normals,PLEATS,FOLDS,.70,tone)

static func _filament(tool: SurfaceTool, angle: float, tone: float, long_thread: bool) -> void:
	var radial := Vector3(sin(angle),0.,cos(angle))
	var side := Vector3.UP.cross(radial)
	var phase := TAU*tone
	var root_y := .99 if long_thread else .97
	var drop := .806 if long_thread else .626+.123*tone
	var path := PackedVector3Array()
	for row in LINKS+1:
		var v := float(row)/LINKS
		var reach := .589+.106*sin(6.7*v+.53*tone)*sin(2.9*v)
		reach += .071*v*sin(7.*v+1.88*tone)
		var sweep := .105*v*sin(5.5*v+phase)+.055*v
		var center := radial*reach+side*sweep
		center.y = root_y-(drop+root_y-.89)*v+.032*smoothstep(.76,1.,v)
		path.append(center)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for row in LINKS+1:
		var v := float(row)/LINKS
		var down := path[maxi(row-1,0)].direction_to(path[mini(row+1,LINKS)])
		var across := radial.cross(down).normalized()
		var outward := down.cross(across)
		var radius := (.020+.005*tone)*(1.-.72*v)+.0027*sin(PI*v)
		if row == 0:
			radius *= .8
		for col in SIDES+1:
			var a := TAU*(col%SIDES)/SIDES
			var n := outward*cos(a)+across*sin(a)
			points.append(path[row]+n*radius)
			normals.append(n)
	_strip(tool,points,normals,SIDES,LINKS,1.,tone)

# Clockwise triangles with a continuous root-to-tip coordinate for the
# current. Duplicate the tubular seam so U never interpolates backward.
static func _strip(tool: SurfaceTool, points: PackedVector3Array, normals: PackedVector3Array,
		columns: int, rows: int, region: float, tone: float) -> void:
	var stride := columns+1
	var order := PackedInt32Array([0,1,stride,1,stride+1,stride])
	for row in rows:
		for col in columns:
			for offset in order:
				var k := row*stride+col+offset
				var u := float(k%stride)/columns
				var v := floorf(float(k)/stride)/rows
				var edge := absf(u*2.-1.)
				tool.set_uv(Vector2(u,v))
				tool.set_color(Color(region,edge*edge,tone,1.))
				tool.set_normal(normals[k])
				tool.add_vertex(points[k])
