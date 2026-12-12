extends RefCounted

# A pair of independently canted orbital bowls embedded in the cheek.
# UV2.x selects a layer of the common skin, UV2.y stores signed lid travel.
# The cornea stays put. Two rolls of skin slip over it, meeting just below
# the optical axis. Keep the tear line on the inner edge of each lid.
const CORNEA:=8
const UPPER:=9
const LOWER:=10
const TEAR_TOP:=11
const TEAR_BOTTOM:=12
const FOLD:=13
const STRIPS:=68
const SKY:=Color("#80bed0")
const RECESS:=Color("#101b24")
const OLD_BONE:=Color("#597286")
const HIDE:=Color("#253b4c")
var creature
var s:=1.
var centre:Vector3
var out:Vector3
var forward:Vector3
var up:Vector3
var low:=.0

func carve(mason,anchor:Vector3,side:float)->void:
	creature=mason
	s=side
	centre=anchor
	out=Vector3(.857*s,.128,.5).normalized()
	forward=Vector3(-.49*s,-.324,.83).slide(out).normalized()
	up=forward.cross(out)*s
	low=.225 if side<0. else .03
	_glass()
	for lid in [1.,-1.]:
		_lid(lid)
		_rim(lid)
		_sulci(lid)
		_socket(lid)
	creature=null

func _height(x:float,lid:float) -> float:
	var a:=pow(maxf(.0001,1.-x*x),.81)
	var old_cut:=exp(-pow((x+.41)/.15,2.))*low
	if lid>0.:return (.0156-.0031*x)*a*(1.-old_cut)-.0036
	return -(.0213-.0021*x)*a-.0038

func _point(x:float,y:float,depth:float=0.) -> Vector3:
	var z:=sqrt(maxf(.00001,.0106-.00548*x*x-y*y))-.058
	return centre+forward*(.074*x)+up*y+out*(z+depth)

func _glass()->void:
	# Spherical cap, with dark canthi beyond either end of the iris.
	const V:=20
	for i in STRIPS+1:
		var x:float=2.*float(i)/STRIPS-1.
		for j in V+1:
			var y:=lerpf(_height(x,-1.),_height(x,1.),float(j)/V)
			var p:=_point(x*(1.-.048*smoothstep(.72,1.,absf(x))),y)
			var norm:Vector3=(p-centre+out*.058).normalized()
			creature._vertex(p,norm,SKY,Vector2(.5+.5*x,.5+6.757*y),CORNEA)
			if i and j:creature._quad(creature.solid,creature.solid_count-1,V+1)

func _lid(lid:float)->void:
	const V:=19
	for i in STRIPS+1:
		var x:=2.*float(i)/STRIPS-1.
		var border:=_height(x,lid)
		var weight:=1.-x*x
		var seal:=lerpf(-.0038,-.0077,smoothstep(.0,.145,weight))-lid*(.00131*weight+.00047*(1.-weight))
		for j in V+1:
			var v:=float(j)/V
			var roll:=.0055*sin(v*PI*2.)*exp(-2.*v)+.007*sin(v*PI)
			var grooves:=sin(27.*x+3.*v)+.58*sin(59.*x+12.*v+1.)
			var fold:=.00123*grooves*smoothstep(.0,.24,v)
			var tissue:=exp(-pow((x+.4-.19*v*lid)/.054,2.))*low
			var grain:=.00074*cos(90.*x+8.*v)*sin(21.*v+2.*x)
			var y:=border+lid*(v*(.012+(.025+.013*lid)*weight)+fold)
			var z:=.00298+roll-.015*v*v+fold+grain-.013*tissue*v
			var p:=_point(x,y,z)+forward*x*v*.019
			var norm:Vector3=(out*(1.-.39*absf(x))+up*lid*(.77*v-.27*cos(v*PI*2.))+forward*x*.52).normalized()
			var col:=RECESS.lerp(OLD_BONE,.69*smoothstep(.028,.29,v)).lerp(HIDE,smoothstep(.26,.967,v))
			col=col.lightened(.034*grooves+.39*tissue)
			var travel:float=(seal-border)*(1.-v)
			creature._vertex(p,norm,col,Vector2(x*.5+.5,v),UPPER if lid>0. else LOWER,travel)
			if i and j:creature._quad(creature.solid,creature.solid_count-1,V+1)

func _rim(lid:float)->void:
	for i in STRIPS+1:
		var x:=float(i)*2./STRIPS-1.
		var border:=_height(x,lid)
		var weight:=1.-x*x
		var seal:=lerpf(-.0038,-.0077,smoothstep(.0,.145,weight))-lid*(.00131*weight+.00047*(1.-weight))
		var p:=_point(x,border,.0031)
		var travel:float=(seal-border)
		for j in 6:
			var u:=float(j)/5.
			var norm:=up*sin(TAU*u)+out*cos(TAU*u)
			var point:=p+norm*weight*(.00143 if lid<0. else .00092)
			creature._vertex(point,norm,HIDE,Vector2(x*.5+.5,u),TEAR_TOP if lid>0. else TEAR_BOTTOM,travel)
			if i and j:creature._quad(creature.solid,creature.solid_count-1,6)

func _sulci(lid:float) -> void:
	# Short, raised creases fold into each other at the back of the orbit.
	for fold in 4:
		var k:=float(fold)
		for i in 37:
			var u:=float(i)/36.
			var x:=lerpf(-1.78-.24*k,1.26-.16*k,u)
			var arch:=sin(PI*u)
			var distance:=lid*(.034+.012*k)*arch
			var nick:=.0026*cos(18.*u+k*1.77)+.00087*sin(58.*u)
			var centreline:=centre+forward*(.074*x)+up*(distance+nick-.011-.004*k)
			var shape:=.035*(1.-.64*x*x)-.005*k-.0023*lid
			var lip:=centreline+out*shape
			for j in 7:
				var phase:=float(j)/6.
				var a:=phase*PI
				var norm:Vector3=(out*sin(a)+up*cos(a)*lid+forward*x*.33).normalized()
				var tip:=lip+(out*.0052*sin(a)+up*.006*cos(a))*arch
				var col:=HIDE.lerp(OLD_BONE,.62*sin(a)*arch)
				creature._vertex(tip,norm,col,Vector2(u,phase),FOLD)
				if i and j:creature._quad(creature.solid,creature.solid_count-1,7)

func _socket(lid:float) -> void:
	# Beneath the scales, a low projecting orbital ridge grows into small
	# creases at the temple. No sleeve seam should survive around the eye.
	for i in 65:
		var t:=float(i)/64.
		var notch:=sin(t*PI)
		var x:=lerpf(-1.27,1.21,t)
		var line:=.007+.031*notch
		var deep:=.017+.017*notch-.028*x*x
		var old:=low*exp(-pow((x+.39)/.071,2.))
		for j in 17:
			var u:=float(j)/16.
			var wrinkle:=.0029*cos(27.*u+3.1*sin(t*9.))+.0014*sin(58.*u+2.*t)
			var n:=sin(PI*u)
			var stria:=.0039*cos(51.*t+7.*u+2.*sin(t*34.))+.0019*sin(72.*t-5.*u)
			var rise:float=lid*(line+(.053+.026*notch)*u+stria)-.009
			var fold:=.012*n-.023*u+.005*cos(t*34.)*u+(wrinkle+stria-.021*old)*n
			var p:=centre+up*rise+forward*(x*.076+u*(t-.67)*.167)+out*(deep+fold-.02*u*u)
			var normal:Vector3=(out*(1.-u*.61)+up*lid*(u-.21+wrinkle*57.)+forward*(x*.42-.24*cos(51.*t+7.*u))).normalized()
			var hue:=HIDE.lerp(OLD_BONE,.47*n+.26*old)
			creature._vertex(p,normal,hue,Vector2(t,u),FOLD)
			if i and j:creature._quad(creature.solid,creature.solid_count-1,17)
	for i in 14:
		var t:=float(i)/13.
		var x:=lerpf(-1.01,1.07,t)
		var tooth:=.014*sin(i*7.61+lid)+.0023*s
		var base:=centre+forward*(.081*x)+up*lid*(.037+.014*sin(t*PI)+.17*tooth)+out*(.023-.024*x*x)
		var point:=base+forward*(-.027+tooth)+up*lid*(.021+.54*tooth)+out*.011
		var heel:=base+up*lid*.008+out*.013
		var side:=point+forward*.019+up*.002
		creature._keel(base,heel,side,point,out,.012,.007,OLD_BONE.lerp(HIDE,.39+.2*cos(i*7.41)),8)
