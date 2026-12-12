extends RefCounted

# A few older cloth panels and their fittings were baked into the scenery.
# Remove them from the current stage only. Other rooms share the source mesh.
static func dress(stage: Node3D, harbor: bool) -> void:
	var rig:=stage.get_node("Joint0/Joint1")
	var cloth: Array=[4,5,6] if harbor else [3,4,6,7,9]
	for id in cloth:
		var flag:=rig.get_node("Joint%d"%id) as MeshInstance3D
		flag.hide()
	if harbor:
		# A solid box behind the arcade blocked sightlines through both bays.
		_filter(rig.get_node("Joint12"),true)
		_filter(rig.get_node("Joint14"),true)
		rig.get_node("Joint15").hide()
	else:
		_filter(rig.get_node("Joint12"),false)
		_filter(rig.get_node("Joint16"),false)

static func _filter(batch: MultiMeshInstance3D, harbor: bool) -> void:
	var source:=batch.multimesh
	var data:PackedFloat32Array=batch.get_meta("instance_buffer")
	var stride:=16 if source.use_colors else 12
	var kept:=PackedFloat32Array()
	var start:=0
	for i in range(0,data.size(),stride):
		var y:=data[i+7]
		var z:=data[i+11]
		var cap:=absf(y-3.65)<.0001 and z< -2. and absf(data[i])<.001
		var cord:=absf(y-4.129)<.0002 and z< -2. and absf(data[i+5]-.958)<.0002
		var remove:bool=(z< -6.3 or cap or cord) if harbor else (z< -5. and absf(y-3.227)<.002)
		if not remove:continue
		if i>start:kept.append_array(data.slice(start,i))
		start=i+stride
	if start==0:return
	kept.append_array(data.slice(start))
	if kept.is_empty():
		batch.hide()
		return
	var local:=MultiMesh.new()
	local.transform_format=source.transform_format
	local.use_colors=source.use_colors
	local.mesh=source.mesh
	local.instance_count=floori(float(kept.size())/stride)
	local.buffer=kept
	local.custom_aabb=source.custom_aabb
	batch.multimesh=local
	batch.set_meta("instance_buffer",kept)
	batch.set_meta("instance_total",local.instance_count)
