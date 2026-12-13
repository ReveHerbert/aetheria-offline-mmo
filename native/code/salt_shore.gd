extends RefCounted

# A single polar table governs the shader, the roots and the actual hit.
# Keep the old reach as a hard maximum. Rotate the bed between locations.
const N:=256
const KINDS:=["undertow","claw","starburst","shards"]
static var table:=PackedFloat32Array()
static var strip:ImageTexture
static func build()->void:
	if not table.is_empty():return
	for i in N:
		var t:=TAU*i/N
		var deep:=.89+.065*sin(3.*t+.46)+.051*cos(5.*t+.125)+.04*sin(8.*t+1.6)+.025*cos(14.*t)+.018*sin(19.*t+.1)
		table.append(clampf(deep,.745,1.))

static func texture()->ImageTexture:
	if not strip:
		build()
		strip=ImageTexture.create_from_image(Image.create_from_data(N,1,false,Image.FORMAT_RF,table.to_byte_array()))
	return strip

static func phase(o:Vector3)->float:
	return fposmod(.21*o.x+.125*o.z,1.)

static func reach(angle:float)->float:
	build()
	var f:=fposmod(angle/TAU,1.)*N
	var a:=floori(f)%N
	return lerpf(table[a],table[(a+1)%N],f-floorf(f))

static func inside(at:Vector3,center:Vector3,radius:float)->bool:
	var p:=at-center
	var d2:=p.x*p.x+p.z*p.z
	if d2>=radius*radius:return false
	if d2<.54*radius*radius:return true
	var limit:=radius*reach(atan2(p.z,p.x)-phase(center)*TAU)
	return d2<limit*limit
