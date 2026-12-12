extends Node3D
# The three end courts share craft techniques, never geometry or clocks.
# All of the solids are beyond the arena. Only the original paving carries
# the inlay, under both the ordinary cast marks and the High Tide seams.
const ROCK := Color("#233247")
const SHALE := Color("#3d576d")
const DEEP := Color("#15243f")
const GLACIER := Color("#7799b6")
const PEARL := Color("#c1d9df")
const SILVER := Color("#98afb9")
const HONEY := Color("#c6ae7d")
const SKY := Color("#a3ceff")
const TEAL := Color("#5fdbce")
const GLOW := Color("#b5efec")
const U := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
enum { STONE, RIME, METAL, STAR, WHALE, BALEEN, EYE, SHARD, IMPRINT }
static var galleries := {}
var realm
var glaze:ShaderMaterial
var paving:ShaderMaterial
var moon:OmniLight3D
var chisel:SurfaceTool
var count:=0
var seed_stream:=RandomNumberGenerator.new()
var clock:=0.
var previous:=0.
var pulse:=0.
var age:=0.
var district:int

func install(game) -> void:
	if game.site not in [15,16,17]:return
	var stage:Node3D=game.world.stage
	if stage.has_node("FirmamentArt"):return
	realm=game
	district=game.site
	name="FirmamentArt"
	stage.add_child(self)
	_open_rear(stage)
	paving=ShaderMaterial.new()
	paving.shader=preload("res://code/firmament_art_paving.gdshader")
	paving.set_shader_parameter("slate",preload("res://art/slate.webp"))
	paving.set_shader_parameter("engraving",preload("res://art/etching.webp"))
	paving.set_shader_parameter("relief",preload("res://art/ossuary_limestone_normal.png"))
	paving.set_shader_parameter("site",district)
	var slab:=stage.get_node_or_null("Joint0/Joint1/Joint2") as MeshInstance3D
	if slab:slab.material_override=paving
	glaze=ShaderMaterial.new()
	glaze.shader=preload("res://code/firmament_art.gdshader")
	glaze.set_shader_parameter("slate",preload("res://art/slate.webp"))
	glaze.set_shader_parameter("film",preload("res://art/membrane.webp"))
	if not galleries.has(district):
		chisel=SurfaceTool.new()
		chisel.begin(Mesh.PRIMITIVE_TRIANGLES)
		seed_stream.seed=11771+district
		match district:
			15:_fracture()
			16:_sleep()
			17:_last_star()
		galleries[district]=chisel.commit()
		chisel=null
	var panel:=MeshInstance3D.new()
	panel.name=["SkybreakersInstrument","TheWhiteWake","TheClosingSky"][district-15]
	panel.mesh=galleries[district]
	panel.material_override=glaze
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.extra_cull_margin=.52
	panel.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(panel)
	moon=OmniLight3D.new()
	moon.position=[Vector3(-3.13,1.58,-5.88),Vector3(-1.28,1.47,-5.91),Vector3(-4.33,1.65,-5.93)][district-15]
	moon.light_color=[Color("#99aff9"),Color("#7fe3d2"),Color("#a3d8ff")][district-15]
	moon.light_volumetric_fog_energy=.19
	moon.omni_attenuation=1.44
	moon.omni_range=6.66
	moon.shadow_enabled=false
	add_child(moon)
	previous=realm.clock
	_process(0.)

func _open_rear(stage:Node3D) -> void:
	# Baked column capitals, ice teeth and lamp posts intersect this ledge.
	# Each cropped batch is local to this stage, leaving shared assets intact.
	for part:MultiMeshInstance3D in stage.find_children("*","MultiMeshInstance3D",true,false):
		if not part.has_meta("instance_buffer"):continue
		var src:=part.multimesh
		var data:PackedFloat32Array=part.get_meta("instance_buffer")
		var stride:=16 if src.use_colors else 12
		var kept:=PackedFloat32Array()
		var start:=0
		for i in range(0,data.size(),stride):
			if data[i+7]<.135 or data[i+11]>-5.74 or absf(data[i+3])>13.16:continue
			if start<i:kept.append_array(data.slice(start,i))
			start=i+stride
		if start==0:continue
		kept.append_array(data.slice(start))
		if kept.is_empty():
			part.hide()
			continue
		var local:=MultiMesh.new()
		local.transform_format=src.transform_format
		local.use_colors=src.use_colors
		local.mesh=src.mesh
		local.instance_count=kept.size()/stride
		local.buffer=kept
		local.custom_aabb=src.custom_aabb
		part.multimesh=local
	for light:OmniLight3D in stage.find_children("*","OmniLight3D",true,false):
		if light.position.z< -5.7:light.hide()

func _process(_dt:float) -> void:
	if not is_instance_valid(realm) or not moon:return
	var delta:=maxf(0.,realm.clock-previous)
	previous=realm.clock
	clock+=delta
	var exposed:=false
	var next:=0.
	if not realm.enemies.is_empty():
		var boss:Dictionary=realm.enemies.front()
		next=clampf(1.-boss.hp/maxf(1.,boss.max_hp),0.,1.)
		exposed=district==17 and boss.get("rime_open_until",0.)>realm.clock
	age=lerpf(age,next,1.-exp(-2.2*delta))
	pulse=lerpf(pulse,1. if exposed else .0,1.-exp(-5.*delta))
	moon.light_energy=2.82+.24*sin(clock*.82)+age*.54+1.57*pulse
	for finish:ShaderMaterial in [paving,glaze]:
		finish.set_shader_parameter("water_time",clock)
		finish.set_shader_parameter("phase",age)
	glaze.set_shader_parameter("echo",pulse)

func _v(p:Vector3,n:Vector3,tint:Color,kind:int,seed:=.0) -> void:
	chisel.set_color(tint.srgb_to_linear())
	chisel.set_normal(n)
	chisel.set_uv2(Vector2(kind,seed))
	chisel.add_vertex(p)
	count+=1

func _link(n:int) -> void:
	var start:=count-2*n
	for j in n:
		var a:=start+j
		var b:=start+((j+1)%n)
		chisel.add_index(a)
		chisel.add_index(a+n)
		chisel.add_index(b)
		chisel.add_index(b)
		chisel.add_index(a+n)
		chisel.add_index(b+n)

func _spline(path:PackedVector3Array,a:float,b:float,tint:Color,kind:int,bulge:=0.,sides:=6,depth:=1.,seed:=.0) -> void:
	var guide:=F
	for i in path.size():
		var t:=float(i)/(path.size()-1)
		var heading:=path[maxi(i-1,0)].direction_to(path[mini(i+1,path.size()-1)])
		if absf(heading.dot(guide))>.97:guide=R if absf(heading.x)<.7 else U
		var u:=heading.cross(guide).normalized()
		guide=u.cross(heading)
		var radius:=lerpf(a,b,t)+bulge*sin(t*PI)
		for j in sides:
			var angle:=j*TAU/sides
			var offset:=u*cos(angle)+guide*depth*sin(angle)
			var n:Vector3=(u*cos(angle)+guide*sin(angle)/depth).normalized()
			_v(path[i]+offset*radius,n,tint,kind,seed)
		if i:_link(sides)

func _sweep(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r0:float,r1:float,tint:Color,kind:int,bulge:=0.,depth:=1.,steps:=12) -> void:
	var path:=PackedVector3Array()
	for i in steps+1:path.append(a.bezier_interpolate(b,c,d,float(i)/steps))
	_spline(path,r0,r1,tint,kind,bulge,7,depth)

func _arc(at:Vector3,u:Vector3,v:Vector3,gauge:float,tint:Color,kind:int,start:=0.,stop:=TAU) -> void:
	var path:=PackedVector3Array()
	var steps:=maxi(8,ceili(72.*(stop-start)/TAU))
	for i in steps+1:
		var theta:=lerpf(start,stop,float(i)/steps)
		path.append(at+u*cos(theta)+v*sin(theta))
	_spline(path,gauge,gauge,tint,kind)

func _bead(at:Vector3,radius:float,tint:Color,kind:int,seed:=.0,stretch:=1.) -> void:
	var sides:=10 if radius>.12 else 6
	var bands:=sides/2
	for i in bands+1:
		var angle:=lerpf(-1.563,1.563,float(i)/bands)
		for j in sides:
			var a:=TAU*j/sides
			var n:=Vector3(sin(a)*cos(angle),sin(angle),cos(a)*cos(angle))
			_v(at+n*Vector3(1.,stretch,1.)*radius,n,tint,kind,seed)
		if i:_link(sides)

func _star(at:Vector3,radius:float,tint:Color,seed:float) -> void:
	_bead(at,radius*.32,tint,STAR,seed)
	for i in 8:
		var a:=i*PI*.25
		var axis:Vector3=R*cos(a)+U*sin(a)
		var length:float=[1.,.52,1.6,.6][i%4]
		var tip:=at+axis*radius*length
		_spline(PackedVector3Array([at,tip]),radius*.172,.003,tint,STAR,0.,4,.58,seed)

func _needle(a:Vector3,b:Vector3,width:float,tint:Color,kind:int,seed:=.0) -> void:
	var axis:=a.direction_to(b)
	var x:=axis.cross(F).normalized()
	var y:=x.cross(axis)
	for r:Vector2 in [Vector2(0.,.019),Vector2(.23,.89),Vector2(.42,1.),Vector2(.96,.105),Vector2(1.,.003)]:
		for i in 5:
			var theta:=seed+i*TAU/5.
			var n:=x*cos(theta)+y*sin(theta)
			var pos:=a.lerp(b,r.x)+width*r.y*n
			_v(pos,n,tint.darkened(.21*(i%3)),kind,seed)
		if r.x>0.:_link(5)

func _skein(at:Vector3,s:float,height:float,n:int) -> void:
	for i in n:
		var t:=float(i)/n
		var p:=at+Vector3(s*i*.53,-1.13,-.39*sin(t*PI))
		var tall:=height*(.75+.16*cos(t*PI*3.))+.67*sin(i*1.72)
		var tip:=p+Vector3(s*(.55+1.65*t),tall+.72,-.62)
		_needle(p,tip,.61+.17*sin(i*2.7),ROCK if i%2 else SHALE,STONE,i*.17)
		_needle(p+F*.43,tip+F*.2,.184,_ice_tint(i),RIME,i*.39)

func _ice_tint(i:int) -> Color:
	return GLACIER if i%3 else PEARL

# Caelis's astrolabe still carries a working quarter of its angular scale.
# The other segments have separated and their silver pointers hang loose.
func _fracture() -> void:
	var heart:=Vector3(-8.66,1.19,-6.83)
	var u:=Vector3(3.84,.53,.19)
	var v:=Vector3(-.25,2.38,-.88)
	_skein(Vector3(-14.35,0.,-7.32),-1.,4.46,5)
	_skein(Vector3(-1.41,0.,-7.37),1.,4.8,22)
	for span:Vector2 in [Vector2(-2.87,-1.84),Vector2(-1.68,-.52),Vector2(-.34,.83),Vector2(1.34,2.08),Vector2(2.48,3.19)]:
		var step:=Vector3(.32*sin(4.*span.x),.24*cos(7.*span.x),.13*sin(3.*span.y))
		var at:=heart+step
		_arc(at,u,v,.219,DEEP,STONE,span.x,span.y)
		_arc(at+F*.187,u*1.029,v*1.029,.056,HONEY,METAL,span.x,span.y)
		_arc(at+F*.198,u*.958,v*.958,.031,GLOW,STAR,span.x,span.y)
		var total:=ceili((span.y-span.x)*14.)
		for i in total:
			var a:=lerpf(span.x,span.y,(i+.5)/total)
			var radial:=u*cos(a)+v*sin(a)
			var start:=at+radial*.849+F*.13
			var end:=at+radial*1.046+F*.16
			_spline(PackedVector3Array([start.lerp(end,.13 if i%4==0 else .48),end]),.024,.042,SILVER,METAL)
			if i%4==0:_bead(start,.083,SKY,STAR,a)
	_arc(heart,Vector3(2.98,.82,.22),Vector3(-.24,1.49,-.65),.058,SILVER,METAL,-.25,4.76)
	_arc(heart,Vector3(2.51,-.94,.04),Vector3(.25,1.84,.58),.092,HONEY,METAL,-2.62,.94)
	_arc(heart+F*.08,R*.71,U*.71,.091,GLACIER,RIME,.82,5.17)
	_star(heart+F*.36,.42,GLOW,.43)
	for side:float in [-1.,1.]:
		var shoulder:=Vector3(heart.x+5.88*side,-.45,-7.88)
		_sweep(shoulder,shoulder+U*2.7,shoulder+Vector3(side*3.1,2.7,.44),shoulder+Vector3(2.7*side,6.53,0),.64,.031,SHALE,STONE,.04,1.11)
		for j in 8:
			var root:=shoulder+Vector3(side*(.46+j*.61),4.98+.66*sin(j*2.28),.41)
			var tip:=root-U*(3.74+.83*cos(j*2.83))
			_spline(PackedVector3Array([root,tip]),.017,.009,SILVER,METAL)
			_star(tip,.13+.06*(j%3),SKY if j%2==0 else TEAL,j*.31)
	for i in 38:
		var p:=Vector3(seed_stream.randf_range(-11.4,6.92),seed_stream.randf_range(.27,5.28),seed_stream.randf_range(-8.68,-6.83))
		var d:=Vector3(-.23+.72*sin(i*7.),.3+.86*seed_stream.randf(),-.16)
		_needle(p,p+d,.078+.172*seed_stream.randf(),GLACIER if i%2 else PEARL,SHARD,.19*i)

# The White Wake. Each section gives x, center height, half-depth and
# half-height. A flat snout, a deep pleated throat and broad flukes keep
# a whale's proportions even when only the lower edge of the sky is visible.
func _whale() -> void:
	var at:=Vector3(-.14,1.43,-7.73)
	var shape:=[Vector4(-5.06,.38,.04,.05),Vector4(-4.72,.29,.21,.17),
		Vector4(-4.03,.22,.24,.209),Vector4(-3.36,.147,.31,.29),Vector4(-2.31,.1,.49,.42),
		Vector4(-1.47,.077,.63,.572),Vector4(-.44,.09,.727,.708),Vector4(.38,.057,.787,.81),
		Vector4(1.08,-.06,.826,.852),Vector4(1.77,-.155,.824,.856),Vector4(2.64,-.25,.737,.712),
		Vector4(3.36,-.241,.582,.591),Vector4(4.09,-.195,.394,.439),Vector4(4.53,-.196,.237,.317),
		Vector4(4.78,-.18,.084,.144),Vector4(4.859,-.15,.011,.019)]
	# Follow the taper at the lip and tail stock. Radial normals alone
	# left a flat stripe of sky along the full length of the animal.
	const RINGS:=46
	const SIDES:=64
	var lines:Array[Vector4]=[]
	for i in RINGS:
		var k:=mini(i/3,shape.size()-2)
		var p:Vector4=shape[k]
		lines.append(p.cubic_interpolate(shape[k+1],shape[maxi(0,k-1)],shape[mini(k+2,shape.size()-1)],i/3.-k))
	for index in RINGS:
		var row:=lines[index]
		var slope:=lines[mini(index+1,RINGS-1)]-lines[maxi(index-1,0)]
		for j in SIDES:
			var a:=TAU*j/SIDES
			var throat:=smoothstep(.85,2.1,row.x)*(1.-smoothstep(3.92,4.52,row.x))*smoothstep(.02,.38,-cos(a))
			var fold:=.012*throat*sin(a*22.+row.x*.87)
			var axis:=Vector3(slope.x,slope.y+slope.w*cos(a),slope.z*sin(a))
			var n:=Vector3(.0,-row.w*sin(a),row.z*cos(a)).cross(axis).normalized()
			var pos:=at+Vector3(row.x,row.y+row.w*cos(a),row.z*sin(a))+n*fold
			var tint:=Color("#233e5d").lerp(Color("#6d929f"),smoothstep(-.05,.68,-n.y))
			_v(pos,n,tint,WHALE)
		if index>0:_link(SIDES)
	for s:float in [-1.,1.]:
		# Crescent fluke, not a vertical fish tail. Bank the far lobe
		# above the waterline and carry the scallop back into the spine.
		var tail:=at+Vector3(-4.93,.36,.0)
		var tip:=tail+Vector3(-1.27,.68*s,1.11*s)
		_sweep(tail,tail+Vector3(-.03,.45*s,.67*s),tip+Vector3(.42,-.01,.04*s),tip,.102,.017,Color("#4e90ae"),WHALE,.316,.48)
		_sweep(tail+U*.082,tail+Vector3(.11,.51*s,.65*s),tip+Vector3(.39,.04,.02*s),tip,.045,.009,TEAL,BALEEN)
		var shoulder:=at+Vector3(1.09,-.43,s*.59)
		var hand:=at+Vector3(-1.12,-.91+.49*s,s*1.47)
		_sweep(shoulder,shoulder+Vector3(-.72,-.52,.46*s),hand+Vector3(.49,-.25,.08*s),hand,.22,.024,Color("#4f90ad"),WHALE,.146,.35)
		_sweep(shoulder+F*.128*s,shoulder+Vector3(-.67,-.63,.65*s),hand+Vector3(.42,-.26,.06*s),hand,.052,.009,GLOW,BALEEN)
		_sweep(at+Vector3(2.14,-.27,.816*s),at+Vector3(2.58,-.34,.789*s),
			at+Vector3(4.35,-.112,.41*s),at+Vector3(4.83,-.17,.051*s),.051,.023,DEEP,WHALE)
		for rib in 6:
			var f:=rib/5.
			_sweep(at+Vector3(2.04-f*.31,-.34-f*.42,s*(.812-.26*f)),
				at+Vector3(2.84,-.35-f*.44,s*(.767-.43*f)),
				at+Vector3(4.27,-.264-f*.23,s*(.408-.288*f)),
				at+Vector3(4.69,-.221-.136*f,s*(.16-.11*f)),.013,.007,PEARL,BALEEN)
		var eye:=at+Vector3(2.07,-.146,.812*s)
		_bead(eye,.107,DEEP,WHALE,.0,.78)
		_bead(eye+F*.087*s,.051,TEAL,EYE,.0,.71)
		_bead(eye+F*.111*s,.032,DEEP,WHALE)
		_sweep(eye+Vector3(-.25,.04,.05*s),eye+Vector3(-.047,.082,.14*s),
			eye+Vector3(.108,.047,.09*s),eye+Vector3(.32,-.027,-.03*s),.024,.012,ROCK,WHALE,.025)
	var back:=at+Vector3(-1.59,.48,0.)
	_sweep(back+R*.42,back+U*.18,back+Vector3(-.12,.47,0.),back+Vector3(-.64,.53,.0),.23,.017,SILVER,WHALE,.032,.42)
	for i in 42:
		var x:=seed_stream.randf_range(-2.8,1.72)
		var depth:=.82-.119*maxf(0.,1.1-x)
		var y:=seed_stream.randf_range(.07,.38)*depth
		var point:=at+Vector3(x,y,depth*.987+.03)
		_bead(point,.009+seed_stream.randf()*.018,SILVER,EYE,.83)

func _sleep() -> void:
	_skein(Vector3(-7.12,0.,-7.81),-1.,5.42,16)
	_skein(Vector3(5.68,0.,-7.85),1.,4.67,10)
	_whale()
	for i in 19:
		var at:=Vector3(-12.4+i*1.044,-1.33,-9.6+.23*cos(i*3.09))
		var tip:=at+Vector3(.71*sin(i*1.47),3.7+1.32*cos(i*1.14),-.13)
		_needle(at,tip,.92,GLACIER.darkened(.41+.31*sin(.47*i)),RIME,i*.12)
	for i in 45:
		var p:=Vector3(seed_stream.randf_range(-11.,3.1),seed_stream.randf_range(.42,3.76),seed_stream.randf_range(-9.05,-6.15))
		_bead(p,seed_stream.randf_range(.012,.046),GLOW,STAR,i*.013,1.58)
	for s:float in [-1.,1.]:
		for i in 6:
			var root:=Vector3(-.14+s*(2.4+i*1.06),-.48,-9.77)
			var end:=Vector3(-.14+s*(1.+i*.67),3.84+.51*i,-10.51)
			_sweep(root,root+Vector3(s*1.15,3.1,.12),end+Vector3(s*1.71,-.61,.71),end,.22,.024,PEARL,RIME,.09,.87)
	_fluke_cast()

# On the east bank a calving sheet of black ice bears the negative of
# a split fluke. The leading lip is deeply pressed in, the thin trailing
# edge is chipped through to the water. Use a single indexed surface.
func _fluke_cast() -> void:
	const WIDTH:=89
	const ROWS:=19
	# Keep the cleft below the sweep of the enlarged wyrm's right sail.
	const DRIFT:=Vector3(.0,-.8,-2.)
	var origin:=count
	var points:=PackedVector3Array()
	var colors:=PackedColorArray()
	var cracks:=PackedFloat32Array()
	var border:=PackedInt32Array()
	for i in WIDTH:
		var u:=i/44.-1.
		var z:=8.25+u*7.7
		var r:=absf(u)*1.32
		var s:=minf(r,1.)
		var cut:=.048*sin(67.*u)+.082*sin(28.*u+.23)
		var root:=5.22-.94*u+.65*s*s+.32*s*s*s+cut*.29
		var low:=root-.38-1.6*pow(1.-s,2.35)-.79*sin(PI*s)+.21*s
		var high:=maxf(low+.24,root+.16+.63*sin(s*PI)+.37*smoothstep(.0,.11,s)-.62*s*s+cut)
		var cap:=maxf(high+1.06,9.3-3.1*absf(u+.1)+.46*sin(13.*u)+.29*sin(33.*u)+cut*1.8)
		var imprint:=1.-smoothstep(.86,1.04,r)
		var vein:=imprint*smoothstep(-.05,.13,u)*(1.-smoothstep(.55,.74,u))
		var lip:=.035+.08*imprint
		var extent:=high-low
		var base:=28.8-1.84*u+absf(u-.12)*.97+.052*sin(11.*u)
		# y, depth, fractured edge, ice opened onto green water
		var course:=[Vector4(-2.,-.3,0.,0.),Vector4(low-1.16,-.21,.06,0.),
			Vector4(low-.55,-.08,.12,0.),Vector4(low-.21,-.06,.22,0.),
			Vector4(low-lip,-.14,.36,0.),Vector4(low,.0,.51,0.),
			Vector4(low+extent*.074,.39,.09,0.),Vector4(low+extent*.19,.68,.0,0.),
			Vector4(low+extent*.34,.71,.12,0.),Vector4(low+extent*.47,.52,.025,0.),
			Vector4(low+extent*.62,.44,.17,0.),Vector4(low+extent*.78,.43,.06,0.),
			Vector4(low+extent*.89,.35,.08,0.),Vector4(high-.02,.21,.12,vein*.32),
			Vector4(high,-.035,.85,vein),Vector4(high+lip,-.119,.61,vein*.35),
			Vector4(high+.34,.0,.19,0.),Vector4(lerpf(high,cap,.66),-.12,.17,0.),Vector4(cap,.2,.39,0.)]
		for band:Vector4 in course:
			var y:=band.x
			var scar:=absf(u-.59+.061*y+.014*sin(7.*y+3.*u))
			var split:=smoothstep(.0,.055,scar)
			var salt:=clampf(band.z*imprint*(1.+cut*3.2)*split,.0,.81)
			var chip:=.23*(1.-split)+.1*absf(sin(1.7*y+5.*u))+.044*sin(7.7*y+18.*u)
			var x:=base+.19*y+chip+band.y*imprint
			points.append(Vector3(x,y,z+.08*y)+DRIFT)
			colors.append(DEEP.lerp(SHALE,.22+.22*sin(y*.73+u*1.7)).lerp(PEARL,salt))
			cracks.append(band.w*split*(.83+.17*sin(37.*u)))
	for i in WIDTH:
		for j in ROWS:
			var k:=i*ROWS+j
			var along:=points[k+(ROWS if i<WIDTH-1 else 0)]-points[k-(ROWS if i>0 else 0)]
			var rise:=points[k+int(j<ROWS-1)]-points[k-int(j>0)]
			_v(points[k],along.cross(rise).normalized(),colors[k],IMPRINT,cracks[k])
			if i==0 or j==0:continue
			var p:=origin+k
			for index in [p-ROWS-1,p-ROWS,p-1,p-1,p-ROWS,p]:chisel.add_index(index)
	# Turn the jagged rim back into the mass of ice on the far side.
	for j in ROWS:border.append(j)
	for i in range(1,WIDTH):border.append(i*ROWS+ROWS-1)
	for j in range(ROWS-2,-1,-1):border.append((WIDTH-1)*ROWS+j)
	for i in range(WIDTH-2,-1,-1):border.append(i*ROWS)
	for i in range(1,border.size()):
		var a:=points[border[i-1]]
		var b:=points[border[i]]
		var c:=Vector3(34.,-2.,8.05)+DRIFT
		var n:=(b-a).cross(c-a).normalized()
		_v(a,n,SHALE,STONE)
		_v(c,n,DEEP,STONE)
		_v(b,n,ROCK,STONE)
		for index in [count-3,count-2,count-1]:chisel.add_index(index)
	# Air caught as the fluke pulled free. Only along the broken side.
	for i in range(53,76,2):
		var edge:=points[i*ROWS+15]
		var size:=seed_stream.randf_range(.032,.086)
		_bead(edge-R*.054,size,GLACIER,IMPRINT,.32,1.27)
		if i%3==0:_bead(edge+Vector3(-.046,.145,.072),size*.52,PEARL,IMPRINT,.09)

func _last_star() -> void:
	var seed:=Vector3(-8.82,1.33,-6.36)
	_skein(Vector3(-14.72,0.,-7.31),-1.,5.91,6)
	_skein(Vector3(-1.46,0.,-7.75),1.,6.46,22)
	# Tilt the observatory forwards. Both broken uprights catch a sliver
	# of the star's light even when the main dome reaches above the camera.
	_arc(seed-F*.62,Vector3(5.43,.0,.0),Vector3(0.,4.58,-1.18),.243,ROCK,STONE,-.22,PI+.31)
	_arc(seed-F*.5,R*5.21,Vector3(.0,4.38,-1.02),.064,SILVER,METAL,-.18,PI+.28)
	for s:float in [-1.,1.]:
		for j in 7:
			var h:=1.03+j*.51
			var root:=seed+Vector3(s*(1.59+.664*j),-2.27,-.39-.22*j)
			var cap:=seed+Vector3(s*(1.23+.34*j),h,-.78-.14*j)
			var p:=root+Vector3(-s*.37,1.42,.51)
			var q:=cap+Vector3(s*1.68,-.66,-.18)
			_sweep(root,p,q,cap,.28,.043,SHALE,STONE,.164,.77)
			_sweep(root+F*.24,p+F*.38,q+F*.34,cap+F*.06,.047,.012,PEARL,RIME,.04)
			if j%2==1:_bead(cap,.15,GLACIER,RIME,.0,1.67)
		var prime:=seed+Vector3(s*7.7,-1.61,-.87)
		_sweep(prime,prime+U*4.74,prime+Vector3(s*4.1,3.8,-1.),prime+Vector3(s*3.,9.4,-1.),.92,.025,GLACIER,RIME,.08,1.07,18)
		_sweep(seed+Vector3(s*1.71,2.19,-.32),seed+Vector3(1.24*s,1.27,.1),
			seed+Vector3(2.21*s,-.388,.0),seed+Vector3(s*.31,-1.29,-.19),.14,.017,PEARL,RIME)
	_arc(seed-F*.188,R*1.19,U*1.19,.049,PEARL,RIME,-2.28,.97)
	_arc(seed-F*.188,R*1.19,U*1.19,.049,PEARL,RIME,1.22,3.72)
	_arc(seed-F*.26,R*1.86,Vector3(0.,.37,-.43),.053,GLACIER,METAL)
	_arc(seed-F*.12,R*.55,U*.55,.017,SKY,STAR,.38,5.67)
	_star(seed,.53,GLOW,.61)
	for i in 13:
		var a:=TAU*i/13.
		var u:=R*cos(a)+U*sin(a)
		var tip:=seed+u*(1.1 if i%3==0 else .948)
		_needle(seed+u*.779,tip,.043,PEARL,RIME,i*.23)
	for i in 14:
		var j:=float(i)
		var edge:=seed+Vector3(sin(1.66*j)*7.94,.26+.93*cos(2.74*j)+.159*j,-1.21-.88*sin(j*1.7))
		var prev:=edge
		for k in 4:
			var next:=prev+Vector3(.44+.37*sin(j*.7+k),.69*cos(j*1.21+k),-.127)
			_spline(PackedVector3Array([prev,next]),.010,.012,GLACIER,METAL,0.,4)
			_bead(next,.045,SILVER,RIME)
			prev=next
