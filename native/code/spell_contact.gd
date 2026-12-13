extends RefCounted

signal landed(family: int, power: float)

# Independent visual budget. The projectiles, raid tells and school signatures
# keep their own lifetimes in Magic even when this layer is saturated.
enum { BRIAR, FROST, STORM, STAR, WATER, FLAME, MEND, CINDER }
const HUES := [Color("#8cda81"), Color("#b2e8ff"), Color("#acbaff"), Color("#b8c5ff"),
	Color("#5adacb"), Color("#649fff"), Color("#a3eec2"), Color("#74e1c4")]
const LIMIT := 12
const QUAD := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
const CONTACT_SHADER := preload("res://code/spell_contact.gdshader")
static var _surface: ArrayMesh

class Contact:
	var visual: MeshInstance3D
	var phase: Vector4 # Seconds after impact, spread, height above floor, intensity.
	var residual := false
	var family: int

var active: Array[Contact] = []
var _sequence := 0
var resonance:=preload("res://code/spell_resonance.gd").new()

# All moving parts share a single indexed surface, including the contact
# shadow. The vertex shader interprets the position as launch velocity.
static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := ShaderMaterial.new()
	finish.shader = CONTACT_SHADER
	tool.set_material(finish)
	var rng := RandomNumberGenerator.new()
	rng.seed = 945731
	var index := 0
	# Footprint, soft vapour, contact flare, spall, sparks, sliding filaments.
	for kind in 6:
		var count: int = [1,5,1,9,13,5][kind]
		for i in count:
			var a := i*2.399963 + rng.randf_range(-.27,.27)
			var radial := Vector3(sin(a),0,cos(a))
			var launch := Vector3.ZERO
			match kind:
				1: launch = radial*rng.randf_range(.62,1.35) + Vector3.UP*rng.randf_range(.19,1.05)
				3: launch = radial*rng.randf_range(1.62,3.8) + Vector3.UP*rng.randf_range(.75,3.62)
				4: launch = radial*rng.randf_range(2.4,6.6) + Vector3.UP*rng.randf_range(-2.2,3.7)
				5: launch = Vector3(sin(a)*3.25,.0,4.35+cos(a)*2.1)
			tool.set_uv2(Vector2(kind,(i+rng.randf_range(.11,.89))/count))
			for corner: Vector2 in QUAD:
				tool.set_uv(corner)
				tool.add_vertex(launch)
			for offset: int in [0,1,2,0,2,3]:
				tool.add_index(index+offset)
			index += 4
	var result := tool.commit()
	result.custom_aabb = AABB(Vector3(-5.,-.2,-5.),Vector3(10.,5.4,10.))
	return result

func _slot(point: Vector3, delay: float, power: float) -> Contact:
	# One fresh spray per target. Reuse an older dying trace in a crowd.
	var oldest: Contact
	var neighbours := 0
	for contact in active:
		if not oldest or contact.phase.x > oldest.phase.x:
			oldest = contact
		var dist := contact.visual.position.distance_squared_to(point)
		if dist < 6.25 and contact.phase.x < .48:
			neighbours += 1
		if dist < .9:
			if absf(contact.phase.x+delay) < .105:
				if power <= contact.phase.y+.15:
					return null
				contact.phase.w = maxf(.58,contact.phase.w)
				return contact
			if contact.phase.x > .34:
				contact.residual = true
	if neighbours >= 4:
		return null
	var slot: Contact
	if active.size() >= LIMIT:
		if oldest.phase.x < .19:
			return null
		slot = oldest
	else:
		slot = Contact.new()
		active.append(slot)
	slot.phase.w = 1./(1.+.25*neighbours+.07*maxi(0,active.size()-5))
	return slot

func strike(host: Node3D, hit: Vector3, travel: Vector3, family: int, power: float, delay:=.0) -> void:
	if not hit.is_finite() or not travel.is_finite() or family < 0 or family >= HUES.size():
		return
	var grounded := hit.y >= -.005 and hit.y <= 1.65
	var foot := Vector3(hit.x,0. if grounded else hit.y-.52,hit.z)
	var slot := _slot(foot,delay,power)
	if not slot:
		return
	if not slot.visual:
		if not _surface:
			_surface = _build()
		slot.visual = MeshInstance3D.new()
		slot.visual.name = "SpellContact"
		slot.visual.mesh = _surface
		slot.visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot.visual.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		host.add_child(slot.visual)
	_sequence = (_sequence+1)%997
	var drift := fposmod(_sequence*.618033989,1.)
	var incoming := Vector2(travel.x,travel.z)
	var angle := atan2(incoming.x,incoming.y) if incoming.length_squared()>.0001 else TAU*drift
	slot.visual.position = foot
	slot.visual.rotation.y = angle
	slot.residual = false
	slot.phase = Vector4(-delay,clampf(power,.48,1.46),maxf(.09,hit.y-foot.y),slot.phase.w)
	var tint: Color = HUES[family].srgb_to_linear()
	slot.visual.set_instance_shader_parameter("tincture",Vector4(tint.r,tint.g,tint.b,family))
	slot.visual.set_instance_shader_parameter("scatter",Vector2(drift,1. if grounded else 0.))
	slot.visual.set_instance_shader_parameter("phase",slot.phase)
	slot.visual.set_instance_shader_parameter("soft_contact", 1. if host.get("soothing") else 0.)
	slot.family = family
	slot.visual.visible = delay <= 0.
	if slot.visual.visible:_land(slot)

func advance(dt: float) -> void:
	resonance.advance(dt)
	for i in range(active.size()-1,-1,-1):
		var contact := active[i]
		contact.phase.x += dt
		if contact.residual:
			contact.phase.w -= dt*3.4
		if contact.phase.x >= 1.38 or contact.phase.w <= 0.:
			contact.visual.free()
			active.remove_at(i)
		elif contact.phase.x >= 0.:
			contact.visual.set_instance_shader_parameter("phase",contact.phase)
			# Use the same pause-safe edge as the visual. Clearing a flight
			# before it arrives also cancels its sound.
			if not contact.visual.visible:
				contact.visual.visible = true
				_land(contact)

func _land(contact:Contact)->void:
	var host:=contact.visual.get_parent() as Node3D
	# Soundings supplies the quiet response. Exactly one layer per setting.
	if host and host.get("soothing")==false:
		var at:=contact.visual.position+Vector3.UP*contact.phase.z
		resonance.impact(host,at,contact.family,contact.phase.y,contact.phase.w)
	landed.emit(contact.family,contact.phase.y)

func clear() -> void:
	resonance.clear()
	for contact in active:
		contact.visual.free()
	active.clear()
