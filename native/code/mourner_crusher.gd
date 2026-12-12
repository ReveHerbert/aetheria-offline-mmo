extends RefCounted

# The blunt ends meet at the baked dactyl's resting rotation. Its hinge opens
# outward through another 0.60 radians when the Mourner lifts the crusher.
const FIXED_TIP := Vector3(.112,.064,1.316)
const MOVING_TIP := Vector3(-.101,-.035,.822)
static var manus_mesh: ArrayMesh
static var dactyl_mesh: ArrayMesh
static var cuticle: ShaderMaterial

static func install(figure: Node3D) -> Dictionary:
	var hinge := figure.find_child("Joint20",true,false) as Node3D
	var palm := hinge.get_node("Joint23") as MeshInstance3D
	var tooth := hinge.get_node("Joint21/Joint22") as MeshInstance3D
	if manus_mesh == null:
		cuticle = material()
		manus_mesh = sculpt_manus()
		dactyl_mesh = sculpt_dactyl()
	palm.mesh = manus_mesh
	tooth.mesh = dactyl_mesh
	var tip := tooth.get_node_or_null("CrusherTip") as Marker3D
	if tip == null:
		tip = Marker3D.new()
		tip.name = "CrusherTip"
		tooth.add_child(tip)
	tip.position = MOVING_TIP
	return {"palm":palm,"tooth":tooth,"tip":tip}

static func material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D hide_grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 shell_pos;
void vertex(){ shell_pos = VERTEX; }
void fragment(){
	vec2 p = shell_pos.xz + shell_pos.y*vec2(.31,-.42);
	float grain = smoothstep(.08,.38, texture(hide_grain,p*1.9).g);
	float fleck = smoothstep(.33,.64, texture(limestone,p*1.5+vec2(.11,.34)).r);
	float course = shell_pos.z*5.4 + shell_pos.y*.68 + shell_pos.x*.43 + grain*.14;
	float aa = clamp(fwidth(course),.015,.20);
	float suture = 1.0-smoothstep(.04,.10+aa,abs(fract(course)-.36));
	float lip = 1.0-smoothstep(.02,.08+aa,abs(fract(course)-.49));
	vec3 hide = mix(vec3(.105,.108,.103),vec3(.236,.224,.193),.53*grain+.36*fleck);
	hide = mix(hide,vec3(.185,.222,.229),COLOR.g*(.38+.25*grain));
	hide *= 1.0-.27*suture*(1.0-COLOR.r);
	hide += vec3(.031,.029,.022)*lip*(.4+COLOR.g);
	vec3 worn = mix(vec3(.28,.267,.233),vec3(.53,.515,.44),.30+.42*grain+.23*fleck);
	vec3 pigment = mix(hide,worn,COLOR.r);
	ALBEDO = OUTPUT_IS_SRGB ? pigment : pow(pigment,vec3(1.62));
	ROUGHNESS = clamp(.72+.12*suture+.08*fleck-.09*COLOR.g+.05*COLOR.r,.61,.92);
	SPECULAR = mix(.23,.13,COLOR.r);
	METALLIC = 0.0;
}
"""
	var skin := ShaderMaterial.new()
	skin.shader = shader
	skin.set_shader_parameter("hide_grain",preload("res://art/bell_chitin.png"))
	skin.set_shader_parameter("limestone",preload("res://art/slate.webp"))
	return skin

# Each transverse section carries its own local center, width, thickness
# and amount of exposed limestone. The narrowing outer wall continues into
# the fixed finger, so the bearing surface and its hook share a silhouette.
static func sculpt_manus() -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(cuticle)
	var offset := loft(batch,0,[
		[Vector3(.012,.008,-.064),.109,.088,.00],
		[Vector3(-.038,.017,.025),.162,.126,.01],
		[Vector3(-.121,.064,.148),.282,.215,.01],
		[Vector3(-.193,.106,.284),.371,.277,.02],
		[Vector3(-.201,.123,.414),.416,.306,.02],
		[Vector3(-.177,.120,.535),.389,.283,.03],
		[Vector3(-.134,.099,.647),.283,.220,.04],
		[Vector3(-.159,.073,.751),.198,.160,.06],
		[Vector3(-.210,.047,.876),.136,.119,.10],
		[Vector3(-.203,.023,1.012),.112,.101,.12],
		[Vector3(-.161,.026,1.132),.091,.084,.13],
		[Vector3(-.091,.040,1.221),.070,.064,.20],
		[Vector3(.013,.052,1.278),.050,.047,.30],
		[FIXED_TIP,.025,.032,.47]],20,.28,false)
	# A broad dorsal keel and two low flanking creases break the old smooth
	# knuckle. Each crest emerges from the parent shell at either end.
	offset = loft(batch,offset,[
		[Vector3(-.132,.203,.141),.032,.023,.02],
		[Vector3(-.209,.346,.263),.090,.061,.03],
		[Vector3(-.249,.435,.387),.112,.050,.05],
		[Vector3(-.216,.411,.508),.097,.047,.06],
		[Vector3(-.180,.328,.623),.073,.041,.08],
		[Vector3(-.183,.221,.728),.025,.021,.11]],10,.80,false)
	offset = loft(batch,offset,[
		[Vector3(-.321,.205,.226),.021,.021,.02],
		[Vector3(-.489,.298,.352),.047,.042,.03],
		[Vector3(-.515,.292,.452),.052,.049,.10],
		[Vector3(-.470,.265,.548),.042,.037,.12],
		[Vector3(-.353,.197,.656),.019,.015,.08]],9,.61,false)
	offset = loft(batch,offset,[
		[Vector3(.046,.264,.295),.017,.015,.02],
		[Vector3(.075,.337,.387),.041,.033,.05],
		[Vector3(.074,.312,.494),.036,.028,.09],
		[Vector3(.040,.243,.604),.018,.017,.10]],9,.52,false)
	# Three molar tubercles take the load before the tips meet. The broadest
	# molar lies nearest the closing muscles, the distal one is chipped.
	for spec in [[Vector3(-.142,.092,.777),.109,.153],[Vector3(-.161,.072,.939),.095,.158],[Vector3(-.117,.067,1.091),.066,.118]]:
		offset = molar(batch,offset,spec[0],spec[1],spec[2],1.)
	return batch.commit()

static func sculpt_dactyl() -> ArrayMesh:
	var batch := SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	batch.set_material(cuticle)
	var offset := loft(batch,0,[
		[Vector3(-.010,-.014,-.055),.119,.115,.01],
		[Vector3(.057,.044,.040),.160,.153,.01],
		[Vector3(.131,.091,.143),.198,.178,.04],
		[Vector3(.198,.112,.261),.191,.160,.06],
		[Vector3(.236,.113,.391),.154,.128,.09],
		[Vector3(.221,.097,.518),.130,.117,.13],
		[Vector3(.166,.072,.626),.111,.095,.16],
		[Vector3(.094,.035,.711),.083,.076,.24],
		[Vector3(.052,.016,.745),.058,.061,.38],
		[Vector3(-.015,-.006,.782),.066,.053,.46],
		[Vector3(-.071,-.030,.808),.043,.038,.66],
		[MOVING_TIP,.022,.028,.87]],16,.43,true)
	# A broken ridge runs along the more exposed outer surface of the finger.
	offset = loft(batch,offset,[
		[Vector3(.101,.214,.127),.021,.025,.10],
		[Vector3(.195,.270,.225),.064,.038,.12],
		[Vector3(.238,.260,.339),.079,.034,.15],
		[Vector3(.251,.231,.440),.072,.043,.19],
		[Vector3(.246,.199,.522),.036,.034,.32],
		[Vector3(.182,.150,.629),.018,.010,.20]],9,.84,false)
	for spec in [[Vector3(.128,.065,.258),.094,.139],[Vector3(.149,.067,.407),.081,.146],[Vector3(.116,.053,.546),.065,.124]]:
		offset = molar(batch,offset,spec[0],spec[1],spec[2],-1.)
	return batch.commit()

static func molar(batch: SurfaceTool, offset: int, base: Vector3, radius: float, reach: float, side: float) -> int:
	var inward := Vector3(side,.06,.22)*reach
	return loft(batch,offset,[
		[base-inward*.13,radius*.92,radius*.96,.16],
		[base+inward*.17,radius,radius*.94,.22],
		[base+inward*.66,radius*.83,radius*.72,.45],
		[base+inward,radius*.44,radius*.54,.76]],9,.25,true)

static func loft(batch: SurfaceTool, start: int, sections: Array, sides: int, ridge: float, chipped: bool) -> int:
	var rings: Array[PackedVector3Array] = []
	for i in sections.size():
		var station: Array = sections[i]
		var center: Vector3 = station[0]
		var previous: Vector3 = sections[maxi(0,i-1)][0]
		var next: Vector3 = sections[mini(i+1,sections.size()-1)][0]
		var tangent := previous.direction_to(next)
		var across := Vector3.UP.cross(tangent).normalized()
		var dorsal := tangent.cross(across)
		var ring := PackedVector3Array()
		for j in sides:
			var angle := TAU*j/sides
			var relief := 1.+.037*cos(angle*3.+.24*i)+.029*cos(angle*5.-.1*i)
			if chipped and i == sections.size()-3 and j >= sides/2 and j <= sides/2+2:
				relief -= .24
			var x := cos(angle)
			var y := sin(angle)
			ring.append(center+(across*x*float(station[1])+dorsal*y*float(station[2]))*relief)
		rings.append(ring)
	for i in rings.size():
		for j in sides:
			var around := rings[i][(j+1)%sides]-rings[i][posmod(j-1,sides)]
			var along := rings[mini(i+1,rings.size()-1)][j]-rings[maxi(0,i-1)][j]
			var normal := around.cross(along).normalized()
			batch.set_normal(normal)
			batch.set_color(Color(float(sections[i][3]),ridge*maxf(.1,normal.y),0.))
			batch.add_vertex(rings[i][j])
			if i == 0: continue
			var a := start+(i-1)*sides+j
			var b := start+(i-1)*sides+(j+1)%sides
			tri(batch,a,a+sides,b)
			tri(batch,b,a+sides,b+sides)
	var end := start+(sections.size()-1)*sides
	# Flat fracture planes at the ends need their own normals. The angular
	# shoulder of a blunted molar is visible even at normal combat distance.
	var cap := end+sides
	for top in 2:
		var section := sections.size()-1 if top else 0
		var adjacent := section-1 if top else 1
		var inward: Vector3 = sections[adjacent][0]
		var center: Vector3 = sections[section][0]
		var normal := inward.direction_to(center)
		for j in sides:
			batch.set_normal(normal)
			batch.set_color(Color(float(sections[section][3]),ridge,0.))
			batch.add_vertex(rings[section][j])
		for j in range(1,sides-1):
			if top: tri(batch,cap,cap+j+1,cap+j)
			else: tri(batch,cap,cap+j,cap+j+1)
		cap += sides
	return cap

static func tri(batch: SurfaceTool, a: int, b: int, c: int) -> void:
	batch.add_index(a)
	batch.add_index(b)
	batch.add_index(c)
