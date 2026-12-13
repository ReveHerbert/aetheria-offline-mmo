extends RefCounted

# A silk pad suspended from an arched tree. The bronze border stays below
# the rider socket, with the tall cantle behind the cape.
static func fit(m,id:int) -> void:
	# Keep the seat at the rider's socket while the rib cage expands.
	m.part("saddle")
	var dark:=Color("#21172a")
	var metal:=Color("#997648") if id not in [5,8,9,12,14,15,21,22] else Color("#838784")
	var enamel:=Color(["39978d","443069","504393","286088","25878b","394775","40397a","227c65","68398b","236599","4d5784","99377c","6a324c","266174","356449","226364","177059","215781","277b88","39416e","6b3b64","813b91","315489","22678a","544aab","177776","a473ae","ad673a","458eaf","6c8851","963b2a","485978"][id-5])
	enamel=enamel.lerp(Color("#302a29"),.55)
	var star:=enamel.lerp(Color.WHITE,.27)
	m.ball(Vector3(0,1.305,-.113),Vector3(.391,.103,.38),dark,7,Vector3.ZERO,24)
	m.ball(Vector3(0,1.363,-.113),Vector3(.337,.062,.312),enamel,7,Vector3.ZERO,24)
	for s:float in [-1.,1.]:
		var bottom:=1.066 if id not in [19,20,21,29] else 1.243
		var path:=[Vector3(0,1.408,-.424),Vector3(s*.23,1.374,-.394),Vector3(s*.347,1.311,-.284),Vector3(s*.387,1.28,-.097),Vector3(s*.314,1.318,.116),Vector3(0,1.405,.167)]
		m.tube(path,[.032,.023,.019,.016,.018,.036],metal,2,8)
		var clip:=Vector3(.392*s,bottom,-.261)
		for j in 5:
			var u:float=(j-2.)/2.
			var tip:=clip+Vector3(.033*s,.097*absf(u),u*.128)
			m.blade(Vector3(.274*s,1.353,-.266+.117*u),Vector3(.411*s,1.258,-.254+.149*u),tip,.063,metal if j%2==0 else enamel,2 if j%2==0 else 7,Vector3.RIGHT*s)
		m.ring(clip,Vector3.RIGHT,.064,.008,metal)
		m.gem(clip,clip+Vector3(.062*s,0,0),.052,star)
		for j in 7:
			var theta:=TAU*j/7.
			m.ball(clip+Vector3(s*.012,sin(theta)*.067,cos(theta)*.067),Vector3.ONE*.011,star,3,Vector3.ZERO,6)
		m.blade(Vector3(0,1.36,-.4),Vector3(.201*s,1.63,-.477),Vector3(.331*s,1.352,-.382),.066,metal,2,Vector3.FORWARD)
	if id==27:
		var core:=Vector3(0,2.77,1.31)
		m.part("halo",core)
		m.ring(core,Vector3(.25,.32,1),.403,.008,metal)
		m.ring(core,Vector3(-.5,.9,.13),.291,.006,metal)
		var last:=core
		for i in 9:
			var a:=i*2.39996
			var dot_pos:=core+Vector3(.326*cos(a),.324*sin(a),.17*sin(a*1.6))
			m.tube([last,dot_pos],[.003,.003],star,4,5)
			m.ball(dot_pos,Vector3.ONE*(.011+.014*(i%3)),star,4,Vector3.ZERO,9)
			last=dot_pos
		m.gem(core-Vector3.UP*.129,core+Vector3.UP*.138,.083,star)
		m.part("body")


