extends MeshInstance3D

# Narrow blue-white ripples mark the actual destination, including when a
# click projects past a ledge. No collision, target selection or navigation.
static var imprint: ArrayMesh
var point := Vector3.INF
var elapsed := 0.
var last_strength := -1.
var _ink := StandardMaterial3D.new()

func _ready() -> void:
	name="StepMark"
	process_physics_priority=5
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	if imprint==null:imprint=_engrave()
	mesh=imprint
	_ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	_ink.vertex_color_use_as_albedo=true
	_ink.vertex_color_is_srgb=true
	_ink.render_priority=1
	material_override=_ink
	hide()

func _physics_process(dt: float) -> void:
	var game=get_parent()
	var arena=game.arena
	if arena.state!="":
		if arena.state=="battle" and not arena.choosing and not arena.units.is_empty() and arena.units[0].hp>0.:
			track(arena._walk,arena.units[0].node.position,dt)
		else:
			clear()
		return
	if not is_instance_valid(game.player) or game.hud.page!="" or game.hp<=0. or (not game.town and game.run_finished):
		clear()
		return
	track(game.walk_target,game.player.position,dt)

func indicate(goal: Vector3, origin: Vector3) -> void:
	# A second click at the same spot should still answer immediately.
	point=Vector3.INF
	track(goal,origin,0.)

func clear() -> void:
	if not visible:return
	hide()
	point=Vector3.INF
	elapsed=0.
	last_strength=-1.

func track(goal: Variant, origin: Vector3, dt: float) -> void:
	if not goal is Vector3 or not goal.is_finite() or origin.distance_squared_to(goal)<.13*.13:
		clear()
		return
	if goal!=point:
		point=goal
		global_position=point+Vector3.UP*.089
		var forward:=point-origin
		rotation.y=atan2(forward.x,forward.z)
		elapsed=0.
		last_strength=-1.
		show()
	# Contract once, then leave a small steady point until arrival.
	var pulse:=1.-smoothstep(.0,.32,elapsed)
	var arrival:=smoothstep(.13,.74,origin.distance_to(point))
	var strength:=(.66+.30*pulse)*arrival
	if strength!=last_strength:
		scale=Vector3.ONE*(.67+.41*pulse)*(.5+.5*arrival)
		_ink.albedo_color=Color(1.,1.,1.,strength)
		last_strength=strength
	elapsed=minf(.32,elapsed+dt)

static func _engrave() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two tapered arcs leave an open margin between the
	# movement cue and the enclosed gold warnings used by hostile spells.
	for side in [-1.,1.]:
		for i in 18:
			for corner in [0,2,1,1,2,3]:
				var u:=float(i+corner%2)/18.
				var a:=.24+2.42*u
				var w:=pow(maxf(0.,sin(PI*u)),.73)
				var extent:=.29+.082*u+(.029 if corner<2 else -.029)*w
				tool.set_color(Color("#b4e7fd") if corner<2 else Color("#6095d9"))
				tool.add_vertex(Vector3(side*sin(a)*extent,0.,cos(a)*extent))
	var bead:=[Vector3(0.,0.,.132),Vector3(-.059,0.,-.013),Vector3(0.,0.,-.093),Vector3(.059,0.,-.013)]
	for i in 4:
		tool.set_color(Color("#e1f8ff") if i%2==0 else Color("#88bbec"))
		tool.add_vertex(bead[i])
		tool.add_vertex(bead[(i+1)%4])
		tool.add_vertex(Vector3.UP*.045)
	return tool.commit()
