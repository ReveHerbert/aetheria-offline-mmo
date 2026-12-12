extends Node3D
# Center is relative to StillwaterCollege. All vertices below are in lake space.
const FINISH:=preload("res://code/college_lake.gdshader")
const BANK:=Vector2(15.5,17.)
const WATER:=Vector2(8.5,7.25)
const LEVEL:=-.16
const Plan:=preload("res://code/college_plan.gd")
const WEST:=Vector2(-Plan.WOOD.x,0.)
const N:=176
enum { GRASS, SHALE, POOL, PAD, PETAL, POLLEN }
static var coast:ArrayMesh
static var breeze:ArrayMesh
var tool:SurfaceTool
var count:=0
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
    name="Moonwater"
    position=Plan.WOOD
    if not coast:
        rng.seed=7356127
        _begin()
        _island()
        _stones()
        _pond()
        _garden()
        var finish:=ShaderMaterial.new()
        finish.shader=FINISH
        tool.set_material(finish)
        coast=tool.commit()
        _begin()
        _mist()
        tool.set_material(_haze_material())
        breeze=tool.commit()
        tool=null
    for mesh:ArrayMesh in [coast,breeze]:
        var layer:=MeshInstance3D.new()
        layer.mesh=mesh
        layer.name="WaterAndShore" if mesh==coast else "NightAir"
        layer.extra_cull_margin=.15 if mesh==coast else 4.7
        if mesh==breeze:layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(layer)

func _begin() -> void:
    tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    count=0

func _put(p:Vector3,n:Vector3,c:Color,kind:int,uv:=Vector2.ZERO,seed:=0.) -> int:
    tool.set_normal(n)
    tool.set_color(c)
    tool.set_uv(uv)
    tool.set_uv2(Vector2(float(kind),seed))
    tool.add_vertex(p)
    count+=1
    return count-1

func _tri(a:int,b:int,c:int) -> void:
    tool.add_index(a)
    tool.add_index(b)
    tool.add_index(c)

func _link(width:int) -> void:
    var i:=count-1
    _tri(i-width-1,i-1,i)
    _tri(i-width-1,i,i-width)

func _at(p:Vector2,y:float) -> Vector3:
    return Vector3(p.x,y,p.y)

func _ring(a:float) -> Vector2:
    return Vector2(cos(a),sin(a))

func _island() -> void:
    # Keep the grass just underneath the stone terrace
    # until its last inlaid edge has passed. The rest of the turf stays level.
    for j in 17:
        for i in N+1:
            var a:=TAU*i/N
            var ray:=_ring(a)
            var flat:Vector2
            var y:=0.
            var slope:=0.
            if j<3:
                flat=ray*WATER*([.938,.995,.999][j])
                y=[-.85,-.246,-.076][j]
                slope=[-1.6,-1.23,-.76][j]
            elif j<=12:
                flat=ray*WATER.lerp(BANK,(j-3)/9.)
            else:
                var edge:=.11*sin(23.*a)+.15*sin(7.*a+.9)+.083*cos(41.*a)
                flat=ray*(BANK+Vector2.ONE*([.14,.28,.13,-.39][j-13]+edge))
                y=[-.13,-.49,-1.14,-2.36][j-13]
                slope=[.91,2.4,4.1,8.][j-13]
            y-=.027*(1.-smoothstep(Plan.TERRACE+.06,Plan.TERRACE+.40,flat.distance_to(WEST)))
            var n:=_at(ray*slope,1.).normalized()
            var k:=clampf(y*-.85,0.,1.)
            var c:=Color("#4c7652").lerp(Color("#273743"),k)
            _put(_at(flat,y),n,c,GRASS,Vector2(float(j),0.))
            if i and j:_link(N+1)

func _stone(p:Vector3,r:Vector3,angle:float) -> void:
    var yaw:=Basis(Vector3.UP,angle)
    var phase:=rng.randf_range(0.,TAU)
    var base:=Color("#3b4a4b").lerp(Color("#839280"),rng.randf()*.71)
    const SEG:=9
    for j in 5:
        var w:float=[.63,.98,1.,.71,.002][j]
        var h:float=[-.89,-.42,.25,.78,.96][j]
        for i in SEG+1:
            var a:=TAU*i/SEG
            var radial:=w*(1.+.12*sin(3.*a+phase)+.087*cos(5.*a-phase))
            var d:=Vector3(cos(a)*radial,h+.165*w*sin(a*2.+phase),sin(a)*radial)
            var n:Vector3=(yaw*(Vector3(d.x,h*1.25,d.z)/r)).normalized()
            var q:Vector3=p+yaw*(d*r)
            _put(q,n,base,SHALE,Vector2(0,h),phase)
            if i and j:_link(SEG+1)

func _stones() -> void:
    for edge in 2:
        for j in (20 if edge else 16):
            var a:=TAU*(j+rng.randf()*.54)/(20. if edge else 16.)
            var axis:=BANK if edge else WATER
            var cluster:=rng.randf_range(.24,.91) if edge else rng.randf_range(.17,.48)
            for i in rng.randi_range(3,6):
                var b:=a+.027*i+.008*sin(3.*i+a)
                var ray:=_ring(b)
                var at:=axis*ray+ray*(rng.randf_range(-.04,.23) if edge else rng.randf_range(-.39,.025))
                if at.distance_to(WEST)<Plan.TERRACE+.42:continue
                var size:=cluster*(1. if i==0 else rng.randf_range(.31,.78))
                var radii:=Vector3(size*.73,size*(.95 if edge else .48),size*1.23)
                _stone(_at(at,-.155 if edge else -.108),radii,-b+.27*sin(i*1.55))

func _pond() -> void:
    var center:=_put(Vector3.UP*LEVEL,Vector3.UP,Color.WHITE,POOL)
    for j in range(1,20):
        for i in N+1:
            var ray:=_ring(TAU*i/N)
            var p:=ray*WATER*(j/19.)
            var index:=_put(_at(p,LEVEL),Vector3.UP,Color.WHITE,POOL)
            if i:
                if j==1:_tri(center,index-1,index)
                else:_link(N+1)

func _pad(p:Vector3,r:float,phase:float) -> void:
    const STEPS:=22
    var c:=Color("#235443").lerp(Color("#699350"),rng.randf()*.72)
    var center:=_put(p,Vector3.UP,c,PAD,Vector2(.5,.5),phase)
    for j in range(1,4):
        var t:=j/3.
        for i in STEPS+1:
            var a:=.16+(TAU-.32)*i/STEPS
            var d:=_ring(a+phase)
            var edge:=1.+.053*sin(5.*a+phase)+.03*cos(7.*a)
            var lift:=r*t*t*(.089+.034*sin(3.*a)+.039*sin(4.*a+phase))
            var q:=p+_at(d*(t*r*edge),lift)
            var k:=_put(q,_at(-d*.13*t,1.).normalized(),c,PAD,_ring(a)*(.5*t)+Vector2(.5,.5),phase)
            if i:
                if j==1:_tri(center,k-1,k)
                else:_link(STEPS+1)

func _flower(p:Vector3,r:float,phase:float) -> void:
    # A low copper throat, arched silver outer petals and a tighter crown.
    for row in 2:
        var petals:=9 if row==0 else 6
        for i in petals:
            var a:=TAU*(i+.33*row)/petals+phase
            var ray:=_at(_ring(a),0.)
            var side:=ray.cross(Vector3.UP)
            var length:=r*(1.+.095*sin(4.4*i+phase))
            for j in 6:
                var t:=j/5.
                var half:=length*(.046+.232*sin(t*PI))
                var spine:=p+ray*length*t*(.94 if row==0 else .54)+Vector3.UP*length*(.1+.19*t+(.34 if row==0 else .72)*t*t)
                for k in 3:
                    var x:=float(k-1)
                    var q:=spine+side*half*x+Vector3.UP*absf(x)*half*.34
                    var n:Vector3=(Vector3.UP-ray*t*(.54+.77*row)-side*x*.31).normalized()
                    var c:=Color("#85b6b9").lerp(Color("#edece2"),smoothstep(.0,.83,t))
                    _put(q,n,c,PETAL,Vector2(x,t),phase)
                    if j and k:_link(3)
    for j in 3:
        for i in 11:
            var ray:=_at(_ring(i*TAU/10.),0.)
            var cap:=p+r*(ray*(.205 if j==1 else .018)+Vector3.UP*(.095+.118*j))
            _put(cap,(ray+Vector3.UP).normalized(),Color("#ffcf76"),POLLEN,Vector2.ZERO,phase)
            if i and j:_link(11)

func _garden() -> void:
    for patch in 12:
        var angle:=TAU*(patch+.13+.52*rng.randf())/12.
        var scale:=rng.randf_range(.78,.89)
        for j in rng.randi_range(4,8):
            var a:=angle+.078*j*sin(2.4*j)
            var flat:=_ring(a)*WATER*clampf(scale+.057*cos(j*2.7),.67,.931)
            var p:=_at(flat,LEVEL+.031+.003*j)
            var phase:=rng.randf()*TAU
            var width:=rng.randf_range(.127,.339)
            _pad(p,width,phase)
            if j==0 or (j==3 and patch%2==0):_flower(p,maxf(.16,width*.74),phase)

func _mist() -> void:
    for i in 12:
        var ray:=_ring(i*2.39996)
        var a:=rng.randf_range(.48,.97)
        var center:=_at(ray*WATER*a,LEVEL+rng.randf_range(.16,.42))
        var phase:=rng.randf()*TAU
        for j in 4:
            var corner:=Vector2(2*(j%2)-1,2*(j/2)-1)
            _put(center,Vector3.UP,Color.WHITE,1,corner,phase)
        _tri(count-4,count-3,count-1)
        _tri(count-4,count-1,count-2)

func _haze_material() -> ShaderMaterial:
    # Keep alpha out of the land and water pass. Only the tiny airborne
    # geometry participates in transparent sorting.
    var haze:=Shader.new()
    haze.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
varying float strength;
void vertex(){
    float phase=UV2.y;
    bool cloud=UV2.x>.5;
    float t=.31*TIME+phase;
    VERTEX.xz+=vec2(.33*sin(t),.27*cos(1.34*t+phase))*(cloud?2.1:1.);
    VERTEX.y+=.091*sin(2.7*t+phase);
    vec2 scale=cloud?vec2(2.4+.7*sin(phase),.147+.052*cos(t)):vec2(.042+.018*sin(phase));
    vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world+=INV_VIEW_MATRIX[0].xyz*UV.x*scale.x+INV_VIEW_MATRIX[1].xyz*UV.y*scale.y;
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
    strength=.077;
}
void fragment(){
    vec2 q=UV;
    if(UV2.x>.5)q.y+=.19*sin(q.x*5.7+UV2.y+TIME*.43);
    float r=dot(q,q);
    float shape=UV2.x>.5?pow(max(0.,1.-r),2.):exp(-57.*r)+.32*exp(-5.*r);
    ALBEDO=UV2.x>.5?vec3(.39,.73,.68):mix(vec3(.33,1.,.78),vec3(1.,.81,.39),step(3.9,UV2.y));
    ALPHA=strength*shape;
}
"""
    var mat:=ShaderMaterial.new()
    mat.shader=haze
    return mat
