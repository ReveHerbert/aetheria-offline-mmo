extends RefCounted

# A separate non-rated battle on the Oathstones. Ownership persists after
# leaving the circle. Equally matched forces contest and stop its income.
const POSTS:=[Vector3(0,0,-4.04),Vector3.ZERO,Vector3(0,0,4.04)]
const RADIUS:=1.7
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
		for node in lamps:node.material_override.albedo_color=Color(HUES[2])
		return
	lamps.clear()
	var seal:=SurfaceTool.new()
	seal.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 144:
		var theta:=TAU*i/144.
		var ray:=Vector3(cos(theta),0.,sin(theta))
		var tangent:=Vector3(-ray.z,0.,ray.x)
		var p:=ray*RADIUS+Vector3.UP*.052
		var deep:=.22 if i%12==0 else .094 if i%3==0 else .036
		for v in [p-ray*deep,p+tangent*.039,p+ray*.035,p+ray*.035,p-tangent*.039,p-ray*deep]:
			seal.add_vertex(v)
	# Four open ribs cradle a suspended, faceted beacon.
	for i in 4:
		var arm:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/4.)
		var side:=arm.cross(Vector3.UP)
		for j in 17:
			for u in [0,1,2,2,1,3]:
				var f:float=(j+int(u/2))/17.
				var p:=Vector3.UP*(.12+f*1.29)+arm*(.09+.23*sin(PI*f))
				seal.add_vertex(p+side*(float(u%2)-.5)*.032)
		var north:=arm*.14+Vector3.UP*.92
		var east:=side*.14+Vector3.UP*.92
		for v in [north,east,Vector3.UP*1.34,north,east,Vector3.UP*.46]:seal.add_vertex(v)
	var mesh:=seal.commit()
	for i in 3:
		var lamp:=MeshInstance3D.new()
		lamp.name="Watch"+NAMES[i]
		lamp.position=POSTS[i]
		lamp.mesh=mesh
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=Color(HUES[2])
		lamp.material_override=mat
		a._isle.add_child(lamp)
		lamps.append(lamp)
	a._say("Hold the circles   ·   First to 95 wins")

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
			a.respec(a.game.profile.school)
			a.game.schools.paths.reset()
			a.game.world.initialized=false
		a.game.animate(u.figure,"idle")
		returns+=1
	clock+=dt
	var beat:=clock>=1.-.00001
	if beat:clock-=1.
	for i in 3:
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
				lamps[i].material_override.albedo_color=tint
				a.game.magic.ring(POSTS[i],RADIUS,tint,.5)
		lamps[i].rotation.y+=dt*(1.9 if contested[i] else .46)
		if beat and owners[i]>=0 and not contested[i]:points[owners[i]]+=1
	return points.max()>=LIMIT or a.time_left<=0.

func steer(a,i:int,usual:Vector3)->Vector3:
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
	var goal:Vector3=POSTS[post]+Vector3(-.69 if side==0 else .69,0.,.59*sin(i*2.7+a.time_left*.6))
	var dist:float=goal.distance_to(unit.node.position)
	if dist>1.:return a._path(unit.node.position,goal)
	return (unit.node.position.direction_to(goal)*minf(.68,dist*1.7)+usual*.27).limit_length(1.)

func label(i:int)->String:
	var owner:int=owners[i]
	if contested[i]:return "Clash"
	if owner<0:return "%d%%"%roundi(absf(pull[i])*100.) if absf(pull[i])>.015 else "Open"
	return "Tide" if owner==0 else "Ember"
