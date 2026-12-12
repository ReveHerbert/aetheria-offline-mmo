extends Node3D
# Position the node in the archive frame. ENTRY is the center of the
# brass floor inlay, in front of the threshold. It is also the interaction point.
const ENTRY:=Vector3(0.,0.,-7.4)
const SILL:=Vector3(0.,0.,-9.83)
const NIGHT:=Color("#1a3043")
const REEF:=Color("#355266")
const LAPIS:=Color("#296575")
const PALE:=Color("#bbd2d7")
const SALT:=Color("#869da9")
const GILT:=Color("#d6b273")
const LAMP:=Color("#ffdb91")
const TIDE:=Color("#73e4d7")
const GLASS:=Color("#52a5bb")
const UP:=Vector3.UP
const SIDE:=Vector3.RIGHT
const FACE:=Vector3.BACK
static var _stone:ArrayMesh
static var _mist:ArrayMesh
var _tool:SurfaceTool
var _count:=0

func _ready() -> void:
    name="DoorOfSevenTides"
    if _stone==null:
        _start()
        for hand:float in [-1.,1.]:
            _column(hand)
            _vault(hand)
        _rose()
        _seal()
        _stone=_finish(STONE)
        _start()
        _curtain()
        _mist=_finish(VEIL)
        _tool=null
    for m:ArrayMesh in [_stone,_mist]:
        var part:=MeshInstance3D.new()
        part.name="GildedArchivolt" if m==_stone else "Waterglass"
        part.mesh=m
        if m==_mist:
            part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
            part.extra_cull_margin=.15
        add_child(part)

func _start() -> void:
    _tool=SurfaceTool.new()
    _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    _count=0

func _finish(code:String) -> ArrayMesh:
    var mat:=ShaderMaterial.new()
    mat.shader=Shader.new()
    mat.shader.code=code
    _tool.set_material(mat)
    return _tool.commit()

func _v(p:Vector3,n:Vector3,dye:Color,metal:float,light:float) -> void:
    _tool.set_color(dye.srgb_to_linear())
    _tool.set_normal(n)
    _tool.set_uv(Vector2(metal,light))
    _tool.add_vertex(p)
    _count+=1

func _quad(w:int) -> void:
    var i:=_count-1
    _tool.add_index(i-w-1)
    _tool.add_index(i-1)
    _tool.add_index(i)
    _tool.add_index(i)
    _tool.add_index(i-w)
    _tool.add_index(i-w-1)

func _line(path:PackedVector3Array,r:float,hue:Color,metal:=.18,glow:=.0,facets:=6,tip:=1.) -> void:
    var last:=path.size()-1
    var guide:=Vector3.FORWARD
    if absf(guide.dot(path[0].direction_to(path[1])))>.922:guide=UP
    for j in path.size():
        var d:=path[maxi(0,j-1)].direction_to(path[mini(last,j+1)])
        var u:=d.cross(guide).normalized()
        guide=u.cross(d)
        var thick:=r*lerpf(1.,tip,j/float(last))
        for i in facets+1:
            var a:=TAU*i/facets
            var n:=u*cos(a)+guide*sin(a)
            _v(path[j]+n*thick,n,hue,metal,glow)
            if j and i:_quad(facets+1)

func _bow(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r:float,hue:Color,metal:=.18,glow:=.0,tip:=1.) -> void:
    var path:=PackedVector3Array()
    for i in 15:path.append(a.bezier_interpolate(b,c,d,i/14.))
    _line(path,r,hue,metal,glow,7,tip)

func _ring(p:Vector3,u:Vector3,v:Vector3,r:float,hue:Color,metal:=.63,glow:=.0,steps:=48) -> void:
    var path:=PackedVector3Array()
    for i in steps+1:
        var a:=TAU*i/steps
        path.append(p+u*cos(a)+v*sin(a))
    _line(path,r,hue,metal,glow)

func _gem(p:Vector3,size:Vector3,hue:Color,glow:=.7) -> void:
    for j in 4:
        var r:float=[.003,.92,1.,.003][j]
        var y:float=[-1.,-.14,.19,1.][j]
        for i in 8:
            var a:=TAU*i/7.+j*.22
            var d:=Vector3(cos(a)*r,y,sin(a)*r)
            _v(p+d*size,(d/size).normalized(),hue,.34,glow)
            if i and j:_quad(8)

func _turn(center:Vector3,rows:Array,facets:=20) -> void:
    for j in rows.size():
        var row:Array=rows[j]
        var previous:Array=rows[maxi(0,j-1)]
        var following:Array=rows[mini(rows.size()-1,j+1)]
        var dy:float=following[0]-previous[0]
        var dr:float=following[1]-previous[1]
        var dye:Color=row[2]
        for i in facets+1:
            var a:=TAU*i/facets
            var ray:=Vector3(cos(a),0,sin(a))
            var p:Vector3=center+UP*row[0]+ray*row[1]
            _v(p,(dy*ray-dr*UP).normalized(),dye,.79 if dye==GILT else .22,.0)
            if j and i:_quad(facets+1)

func _column(hand:float) -> void:
    var root:=SILL+SIDE*(1.384*hand)
    _turn(root,[[-.062,.354,NIGHT],[.005,.354,NIGHT],[.082,.362,REEF],[.107,.351,SALT],
        [.121,.327,GILT],[.188,.288,NIGHT],[.258,.28,LAPIS],[.287,.305,SALT],
        [.33,.296,PALE],[.346,.252,GILT],[.431,.224,REEF],[.503,.241,SALT],
        [.536,.224,PALE],[.56,.21,GILT],[.605,.16,NIGHT],
        [1.667,.16,REEF],[1.726,.207,GILT],[1.758,.212,PALE],[1.794,.214,NIGHT],
        [1.935,.293,REEF],[1.957,.329,GILT],[2.034,.336,SALT],[2.066,.291,PALE],[2.09,.006,NIGHT]],16)
    # Twisted fluting, thin gilded spines and leaf capitals.
    for i in 9:
        var path:=PackedVector3Array()
        var a:=TAU*i/9.
        for j in 15:
            var q:=a+hand*.58*j/14.
            path.append(root+UP*(.512+1.273*j/14.)+Vector3(cos(q),0,sin(q))*.166)
        _line(path,.035,PALE if i%3==0 else SALT,.32,.0,5)
        var ray:=Vector3(cos(a),0,sin(a))
        var tip:=root+UP*2.045+ray*.323
        _bow(root+ray*.171+UP*1.72,root+ray*.343+UP*1.774,tip+ray*.078-UP*.033,tip,.046,
            LAPIS if i%2 else GILT,.58,.0,.13)
    for i in 3:
        var y:=.736+.389*i
        _ring(root+UP*y,SIDE*.198,FACE*.198,.014,GILT,.84,.0,24)
    var lantern:=root+Vector3(hand*.302,1.476,.161)
    _bow(root+UP*1.68,lantern+UP*.305,lantern+UP*.275+SIDE*hand*.183,lantern+UP*.156,.031,GILT,.81)
    _gem(lantern,Vector3(.087,.174,.087),LAMP,1.34)
    for i in 4:
        var a:=TAU*i/4.
        var out:=Vector3(cos(a),0,sin(a))*.182
        _bow(lantern-UP*.18,lantern+out-UP*.061,lantern+out+UP*.073,lantern+UP*.18,.011,GILT,.81)

func _rib(hand:float,t:float,width:float,rise:float,dz:float) -> Vector3:
    var x:=SIDE*hand*width
    return SILL+FACE*dz+UP*2.012+x.bezier_interpolate(x+UP*(rise*.497),
            x*.488+UP*(rise*.796),UP*rise,t)

func _vault(hand:float) -> void:
    # Deeply recessed voussoirs. The gilded hairline runs across their joints.
    for j in 13:
        var path:=PackedVector3Array()
        for i in 5:path.append(_rib(hand,(j+.013+.974*i/4.)/13.,1.393,2.994,-.02))
        _line(path,.207,REEF.lerp(SALT,.26+.175*sin(2.94*j)),.18,.0,10)
        _gem(path[2]+FACE*.213,Vector3(.038,.052,.025),TIDE if j%3==0 else GILT,.58 if j%3==0 else .03)
    for spec:Array in [[1.112,2.608,.064,.043,TIDE,.53],[1.178,2.706,.034,.084,PALE,.0],
            [1.28,2.864,.16,.026,GILT,.04],[1.47,3.126,.146,.039,GILT,.03],
            [1.574,3.215,.063,.078,PALE,.0],[1.658,3.286,-.053,.052,LAPIS,.0]]:
        var path:=PackedVector3Array()
        for i in 37:path.append(_rib(hand,i/36.,spec[0],spec[1],spec[2]))
        _line(path,spec[3],spec[4],.77 if spec[4]==GILT else .28,spec[5])
    var foot:=SILL+Vector3(hand*1.486,1.984,0)
    var end:=SILL+Vector3(hand*1.756,3.963,-.174)
    _bow(foot,foot+SIDE*hand*.648+UP*.486,end+SIDE*hand*.636-UP*.626,end,.144,SALT,.28,.0,.047)
    _bow(foot+FACE*.057,foot+SIDE*hand*.386+UP*.638,end+SIDE*hand*.279-UP*.705,end,.066,GILT,.72,.0,.076)
    _bow(foot,foot+UP*.352,foot+SIDE*hand*.558+UP*.913,end,.036,GLASS,.46,.51,.21)
    # Join the circular window to the two shoulders of the pointed arch.
    var p:=SILL+Vector3(hand*1.144,2.05,.076)
    var q:=SILL+Vector3(0,3.02,.105)
    _bow(p,p+UP*.59,q+SIDE*hand*.477-UP*.16,q,.052,PALE)
    _bow(p+FACE*.066,p+UP*.603+FACE*.066,q+SIDE*hand*.453-UP*.192+FACE*.066,q+FACE*.053,.014,GILT,.81)
    var eye:=SILL+Vector3(.529*hand,3.646,.074)
    _bow(eye,eye+SIDE*.29*hand+UP*.12,_rib(hand,.584,1.16,2.68,.04),_rib(hand,.749,1.16,2.68,.04),.035,SALT)

func _rose() -> void:
    var p:=SILL+Vector3(0.,3.612,.123)
    _ring(p,SIDE*.589,UP*.589,.056,REEF)
    _ring(p+FACE*.045,SIDE*.641,UP*.641,.019,GILT)
    _ring(p+FACE*.051,SIDE*.545,UP*.545,.016,LAMP,.47,.29)
    for j in 7:
        var a:=j*TAU/7.
        var u:=UP*cos(a)+SIDE*sin(a)
        var v:=SIDE*cos(a)-UP*sin(a)
        var start:=p+u*.124
        var tip:=p+u*.546
        for sign_x:float in [-1.,1.]:
            var brim:=v*sign_x
            _bow(start,start+brim*.115,tip+brim*.253-u*.136,tip,.021,PALE,.41)
            _bow(start+FACE*.018,start+brim*.077,tip+brim*.177-u*.157,tip+FACE*.018,.008,GILT,.79)
        _gem(p+u*.354,Vector3(.059,.069,.061),TIDE if j%2 else GLASS,.74)
        _gem(p+u*.594+FACE*.071,Vector3(.04,.04,.05),LAMP,.54)
    _ring(p,SIDE*.131,UP*.131,.025,GILT,.71,.12,24)
    _gem(p,Vector3(.104,.164,.102),LAMP,.89)
    var crest:=SILL+UP*5.046+FACE*.227
    _gem(crest,Vector3(.138,.304,.083),GILT,.04)
    _gem(crest+FACE*.071,Vector3(.078,.173,.086),TIDE,1.08)
    for hand:float in [-1.,1.]:
        _bow(p+UP*.605,p+UP*.863+SIDE*.387*hand,crest-UP*.4+SIDE*.141*hand,crest,.046,PALE,.31,.0,.39)

func _seal() -> void:
    var p:=ENTRY+UP*.021
    _ring(p,SIDE*.808,FACE*.808,.022,GILT,.74,.046,56)
    _ring(p,SIDE*.744,FACE*.744,.012,TIDE,.37,.756,56)
    _ring(p,SIDE*.227,FACE*.227,.021,PALE,.53,.23,28)
    for j in 7:
        var a:=TAU*j/7.-PI*.5
        var ray:=Vector3(cos(a),0,sin(a))
        var edge:=ray.cross(UP)
        for hand:float in [-1.,1.]:
            var d:=edge*hand
            _bow(p+ray*.233,p+ray*.29+d*.068,p+ray*.51+d*.198,p+ray*.742,.012,GILT,.76,.14)
        _gem(p+ray*.582,Vector3(.031,.012,.048),TIDE,.65)
    _gem(p,Vector3(.105,.023,.144),LAMP,.76)

func _curtain() -> void:
    # Keep the college's suspended meridian visible through the central glass.
    for j in 29:
        var t:=j/28.
        var span:=1.15*(1.-pow(maxf(.0,(t-.681)/.319),2.88))
        for i in 13:
            var u:=(i-6)/6.
            _v(SILL+Vector3(u*span,-.032+t*3.076,-.214-.129*(1.-u*u)),FACE,GLASS,u,t)
            if i and j:_quad(13)

const STONE:="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 rest;
void vertex(){rest=VERTEX;}
float hash(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
    vec3 n=dot(NORMAL,VIEW)<0.?-NORMAL:NORMAL;
    vec2 q=rest.xy+rest.z*vec2(.52,-.72);
    float patina=grain(q*6.92);
    float hewn=grain(q*23.4+patina);
    float salt=grain(q*69.1+hewn);
    float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
    vec3 dye=COLOR.rgb*(.54+.46*hewn+.24*patina+.19*salt);
    dye=mix(dye,vec3(.033,.117,.109),UV.x*.41*smoothstep(.61,.86,patina+.21*(hewn-.5)));
    float pulse=.78+.18*sin(1.75*TIME-2.95*rest.y+.7*rest.x);
    ALBEDO=OUTPUT_IS_SRGB?pow(dye,vec3(.4545)):dye;
    EMISSION=COLOR.rgb*(.038+UV.y*(pulse+.32*rim));
    METALLIC=UV.x;
    ROUGHNESS=clamp(.78-.54*UV.x+.22*(hewn-.5),.18,.86);
    SPECULAR=.34;
    NORMAL=n;
}
"""
const VEIL:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
    float u=UV.x,y=UV.y;
    float inside=1.-u*u;
    float t=.49*TIME;
    float flow=u*12.+.63*sin(7.*u+3.*y-t)+.3*sin(16.*y+t);
    float wave=sin(flow+1.21*sin(t+4.4*y))+.45*sin(flow*2.27-2.62*t+9.4*y);
    float silk=1.-smoothstep(.0,.29,abs(wave));
    float edge=pow(abs(u),3.);
    float base=1.-smoothstep(.0,.24,y);
    vec2 at=vec2(13.*u,18.*y-t*1.89);
    float seed=fract(sin(dot(floor(at),vec2(22.7,51.13)))*5147.);
    float dotlight=1.-smoothstep(.003,.101,length(fract(at)-.5));
    float filament=(.21+.79*edge)*silk;
    float glow=.34*filament+.48*edge+.41*base;
    vec3 light=mix(vec3(.026,.111,.166),vec3(.245,.869,.76),glow);
    light+=vec3(.86,.694,.42)*dotlight*step(.79,seed);
    ALBEDO=light;
    ALPHA=clamp(.14+.34*edge+.22*base+filament*.36+.53*dotlight*step(.79,seed),.0,.83);
}
"""
