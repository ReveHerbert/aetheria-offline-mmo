extends Node

# The mount and the Wizard each have their own AnimationPlayer. Keep their
# contact points in the mount's animated chest space even after either mixer
# updates. No changes to the navigation pivot, imported clips or shared skins.
const SEATS := [Vector3(0,1.425,-.113), Vector3(0,1.253,0), Vector3(0,1.419,-.129)]
const HIP := Vector3(0,.77,0)
const WAIST := 1.062
const BODY := ^"Joint0/Joint1/Joint2"
const SADDLE := ^"Joint0/Joint1"
static var skirts := {}

var saddle: Node3D
var body: Node3D
var head: Node3D
var cape: Node3D
var left: Node3D
var right: Node3D
var knees: Array[Node3D]
var legs: Array[Transform3D]
var rider_anim: AnimationPlayer
var beast_anim: AnimationPlayer
var seat: Vector3
var species: int
var cut: int
var dragon_lap:=false
var pace := 0.
var bend := 0.

func fit(figure: Node3D, beast: Node3D, kind: int) -> void:
	name="RiderPose"
	species=kind
	body=figure.get_node(BODY)
	saddle=beast.get_node(SADDLE)
	# The broad shells share the land rig and its high saddle. Only
	# the robe and shins need the folded pose to clear the shell.
	var legend:=saddle.get_node_or_null("Legend")
	var mount_id:=int(legend.get("_id")) if legend else -1
	cut=1 if mount_id in [19,20,21,25,28,29,31,33,35] else kind
	dragon_lap=kind==2 or (kind==0 and legend==null and saddle.has_node(^"OldWatch") and saddle.get_node(^"Joint16").visible)
	head=body.get_node("Joint10")
	var tack:=saddle.get_node_or_null("PortraitTack") as Node3D
	seat=SEATS[kind]
	var size:float=beast.get_meta("stature",1.)
	var chosen:int=beast.get_meta("mount_id",mount_id if mount_id>=0 else kind)
	seat.y+=preload("res://code/mount_stature.gd").rise(chosen)
	if chosen in preload("res://code/mount_stature.gd").DRAGONS:dragon_lap=true
	if size>4.:cut=1
	if kind==1 and (tack==null or not tack.visible):seat.y=1.198
	rider_anim=figure.get_node("Animator")
	beast_anim=beast.get_node("Animator")
	# The different hats shift the generated arm and cape joint numbers.
	for part in body.get_children():
		if not part is Node3D or part is MeshInstance3D:continue
		if part.position.is_equal_approx(Vector3(0,1.52,-.122)):cape=part
		elif part.position.is_equal_approx(Vector3(-.293,1.465,.011)):left=part
		elif part.position.is_equal_approx(Vector3(.293,1.465,.011)):right=part
	var lower:=body.get_node("Joint3/Joint4")
	var skirt:=lower.get_node("Joint9") as MeshInstance3D
	var width:float=figure.get_node("Joint0").scale.x/beast.get_node("Joint0").scale.x
	_drape(skirt,width/lerpf(1.,minf(size,1.58),.83 if cut!=1 else .27))
	for i in 2:
		var s:=float(2*i-1)
		var knee:=lower.get_node("Joint5" if i==0 else "Joint7") as Node3D
		knees.append(knee)
		var socket:=Vector3(s*(.456 if kind==0 else .522),-.048,.224)
		var up:=Vector3(-s*.23,.947,.213).normalized()
		if cut==1:
			# Fold both shins in front to clear sweeping fins or broad shells.
			socket=Vector3(s*.407,.067,.195 if i==0 else .205)
			up=Vector3(-.895,.066,-.33).normalized() if i==0 else Vector3(.895,.04,-1.28).normalized()
			if i==0:socket.y+=.051
			# Allow the scarab's domed shell to rise as it breathes.
			if mount_id==28:socket.y+=.014
		var lateral:=up.cross(Vector3.BACK).normalized()
		if cut==1:lateral=lateral.rotated(up,-s*.20)
		var basis:=Basis(lateral,up,lateral.cross(up)).scaled_local(Vector3(width,1.,1.))
		# Put the knees over the wider saddle without stretching the rider's
		# shins or scaling the shoes. Folded poses remain in human units.
		if cut==1:socket/=size
		else:
			socket.z/=size
			socket.x*=lerpf(1.,1./size,.22)
			socket.y=(socket.y+.048*(size-1.))/size
		legs.append(Transform3D(basis.scaled(Vector3.ONE/size),seat+socket))
	figure.add_child(self)
	rider_anim.mixer_applied.connect(_settle)
	beast_anim.mixer_applied.connect(_settle)
	_settle()

func motion(speed_fraction: float, bank: float) -> void:
	pace=speed_fraction
	bend=bank
	_settle()

func _settle() -> void:
	if not is_inside_tree() or not is_instance_valid(saddle) or not saddle.is_inside_tree():return
	var phase:=TAU*rider_anim.current_animation_position/maxf(.001,rider_anim.current_animation_length)
	var breath:=sin(phase)*.012
	var sway:=.0
	if pace>0.:
		var stroke:=TAU*beast_anim.current_animation_position/maxf(.001,beast_anim.current_animation_length)
		sway=sin(stroke*(1. if species==1 else 2.))*pace
	body.rotation=Vector3(.048+breath+.053*pace+.024*sway,0.,-.23*bend)
	body.position=body.get_parent().to_local(saddle.to_global(seat))-body.basis*HIP
	var local:Transform3D=knees[0].get_parent().global_transform.affine_inverse()*saddle.global_transform
	for i in 2:knees[i].transform=local*legs[i]
	# Look into the turn, balance the free hand, and let the mantle trail.
	# Keep the focus with its gripping hand by rotating the upper arm only.
	head.rotation=Vector3(-.052-.054*pace-.014*sway,-.78*bend,-.54*bend)
	cape.rotation=Vector3((.79 if species==1 else .68)+.17*pace+.028*sway,0.,.26*bend)
	left.rotation=Vector3(-.58-.135*pace,-.2,-.12-.08*absf(bend))
	left.get_child(0).rotation.x=-.34+breath
	right.rotation=Vector3(-.141-.065*pace,.025,.32-.085*bend)

# Lift the front edge over the knees, fan the sides, and leave the belt
# attached. Reuse the same cut for each look and species across summons.
func _fold(p:Vector3,width:float) -> Vector3:
	var t:=clampf((WAIST-p.y)/.91,0.,1.)
	var front:=smoothstep(-.16,.19,p.z)
	var side:=smoothstep(.15,.43,absf(p.x))
	var spread:float=[1.29,1.05,1.43][cut]
	var lift:=.46+.206*front-.09*side
	# Allow room over the kneecaps when the upper body banks. The cut
	# returns to the original hem behind the saddle and at the waist.
	var lap:=smoothstep(-.144,.063,p.z)
	if cut==1:
		lift=.746+.045*front+.094*lap
	else:
		lift+=.143*lap*smoothstep(.18,.334,absf(p.x))
	# The lowest ring (y .131–.179) and its stitched edge turn down
	# beyond the knee. Leave a small opening for the crossed boots.
	var flank:=lap*smoothstep(.05,.185,absf(p.x))
	var turn:=flank*(1.-smoothstep(.174,.194,p.y))
	spread+=.078*flank+.03*turn
	# The right shin passes below the left one in the folded pose.
	var depth:=.166
	if cut==1:depth=.231+.083*smoothstep(.204,.395,p.x)
	var overhang:=turn*depth
	var reach:=.163 if cut==1 else .15
	if cut==1:
		# The raised left shin carries a gathered fold. Leave an opening
		# for both boots, then let the outer pleats hang past the knees.
		var weight:=smoothstep(.24,.91,t)
		var crest:=sin(atan2(p.x,p.z)*10.+.47*t)
		var split:=smoothstep(.181,.312,absf(p.x))
		if p.x>0.:split=smoothstep(.259,.342,p.x)
		var knee:=.061*smoothstep(.22,.37,-p.x)
		lift+=lap*weight*(-.024+knee+.008*crest-.011*p.x)
		# The top of the left boot tilts into the central pleats when
		# the rider leans forward at the crest of the stride.
		var instep:=1.-smoothstep(.122,.255,absf(p.x-.061))
		lift+=.108*front*weight*instep
		overhang*=split
		reach+=weight*(.014+.021*crest)
		spread+=.054*weight*lap
	if dragon_lap:
		# The hind panels fan over the barrel with two uneven pleats.
		# Keep the belt, knee sockets and center back on their old seams.
		var hip:=smoothstep(.45,.94,t)*smoothstep(.094,.324,absf(p.x))
		var skirt:=hip*(1.-smoothstep(-.074,.095,p.z))
		var flute:=sin(atan2(p.x,p.z)*11.+.66*t+.32*p.x)
		spread+=skirt*(.133+.043*flute)
		lift+=skirt*(.021*flute-.028-.016*p.x)
		p.z-=skirt*(.051+.017*flute)
	return Vector3(p.x*lerpf(1.,spread/width,smoothstep(.0,.69,t)),p.y+t*lift-overhang,
			p.z+t*(reach*front-.17*(1.-front)+.15*side))

func _drape(part:MeshInstance3D,width:float) -> void:
	var source:=part.mesh
	# Reloading a traveler after a dungeon gives their baked skirt a new
	# instance ID. Keep one fit per scene subresource, cut and width.
	var key:="%s/%d/%d/%d"%[source.resource_path,cut,roundi(width*1000.),int(dragon_lap)]
	if source.resource_path.is_empty() or not skirts.has(key):
		var fitted:=ArrayMesh.new()
		for slot in source.get_surface_count():
			var data:=source.surface_get_arrays(slot)
			var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			var tangent:PackedFloat32Array=data[Mesh.ARRAY_TANGENT] if data[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
			for i in points.size():
				var p:=points[i]
				var q:=_fold(p,width)
				var dx:=(_fold(p+Vector3.RIGHT*.001,width)-q)*1000.
				var dy:=(_fold(p+Vector3.UP*.001,width)-q)*1000.
				var dz:=(_fold(p+Vector3.BACK*.001,width)-q)*1000.
				var gradient:=Basis(dx,dy,dz)
				points[i]=q
				if absf(gradient.determinant())<.0001:continue
				normals[i]=(gradient.inverse().transposed()*normals[i]).normalized()
				if not tangent.is_empty():
					var at:=i*4
					var t:Vector3=(gradient*Vector3(tangent[at],tangent[at+1],tangent[at+2])).normalized()
					tangent[at]=t.x
					tangent[at+1]=t.y
					tangent[at+2]=t.z
			data[Mesh.ARRAY_VERTEX]=points
			data[Mesh.ARRAY_NORMAL]=normals
			if not tangent.is_empty():data[Mesh.ARRAY_TANGENT]=tangent
			fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			fitted.surface_set_material(slot,source.surface_get_material(slot))
		if source.resource_path.is_empty():
			part.mesh=fitted
			return
		skirts[key]=fitted
	part.mesh=skirts[key]
