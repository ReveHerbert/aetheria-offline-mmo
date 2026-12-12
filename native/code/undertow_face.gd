extends "res://code/undertow_fur.gd"

func _watch(s:float):
	var center:=Vector3(.158*s,2.035,1.311)
	var out:=Vector3(.841*s,.106,.54).normalized()
	var along:=Vector3(-.54*s,-.17,.834).slide(out).normalized()
	var up:=UP.slide(out).slide(along).normalized()
	_bead(center-out*.021,Vector3(.061,.069,.096),NIGHT,SILK,-s*.54)
	for i in 35:
		var u:=i/17.-1.
		var opening:=sqrt(maxf(.0001,1.-u*u))
		for j in 17:
			var v:=(j/8.-1.)*opening
			var h:=sqrt(maxf(.01,1.-.81*u*u-.77*v*v))
			var p:=center+along*(u*.069)+up*(.032*v)+out*(.018+.031*h)
			var n:=(out*h+along*u*.53+up*v*.83).normalized()
			_vertex(p,n,ASH,Vector2(u,v),LENS)
			if i and j:_quad(solid,solid_count-1,17)
	for edge:float in [-1.,1.]:
		var upper:=edge>0.
		var depth:=.061 if upper else .046
		for i in 35:
			var u:=i/17.-1.
			var opening:=sqrt(maxf(.0001,1.-u*u))
			var dy:=edge*opening*(.028 if upper else .021)*(.97-.14*u)
			var wet:=center+along*.071*u+up*dy+out*(.033+.013*opening)
			for j in 9:
				var v:=j/8.
				var p:=wet+up*edge*(depth*opening+.004)*v
				p+=out*(.005+.009*sin(PI*v)-.054*v*v)-along*.005*sin(v*PI)
				var tint:=INK.lerp(PLUME,.23+.43*v)
				if not upper:tint=tint.lerp(ASH,smoothstep(.12,1.,v)*.41)
				var n:=(out+up*edge*(1.71*v-.36)).normalized()
				var close:=(-dy-(.003+.002*edge)*opening)*(1.-v)
				_vertex(p,n,tint,Vector2(u,v),LID,close)
				if i and j:_quad(solid,solid_count-1,9)
		for j in 2:
			var a:=center+along*.09+up*(.021*edge)-out*.006
			var b:=a+up*(.039+.024*j)*edge-along*.023+out*.047
			var d:=center-along*(.094+.031*j)+up*.009*edge
			_quill([a,b,d+out*.073+up*edge*(.061+.028*j),d],.013,.003,NIGHT if upper else PLUME,SILK,19,7)
	# Flared guard hairs outline the eye and the faded tear marking.
	for i in 33:
		var u:=i/16.-1.
		var seed:=_noise(i+.84*s)
		var arc:=sqrt(maxf(.0,1.-u*u))
		var p:=center+along*(u*.084)+up*(.036+.024*arc)+out*.014
		var b:=p+out*.024+up*.019
		var d:=p+up*(.017+.023*seed)-along*(.078+.027*seed)-out*.014
		_lock(p,b,d+out*.027+up*.016,d,out,.008,NIGHT,ASH.lerp(PLUME,seed),6)
	for i in 42:
		var u:=i/41.
		var h:=_noise(i*.49+s)
		var root:=center+along*(u*.126-.054)-up*(.032+.046*h)+out*.009
		var d:=root+Vector3(s*(.012+.027*u),-.032-.051*h,-.081-.039*u)
		_lock(root,root+out*.021-UP*.026,d+UP*.019+out*.027,d,out,.011,PLUME,ASH.lerp(CREAM,.53*u),6)

func _ear(s:float):
	# A dished ear open towards the front. The turned-in rim and uneven
	# frost at the edges continue around its back without an open seam.
	var start:=Vector3(.114*s,2.088,1.097)
	var end:=Vector3(s*(.481+.023*s),2.339+.039*s,.918-.043*s)
	var b:=start+Vector3(s*.142,.041,-.101)
	var c:=end+Vector3(-s*.091,-.147,.056)
	for i in 26:
		var t:=i/25.
		var p:=start.bezier_interpolate(b,c,end,t)
		var axis:=start.bezier_derivative(b,c,end,t).normalized()
		var outward:=FORE.slide(axis).normalized()
		var span:=UP.slide(axis).slide(outward).normalized()
		var r:=.004+.052*(1.-t)+.076*sin(PI*t)
		for j in 33:
			var v:=j/32.
			var a:=TAU*v
			var x:=cos(a)
			var y:=sin(a)
			var shell:=.47*y-.82*maxf(.0,y)*pow(1.-absf(x),1.2)
			var bend:=span*x+outward*shell
			var n:=(span*x+outward*y*1.77).normalized()
			var tone:=PLUME if y<0. else INK.lerp(PLUME,.57*t)
			tone=tone.lerp(CREAM,.67*smoothstep(.69,.989,absf(x)))
			_vertex(p+r*bend,n,tone,Vector2(v,t),EAR,t)
			if i and j:_quad(solid,solid_count-1,33)
	for side:float in [-1.,1.]:
		for i in 48:
			var t:=.091+.769*i/48.
			var h:=_noise(i+.41*s+side*.9)
			var p:=start.bezier_interpolate(b,c,end,t)
			var axis:=start.bezier_derivative(b,c,end,t).normalized()
			var outward:=FORE.slide(axis).normalized()
			var span:=UP.slide(axis).slide(outward).normalized()*side
			var root:=p+span*(.048*(1.-t)+.063*sin(PI*t))
			var tip:=root+axis*(.051+.047*h)+outward*(.031-.021*h)-span*(.013+.023*h)
			_lock(root,root+outward*.035,tip+span*.021,tip,outward,.008,PLUME,ASH.lerp(CREAM,h),5,.0,EAR)

func _muzzle():
	# The nose is one flat, triangular pad. The breathing slits depress
	# the surface on either side of the shallow groove down the centre.
	for i in 32:
		var t:=i/31.
		var rise:=sin(PI*t)
		var taper:=.98*smoothstep(.86,1.,t)+.57*(1.-smoothstep(.0,.121,t))
		var radius:=(.041+.029*t+.039*rise)*(1.-taper)
		for j in 97:
			var theta:=j/96.*TAU-PI
			var s:=sin(theta)
			var c:=cos(theta)
			var x:=radius*s
			var y:=1.816+.108*t+(.01*absf(s)-.014*s*s*(1.-t))*(1.-taper)
			var z:=1.675+(.042+.041*rise)*c*(1.-taper)
			z-=.008*exp(-absf(x)*131.)
			z-=.011*pow(absf(s),2.)*(1.-taper)
			var n:=Vector3(.73*s,(t-.52)*1.48,c).normalized()
			# Both nostrils are folded into this surface. Even when the ear
			# turns in profile no floating ring can show past the silhouette.
			var u:=(absf(theta)-.752)/.407
			var v:=(t-.498-.11*u)/.139+.26*(1.-u*u)
			var r:=sqrt(u*u+v*v)
			var dip:=1.-smoothstep(.76,1.08,r)
			var fold:=exp(-pow((r-1.11)/.237,2.))
			var point:=Vector3(x,y,z)+n*(.0049*fold-.012*dip)
			var shade:=INK.lerp(PLUME,fold*.54).darkened(.92*dip)
			var gradient:=Vector3(signf(s)*u,v,.0).limit_length(1.)
			n=(n+gradient*((.39-.44*dip)*fold-.41*dip)).normalized()
			_vertex(point,n,shade,Vector2(j/96.,t),WET)
			if i and j:_quad(solid,solid_count-1,97)
	_bead(Vector3(0,1.788,1.657),Vector3(.081,.036,.075),ASH,SILK)
	for s:float in [-1.,1.]:
		var out:=Vector3(s*.689,.153,.716).normalized()
		# A crease continues from the muzzle to the corner of the mouth.
		var front:=Vector3(.001*s,1.812,1.735)
		var corner:=Vector3(.121*s,1.86,1.449)
		_quill([front,Vector3(.135*s,1.802,1.715),Vector3(.097*s,1.799,1.536),corner],.006,.003,INK,EBONY,24,8)
		_quill([front-UP*.007,Vector3(.129*s,1.791,1.703),Vector3(.103*s,1.792,1.54),corner-UP*.004],.014,.005,ASH,SILK,23,7)
		for i in 17:
			var k:=i/17.
			var p:=Vector3(s*(.08+.017*k),1.845+.017*sin(23.*k),1.686-.151*k)
			var d:=p+Vector3(s*(.066+.036*cos(i*1.78)),-.041-.037*k,-.079+.142*sin(i*1.91))
			_quill([p,p+out*.043,d+UP*.031,d],.0012,.00024,ASH,SILK,7,4)
		for j in 59:
			var k:=j/59.
			var h:=_noise(j*.761+s)
			var p:=Vector3(s*(.082+.027*k),1.825+.061*k+.059*h,1.67-.274*k)
			var tip:=p+Vector3(s*(.016+.015*h),-.017-.021*k,-.037-.035*h)
			_lock(p,p+Vector3(.022*s,-.013,.001),tip+UP*.011,tip,SIDE*s,.007,PLUME,ASH.lerp(PLUME,.28*h),5)
		# Eroded rosettes at the seat of the antlers.
		for i in 11:
			var theta:=TAU*i/11.
			var p:=Vector3(s*.162+.074*cos(theta),2.22,1.075+.072*sin(theta))
			_bead(p,Vector3(.031,.029+.016*_noise(i),.028),LICHEN,FOREST)
