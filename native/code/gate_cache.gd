extends RefCounted

# Public entry point for WorldPaths._open. Each packed file is optional.
# Restore detached nodes first so an instance never draws on the origin.
const ROOT := "res://assets/gates/"
const VERSION := 1

# The loader owns one threaded request and at most one replacement path.
# A cancelled job can finish in the background. Taking every request once
# releases its reference even when the game quits during a portal.
class Prefetch extends Node:
	var _active:=""
	var _wanted:=""

	func _ready()->void:
		process_mode=Node.PROCESS_MODE_ALWAYS
		set_process(false)

	func request(id:int)->void:
		_wanted=ROOT+str(id)+".scn"
		_pump()

	func cancel()->void:
		_wanted=""
		# A retry in the same frame can reuse even a completed load.
		set_process(not _active.is_empty())

	func _pump()->void:
		if _active!=_wanted and not _active.is_empty():
			if ResourceLoader.load_threaded_get_status(_active)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				set_process(true)
				return
			_collect()
		set_process(false)
		if not _active.is_empty() or _wanted.is_empty():return
		if ResourceLoader.exists(_wanted,"PackedScene") and ResourceLoader.load_threaded_request(_wanted,"PackedScene")==OK:
			_active=_wanted

	func take(path:String)->PackedScene:
		_wanted=""
		if path==_active:return _collect()
		# An earlier cancelled load may still own the slot. Go straight
		# to the original synchronous path on the existing arrival tick.
		set_process(not _active.is_empty())
		return ResourceLoader.load(path,"PackedScene") as PackedScene if ResourceLoader.exists(path,"PackedScene") else null

	func _collect()->PackedScene:
		var path:=_active
		_active=""
		return ResourceLoader.load_threaded_get(path) as PackedScene

	func _process(_dt:float)->void:
		_pump()

	func _exit_tree()->void:
		_wanted=""
		if not _active.is_empty():_collect()

const DRAW_PROPERTIES := [
	&"transform",&"visible",&"layers",&"cast_shadow",&"gi_mode",
	&"extra_cull_margin",&"custom_aabb",&"material_override",&"material_overlay",
	&"visibility_range_begin",&"visibility_range_end",&"visibility_range_begin_margin",
	&"visibility_range_end_margin",&"visibility_range_fade_mode",&"lod_bias",
	&"ignore_occlusion_culling",&"sorting_offset",&"sorting_use_aabb_center"
]

# Only the boats move on the CPU. The waterline stays fixed to the berth.
class SkiffMotion extends Node3D:
	var _floating:Array[Node3D]=[]
	var _time:=0.

	func _process(delta:float)->void:
		_time+=delta
		for i in _floating.size():
			var t:=_time*(.79+.065*i)+i*2.39
			var boat:=_floating[i]
			boat.position=Vector3(.021*sin(.38*t),.013*sin(t)+.005*sin(1.71*t),.017*cos(.55*t))
			boat.rotation=Vector3(.015*cos(t+.87),.008*sin(.33*t),.006*sin(.78*t))

static func create(id:int,recipe:Script,job:Prefetch=null)->Node3D:
	var scene:=cached(id,job)
	if scene:return scene
	return recipe.new()

static func cached(id:int,job:Prefetch=null)->Node3D:
	var path:=ROOT+str(id)+".scn"
	var packed:PackedScene
	if is_instance_valid(job):packed=job.take(path)
	elif ResourceLoader.exists(path,"PackedScene"):packed=ResourceLoader.load(path,"PackedScene") as PackedScene
	if not packed or not packed.can_instantiate():return null
	var scene:=packed.instantiate()
	if not scene is Node3D:
		if is_instance_valid(scene):scene.free()
		return null
	if scene.get_meta(&"gate_format",0)!=VERSION or scene.get_meta(&"gate_id",-1)!=id or not _restore(scene):
		scene.free()
		return null
	if id==4:
		for motes in scene.find_children("*LanternFlies*","MultiMeshInstance3D",true,false):motes.free()
	return scene

static func _restore(scene:Node3D)->bool:
	var groups:=0
	var boats:=0
	for node in scene.find_children("*","Node3D",true,false):
		if node.has_meta(&"gate_instances"):
			if not node is MeshInstance3D or not _restore_batch(node):return false
			groups+=1
		elif node.has_meta(&"gate_skiffs"):
			var pivots:Array[Node3D]=[]
			for j in 3:
				var mooring:=node.get_node_or_null("Mooring%d" % (j+1))
				if not mooring or mooring.get_child_count()!=2:return false
				var pivot:=mooring.get_child(0) as Node3D
				if not pivot or not pivot.has_node("Clinker"):return false
				# The authored scale belongs to the mooring. Decomposing
				# a saved tilted basis can otherwise shrink its child by an ulp.
				pivot.transform=Transform3D.IDENTITY
				pivots.append(pivot)
			node.set_script(SkiffMotion)
			node.set("_floating",pivots)
			node.call("_process",0.)
			node.set_process(true)
			boats+=3
	return groups==scene.get_meta(&"gate_groups",-1) and boats==scene.get_meta(&"gate_boats",-1)

static func _restore_batch(source:MeshInstance3D)->bool:
	var saved:Variant=source.get_meta(&"gate_instances")
	if not saved is Dictionary or not saved.has_all(["count","data","colors","custom","visible","bounds"]):return false
	var info:Dictionary=saved
	if not info.data is PackedFloat32Array or not info.bounds is AABB:return false
	if not info.count is int or not info.visible is int or not info.colors is bool or not info.custom is bool:return false
	if info.visible < -1 or info.visible>info.count:return false
	var data:PackedFloat32Array=info.data
	var stride:=12+4*int(info.colors)+4*int(info.custom)
	if not source.mesh or info.count<=0 or data.size()!=info.count*stride:return false
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=info.colors
	batch.use_custom_data=info.custom
	batch.mesh=source.mesh
	batch.instance_count=info.count
	batch.buffer=data
	batch.visible_instance_count=info.visible
	batch.custom_aabb=info.bounds
	var result:=MultiMeshInstance3D.new()
	result.multimesh=batch
	# Reuse original transforms for camera queries without a GPU readback.
	result.set_meta(&"instance_buffer",data)
	replace_drawable(source,result)
	return true

static func replace_drawable(source:GeometryInstance3D,replacement:GeometryInstance3D)->void:
	var parent:=source.get_parent()
	var slot:=source.get_index()
	replacement.name=source.name
	for key:StringName in DRAW_PROPERTIES:replacement.set(key,source.get(key))
	parent.remove_child(source)
	parent.add_child(replacement)
	parent.move_child(replacement,slot)
	source.free()
