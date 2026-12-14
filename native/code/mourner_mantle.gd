extends MeshInstance3D

# Thin valves grow from an offset umbo. Their free edges hang beyond the old
# posterior carapace. The anterior visor and both articulated claws stay open.
static var mantle_mesh: ArrayMesh
const COURSES := [.13, .34, .58, .77, .92, 1.]

func _ready() -> void:
	name = "MournerMantle"
	if mantle_mesh == null:
		mantle_mesh = sculpt()
	mesh = mantle_mesh

static func sculpt() -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := Shader.new()
	finish.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 shell_pos;
void vertex() { shell_pos = VERTEX; }
void fragment() {
	// Both scans are density fields. Keep them attached to the valve as
	// the thorax tilts, and stagger the mineral deposits between valves.
	vec3 tint = clamp(COLOR.rgb, vec3(0.), vec3(1.));
	vec2 p = shell_pos.xz + shell_pos.y * vec2(.13,-.25) + tint.b * vec2(.57,-.24);
	float chalk = smoothstep(.12,.32,texture(patina,p*.93).g);
	float silt = smoothstep(.40,.73,texture(slate,p*.69+vec2(.13,.41)).r);
	float r = clamp(UV.y,0.,1.);
	float theta = UV.x * 6.283185;
	float grown = smoothstep(.14,.66,r);
	float fold = r*(3.28+.85*tint.b) + grown*(.13*sin(2.*theta+5.*tint.b)
			+ .058*cos(5.*theta-r*3.1)) + silt*.093;
	float aa = max(fwidth(fold),.012);
	float resolved = grown*(1.-smoothstep(.24,.56,aa));
	float seam = resolved*(1.-smoothstep(.045,.127+aa*.39,abs(fract(fold)-.30)));
	float raised = resolved*(1.-smoothstep(.018,.083+aa*.39,abs(fract(fold)-.48)));
	// A strip of exposed nacre follows the eroded, broken edge. Keep
	// the shaded return dark so the next overlapping valve stays legible.
	float front = smoothstep(.48,.91,tint.g);
	float width = clamp(fwidth(r),.014,.125);
	float line = .876+.045*silt+.021*sin(theta*3.+tint.b*6.);
	float lip = smoothstep(line-width,line+.036+width*.28,r)*front;
	float fault = 1.-smoothstep(.008,.04+width*.55,abs(r-line+.059));
	float polish = smoothstep(.24,.83,.66*chalk+.34*silt);
	float grazing = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 deep = mix(vec3(.067,.119,.172),vec3(.132,.223,.255),tint.b);
	vec3 skin = mix(deep,vec3(.198,.264,.316),.33*chalk+.22*grown);
	skin *= .77+.26*chalk+.12*silt;
	skin *= 1.-.39*seam-.25*fault;
	skin += vec3(.067,.088,.097)*raised*(.46+.54*chalk);
	skin += vec3(.038,.065,.060)*grazing*grown;
	vec3 pearl = mix(vec3(.27,.359,.381),vec3(.536,.525,.456),polish);
	skin = mix(skin,pearl,lip*(.64+.33*polish));
	skin = mix(vec3(.037,.053,.064),skin,front);
	float rough = .60+.11*silt+.13*seam-.14*raised-.12*lip;
	float shine = .12+.13*front+.06*lip;
	// Acorn shells use the spare blue range. Their apertures are cut
	// into real sloping rims, with vertex red grading the chalk wear.
	if (tint.b>.90) {
		skin = mix(vec3(.054,.077,.081),vec3(.54,.546,.472),tint.r);
		skin *= .79+.16*chalk+.09*silt;
		rough = .80;
		shine = .15;
	}
	skin = clamp(skin,vec3(0.),vec3(.58));
	ALBEDO = OUTPUT_IS_SRGB ? skin : skin*skin;
	METALLIC = 0.;
	ROUGHNESS = clamp(rough,.46,.91);
	SPECULAR = shine;
}
"""
	var material := ShaderMaterial.new()
	material.shader = finish
	material.set_shader_parameter("patina",preload("res://art/bell_chitin.png"))
	material.set_shader_parameter("slate",preload("res://art/slate.webp"))
	batch.set_material(material)
	var offset := 0
	# Fractured, older courses at the back, then the broad overgrowing lips.
	offset = valve(batch,offset,Vector3(-.25,.25,-.40),Vector2(-.34,-.48),.17,.20,.052,2,11,true)
	offset = valve(batch,offset,Vector3(.06,.26,-.39),Vector2(.05,-.56),.19,.19,.055,5,11,true)
	offset = valve(batch,offset,Vector3(.27,.23,-.37),Vector2(.26,-.38),.13,.14,.045,7,10,true)
	offset = valve(batch,offset,Vector3(-.26,.46,.04),Vector2(-.73,-.59),.28,.34,.086,1,16,false)
	offset = valve(batch,offset,Vector3(-.04,.47,.05),Vector2(-.19,-.91),.37,.37,.11,4,17,false)
	offset = valve(batch,offset,Vector3(.25,.41,.035),Vector2(.52,-.47),.24,.21,.096,3,15,true)
	offset = valve(batch,offset,Vector3(-.22,.50,.265),Vector2(-.59,-.60),.37,.18,.146,8,18,false)
	offset = valve(batch,offset,Vector3(.075,.51,.245),Vector2(-.12,-.72),.30,.15,.13,6,17,true)
	valve(batch,offset,Vector3(.23,.44,.215),Vector2(.40,-.40),.19,.12,.082,9,14,false)
	return batch.commit()

static func valve(batch: SurfaceTool, start: int, hinge: Vector3, reach: Vector2, width: float,
		fall: float, cup: float, seed: int, segments: int, split: bool) -> int:
	var forward := reach.normalized()
	var across := Vector2(-forward.y,forward.x)
	var grain := .16 + .067 * seed
	var ridge := Vector2(hinge.x,hinge.z) + reach*.17
	var crest := Vector3(ridge.x,hinge.y+cup,ridge.y)
	var rows: Array[PackedVector3Array] = []
	var count := segments+1
	for tier in COURSES.size():
		var radius: float = COURSES[tier]
		var row := PackedVector3Array()
		for i in segments:
			var q := float(i) / segments
			var theta := TAU*q
			var length_fraction := .5 - .5*cos(theta)
			var side := sin(theta)*(.63+.45*length_fraction)
			var fray := 1.+.065*sin(3.*theta+seed*.8)+.055*sin(7.*theta-seed)
			if split and i == int(segments*.5)+1:
				fray -= .30
			var outline := reach*(length_fraction*fray + .03*sin(theta*2.+seed)*length_fraction)
			outline += across*width*(side*fray + .18*length_fraction*length_fraction)
			var position_2d := ridge + (outline-reach*.17)*radius
			var axial := lerpf(.17,length_fraction,radius)
			var height := hinge.y + cup*(1.-radius*radius) - fall*axial*axial - .075*side*side*radius
			# Eroded growth folds travel across the shell; the pale edge rolls
			# down beneath the cup, revealing a thin dark mineral seam.
			height += .015*sin(theta*5.+seed)*radius*radius
			if tier == 4: height += .021
			if tier == 5: height -= .012
			row.append(Vector3(position_2d.x,height,position_2d.y))
		rows.append(row)
	# Average the top cap separately. Ring normals come from neighboring
	# points on the curved valve, including across the polar UV seam.
	var cap_normal := Vector3.ZERO
	for i in segments:
		cap_normal += (rows[0][i]-crest).cross(rows[0][(i+1)%segments]-crest)
	add_point(batch,crest,cap_normal.normalized(),Vector2(.5,0.),Color(.12,1.,grain))
	for tier in rows.size():
		var radius: float = COURSES[tier]
		var chalk := .20+radius*.12 if tier < 4 else .50 if tier == 4 else .90
		for i in count:
			var k := i%segments
			var tangent: Vector3 = rows[tier][(k+1)%segments] - rows[tier][posmod(k-1,segments)]
			var inside: Vector3 = crest if tier == 0 else rows[tier-1][k]
			var radial: Vector3 = rows[mini(tier+1,rows.size()-1)][k] - inside
			var normal := radial.cross(tangent).normalized()
			add_point(batch,rows[tier][k],normal,Vector2(float(i)/segments,radius),Color(chalk,1.,grain))
		var ring := start+1+tier*count
		for i in segments:
			if tier == 0:
				triangle(batch,start,ring+i+1,ring+i)
			else:
				triangle(batch,ring-count+i,ring+i+1,ring+i)
				triangle(batch,ring-count+i,ring-count+i+1,ring+i+1)
	# Duplicate the edge for the exposed seam and underside to keep their
	# normals out of the nacre above without changing the triangle count.
	var upper := start+1+rows.size()*count
	var lower := upper+count
	var base := lower+count
	var border: PackedVector3Array = rows[rows.size()-1]
	for band in 3:
		for i in count:
			var k := i%segments
			var lip := border[k]
			var normal := (border[(k+1)%segments]-border[posmod(k-1,segments)]).cross(Vector3.UP).normalized()
			if band > 0: lip.y -= .019+.006*sin(TAU*k/segments*3.+seed)
			if band == 2: normal = Vector3.DOWN
			add_point(batch,lip,normal,Vector2(float(i)/segments,1.),Color(.50,.45,grain))
	var underside := base+count
	add_point(batch,crest-Vector3.UP*(cup+.058),Vector3.DOWN,Vector2(.5,.2),Color(.15,.16,grain))
	for i in segments:
		triangle(batch,upper+i,lower+i+1,lower+i)
		triangle(batch,upper+i,upper+i+1,lower+i+1)
		triangle(batch,underside,base+i,base+i+1)
	# Encrustation collects in two sheltered pockets on the oldest
	# exposed valves. Place each foot on a vertex of the living shell.
	var cursor := underside+1
	if seed == 8:
		cursor = acorn(batch,cursor,rows,1,7,.082)
		cursor = acorn(batch,cursor,rows,1,10,.056)
		cursor = acorn(batch,cursor,rows,2,8,.047)
	elif seed == 6:
		cursor = acorn(batch,cursor,rows,1,11,.064)
		cursor = acorn(batch,cursor,rows,2,10,.043)
	elif seed == 3:
		cursor = acorn(batch,cursor,rows,1,7,.060)
	return cursor

static func acorn(batch: SurfaceTool, start: int, rows: Array[PackedVector3Array],
		tier: int, k: int, radius: float) -> int:
	var foot := rows[tier][k]
	var tangent := (rows[tier][k+1]-rows[tier][k-1]).normalized()
	var along := rows[tier+1][k]-rows[tier-1][k]
	var axis := along.cross(tangent).normalized()
	var across := tangent.cross(axis)
	# Six-sided wall, bevel and recessed operculum. Each shell adds
	# thirty triangles to the same indexed, pickable surface.
	for ring in 3:
		for i in 6:
			var angle := TAU*i/6. + foot.x*4.
			var radial := tangent*cos(angle)+across*sin(angle)
			var spread := 1.+.093*sin(3.*angle+.7)
			var rise := 1.+.105*sin(2.*angle+.88)
			var point := radial*spread-axis*.32
			var normal := (radial+axis*.31).normalized()
			var wear := .13
			if ring == 1:
				point = radial*(.66*spread)+axis*rise
				normal = (radial+axis*1.17).normalized()
				wear = .91
			elif ring == 2:
				point = radial*(.355*spread)+axis*(.93*rise)
				normal = (axis-radial*.89).normalized()
				wear = .64
			if ring > 0: point += tangent*.15
			add_point(batch,foot+point*radius,normal,Vector2.ZERO,Color(wear,1.,1.))
	var center := start+18
	add_point(batch,foot+(axis*.46+tangent*.15)*radius,axis,Vector2.ZERO,Color(.0,1.,1.))
	for i in 6:
		var j := (i+1)%6
		for band in 2:
			var ring := start+band*6
			triangle(batch,ring+i,ring+j,ring+i+6)
			triangle(batch,ring+j,ring+j+6,ring+i+6)
		triangle(batch,start+i+12,start+j+12,center)
	return center+1

static func add_point(batch: SurfaceTool, point: Vector3, normal: Vector3, uv: Vector2, tone: Color) -> void:
	batch.set_normal(normal)
	batch.set_uv(uv)
	batch.set_color(tone)
	batch.add_vertex(point)

static func triangle(batch: SurfaceTool, a: int, b: int, c: int) -> void:
	batch.add_index(a)
	batch.add_index(b)
	batch.add_index(c)
