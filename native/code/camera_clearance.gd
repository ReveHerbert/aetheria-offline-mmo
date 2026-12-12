extends RefCounted

# A camera boom for visual-only scenery. Mesh.generate_triangle_mesh() builds
# Godot's native acceleration tree once and shares it between mesh instances.
# No collision bodies, material edits, visibility changes or physics queries.
const FLOOR_CLEARANCE:=.32
const PAD:=.26
const PROBE:=.152
const MIN_ARM:=.065
const HOLD:=.075

# Decorative geometry and distant impostors do not shorten the camera.
# Some surfaces combine a floor with solid arches or mountain walls. Keep
# those intact and let the sight line pass above their floors.
const SKIP:=[
    "waterandshore","nightair","moonthroughspindrift","theseaabove",
    "moonabovethestacks","meridianofglass","waterglass","shellcauseway",
    "readingstones","aseatoshare","meniscus","atlasofcurrents",
    "hartferns","shoregrass","wakingseeds","boreal folds","suspended rime",
    "seaofsuns","invertedsnowline","silver banks","silverbanks","glacialwater",
    "glacial current","layersofsalt","water image","capillary waves",
    "westspill","eastspill","aldercrossing","rainthreads","rainrings",
    "greenmirror","wetpebbles","rainoats","fernglass","fernbronze",
    # Tideglass scales each moth in the shader. Its unscaled halo is a
    # two-metre billboard that otherwise blocks the stair approach.
    "lanternflies","lanternmoths","tideswallowtail","windgrass","bank rushes","star gentians",
    "boughs_08","boughs_10","boughs_15","boughs_17","sevenwinds"
]
class Obstacle:
    var owner:GeometryInstance3D
    var bounds:AABB
    var inverse:Transform3D
    var tree:TriangleMesh
    var foliage:bool

var _obstacles:Array[Obstacle]=[]
var _wheels:Array[Obstacle]=[]
var _wing:=false
var _near:Array[Obstacle]=[]
var _arm:=-1.
var _hold:=.0
var _restricted:=false
var framing:=.0
var _last_ray:=Vector3.ZERO
var _last_wanted:=Vector3.ZERO
var _entry_speed:=0.
var _predicted:=0.
var _memory:=0.
var _previous:=Vector3.ZERO
var _previous_axis:=Vector3.ZERO

func setup(stage:Node3D) -> void:
    framing=.0
    _arm=-1.
    _hold=0.
    _restricted=false
    _near.clear()
    _obstacles.clear()
    _wheels.clear()
    _wing=is_instance_valid(stage) and stage.name in [&"CastleWest",&"CastleEast",&"MeridianTower"]
    if not is_instance_valid(stage):return
    var parent:=Transform3D.IDENTITY
    if stage.is_inside_tree() and stage.get_parent_node_3d()!=null:
        parent=stage.get_parent_node_3d().global_transform
    _collect(stage,parent)

func _collect(node:Node,xf:Transform3D) -> void:
    if node is Node3D:
        if not node.visible:return
        xf=node.transform if node.top_level else xf*node.transform
    if node is MeshInstance3D or node is MultiMeshInstance3D:
        var label:=String(node.name).to_lower()
        if not _decoration(label):
            var leaves:=label in ["crownelms","spiralfirs","lanternwillows","windwardgarden",
                "boughs_12","boughs_13","silver firs"] or label.ends_with("fronds")
            if node is MeshInstance3D:
                _add(node,node.mesh,xf,leaves)
            else:
                var batch:MultiMesh=node.multimesh
                if batch!=null and batch.mesh!=null and batch.transform_format==MultiMesh.TRANSFORM_3D:
                    _batch(node,batch,xf,leaves)
    for child in node.get_children():_collect(child,xf)

func _batch(node:MultiMeshInstance3D,batch:MultiMesh,xf:Transform3D,leaves:bool) -> void:
    # Read a batch once when entering the area. A missing renderer buffer
    # must not turn every tree in the forest into a tree at the origin.
    var data:PackedFloat32Array=node.get_meta("instance_buffer") if node.has_meta("instance_buffer") else batch.buffer
    var step:=12+(4 if batch.use_colors else 0)+(4 if batch.use_custom_data else 0)
    var count:=mini(batch.instance_count,data.size()/step)
    if batch.visible_instance_count>=0:count=mini(count,batch.visible_instance_count)
    for j in count:
        var i:=j*step
        var pose:=Transform3D(
            Vector3(data[i],data[i+4],data[i+8]),
            Vector3(data[i+1],data[i+5],data[i+9]),
            Vector3(data[i+2],data[i+6],data[i+10]),
            Vector3(data[i+3],data[i+7],data[i+11]))
        _add(node,batch.mesh,xf*pose,leaves)

func _decoration(label:String) -> bool:
    if label in SKIP:return true
    for word:String in ["sky","sea","water","bridge","mist","sward","fallow","floor","haze","cloud",
            "particle","fog","ocean","horizon","mote","spark","effect","portal","dust","debris"]:
        if label.begins_with(word):return true
    return false

func _add(node:GeometryInstance3D,mesh:Mesh,xf:Transform3D,leaves:bool) -> void:
    if mesh==null or mesh.get_surface_count()==0 or absf(xf.basis.determinant())<.0000001:return
    var box:=xf*mesh.get_aabb()
    if (box.size.y<.82 and not _wing) or box.end.y<FLOOR_CLEARANCE or maxf(box.size.x,box.size.z)<.105:return
    var tree:=mesh.generate_triangle_mesh()
    if tree==null:return
    var item:=Obstacle.new()
    item.owner=node
    item.tree=tree
    item.inverse=xf.affine_inverse()
    item.bounds=box.grow(PROBE+.015)
    item.foliage=leaves
    _obstacles.append(item)
    if _wing and node is MeshInstance3D and node.get_parent().name not in [&"CastleWest",&"Laboratory",&"Canopy"]:
        _wheels.append(item)

func _trace(start:Vector3,axis:Vector3,limit:float,allow_leaf:bool) -> float:
    var best:=limit
    for item in _near:
        if item.foliage and not allow_leaf:continue
        var origin:=item.inverse*start
        var d:=item.inverse.basis*axis
        var hit:=item.tree.intersect_segment(origin,origin+d*best)
        if hit.is_empty():continue
        # Work in mesh space, including for nonuniformly scaled trunks.
        var offset:Vector3=hit.position-origin
        best=minf(best,offset.dot(d)/d.length_squared())
    return best

func _range(target:Vector3,axis:Vector3,distance:float,anticipate:=false) -> float:
    var reach:=distance+PAD
    var end:=target+axis*reach
    _near.clear()
    for item in _obstacles:
        if item.bounds.intersects_segment(target,end)==null:continue
        if not is_instance_valid(item.owner) or not item.owner.visible:continue
        if item.owner.is_inside_tree() and not item.owner.is_visible_in_tree():continue
        _near.append(item)
    if _near.is_empty():return distance
    if anticipate:
        return clampf(_trace(target,axis,reach,true)-PAD,minf(distance,MIN_ARM),distance)
    var side:=Vector3.UP.cross(axis)
    if side.length_squared()<.00001:side=Vector3.RIGHT
    side=side.normalized()*PROBE
    var up:=axis.cross(side)
    # A single twig at the edge should not collapse the camera. Solid
    # scenery always protects the center, two adjacent samples protect the
    # near plane and catch dense crowns while passing over the trees.
    var solid:=_trace(target,axis,reach,true)
    var first:=solid
    var second:=solid
    for step:Vector3 in [side,-side,up,-up]:
        var d:=_trace(target+step,axis,second,true)
        if d<first:
            second=first
            first=d
        elif d<second:second=d
    return clampf(second-PAD,minf(distance,MIN_ARM),distance)

# The shoulder point may be behind a wall during a strafe or dash. Measure
# the whole boom from the visible face instead. Retraction along this line
# preserves its screen position until we deliberately raise the camera.
func adjust(target:Vector3,wanted:Vector3,dt:float,subject:Vector3=Vector3.INF,ridden:=false) -> Vector3:
    for wheel in _wheels:
        if not is_instance_valid(wheel.owner):continue
        var xf:=wheel.owner.global_transform
        wheel.inverse=xf.affine_inverse()
        wheel.bounds=(xf*wheel.owner.get_aabb()).grow(PROBE+.015)
    framing=.0
    var origin:=subject if subject.is_finite() else target
    origin.y=maxf(FLOOR_CLEARANCE,origin.y)
    wanted.y=maxf(FLOOR_CLEARANCE,wanted.y)
    var delta:=wanted-origin
    var distance:=delta.length()
    if distance<=.00001:
        _arm=-1.
        return wanted
    var axis:=delta/distance
    var reset:=_arm<.0 or dt<=.0 or _previous.distance_squared_to(origin)>36.
    var safe:=_range(origin,axis,distance)
    # Predict from motion of the subject and the far end of the boom.
    # Approach each contact at a bounded speed over the available lead
    # time. Brief memory spans gaps between probes at narrow poles.
    if reset:_memory=.0
    if not reset and dt<.085:
        var movement:=origin-_previous
        var rotation:=axis-_previous_axis
        var travel:=maxf(movement.length(),(movement+rotation*distance).length())
        if travel>.002 and travel<1.6:
            # A longer mounted boom needs more warning when its far end
            # crosses foliage. Bound the forecast in both space and time.
            var lead:=minf(.37/dt,maxf(4.75,distance*.62)/travel) if ridden else minf(.225/dt,2.4/travel)
            var speed:=.0
            var predicted:=distance
            for factor:float in [.15,.29,.43,.58,.72,.86,1.]:
                var frames:=maxf(1.,lead*factor)
                var ahead:=_range(origin+movement*frames,(axis+rotation*frames).normalized(),distance,true)
                # A shorter requested zoom is free motion, not a future contact.
                if ahead>=distance-.0001:continue
                var rate:=(_arm-ahead)/maxf(1.,frames-.65)
                if rate>speed:
                    speed=rate
                    predicted=ahead
            if speed>.0:
                _entry_speed=speed/dt
                _predicted=predicted
                _memory=.067
            if _memory>0.:
                _memory-=dt
                safe=minf(safe,maxf(_predicted,_arm-dt*_entry_speed))
        else:_memory=.0
    # Limit abrupt collision corrections in world space. Always allow the
    # motion requested by manual orbit, player travel or a zoom change.
    var travel_budget:=maxf(39.*dt,wanted.distance_to(_last_wanted))
    _last_wanted=wanted
    var prev:=_last_ray+(_previous-origin)
    _previous=origin
    _previous_axis=axis
    if reset or safe<=_arm:
        _arm=safe
        _restricted=safe<distance-.0001
        _hold=HOLD if _restricted else .0
    elif _restricted:
        _hold=maxf(.0,_hold-dt)
        if _hold<=.0:
            _arm=lerpf(_arm,safe,1.-exp(-7.6*dt))
            if safe-_arm<.009:
                _arm=safe
                _restricted=safe<distance-.0001
    else:
        _arm=safe
        _restricted=safe<distance-.0001
        if _restricted:_hold=HOLD
    var span:=minf(_arm,safe)
    var ray:=axis*span
    if subject.is_finite():
        # Leave space for the robe or saddle when pinned against a wall.
        # Recheck the raised sight line against ceilings.
        var start:=minf(distance,3.8 if ridden else 2.45)
        var weight:=1.-smoothstep(.0,start,span)
        framing=1.-smoothstep(minf(start*.6,2.1 if ridden else 1.45),start,span)
        var minimum:=minf(distance,1.34 if ridden else .84)
        if weight>.001:
            var raised:=ray
            raised.y=lerpf(ray.y,2.4 if ridden else 1.48,weight)
            var length:=raised.length()
            var up_dir:=raised/length
            var available:=_range(origin,up_dir,length)
            # Avoid counting a post touching the wizard's shoulder as a
            # ceiling. Here the central line must remain the priority.
            if available<length-.01:
                available=_range(origin,up_dir,length,true)
            # Avoid dropping abruptly to a flatter aim when the raised ray
            # grazes a lintel. Prefer vertical clearance to a deep sideways swing.
            if available>=minimum:
                ray=up_dir*available
            elif span<1.6:
                for step:float in [.42,.8]:
                    var climb:=up_dir.slerp(Vector3.UP,step)
                    var room:=_range(origin,climb,length,true)
                    if room>=minimum:
                        ray=climb*room
                        break
            if ray.length()<minimum:
                # The wizard can enter decorative archwork. Test a flatter
                # angle, away from the lintel, before the overhead fallback.
                ray=up_dir*minimum
                var flat:=axis.slide(Vector3.UP).normalized()
                for step:float in [.22,.46,.72,.98]:
                    var probe:=up_dir.slerp(flat,step)
                    if _range(origin,probe,minimum,true)>=minimum-.001:
                        ray=probe*minimum
                        break
        # A fast incoming obstacle still takes priority. Test the proposed
        # intermediate position and shorten it to keep a clear face ray.
        if not reset and dt<.085 and prev.distance_squared_to(ray)>travel_budget*travel_budget:
            var candidate:=prev.move_toward(ray,travel_budget)
            var length:=candidate.length()
            if length>=minimum:
                var room:=_range(origin,candidate/length,length,true)
                var safe_ray:=candidate*(room/length)
                if room>=minimum and prev.distance_squared_to(safe_ray)<prev.distance_squared_to(ray):
                    ray=safe_ray
    _last_ray=ray
    return origin+ray
