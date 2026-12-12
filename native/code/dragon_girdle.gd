extends RefCounted

# Give the thorax and lumbar spine their own space between the shoulder
# and pelvic girdles. Hold the head, extremities and tail rigid beyond
# those sockets. All dimensions below are in the unscaled saddle frame.
const SPAN:=.94
const SKULL:=.78
const THROAT:=Vector3(0,1.56,1.02)

static func skull(p:Vector3)->Vector3:
	return THROAT+(p-THROAT)*SKULL

const FRONT:=Vector3(0,0,SPAN)

static func barrel(p:Vector3)->Vector3:
	if p.z>=.63:return p.lerp(skull(p),smoothstep(.85,1.64,p.z))+FRONT
	if p.z<=-.70:return p-FRONT
	var flank:=smoothstep(-.70,-.31,p.z)*(1.-smoothstep(.24,.63,p.z))
	var keel:=1.-smoothstep(.84,1.21,p.y)
	# A broad lateral rib basket and a deeper keel, tapering back into
	# the haunch. Leave the top surface of the saddle bed at full height.
	p.x*=1.+flank*(.235+.195*keel)
	p.y-=flank*keel*(.12+.084*smoothstep(-.42,.24,p.z))
	p.z+=SPAN*(smoothstep(.0,.63,p.z)-smoothstep(.0,.70,-p.z))
	return p
