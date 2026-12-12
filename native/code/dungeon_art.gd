extends Node3D

# Each work is an indexed sculpture on the far bank. Its outline comes from
# the metal ribs and the changing sections of the shell, never a decal.
const FINISH := preload("res://code/dungeon_art.gdshader")
const FRIEZE := preload("res://code/dungeon_art_paving.gdshader")
const STONE := preload("res://art/slate.webp")
const STRIAE := preload("res://art/etching.webp")
const GRAIN := preload("res://art/ossuary_limestone_normal.png")
const TITLES := ["The Listening Forks","Velis' Own Reflection","The Old Pair","The Wind's Register",
	"", "The Last Grove","The Marrow Strand","The Occultation","The Sounding Line","Houses of the Vows"]
const TIDES := ["91d5f1","72e6dd","81cbf1","7fe8cf","","75dace","8bdfcd","85c6fc","73dfdd","a0e2f4"]
# The channels feed shell, metal, bioluminescence and suspension.
const DEEP := Color(.038,.0,.0,.0)
const HIDE := Color(.17,.13,.0,.0)
const PEARL := Color(.85,.08,.033,.0)
const VEIN := Color(.58,.13,.27,.0)
const SILVER := Color(.0,.95,.05,.0)
const INK := Color(.045,.38,.0,.0)
const LIGHT := Color(.67,.05,.93,.0)
const TEAR := Color(.57,.09,.91,1.)
const ASH := Color(.43,.11,.73,.55)
const U := Vector3.UP
const R := Vector3.RIGHT
const F := Vector3.BACK
static var archive := {}
var realm
var finish: ShaderMaterial
var paving: ShaderMaterial
var lamp: OmniLight3D
var pulse := .0
var old_cycle := 0
var last_clock := .0

func install(game) -> void:
	var id:=int(game.site)
	if id<0 or id>=TITLES.size() or TITLES[id].is_empty():
		queue_free()
		return
	name="BankSculpture"
	realm=game
	game.world.stage.add_child(self)
	if not archive.has(id):
		var maker:=Carver.new()
		archive[id]=maker.cut(id)
	var art:=MeshInstance3D.new()
	art.mesh=archive[id]
	art.name=TITLES[id]
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.extra_cull_margin=1.88
	finish=ShaderMaterial.new()
	finish.shader=FINISH
	finish.set_shader_parameter("slate",STONE)
	finish.set_shader_parameter("nacre",GRAIN)
	var tint:=Color.from_string(TIDES[id],Color.WHITE)
	finish.set_shader_parameter("tide",tint)
	art.material_override=finish
	add_child(art)
	lamp=OmniLight3D.new()
	lamp.name="Afterglow"
	lamp.light_color=tint
	lamp.shadow_enabled=false
	lamp.omni_range=3.0
	lamp.omni_attenuation=1.28
	lamp.light_volumetric_fog_energy=.19
	lamp.position=Vector3([-1.85,-2.14,-7.76,-9.92,0.,-1.6,-7.72,-2.35,-3.3,-1.7][id],1.61,-6.02)
	add_child(lamp)
	if id==0:
		# Skim the bronze from behind. Keep the two existing shafts and
		# leave the terrace under the game's warning circles unaltered.
		for child in game.world.stage.get_children():
			if child is SpotLight3D and child.position.is_equal_approx(Vector3(3.2,7.3,-8.4)):
				child.position=Vector3(6.7,6.6,-7.25)
				child.look_at(Vector3(1.42,2.24,-.12),Vector3.UP)
				child.light_color=Color("#b7dded")
				child.spot_angle=19.
				break
	_dress_floor(game.world.stage,id)
	last_clock=game.clock
	_process(0.)

func _dress_floor(stage:Node3D,id:int) -> void:
	# The Ossuary has its own fossil bed. Leave both its surfaces intact.
	if id==6:return
	var path:NodePath=^"Joint0/Joint1/Joint2"
	if id==1:path=^"VaultPavement"
	if id==2:path=^"HarrowPavement"
	var flags:=stage.get_node_or_null(path) as MeshInstance3D
	if not flags or not flags.visible or not flags.mesh:return
	paving=ShaderMaterial.new()
	paving.shader=FRIEZE
	paving.set_shader_parameter("site",id)
	paving.set_shader_parameter("slate",STONE)
	paving.set_shader_parameter("striae",STRIAE)
	paving.set_shader_parameter("relief",GRAIN)
	# Some other sites reuse the same .scn. Keep the mesh resource untouched.
	flags.material_override=paving

func _process(_dt:float) -> void:
	if not is_instance_valid(realm):return
	var elapsed:=maxf(.0,realm.clock-last_clock)
	last_clock=realm.clock
	if paving:paving.set_shader_parameter("clock",last_clock)
	var boss:Dictionary=realm.boss_actor()
	var phase:=1.
	if not boss.is_empty():
		phase=.37*int(boss.phase)
		if boss.cycle!=old_cycle:
			old_cycle=boss.cycle
			pulse=1.
	elif old_cycle>=0:
		pulse=1.
		old_cycle=-1
	pulse=move_toward(pulse,0.,elapsed*.91)
	finish.set_shader_parameter("clock",last_clock)
	finish.set_shader_parameter("echo",pulse)
	finish.set_shader_parameter("exposed",phase)
	lamp.light_energy=.94+phase*.28+pulse*.77

# One material and one draw per court. No temporary nodes per facet.
class Carver:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var paints:=PackedColorArray()
	var seeds:=PackedVector2Array()
	var origins:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var random:=RandomNumberGenerator.new()

	func cut(site:int) -> ArrayMesh:
		random.seed=659+site*200
		match site:
			0:forks()
			1:mirror()
			2:ancestors()
			3:registers()
			5:grove()
			6:marrow()
			7:eclipse()
			8:soundings()
			9:vows()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=paints
		data[Mesh.ARRAY_TEX_UV]=seeds
		data[Mesh.ARRAY_TEX_UV2]=origins
		data[Mesh.ARRAY_INDEX]=indices
		var art:=ArrayMesh.new()
		art.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return art

	# Parallel transport keeps a swept cross section continuous around bends.
	# Adjacent ribs share vertex normals along the length of the carving.
	func rail(path:PackedVector3Array,radii:PackedFloat32Array,paint:Color,depth:=1.,steps:=8) -> void:
		var side:=Vector3.ZERO
		var phase:=random.randf()
		var origin:=path[path.size()/2]
		var offset:=Vector2(origin.x,origin.y)
		var pattern:=PackedVector2Array()
		for j in steps:
			pattern.append(Vector2.from_angle(TAU*j/steps))
		for k in path.size():
			var lo:=maxi(0,k-1)
			var hi:=mini(k+1,path.size()-1)
			var span:=path[hi]-path[lo]
			var axis:=span.normalized()
			if k==0:side=(U if absf(axis.z)>.94 else F).cross(axis).normalized()
			else:side=(side-axis*side.dot(axis)).normalized()
			var normal:=axis.cross(side).normalized()
			var taper:float=(radii[hi]-radii[lo])/maxf(.0001,span.length())
			var start:=points.size()
			for j in steps:
				var p:=pattern[j]
				var n:=side*p.x+normal*p.y/depth-axis*taper
				points.append(path[k]+(side*p.x+normal*p.y*depth)*radii[k])
				normals.append(n.normalized())
				paints.append(paint)
				seeds.append(Vector2(phase,origin.z))
				origins.append(offset)
				if k>0:
					var a:=start+j
					var b:=start+(j+1)%steps
					indices.append_array(PackedInt32Array([a-steps,a,b,a-steps,b,b-steps]))

	func line(a:Vector3,b:Vector3,w:float,c:Color,steps:=7) -> void:
		rail([a,b],[w,w],c,1.,steps)

	func curve(a:Vector3,b:Vector3,c:Vector3,d:Vector3,width:Vector3,paint:Color,depth:=1.,count:=11) -> void:
		var path:=PackedVector3Array()
		var radii:=PackedFloat32Array()
		for i in count+1:
			var t:=float(i)/count
			path.append(a.bezier_interpolate(b,c,d,t))
			radii.append(lerpf(lerpf(width.x,width.y,t),lerpf(width.y,width.z,t),t))
		rail(path,radii,paint,depth)

	func arc(at:Vector3,v:Vector3,h:Vector3,first:float,last:float,w:float,c:Color,n:=32) -> void:
		var path:=PackedVector3Array()
		var radii:=PackedFloat32Array()
		for i in n+1:
			var a:=lerpf(first,last,float(i)/n)
			path.append(at+v*cos(a)+h*sin(a))
			radii.append(w)
		rail(path,radii,c,1.,7)

	func jewel(p:Vector3,w:float,paint:Color,height:=1.,steps:=10) -> void:
		var lift:=U*height*w
		rail([p-lift,p-lift*.78,p-lift*.42,p,p+lift*.42,p+lift*.78,p+lift],
			[.0001,w*.62,w*.9,w,w*.9,w*.62,.0001],paint,1.,steps)

	func thread(a:Vector3,b:Vector3,w:=.013) -> void:
		line(a,b,w,SILVER,5)
		jewel(b,.082,VEIN,1.66,6)

	# Broken, hammered tuning forks. One wire across each shoulder carries
	# a separate clapper, with an open interval around the original bell.
	func forks() -> void:
		for i in 3:
			var side:=1. if i%2 else -1.
			var p:=Vector3([-9.7,-1.85,2.1,5.84][i],.02,-6.95-.17*i)
			var scale:float=[1.29,1.12,.84,.68][i]
			var center:=p+U*scale
			rail([p-U*1.4,p,p+U*.17,center],[.69,.55,.31,.16],HIDE,.68,12)
			for s:float in [-1.,1.]:
				var wing:=R*s*scale
				var tip:=center+wing*.89+U*scale*(2.08+.24*side*s)
				curve(p,center+wing*.6,center+wing*1.34,tip,Vector3(.32,.23,.035),PEARL,.67,17)
				curve(p+F*.2,center+wing*.6+F*.16,center+wing*1.33+F*.11,tip+F*.038,Vector3(.035,.05,.014),SILVER)
				curve(p,center+wing*.82,center+wing*.4,center+U*.83,Vector3(.10,.059,.022),SILVER)
				for k in 5:
					var delta:=wing*(.18+.126*k)
					thread(center+delta+U*(.69+.22*k),center+delta-U*(.08-.126*k))
			var a:=center+U*.87
			rail([a+U*.62,a+U*.2,a,a-U*.25,a-U*.41],[.01,.17,.24,.13,.008],LIGHT,1.,14)
			arc(a,R*.37,F*.32+U*.115,0.,TAU,.023,SILVER,18)
		# Two scales of the same broken instrument. The nearer casting is
		# legible from above. Its source stands far beyond the eastern reef.
		_belfry(Vector3(6.02,-.48,-8.32),R,F,.285,-.13,32)
		_belfry(Vector3(30.8,-1.08,3.8),F,-R,1.,.23,74)

	# Build the sounding bow from its turned cross section. The bronze rolls
	# under at the lip and continues up the inside of the casting. The two
	# torn edges wander independently, exposing the thickness at each break.
	func _belfry(base:Vector3,right:Vector3,front:Vector3,k:float,tilt:float,slices:int)->void:
		var up:=(U+right*tilt).normalized()
		var across:=(right-U*tilt).normalized()
		var mouth:=base+(U*5.42+right*.24)*k
		var crown:=mouth+up*4.29*k
		var bronze:=Color(.056,.71,.011,0.)
		var oxide:=Color(.126,.38,.073,0.)
		var flint:=Color(.082,.043,.005,0.)
		var enamel:=Color(.48,.25,.079,0.)
		# Radius and height in metres from the lip, counterclockwise in section.
		var profile:=[Vector2(3.04,.02),Vector2(3.13,.14),Vector2(3.05,.29),
			Vector2(2.84,.39),Vector2(2.76,.49),Vector2(2.81,.58),
			Vector2(2.46,.92),Vector2(2.11,1.56),Vector2(1.84,2.81),
			Vector2(1.82,3.16),Vector2(1.89,3.26),Vector2(1.85,3.37),
			Vector2(1.74,3.4),Vector2(1.53,3.87),Vector2(.86,4.24),
			Vector2(.28,4.33),Vector2(.28,4.12),Vector2(1.33,3.71),
			Vector2(1.57,3.22),Vector2(1.66,2.68),Vector2(1.96,1.23),
			Vector2(2.55,.37),Vector2(2.78,.035),Vector2(3.04,.02)]
		var rims:=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
		var count:=profile.size()
		var start:=points.size()
		for i in slices+1:
			var t:=float(i)/slices
			var ring:=points.size()
			for j in count:
				var p:Vector2=profile[j]
				var height:=p.y/4.33
				var split:=sin(p.y*3.4+.88)*.056+cos(p.y*8.15)*.027
				var a:=lerpf(.52+.28*(1.-height)+split,5.86-.43*(1.-height)-split*1.72,t)
				var face:=across*sin(a)+front*cos(a)
				var wear:=.039*sin(7.*a+.23*p.y)+.018*cos(21.*a)+.022*sin(3.*a-.63*p.y)
				var drop:=-.27*exp(-absf(t-.096)*29.)+.14*sin(3.8*a)
				var pos:=mouth+k*(face*(p.x+wear)+up*(p.y+drop*pow(1.-height,3.)))
				var segment:Vector2=profile[mini(j+1,count-1)]-profile[maxi(0,j-1)]
				var normal:Vector3=(face*segment.y-up*segment.x).normalized()
				var paint:=bronze
				if j in [0,1,5,10,14]:paint=enamel if j==5 else SILVER
				elif j in [2,3,6,9,12]:paint=oxide
				elif j>15:paint=DEEP
				if i==0 or i==slices:paint=VEIN
				points.append(pos)
				normals.append(normal)
				paints.append(paint)
				seeds.append(Vector2(t,base.z))
				origins.append(Vector2(base.x,base.y))
				if j==1:rims[0].append(pos+face*.012*k)
				if j==5:rims[1].append(pos+face*.018*k)
				if j==11:rims[2].append(pos+face*.014*k)
				if i>0 and j>0:
					var b:=ring+j
					indices.append_array(PackedInt32Array([b-count-1,b-1,b,b-count-1,b,b-count]))
		# Join the fractured edges across the hollow wall.
		for edge in [start,start+slices*count]:
			var outside:=0
			var inside:=count-2
			while outside<15 or inside>16:
				var next_out:bool=outside<15 and (inside==16 or profile[outside+1].y<=profile[inside-1].y)
				if next_out:
					indices.append_array(PackedInt32Array([edge+outside,edge+inside,edge+outside+1]))
					outside+=1
				else:
					indices.append_array(PackedInt32Array([edge+outside,edge+inside,edge+inside-1]))
					inside-=1
		for r in 3:
			var widths:=PackedFloat32Array()
			for i in slices+1:widths.append(k*(.029 if r==1 else .043))
			rail(rims[r],widths,VEIN if r==1 else SILVER,1.,6)
		# An eccentric clapper hangs vertically even as the bronze pitches.
		var tongue:=crown-U*4.59*k
		rail([crown+U*.58*k,crown,crown-U*.55*k,tongue+U*.92*k,tongue,tongue-U*.54*k],
			[.07*k,.31*k,.16*k,.077*k,.29*k,.031*k],INK,.91,12)
		jewel(tongue,.34*k,bronze,1.24,13)
		arc(tongue,across*.345*k,front*.345*k,0.,TAU,.025*k,VEIN,21)
		# Weathered basalt tines carry an old tension line. Two different
		# fractures interrupt the outer strata, well above the high-water mark.
		for s:float in [-1.,1.]:
			var foot:=base+right*s*3.33*k
			var tip:=base+(right*(4.68*s+.78)+U*(12.67 if s<0. else 10.96)-front*.48)*k
			var joint:=foot+(right*s*1.41+U*5.46)*k
			var drift:=(right*s*.35-front*.13)*k
			var neck:=tip.lerp(joint,.35)+drift
			rail([foot-U*3.*k,foot,foot+U*2.7*k+drift,joint,neck,tip,tip+U*.24*k],
				[2.26*k,1.69*k,1.06*k,.81*k,.56*k,.31*k,.017*k],flint,.77,11)
			for q in 5:
				var shift:=k*(right*s*(.37+q*.244)+front*(.15*cos(1.72*q)-.17))
				var crack:=tip.lerp(joint,.28+.13*q+.061*sin(4.1*q+s))+shift
				var w:=k*(.22+.04*cos(1.66*q))
				rail([foot+shift-U*.4*k,foot+shift+drift+U*1.4*k,joint+shift,crack,crack+U*k*.16],
					[2.4*w,1.49*w,1.12*w,.77*w,.014*k],HIDE if q%2 else DEEP,.81,7)
			var front_rim:=joint+front*.61*k
			curve(foot+front*k,front_rim+front*.61*k,neck+front*.38*k,tip,Vector3(.158,.083,.012)*k,PEARL,.57,19)
			var pin:=tip.lerp(neck,.19)+front*.2*k
			for d:float in [-.47,.47]:
				var lug:=crown+front*d*k+across*s*.54*k-U*.23*k
				line(lug,pin+front*d*k*.28,.033*k,SILVER,6)
			jewel(pin,.19*k,INK,1.17,8)

	# An open lens, the iris cut from seven interleaved shell blades.
	func mirror() -> void:
		for i in 3:
			var origin:=Vector3([-2.14,-6.32,-10.51][i],1.47,-6.83)
			var size:float=[1.3,1.,.75][i]
			var radius:=R*size
			var axis:=(U*.945+F*.32)*size
			for s:float in [-1.,1.]:
				var foot:=origin+radius*s*.95-U*2.71
				curve(foot,foot+axis*1.57,origin+radius*s*1.13,origin+radius*s*.76+axis*.65,
					Vector3(.28,.11,.013),HIDE)
			arc(origin,radius,axis,0.,TAU,.079,SILVER,50)
			arc(origin,radius*1.13,axis*1.13,.14,4.76,.033,PEARL,47)
			for k in 7:
				var a:=TAU*k/7.
				var outward:=radius*cos(a)+axis*sin(a)
				var around:=-radius*sin(a)+axis*cos(a)
				curve(origin+outward*.98,origin+outward*.94+around*.53,
					origin+outward*.15+around*.76+F*.2,origin+around*.39,
					Vector3(.10,.324,.008),VEIN if k%3==0 else PEARL,.27)
			for k in 27:
				var spoke:=radius*cos(k*.23271)+axis*sin(k*.23271)
				line(origin+spoke*1.026,origin+spoke*(1.2 if k%3==0 else 1.098),.016,SILVER)
			jewel(origin,.283*size,TEAR,1.17,16)
			jewel(origin+F*.226*size,.09*size,DEEP,2.36,9)

	# Two ancient wyrm prows, each shaped along a tapering spine. Keeping
	# the stone whiskers outboard leaves the watchfires open between them.
	func ancestors() -> void:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*7.68,1.77,-7.36)
			var toward:=(-s*R*.68+F*.74).normalized()
			var side:=U.cross(toward)
			curve(p+R*s*.28-U*3.1,p+R*s*2.37-U*1.15,p-R*s*.2-U*.02,p,
				Vector3(.86,.64,.41),HIDE,1.12,19)
			rail([p-toward*.64,p-toward*.31,p,p+toward*.42-U*.08,p+toward*.91-U*.29,p+toward*1.12-U*.24],
				[.09,.38,.489,.38,.269,.012],PEARL,.75,12)
			for h:float in [-1.,1.]:
				var v:=side*h
				jewel(p+toward*.31+v*.39+U*.025,.083,LIGHT,1.32)
				for j in 4:
					var start:=p+v*.3-toward*(j*.16)+U*(.17-.09*j)
					var tip:=p+v*(.65+j*.16)-toward*(1.08+j*.28)+U*(1.46-j*.27)
					curve(start,start+U*.53,tip-U*.69,tip,Vector3(.197,.096,.008),VEIN,.52)
				var snout:=p+toward*.69-U*.17+v*.23
				var end:=p+v*1.31-toward*.69-U*.4
				curve(snout,snout+v*.7-U*.77,end-U*.62,end,Vector3(.054,.03,.004),SILVER)
				curve(p+toward*.12+v*.22+U*.32,p+v*.65+U*1.08,p+v*.42+U*1.12-toward*.92,
					p+v*.45+U*1.66-toward*1.35,Vector3(.152,.1,.005),SILVER)
			for j in 8:
				var t:=float(j)/8.
				var top:=p+R*s*.28-U*3.1
				var spine:=top.bezier_interpolate(p+R*s*2.37-U*1.15,p-R*s*.2-U*.02,p,t)
				arc(spine,R*(.66-.18*t),F*(.8-.22*t),.17,PI-.17,.057,PEARL,14)

	# Wind reeds turn upward beside the existing organ. A dark inner cone,
	# pale rim and suspended bead give every flared mouth its own cavity.
	func registers() -> void:
		for s:float in [-1.,1.]:
			var root:=Vector3(-1.63+s*8.86,.0,-6.74)
			for k in 7:
				var p:=root+R*s*(k-3.)*.576
				var high:=1.13+.31*k+.4*sin(k*1.52)
				var rim:=p+U*high+F*.28
				var opening:=F*.87+U*.49
				curve(p-U*1.6,p-R*s*.5+U*.32,rim-opening*.94,rim-opening*.32,
					Vector3(.24,.1,.11),VEIN if k%2 else PEARL,.84)
				var neck:=rim-opening*.33
				rail([neck,neck+opening*.16,rim,rim+opening*.033,rim+opening*.047],
					[.11,.142,.263,.271,.243],SILVER,1.,14)
				rail([rim-opening*.26,rim-opening*.135,rim+opening*.047],[.004,.095,.244],DEEP,1.,14)
				arc(rim+opening*.06,R*.235,Vector3(0.,.87,-.49)*.235,.0,TAU,.017,VEIN,16)
				jewel(rim+opening*.142,.065,TEAR,1.18,7)
				if k>0:
					arc(p-R*s*.28+U*.81,R*.283,U*.46,-PI,.0,.028,SILVER,11)
			curve(root-R*2.15-U,root-R*1.42+U*1.17,root+R*1.43+U*1.17,
				root+R*2.15-U,Vector3(.32,.08,.28),INK,.66,16)

	# Ash carried right by a single wind. The amberwood grain has worn away
	# to three bare arcs, with mother-of-pearl showing under the dark bark.
	func grove() -> void:
		for i in 3:
			var size:float=[1.11,.92,.72][i]
			var root:=Vector3([-2.47,-9.41,4.62][i],-.4,-7.13-.27*i)
			var crown:=root+Vector3(1.34,3.8,.09)*size
			curve(root-U,root-R*1.28+U*1.62,root+R*.43+U*2.74,crown,
				Vector3(.84,.24,.046),HIDE,.82,17)
			for s:float in [-1.,1.]:
				var foot:=root+R*s*2.23
				curve(foot-U,foot+U*.87,root+R*.11+U*.19,root+U*.82-R*.41,
					Vector3(.38,.169,.073),INK)
				for k in 4:
					var f:=s*(2.82-k*.39)
					var a:=(root-U).bezier_interpolate(root-R*1.28+U*1.62,root+R*.43+U*2.74,crown,.34+.132*k)
					var b:=a+Vector3(f*.33,.68,.13)
					var end:=a+Vector3(f+.68,1.01+.29*k,-.05)*size
					var c:=end+Vector3(-.72,-.83,.1)
					curve(a,b,c,end,Vector3(.16,.073,.006),HIDE,.79)
					curve(a+F*.119,b+F*.09,c+F*.047,end,Vector3(.019,.011,.003),VEIN,.76,9)
					for j in 3:
						var leaf:=a.bezier_interpolate(b,c,end,.27+.24*j)
						var t:=leaf+Vector3(.25+.21*j,.54+.14*j,.166*j)
						curve(leaf,leaf+U*.51,t-R*.42,t,Vector3(.046,.018,.005),SILVER,.64,7)
						curve(t-R*.12-U*.08,t+U*.08,t+R*.18,t+R*.37+U*.12,Vector3(.003,.128,.004),PEARL,.33,6)
		for j in 57:
			var mote:=Vector3(random.randf_range(-12.,7.),random.randf_range(-.24,2.1),random.randf_range(-6.8,-6.2))
			jewel(mote,random.randf_range(.017,.044),ASH,1.54,5)

	# The high ribs are grown from a single articulated spine. Far more
	# slender broken ribs reveal little pockets of light within the bone.
	func marrow() -> void:
		for s:float in [-1.,1.]:
			var foot:=Vector3(s*5.31,-.23,-7.34)
			var last:=foot
			for i in 8:
				var t:=i/7.
				var p:=foot+Vector3(s*.81*i,.42*sin(t*PI),.45*cos(t*PI))
				if i:line(last,p,.157,HIDE,10)
				last=p
				jewel(p,.31,PEARL,.84)
				var size:=.53+.47*sin(.4+t*PI*.88)
				var tip:=p+Vector3(-s*.92,3.42,-.22)*size
				var a:=p+Vector3(s*.37,.74,.7)
				var b:=tip+Vector3(s*1.43,-.17,.44)
				curve(p,a,b,tip,Vector3(.24,.174,.017),PEARL,.84,15)
				curve(p+F*.16,a+F*.16,b+F*.15,tip,Vector3(.032,.026,.004),VEIN)
				var hollow:=p+Vector3(-s*.33,1.47,.07)*size
				curve(p-U*.2,p-R*s*.91+U*.36,hollow+U*.04-R*s*.61,hollow,
					Vector3(.177,.083,.01),SILVER,.78)
				jewel(hollow-U*.32,.132,TEAR,1.41)
				for v in 3:
					var t0:=.23+.085*v
					var at:=p.bezier_interpolate(a,b,tip,t0)
					jewel(at,.216-v*.013,HIDE,.57,9)

	# The occulting body hangs clear of the crescent, so changing the
	# approach reveals a physical gap between the two celestial bodies.
	func eclipse() -> void:
		var p:=Vector3(-2.18,1.52,-7.43)
		var up:=U*.91-F*.414
		var forward:=R.cross(up)
		rail([p-forward*.17,p-forward*.07,p,p+forward*.07,p+forward*.17],
			[.001,1.44,1.487,1.44,.001],LIGHT,1.,72)
		var shade:=p+R*.29+up*.18+forward*.364
		rail([shade-forward*.16,shade-forward*.09,shade,shade+forward*.127,shade+forward*.26],
			[.002,1.34,1.48,1.35,.002],DEEP,1.,72)
		arc(shade,R*1.484,up*1.484,0.,TAU,.023,SILVER,72)
		for i in 3:
			var w:=1.74+.133*i
			arc(p,R*w,up*w,.97+i*.117,PI*1.92-i*.24,.046 if i==1 else .018,PEARL,47)
		for i in 37:
			var angle:=TAU*i/37.
			var out:=R*cos(angle)+up*sin(angle)
			var cross_axis:=R*sin(angle)-up*cos(angle)
			var length:=2.35+.59*cos(angle*8.)+.16*sin(angle*11.)
			curve(p+out*1.56,p+out*1.95+cross_axis*.206,p+out*length-cross_axis*.13,
				p+out*length+cross_axis*.096,Vector3(.023,.128 if i%2 else .043,.006),SILVER,.5,7)
		for s:float in [-1.,1.]:
			var far:=p+R*s*6.23-U*.42
			curve(far-R*s*1.81,far-R*s*.66-U*1.71,far+R*s*1.84-U,far+R*s*1.66+U*1.44,
				Vector3(.05,.46,.02),VEIN,.43,21)
			jewel(far,.64,INK)
			arc(far,R*.82,up*.82,0.,TAU,.026,PEARL)
			for j in 4:
				jewel(p+R*s*(2.87+.483*j)+U*.22*cos(j),.068+.029*j,TEAR,1.,7)

	# A broken keel rises above nine suspended sounding leads. The knotted
	# measurement lines and unequal water marks distinguish the nine drops.
	func soundings() -> void:
		var center:=Vector3(-3.52,2.64,-7.42)
		var keel:=PackedVector3Array()
		for i in 9:
			var x:=float(i-4)
			var p:=center+Vector3(x*1.64,.073*x*x,.047*x*x)
			keel.append(p)
			var top:=p+F*.22
			var weight:=top-U*(2.41-.19*i)
			line(top,weight,.023,SILVER,7)
			for j in range(1,10-i):
				jewel(top-U*(j*.225),.044,VEIN,.74,6)
			var drop:=weight+U*.086
			rail([drop+U*.32,drop+U*.137,drop,drop-U*.406,drop-U*.59],
				[.015,.158,.234,.089,.009],PEARL,.87,8)
			rail([drop+U*.03,drop,drop-U*.06],[.223,.247,.218],SILVER,.92,9)
			jewel(drop-U*.732,.096,TEAR,1.88)
			for s:float in [-1.,1.]:
				var end:=p+Vector3(s*.68,.98,-.21)
				curve(p,p+R*s*.79,end-U*.51,end,Vector3(.167,.105,.018),HIDE,.77)
			if i:
				var q:=keel[i-1]
				curve(q+F*.141,q+U*-.69+F*.1,p+U*-.69+F*.1,p+F*.141,
					Vector3(.032,.021,.032),VEIN)
				curve(q-U*4.,q-U*2.+F*.39,p-U*3.+F*.08,p-U*2.,
					Vector3(.021,.12,.016),VEIN,.41)
		rail(keel,[.08,.27,.39,.45,.48,.45,.39,.27,.08],HIDE,.86,13)
		for s:float in [-1.,1.]:
			var end:=center+Vector3(7.84*s,2.63,.18)
			var corner:=keel[0] if s<0. else keel[-1]
			curve(corner,corner+R*s*.84,end-U*.96,end,Vector3(.15,.55,.013),PEARL,.58,18)

	# Each silver reliquary is an open pod. The outer lip is hammered metal,
	# the inner leaves are translucent-looking nacre around a floating vow.
	func vows() -> void:
		for i in 4:
			var root:=Vector3([-10.11,-5.13,-1.7,4.94][i],-.39,-6.94-.08*i)
			var size:float=[1.28,.78,1.11,1.27][i]
			var fruit:=root+U*1.91*size
			rail([root-U*1.25,root,root+U*.46,root+U*.7],[.49,.74,.47,.23],HIDE,1.,12)
			for j in 7:
				var a:=TAU*(j+.5)/7.
				var out:=(R*cos(a)+F*sin(a))*size
				var peak:=2.24-.72*sin(a)+.11*sin(3.*a)
				var tip:=root+out*.91+U*(peak*size)
				var elbow:=root+out*1.43+U*(.86*size)
				var upper:=tip+out*.33-U*.84
				curve(root,elbow,upper,tip,Vector3(.18,.51,.012),PEARL,.35,17)
				curve(root+out*.14,elbow+out*.13,upper+out*.115,tip,
					Vector3(.056,.038,.006),SILVER,.97,14)
				jewel(tip,.072,VEIN,1.51,7)
			var d:=U*size
			rail([fruit-d*.83,fruit-d*.38,fruit+d*.02,fruit+d*.31,fruit+d*.68],
				[.002,.224*size,.36*size,.208*size,.002],TEAR,.81,6)
			for s:float in [-1.,1.]:
				arc(fruit,R*.534*size+F*s*.29,U*.89*size,0.,TAU,.028,SILVER,28)
