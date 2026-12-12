extends RefCounted

# A horn grows in successive sleeves. The near horn is fractured towards
# its tip. Its pale core is visible along the rough oblique break.
static func carve(mason,a:Vector3,b:Vector3,c:Vector3,d:Vector3,side:float)->void:
	const RINGS:=122
	const ROW:=33
	var wide:=Vector3.RIGHT*side
	var broken:=side<0.
	var reach:=.892 if broken else 1.
	for j in RINGS+3:
		var progression:=float(mini(j,RINGS))/RINGS
		var t:=progression*reach
		var point:=a.bezier_interpolate(b,c,d,t)
		var dir:=a.bezier_derivative(b,c,d,t).normalized()
		wide=wide.slide(dir).normalized()
		var up:=dir.cross(wide)
		for k in ROW:
			var u:=float(k)/(ROW-1)
			var theta:=u*TAU
			var x:=cos(theta)
			var y:=sin(theta)
			var flute:=pow(maxf(0.,cos(5.*theta+3.01*t)),8.)
			var pitch:=t*122.+2.6*sin(t*16.3)+.77*sin(theta*2.)+.5*y
			var line:=pow(.5+.5*cos(pitch),4.)
			var amp:=(.95+.08*line+.091*flute+.032*sin(3.*theta+11.*t))
			var radius:=pow(maxf(.0004,1.-t),.81)*(.98+.23*sin(PI*t))*amp
			var pos:=point+(wide*x*.131+up*y*.15)*radius
			var n:=(wide*x+up*y+dir*(.054+.069*sin(pitch))).normalized()
			if broken:
				var split:=.078*y+.014*sin(theta*7.+1.)+.017*cos(4.*theta)
				pos+=dir*split*smoothstep(.83,1.,progression)
			var tone:=Color("#4a5360").lerp(Color("#939692"),.19*flute+.1*line+.3*t)
			if j>RINGS:
				pos=point.lerp(pos,.83 if j==RINGS+1 else .0001)
				tone=Color("#b7ad94") if j==RINGS+1 else Color("#675e53")
				n=(dir-up*.28).normalized()
			mason._vertex(pos,n,tone,Vector2(u,t),19)
			if k and j:mason._quad(mason.solid,mason.solid_count-1,ROW)
