extends Node3D
# The drowned east end. The lower portal is deliberately unlit so that each
# court's older relic reads in silhouette below its own tide rose.
const U := Vector3.UP
const Z := Vector3.BACK
const FRONT := Vector3.LEFT
const VOID := Color("102030")
const KELP := Color("1f424c")
const SEAM := Color("284055")
const ASH := Color("435868")
const EDGE := Color("789692")
const SALT := Color("a4b9ad")
const BRASS := Color("ad8653")
const GOLD := Color("d5ad6a")
const TEAL := Color("35cec0")
const REEF := Color("147e89")
const PEARL := Color("bbfff0")
const AMBER := Color("ffc06c")
const SLATE := preload("res://art/slate.webp")
# Lintel heights and radial divisions follow the bell, iris, stair, organ,
# crown, ash tree, ossuary, lens, ship and vows, in chart order.
const HEIGHT := [17.6,18.5,15.9,21.8,17.1,14.4,15.6,13.4,10.65,14.5]
const SECTORS := [8,12,9,16,7,10,14,6,8,12]
const SWEEP := [0.0,0.12,0.64,0.0,-0.45,0.27,-0.12,-0.62,0.0,0.16]
const TINT := ["ebbf6b","69dbff","b8e3f7","82e3a9","a399ff","ef8c45","a1d9bf","968bee","5ab5fd","ffcf88"]
const CACHE_SIZE := 2
const SURFACE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap;
varying vec3 stone;
void vertex() { stone=VERTEX; }
void fragment() {
	vec3 n = normalize(NORMAL);
	if(dot(n,VIEW)<0.0) n=-n;
	NORMAL=n;
	vec2 p=vec2(stone.z+stone.x*0.68,stone.y+stone.x*0.14);
	vec2 bed=texture(slate,p*vec2(0.135,0.23)).rg;
	float grain=texture(slate,p.yx*0.57+bed*0.09).g;
	float wet=1.0-smoothstep(0.08,2.1,stone.y+0.33*bed.x);
	float tide=1.0-smoothstep(0.0,0.14,abs(stone.y+bed.y*0.47-1.42));
	float metal=step(0.36,COLOR.a)*(1.0-step(0.56,COLOR.a));
	float pane=step(0.6,COLOR.a);
	float cold=step(0.9,COLOR.a);
	float rim=pow(clamp(1.0-dot(n,VIEW),0.0,1.0),2.6);
	vec3 paint=COLOR.rgb*(0.62+bed.x*0.50+grain*0.27);
	paint*=mix(vec3(1.0),vec3(0.34,0.67,0.77),wet);
	paint+=vec3(0.074,0.113,0.10)*tide;
	// Water reflected in leaded glass, with long ripples grazing wet stone.
	float swell=sin(p.x*3.1+sin(p.y*1.6+TIME*0.39)+TIME*0.53);
	float glint=pow(max(0.0,cos(p.y*6.9+swell*2.7+TIME*0.57+grain)),8.0);
	vec3 bounce=vec3(0.038,0.19,0.18)*glint*wet;
	float brass=metal*smoothstep(0.05,0.55,bed.y);
	ALBEDO=paint*(1.0-0.42*pane);
	ROUGHNESS=clamp(0.85-0.43*brass-0.49*pane-0.28*wet,0.22,0.88);
	METALLIC=metal*0.57;
	EMISSION=paint*(0.082+brass*0.23+rim*0.20)+bounce;
	EMISSION+=pane*COLOR.rgb*(1.05+grain*0.87+glint*0.19+cold*0.28);
}
"""

static var _cache := {}
static var _material: ShaderMaterial
var _piece: MeshInstance3D
var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _colors := PackedColorArray()
var _idx := PackedInt32Array()

func build(site:int) -> void:
	if site<0 or site>=HEIGHT.size():
		if is_instance_valid(_piece): _piece.hide()
		return
	if not _cache.has(site):
		_facade(site)
		if _material==null:
			var program:=Shader.new()
			program.code=SURFACE
			_material=ShaderMaterial.new()
			_material.shader=program
			_material.set_shader_parameter("slate",SLATE)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=_verts
		data[Mesh.ARRAY_NORMAL]=_norms
		data[Mesh.ARRAY_COLOR]=_colors
		data[Mesh.ARRAY_INDEX]=_idx
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,_material)
		if _cache.size()>=CACHE_SIZE: _cache.erase(_cache.keys()[0])
		_cache[site]=mesh
		_verts=PackedVector3Array()
		_norms=PackedVector3Array()
		_colors=PackedColorArray()
		_idx=PackedInt32Array()
	if not is_instance_valid(_piece):
		_piece=MeshInstance3D.new()
		_piece.name="ChoirOfTheDeep"
		_piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(_piece)
	_piece.mesh=_cache[site]
	_piece.show()

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,paint:Color) -> void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1e-12:return
	normal=normal.normalized()
	var ink:=paint.srgb_to_linear()
	ink.a=paint.a if paint.a<.99 else .43 if paint==BRASS or paint==GOLD else .73 if paint==AMBER else 1.0 if paint==TEAL or paint==PEARL or paint==REEF else .1
	var start:=_verts.size()
	_verts.append(a)
	_verts.append(b)
	_verts.append(c)
	_idx.append(start)
	_idx.append(start+1)
	_idx.append(start+2)
	var quad:=d!=c and d!=a
	if quad:
		_verts.append(d)
		_idx.append(start)
		_idx.append(start+2)
		_idx.append(start+3)
	for j in (4 if quad else 3):
		_norms.append(normal)
		_colors.append(ink)

func _panel(a:Vector3,b:Vector3,c:Vector3,paint:Color) -> void:
	_face(a,b,c,c,paint)

func _block(p:Vector3,depth:float,height:float,width:float,paint:Color) -> void:
	var x:=FRONT*depth*.5
	var y:=U*height*.5
	var z:=Z*width*.5
	for s:float in [-1.,1.]:
		var f:=p+x*s
		_face(f-y-z,f+y-z,f+y+z,f-y+z,paint)
		f=p+z*s
		_face(f-y-x,f+y-x,f+y+x,f-y+x,paint)
		f=p+y*s
		_face(f-z-x,f+z-x,f+z+x,f-z+x,paint)

# Octagonal pier, tapered spire or cut-glass lantern.
func _turn(p:Vector3,h:float,base:float,top:float,paint:Color,n:int=8) -> void:
	var last:=FRONT
	for j in range(1,n+1):
		var angle:=j*TAU/n
		var normal:=FRONT*cos(angle)+Z*sin(angle)
		_face(p+last*base,p+normal*base,p+U*h+normal*top,p+U*h+last*top,paint)
		last=normal

# Rib with two beveled faces on the light side, swept continuously around
# the curve. Axis is the normal of the vertical plane containing the path.
func _rib(path:Array,half:float,depth:float,col:Color,axis:Vector3=FRONT) -> void:
	var prev:PackedVector3Array
	var offset:=axis*depth
	for i in path.size():
		var p:Vector3=path[i]
		var tangent:Vector3=path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]
		var edge:=axis.cross(tangent).normalized()*half
		var row:=PackedVector3Array([p+edge,p+offset,p-edge,p-offset])
		if i>0:
			for k in 4:_face(prev[k-1],prev[k],row[k],row[k-1],col)
		prev=row

func _ring(c:Vector3,r:float,w:float,col:Color,steps:int,relief:float=0.) -> void:
	var last:=U
	for i in range(1,steps+1):
		var a:=TAU*i/steps
		var d:=U*cos(a)+Z*sin(a)
		_face(c+last*(r-w),c+d*(r-w),c+d*(r+w)+FRONT*relief,c+last*(r+w)+FRONT*relief,col)
		last=d

# The curve touches the vertical jamb tangentially and meets its twin in
# a point. Wide and narrow arches share the same two-centre construction.
func _arch(c:Vector3,width:float,rise:float) -> Array:
	var row:=[]
	var span:=(rise*rise+width*width)/(2.*width)
	var sweep:=acos(1.-width/span)
	for j in range(-7,8):
		var a:=sweep*(1.-absf(j)/7.)
		row.append(c+Z*signf(j)*(width-span*(1.-cos(a)))+U*span*sin(a))
	return row

func _pane(c:Vector3,w:float,h:float,paint:Color) -> void:
	var spring:=c+U*(h-1.57*w)
	var path:=_arch(spring,w,w*1.57)
	path.push_front(c-Z*w)
	path.append(c+Z*w)
	for j in range(1,path.size()):
		_panel(c+U*(.34*h),path[j-1],path[j],paint)
	_panel(c+U*(.34*h),path[-1],path[0],paint)
	_rib(path,.064,.073,BRASS)
	_rib([c,spring+U*w*.51],.054,.057,SEAM)
	for s:float in [-1.,1.]:
		_rib([spring-U*.51*w,spring+Z*s*w*.87+U*w*.46],.049,.057,SEAM)
	_ring(spring+U*w*.76+FRONT*.046,.33*w,.065,GOLD,10)

# Inset panes of rippled glass. The graded pairs are separate from the
# raised metal came. Two shallow cusps give each leaf a scalloped edge.
func _leaf(c:Vector3,start:float,outer:float,bearing:float,arc:float,twist:float,col:Color,notch:float) -> void:
	var a:Vector3
	var b:Vector3
	var mid:Vector3
	var edge:=.033
	var paint:=col
	paint.a=.98
	var shade:=col.lerp(REEF,.48)
	shade.a=.97
	for j in 9:
		var t:=j*.125
		var r:=lerpf(start,outer,t)
		var heading:=bearing+twist*t*(2.-t)
		var radial:=U*cos(heading)+Z*sin(heading)
		var cross:=Z*cos(heading)-U*sin(heading)
		var p:=c+radial*r
		var width:=.014+sin(PI*t)*arc*r*(1.+notch*cos(TAU*t*2.))
		var l:=p-cross*width
		var right:=p+cross*width
		if j>0:
			_face(a,l,p,mid,paint)
			_face(b,mid,p,right,shade)
			_face(a+FRONT*.024,l+FRONT*.024,l+cross*edge+FRONT*.025,a+cross*edge+FRONT*.025,GOLD)
			_face(b+FRONT*.024,right+FRONT*.024,right-cross*edge+FRONT*.025,b-cross*edge+FRONT*.025,BRASS)
		a=l
		b=right
		mid=p

func _rose(c:Vector3,r:float,id:int) -> void:
	var n:int=SECTORS[id]
	var tint:=Color(TINT[id])
	var stride:=TAU/n
	var curl:float=SWEEP[id]*stride
	var phase:=stride*.5 if id in [2,3,7,9] else 0.
	var cap:=r*.82
	var ribs:=n*6
	# Glass is recessed into a stepped limestone reveal. An oxidised lead
	# disk behind it keeps every sliver dark between the facets.
	for j in ribs:
		var a:=TAU*j/ribs
		var b:=TAU*(j+1)/ribs
		var aa:=U*cos(a)+Z*sin(a)
		var bb:=U*cos(b)+Z*sin(b)
		_panel(c,c+aa*r,c+bb*r,VOID)
		_face(c+aa*r,c+bb*r,c+bb*(r+.3)+FRONT*.51,c+aa*(r+.3)+FRONT*.51,ASH if j%3 else EDGE)
	_ring(c+FRONT*.49,r+.38,.1,BRASS,ribs,.12)
	_ring(c+FRONT*.6,r+.66,.19,EDGE,ribs,-.44)
	_ring(c+FRONT*.16,r+.9,.065,KELP,ribs)
	_ring(c+FRONT*.05,r*.957,.045,TEAL,ribs)
	_ring(c+FRONT*.08,r*.815,.08,BRASS,ribs,.16)
	_ring(c+FRONT*.23,r*.792,.034,PEARL,ribs)
	var inner:=.19*r if id!=7 else .27*r
	for j in n:
		var angle:=j*stride+phase
		var d:=U*cos(angle)+Z*sin(angle)
		var color:=tint if j%2==0 else TEAL
		var limit:=cap*.959
		if id in [0,4,8] and j%2==1:limit*=.83
		var cusp:=.21 if id in [0,3,5,9] else -.09
		_leaf(c+FRONT*.116,inner,limit,angle,stride*.361,curl,color,cusp)
		var end_angle:=angle+curl
		var ray:=U*cos(end_angle)+Z*sin(end_angle)
		# A second smaller spear of opal is inset into each large petal.
		_leaf(c+FRONT*.17,inner+.56,limit*.91,angle+curl*.3,stride*.10,curl*.65,PEARL if j%3 else AMBER,0.)
		var b:=angle+stride*.5
		var start:=c+FRONT*.125+(U*cos(b)+Z*sin(b))*inner
		var m:=c+FRONT*.27+(U*cos(b+curl*.76)+Z*sin(b+curl*.76))*r*.55
		var rim:=c+FRONT*.18+(U*cos(b+curl)+Z*sin(b+curl))*cap
		_rib([start,m,rim],.068,.105,EDGE)
		var bud:=c+ray*r*.886+FRONT*.085
		var radius:=r*.052
		_ring(bud,radius,.048,GOLD,12)
		_ring(bud+FRONT*.01,radius*.48,radius*.4,AMBER if j%2==0 else TEAL,12)
		for s:float in [-1.,1.]:
			var k:=end_angle+stride*s*.235
			var axis:=U*cos(k)+Z*sin(k)
			var tangent:=Z*cos(k)-U*sin(k)
			var p:=c+FRONT*.12+axis*r*.886
			var w:=r*stride*.14
			_face(p-axis*.25,p+tangent*w,p+axis*.25,p-tangent*w,REEF if s<0. else TEAL)
		# Lead ties pass over the masonry joints, ending in brass nails.
		if j%2==0:
			_rib([c+d*(r+.19)+FRONT*.55,c+d*(r+.61)+FRONT*.63,c+d*(r+.93)+FRONT*.21],.073,.081,GOLD)
	_ring(c+FRONT*.26,inner,.12,BRASS,ribs,.18)
	_ring(c+FRONT*.3,inner*.78,.038,TEAL,ribs)
	var heart:=c+FRONT*.36
	var tips:=5 if id in [2,4,5] else 8 if id in [7,8] else 6
	for j in tips:
		var t:=TAU*j/tips+phase
		var ray:=U*cos(t)+Z*sin(t)
		var tangent:=Z*cos(t)-U*sin(t)
		var foot:=heart+ray*.25*inner
		_face(heart+FRONT*.18,foot+tangent*.17*inner,heart+ray*.73*inner,foot-tangent*.17*inner,AMBER if j%2==0 else PEARL)

func _lantern(p:Vector3,r:float) -> void:
	_turn(p-U*r*1.6,r*.92,r*.035,r*.82,BRASS,6)
	_turn(p-U*r*.68,1.35*r,.7*r,.7*r,AMBER,6)
	_turn(p+U*r*.67,.23*r,.86*r,.86*r,GOLD,6)
	_turn(p+U*r*.9,.88*r,.86*r,.053*r,KELP,6)
	for s:float in [-1.,1.]:
		var f:=p+FRONT*.46*r+Z*s*.39*r
		_turn(f-U*r*.73,r*1.44,.076*r,.064*r,BRASS,4)

func _spire(p:Vector3,r:float,h:float,mode:int) -> void:
	_turn(p,r*.33,r*1.22,r*.89,EDGE)
	var hip:=p+U*r*.33
	_turn(hip,h*.28,r*.89,r*.71,SEAM)
	_turn(hip+U*h*.28,.14*r,.82*r,.77*r,BRASS)
	_turn(hip+U*(h*.28+.14*r),h*.63,.73*r,.058*r,KELP)
	for s:float in [-1.,1.]:
		var q:=hip+Z*s*r*.88
		_rib([q,q-Z*s*r*.18+U*.28*h,hip+U*h*.89],r*.054,r*.083,EDGE)
		if mode in [1,3]:
			_turn(q,.26*h,r*.27,r*.23,ASH,6)
			_turn(q+.26*h*U,h*(.48 if mode==1 else .27),r*.25,0.,BRASS,6)
	var tip:=hip+U*(h*.91+.14*r)
	_turn(tip,h*.17,r*.11,0.,GOLD,6)
	if mode==2:
		_ring(tip+FRONT*.12,.3*r,.082,BRASS,14)
		_ring(tip+FRONT*.14,.16*r,.038,TEAL,14)

func _tower(z:float,roof:float,mode:int) -> void:
	var core:=Vector3(34.15,0,z)
	_block(core+U*(roof-3.)*.5,3.8,roof+3.,3.1,SEAM)
	_block(core+U*.58,4.32,2.1,3.56,KELP)
	for y:float in [1.71,roof*.45,roof-6.21,roof-.23]:
		_block(core+U*y,4.03,.31,3.4,ASH)
		_block(core+U*(y+.17),4.08,.085,3.42,BRASS)
	for s:float in [-1.,1.]:
		var start:=core+FRONT*1.83+Z*s*1.47
		_turn(start-U*1.65,roof+1.65,.53,.27,ASH,6)
		_turn(start+U*roof,.4,.32,.21,GOLD,6)
		_turn(start+U*(roof+.4),2.44,.24,0.,EDGE,6)
		_pane(core+FRONT*1.945+Z*s*.54+U*(roof-5.8),.373,4.5,AMBER if mode==1 else REEF)
		_pane(core+FRONT*1.945+Z*s*.55+U*2.15,.388,roof*.45-2.95,KELP)
		var pin:=core+FRONT*2.13+Z*s*.55+U*4.2
		_lantern(pin,.36)
	var p:=core+U*roof
	_turn(p,.29,1.96,1.77,EDGE)
	_spire(p+U*.29,1.52,4.1+1.14*mode,mode)

# Two half-vaults carry the thrust of the high choir to a detached pier
# at the water's edge. The open spandrels let the evening sky through.
func _fly(s:float,h:float,mode:int) -> void:
	var foot:=Vector3(27.79,0.,s*19.54)
	var pier:=Vector3(33.55,0.,s*9.15)
	var plane:=(pier-foot).normalized().cross(U)
	var crown:=h*.61
	_block(foot+U*(crown-3.)*.5,2.39,crown+3.,2.52,SEAM)
	_block(foot+U*.11,3.42,3.35,3.83,KELP)
	_block(foot+U*1.93,3.09,.34,3.39,EDGE)
	for j in 3:
		var col:=foot+FRONT*1.08+Z*(j-1)*1.03
		_turn(col+U*1.92,crown-1.88,.37,.26,ASH if j!=1 else EDGE,6)
	_turn(foot+U*crown,.44,1.88,1.38,EDGE)
	_spire(foot+U*(crown+.44),1.18,h*.26,mode)
	for k in 2:
		var a:=foot+U*(crown*(.35+k*.53))
		var b:=pier+U*h*(.5+k*.37)
		var lower:=[]
		var upper:=[]
		for j in 13:
			var u:=float(j)/12.
			var p:=a.lerp(b,1.-cos(PI*.5*u))
			p.y=lerpf(a.y,b.y,sin(PI*.5*u))
			var q:=p+U*(.7+1.22*(1.-u)*(1.-u))
			lower.append(p)
			upper.append(q)
			if j>0:
				var p0:Vector3=lower[j-1]
				var q0:Vector3=upper[j-1]
				for f:float in [-1.,1.]:
					var lip:=plane*f*.2
					_face(p0+lip,p+lip,q+lip,q0+lip,ASH if j%3 else SEAM)
			if j in [5,8,11]:
				_turn(q,.44,.23,.17,EDGE,6)
				_turn(q+U*.44,1.21,.17,0.,BRASS,6)
		_rib(lower,.32,.52,EDGE,plane)
		_rib(upper,.13,.43,BRASS,plane)
		for f:float in [-1.,1.]:
			var bevel:=[]
			for p:Vector3 in lower:bevel.append(p+plane*f*.39+U*.12)
			_rib(bevel,.058,.053,GOLD,plane)
		var eye:Vector3=lower[8]
		var cord:=1.52 if k==1 else 1.07
		_turn(eye-U*cord,cord,.035,.035,BRASS,4)
		_lantern(eye-U*(cord+.43),.35)
	# Keep the secondary chapels recessed, leaving both arches in relief.
	var wall:=Vector3(36.03,0.,s*14.83)
	var peak:=h*.585
	_block(wall+U*(peak-2.7)*.5,2.56,peak+2.7,9.25,SEAM)
	_block(wall+U*peak,2.93,.44,9.47,ASH)
	for j in 3:
		var bay:=wall+FRONT*1.35+Z*(j-1)*2.77
		var rise:=peak-3.68
		_pane(bay+U*1.85,.94,rise,REEF if j!=1 else AMBER)
		for f:float in [-1.,1.]:
			_turn(bay+Z*1.13*f-U*1.4,peak+1.65,.18,.13,EDGE,6)
		_rib(_arch(bay+U*(peak-3.2),1.18,2.66),.156,.22,EDGE)
		_spire(bay+U*(peak+.22),.55,2.25 if j!=1 else 3.75,mode)

func _facade(id:int) -> void:
	var h:float=HEIGHT[id]
	var radius:float=[5.55,5.94,5.47,6.17,5.91,5.6,5.25,5.35,5.81,5.68][id]
	var mode:int=[1,2,3,1,3,0,3,2,0,1][id]
	var crown:float=[2.5,1.25,4.7,2.27,5.12,1.04,3.12,3.24,2.63,4.23][id]
	var tower:float=h+[4.4,7.44,2.83,6.12,3.54,8.52,4.14,3.86,7.97,6.5][id]
	var centre:=Vector3(35.3,h,0.)
	_block(Vector3(36.79,(h-1.12)*.5,0),2.73,h+4.88,17.92,SEAM)
	# A folded pediment with skewbacks keyed into the twin towers.
	var spring:=centre+U*1.88
	var peak:=h+radius+2.89+crown
	var ridge:=Vector3(35.39,peak,0.)
	for s:float in [-1.,1.]:
		var shoe:=spring+Z*s*8.95
		var foot:=shoe+Vector3(.09,0,0)
		var web:=Vector3(36.82,peak,-.03*s)
		_panel(foot,spring+Vector3(.09,0,0),ridge,ASH)
		_face(ridge,foot,foot+Vector3.RIGHT*2.64,web,SEAM)
		_rib([shoe,ridge],.27,.41,EDGE)
		_rib([shoe+U*.31,ridge+U*.31],.094,.25,BRASS)
		for k in 4:
			var tooth:=shoe.lerp(ridge,k*.2+.18)
			_turn(tooth+U*.24,.31,.241,.15,EDGE,5)
			_turn(tooth+U*.55,.95,.16,0.,GOLD,5)
		_tower(s*9.03,tower,mode)
		_fly(s,tower,mode)
		# Slender shafts continue the archivolt down into the tide.
		for k in 3:
			var post:=Vector3(34.41-.19*k,0,s*(6.75+.39*k))
			_turn(post-U*2.8,h+3.99,.37,.19,EDGE if k==0 else ASH)
			_turn(post+U*1.26,.36,.46,.31,BRASS)
			_turn(post+U*(h+.87),.47,.22,.48,EDGE)
		var chain:=Vector3(33.91,h*.65,s*6.37)
		_rib([chain+Z*.83*s,chain],.082,.071,GOLD)
		_turn(chain-U*1.49,1.49,.05,.05,BRASS,4)
		_lantern(chain-U*2.13,.53)
	_spire(ridge+U*.3,.64,2.42,mode)
	var main:=_arch(centre+FRONT*.75+U*.73,7.56,peak-h-1.3)
	_rib(main,.45,.48,ASH)
	_rib(_arch(centre+FRONT*1.24+U*.73,7.56,peak-h-1.3),.084,.091,GOLD)
	# A deep, pointed recess behind the old monument.
	var arch_height:=h-radius-1.54
	var rise:=minf(arch_height*.72,6.3)
	var base:=Vector3(34.96,arch_height-rise,0.)
	var arch:=_arch(base,6.02,rise)
	arch.push_front(Vector3(34.96,-2.8,-6.02))
	arch.append(Vector3(34.96,-2.8,6.02))
	for j in range(1,arch.size()):
		_panel(Vector3(34.96,-2.8,0.),arch[j-1],arch[j],VOID)
	_rib(arch,.26,.29,EDGE)
	var lining:=[]
	for p:Vector3 in arch:lining.append(p+FRONT*.3)
	_rib(lining,.065,.08,GOLD)
	_rose(centre+FRONT*.23,radius,id)
