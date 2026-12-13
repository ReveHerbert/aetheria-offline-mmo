extends RefCounted

# A separate non-rated battle on the Oathstones. Ownership persists after
# leaving the circle. Equally matched forces contest and stop its income.
const ABBEY_POSTS:=[Vector3(0,0,-6.84),Vector3.ZERO,Vector3(0,0,6.84)]
var POSTS:Array=ABBEY_POSTS
const RADIUS:=3.24
const STRETCH:=1.69
const PILLARS:=[Vector3(-4.42,0,-2.14),Vector3(4.42,0,2.14)]
const HUES:=["66ffde","ffab60","bcb199"]
const NAMES:=["North","Heart","South"]
const LIMIT:=95
const RETURN:=6.
var active:=false
var points:=[0,0]
var owners:=[-1,-1,-1]
var pull:=[0.,0.,0.]
var contested:=[false,false,false]
var lamps:=[]
var clock:=0.
var returns:=0
var flips:=0

func begin(a)->void:
	clock=0.
	returns=0
	flips=0
	points=[0,0]
	owners=[-1,-1,-1]
	pull=[0.,0.,0.]
	contested=[false,false,false]
	for u in a.units:
		u.origin=u.node.position
		u.revive=RETURN
	if not lamps.is_empty() and is_instance_valid(lamps[0]) and lamps[0].get_parent()==a._isle:
		for i in lamps.size():_paint(i,true)
		return
	lamps.clear()
	var maker:=preload("res://code/abbey_beacon.gd").new()
	var brass:=maker.carve(RADIUS)
	var mesh:=maker.glass()
	var metal:=ShaderMaterial.new()
	metal.shader=preload("res://code/abbey_bronze.gdshader")
	metal.set_shader_parameter("casting",preload("res://art/etching.webp"))
	metal.set_shader_parameter("salt",preload("res://art/slate.webp"))
	for i in 3:
		var lamp:=MeshInstance3D.new()
		lamp.name="Watch"+NAMES[i]
		lamp.position=POSTS[i]
		lamp.mesh=mesh
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=StandardMaterial3D.new()
		mat.emission_enabled=true
		mat.emission_energy_multiplier=.86
		mat.roughness=.19
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(HUES[2])
		lamp.material_override=mat
		a._isle.add_child(lamp)
		lamps.append(lamp)
		maker.raise_lamp(lamp,brass,metal.duplicate(),RADIUS,HUES)
		_paint(i,true)
	a._say("Hold the circles   ·   First to 95 wins")

func _paint(i:int,changed:bool)->void:
	var glass:=lamps[i] as MeshInstance3D
	var field:=glass.get_node("Tidepool").material_override as ShaderMaterial
	field.set_shader_parameter("state",Vector2(pull[i],1. if contested[i] else 0.))
	if not changed:return
	var colour:=Color(HUES[owners[i] if owners[i]>=0 else 2])
	var gem:=glass.material_override as StandardMaterial3D
	gem.albedo_color=colour
	gem.emission=colour
	var casing:=glass.get_node("Reliquary").material_override as ShaderMaterial
	casing.set_shader_parameter("core",colour)
	field.set_shader_parameter("enamel",colour)

func advance(a,dt:float)->bool:
	for i in a.units.size():
		var u:Dictionary=a.units[i]
		if u.hp>0.:continue
		u.revive-=dt
		if u.revive>0.:continue
		u.hp=u.max_hp
		u.node.position=u.origin
		u.node.rotation=Vector3(0,PI*.5 if u.team==0 else -PI*.5,0)
		for k in ["cast","rooted","stun","mark_time","shield","barrier","bloom","echo_ready"]:u[k]=0.
		u.mark=-1
		u.immune=1.35
		u.revive=RETURN
		u.erase("fallen_path")
		u.erase("oak")
		u.erase("sapling")
		if i==0:
			# Apply the queued class to both the returning unit and its visible rig.
			a.respec(a.game.profile.school)
			a.Schools.Regalia.dress(u.node,u.school)
			a.game.nacre_body.sync()
			a.game.schools.paths.reset()
			a.game.world.initialized=false
		a.game.animate(u.figure,"idle")
		returns+=1
	clock+=dt
	var beat:=clock>=1.-.00001
	if beat:clock-=1.
	for i in 3:
		var previous:int=owners[i]
		var count:=[0,0]
		for u in a.units:
			if u.hp>0. and u.node.position.distance_squared_to(POSTS[i])<=RADIUS*RADIUS:count[u.team]+=1
		var lead:int=count[0]-count[1]
		contested[i]=lead==0 and count[0]>0
		if lead!=0:
			pull[i]=clampf(pull[i]+signi(lead)*dt*(.50 if absi(lead)==1 else .78),-1.,1.)
			var old:int=owners[i]
			if pull[i]>=.9999:owners[i]=0
			elif pull[i]<=-.9999:owners[i]=1
			elif (old==0 and pull[i]<=0.) or (old==1 and pull[i]>=0.):owners[i]=-1
			if old!=owners[i]:
				flips+=1
				var tint:=Color(HUES[owners[i] if owners[i]>=0 else 2])
				a.game.magic.ring(POSTS[i],RADIUS,tint,.5)
		_paint(i,previous!=owners[i])
		if beat and owners[i]>=0 and not contested[i]:points[owners[i]]+=1
	return points.max()>=LIMIT or a.time_left<=0.

func steer(a,i:int,usual:Vector3)->Vector3:
	if a.size_mode==10:return preload("res://code/strait_routes.gd").steer(a,i,usual)
	var unit:Dictionary=a.units[i]
	var side:int=unit.team
	var role:=i%5
	var post:int=[1,0,1,2,1][role]
	if side==1:post=2-post
	# Two sentries, a roving attacker, a medic and a flex wizard. Reassess
	# positions in staggered windows. Losing a point draws a reinforcement.
	if role in [0,2,4]:
		if unit.get("next_post",0.)<=a.game.clock:
			var highest:=-INF
			for j in 3:
				var count:=0
				var rivals:=0
				for other in a.units:
					if other.hp<=0. or other.node.position.distance_to(POSTS[j])>RADIUS+.5:continue
					if other.team==side:count+=1
					else:rivals+=1
				var need:float=(1. if owners[j]==side else 3.)+(.8 if contested[j] else 0.)
				if role==2:need+=minf(2.,float(count))+.31*rivals
				else:need+=minf(2.,float(rivals))-.9*count
				if role==0 and j==1:need+=1.
				need-=.26*unit.node.position.distance_to(POSTS[j])
				need+=.37*sin(j*4.+i+.57*a.time_left)
				if need>highest:
					highest=need
					unit.post=j
			unit.next_post=a.game.clock+3.1+.21*role
		post=unit.get("post",1)
	var goal:Vector3=POSTS[post]+Vector3((-1. if side==0 else 1.)*(1.85 if role==2 else 1.21),0.,1.34*sin(i*2.7+a.time_left*.36))
	var dist:float=goal.distance_to(unit.node.position)
	if dist>1.:return a._path(unit.node.position,goal)
	return (unit.node.position.direction_to(goal)*minf(.68,dist*1.7)+usual*.27).limit_length(1.)

func label(i:int)->String:
	var owner:int=owners[i]
	if contested[i]:return "Clash"
	if owner<0:return "%d%%"%roundi(absf(pull[i])*100.) if absf(pull[i])>.015 else "Open"
	return "Tide" if owner==0 else "Ember"
