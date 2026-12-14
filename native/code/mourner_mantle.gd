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
void fragment(){
	// The dark photographic grain is sampled as data in both renderers.
	// Pigment varies across whole valves as well as across the growth folds.
	vec2 p = shell_pos.xz + vec2(COLOR.b*.57,-COLOR.b*.24);
	float calcareous = smoothstep(.10,.35,texture(patina,p*2.3).g);
	float silt = smoothstep(.32,.70,texture(slate,p*.78+vec2(.13,.41)).r);
	float age = smoothstep(.12,.58,UV.y);
	float angle = UV.x*6.283185;
	float folded = UV.y*(4.15+COLOR.b*.7) + age*(.17*sin(angle*2.0+COLOR.b*4.0)
		+ .09*sin(angle*4.0-UV.y*2.1)) + silt*.075;
	float course = fract(folded);
	float aa = clamp(fwidth(folded),.01,.22);
	float seam = age*(1.0-smoothstep(.055,.15+aa,abs(course-.30)));
	float ridge = age*(1.0-smoothstep(.025,.075+aa,abs(course-.46)));
	float face = smoothstep(.43,.88,COLOR.g);
	float fracture = smoothstep(.947,1.0,UV.y)*smoothstep(.48,.78,COLOR.r);
	vec3 shell = mix(vec3(.091,.087,.080),vec3(.170,.151,.126),
		clamp(.22+.35*COLOR.b+.39*calcareous-.18*silt,0.0,1.0));
	shell = mix(shell,vec3(.071,.077,.077),seam*(.47+.31*silt));
	shell = mix(shell,vec3(.191,.185,.165),ridge*(.39+.32*calcareous));
	shell = mix(shell,vec3(.265,.257,.230),fracture*(.60+.28*calcareous));
	shell *= mix(.48,1.0,face);
	ALBEDO = OUTPUT_IS_SRGB ? shell : pow(shell,vec3(1.62));
	METALLIC = 0.0;
	ROUGHNESS = clamp(.77+.10*seam+.065*silt+.035*fracture,.73,.96);
	SPECULAR = mix(.085,.14,ridge*face);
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
			# down beneath the cup, revealing a thin brown mineral seam.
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
	return underside+1

static func add_point(batch: SurfaceTool, point: Vector3, normal: Vector3, uv: Vector2, tone: Color) -> void:
	batch.set_normal(normal)
	batch.set_uv(uv)
	batch.set_color(tone)
	batch.add_vertex(point)

static func triangle(batch: SurfaceTool, a: int, b: int, c: int) -> void:
	batch.add_index(a)
	batch.add_index(b)
	batch.add_index(c)
