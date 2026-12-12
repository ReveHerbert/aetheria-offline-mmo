extends Node3D
# A single translucent surface for the seal, seven engraved wind marks,
# paired lancets, travelling ribbons and fragments. The shape is shared
# between all arrivals. Only the small material clock belongs to this cast.
const HUES:=[Color("#85d0d5"),Color("#abc0ff"),Color("#8394fa"),
        Color("#f0e2b9"),Color("#85deb0"),Color("#f4b568")]
const LIFE:=1.
enum { SEAL, INLAY, ARCH, FILIGREE, CURTAIN, RIBBON, FLAKE }
static var _form:ArrayMesh
static var _ink:Shader
var _mat:ShaderMaterial
var _veil:MeshInstance3D
var _elapsed:=0.
var _tool:SurfaceTool
var _next:=0

func open(arrival:bool,look:int,large:bool=false) -> void:
    if is_queued_for_deletion():return
    if not _form:
        _form=_carve()
        _ink=Shader.new()
        _ink.code=LIGHT
    if not _mat:
        _veil=MeshInstance3D.new()
        _veil.name="SevenWinds"
        _veil.mesh=_form
        _veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _veil.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        _veil.custom_aabb=AABB(Vector3(-1.6,-.12,-1.6),Vector3(3.2,3.55,3.2))
        _mat=ShaderMaterial.new()
        _mat.shader=_ink
        _veil.material_override=_mat
        add_child(_veil)
    _veil.scale=Vector3(1.86,1.58,1.86) if large else Vector3.ONE
    _elapsed=0.
    _mat.set_shader_parameter("tint",HUES[clampi(look,0,5)])
    _mat.set_shader_parameter("incoming",arrival)
    _mat.set_shader_parameter("age",0.)
    set_process(true)

func _process(dt:float) -> void:
    if not _mat:
        set_process(false)
        return
    _elapsed+=dt
    if _elapsed>=LIFE:
        set_process(false)
        queue_free()
        return
    _mat.set_shader_parameter("age",_elapsed/LIFE)

func _point(p:Vector3,w:float,t:float,kind:int,phase:float) -> void:
    _tool.set_uv(Vector2(w,t))
    _tool.set_uv2(Vector2(float(kind),phase))
    _tool.add_vertex(p)
    _next+=1

func _quad() -> void:
    for i in [-4,-3,-1,-4,-1,-2]:_tool.add_index(_next+i)

func _strip(curve:PackedVector3Array,width:float,kind:int,phase:float) -> void:
    var last:=curve.size()-1
    for i in curve.size():
        var p:=curve[i]
        var tangent:=curve[maxi(0,i-1)].direction_to(curve[mini(last,i+1)])
        var face:=Vector3.UP if kind<=INLAY else Vector3.BACK
        if kind==RIBBON:face=Vector3(p.x,0,p.z).normalized()
        var across:=tangent.cross(face).normalized()*width
        _point(p-across,-1.,i/float(last),kind,phase)
        _point(p+across,1.,i/float(last),kind,phase)
        if i:_quad()

func _ray(a:float) -> Vector3:
    return Vector3(cos(a),0,sin(a))

func _seal() -> void:
    var up:=Vector3.UP*.036
    for j in 2:
        var loop:=PackedVector3Array()
        for i in 97:
            var a:=TAU*i/96.
            var r:=.818 if j==0 else .981+.019*cos(14.*a)
            loop.append(up+_ray(a)*r)
        _strip(loop,.069 if j==0 else .036,SEAL,float(j))
    for j in 7:
        var a:=TAU*j/7.
        var axis:=_ray(a)
        var side:=axis.cross(Vector3.UP)
        var mark:=PackedVector3Array()
        for offset:Vector2 in [Vector2(.644,0),Vector2(.899,.089),Vector2(1.143,0),
                Vector2(.899,-.089),Vector2(.644,0)]:
            mark.append(up+axis*offset.x+side*offset.y)
        _strip(mark,.029,INLAY,a)
        var arc:=PackedVector3Array()
        for i in 13:
            var t:=i/12.
            arc.append(up+_ray(a+lerpf(.145,TAU/7.-.145,t))*(.896-.188*sin(PI*t)))
        _strip(arc,.025,INLAY,a+1.)

func _arch() -> void:
    # The ribs curve inward to a single cusp. An inner pair of ribs folds
    # back at the shoulder in the shape of the college's shell galleries.
    for sign_x:float in [-1.,1.]:
        var rib:=PackedVector3Array()
        var scroll:=PackedVector3Array()
        for j in 41:
            var t:=j/40.
            var height:=.047+2.581*t
            var span:=.81+.121*sin(PI*t)-.81*pow(t,4.24)
            rib.append(Vector3(sign_x*span,height,-.29))
            var fold:=.078+.105*pow(sin(PI*t),2.)+.105*pow(sin(TAU*t),2.)
            scroll.append(Vector3(sign_x*(span*(1.-fold)),height*.966,-.308))
            if sign_x<0.:
                _point(Vector3(-span,height,-.489),-1.,t,CURTAIN,0.)
                _point(Vector3(span,height,-.489),1.,t,CURTAIN,0.)
                if j:_quad()
        _strip(rib,.106,ARCH,0.)
        _strip(scroll,.048,FILIGREE,1.)
        var crest:=PackedVector3Array()
        for p:Vector2 in [Vector2(.0,2.27),Vector2(.123,2.535),Vector2(.0,2.814)]:
            crest.append(Vector3(sign_x*p.x,p.y,-.282))
        _strip(crest,.04,FILIGREE,2.)

func _carve() -> ArrayMesh:
    _tool=SurfaceTool.new()
    _tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    _next=0
    _seal()
    _arch()
    for j in 3:
        var path:=PackedVector3Array()
        for i in 65:
            var t:=i/64.
            var a:=TAU*(j/3.+t*.74)
            path.append(_ray(a)*(.85-.194*sin(PI*t))+Vector3.UP*(.05+t*2.52))
        _strip(path,.096 if j==0 else .062,RIBBON,j/3.)
    for j in 37:
        var phase:=fposmod(j*.618033989,1.)
        var p:=_ray(j*2.399963)*(.599+.49*fposmod(j*.2789,1.))
        for k in 4:
            var u:=(k%2)*2.-1.
            var v:=floorf(k*.5)
            _point(p+Vector3(.028*u,.139*v,0),u,v,FLAKE,phase)
        _quad()
    var mesh:=_tool.commit()
    _tool=null
    return mesh

const LIGHT:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform vec4 tint:source_color;
uniform bool incoming;
uniform float age;
varying float weight;
varying float gold;
varying float kind;
vec2 turn(vec2 p,float a){
    float c=cos(a),s=sin(a);
    return vec2(p.x*c-p.y*s,p.x*s+p.y*c);
}
void vertex(){
    kind=UV2.x;
    float phase=UV2.y;
    float flow=incoming?1.-age:age;
    float reveal=smoothstep(.0,.27,age)*(1.-smoothstep(.59,1.,age));
    float sweep=smoothstep(.045,.852,flow);
    float pulse=exp(-75.*(age-.426)*(age-.426));
    float width=.075+.925*(incoming?smoothstep(0.,.39,age):1.-smoothstep(.58,1.,age));
    weight=reveal;
    gold=.0;
    vec3 p=VERTEX;
    if(kind<1.5){
        float radius=.33+.67*smoothstep(0.,.266,age)+.17*smoothstep(.58,1.,age);
        p.xz=turn(p.xz,flow*.59)*radius;
        weight*=.8+.35*pulse;
        gold=kind>.5?.91:.17*phase;
    }else if(kind<4.5){
        p.x*=width*(1.+.083*pulse);
        p.y*=.77+.23*reveal;
        weight*=.77+.51*pulse;
        gold=kind>2.5&&kind<3.5?.92:.08;
    }else if(kind<5.5){
        p.xz=turn(p.xz,-flow*2.52)*width;
        weight*=.86*(1.-smoothstep(.04,.31,abs(UV.y-sweep+.085*phase)));
        gold=phase;
    }else{
        float local=clamp(flow*1.35-phase*.35,.0,1.);
        p.xz=turn(p.xz,flow*(1.16+phase))*width;
        p.y+=local*(1.64+1.29*phase);
        weight*=1.24*sin(3.141593*local);
        gold=step(.49,phase);
    }
    // Rotate around the vertical axis only, so the seal rests on the floor
    // and both sides of the arch frame the traveller from any viewing angle.
    vec3 cam=(vec4(INV_VIEW_MATRIX[2].xyz,.0)*MODEL_MATRIX).xyz;
    vec2 forward=normalize(cam.xz+vec2(.0,.00001));
    p.xz=p.x*vec2(forward.y,-forward.x)+p.z*forward;
    VERTEX=p;
}
void fragment(){
    float edge=abs(UV.x);
    float thread=exp(-92.*edge*edge);
    float halo=exp(-4.3*edge*edge);
    float coverage=.79*thread+.27*halo;
    if(kind>3.5&&kind<4.5){
        float falloff=smoothstep(.0,.16,UV.y)*(1.-smoothstep(.84,1.,UV.y));
        float mist=sin(21.*UV.x+2.21*sin(UV.y*5.31+age*7.7));
        coverage=(.078+.053*mist*mist+.127*edge)*falloff*(1.-smoothstep(.81,1.,edge));
    }else if(kind>5.5){
        float d=edge+abs(UV.y*2.-1.);
        coverage=1.-smoothstep(.05,.91,d);
    }
    vec3 hue=mix(tint.rgb,vec3(1.,.693,.297),gold);
    vec3 pearl=mix(hue,vec3(1.,.952,.806),thread*.46);
    ALBEDO=pearl*1.18;
    ALPHA=clamp(weight*coverage,.0,1.);
}
"""
