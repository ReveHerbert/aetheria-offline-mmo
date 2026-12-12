extends Node3D

# Frost Pilgrimage. The wizard stands on a detached shelf of clear ice.
# The rock, hanging ice and snow share one cached draw surface. Everything
# uses local coordinates so the host can move the entire world.
static var _shelf_cache:ArrayMesh
var _v:=PackedVector3Array()
var _n:=PackedVector3Array()
var _pigment:=PackedColorArray()
var _tag:=PackedVector2Array()
var _rng:=RandomNumberGenerator.new()

func _ready() -> void:
	if _shelf_cache==null:
		_rng.seed=6194205
		_table()
		_gulf()
		_massifs()
		_vaults()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=_v
		data[Mesh.ARRAY_NORMAL]=_n
		data[Mesh.ARRAY_COLOR]=_pigment
		data[Mesh.ARRAY_TEX_UV2]=_tag
		var shader:=Shader.new()
		shader.code=_ICE
		var stone:=ShaderMaterial.new()
		stone.shader=shader
		stone.set_shader_parameter("bedding",preload("res://art/slate.webp"))
		stone.set_shader_parameter("rime",preload("res://art/ossuary_limestone.webp"))
		stone.set_shader_parameter("wear",preload("res://art/ossuary_limestone_normal.png"))
		stone.set_shader_parameter("flaws",_crackle())
		_shelf_cache=ArrayMesh.new()
		_shelf_cache.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		_shelf_cache.surface_set_material(0,stone)
		_v.clear()
		_n.clear()
		_pigment.clear()
		_tag.clear()
	var coast:=MeshInstance3D.new()
	coast.name="CalvingFront"
	coast.mesh=_shelf_cache
	add_child(coast)
	_veil()

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,kind:int=0) -> void:
	var normal:=(b-a).cross(c-a)
	if normal.length_squared()<.00000000001:return
	normal=normal.normalized()
	if kind==4:normal=Vector3.UP
	var label:=Vector2(float(kind),0.)
	for v:Vector3 in [a,b,c]:
		_v.append(v)
		_n.append(normal)
		_pigment.append(col)
		_tag.append(label)

func _sheet(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,kind:int=0) -> void:
	_tri(a,b,c,col,kind)
	_tri(a,c,d,col,kind)

func _bearing(a:float) -> Vector3:
	return Vector3(sin(a),0.,-cos(a))

func _table() -> void:
	var count:=192
	var rims:=PackedVector3Array()
	for i in count:
		var a:=TAU*i/count
		var r:=13.86+.44*cos(3.*a-.3)+.29*sin(7.*a)+.24*cos(11.*a)+.133*sin(39.*a)+_rng.randf_range(-.14,.14)
		rims.append(_bearing(a)*r)
	for i in count:
		var a:=rims[i]
		var b:=rims[(i+1)%count]
		_tri(Vector3.ZERO,b,a,Color("#6c96af"),4)
		var lower_a:=a*1.019-Vector3.UP*.174
		var lower_b:=b*1.019-Vector3.UP*.174
		_sheet(a,b,lower_b,lower_a,Color("#b7d2dc"),2)
		var toe_a:=a*.896-Vector3.UP*18.
		var toe_b:=b*.896-Vector3.UP*18.
		_sheet(lower_a,lower_b,toe_b,toe_a,Color("#103957"),0)
		if i%2==0:
			# Strata broken by the ice fall expose slices of old blue ice.
			var p:=a.lerp(b,.35)-Vector3.UP*_rng.randf_range(.27,.96)
			_flake(p,a.normalized(),_rng.randf_range(.29,.83),_rng.randf_range(1.9,6.1),-.93,Color("#4688a3"))
		if i%5==1:
			var p:=a.lerp(b,.35)*.99
			if p.length()>12.61:
				_flake(p-Vector3.UP*.036,a.normalized(),.24,.156,.086,Color("#99bcca"))

# Compressed ice breaks along oblique bedding planes. The seed belongs to
# the outcrop, so adjacent facets meet even as the ice changes thickness.
func _flake(p:Vector3,d:Vector3,w:float,h:float,lean:float,tone:Color) -> void:
	var side:=Vector3(-d.z,0.,d.x)
	var axis:=d*lean+Vector3.UP*h
	if lean<0.:axis.y=-h
	var seed:=p.x*3.71+p.z*.89+p.y*1.41
	var skew:=.24*sin(seed*1.73)+.16*cos(seed*.71)
	var split:=sin(seed*2.1)*.38
	var shear:=.13+.095*cos(seed)
	var low:=p-axis*.16
	var high:=p+axis+side*(_rng.randf_range(-.51,.49)+skew)*w
	var middle:=p+axis*(.59+.104*sin(seed))+side*skew*w
	var last:=PackedVector3Array()
	for j in 3:
		var row:=PackedVector3Array()
		for i in 6:
			var a:=TAU*i/6.+split
			var ray:=d*(.66*cos(a))+side*sin(a)
			var r:=w*_rng.randf_range(.83,1.14)
			var v:=low+ray*r
			var bedding:=sin(a+.716+skew)
			if j==1:v=middle+ray*r*(.716+.132*skew)+axis*(.118*bedding)
			if j==2:v=high+ray*r*(.344+.11*cos(seed*.63))+axis*(shear*bedding)
			row.append(v)
		if j>0:
			for i in 6:
				var k:=(i+1)%6
				var tint:=tone.lerp(Color("#bbd8db"),.164*float(j-1)).darkened(.13*sin(1.51*i))
				# Light follows internal fractures in the material. Never tag a
				# complete outward quad as a luminous opening.
				_sheet(last[i],last[k],row[k],row[i],tint,6)
		last=row
	for i in range(1,5):_tri(last[0],last[i],last[i+1],Color("#a4c0d0"),2 if lean>0. else 0)

func _gulf() -> void:
	# Two shear walls plunge into a flooded crevasse. The south rim is
	# below the horizon to leave the gameplay camera free to approach.
	var count:=256
	var last:=PackedVector3Array()
	for j in 11:
		var row:=PackedVector3Array()
		for i in count:
			var a:=TAU*i/count
			var wall:=19.9+1.6*sin(a*3.1)+1.2*cos(a*7.)+.6*sin(19.*a)+.38*cos(53.*a)
			var r:=wall+(.42*sin(a*26.+j*.26)+.24*sin(a*101.+j*.7))
			var bank:=smoothstep(.25,.91,cos(a))
			var h:=(-2.51+.65*sin(14.*a))+bank*(5.36+3.1*sin(4.*a)+1.36*cos(12.*a))
			var y:float=lerpf(-17.,h,pow(j/8.,.65))
			if j>=8:
				y=h+.23*(j-8)+.39*sin(a*8.+j)
				r+=.42*(j-8) if j==9 else (9.5 if j==10 else .0)
			else:r+=.041*(8-j)*(8-j)
			row.append(_bearing(a)*r+Vector3.UP*y)
		if j>0:
			for i in count:
				var a:=TAU*i/count
				var k:=(i+1)%count
				var lit:=.45+.33*cos(5.*a+.31*j)+.12*sin(41.*a)
				var tint:=Color("#10283f").lerp(Color("#448caa"),j*.115).lerp(Color("#538b95"),.19*lit)
				var kind:=0
				if j in [2,3,5]:
					kind=1
					tint=Color("#2b657d").lerp(Color("#63bfbd"),lit)
				elif j>8:
					kind=2
					tint=Color("#6c8ea8").lerp(Color("#b1c8d8"),lit)
				_sheet(last[i],last[k],row[k],row[i],tint.darkened(.087*sin(a*63.3)),kind)
				if j==8 and i%3==0:
					var d:=-_bearing(a)
					var p:=row[i]-Vector3.UP*.7
					var rise:=smoothstep(.28,.65,cos(a))*_rng.randf_range(1.8,5.91)
					if absf(p.x)<5.:rise*=.29
					_flake(p,d,_rng.randf_range(.52,1.52),.76+rise,.56,Color("#497b98"))
					_flake(p,d,_rng.randf_range(.29,.72),_rng.randf_range(2.,6.7),-.69,Color("#5089a1"))
				if j==3 and i%2==0:
					var p:=_bearing(a)*_rng.randf_range(14.98,17.92)
					_flake(p-Vector3.UP*10.,_bearing(a+.46),.83,_rng.randf_range(2.4,8.7),.68,Color("#36798e"))
		last=row
	for i in count:
		var k:=(i+1)%count
		var a:=_bearing(TAU*i/count)
		var b:=_bearing(TAU*k/count)
		var low:=Vector3.DOWN*12.
		_tri(low,low+b*30.,low+a*30.,Color("#1a596b"),5)
		_sheet(last[i],last[k],b*108.+low,a*108.+low,Color("#243f57"),0)

func _massifs() -> void:
	# A broken skyline with long faces inclined in the direction of flow.
	# Near ridges are blue ice. Farther up, only shale outcrops and snow.
	for tier in 3:
		var count:=228+46*tier
		var last:=PackedVector3Array()
		for j in 10:
			var t:=j/9.
			var row:=PackedVector3Array()
			for i in count:
				var a:=-2.56+5.12*i/float(count-1)
				var b:=a+.853*tier
				var flutes:=absf(sin(b*7.4+.88))+.54*absf(sin(b*19.89))+.22*absf(sin(b*61.18))
				var crown:=(7.1+tier*5.7)+(8.6+6.32*tier)*pow(maxf(.02,1.06-.562*flutes),1.81)
				crown*=.81+.21*sin(4.*b)
				var open:=1.-.52*exp(-pow((a-.097)/.28,2.))
				var height:=lerpf(-9.,crown*open,smoothstep(-.08,1.,t))
				var radius:=24.7+24.*tier+15.*t+2.01*sin(b*6.4)+3.42*flutes+.62*sin(i*1.9+j*2.7)
				var p:=_bearing(a+(.052*t+.023*t*sin(b*6.4)))*radius
				p.y=height*smoothstep(-.62,.038,cos(a))-4.9*(1.-smoothstep(-.62,.038,cos(a)))
				row.append(p)
			if j>0:
				for i in count-1:
					var snow:=j>=8 or j>=4 and sin(i*.421+tier)+.77*sin(i*1.87+.34*j)>.91
					var kind:=2 if snow else (3 if tier or j<3 else 0)
					var tone:=Color("#819ab3") if snow else (Color("#1b304a") if tier else Color("#375874"))
					_sheet(last[i],last[i+1],row[i+1],row[i],tone.darkened(.165*cos(i*.38+float(tier)*i*.661)),kind)
			last=row

# Fine crack networks trapped beneath the intact surface. A private mask
# avoids hundreds of separate ribbons, z-fighting and scene-dependent UVs.
func _crackle() -> Texture2D:
	var mask:=Image.create(1536,1536,false,Image.FORMAT_RGBA8)
	mask.fill(Color(0.,0.,0.,1.))
	for i in 17:
		var a:=i*TAU/17.+_rng.randf_range(-.115,.115)
		var begin:=Vector2(768.,768.)+Vector2.from_angle(a)*708.
		_fray(mask,begin,a+PI+_rng.randf_range(-.58,.58),_rng.randi_range(270,703),2)
	mask.generate_mipmaps()
	return ImageTexture.create_from_image(mask)

func _fray(mask:Image,start:Vector2,angle:float,length_px:int,rank:int) -> void:
	var p:=start
	var drift:=angle
	var shade:=Color(.27,.38,.42) if rank==0 else (Color(.71,.81,.56) if rank==1 else Color(1.,.98,.91))
	for i in length_px:
		if i%21==0:drift=lerp_angle(drift,angle,.24)+_rng.randf_range(-.237,.237)
		if i%113==47 and rank>0:
			var split:=drift+(.88 if _rng.randf()<.5 else -.88)
			_fray(mask,p,split,int(float(length_px-i)*.37),rank-1)
		p+=Vector2.from_angle(drift+_rng.randf_range(-.15,.15))*.96
		var x:=int(p.x)
		var y:=int(p.y)
		if x<1 or y<1 or x>=1535 or y>=1535:return
		mask.set_pixel(x,y,shade)
		if rank==2 and i<length_px*.73:mask.set_pixel(x+1,y,Color(.39,.55,.44))


# Ice has slumped across a rift. The dark basal layers turn up into the
# piers, then peel away below a wind-scoured lip of older compressed firn.
func _vaults() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=793423
	_vault_span(Vector3(-2.51,0.,-19.75),1.,.268,1.,88,rng)
	_vault_span(Vector3(-22.61,0.,-29.1),.821,-.207,.442,37,rng)

func _vault_bank(v:Vector3) -> Vector3:
	# Keep even the longest fallen spurs behind the traversable ice.
	if v.z> -14.2 and absf(v.x)<14.2:
		v.z=minf(v.z,-sqrt(201.64-v.x*v.x))
	return v

func _vault_span(origin:Vector3,scale_v:float,yaw:float,extent:float,steps:int,rng:RandomNumberGenerator) -> void:
	var along:=Vector3(cos(yaw),0.,-sin(yaw))
	var near:=Vector3(sin(yaw),0.,cos(yaw))
	# Radial distance, depth. Narrow ledges interrupt the blue planes of
	# glacial ice. The last points travel back along the far wall.
	var cut:=PackedVector2Array([
		Vector2(1.11,-.54),Vector2(1.13,-.09),Vector2(1.04,.47),
		Vector2(.98,.77),Vector2(.86,.908),Vector2(.77,.975),
		Vector2(.699,.959),Vector2(.684,.876),Vector2(.633,.872),
		Vector2(.59,.913),Vector2(.38,.96),Vector2(.184,.986),
		Vector2(.104,.968),Vector2(.07,.916),Vector2(.018,.919),
		Vector2(-.024,.974),Vector2(-.137,.986),Vector2(-.38,.912),
		Vector2(-.503,.904),Vector2(-.573,.78),Vector2(-.619,.774),
		Vector2(-.648,.832),Vector2(-.812,.748),Vector2(-.943,.62),
		Vector2(-1.04,.43),Vector2(-1.14,.078),Vector2(-1.08,-.337),
		Vector2(-.932,-.71),Vector2(-.622,-.91),Vector2(-.18,-.984),
		Vector2(.224,-1.03),Vector2(.61,-.95),Vector2(.87,-.831)])
	var wall:=Color("#568da2")
	var rime:=Color("#cedee1")
	var lake:=Color("#37778b")
	var blue:=Color("#133450")
	var heart:=Color("#417e93")
	var old:=PackedVector3Array()
	var phase:=rng.randf_range(.0,6.)
	for i in steps+1:
		var time:float=float(i)/steps
		if i>0 and i<steps:time+=rng.randf_range(-.198,.198)/steps
		var a:=PI*time*extent
		var lift:=sin(a)
		var lean:=cos(a)
		var x:float=-13.46*lean+lift*(1.365+.72*sin(4.*a+.4))
		var h:float=-4.45+16.44*lift+1.094*sin(2.*a)+.379*sin(5.*a+.57)
		var z:float=lift*(.62*sin(4.17*a+phase)-.74)+.255*sin(9.*a)
		var axis:Vector3=(along*(-lean*.904)+Vector3.UP*lift).normalized()
		var sweep:Vector3=along*lift+Vector3.UP*lean
		var centre:=origin+(along*x+Vector3.UP*h+near*z)*scale_v
		var thickness:=scale_v*(2.08+1.84*lean*lean+.279*sin(7.*a)+.157*cos(13.*a+phase))
		var reach:=scale_v*(2.93+1.034*lean*lean+.43*cos(6.*a+phase))
		var line:=PackedVector3Array()
		var scallop:=rng.randf_range(-.083,.091)
		var shear:=rng.randf_range(-.098,.097)
		if i%13==6:shear-=.165
		for j in cut.size():
			var q:=cut[j]
			var lamina:=.047*sin(12.4*a+q.x*3.+phase)+.029*cos(22.*a-q.y*4.68)
			var r:float=q.x*(1.+scallop*absf(q.x))+.053*sin(5.5*a+q.y*2.7)+lamina
			var d:float=q.y*(1.+shear)+.044*sin(7.6*a+q.x*2.48)+.018*cos(17.5*a+q.x*6.28)
			var v:=centre+axis*(r*thickness)+near*(d*reach)
			# A broken end exposes the swept strata beyond the main bridge.
			if extent<1. and i==steps:
				v+=sweep*scale_v*(.71*q.x-.46*q.y+rng.randf_range(-.51,.83))
			line.append(_vault_bank(v))
		if i>0:
			for j in cut.size():
				var k:=(j+1)%cut.size()
				var height:=cut[j].x
				var kind:=0
				var tone:=blue.lerp(wall,clampf(.562+.404*height+.065*sin(a*8.+j*.22),.09,1.))
				if j in [0,1,2,3,32] and lift>.31+.113*sin(a*12.+phase):
					tone=rime.lerp(Color("#89afc3"),.17+.115*cos(11.*a))
					kind=2
				elif j in [6,12,18,24,29]:
					tone=blue.lerp(lake,.28+.19*sin(4.*a))
				elif j in [7,13,19,25]:
					tone=heart.lerp(Color("#86c6c7"),.65+.21*sin(a*6.2))
					if j in [13,19] and sin(6.7*a+j)>.12:kind=1
				elif j in [23,26,27]:
					tone=blue.lerp(lake,.21+.16*cos(a*3.1))
				elif j==4 or j==9 or j==21:
					tone=wall.lerp(rime,.25+.17*cos(8.*a))
				var stain:=rng.randf_range(.017,.118)
				if i%13==6:stain+=.206
				_tri(old[j],old[k],line[k],tone.darkened(stain),kind)
				_tri(old[j],line[k],line[j],tone.darkened(stain*.76),kind)
		if i==0 or i==steps:
			for j in cut.size():
				var k:=(j+1)%cut.size()
				_tri(line[j],line[k],centre,blue.lerp(wall,.47+.35*cut[j].x))
		# Clustered meltwater flutes under the roof, with irregular spacing,
		# chipped points and isolated remnants of a more massive ice curtain.
		if lift>.334 and i%3==1:
			var anchor:=line[23].lerp(line[24],rng.randf_range(.05,.96))
			var reach_down:=scale_v*(.547+2.67*absf(lean)+.615*sin(17.3*a+phase))
			if i%12==1:reach_down*=1.43
			var count:=rng.randi_range(4,8)
			for n in count:
				var f:=float(n)/count
				var root_v:=anchor+axis*.184+near*(.61*f-.55)+sweep*(.84*f-.43)
				var fall:=reach_down*maxf(.14,1.-f*.63)*rng.randf_range(.6,1.27)
				var end_v:=root_v+Vector3.DOWN*fall+along*rng.randf_range(-.16,.19)-near*.091
				var width:=scale_v*(.053+.114*(1.-f))
				_vault_spur(root_v,end_v,width,near,lake.lerp(wall,.46),rng)
			if i%9==1:
				var ledge:=line[21].lerp(line[22],.35)
				_vault_spur(ledge-near*.325,ledge+Vector3.DOWN*reach_down*.79+axis*.34,.38*scale_v,sweep,heart,rng)
		# Fractured spines of the upper deck. Keep the highest centre bare.
		if lift>.225 and absf(lean)>.361 and i%2==0:
			var base_v:=line[2].lerp(line[3],rng.randf_range(.04,.93))-axis*.447
			var fracture:float=scale_v*(1.351+.41*cos(a*9.3)+rng.randf_range(.0,1.52))
			var point_v:=base_v+(axis*.735+Vector3.UP*.527-near*.331)*fracture
			_vault_spur(base_v,point_v,scale_v*rng.randf_range(.38,.855),near,wall.lerp(rime,.316),rng)
		old=line

func _vault_spur(base_v:Vector3,point_v:Vector3,width:float,across:Vector3,tint:Color,rng:RandomNumberGenerator) -> void:
	var dir:=base_v.direction_to(point_v)
	var side:=dir.cross(across).normalized()
	if side.length_squared()<.48:side=dir.cross(Vector3.RIGHT).normalized()
	var up_axis:=dir.cross(side)
	var broken:bool=rng.randf()<.19
	var sweep:=side*width*rng.randf_range(-.48,.47)
	var yaw:=rng.randf_range(.0,1.7)
	var ring_v:=PackedVector3Array()
	var tip:=_vault_bank(point_v)
	var shade:=Color("#1a415f")
	var levels:=PackedFloat32Array([0.,.267,.63,.889])
	var widths:=PackedFloat32Array([1.,.81,.455,.196])
	var n:=7
	for k in levels.size():
		var t:=levels[k]
		var p:=base_v.lerp(point_v,t)+sweep*sin(PI*t)
		var radius:=width*widths[k]
		if broken and k>1:radius*=1.52
		for j in n:
			var angle:=TAU*float(j)/n+yaw+.129*t
			var v:=p+radius*(side*cos(angle)*1.23+up_axis*sin(angle)*.731)*rng.randf_range(.865,1.19)
			if broken and k==3:v+=dir*(.21*radius*cos(angle))
			ring_v.append(_vault_bank(v))
		for j in n:
			var b:=(j+1)%n
			var at:=k*n+j
			var next:=k*n+b
			var tone:=tint.lerp(shade,.175+.153*cos(yaw+j*1.41))
			if k==0:
				_tri(_vault_bank(base_v),ring_v[b],ring_v[j],tone)
				continue
			if dir.y<0.:tone=tone.lerp(Color("#8bc5c8"),.32*t*t)
			_tri(ring_v[at-n],ring_v[next-n],ring_v[next],tone)
			_tri(ring_v[at-n],ring_v[next],ring_v[at],tone.darkened(.051))
			if k==3:
				var snow:=dir.y>.25
				_tri(ring_v[at],ring_v[next],tip,Color("#bfd5df") if snow else tone,2 if snow else 0)

# The lower fringes curl back over themselves. Their folds come from the
# paths in the sky, so they separate in depth as the rider gains height.
func _veil() -> void:
	var points:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var layers:=PackedVector2Array()
	var faces:=PackedInt32Array()
	const spans:=384
	for band in 3:
		var phase:=float(band)*2.294
		for i in spans+1:
			var u:=float(i)/float(spans)
			var t:=u*TAU
			var sweep:=t*3.0+phase+sin(t*2.0+phase)*1.47
			var curl:=sweep*3.0+.72*cos(sweep)
			var x:=(u-.5)*136.+7.2*sin(sweep)+1.85*cos(curl)
			var z:=-51.0+5.25*band+3.46*cos(sweep)+1.34*sin(curl)
			var toe:=9.16+1.7*band+2.55*(1.+sin(t*2.0+phase))+.56*sin(curl)
			var length:=13.8+3.65*sin(t*4.0+phase)+1.1*cos(sweep)+.78*band
			var base:=points.size()
			points.append(Vector3(x,toe,z))
			points.append(Vector3(x+length*.115,toe+length,z-.55))
			tex.append(Vector2(u,0.))
			tex.append(Vector2(u,1.))
			layers.append(Vector2(phase,float(band)))
			layers.append(Vector2(phase,float(band)))
			if i:
				faces.append_array(PackedInt32Array([base-2,base-1,base,base,base-1,base+1]))
	_veil_mesh("Boreal folds",points,tex,layers,faces,_veil_ribbons)

	# Individual ice splinters. Bake the distribution once, then let the
	# material turn and drift each shard independently, without a CPU tick.
	points.clear()
	tex.clear()
	layers.clear()
	faces.clear()
	var random:=RandomNumberGenerator.new()
	random.seed=714031
	for i in 1560:
		var p:=Vector3(random.randf_range(-27.6,27.6),random.randf_range(.52,19.74),random.randf_range(-27.3,19.2))
		if p.z>0. and absf(p.x)<11. and i%3!=0:continue
		var phase:=random.randf_range(0.,TAU)
		var size:=.008+.026*pow(random.randf(),3.4)
		var base:=points.size()
		for uv:Vector2 in [Vector2(-1.,-.73),Vector2(.44,-1.),Vector2(.07,1.)]:
			points.append(p+Vector3(uv.x,uv.y,0.)*size)
			tex.append(uv)
			layers.append(Vector2(phase,size))
		faces.append_array(PackedInt32Array([base,base+1,base+2]))
	_veil_mesh("Suspended rime",points,tex,layers,faces,_veil_ice)

func _veil_mesh(label:String,p:PackedVector3Array,uv:PackedVector2Array,layer:PackedVector2Array,idx:PackedInt32Array,source:String) -> void:
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=p
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=layer
	arrays[Mesh.ARRAY_INDEX]=idx
	var material:=ShaderMaterial.new()
	var program:=Shader.new()
	program.code=source
	material.shader=program
	var geometry:=ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	geometry.surface_set_material(0,material)
	var veil:=MeshInstance3D.new()
	veil.name=label
	veil.mesh=geometry
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.extra_cull_margin=2.
	add_child(veil)

const _veil_ribbons:="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
void vertex() {
	float q = UV.x * 36.0 + UV2.x;
	VERTEX.x += (0.32 + UV.y * 0.73) * sin(q + TIME * 0.106);
	VERTEX.y += 0.25 * sin(q * 0.64 - TIME * 0.131);
}
void fragment() {
	float t = TIME * 0.107;
	float u = UV.x;
	float p = UV2.x;
	float y = UV.y;
	float ebb = sin(u*27.0 + p + t*0.68);
	float drift = sin(62.0*u + p - t);
	float x = u + 0.007*ebb + 0.0031*drift + y*y*0.004;
	float lobe = 0.5 + 0.5*sin(46.0*x + p + 1.7*drift + t);
	float strand = 0.5 + 0.5*sin(732.0*x + 4.7*sin(x*137.0 + p) - t*1.72);
	float comb = 0.5 + 0.5*sin(1231.0*x + 3.14*strand + p);
	float density = 0.37 + 0.36*lobe + 0.17*strand + 0.1*comb;
	float hem = 0.044 + 0.026*drift + 0.01*sin(112.0*x + p + t);
	float h = y-hem;
	float silk = smoothstep(-0.02,0.064,h) * exp(-max(h,0.0)*(3.07+1.84*lobe));
	float fringe = exp(-abs(h-0.032)*33.0) * (0.36+0.19*ebb);
	float height = 1.0-smoothstep(0.39+lobe*0.24,0.99,y);
	float ends = smoothstep(0.01,0.19,u)*(1.0-smoothstep(0.82,0.99,u));
	float breathe = 0.64+0.32*sin(x*18.0+t+p+drift);
	vec3 low = mix(vec3(0.060,0.407,0.69),vec3(0.072,0.62,0.448),0.38+0.36*ebb);
	ALBEDO = mix(low,vec3(0.067,0.172,0.54),smoothstep(0.02,0.51,y));
	ALPHA = (silk+fringe)*density*ends*height*breathe*(0.66-0.095*UV2.y)*smoothstep(0.0,0.022,y);
}
"""

const _veil_ice:="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying float sparkle;
void vertex() {
	float p = UV2.x;
	VERTEX -= vec3(UV,0.0)*UV2.y;
	float t = TIME*(0.30+0.079*sin(3.0*p));
	float wind = t + VERTEX.x*0.09 + VERTEX.z*0.19;
	VERTEX += vec3(0.47*sin(wind*0.58+p)+0.13*cos(t+p),0.20*sin(wind+p),0.16*cos(t-p));
	float a = t*0.41+p;
	vec2 v = vec2(UV.x*0.45,UV.y)*UV2.y;
	vec2 offset = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
	vec3 eye = (MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
	VERTEX += transpose(mat3(MODELVIEW_MATRIX))*vec3(offset,0.0);
	float glint = pow(max(0.0,sin(p*7.0+t*1.81)),12.0);
	sparkle = (0.24+0.68*glint)*smoothstep(1.7,5.1,-eye.z)*(1.0-smoothstep(24.0,48.0,-eye.z));
}
void fragment() {
	ALBEDO = vec3(0.51,0.80,0.96);
	ALPHA = sparkle;
}
"""

# The fissures lie below the top crust. Warped strata and a grazing blue
# reflection tie together the broken vertical faces and the walking surface.
const _ICE:="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D bedding : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flaws : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 rest_pos;
varying vec3 plane;
void vertex(){
	rest_pos = VERTEX;
	plane = NORMAL;
}
void fragment(){
	vec3 p = rest_pos;
	vec3 face = abs(plane);
	vec2 projection = p.xz;
	if(face.y<max(face.x,face.z)){
		projection = (face.x>face.z)?p.zy:p.xy;
	}
	float kind = UV2.x;
	vec2 scroll = vec2(p.x+0.37*p.z,p.z-0.18*p.x);
	float cloud = texture(bedding,scroll*0.047+vec2(p.y*0.041,0.07*p.y)).r;
	float rake = texture(rime,projection*vec2(0.13,0.31)+cloud*0.13).g;
	vec2 tooth = texture(wear,projection*0.71).rg*2.0-1.0;
	vec3 stone = pow(max(COLOR.rgb,vec3(0.0)),vec3(2.2));
	vec3 shine = vec3(0.0);
	vec3 n = (dot(NORMAL,VIEW)<0.0)?-NORMAL:NORMAL;
	float frost = 0.0;
	float scratch = 0.0;
	float fissure = 0.0;
	float pale = 0.0;
	float relief = 0.4;
	float gloss = 0.25;
	if(kind>3.5 && kind<4.5){
		// Dark crevasse below the unbroken translucent sheet. A softened
		// far lip and two widths of air bubbles suggest depth underfoot.
		float x = p.x+1.4+sin(p.z*0.33+0.14)*1.46+sin(p.z*1.22)*0.27;
		float shear = x+0.48*(cloud-0.42)+0.17*rake+0.072*tooth.x;
		float width = 0.18+0.29*cloud+0.13*sin(1.6+p.z*0.8);
		float opening = 1.0-smoothstep(0.01,0.86,abs(shear)-width);
		float lip = 1.0-smoothstep(0.01,0.21,abs(abs(shear)-width));
		vec2 chart = p.xz/30.0+vec2(0.5);
		scratch = texture(flaws,chart).r;
		float ghost = textureLod(flaws,chart+vec2(0.003,0.001),2.6).g;
		float shelf = smoothstep(7.21,14.1,length(p.xz)+cloud*2.11);
		float drift = texture(rime,p.xz*vec2(0.061,0.092)+tooth*0.006).r;
		frost = smoothstep(0.54,0.88,0.42*rake+0.27*drift+cloud*0.51+shelf*0.31-opening*0.25);
		stone = mix(vec3(0.017,0.051,0.098),vec3(0.134,0.281,0.342),clamp(drift*cloud*1.49+0.2*rake,0.0,1.0));
		stone *= 1.0-opening*0.79;
		stone = mix(stone,vec3(0.52,0.65,0.70),frost*0.88);
		stone += vec3(0.21,0.35,0.39)*(scratch+0.32*lip+ghost);
		shine = vec3(0.013,0.24,0.31)*opening*(0.15+cloud*0.44+lip*0.38);
		shine += vec3(0.019,0.163,0.204)*(0.47*scratch+ghost*0.52);
		gloss = 0.225+0.47*frost+0.108*rake;
		relief = 0.115+0.186*frost;
	}else{
		// Pressure lines cross multiple faces in object space. Local ridges
		// and compressed bubbles interrupt the light inside a cleft.
		vec2 grain_uv = vec2(p.x*0.76-p.z*0.65+0.19*p.y,p.y+0.24*p.x+0.11*p.z);
		vec2 fold = texture(bedding,grain_uv*vec2(0.081,0.27)+0.084*cloud).gb;
		float vein = texture(rime,grain_uv*vec2(0.37,0.79)+0.063*fold).r;
		float wave = grain_uv.y+sin(p.x*0.73)*0.21+0.41*fold.x+0.27*cloud+0.07*vein;
		float band = 0.5+0.5*cos(24.0*wave+sin(wave*5.5));
		float seam = pow(max(0.0,cos(wave*3.1)),24.0)*(1.0-smoothstep(0.05,0.21,fwidth(wave)));
		pale = smoothstep(0.18,0.82,rake*0.73+cloud*0.42);
		float chalk = smoothstep(0.25,0.83,0.46*fold.x+0.36*vein+0.38*rake);
		float striae = 1.0-smoothstep(0.008,0.059,fwidth(wave));
		stone *= 0.47+0.46*pale+0.28*chalk+0.09*band*striae+0.12*seam;
		fissure = (kind>0.5 && kind<1.5)?0.61:0.0;
		float under = 1.0-smoothstep(-9.0,0.2,p.y);
		gloss = 0.23+0.15*pale;
		if(kind>1.5 && kind<3.5){gloss=0.68;relief=0.65;}
		if(kind>5.5){
			// A worn snow lip, narrow green transmission through blue ice
			// and a dark core that remains legible from the portal.
			float trace = 0.5+0.5*cos(1.71*grain_uv.x+0.64*p.y+5.73*fold.y+0.8*vein);
			float slip = smoothstep(0.76,1.0,trace)*(0.12+0.55*chalk);
			float crust = smoothstep(0.31,0.91,face.y+0.27*fold.x)*chalk;
			fissure = (slip*0.54+seam*0.32)*(0.17+0.83*fold.x);
			stone = mix(stone*vec3(0.73,0.86,0.94),vec3(0.48,0.62,0.69),0.72*crust);
			stone += vec3(0.042,0.093,0.107)*chalk*chalk;
			gloss = 0.18+0.27*chalk+0.20*crust;
			relief = 0.22+0.29*chalk;
		}
		if(kind<1.5 || kind>4.5){
			shine = vec3(0.021,0.44,0.57)*(fissure*(0.18+pale*0.51+0.18*seam)+under*(0.084+0.32*pale));
			stone += vec3(0.012,0.044,0.067)*seam;
		}
	}
	// Project into the geometric tangent plane, preserving world scale.
	vec3 across = normalize(cross(n,abs(n.y)<0.94?vec3(0.,1.,0.):vec3(1.,0.,0.)));
	vec3 normal = normalize(n+(across*tooth.x+cross(n,across)*tooth.y)*relief);
	float glancing = pow(1.0-clamp(dot(normal,VIEW),0.0,1.0),3.7);
	ALBEDO = stone;
	NORMAL = normal;
	ROUGHNESS = clamp(gloss,0.14,0.91);
	SPECULAR = 0.44;
	EMISSION = shine+vec3(0.085,0.18,0.28)*glancing*(1.0-0.45*frost);
}
"""
