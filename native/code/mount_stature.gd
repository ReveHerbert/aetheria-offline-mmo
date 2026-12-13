extends RefCounted

# Body sizes in world space. A human seat and the model's authoring
# coordinates remain independent of gait, movement speed and world scale.
const DRAGONS:=[0,2,12,13,14,15,16]
const RISE:=.30
const NATIVE:=[1.29,1.14,1.38,1.17,1.12,
	1.09,1.12,1.08,1.13,1.17,1.16,1.13,
	1.40,1.39,1.41,1.42,1.38,1.21,1.25,1.13,1.14,1.11,
	1.16,1.18,1.19,1.12,1.10,1.13,1.12,1.18,1.27,1.23,1.20,1.24,1.22,1.17,1.16]
const LABELS:=["Classic","Grand","Titan"]
static func choice(profile:Dictionary,id:int)->int:
	var sizes:Variant=profile.get("mount_sizes")
	if sizes is Dictionary:
		var option:Variant=sizes.get(str(id))
		if option is int and option in [0,1,2]:return option
	return 1

static func scale_for(profile:Dictionary,id:int)->float:
	var pick:=choice(profile,id)
	if pick==0:return 1.
	var native:float=NATIVE[id]+((.16 if id in DRAGONS else .10) if pick==2 else .0)
	return native*5. if id in DRAGONS else native

# Doorways in the castle, the cathedral and the pocket realms use a
# temporary travel form. Never write it back to the selected size.
static func travel_size(g)->float:
	var id:int=g.profile.mount
	var size:=scale_for(g.profile,id)
	return size/5. if size>4. and g.gates.away() else size

static func rise(id:int)->float:
	return RISE if id in DRAGONS else 0.

static func shoulder(g)->float:
	# Return the additional saddle height above the old camera target.
	var id:int=g.profile.mount
	var rig:float=1.253 if id in [1,3] else 1.425
	return ((rig+rise(id))*size_at(g)-rig)*1.1

static func size_at(g)->float:
	return travel_size(g)

static func apply(beast:Node3D,profile:Dictionary,id:int,travel:=0.)->void:
	var size:=travel if travel>0. else scale_for(profile,id)
	beast.scale=Vector3.ONE*size
	beast.set_meta("stature",size)
	beast.set_meta("mount_id",id)

