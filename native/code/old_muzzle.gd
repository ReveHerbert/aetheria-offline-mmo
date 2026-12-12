extends RefCounted

# Interleaving labial scales cover the bases of the teeth. The jaw seam
# is the valley of one continuous surface, darkened by its own depth.
# Stations are in the same profile coordinates as the orbital bowl.
const LINE:=[
	Vector3(1176,344,.25),Vector3(1198,359,.291),
	Vector3(1214,366,.276),Vector3(1225,374,.247),
	Vector3(1241,385,.223),Vector3(1253,396,.204),
	Vector3(1267,413,.179),Vector3(1282,426,.162),
	Vector3(1292,439,.138),Vector3(1303,452,.11),
	Vector3(1309,460,.058),Vector3(1309,467,.002)]
# Signed distance to the commissure, relief, light on the ridge.
const BANDS:=[
	Vector3(-28,-.076,.22),Vector3(-19,-.031,.54),
	Vector3(-13,-.014,.56),Vector3(-8,-.005,.59),
	Vector3(-5,-.001,.55),Vector3(-3.2,.001,.63),Vector3(-1.6,-.001,.42),
	Vector3(-.52,-.008,.19),Vector3(0,-.012,.051),
	Vector3(.91,.001,.28),Vector3(1.69,.008,.45),Vector3(3.2,.012,.73),
	Vector3(4.4,.011,.59),Vector3(6.7,.009,.49),
	Vector3(9.3,.018,.82),Vector3(13,.017,.74),
	Vector3(19,.003,.55),Vector3(26,-.005,.65),Vector3(39,-.071,.35)]
const DARK:=Color("#1a2126")
const LIP:=Color("#5b686e")
const TOOTH:=Color("#aca898")
const SOCKET:=14
const ENAMEL:=15
const NARIS:=16
var mason
var side:float

func carve(sculptor,s:float)->void:
	mason=sculptor
	side=s
	_fold()
	_nares()
	var row:=[[2.45,.009,.019],[2.91,.013,.047],[3.32,.006,.02],
		[3.69,.009,.016],[4.14,.0175,.066],[4.58,.008,.02],
		[5.06,.013,.031 if side<0. else .017],[5.46,.008,.02],
		[6.22,.015,.055],[6.58,.006,.022],[7.07,.009,.029],
		[7.43,.012,.036],[7.98,.006,.012],[8.46,.009,.019]]
	for i in row.size():
		if side<0. and i in [3,6]:continue
		var t:float=row[i][0]+.043*sin(8.7*i+side)
		_tooth(_station(t),row[i][1],row[i][2],i)
	mason=null

func _station(t:float)->Vector3:
	var j:=mini(int(t),LINE.size()-2)
	var row:Vector3=LINE[j].cubic_interpolate(LINE[j+1],LINE[maxi(0,j-1)],LINE[mini(j+2,LINE.size()-1)],t-j)
	var bite:=.58*sin(t*5.2+side)+.42*cos(t*10.4-1.6*side)
	row.y+=bite
	row.z+=.0023*sin(t*6.8+side)+.0016*cos(t*12.7)
	return row

func _fold()->void:
	var stride:=BANDS.size()
	var grid:=PackedVector3Array()
	var steps:=(LINE.size()-1)*16
	for i in steps+1:
		var t:=i/16.
		var r:=_station(t)
		var taper:=smoothstep(0.,1.4,t)*(1.-smoothstep(8.91,11.,t))
		var lip:=.5+.5*sin(t*10.6+side*2.7+.61*sin(t*5.7))
		for q:Vector3 in BANDS:
			var rise:=q.x*(.47+.53*taper)
			var notch:=sin(1.3*t+.47*side)*cos(t*6.01+.84)
			var lateral:=q.y+(.003*notch+.002*lip)*smoothstep(2.,11.,absf(q.x))
			var pt:Vector3=mason._p(r.x+.19*rise,r.y-rise+smoothstep(.2,6.,rise)*lip*1.77,side*maxf(0.,r.z+lateral))
			grid.append(pt)
	for i in steps+1:
		for j in stride:
			var a:=grid[mini(i+1,steps)*stride+j]-grid[maxi(i-1,0)*stride+j]
			var b:=grid[i*stride+mini(j+1,stride-1)]-grid[i*stride+maxi(0,j-1)]
			var n:=b.cross(a).normalized()*side
			var col:=DARK.lerp(LIP,BANDS[j].z)
			mason._vertex(grid[i*stride+j],n,col,Vector2(i/16.,BANDS[j].z),SOCKET)
			if i and j:mason._quad(mason.solid,mason.solid_count-1,stride)

func _tooth(r:Vector3,w:float,length:float,index:int)->void:
	# Fangs emerge from the lip at an angle and taper back toward the
	# throat. Two are worn almost level with the gum on the scarred side.
	var origin:Vector3=mason._p(r.x,r.y-7.,side*(r.z-.018))
	var end:=origin+Vector3((.025+w*.46)*side,-length-.026,-.56*length-.004)
	var k1:=origin+Vector3(.039*side,-.011,.006)
	var k2:=origin+Vector3((.044+w*.28)*side,-.027-.74*length,-.002)
	var right:=Vector3.RIGHT*side
	var broken:=index==7 or (side>0. and index==6)
	for i in 12:
		var t:=i/11.
		var p:=origin.bezier_interpolate(k1,k2,end,t)
		var dir:=origin.bezier_derivative(k1,k2,end,t).normalized()
		var outward:=right.slide(dir).normalized()
		var along:=dir.cross(outward)
		var width:=w*pow(maxf(.0004,1.-t),.68)*(1.12+.451*sin(t*PI))
		if broken:width=width*.65+.38*w*(1.-smoothstep(.90,1.,t))
		for j in 13:
			var u:=float(j)/12.
			var ridge:=.91+.072*sin(u*TAU*3.+index+t)
			var n:=outward*cos(TAU*u)+along*sin(TAU*u)
			var col:=DARK.lerp(TOOTH,smoothstep(.04,.65,t)*(.73+.15*sin(index)))
			mason._vertex(p+n*width*ridge,(n+dir*.16).normalized(),col,Vector2(u,t),ENAMEL)
			if i and j:mason._quad(mason.solid,mason.solid_count-1,13)

func _nares()->void:
	# Concave teardrop with a fleshy roll only on the windward edge.
	var n:=Vector3(.92*side,.112,.378).normalized()
	var along:=Vector3(-.19*side,-.796,.56).slide(n).normalized()
	var across:=n.cross(along)*side
	var anchor:Vector3=mason._p(1310,415,.132*side)
	var bands:=[Vector3(.018,-.024,.03),Vector3(.32,-.019,.03),
		Vector3(.64,-.013,.09),Vector3(.84,.002,.18),Vector3(.98,.013,.38),
		Vector3(1.14,.018,.79),Vector3(1.33,.017,.74),Vector3(1.55,.013,.63),
		Vector3(1.76,.009,.47),Vector3(1.98,.007,.51),Vector3(2.17,.003,.59),
		Vector3(2.42,-.01,.36),Vector3(2.77,-.052,.21)]
	for i in bands.size():
		var q:Vector3=bands[i]
		for j in 41:
			var a:=j*TAU/40.
			var x:=cos(a)
			var y:=sin(a)
			var roll:=.58+.42*cos(a+1.01)
			var pts:=along*.052*y+across*.023*(x*(1.-.44*y)+.203*y*y)
			var p:=anchor+pts*q.x+n*(q.y*(.46+.76*roll)-.008*y*y*q.x)
			var nf:Vector3=(n+(across*x+.43*along*y)*(q.x-1.19)*1.84).normalized()
			var col:=Color("#0d1017").lerp(LIP,q.z)
			mason._vertex(p,nf,col,Vector2(j/40.,q.z),NARIS,smoothstep(.19,1.,q.x)*(1.-smoothstep(1.32,2.4,q.x)))
			if i and j:mason._quad(mason.solid,mason.solid_count-1,41)
