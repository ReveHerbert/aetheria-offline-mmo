extends Node3D
# The Glassbraid. One local datum for the ford, the meadow and the bridge.
# All scenery is visual. Movement and environment belong to the parent world.
const _LAND = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 rest;
float f(vec2 p){return texture(grain,p).r;}
varying float slope;
void vertex(){rest=VERTEX;slope=abs(NORMAL.y);}
void fragment(){
    vec2 p=rest.xz;
    float large=f(p*.014), patches=f(p*.115+large*.043);
    float grit=f(p*.58+patches*.052), fleck=f(p*2.7);
    float bank=UV.x+.24*(grit-.5)+.52*(patches-.5);
    float trail=1.-smoothstep(.29,.83,UV.y+.75*(patches-.5)+.41*(grit-.5));
    float pasture=smoothstep(.22,.82,large+.47*(patches-.5));
    vec3 grass=mix(vec3(.029,.086,.055),vec3(.21,.32,.096),pasture);
    grass=mix(grass,vec3(.098,.209,.106),.53*smoothstep(.46,.79,patches));
    float grazing=1.-smoothstep(.05,.4,bank);
    vec3 shingle=mix(vec3(.085,.108,.107),vec3(.34,.31,.215),grit);
    vec3 soil=mix(grass,shingle,max(grazing,.91*trail));
    float rock=max(smoothstep(2.,6.,rest.y),1.-smoothstep(.44,.8,slope+.04));
    rock=max(rock,smoothstep(1.2,3.8,rest.y));
    soil=mix(soil,mix(vec3(.052,.085,.11),vec3(.169,.192,.189),patches),rock*.92);
    soil*=.49+.55*grit+.4*fleck+.12*patches;
    soil*=.52+.48*smoothstep(-.074,.002,rest.y);
    ALBEDO=soil;
    EMISSION=soil*.092;
    ROUGHNESS=.89-.39*grazing;
    SPECULAR=.21;
}
"""
const _CURRENT = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 rest;
varying vec3 world_p;
varying vec3 across;
varying vec3 along;
float f(vec2 p){return texture(grain,p).r;}
void vertex(){
    rest=VERTEX;
    VERTEX.y+=.006*sin(VERTEX.z*4.2-TIME*2.3+VERTEX.x)+.003*cos(VERTEX.x*6.7+TIME*1.6);
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    across=normalize(MODEL_MATRIX[0].xyz);
    along=normalize(MODEL_MATRIX[2].xyz);
}
void fragment(){
    vec2 p=rest.xz;
    float t=TIME;
    float depth=smoothstep(.0,1.67,-UV.x);
    vec2 q=vec2(UV.y,p.y);
    float a=f(q*vec2(.17,.067)-vec2(.028,.115)*t);
    float b=f(q*vec2(.46,.195)+vec2(.012,-.257)*t+.067*a);
    float c=f(vec2(q.x*.68,p.y*1.48-.84*t)+a*.17);
    vec2 ripple=vec2(a+b-1.,b+c-1.)*.245;
    vec3 n=normalize(cross(along,across)+across*ripple.x+along*ripple.y);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-world_p);
    vec3 ray=refract(-eye,n,.745);
    vec2 bed=p+vec2(dot(ray,across),dot(ray,along))*(.16+.86*depth);
    float scale=f(bed*.21), gravel=f(bed*.83+.09*scale);
    float glass=pow(1.-clamp(dot(n,eye),0.,1.),3.);
    vec3 pool=mix(vec3(.007,.063,.099),vec3(.011,.231,.221),.32*scale+.68*a);
    vec3 bottom=mix(vec3(.045,.15,.13),vec3(.22,.361,.256),gravel)*(.61+scale*.72);
    vec3 water=mix(bottom,pool,.19+.81*depth);
    float wave=sin(bed.y*9.+a*6.-t*1.75)+sin(bed.x*6.+b*7.+t*.57);
    float caustic=(1.-smoothstep(.02,.22+fwidth(wave)*.48,abs(wave)))*gravel;
    vec2 reflection=vec2(dot(eye,across),dot(eye,along));
    float mirror=f(p*.035+.16*reflection+.13*ripple);
    water=mix(water,mix(vec3(.019,.083,.086),vec3(.24,.43,.57),smoothstep(.34,.68,mirror)),.18+.63*glass);
    float rim=1.-smoothstep(.02,.33,abs(UV.x+.092+.34*(b-.5)));
    float white=smoothstep(.56,.78,.28*a+.38*b+.34*c+.13*rim);
    float shoal=1.-smoothstep(.02,.105,abs(UV.x+.16+.16*(a-.5)));
    float foam=clamp(white*(.36+rim)+.58*shoal*smoothstep(.38,.66,c),0.,1.);
    float sun=smoothstep(.66,.88,c*.76+.24*b);
    vec3 froth=vec3(.61,.86,.89);
    ALBEDO=mix(water,froth,foam);
    EMISSION=water*.27+froth*(.23*foam+.21*sun)+vec3(.09,.26,.215)*caustic*(1.-.6*depth);
    NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ROUGHNESS=.145+.31*foam;
    SPECULAR=.42;
}
"""
const _STONE = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying float up;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    up=clamp(NORMAL.y,0.,1.);
}
void fragment(){
    vec2 p=vec2(wp.x+.54*wp.z,wp.z*.53+wp.y*1.45);
    float mass=texture(grain,p*.086).r;
    float chip=texture(grain,p*.41+mass*.057).r;
    float grainy=texture(grain,p*2.47).r;
    float band=wp.y*4.1+.36*wp.x+.24*wp.z+.7*mass+.34*chip;
    float line=abs(fract(band)-.53);
    float seam=(1.-smoothstep(.011,.065+fwidth(band),line))*(1.-smoothstep(.08,.47,fwidth(band)));
    vec3 slate=mix(vec3(.036,.054,.072),vec3(.234,.266,.254),mass);
    slate*=.65+.54*chip+.21*grainy;
    slate+=vec3(.063,.082,.084)*seam;
    float moss=smoothstep(.55,.95,up*.55+.53*chip+.19*mass);
    vec3 tint=mix(slate,vec3(.134,.227,.072)*(.5+grainy),moss*COLOR.g);
    ALBEDO=tint*COLOR.r;
    EMISSION=ALBEDO*.057;
    ROUGHNESS=.46+.39*COLOR.g;
}
"""
const _HERB = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float bloom;
void vertex(){

    vec3 q=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float gust=sin(.47*q.x+.71*q.z-TIME*1.63)+.46*cos(q.z*1.81-TIME*2.42);
    VERTEX.xz+=vec2(.043,.024)*UV.x*gust;
    bloom=UV.y;
}
void fragment(){
    vec3 leaf=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
    ALBEDO=leaf;
    EMISSION=leaf*(.153+bloom*.4);
    ROUGHNESS=.87;
    SPECULAR=.13;
    if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
}
"""

static var _built:Array[Array]=[]
static var _land_mesh:ArrayMesh
static var _current_mesh:ArrayMesh
static var _beds:Array[MultiMesh]=[]
static var _labels:PackedStringArray
var _rng:=RandomNumberGenerator.new()
var _v:=PackedVector3Array()
var _n:=PackedVector3Array()
var _u:=PackedVector2Array()
var _c:=PackedColorArray()
var _i:=PackedInt32Array()
var _plots:Array=[]

func _ready() -> void:
    if _land_mesh==null:
        _rng.seed=6938752
        var noise:=FastNoiseLite.new()
        noise.seed=1299
        noise.frequency=.063
        noise.fractal_octaves=4
        var img:=noise.get_seamless_image(256,256,false,false,.2)
        img.generate_mipmaps()
        var texture:=ImageTexture.create_from_image(img)
        _basin(_paint(_LAND,texture),_paint(_CURRENT,texture))
        _plant(_paint(_STONE,texture),_paint(_HERB,null))
    _display("Meadow and headwaters",_land_mesh)
    _display("Glacial current",_current_mesh).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for j in _beds.size():
        var node:=MultiMeshInstance3D.new()
        node.name=_labels[j]
        node.multimesh=_beds[j]
        node.extra_cull_margin=.2
        if j>=4:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)
    if _built.is_empty():
        var start:=get_child_count()
        _bridge()
        _falls()
        for k in range(start,get_child_count()):
            var part:=get_child(k) as MeshInstance3D
            _built.append([part.name,part.mesh,part.material_override,part.transform,part.cast_shadow])
    else:
        for record in _built:
            var piece:=_display(record[0],record[1])
            piece.material_override=record[2]
            piece.transform=record[3]
            piece.cast_shadow=record[4]

func _paint(code:String,texture:Texture2D) -> ShaderMaterial:
    var m:=ShaderMaterial.new()
    var sh:=Shader.new()
    sh.code=code
    m.shader=sh
    if texture:m.set_shader_parameter("grain",texture)
    return m

func _display(label:String,mesh:ArrayMesh) -> MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.name=label
    node.mesh=mesh
    add_child(node)
    return node

func _put(p:Vector3,n:Vector3,t:Vector2,col:=Color.WHITE) -> int:
    _v.append(p)
    _n.append(n)
    _u.append(t)
    _c.append(col)
    return _v.size()-1

func _tri(a:int,b:int,c:int) -> void:
    _i.append(a)
    _i.append(b)
    _i.append(c)

func _done(mat:Material) -> ArrayMesh:
    var a:=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=_v
    a[Mesh.ARRAY_NORMAL]=_n
    a[Mesh.ARRAY_TEX_UV]=_u
    a[Mesh.ARRAY_COLOR]=_c
    a[Mesh.ARRAY_INDEX]=_i
    var m:=ArrayMesh.new()
    m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    m.surface_set_material(0,mat)
    _v=PackedVector3Array()
    _n=PackedVector3Array()
    _u=PackedVector2Array()
    _c=PackedColorArray()
    _i=PackedInt32Array()
    return m

func _river(z:float) -> Vector4:
    var pool:=1.-smoothstep(-12.9,-6.4,z)
    var join:=smoothstep(6.6,13.3,z)
    var neck:=1.-join
    var central:=join*(1.9*sin(z*.23)+1.2*cos(z*.45))
    var west:=lerpf(-4.46-.97*sin(z*.43)-.39*cos(z*.87),-4.5,pool)
    var east:=lerpf(3.55+.90*sin((z-1.)*.44)+.26*sin((z-1.)*.87),5.,pool)
    var right:=1.52+.21*sin((z-1.)*.79)+.085*sin((z-1.)*2.06)
    var span:=smoothstep(.55,1.93,absf(z-1.))
    east=lerpf(3.55,east,span)
    right=lerpf(1.47,right,span)
    return Vector4(west*neck+central,east*neck+central,1.78+.23*cos(z*.61)+pool*4.18+join*.67,right+pool*4.06+join*.94)

func _bank(x:float,z:float,r:Vector4) -> float:
    return minf(absf(x-r.x)-r.z,absf(x-r.y)-r.w)+.074*sin(z*3.23+x*1.4)+.083*cos(x*2.96-z*1.35)

func _trail(x:float,z:float) -> float:
    var spine:=absf(x-.53*sin(.55*(z-3.)))+maxf(-z-7.,0.)
    var east:=absf(z-1.+.26*sin(maxf(0.,x-5.73)*.98))+maxf(-x,0.)
    var west:=absf(z+2.7-.41*sin(minf(0.,x+6.)*.77))+maxf(x,0.)
    return minf(spine,minf(east,west))+.55*smoothstep(9.,16.,Vector2(x,z).length())

func _elevation(x:float,z:float,d:float) -> float:
    var length:=Vector2(x,z).length()
    var swell:=.5+.23*sin(x*.31+z*.12)+.19*cos(z*.28-x*.07)+.08*sin(x*.67+z*.34)
    var far:=smoothstep(18.,65.,length)
    var ridge:=.28+.5*absf(sin(.071*x+.047*z)+.27*cos(z*.177))+.13*cos(x*.33-z*.21)
    var hills:=smoothstep(12.4,22.,length)*(1.2+4.4*swell)*smoothstep(0.,5.,d)
    hills*=.12+.88*(1.-smoothstep(4.,15.,z))
    hills+=far*(8.+23.*ridge)*(.27+.73*(1.-smoothstep(2.,30.,z)))
    hills+=smoothstep(40.,87.,length)*(14.+11.*sin(x*.14+z*.41)+5.*sin(x*.48-z*.37))
    hills+=smoothstep(19.2,27.,-z)*(7.+8.*swell)
    return -.004-.168*(1.-smoothstep(-.28,.27,d))+hills

func _axis(lo:float,hi:float) -> PackedFloat32Array:
    var a:=PackedFloat32Array()
    var p:=lo
    while p>-165.:
        p-=minf(8.,.36+(lo-p)*.165)
        a.append(p)
    a.reverse()
    for j in roundi((hi-lo)*4.):a.append(lo+float(j)*.25)
    p=hi
    while p<165.:
        a.append(p)
        p+=minf(8.,.36+(p-hi)*.165)
    return a

func _basin(ground:Material,water:Material) -> void:
    var xs:=_axis(-13.,13.)
    var zs:=_axis(-17.,13.)
    var w:=xs.size()
    var vcount:=w*zs.size()
    var wet:=PackedInt32Array()
    wet.resize(vcount)
    wet.fill(-1)
    var water_uv:=PackedVector2Array()
    var water_pts:=PackedVector3Array()
    for z in zs:
        var r:=_river(z)
        for x in xs:
            var d:=_bank(x,z,r)
            var y:=_elevation(x,z,d)
            var k:=_put(Vector3(x,y,z),Vector3.UP,Vector2(d,_trail(x,z)))
            if d<1.53 and z>=-22. and z<=40.:
                wet[k]=water_pts.size()
                water_pts.append(Vector3(x,-.08,z))
                var offset:=lerpf(r.x,r.y,smoothstep(-1.5,1.5,x))
                var split:=smoothstep(-12.6,-6.,z)*(1.-smoothstep(6.7,13.3,z))
                water_uv.append(Vector2(d,x-offset*split))
    var pool_idx:=PackedInt32Array()
    for row in zs.size()-1:
        for j in w-1:
            var a:=j+row*w
            var b:=a+w
            _tri(a,a+1,b)
            _tri(b,a+1,b+1)
            if wet[a]>=0 and wet[b]>=0 and wet[a+1]>=0 and wet[b+1]>=0:
                pool_idx.append(wet[a])
                pool_idx.append(wet[a+1])
                pool_idx.append(wet[b])
                pool_idx.append(wet[b])
                pool_idx.append(wet[a+1])
                pool_idx.append(wet[b+1])
            if row>0 and j>0:_n[a]=(_v[b]-_v[a-w]).cross(_v[a+1]-_v[a-1]).normalized()
    _land_mesh=_done(ground)
    _v=water_pts
    _u=water_uv
    _n.resize(_v.size())
    _n.fill(Vector3.UP)
    _c.resize(_v.size())
    _c.fill(Color.WHITE)
    _i=pool_idx
    _current_mesh=_done(water)


func _place(kind:int,x:float,y:float,z:float,sx:float,sy:float,sz:float,turn:float) -> void:
    var basis:=Basis(Vector3.UP,turn).scaled_local(Vector3(sx,sy,sz))
    _plots[kind].append(Transform3D(basis,Vector3(x,y,z)))

func _rock(type:int) -> void:
    var rands:=PackedFloat32Array()
    var sides:=9 if type!=2 else 8
    for j in sides:rands.append(_rng.randf_range(.82,1.08))
    for k in 4:
        var radius:float=[.89,1.,.92,.76][k]
        var height:float=[0.,.31,.84,1.][k]
        for j in sides:
            var a:=TAU*float(j)/float(sides)
            var direction:=Vector3(cos(a),0.,sin(a))
            var p:=direction*rands[j]*radius
            if type==2:
                p.x=signf(p.x)*pow(absf(p.x),.54)
                p.z=signf(p.z)*pow(absf(p.z),.49)
            else:
                p.x+=.115*height
                p.z+=.055*sin(2.*a)*height
            p.y=height
            if k!=3:p.y+=.036*sin(a*3.+type)
            var n:Vector3=direction
            n.y=[-.18,.16,.41,2.4][k]
            var tint:=Color(.56+.36*height,.14 if type==0 else .92,0.)
            _put(p,n.normalized(),Vector2.ZERO,tint)
            if k>0:
                var h:=sides*k+j
                var next:=sides*k+(j+1)%sides
                _tri(h-sides,h,next)
                _tri(h-sides,next,next-sides)
    var center:=_put(Vector3(0.,1.,0.),Vector3.UP,Vector2.ZERO,Color(.89,.18 if type==0 else .88,0.))
    for j in sides:_tri(center,sides*3+j,sides*3+(j+1)%sides)

func _spruce() -> void:
    var bark:=Color("#473f36")
    for j in 6:
        var a:=TAU*j/6.
        var radial:=Vector3(cos(a),0.,sin(a))
        var k:=_put(radial*.047,radial,Vector2.ZERO,bark)
        _put(Vector3.UP*.94+radial*.009,radial,Vector2(.6,0.),bark)
        var next:=(j+1)%6*2
        _tri(k,k+1,next)
        _tri(next,k+1,next+1)
    for layer in 12:
        var height:=.17+layer*.069
        var span:=.32*pow(1.05-height,.73)
        var col:=Color("#173933").lerp(Color("#558061"),height*.83)
        for arm in 7:
            var a:=float(arm)*TAU/7.+layer*2.39+_rng.randf_range(-.17,.17)
            var length:=span*_rng.randf_range(.7,1.19)
            var dir:=Vector3(cos(a),0.,sin(a))
            var side:=dir.cross(Vector3.UP)
            var root:=Vector3.UP*(height+.089)
            var tip:=dir*length+Vector3.UP*(height+_rng.randf_range(-.048,.024))
            var mid:=root.lerp(tip,.68)+Vector3.UP*.016
            var normal:=(dir*.44+Vector3.UP).normalized()
            var ink:=col.lerp(Color("#769c6a"),_rng.randf_range(.04,.31))
            var k:=_put(root,normal,Vector2(height,0.),col.darkened(.42))
            _put(mid,normal,Vector2(height,0.),col)
            _put(tip,normal,Vector2(height+.4,0.),ink)
            for s:float in [-1.,1.]:
                var h:=_put(mid+side*length*.33*s-dir*.12*length-Vector3.UP*.07,normal,Vector2(height,0.),col.darkened(.18))
                _put(tip+side*length*.23*s-dir*.09*length-Vector3.UP*.046,normal,Vector2(height,0.),ink)
                _tri(k,h,k+1)
                _tri(k+1,h,h+1)
                _tri(k+1,h+1,k+2)

func _tuft(kind:int) -> void:
    var flower:=kind==5
    var reed:=kind==6
    for j in (9 if not reed else 12):
        var a:=j*2.4
        var dir:=Vector3(cos(a),0.,sin(a))
        var side:=dir.cross(Vector3.UP)*(.014 if reed else .011)
        var base:=dir*_rng.randf_range(.012,.139)
        var high:=_rng.randf_range(.53,.98)
        var mid:=base+Vector3.UP*high*.55+dir*.035
        var top:=base+Vector3.UP*high+dir*_rng.randf_range(.062,.182)
        var ink:=Color("#7fa25c").lerp(Color("#d1cf88"),_rng.randf()*.72)
        if reed:ink=ink.lerp(Color("#519e87"),.49)
        var n:=(Vector3.UP+dir*.32).normalized()
        var i:=_put(base-side,n,Vector2.ZERO,Color("#304f2a"))
        _put(base+side,n,Vector2.ZERO,Color("#304f2a"))
        _put(mid-side*.77,n,Vector2(.36,0.),ink.darkened(.28))
        _put(mid+side*.77,n,Vector2(.36,0.),ink.darkened(.24))
        _put(top,n,Vector2(.93,0.),ink)
        _tri(i,i+1,i+2)
        _tri(i+1,i+3,i+2)
        _tri(i+2,i+3,i+4)
        if flower and j%3==0:
            var petal:=Color("#eaf5db") if j!=3 else Color("#9fc6fb")
            var k:=_put(top,n,Vector2(.93,1.),Color("#edd980"))
            for h in 10:
                var phi:=TAU*h/10.
                var d:=Vector3(cos(phi),0.,sin(phi))
                var q:=top+d*(.045 if h%2==0 else .022)+Vector3.UP*(.047 if h%2==0 else .028)
                _put(q,n,Vector2(.93,1.),petal)
                _tri(k,k+1+h,k+1+(h+1)%10)

func _cliffs() -> void:
    # Notched basalt shelves back the two spillways. The center stays open
    # to the distant pass between the two stepped escarpments.
    for source:Vector4 in [Vector4(-4.5,-16.8,6.9,4.4),Vector4(5.,-19.,9.4,3.1)]:
        var x:=source.x
        var z:=source.y
        var h:=source.z
        _place(2,x,-1.,z-2.05,source.w*.82,h+.95,2.03,0.)
        for j in 11:
            var dx:=(j-5)*source.w*.104
            _place(2,x+dx,-.57,z-.84,.46,h+.47+_rng.randf_range(-.1,.035),.77,_rng.randf_range(-.13,.13))
        _place(2,x,-1.,z-5.62,source.w*.87,h+.83,3.57,0.)
        for sign_x:float in [-1.,1.]:
            for shelf in 4:
                var edge:=x+sign_x*(source.w*.56+1.08+.31*sin(shelf*2.7))
                _place(2,edge,-1.,z-1.91-shelf*1.72,1.39,h+2.65+.95*sin(x+shelf),1.68,.14)
            for j in 8:
                var dx:=sign_x*(source.w*.52+1.09+j*.78)
                if sign_x*x<0. and sign_x*(x+dx)>.55:continue
                var front:=z+sin(j*.97)+j*.34
                var top:=h+_rng.randf_range(-1.6,2.9)+2.25*sin(j*.8)
                _place(2,x+dx,-.6,front-1.6,1.18,top+1.,2.34,_rng.randf_range(-.21,.21))
                _place(1,x+dx,-.6,front+.7,1.13,top*_rng.randf_range(.23,.66),1.53,.39)
                if j%2==1:_place(3,x+dx,top-.32,front-1.85,3.1,4.8,3.1,j*2.7)
            for j in 16:
                var size:=_rng.randf_range(.19,1.19)
                var px:=x+sign_x*(source.w*.56+_rng.randf_range(.51,3.29))
                var pz:=z+_rng.randf_range(1.,3.86)
                if Vector2(px,pz).length()<13.65 or (sign_x*x<0. and sign_x*px>1.):continue
                _place(1,px,-.32,pz,size,size*1.35,size*.85,j*.5)
    for j in 94:
        var a:=_rng.randf_range(-1.5,1.5)
        var radius:=_rng.randf_range(18.5,31.)
        var x:=sin(a)*radius
        var z:=-cos(a)*radius
        if absf(x)<10.3 and z> -23.:continue
        var h:=_rng.randf_range(3.,10.)+maxf(-z-16.,0.)*.63
        _place(2,x,-.91,z,2.61,h,2.11,a+_rng.randf_range(-.33,.33))

func _plant(stone:Material,green:Material) -> void:
    for j in 7:_plots.append([])
    _cliffs()
    # Broad, almost submerged stepping slabs across the shallower branch.
    var mid:=_river(-2.7).x
    for j in 9:
        var x:=mid+(j-4)*.509
        var z:=-2.7+.079*sin(j*2.54)
        _place(0,x,-.265,z,.286,.268+_rng.randf_range(.0,.009),.47,.15*sin(j))
    for j in 900:
        var z:=_rng.randf_range(-13.,17.)
        var r:=_river(z)
        var side:=-1. if _rng.randf()<.5 else 1.
        var offset:=_rng.randf_range(-.51,.49)
        var x:=r.x+side*(r.z+offset) if j%2==0 else r.y+side*(r.w+offset)
        var d:=_bank(x,z,r)
        if d<-.67 or _trail(x,z)<.69 or (absf(z-1.)<1.17 and x>1.1 and x<6.):continue
        var size:=.033+.265*pow(_rng.randf(),4.)
        var y:=_elevation(x,z,d)
        _place(j%2,x,maxf(-.118,y)-size*.48,z,size,size*_rng.randf_range(.62,1.31),size*_rng.randf_range(.55,1.29),j*2.37)
    for j in 184:
        var z:=_rng.randf_range(-10.,12.)
        var x:=.53*sin(.55*(z-3.))+_rng.randf_range(-.48,.48)
        if j%2==0:
            x=_rng.randf_range(-11.,11.)
            z=(1. if x>0. else -2.7)+_rng.randf_range(-.39,.39)
        if _bank(x,z,_river(z))<.38 or (absf(z-1.)<1.3 and x>1. and x<6.2):continue
        var size:=_rng.randf_range(.033,.196)
        _place(0,x,-.059,z,size,.062+.006*sin(j),size*.69,j*1.81)
    for j in 300:
        var a:=_rng.randf_range(-1.98,1.98)
        var radius:=_rng.randf_range(15.7,51.)
        var x:=radius*sin(a)
        var z:=-radius*cos(a)
        if absf(x)<10.7 and z> -22.:continue
        if z> -1. and absf(x)<18.6:continue
        var d:=_bank(x,z,_river(z))
        if d<1.9:continue
        var y:=_elevation(x,z,d)
        var h:=_rng.randf_range(2.6,9.3)
        _place(3,x,y-.49,z,h*.78,h,h*.78,j*2.4)
    for j in 3700:
        var x:=_rng.randf_range(-16.,16.)
        var z:=_rng.randf_range(-14.,15.)
        var d:=_bank(x,z,_river(z))
        if d<.12 or _trail(x,z)<.53+_rng.randf()*.26:continue
        if x>1. and x<6.3 and absf(z-1.)<1.33:continue
        var patch:=sin(1.58*x+.74*z)+cos(z*2.16)-.48*cos(3.21*x-z)
        var kind:=6 if d<.49 else (5 if patch>1.24 and j%3!=0 else 4)
        var size:=_rng.randf_range(.56,1.19)
        var high:=size*(.32 if kind==6 else .23 if kind==5 else .142)
        _place(kind,x,_elevation(x,z,d)-.025,z,size,high,size,j*2.383)
    _labels=PackedStringArray(["River slate","Lichen stones","Riven basalt","Silver firs","Windgrass","Star gentians","Bank rushes"])
    for j in _plots.size():
        if j<3:_rock(j)
        elif j==3:_spruce()
        else:_tuft(j)
        var group:=MultiMesh.new()
        group.transform_format=MultiMesh.TRANSFORM_3D
        group.mesh=_done(stone if j<3 else green)
        group.instance_count=_plots[j].size()
        var box:=group.mesh.get_aabb()
        var bounds:AABB=_plots[j][0]*box
        for k in group.instance_count:
            var xf:Transform3D=_plots[j][k]
            group.set_instance_transform(k,xf)
            bounds=bounds.merge(xf*box)
        group.custom_aabb=bounds.grow(.2)
        _beds.append(group)
    _plots.clear()


# South crossing. The planks, stone approaches, lashings and fastenings share one draw.
const BR_TIMBER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 plank_pos;
float br_hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.1030,0.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float br_noise(vec2 p) {
    vec2 k=floor(p);
    vec2 t=fract(p);
    t=t*t*(3.0-2.0*t);
    return mix(mix(br_hash(k),br_hash(k+vec2(1.,0.)),t.x),
               mix(br_hash(k+vec2(0.,1.)),br_hash(k+vec2(1.,1.)),t.x),t.y);
}
void vertex() {
    plank_pos=VERTEX;
}
void fragment() {
    vec2 p=plank_pos.xz + plank_pos.y*vec2(0.43,0.87);
    vec3 base=COLOR.rgb;
    float mat_id=UV2.x;
    float seed=UV2.y;
    float damp=1.0-smoothstep(-0.06,0.04,plank_pos.y);
    float rough=0.76;
    float metal=0.0;
    if(mat_id<1.5) {
        vec2 grain = mat_id<0.5 ? p.xy : p.yx;
        grain+=vec2(seed*3.1,seed*11.7);
        float bend=br_noise(grain*vec2(5.,1.7));
        grain.x+=0.016*bend;
        float fiber=br_noise(grain*vec2(94.,4.));
        float vein=br_noise(grain*vec2(32.,2.8));
        float aa=1.0-smoothstep(0.003,0.025,fwidth(grain.x));
        float rings=sin(grain.x*290.+vein*6.+bend*3.);
        base*=0.73+vein*0.49+aa*(0.1*rings+(fiber-0.5)*0.43);
        base=mix(base,vec3(0.080,0.108,0.052),0.4*step(0.55,abs(p.y))*smoothstep(0.45,0.76,bend));
    } else if(mat_id<2.5) {
        float stone=br_noise(p*8.0)*0.65+br_noise(p*32.)*0.35;
        base*=0.65+stone*0.69;
        base=mix(base,vec3(0.072,0.112,0.048),0.65*smoothstep(0.5,0.72,stone));
        rough=0.92;
    } else if(mat_id<3.5) {
        metal=0.68;
        rough=0.37;
    } else {
        base*=0.83+0.17*sin(seed*6.283185);
    }
    ALBEDO=base*(1.0-0.39*damp);
    ROUGHNESS=rough-0.23*damp;
    METALLIC=metal;
}
"""

func _br_face(st:SurfaceTool, a:Vector3, b:Vector3, c:Vector3, d:Vector3, tint:Color, tag:Vector2) -> void:
    var normal:Vector3=(c-a).cross(b-a).normalized()
    st.set_normal(normal)
    st.set_color(tint)
    st.set_uv2(tag)
    st.add_vertex(a)
    st.add_vertex(b)
    st.add_vertex(c)
    if d!=c:
        st.add_vertex(a)
        st.add_vertex(c)
        st.add_vertex(d)

# Slightly splayed end cuts with a narrow worn arris to catch grazing light.
func _br_piece(st:SurfaceTool, center:Vector3, sx:float, sz:float, depth:float, bevel:float, skew:float, tint:Color, tag:Vector2) -> void:
    var x:=sx*0.5
    var z:=sz*0.5
    var rim:PackedVector3Array=PackedVector3Array([
        Vector3(-x,0,-z),Vector3(x,0,-z+skew),Vector3(x,0,z),Vector3(-x,0,z-skew)])
    var cap:=PackedVector3Array()
    for i in range(4):
        var p:Vector3=rim[i]
        rim[i]=center+p-Vector3.UP*bevel
        cap.append(center+Vector3(p.x-signf(p.x)*bevel,0,p.z-signf(p.z)*bevel))
    _br_face(st,cap[0],cap[1],cap[2],cap[3],tint,tag)
    var down:=Vector3.DOWN*(depth-bevel)
    for i in range(4):
        var j:=(i+1)%4
        _br_face(st,cap[i],rim[i],rim[j],cap[j],tint.lightened(0.033),tag)
        _br_face(st,rim[i],rim[i]+down,rim[j]+down,rim[j],tint.darkened(0.18),tag)
    _br_face(st,rim[3]+down,rim[2]+down,rim[1]+down,rim[0]+down,tint.darkened(0.4),tag)

func _br_round(st:SurfaceTool, top:Vector3, radius:float, depth:float, n:int, color:Color, tag:Vector2) -> void:
    for i in range(n):
        var a:=TAU*float(i)/float(n)
        var b:=TAU*float(i+1)/float(n)
        var p:=top+radius*Vector3(cos(a),0,sin(a))
        var q:=top+radius*Vector3(cos(b),0,sin(b))
        var drop:=Vector3.DOWN*depth
        _br_face(st,top,p,q,q,color,tag)
        _br_face(st,p,p+drop,q+drop,q,color.darkened(0.16),tag)

func _br_wrap(st:SurfaceTool, pos:Vector3) -> void:
    # Three turns of tarred flax, laid on a continuous helix.
    var turns:=54
    var rope:=Color("b8a379").srgb_to_linear()
    for i in range(turns):
        var a:=TAU*float(i)/18.0
        var b:=TAU*float(i+1)/18.0
        var u:=Vector3(cos(a),0,sin(a))
        var v:=Vector3(cos(b),0,sin(b))
        var pa:=pos+u*0.094+Vector3.UP*(0.123+0.026*float(i)/18.0)
        var pb:=pos+v*0.094+Vector3.UP*(0.123+0.026*float(i+1)/18.0)
        for j in range(4):
            var t:=-PI*0.5+PI*float(j)/4.0
            var h:=t+PI*0.25
            var p:=pa+0.014*(cos(t)*u+sin(t)*Vector3.UP)
            var q:=pb+0.014*(cos(t)*v+sin(t)*Vector3.UP)
            var r:=pb+0.014*(cos(h)*v+sin(h)*Vector3.UP)
            var s:=pa+0.014*(cos(h)*u+sin(h)*Vector3.UP)
            _br_face(st,p,q,r,s,rope,Vector2(4.0,float(i)*0.34+float(j)*0.12))

func _bridge() -> void:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rng:=RandomNumberGenerator.new()
    rng.seed=160548
    var oak:=Color("917c5d").srgb_to_linear()
    var spar:=Color("60513e").srgb_to_linear()
    var brass:=Color("b59c64").srgb_to_linear()
    var iron:=Color("425553").srgb_to_linear()
    var stone:=Color("828777").srgb_to_linear()
    var deck_width:=3.56
    var step_x:=deck_width/19.0
    for i in range(19):
        var x:=(float(i)-9.0)*step_x
        var y:=rng.randf_range(-0.002,0.002)
        var stain:=oak.darkened(rng.randf_range(0.0,0.26))
        _br_piece(st,Vector3(x,y,rng.randf_range(-0.007,0.007)),step_x-0.007,1.63,0.114,0.006,rng.randf_range(-0.012,0.012),stain,Vector2(0,float(i)))
        for side in [-1.0,1.0]:
            var bolt:=Vector3(x+rng.randf_range(-0.013,0.013),y+0.006,0.632*float(side))
            _br_round(st,bolt,0.022,0.01,6,iron,Vector2(3,0))
    for side in [-1.0,1.0]:
        var f:=float(side)
        var lip:=Vector3(0,0.052,0.773*f)
        _br_piece(st,lip,3.55,0.101,0.09,0.009,0.0,spar,Vector2(1,11.0+f))
        _br_piece(st,Vector3(0,-0.096,0.627*f),3.84,0.16,0.16,0.008,0.0,spar,Vector2(1,13.0+f))
        # Narrow bronze straps, oxidised on the outside and polished at the fasteners.
        for x in [-1.32,-0.52,0.52,1.32]:
            var strap:=lip+Vector3(float(x),0.009,0)
            _br_piece(st,strap,0.066,0.112,0.067,0.004,0.0,iron,Vector2(3,0))
            _br_round(st,strap+Vector3.UP*0.005,0.015,0.008,6,brass,Vector2(3,0))
        for j in range(5):
            var paver:=Vector3(f*1.993,rng.randf_range(0.007,0.011),float(j-2)*0.33)
            _br_piece(st,paver,0.414,0.315,0.16,0.015,rng.randf_range(-0.01,0.01),stone.darkened(rng.randf_range(0.0,0.22)),Vector2(2,0))
        for end in [-1.0,1.0]:
            var post:=Vector3(1.656*float(end),0,0.761*f)
            _br_round(st,post+Vector3.UP*0.304,0.094,0.65,12,spar,Vector2(0,14.0+f))
            _br_round(st,post+Vector3.UP*0.294,0.099,0.041,12,iron,Vector2(3,0))
            _br_round(st,post+Vector3.UP*0.315,0.101,0.022,12,brass,Vector2(3,0))
            _br_round(st,post+Vector3.UP*0.322,0.080,0.009,12,iron,Vector2(3,0))
            _br_round(st,post+Vector3.UP*0.327,0.026,0.009,6,brass,Vector2(3,0))
            _br_wrap(st,post)
    var shader:=Shader.new()
    shader.code=BR_TIMBER_SHADER
    var mat:=ShaderMaterial.new()
    mat.shader=shader
    var bridge_mesh:=MeshInstance3D.new()
    bridge_mesh.name="AlderCrossing"
    bridge_mesh.mesh=st.commit()
    bridge_mesh.material_override=mat
    bridge_mesh.position=Vector3(3.55,0,1.0)
    add_child(bridge_mesh)


# The moving coordinate is the time of flight, not the height.
# Equal time intervals spread apart as each ribbon accelerates.
const WF_CASCADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float wf_hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    q += dot(q,q.yzx+19.19);
    return fract((q.x+q.y)*q.z);
}
float wf_n(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(wf_hash(i),wf_hash(i+vec2(1.0,0.0)),f.x),
               mix(wf_hash(i+vec2(0.0,1.0)),wf_hash(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    float layer=UV2.x;
    float seed=UV2.y;
    float clock=TIME+seed;
    vec2 p=UV*2.0-1.0;
    vec3 whitewater=vec3(.79,.94,.96);
    vec3 shade=vec3(.075,.24,.255);
    vec3 lightwater=vec3(.32,.65,.685);
    float alpha=0.0;
    vec3 col=lightwater;
    if (layer<1.5) {
        float t=UV.y;
        float age=t-clock*(.77+.084*fract(seed));
        float w=UV.x+.013*wf_n(vec2(UV.x*8.0,age*3.0))+.005*sin(15.0*t+clock*3.1);
        float flutes=wf_n(vec2(w*17.0,seed));
        float veins=wf_n(vec2(w*65.0+seed,age*4.6));
        float fine=wf_n(vec2(w*192.0+seed,age*17.0));
        float breaks=wf_n(vec2(w*12.0,age*8.0));
        float rim=1.0-smoothstep(.72,1.0,abs(p.x)+(breaks-.5)*.11);
        float streak=.36*veins+.25*fine+.21*breaks+.18*flutes;
        float aeration=smoothstep(.27,.79,streak+.16*t+.12*(1.0-rim));
        float cover=smoothstep(.08,.31,.60*flutes+.28*veins+.12*fine);
        float crest=1.0-smoothstep(.0,.064,abs(t));
        col=mix(shade,lightwater,smoothstep(.06,.68,streak));
        col=mix(col,whitewater,clamp(aeration+.13*crest,0.0,1.0));
        col*=.81+.19*flutes+.22*smoothstep(.70,.86,fine);
        alpha=rim*cover*(.82+.14*aeration);
        if (layer>.5) {
            alpha*=smoothstep(.41,.70,streak)*.82;
            col=mix(col,whitewater,.68);
        }
    } else if (layer<2.5) {
        float r=length(p);
        float eddy=wf_n(p*5.0+vec2(seed,-clock*.93));
        float grain=wf_n(p*29.0+vec2(0.0,-clock*2.6));
        float wave=r+.19*(eddy-.5)+.047*(grain-.5);
        float roll=abs(fract(wave*3.6-clock*.73)-.5);
        float crest=1.0-smoothstep(.018,.087,roll);
        float foam=1.0-smoothstep(.24,.74,wave);
        float fringe=(1.0-smoothstep(.71,.99,wave))*crest;
        col=mix(lightwater,whitewater,clamp(foam+.45*grain+.2*crest,0.0,1.0));
        alpha=clamp(foam*(.77+.23*grain)+fringe*(.26+.56*eddy),0.0,1.0);
    } else {
        float up=UV.y;
        vec2 drift=vec2(p.x*3.7+seed+clock*.32,up*2.8-clock*1.45);
        float cloud=wf_n(drift);
        float spray=wf_n(drift*4.3);
        float edge=1.0-smoothstep(.11,.98,length(vec2(p.x,up))+.32*(cloud-.5));
        float droplets=smoothstep(.74,.97,wf_n(drift*14.0));
        alpha=edge*(.08+.43*cloud+.22*spray+.39*droplets);
        col=mix(vec3(.39,.66,.68),whitewater,.32+.58*spray);
    }
    ALBEDO=col;
    ALPHA=alpha;
}
"""

func _falls() -> void:
    var mat := ShaderMaterial.new()
    var shader := Shader.new()
    shader.code = WF_CASCADE
    mat.shader = shader
    for river: Vector4 in [Vector4(-4.5,-16.8,6.9,4.4), Vector4(5.0,-19.0,9.4,3.1)]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(mat)
        var offset := 0
        var seed := river.x + 7.33
        for layer in range(5):
            var nx := 36 if layer < 2 else 1
            var ny := 23 if layer < 2 else 1
            for j in range(ny+1):
                for i in range(nx+1):
                    var u := float(i)/float(nx)
                    var v := float(j)/float(ny)
                    var a := u*2.0-1.0
                    var p := Vector3(river.x,0.0,river.y)
                    var normal := Vector3.BACK
                    if layer < 2:
                        var t := (float(j)-3.0)/20.0
                        var f := maxf(0.0,t)
                        var over := float(layer)
                        var fold := sin(16.0*u+seed)*.081+cos(45.0*u+seed)*.035+sin(93.0*u)*.021
                        var spread := 1.0-.12*f+.22*f*f+.055*over
                        p.x += a*river.w*.5*spread+f*(.041*sin(u*24.0+seed)+.057*sin(5.0*f+seed))
                        p.y = river.z-(river.z+.20)*f*f+fold*.48+.024*over+.12*minf(0.0,t)
                        p.z += minf(t,0.0)*47.0+f*(1.60+.14*over)+fold*(1.0+f)+.03*over
                        normal = Vector3(0,1.6,2.0*f*river.z).normalized()
                        v = t*5.0 if t<0.0 else t
                    elif layer == 2:
                        p += Vector3(a*river.w*.86,-.049,1.94+(2.0*v-1.0)*2.12)
                        normal = Vector3.UP
                    else:
                        var side := -1.0 if layer == 3 else 1.0
                        p += Vector3(side*river.w*.22+a*river.w*(.51+.16*v),-.074+v*(1.51+.22*side),1.81+v*.93+a*side*.19)
                    st.set_uv(Vector2(u,v))
                    st.set_uv2(Vector2(float(layer),seed+float(layer)*1.216))
                    st.set_normal(normal)
                    st.add_vertex(p)
                    if i>0 and j>0:
                        var k := offset+j*(nx+1)+i
                        for index: int in [k-nx-2,k-1,k,k-nx-2,k,k-nx-1]:
                            st.add_index(index)
            offset += (nx+1)*(ny+1)
        var fall_mesh := MeshInstance3D.new()
        fall_mesh.name = "WestSpill" if river.x < 0.0 else "EastSpill"
        fall_mesh.mesh = st.commit()
        fall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(fall_mesh)
