extends RefCounted

# A piece of the sea bed catches the leader's shadow. Tear it out by
# moving clear in any direction. Once torn the ground stays safe.
const OPENING := 4.8
const MAX_RANK := 3
const VENOM := .42
const STONE = preload("res://code/sea_stone.gd")
var rest := OPENING
var left := 0.
var span := 0.
var anchor := Vector3.ZERO
var angle := 0.
var rank := 0
var broken := 0
var struck := 0
var verdict := 0.
var _bed:MeshInstance3D
var _thorns:MeshInstance3D
static var _root_mesh:ArrayMesh
static var _bloom_mesh:ArrayMesh

# Each fork in the tidewrack is modelled on the same shoreline
# that releases the player. A single dash crosses its longest spur.
static func reach(a:float)->float:
	return 2.58+.205*sin(a*3.+.24)+.16*cos(a*5.)+.095*sin(a*9.-.32)

func distance_left(at:Vector3)->float:
	var offset:=at-anchor
	var a:=atan2(-offset.z,offset.x)-angle
	return reach(a)-Vector2(offset.x,offset.z).length()

func clear()->void:
	left=0.
	verdict=0.
	if is_instance_valid(_bed):_bed.hide()

func advance(g,b:Dictionary,dt:float)->void:
	verdict=maxf(0.,verdict-dt)
	if b.hp<=0. or g.run_finished:
		clear()
		return
	if left<=0.:
		if is_instance_valid(_bed) and _bed.visible:
			var ebb:=smoothstep(0.,.42,verdict-1.08)
			_bed.scale=Vector3.ONE*maxf(.001,ebb)
			if ebb<=0.:_bed.hide()
		# No attack on a spectator, the western crossing, or an unengaged
		# party. Linger at the gate and the other mechanisms keep ticking.
		if g.hp<=0. or not g.threat.player_present(g,b):return
		rest=maxf(0.,rest-dt)
		if rest>0.:return
		span=2.25 if g.high_tide else 2.65
		left=span
		angle=fmod(.49*g.site+(broken+struck)*2.39996,TAU)
		anchor=g.player.position
		anchor.y=0.
		_plant(g)
		g.sound("focus_call",true,.62)
		return
	left=maxf(0.,left-dt)
	# Scale the vertical growth only. The gilt margin remains fixed.
	var grow:=1.-left/span
	_thorns.scale.y=.13+.87*smoothstep(0.,1.,grow)
	var escaped:bool=g.hp>0. and distance_left(g.player.position)<=0.
	if not escaped and left>0.:return
	rest=(8.9 if g.high_tide else 10.6)-span+left
	left=0.
	verdict=1.5
	if escaped:
		broken+=1
		rank=0
		g.sound("toll_recoil",true,1.27)
		return
	# One pulse per living member. Use their actual shielding and damage
	# resolution. The leader falling during this call cannot cancel it.
	struck+=1
	var strength:float=(1.16 if g.high_tide else 1.)*(1.+VENOM*rank)
	rank=mini(rank+1,MAX_RANK)
	g.damage_player(86.*strength)
	for a in g.companions:
		if a.hp>0.:g.damage_companion(a,56.*strength)
	g.sound("toll_recoil",true,.69)

func _plant(g)->void:
	if not is_instance_valid(_bed):
		if not _root_mesh:_grow()
		_bed=MeshInstance3D.new()
		_bed.name="Blackbriar"
		_bed.mesh=_root_mesh
		_bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.allies_root.add_child(_bed)
		_thorns=MeshInstance3D.new()
		_thorns.mesh=_bloom_mesh
		_thorns.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bed.add_child(_thorns)
	_bed.position=anchor+Vector3.UP*.045
	_bed.rotation.y=angle
	_bed.scale=Vector3.ONE
	_thorns.scale.y=.13
	_bed.show()

# A branching mat of dark holdfasts with amber veins, pointed sepals
# and curled seed heads. Two cached draws, no particles or ticking clocks.
static func _grow()->void:
	var stone:=STONE.new()
	var buds:=STONE.new()
	var m=stone.m
	var n=buds.m
	var up:=Vector3.UP
	var bark:=Color("56263b")
	var vein:=Color("ff993e")
	var petal:=Color("dd6944")
	var tip:=Color("ffe2a5")
	var edge:=[]
	var width:=[]
	for i in 121:
		var a:=TAU*i/120.
		edge.append(Vector3.RIGHT.rotated(up,a)*reach(a)+up*(.027+.011*sin(16.*a)))
		width.append(.024+.009*cos(a*12.))
	m.tube(edge,width,vein,3,6)
	for i in 15:
		var a:=TAU*i/15.+.066*sin(i*9.36)
		var v:=Vector3.RIGHT.rotated(up,a)
		var side:=up.cross(v)
		var dir:=1. if i%2 else -1.
		var p:=v*(reach(a)-.055)
		var root:=v*.21+side*.16
		var knee:=p*(.41+.09*sin(i*2.7))+side*.3*dir
		var elbow:=p*.75-side*(.09+.18*cos(i*4.3))*dir
		var sprout:=p+up*.06
		m.tube([root,knee,elbow,sprout],[.077,.093,.055,.022],bark,0,8)
		m.tube([root+up*.07,knee+up*.086,elbow+up*.052,sprout],[.007,.019,.01,.004],petal,3,5)
		var fork:=p*.79+side*.36*dir
		m.blade(knee,elbow+side*.14*dir+up*.15,fork,.125,bark,2,up)
		m.blade(elbow,p-side*.36+up*.09,p*.82-side*.4,.092,petal,2,up)
		var rise:=up*(.44+.39*(.5+.5*sin(a*7.)))
		var ear:=p+rise+side*.08*dir
		var hook:=ear-v*.21+side*.1*dir
		var lean:=p+rise*.55-side*.15*dir
		n.tube([sprout,lean,ear,hook,hook-up*.15],[.05,.043,.032,.019,.004],petal,3,7)
		n.blade(sprout,p-v*.32+up*.3,ear-v*.19,.095,bark,2,v)
		# The ribs carry overlapping kelp fronds with a pearl at the curl.
		for j in 5:
			var t:=.12*j
			var base:=sprout.lerp(lean,t*1.6)
			var fin:=side*(1. if j%2 else -1.)*(.44-.22*t)
			var peak:=base+rise*(.42+.32*t)+fin*.54-v*.09
			n.blade(base,base+fin-v*.13+up*.045,peak,.073,bark.lerp(petal,t),2,v)
			n.blade(base,base+fin*.93-v*.16+up*.06,peak,.017,vein,3,v)
		n.gem(hook-up*.11,hook-up*.23,.058,tip,3)
		n.gem(ear,ear+rise*.23+v*.032,.028,tip,3)
		# Fine, uneven branchlets stop shy of the collision margin.
		for j in range(1,5):
			var t:=j*.19
			var q:=knee.lerp(fork,t)
			var end:=q+side*dir*.29+v*.19
			m.tube([q,q+side*dir*.22+up*.06,end],[.029,.025,.003],petal,2,4)
			m.blade(q,q+side*dir*.21+up*.1,end,.034,vein,3,up)
	_root_mesh=stone.finish()
	_bloom_mesh=buds.finish()
