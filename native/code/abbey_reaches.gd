extends Node3D
# Architecture only. The apse and eastern gallery keep separate bounds
# so the camera never treats the empty playing field as a solid object.
const U := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
const SALT := Color("#a8bec1")
const SEA := Color("#305962")
const PEWTER := Color("#6a8189")
const HULL := Color("#223646")
const DARK := Color("#142236")
const SHELL := Color("#c8d2c8")
const ALLOY := Color("#948975")
const MOSS := Color("#528682")
const GLEAM := Color("#8bd6cc")
const FINISH := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lines : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rest;
void vertex(){rest=VERTEX;}
void fragment(){
	vec2 p=vec2(rest.x-.73*rest.z,rest.y+.17*rest.z+.09*rest.x);
	float bed=texture(slate,p*vec2(.124,.24)).g;
	float vein=texture(lines,p*.64+vec2(.047*bed)).g;
	vec3 raw=pow(max(COLOR.rgb,vec3(.001)), vec3(1.7));
	float brine=1.-smoothstep(.2,3.8,rest.y+bed*.74);
	vec3 stone=raw*mix(vec3(1.),vec3(.46,.69,.65),brine);
	float bright=clamp(UV.x,0.,1.);
	float fres=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	ALBEDO=stone*(.62+.51*bed+.21*vein);
	METALLIC=.11+.16*(1.-brine)*vein;
	ROUGHNESS=.57+.19*bed-.21*brine;
	EMISSION=raw*(bright*.87+.064+.084*fres*fres);
}
"""
class Stone:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var flags:=PackedVector2Array()
	var indices:=PackedInt32Array()
	func add(p:Vector3,n:Vector3,c:Color,shine:float=.0) -> void:
		vertices.append(p)
		normals.append(n)
		colors.append(c)
		flags.append(Vector2(shine,0))
	func bake(mat:Material) -> ArrayMesh:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_TEX_UV]=flags
		data[Mesh.ARRAY_INDEX]=indices
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		m.surface_set_material(0,mat)
		return m

static var _archive:={}
static var _patina:Material
var _north:Stone
var _east:Stone
var _made:Array[MeshInstance3D]=[]
var _site:=-1
var _light:=.0

func build(site:int) -> void:
	if site==_site and _made.size()==2:return
	for piece in _made:
		if is_instance_valid(piece):piece.free()
	_made.clear()
	_site=site
	if site<10 or site>13:return
	if not _archive.has(site):
		_north=Stone.new()
		_east=Stone.new()
		match site:
			10:_abbey()
			11:_maw()
			12:_synod()
			13:_orchard()
		if not _patina:_finish()
		_archive[site]=[_north.bake(_patina),_east.bake(_patina)]
		_north=null
		_east=null
	for j in 2:
		var piece:=MeshInstance3D.new()
		piece.name="OuterApse" if j==0 else "EastGallery"
		piece.mesh=_archive[site][j]
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(piece)
		_made.append(piece)

func _finish() -> void:
	if ResourceLoader.exists("res://art/slate.webp") and ResourceLoader.exists("res://art/etching.webp"):
		var mat:=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code=FINISH
		mat.set_shader_parameter("slate",load("res://art/slate.webp"))
		mat.set_shader_parameter("lines",load("res://art/etching.webp"))
		_patina=mat
	else:
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		_patina=mat

func _zone(p:Vector3) -> Stone:
	return _east if p.x>20. and p.z> -13. else _north

func _beam(a:Vector3,b:Vector3,ra:float,rb:float,col:Color,n:int=8) -> void:
	_rib([a,b],[ra,rb],col,n)

func _glow(a:Vector3,b:Vector3,radius:float,col:Color) -> void:
	_light=1.
	_beam(a,b,radius,radius*.98,col,6)
	_light=.0

# Parallel transport keeps a long rib from twisting as it crosses vertical.
func _rib(points:Array,radii:Array,col:Color,n:int=8) -> void:
	var count:=points.size()
	var s:=_zone(points[0])
	var across:=F
	for k in count:
		var lo:=maxi(k-1,0)
		var hi:=mini(k+1,count-1)
		var delta:Vector3=points[hi]-points[lo]
		var tang:=delta.normalized()
		if absf(across.dot(tang))>.99:across=R if absf(tang.x)<.8 else U
		across=across.slide(tang).normalized()
		var up:=tang.cross(across)
		var slope:float=(radii[hi]-radii[lo])/maxf(.001,delta.length())
		var base:=s.vertices.size()
		for j in n:
			var a:=TAU*j/n
			var dir:=across*cos(a)+up*sin(a)
			s.add(points[k]+dir*float(radii[k]),(dir-tang*slope).normalized(),col,_light)
			if k:
				var p:=base+j
				var q:=base+(j+1)%n
				s.indices.append_array(PackedInt32Array([p-n,p,q,q,q-n,p-n]))
		if k==0 or k==count-1:
			var normal:=tang*(-1. if k==0 else 1.)
			for j in n:s.add(s.vertices[base+j],normal,col,_light)
			for j in range(1,n-1):
				var u:=base+n
				if k==0:s.indices.append_array(PackedInt32Array([u,u+j,u+j+1]))
				else:s.indices.append_array(PackedInt32Array([u,u+j+1,u+j]))

func _face(s:Stone,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	var n:=(b-a).cross(c-a).normalized()
	var i:=s.vertices.size()
	s.add(a,n,col)
	s.add(b,n,col)
	s.add(c,n,col)
	s.add(d,n,col)
	s.indices.append_array(PackedInt32Array([i,i+2,i+1,i+2,i,i+3]))

func _block(center:Vector3,size:Vector3,col:Color,rot:=Vector3.ZERO) -> void:
	_slab(center,size,col,.0,rot)

func _slab(center:Vector3,size:Vector3,col:Color,bevel:=.1,rot:=Vector3.ZERO) -> void:
	var s:=_zone(center)
	var axes:=Basis.from_euler(rot)
	var h:=size*.5
	var e:=minf(bevel,.74*minf(h.x,minf(h.y,h.z)))
	var corners:=[Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,1),Vector3(1,0,-1)]
	var prev:=PackedVector3Array()
	for k in ([0,1,2,3] if e>0. else [0,3]):
		var rim:=PackedVector3Array()
		var y:float=[-h.y,e-h.y,h.y-e,h.y][k]
		var scale_v:=h if k==1 or k==2 else h-Vector3.ONE*e
		for c:Vector3 in corners:rim.append(center+axes*(scale_v*c+U*y))
		if prev.size():
			for j in 4:
				var b:=(j+1)%4
				_face(s,prev[j],prev[b],rim[b],rim[j],col)
		if k==0:_face(s,rim[3],rim[2],rim[1],rim[0],col)
		if k==3:_face(s,rim[0],rim[1],rim[2],rim[3],col)
		prev=rim

# Site 10. The organ is built into a nautilus. Its long siphons pass
# through the broken transept and the rib vault continues around the quay.
func _abbey() -> void:
	# Dark recesses behind paired lancets. Salt has separated the two
	# courses of stone into ledges that follow the line of the tide.
	for i in 15:
		var x:float=-26.+3.625*i
		var h:=3.6+1.4*sin(1.43*i)+.57*cos(.32*i)
		var b:=Vector3(x,-.37,-20.4-.31*cos(i*2.7))
		_slab(b+U*h*.5,Vector3(3.84,h,2.1),DARK.lerp(SEA,.47),.21)
		_slab(b+U*(h+.12),Vector3(3.92,.36,2.38),PEWTER,.072)
		var knee:=b+F*.93+U*h
		var foot:=b+F*3.93
		_rib([foot,knee*.57+foot*.43,knee],[.78,.52,.33],SEA,6)
		_beam(foot+F*.39,knee+F*.29,.16,.087,SALT,5)
		if i%2==1:
			for dir:float in [-1.,1.]:
				var c:=b+R*dir*1.41+U*(h-.17)-F*.53
				var head:=c+U*(3.28+.86*sin(i*1.27))
				_beam(c,head,.24,.14,PEWTER,6)
				_beam(head-U*.07,head+U*.42,.23,.036,ALLOY,6)
	# The spiral is set into an open bronze cradle above the parapet.
	for side:float in [-1.,1.]:
		var root:=Vector3(-8.1+side*2.2,-.26,-17.26)
		_rib([root,root+R*side*.17+U*2.54,root+R*side*1.13+U*4.04,
			root+R*side*1.35+U*5.7-F*.23],[.81,.68,.39,.19],ALLOY)
		_beam(root-U*.1,root+U*.76,.94,.87,PEWTER)
	for i in 7:
		var b:=Vector3(26.39+.053*sin(2.81*i),.0,-11.+2.62*i)
		var h:=2.05+.43*cos(i*1.64)
		_slab(b+U*(h*.5-.38),Vector3(1.73,h,2.59),HULL,.18)
		_slab(b+U*(h-.32),Vector3(2.12,.28,2.58),PEWTER,.063)
	for i in 8:
		var x:float=-26.+7.25*i
		var h:float=[6.7,9.3,12.5,10.6,8.2,12.6,14.2,9.3][i]
		var at:=Vector3(x,.0,-21.7+.3*sin(1.7*i))
		_pier(at,h,R,F)
		if i<7 and i!=2:
			var spring:float=[4.2,6.,6.,5.,4.7,7.8,5.][i]
			_vault(at+R*3.625+U*spring,R,F,3.625,4.2,1.)
	for j in 4:
		var at:=Vector3(24.6,0.,-11.+5.24*j)
		_pier(at,8.72-j*1.12,F,-R)
		if j<3:_vault(at+F*2.62+U*(4.4-.74*j),F,-R,2.62,3.6,.81)
	# Organ flues have open dark mouths, salt rings and low voice slits.
	for i in 27:
		var x:float=-17.8+.681*i
		var h:=6.35+9.61*exp(-.027*pow(i-9.,2.))+.67*sin(i*1.64)
		var root:=Vector3(x,-.45,-23.14-.012*pow(i-13.,2.))
		var radius:=.284+.032*sin(1.9*i)
		_beam(root,root+U*h,radius,radius*.98,PEWTER.lerp(MOSS,.27+.25*sin(i*.36)),9)
		_beam(root+U*(h-.29),root+U*(h+.03),radius*1.13,radius*1.08,ALLOY)
		_beam(root+U*(h+.011),root+U*(h+.059),radius*.87,radius*.85,DARK)
		var mouth:=root+U*(h-1.11)+F*radius
		_block(mouth,Vector3(radius*.94,.65,.054),DARK)
		_glow(mouth-U*.28-F*.008,mouth-U*.02+F*.042,.051,GLEAM)
	# Spiral septa and a raised brass keel. The open center frames the sky.
	var center:=Vector3(-8.1,5.35,-16.93)
	var lip:Array=[]
	var rib:Array=[]
	var spine:Array=[]
	var edge:Array=[]
	for j in 68:
		var t:=j/67.
		var a:=t*TAU*1.476-.8
		var dir:=R*cos(a)+U*sin(a)
		var r:=.56*exp(1.60*t)+2.6*t*t
		var p:=center+dir*r+F*(.8-1.21*t)
		lip.append(p)
		rib.append(.126+.342*t)
		spine.append(p+F*(.129+.338*t))
		edge.append(.046+.043*t)
		if j>24 and j%2==1:
			var inner:Vector3=lip[maxi(0,j-45)]
			var mid:=inner.lerp(p,.56)+(-R*sin(a)+U*cos(a))*r*.122
			var foot:=inner.lerp(p,.1)
			_rib([foot,mid,p],[.091,.164,.1],SALT,6)
			if j%4==1:_glow(mid+F*.164,mid.lerp(p,.69)+F*.13,.043,GLEAM)
	_rib(lip,rib,SEA,10)
	_rib(spine,edge,ALLOY,7)
	# Broken stone springings at the waterline.
	for i in 12:
		var p:=Vector3(-23.+4.21*i,.31,-15.86-.57*cos(i*2.14))
		var h:=1.52+.91*sin(i*4.82)
		_slab(p,Vector3(3.49,h,1.8),HULL.lerp(PEWTER,.23),.18,Vector3(.06,.27*sin(i*1.72),.14*cos(3.7*i)))

func _pier(p:Vector3,h:float,across:Vector3,out:Vector3) -> void:
	_beam(p-U*.32,p+U*h,1.34,.83,HULL,8)
	_beam(p+U*(h-.34),p+U*(h+.17),1.03,1.42,SEA,8)
	_beam(p+U*(h+.113),p+U*(h+.42),1.39,1.17,PEWTER,8)
	for j in 5:
		var a:float=(j-2)*.74
		var dir:=across*sin(a)+out*cos(a)
		_beam(p+dir*1.31-U*.24,p+U*(h-.15)+dir*.94,.194,.154,PEWTER if j%2==0 else SEA,6)
	for j in 3:
		var y:=h*(.09+.36*j)
		var r:=1.66-.18*j
		_beam(p+U*y,p+U*(y+.17),r,r-.059,ALLOY)

func _vault(p:Vector3,across:Vector3,out:Vector3,w:float,h:float,s:float) -> void:
	for side:float in [-1.,1.]:
		var arc:Array=[]
		var radii:Array=[]
		var relief:Array=[]
		var rim:Array=[]
		for i in 11:
			var t:=i*.1
			var point:=p+across*side*w*(1.-t*t)+U*h*(1.55*t-.55*t*t)
			arc.append(point)
			radii.append((.61-.20*t)*s)
			relief.append(point+out*(.64-.2*t)*s)
			rim.append(.105*s)
		_rib(arc,radii,SEA,9)
		_rib(relief,rim,SALT,6)
		var knee:=p+across*side*w+out*.58
		_beam(knee-U*.72,knee+U*.42,.26,.56,ALLOY,7)
		var reed:=p+across*side*w*.61
		_beam(reed-U*2.25,reed+U*h*.72,.12,.19,PEWTER,6)
		_beam(reed-U*2.51,reed-U*2.06,.02,.20,ALLOY,6)
	_glow(p+U*(h-1.23),p+U*(h-.41),.083,GLEAM)

func _maw() -> void:
	# Lower jaw and exposed marrow. The fissure narrows toward the crossing.
	for j in 17:
		var x:float=(j-8)*1.71-1.6
		var h:=.92+1.79*absf(sin(.53*j))+.84*cos(2.51*j)
		var b:=Vector3(x,-.34,-15.35-.59*cos(1.37*j))
		var l:=Vector3(.51*sin(j*1.71),.0,.38*cos(1.67*j))
		var tip:=b+U*h+l
		_rib([b,b+U*h*.64+l*.41,tip],[1.13,.77,.24],HULL.lerp(SEA,.28+.26*cos(j*2.41)),6)
		var seam:=b+F*.93
		_rib([seam,seam+U*(h*.62)+l*.38-F*.22,tip+F*.24],[.14,.11,.053],MOSS,5)
		_glow(seam+U*.42+F*.071,seam+U*(h*.63)+l*.38-F*.136,.052,GLEAM)
		if j%3!=0:
			var root:=b-U*.06-F*.86
			_rib([root,root+U*h+R*.32,root+U*h*1.37-R*.17,root+U*(h*1.5+.55)-R*.61],
				[.52,.41,.26,.061],PEWTER.lerp(SALT,.24+.19*cos(j*1.75)),7)
	# The far edge fell inward. Between two sheer banks a sea-green fault
	# is exposed in the rock, behind the carcass of a stranded leviathan.
	for j in 3:
		for i in 23:
			var x:float=-26.0+2.67*i+0.38*sin(i*3.79+j*2.15)
			var depth:float=-25.19+j*3.69+0.39*cos(i*2.16+j)
			var flank:=smoothstep(3.0,13.4,absf(x+1.6))
			var rise:float=1.38+flank*(8.1+3.46*sin(x*0.36+.2)+1.51*cos(x*1.12))
			var height:float=clampf((rise+1.7*sin(i*4.74+j*1.18)+1.3)*(1.-.275*j),1.2,15.8)
			_maw_rock(Vector3(x,.0,depth),height,1.56-.184*j,i*3.83+j*1.97,false)
	# Two asymmetrical fangs loom over the split. Their roots are bleached
	# by the seepage, and the old broken tips remain buried in the talus.
	for side:float in [-1.,1.]:
		for i in 5:
			var span:float=7.65+i*3.14
			var centre:=Vector3(-1.57+side*span,.42,-16.46-1.08*i-.42*side)
			var reach:float=5.61+1.69*sin(i*1.24+side)+.38*i
			var height:float=9.36+3.77*sin(i*.88+.32)+1.81*side
			_maw_bone(centre,Vector3(-side,0.,0.),reach,height,1.21*side+i*1.76,(i==1 and side<0.) or (i==3 and side>0.))
		# Thin, broken seams of cold water behind the lowest ribs.
		for j in 3:
			var origin:=Vector3(-1.5+side*(4.88+j*1.33),.17,-19.94-j*.51)
			var length:float=4.37+.77*j+1.36*sin(side*3.71+j)
			var start:=origin
			for i in 7:
				var f:=float(i+1)/7.
				var end:=origin+Vector3(side*(f*1.28+.32*sin(i*1.33+j)),length*f,.23*cos(2.87*i))
				_beam(start,end,.219,.164,Color("#1a4b48"),5)
				if i!=4 and (i+j)%5!=1:
					_glow(start+Vector3.BACK*.20,end+Vector3.BACK*.17,.018+.022*(1.-f),Color("#3a9782"))
				start=end
	# The smaller fault turns east. Lower the southern teeth to keep the
	# visual weight behind the fight, with a second, collapsed rib cage.
	for j in 3:
		for i in 7:
			var z:float=-10.64+i*2.69+.28*sin(i*4.92+j)
			var x:float=24.16+4.63*j+.69*cos(i*1.64)
			var height:float=1.94+(2.33+j*3.16)*(1.-.089*i)+1.55*sin(i*1.83+j)
			_maw_rock(Vector3(x,0.,z),height,1.47+.13*j,43.7+1.32*i+4.81*j,true)
	for i in 4:
		var p:=Vector3(26.63+.52*i,.41,-9.41+4.14*i)
		_maw_bone(p,Vector3.LEFT,4.35-.41*i,8.42-1.09*i,i*3.75+.56,i==2)

func _maw_rock(base:Vector3,height:float,r:float,phase:float,east:bool) -> void:
	var face:=Vector3.LEFT if east else Vector3.BACK
	var lateral:=Vector3.BACK if east else Vector3.RIGHT
	var shift:=lateral*(.48*sin(phase)) + face*(.26*cos(phase*1.3))
	var top:=base+Vector3.UP*height+shift
	var shoulder:=base.lerp(top,.76)+lateral*(.18*cos(phase*2.))
	shoulder=base+Vector3.UP*(.76*height)+(shoulder-base).slide(Vector3.UP).limit_length(.28*height)
	var basalt:=Color("#0c1721").lerp(Color("#253b47"),.51+.36*sin(phase*2.56))
	_rib([base,shoulder,top],[r,r*.83,r*(.24+.154*cos(phase))],basalt,6)
	var lip:=shoulder+face*(r*.54)
	var flake:=lip+face*(r*.22)+Vector3.UP*(.83+.47*sin(phase*4.4))
	_beam(lip-Vector3.UP*minf(height*.38,1.56),flake,r*.42,.056,basalt.lightened(.039),5)
	if cos(phase)>.12:
		var at:=base+face*(r*.79)+Vector3.UP*.69
		var scale_v:=.46+.33*sin(phase*.83)
		_slab(at,Vector3(1.47,.72+scale_v,1.0),basalt.lightened(.078),.08,Vector3(.137*sin(phase),.32*phase,.12*cos(phase)))

func _maw_bone(base:Vector3,inward:Vector3,reach:float,height:float,phase:float,broken:bool) -> void:
	var line:Array=[]
	var sizes:Array=[]
	var drift:=Vector3.UP.cross(inward)
	var ivory:=Color("#738480").lerp(Color("#b0b3a5"),.42+.32*cos(phase))
	for i in 14:
		var t:=float(i)/13.*(.61 if broken else 1.)
		var bend:=t*1.94
		var x:=reach*(1.-cos(bend))*.72-.62*sin(PI*t)
		var y:=height*sin(bend)*(.922+.078*t)
		var p:=base+inward*x+Vector3.UP*y+drift*(.63*sin(phase+t*2.43)*t)
		line.append(p)
		sizes.append((.61-.55*t+.087*cos(t*5.87+phase)*(1.-t))*(.96+.12*sin(phase)))
	_rib(line,sizes,ivory,9)
	var root:Vector3=line[0]
	_beam(root-root.direction_to(line[1])*.55,root.lerp(line[1],.58),.88,.655,ivory.darkened(.44),8)
	# One weathered longitudinal groove on the inside of the bone.
	var groove:Array=[]
	var widths:Array=[]
	for i in range(1,11):
		var tangent:Vector3=(line[i+1]-line[i-1]).normalized()
		var normal:=drift.cross(tangent).normalized()
		var p:Vector3=line[i]+normal*(float(sizes[i])*.935)
		groove.append(p)
		widths.append(.019+.057*sin(float(i)*PI/11.))
	_rib(groove,widths,ivory.darkened(.26),5)
	if broken:
		var axis:Vector3=(line[13]-line[12]).normalized()
		for i in 3:
			var root_v:Vector3=line[13]+drift*(i-1)*.119
			_beam(root_v-axis*.114,root_v+axis*(.251+.15*cos(i*1.94+phase)),.084,.014,ivory.lightened(.115),5)

# Site 12. The witnesses wear long limestone veils. The eye hollows,
# parted lips and the thinning edge of the jaw are carved into one surface.
func _synod() -> void:
	for i in 5:
		var x:float=[-22.,-11.6,-1.7,9.3,20.2][i]
		var height:float=[1.17,.92,1.31,1.04,1.22][i]
		var a:float=-x*.013
		_witness(Vector3(x,0.,-20.4-.92*cos(i*2.7)),R.rotated(U,a),F.rotated(U,a),height,i)
	_witness(Vector3(28.,0.,-8.6),F,-R,1.08,5)
	_witness(Vector3(26.41,0.,1.4),F,-R,.84,6)
	# Buried & sheared fragments under the broken benches.
	for i in 17:
		var at:=Vector3(-24.6+i*3.13,.37,-15.86+sin(2.4*i)*.68)
		var rot:=Vector3(.1*sin(i*2.7),.24*sin(5.18*i),-.06+.26*cos(1.7*i))
		_slab(at,Vector3(2.84,1.24+.58*sin(i*1.95),1.75),PEWTER,.19,rot)
		if i%4==0:_slab(at+U*.72,Vector3(2.41,.4,1.45),SALT,.07,rot)

func _witness(origin:Vector3,right:Vector3,face:Vector3,scale_v:float,id:int) -> void:
	var p:=origin-U*.35
	var x:=right*scale_v
	var z:=face*scale_v
	var y:=U*scale_v
	var halo:Array=[]
	var edge:Array=[]
	var r:=3.48
	# A broken tilted shell behind each witness. Its gap shifts with the tide.
	for j in 35:
		var a:=.17+TAU*(.79*j/34.)+.52*sin(id*3.1+.63)
		var spoke:=x*cos(a)+y*sin(a)
		var v:=p+y*8.15+spoke*r-z*(1.06+.52*cos(a))
		halo.append(v)
		edge.append(.135*scale_v)
		if j%4==1:
			_beam(v,v+spoke*.69,.113*scale_v,.026,ALLOY,6)
			_glow(v+z*.13+spoke*.076,v+z*.13+spoke*.31,.041,GLEAM)
	_rib(halo,edge,ALLOY,7)
	var pearl:=SHELL.lerp(PEWTER,.08+.14*(1.+cos(id*1.832)))
	_beam(p,p+y*5.4,2.77*scale_v,1.82*scale_v,SEA,10)
	_beam(p+y*4.74,p+y*5.27,1.92*scale_v,2.28*scale_v,ALLOY,9)
	for side:float in [-1.,1.]:
		for j in 4:
			var start:=p+x*side*(2.3+.38*j)-z*(1.37-.27*j)
			var end:=p+x*side*(1.16+.2*j)-z*(1.6-.4*j)+y*(12.42-.63*j)
			_beam(start,end,(.66-.04*j)*scale_v,.18*scale_v,PEWTER if j%2==1 else HULL,6)
		var fold:Array=[]
		var radii:Array=[]
		for j in 12:
			var t:=j/11.
			var v:=p+x*side*(1.62+.49*sin(t*PI)+1.16*t*t)+y*(10.42-10.16*t)+z*(.48+1.23*t+.31*sin(t*TAU))
			fold.append(v)
			radii.append(scale_v*(.31+.25*t))
		_rib(fold,radii,pearl.darkened(.29),8)
		# The folds in the robes continue down to the tide.
		for j in 4:
			var low:=p+x*side*(.21+.53*j)+z*(2.86-.142*j+.11*cos(id*1.9+j))
			var high:=p+x*side*(.14+.24*j)+z*(2.12-.07*j)+y*(3.92+.48*j)
			_beam(low,high,.27*scale_v,.176*scale_v,SALT.darkened(.32-.06*j),6)
	var s:=_zone(origin)
	var previous:=PackedVector3Array()
	var center:=p+y*7.75+z*.52
	# Carved shell behind the face and overlapping side veils at the temples.
	_rib([center-y*3.22-z*.13,center-y*1.6-z*.55,center-z*.88,
		center+y*2.2-z*.83,center+y*3.29-z*.31],
		[.47*scale_v,1.26*scale_v,1.82*scale_v,1.66*scale_v,.74*scale_v],PEWTER,10)
	for side:float in [-1.,1.]:
		var crown:=center+y*3.31-z*.19
		var temple:=center+x*side*1.77+y*1.52
		var jaw:=center+x*side*1.41-y*1.81
		var throat:=center+x*side*.71-y*3.34+z*.36
		var line:=[crown+U*.32*scale_v,temple*.48+crown*.52+y*.48,temple,temple-y*1.42,jaw,throat]
		_rib(line,[.23*scale_v,.42*scale_v,.51*scale_v,.67*scale_v,.43*scale_v,.27*scale_v],pearl.darkened(.24),7)
		_rib([crown+z*.31,temple*.48+crown*.52+y*.48+z*.42,temple+z*.53,
			temple-y*1.42+z*.69,jaw+z*.52,throat+z*.24],[.06,.09,.13,.107,.079,.04],ALLOY,5)
		# Swept, layered mantle in the space between the shoulder and face.
		var a:=p+y*4.35+x*side*.14+z*2.33
		for j in 3:
			var start:=a-y*j*.44
			var edge_of_cloak:=p+x*side*(3.17+.106*j)+y*(6.35-j*.39)-z*.16
			_rib([start,start.lerp(edge_of_cloak,.59)+z*.72-y*.36,edge_of_cloak],
				[.12*scale_v,.28*scale_v,.17*scale_v],PEWTER.lerp(SALT,.3*j),6)
	for row in 21:
		var t:=(row-10)*.1
		var span:=sqrt(maxf(.04,1.-.94*t*t))*(1.57+.34*t)
		var arc:=PackedVector3Array()
		for j in 23:
			var u:=(j-11)/11.
			var v:=absf(u)
			var rim:=sqrt(maxf(.0,1.-u*u))
			var nose:=.72*exp(-48.*u*u-5.*(t+.109)*(t+.109))
			var sockets:=exp(-21.*pow(v-.46,2.)-59.*pow(t-.15,2.))
			var brow:=exp(-17.*pow(v-.39,2.)-71.*pow(t-.308+.10*v,2.))
			var mouth:=exp(-9.*u*u-312.*pow(t+.43,2.))
			var cheek:=exp(-19.*pow(v-.59,2.)-23.*pow(t+.08,2.))
			var relief:=rim*(span*.871+nose-.415*sockets+.19*brow-.208*mouth+.21*cheek)
			var pos:=center+x*u*span+y*(t*3.16)+z*relief
			arc.append(pos)
			if row and j:
				var tint:=pearl.darkened(.56*sockets+.29*mouth+.15*(1.-rim)+.13*maxf(-t,0.))
				_face(s,previous[j-1],previous[j],pos,arc[j-1],tint)
		previous=arc
	for side:float in [-1.,1.]:
		var inner:=center+x*.334*side+y*.57+z*1.29
		var outer:=center+x*1.12*side+y*.45+z*.913
		_rib([inner,inner.lerp(outer,.54)-y*.085,outer],[.066,.098,.027],DARK,5)
		var tear:=inner.lerp(outer,.67)-y*.105+z*.095
		_glow(tear,tear-y*.44+z*.3,.036,GLEAM)

func _orchard() -> void:
	# A flooded cloister behind the grove, seen through the branches.
	for i in 9:
		var spring:=Vector3(-27.+6.89*i,.0,-26.35+.19*sin(i*1.67))
		var h:=4.67+2.17*cos(i*.9)
		var base:=spring+U*h
		_beam(spring-U*.71,base,.98,.67,HULL,7)
		_beam(base-U*.42,base+U*.08,.77,1.07,SEA,7)
		if i<8:
			var other:=Vector3(-27.+6.89*(i+1),4.67+2.17*cos((i+1)*.9),-26.35+.19*sin((i+1)*1.67))
			var prev:=base
			for j in 10:
				var t:=(j+1)*.1
				var at:=base.lerp(other,.5-.5*cos(t*PI))+U*(3.82*sin(t*PI))
				if i!=2 or absf(t-.5)>.25:_beam(prev,at,.59,.56,HULL.lerp(SEA,.22+.18*sin(i+j)),6)
				prev=at
	# Broken benches, slate ledges and splintered spurs below the roots.
	for i in 21:
		var at:=Vector3(-26.6+2.61*i,.04,-20.65+1.54*sin(3.71*i))
		var rot:=Vector3(.34*sin(i*.93),i*.56,.27*cos(i*2.79))
		_slab(at,Vector3(4.14,1.56,2.97),HULL.lerp(MOSS,.17+.13*sin(i*2.417)),.31,rot)
		if i%3==0:
			var tip:=at+U*(3.65+1.64*cos(i*1.94))+R*cos(i*.82)
			_rib([at,at.lerp(tip,.64)+F*.29,tip],[.62,.37,.11],PEWTER,7)
			_beam(tip-U*.34,tip+R*.53+U*.94,.158,.036,SALT,5)
	# The larger boughs bow inward over their own fruit. Different ages
	# of tree leave irregular windows onto the water between the crowns.
	_orchard_tree(Vector3(-21.7,0.,-20.3), .87, .31, Vector3.RIGHT)
	_orchard_tree(Vector3(-9.4,0.,-21.7), 1.04, 2.71, Vector3.RIGHT)
	_orchard_tree(Vector3(4.6,0.,-19.4), .69, 4.12, Vector3.RIGHT)
	_orchard_tree(Vector3(18.9,0.,-20.6), .96, 5.34, Vector3.RIGHT)
	_orchard_tree(Vector3(30.2,0.,-6.65), .91, 1.87, Vector3.BACK)
	_orchard_tree(Vector3(26.9,0.,3.12), .67, 3.63, Vector3.BACK)

func _orchard_tree(o:Vector3,s:float,phase:float,axis:Vector3) -> void:
	var up:=Vector3.UP*s
	var across:=axis*s
	var deep:=axis.cross(Vector3.UP)*s
	var bone:=Color("#bfcecb").lerp(Color("#849fa9"),.22+.17*cos(phase))
	var milk:=Color("#e0e9d8")
	var stem:Array[Vector3]=[]
	var girth:Array[float]=[]
	for i in 12:
		var t:=float(i)/11.
		var drift:=t*(1.72*sin(phase)+1.16*sin(phase+8.7*t))+.34*sin(13.*t)
		stem.append(o+up*(14.1*t+.11)+across*drift+deep*(.72*sin(phase+6.6*t)))
		girth.append(s*(.055+.73*pow(1.-t,1.4)+.12*pow(1.-t,13.)+.116*pow(sin(PI*t*4.),4.)))
	_rib(stem,girth,bone,8)
	# An exposed ridge spirals around the vertebrae of the trunk.
	var ridge:Array[Vector3]=[]
	var widths:Array[float]=[]
	for i in 10:
		var a:=phase+.61*i
		ridge.append(stem[i]+(axis*cos(a)+axis.cross(Vector3.UP)*sin(a))*girth[i]*.87)
		widths.append(girth[i]*.23)
	_rib(ridge,widths,milk,4)
	for j in 4:
		var angle:=phase+.42+j*1.57
		var root:=across*cos(angle)+deep*sin(angle)
		var curl:=across*sin(angle)-deep*cos(angle)
		var end:=4.36+.56*cos(angle*3.)
		var stone:=o+root*2.15+curl*.18+up*.37
		_slab(stone,Vector3(2.42,1.58,1.93)*s,Color("#304853").lerp(Color("#566b72"),.25*j),.28*s,Vector3(.14,angle,.21))
		var path:Array[Vector3]=[]
		var radii:Array[float]=[]
		for i in 9:
			var t:=float(i)/8.
			var point:=o+root*(end*t)+curl*(.44*sin(7.*t)+.19*sin(12.*t+angle))
			path.append(point+up*(1.98*(1.-t)+.59*sin(PI*t)-.19*sin(3.*PI*t)-.16))
			radii.append(s*(.055+.53*pow(1.-t,1.23)))
		_rib(path,radii,bone.lerp(Color("#527d82"),.28),4)
	for j in 4:
		var side:=1. if j%2==0 else -1.
		var reach:=across*side*(5.17+.54*sin(phase+j))
		var off:=deep*(1.74*sin(phase+2.25*j))
		var arm:Array[Vector3]=[]
		var radii:Array[float]=[]
		for i in 9:
			var t:=float(i)/8.
			var arch:=t*(4.45+.84*cos(phase+j))+.76*sin(2.*PI*t)-.42*sin(PI*t)
			arm.append(stem[3+j]+reach*(t+.115*sin(PI*t))+up*arch+off*t+deep*(.36*sin(7.*t)))
			radii.append(s*(.038+(.384-.047*j)*pow(1.-t,1.12)))
		_rib(arm,radii,bone.lerp(milk,.15*j),5)
		for fork in 2:
			var branch:Array[Vector3]=[]
			var tips:Array[float]=[]
			var root_pos:Vector3=arm[3+fork*3]
			var fork_side:=1. if fork==1 else -1.
			for i in 7:
				var t:=float(i)/6.
				var hook:=.63*sin(t*4.85+phase+j)-.63*sin(phase+j)
				branch.append(root_pos+up*t*(2.8+.7*sin(phase+j))+across*side*(hook+.87*t)+deep*fork_side*t*1.06)
				tips.append(s*(.023+.134*pow(1.-t,1.52)))
			_rib(branch,tips,milk,4)
		if j==0 or j==3:
			_orchard_pod(arm[5],s*(1. if j==0 else .76),axis,phase+j)

func _orchard_pod(anchor:Vector3,s:float,axis:Vector3,phase:float) -> void:
	var down:=Vector3.DOWN*s
	var bend:=axis*s*(.21*cos(phase))
	var gut:Array[Vector3]=[]
	var radii:Array[float]=[]
	var contour:Array[float]=[.077,.046,.071,.168,.337,.495,.455,.259,.034]
	for i in contour.size():
		var t:=float(i)/8.
		gut.append(anchor+down*(t*2.78)+bend*sin(t*PI))
		radii.append(contour[i]*s)
	_rib(gut,radii,Color("#4a9f9e"),7)
	# A cold pearl under a pair of curving, bone-white husks.
	for side in [-1.,1.]:
		var husk:Array[Vector3]=[]
		var edge:Array[float]=[]
		for i in range(1,9):
			husk.append(gut[i]+axis*float(side)*radii[i])
			edge.append(s*(.018+.046*sin(i*PI/8.)))
		_rib(husk,edge,Color("#cae7dd"),3)
	var facing:=Vector3(-.09,.025,.32)*s
	_glow(gut[4]+facing,gut[6]+facing,.251*s,Color("#80ebcc"))
	_glow(gut[8],gut[8]+down*.31,.041*s,Color("#b2f6de"))
