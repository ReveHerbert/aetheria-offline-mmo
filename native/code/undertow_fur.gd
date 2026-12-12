extends "res://code/ivory_drake.gd"

# Additional finishes share the hart's one chest and four leg surfaces.
# The fur lies along each section's true tangent, away from the muzzle.
const SILK:=5
const FOREST:=6
const WET:=7
const LENS:=8
const LID:=9
const EAR:=10
const EBONY:=11
const TUFT:=12
const NIGHT:=Color("#243344")
const PLUME:=Color("#415669")
const ASH:=Color("#829299")
const LICHEN:=Color("#7d887f")
const CREAM:=Color("#c1c3b9")
const INK:=Color("#101b27")
const UP:=Vector3.UP
const SIDE:=Vector3.RIGHT
const FORE:=Vector3.BACK

func _noise(k:float)->float:
	return fposmod(sin(k*116.59+8.29)*5371.9981,1.)

# Close to the axis, keeping the ring finite avoids collapsed polar quads.
func _bead(p:Vector3,r:Vector3,tint:Color,kind:int,yaw:=.0)->void:
	var rows:=8 if r.length_squared()<.012 else 14
	for i in rows+1:
		var v:=.002+.996*i/rows
		for j in 17:
			var u:=j/16.
			var n:=Vector3(cos(u*TAU)*sin(v*PI),cos(v*PI),-sin(u*TAU)*sin(v*PI))
			_vertex(p+(r*n).rotated(UP,yaw),(n/r).normalized().rotated(UP,yaw),tint,Vector2(u,v),kind)
			if i and j:_quad(solid,solid_count-1,17)

# A narrow arched lock, with a folded ridge, split tip and a small amount
# of independent motion at the ends. Solid silhouette at grazing angles.
func _lock(a:Vector3,b:Vector3,c:Vector3,d:Vector3,face:Vector3,w:float,tone:Color,tip:Color,steps:int=5,sway:=.0,kind:=TUFT):
	var seed:=a.dot(Vector3(81.93,137.51,223.6))
	var initial:=a.direction_to(b)
	if absf(initial.dot(face))>.958:face=SIDE if absf(initial.x)<.8 else UP
	var across:=initial.cross(face).normalized()
	for i in steps+1:
		var t:=float(i)/steps
		var point:=a.bezier_interpolate(b,c,d,t)
		var heading:=a.bezier_derivative(b,c,d,t).normalized()
		across=across.slide(heading).normalized()
		var outward:=across.cross(heading)
		var rad:=w*(.025+(.61+.52*sin(PI*t))*(1.-t*t))
		for j in 3:
			var x:=float(j-1)
			var n:=(outward+across*x*.68).normalized()
			var p:=point+across*(x*rad+.097*rad*sin(seed+t*9.))
			if j==1:p+=outward*rad*.28
			var dye:=tone.lerp(tip,smoothstep(.03,1.,t))
			_vertex(p,n,dye,Vector2((x+1.)*.5,t),kind,t*sway)
			if i and j:_quad(solid,solid_count-1,3)

func _coat(rows:Array,head:bool):
	var nodes:=PackedVector3Array()
	var widths:=PackedVector2Array()
	for row in rows:
		nodes.append(Vector3(row[0],row[1],row[2]))
		widths.append(Vector2(row[3],row[4]))
	var sections:=PackedVector3Array()
	var radii:=PackedVector2Array()
	for i in rows.size()-1:
		var p:=maxi(i-1,0)
		var q:=mini(i+2,rows.size()-1)
		for j in 3:
			sections.append(nodes[i].cubic_interpolate(nodes[i+1],nodes[p],nodes[q],j/3.))
			radii.append(widths[i].cubic_interpolate(widths[i+1],widths[p],widths[q],j/3.))
	sections.append(nodes[-1])
	radii.append(widths[-1])
	var length:=.0
	var sides:=48
	for i in sections.size():
		var prev:=maxi(0,i-1)
		var after:=mini(sections.size()-1,i+1)
		var f:=sections[prev].direction_to(sections[after])
		var across:=f.cross(SIDE)
		var scale:=radii[i]
		var slope:=(radii[after]-radii[prev])/sections[prev].distance_to(sections[after])
		length+=sections[prev].distance_to(sections[i])
		for j in sides+1:
			var u:=float(j)/sides
			var a:=sin(u*TAU)
			var b:=cos(u*TAU)
			var n:=(SIDE*a/scale.x+across*b/scale.y).normalized()
			n=(n-f*(slope.x*a*a+slope.y*b*b)).normalized()
			var p:=sections[i]+SIDE*a*scale.x+across*b*scale.y
			var dye:=_undercoat(p,b,head)
			_vertex(p,n,dye,Vector2(2.4*u,length),SILK)
			if i and j:_quad(solid,solid_count-1,sides+1)
	# Root each wisp beneath the skin. Stagger the width and direction
	# around each ring so the short hair breaks the silhouette softly.
	for i in range(3,sections.size()-3):
		var f:=sections[i-1].direction_to(sections[i+1])
		var across:=f.cross(SIDE)
		var scale:=radii[i]
		for j in 31:
			var k:=i*31.+j
			if _noise(k)<.19:continue
			var theta:=(j+_noise(k+176.4))*TAU/31.
			var a:=sin(theta)
			var b:=cos(theta)
			var n:=(SIDE*a/scale.x+across*b/scale.y).normalized()
			var p:=sections[i]+SIDE*a*scale.x+across*b*scale.y
			if head and (p.z>1.494 or (p.z>1.18 and absf(p.y-2.04)<.079)):continue
			if not head and b>.15 and p.z<.51:continue
			var depth:=.009 if head else .015
			var h:=_noise(k+145.2)
			var side:=n.cross(f)
			var axis:=(-f+side*(.56*h-.28)-UP*.24).normalized()
			var dye:=_undercoat(p,b,head)
			var d:=(.045+.042*h) if head else (.073+.081*h)
			var w:=d*(.102+.086*_noise(k+9.84))
			var tip:=p+axis*d+n*depth*(1.34+.81*h)
			_lock(p-n*depth,p+axis*d*.23+n*depth,p+axis*d*.69+n*depth*2.,tip,n,w,dye.darkened(.16),dye.lerp(ASH,.17+.28*h),3)

func _undercoat(p:Vector3,top:float,head:bool)->Color:
	if head:
		var jaw:=smoothstep(.19,.89,-top)
		var blaze:=1.-smoothstep(.017,.073,absf(p.x)+.05*sin(p.z*31.)*.24)
		var cheek:=smoothstep(.061,.144,absf(p.x))
		var muzzle:=smoothstep(1.47,1.66,p.z)
		var tone:=NIGHT.lerp(PLUME,.43*cheek+.23*muzzle)
		return tone.lerp(CREAM,.59*jaw+.64*blaze*smoothstep(.21,.88,top))
	var neck:=smoothstep(.59,.98,p.z)*smoothstep(1.12,1.66,p.y)
	var breast:=smoothstep(.31,.91,-top)
	return PLUME.lerp(NIGHT,.26+.36*neck).lerp(ASH,breast*(.34+.33*neck))

func _ruff(s:float):
	# Hundreds of unequal locks fall from the occiput and toward the
	# withers. A second much shorter pale bib descends from the lower jaw.
	for j in 5:
		for i in 27:
			var t:=i/27.
			var seed:=i+.421*j+3.46*s
			var h:=_noise(seed)
			var side:=float(j)/4.
			var x:=.054+.068*side+.065*t
			var p:=Vector3(s*x,1.992-.624*t-.033*h,.972-.391*t+.147*side)
			var b:=p+Vector3(s*(.087+.088*side),.093-.151*side,-.142)
			var c:=p+Vector3(s*(.153+.11*side+.061*h),-.155,-.313+.074*side)
			var d:=p+Vector3(s*(.091+.159*side+.117*h),-.251-.268*h+.107*t,-.332-.133*_noise(seed+.6)+.134*side)
			var shade:=PLUME.lerp(NIGHT,.21+.48*side)
			var tint:=ASH.lerp(CREAM,.21+.31*h).lerp(PLUME,.61*side)
			_lock(p,b,c,d,SIDE*s+UP*(1.-side),.031+.015*h,shade,tint,10,.5+.28*h)
			_lock(p,b+UP*.007,c+SIDE*.021*s,d+Vector3(s*.062,-.017,.014),SIDE*s,.006,shade,tint,8,.64)
	for j in 4:
		for i in 15:
			var t:=i/15.
			var h:=_noise(i*.74+j*.42+s)
			var p:=Vector3(s*(.009+.037*j+.025*t),1.85-.467*t,1.194-.087*t-.027*j)
			var b:=p+Vector3(s*.02,-.054,.061)
			var c:=p+Vector3(s*(.041+.026*j),-.171,.116-.036*t)
			var end:=p+Vector3(s*(.032+.023*j+.083*h),-.167-.17*h,.058-.035*t)
			_lock(p,b,c,end,FORE,.009+.019*h,PLUME,ASH.lerp(CREAM,.5*h),7,.26)

func _tail():
	for i in 73:
		var a:=i*2.39
		var h:=_noise(i+.153)
		var p:=Vector3(.09*sin(a),1.162+.036*cos(a),-.883)
		var b:=p+Vector3(.056*sin(a),.188,-.32)
		var c:=Vector3(.116+.144*sin(a),1.16+.135*cos(a),-1.42-.104*h)
		var d:=Vector3(.192+.264*sin(a),.842+.129*cos(a)-.189*h,-1.543-.173*sin(a))
		var n:=Vector3(sin(a),cos(a),.023)
		_lock(p,b,c,d,n,.031+.023*h,PLUME,ASH.lerp(CREAM,h),13,.92)
		_lock(p,b,c+UP*.027,d+Vector3(-.023,-.113,.011),n,.007,PLUME,ASH,12,.94)
