extends "res://code/ivory_drake.gd"

# Small-scale anatomy shared by the two wild species. Each animal still
# owns its own silhouette, joints, proportions and surface response.
enum Mark { HIDE, KERATIN, BONE, RIM, GLOW, WEB, MASK, INK, THROAT, WHISKER, IRIS, LID, SCAR }
const NIGHT:=Color("0c1421")
const BROW:=Color("415265")
const SKIN:=Color("314459")
const SCUTE:=Color("627583")
const FOAM:=Color("a7b2b1")
const FOSSIL:=Color("9e9885")
const ROCK:=preload("res://art/slate_scales.png")
const ETCH:=preload("res://art/etching.webp")
const PORE:=preload("res://art/ossuary_limestone_normal.png")
static var offsets:=.0

# Both jaws articulate about the real hinge. The animation player owns
# the timeline, including the manual breath seek during the Watchfire cast.
class Tide extends Node:
	var animator:AnimationPlayer
	var skin:ShaderMaterial
	var veil:ShaderMaterial
	var jaw:MeshInstance3D
	var head:MeshInstance3D
	var hinge:Vector3
	var gape:=.24
	var last:=-1.
	var blink:=.0
	var elapsed:=.0
	var stagger:=.0

	func _process(dt:float):
		var strength:=0.
		var clip:=animator.assigned_animation
		if clip=="breath" or clip=="cast":
			var fraction:=animator.current_animation_position/maxf(.001,animator.current_animation_length)
			strength=smoothstep(.02,.34,fraction)*(1.-smoothstep(.68,.92,fraction))
			if clip=="cast":strength*=.57
		if animator.is_playing():elapsed+=dt
		var cycle:=fposmod(elapsed+stagger,7.61)
		# A slow downward sweep and a still slower re-opening. Casting
		# suppresses the blink, so an advancing warning remains readable.
		blink=smoothstep(5.83,6.016,cycle)*(1.-smoothstep(6.055,6.49,cycle))*(1.-strength)
		var search:=.041*sin(.77*elapsed+stagger)+.074*(smoothstep(2.07,2.24,cycle)-smoothstep(3.41,3.98,cycle))
		var phase:=Vector3(blink,search,elapsed+stagger)
		skin.set_shader_parameter("tides",phase)
		veil.set_shader_parameter("tides",phase)
		if not is_equal_approx(last,strength):
			skin.set_shader_parameter("charge",strength)
			veil.set_shader_parameter("charge",strength)
			last=strength
		if is_instance_valid(jaw):
			var angle:=strength*gape+.011*(1.+cos(2.56*elapsed+stagger))
			var basis:=Basis(Vector3.RIGHT,angle)
			jaw.transform=Transform3D(basis,hinge-basis*hinge)
		if is_instance_valid(head):
			# The serpent rolls its head against the current. Its jaw and
			# forehead follow this motion in both the visual and pick rigs.
			var beat:=elapsed+stagger
			var pivot:=Vector3(.0,1.747,.723)
			var sway:=Basis.from_euler(Vector3(.047*sin(beat*1.63)-.102*strength,
				.061*cos(.89*beat)*(1.-strength),.057*cos(beat*1.51)))
			head.transform=Transform3D(sway,pivot-sway*pivot)

	func crown(chest:Node3D,mesh:ArrayMesh):
		head=MeshInstance3D.new()
		head.name="TideCrown"
		head.mesh=mesh
		head.set_surface_override_material(0,skin)
		if mesh.get_surface_count()>1:head.set_surface_override_material(1,veil)
		head.extra_cull_margin=.163
		chest.add_child(head)
		jaw.reparent(head,false)

static func _muscles(figure:Node3D,tag:String,skin:ShaderMaterial,bone:ArrayMesh,hinge:Vector3,gape:float) -> Tide:
	var tide:=Tide.new()
	tide.name=tag
	tide.animator=figure.get_node("Animator")
	tide.skin=skin.duplicate()
	tide.veil=ShaderMaterial.new()
	tide.veil.shader=preload("res://code/brine_silk.gdshader")
	tide.veil.set_shader_parameter("brine",skin.get_shader_parameter("brine"))
	tide.veil.set_shader_parameter("silk",preload("res://art/membrane.webp"))
	tide.veil.set_shader_parameter("pores",ETCH)
	tide.stagger=offsets
	offsets=fposmod(offsets+2.037,5.51)
	tide.hinge=hinge
	tide.gape=gape
	tide.jaw=MeshInstance3D.new()
	tide.jaw.name="Mandible"
	tide.jaw.mesh=bone
	tide.jaw.material_override=tide.skin
	figure.get_node("Joint0/Joint1").add_child(tide.jaw)
	figure.add_child(tide)
	return tide

static func _skin(brine:bool) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://code/storm_drake.gdshader")
	m.set_shader_parameter("brine",brine)
	m.set_shader_parameter("slate",ROCK)
	m.set_shader_parameter("limestone",PORE)
	m.set_shader_parameter("erosion",ETCH)
	return m

static func _mount(chest:Node3D,parts:Dictionary,tide:Tide) -> void:
	for path in parts:
		var segment:=chest.get_node(path) as MeshInstance3D
		segment.mesh=parts[path]
		segment.material_override=null
		segment.set_surface_override_material(0,tide.skin)
		if segment.mesh.get_surface_count()>1:
			segment.set_surface_override_material(1,tide.veil)
		segment.extra_cull_margin=.175

func _begin(material:Material) -> void:
	solid.clear()
	solid_count=0
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	solid.set_material(material)
	sails.clear()
	sail_count=0
	sails.begin(Mesh.PRIMITIVE_TRIANGLES)

func _done() -> ArrayMesh:
	solid.generate_tangents()
	var mesh:=solid.commit()
	if sail_count>0:sails.commit(mesh)
	return mesh

func _reed(points:Array,start:float,end:float,paint:Color,kind:int,steps:int,sides:int,sway:=false) -> void:
	var a:Vector3=points[0]
	var b:Vector3=points[1]
	var c:Vector3=points[2]
	var d:Vector3=points[3]
	var across:=Vector3.RIGHT if absf(a.direction_to(b).x)<.92 else Vector3.UP
	for i in range(-1,steps+1):
		var t:=maxf(.0,i/float(steps))
		var pos:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(axis).normalized()
		var face:=across.cross(axis)
		var width:=lerpf(end,start,pow(1.-t,.81))
		if i<0:
			pos-=axis*width*.91
			width*=.002
		for j in sides+1:
			var u:=j/float(sides)
			var n:=across*cos(TAU*u)+face*sin(TAU*u)
			_vertex(pos+n*width,n,paint,Vector2(u,t),kind,t if sway else .0)
			if i>=0 and j:_quad(solid,solid_count-1,sides+1)

func _panel(origin:Vector3,left:Vector3,right:Vector3,bow:Vector3,seed:float,fold:float,taut:float,wear:float) -> void:
	var normal:Vector3=(left-origin).cross(right-origin).normalized()
	if normal.y<0.:normal=-normal
	for row in 16:
		var v:=row/15.
		for col in 25:
			var u:=col/24.
			var end:=left.lerp(right,u)
			var notch:=pow(maxf(.0,cos(18.9*u+seed*4.77)),12.)*wear*(.48+.85*absf(sin(seed*22.6)))
			var span:=(.005+.995*v)*(1.-(taut+notch)*sin(PI*u))
			var point:=origin.bezier_interpolate(origin.lerp(end,.33)+bow,origin.lerp(end,.71)+bow*.35,end,span)
			point+=normal*sin(PI*u)*fold*(sin(PI*v*.814)+.149*v*sin(18.84*u+seed))
			sails.set_uv(Vector2(u,v))
			sails.set_uv2(Vector2(seed,0.))
			sails.set_normal(normal)
			sails.add_vertex(point)
			sail_count+=1
			if row and col:_quad(sails,sail_count-1,25)

# Catmull-Rom interpolation through the measured stations keeps the
# throat and jaw continuous when a cross-section swings into a bend.
func _section(stations:Array,t:float) -> Array:
	var i:=mini(stations.size()-2,int(t))
	var a:Array=stations[maxi(0,i-1)]
	var b:Array=stations[i]
	var c:Array=stations[i+1]
	var d:Array=stations[mini(i+2,stations.size()-1)]
	var v:=t-i
	var row:=[]
	for j in 5:row.append(cubic_interpolate(b[j],c[j],a[j],d[j],v))
	row[3]=maxf(.001,row[3])
	row[4]=maxf(.001,row[4])
	return row

func _neck(stations:Array,pigment:Color,kind:=Mark.HIDE,sides:=30,steps:=3) -> void:
	var centers:=PackedVector3Array()
	var radii:=PackedVector2Array()
	for i in (stations.size()-1)*steps+1:
		var r:=_section(stations,i/float(steps))
		centers.append(Vector3(r[0],r[1],r[2]))
		radii.append(Vector2(r[3],r[4]))
	var wide:=Vector3.RIGHT
	var arc:=.0
	var wrap:=3. if kind==Mark.HIDE else 1.
	for i in centers.size():
		var a:=maxi(0,i-1)
		var b:=mini(centers.size()-1,i+1)
		var axis:=centers[a].direction_to(centers[b])
		wide=wide.slide(axis).normalized()
		var up:=axis.cross(wide)
		var slope:=(radii[b]-radii[a])/maxf(.001,centers[b].distance_to(centers[a]))
		arc+=centers[i].distance_to(centers[a])
		for j in sides+1:
			var u:=float(j)/sides
			var x:=sin(TAU*u)
			var y:=cos(TAU*u)
			var normal:=(wide*x*radii[i].y+up*y*radii[i].x).normalized()
			normal=(normal-axis*(x*x*slope.x+y*y*slope.y)*.64).normalized()
			var point:=centers[i]+wide*x*radii[i].x+up*y*radii[i].y
			var paint:=pigment.lerp(SCUTE,.49*smoothstep(.32,.96,-y)) if kind==Mark.HIDE else pigment
			_vertex(point,normal,paint,Vector2(wrap*u,-arc),kind)
			if i and j:_quad(solid,solid_count-1,sides+1)

# Cross-sections are ridged and flattened. Narrowing under the root buries
# each blade in the previous one, leaving no open cylinders at the socket.
func _sickle(a:Vector3,b:Vector3,c:Vector3,d:Vector3,face:Vector3,w:float,h:float,paint:Color,
		steps:=15,sides:=12,kind:=Mark.KERATIN,chipped:=.0) -> void:
	var seed:=a.dot(Vector3(38.1,-58.63,117.51))
	var across:=a.direction_to(b).cross(face).normalized()
	if across.is_zero_approx():across=a.direction_to(b).cross(Vector3.BACK).normalized()
	for i in range(-1,steps+1):
		var t:=maxf(.0,i/float(steps))
		var p:=a.bezier_interpolate(b,c,d,t)
		var axis:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(axis).normalized()
		var out:=across.cross(axis)
		var r:=pow(maxf(.0004,1.-t),.774)*(.81+.52*sin(PI*t))
		r*=1.+.037*sin(seed+t*28.)+.017*cos(73.*t-seed)
		if i<0:
			p-=axis*w*.65+out*h*.53
			r=.004
		for j in sides+1:
			var u:=j/float(sides)
			var theta:=TAU*u+.127*t*sin(seed+2.*t)
			var x:=sin(theta)
			var y:=cos(theta)
			var chip:=pow(maxf(.0,cos(t*43.+seed*.62+3.*x)),14.)*pow(absf(x),4.)*chipped
			var ridge:=pow(maxf(.0,y),11.)
			var fluting:=1.+.057*sin(5.*theta+1.94*t)+.028*cos(7.*theta-1.6*t)-chip
			var profile:=across*x*w+out*h*(.689*y+.34*ridge)
			var normal:=(across*(x*h)*(1.+2.75*ridge)+out*y*w).normalized()
			var high:=.23*ridge+.33*t*t+.076*absf(x)
			var ink:=paint.lerp(FOAM,high)*(.828+.152*t+.126*cos(4.*theta+.68*sin(t*7.7))-.42*chip)
			ink.a=1.
			_vertex(p+profile*fluting*r,normal,ink,Vector2(u,t),kind)
			if i>=0 and j:_quad(solid,solid_count-1,sides+1)

# A pointed opening, a convex cornea and independent lid beds. The near
# edge of each lid travels exactly as far as the cornea's cut edge. The
# far edge of the lid remains sewn to the skull through the entire blink.
func _gaze(at:Vector3,s:float,face:Vector3,width:float,rise:float,drop:float,slant:float) -> void:
	var n:=face.normalized()
	var along:=Vector3(s*n.z,0.,-absf(n.x)).normalized()
	var upright:=Vector3.UP.slide(n).normalized()
	const N:=32
	for band in [0,1,-1]:
		var steps:=10 if band==0 else 8
		for row in steps+1:
			var v:=row/float(steps)
			for j in N+1:
				var u:=j/float(N)
				var x:=u*2.-1.
				var arc:=pow(maxf(.0003,1.-x*x),.82)
				var crease:=slant*x+.024*width*cos(x*3.1)
				var top:=rise*arc*(1.-.19*x)
				var bottom:=-drop*arc*(1.+.25*x)
				var off:=lerpf(bottom,top,v)
				var uv:=Vector2(x,off/width)
				var normal:=n
				var tint:=NIGHT
				var height:=width*(.185+.20*arc-.18*x*x+.119*arc*sin(PI*v))
				var mode:=Mark.IRIS
				var close_by:=-off
				if band:
					mode=Mark.LID
					var start:=top if band>0 else bottom
					var hinge:=.26+.74*arc
					off=start+band*v*width*(.48 if band>0 else .396)*hinge
					close_by=-start*(1.-smoothstep(.0,.885,v))
					height=width*(.185+.20*arc-.18*x*x+.107*sin(PI*v*2.7)-.386*v*v)
					normal=(n+upright*band*.23*cos(v*TAU)+along*x*.35).normalized()
					tint=SKIN.lerp(SCUTE,.42*sin(PI*v))
					uv=Vector2(x,v)
				else:normal=(n+upright*off/width*.77+along*x*.71).normalized()
				var point:=at+along*x*width+upright*(crease+off)+n*height
				_vertex(point,normal,tint,uv,mode,close_by)
				if row and j:_quad(solid,solid_count-1,N+1)
	# Folds pull back at the temple and split just below the lower lid.
	for i in 3:
		var q:=at-upright*(drop+width*(.19+.167*i))
		var a:=q+along*width*(-.82+.29*i)
		var b:=q+along*width*(-.25+.26*i)+n*width*.51
		var c:=q+along*width*1.24+n*width*.59
		var d:=q+along*width*(1.71+.28*i)+upright*width*(.45-.17*i)-n*.076
		_sickle(a,b,c,d,n,width*(.114-.015*i),width*.083,BROW,12,8,Mark.MASK)

# Deep recess, flared outer lip and an overhanging upper fold.
func _narial(at:Vector3,s:float,n:Vector3,size:float) -> void:
	var face:=n.normalized()
	var across:=Vector3(s*n.z,0.,-absf(n.x)).normalized()
	var up:=Vector3.UP.slide(face).normalized()
	var cross_section:=[Vector2(.001,.043),Vector2(.62,.119),Vector2(.69,.46),Vector2(.86,.538),
		Vector2(1.03,.389),Vector2(1.24,.0),Vector2(1.38,-.29)]
	for i in cross_section.size():
		var k:Vector2=cross_section[i]
		for j in 25:
			var u:=j/24.
			var x:=cos(TAU*u)
			var y:=sin(TAU*u)
			var v:=across*x+up*(y*(.511+.15*x)+.245*x)
			var normal:=(face+v*(.0 if i<2 else (-.94 if i==2 else .74))).normalized()
			var p:=at+size*(v*k.x+face*k.y*(.86+.25*y))
			_vertex(p,normal,NIGHT if i<3 else BROW,Vector2(u,i/6.),Mark.INK if i<3 else Mark.MASK)
			if i and j:_quad(solid,solid_count-1,25)
