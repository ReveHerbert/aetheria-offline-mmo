extends "res://code/veil_carver.gd"
# The Veil Manta. Keep the two original fin sockets, the tack's fastening
# points and the saddle datum. The curled cephalic fins are feeding organs.
# A low suspended mouth connects them over the fluted ventral gill covers.
enum { HIDE, BELLY, MOUTH, LIP, ROLL, GILL, EYE, LID, LIGHT, TAIL, WING, EDGE, THREAD, LASH }
const NIGHT:=Color("#1c3046")
const DUSK:=Color("#384e65")
const SHORE:=Color("#617f8c")
const DARK:=Color("#0c1a28")
const TIDE:=Color("#487c7e")
const SALT:=Color("#92abae")
const MOSS:=Color("#536d69")
const PEARL:=Color("#afc5c6")
const PALE:=Color("#b9b499")
const SKY:=Color("#70b2cb")
static var library:={}
static var finish_mat:ShaderMaterial

static func install(body:Node3D) -> void:
	if library.is_empty():
		var mason:=new()
		mason._build()
	# Original mesh nodes so the material, hinge and animation sockets stay
	# stable. Starwhale hides these nodes and substitutes its own surface.
	for joint in ["Joint2/Joint3","Joint5/Joint6","Joint8","Joint4","Joint7"]:
		var part:=body.get_node(joint) as MeshInstance3D
		part.mesh=library[joint]
		part.transform=Transform3D.IDENTITY
		part.material_override=null
		part.set_surface_override_material(0,null)
		part.extra_cull_margin=.33
	var tail:=MeshInstance3D.new()
	tail.name="PortraitAnatomy"
	tail.mesh=library.tail
	tail.extra_cull_margin=.68
	body.add_child(tail)
	var flow:=preload("res://code/veil_motion.gd").new()
	flow.name="FinCurrent"
	body.add_child(flow)
	flow.bind(body)

func _build() -> void:
	finish_mat=ShaderMaterial.new()
	finish_mat.shader=preload("res://code/veil_manta.gdshader")
	finish_mat.set_shader_parameter("tissue",preload("res://art/membrane.webp"))
	finish_mat.set_shader_parameter("dermis",preload("res://art/slate_scales.png"))
	finish_mat.set_shader_parameter("fossil",preload("res://art/ossuary_limestone.webp"))
	finish_mat.set_shader_parameter("wrinkles",preload("res://art/membrane_normal.png"))
	_head()
	library["Joint8"]=finish(finish_mat)
	_whiptail()
	library.tail=finish(finish_mat)
	for s:float in [-1.,1.]:
		_eyecup(s)
		library["Joint4" if s<0. else "Joint7"]=finish(finish_mat)
		_fin(s)
		library["Joint2/Joint3" if s<0. else "Joint5/Joint6"]=finish(finish_mat)

func _head():
	loft([Vector4(-1.126,.954,.046,.039),Vector4(-.971,.941,.178,.08),
		Vector4(-.805,.957,.352,.125),Vector4(-.542,.941,.536,.196),
		Vector4(-.257,.922,.629,.252),Vector4(.0,.923,.649,.275),
		Vector4(.242,.919,.649,.266),Vector4(.455,.94,.642,.229),
		Vector4(.649,.956,.596,.187),Vector4(.788,.958,.522,.158),
		Vector4(.896,.947,.443,.133),Vector4(.973,.953,.33,.079),
		Vector4(1.002,.953,.021,.027)],3,46,NIGHT,SALT,HIDE,.82)
	# Recess the palate behind a double lip. The upper and lower folds
	# use the same local X coordinate to keep the breathing slit watertight.
	var top:=PackedVector3Array()
	var bottom:=PackedVector3Array()
	for i in 41:
		var s:=i*.05-1.
		var amp:=1.-s*s
		var p:=Vector3(.414*s,.951-.013*s*s+.003*cos(s*5.),.927+.146*amp)
		top.append(p+U*(.011+.035*amp+.006*cos(5.4*s)))
		bottom.append(p-U*(.008+.065*amp)-F*.005)
		for j in 8:
			var v:=j/7.
			var location:=top[-1].lerp(bottom[-1],v)-F*(.009*sin(PI*v))
			put(location,Vector3(s*.47,.11-v*.18,1.),DARK,MOUTH,Vector2(s,v))
		if i:stitch(8)
	# Skin continues behind the curled lips to join the shoulder, even
	# when the feeding aperture is seen in profile between the two lobes.
	for side:float in [-1.,1.]:
		for i in top.size():
			var q:=i*.05-1.
			var step:=top[i] if side>0. else bottom[i]
			for j in 9:
				var k:=j/8.
				var p:=step+U*side*(.064-.043*q*q)*sin(PI*.88*k)-F*.204*k
				p.x+=.057*k*q
				var shade:=DUSK if side>0. else SHORE.lerp(SALT,k)
				put(p,Vector3(q*.81,side*(.21+k),1.-1.4*k),shade,HIDE,Vector2(q,k))
			if i:stitch(9)
	cord(top,.012,.014,NIGHT,DUSK,LIP,.009,1.17,U,12)
	cord(bottom,.011,.014,DUSK,SHORE,LIP,.016,1.28,U,12)
	var skin:=PackedVector3Array()
	for i in top.size():
		var t:=i*.025
		skin.append(top[i]+F*(.013+.011*sin(t*PI))+U*.008)
	cord(skin,.002,.003,DUSK,SHORE,LIP,.006,.59,U,6)
	for s:float in [-1.,1.]:
		_cephalic(s)
		_ventral(s)
		# Low ridges carry the two nasal pits into a pair of brow folds.
		for k in 3:
			var root:=Vector3(s*(.087+.052*k),1.04-.008*k,.961-.019*k)
			var end:=Vector3(.43*s,1.08+.012*k,.603-.042*k)
			curl(root,root+Vector3(.16*s,.055,-.122),end+Vector3(-.12*s,.059,.044),end,
				.011,.013,DUSK,SHORE,LIP,.019,.61,U,14)
		var pit:=Vector3(.269*s,1.019,.971)
		curl(pit-R*.047*s+F*.024,pit+U*.002,pit+U*.008,pit+R*.041*s-F*.024,.001,.002,NIGHT,DARK,LIP,.004)
		# Shield-shaped plates wane at the shoulder before the hinge.
		for k in 7:
			var t:=k/6.
			var start:=Vector3(s*(.532+.048*sin(t*PI)),1.02+.039*sin(t*PI),.614-.98*t)
			var end:=start+Vector3(.066*s,-.067,-.22)
			curl(start,start+Vector3(.032*s,.052,-.08),end+Vector3(.018*s,.041,.045),
				end,.046,.004,DUSK,SHORE,HIDE,.028,.44,U,9,7)
		# Two swept brow seams meet at the rostrum. The cheek folds
		# separate along the inhaling edge, clear of the mobile lobes.
		for i in 6:
			var t:=i*.2
			var a:=Vector3(s*(.012+.027*t),1.144+.034*t,.632-.147*t)
			var d:=Vector3(s*(.412+.087*t),1.059+.021*t,.823-.285*t)
			var b:=a+Vector3(.055*s,.033,.125)
			var c:=d+Vector3(-.111*s,.047,.005)
			curl(a,b,c,d,.018,.002,NIGHT,TIDE,EDGE,.017,.41,U,13,7)
			curl(a,b+U*.012,c+U*.014,d,.004,.001,PALE,PEARL,EDGE,.002,.83,U,13,5)

func _cephalic(s:float):
	# Lobes roll inwards like two breaking waves. Unequal lip lengths
	# expose the cream-coloured filtering ribs on their shadowed face.
	var border:=PackedVector3Array()
	var other:=PackedVector3Array()
	var ridge:=PackedVector3Array()
	for i in 33:
		var t:=i/32.
		var p:=Vector3(.391*s,.901,.773).bezier_interpolate(
			Vector3(.716*s,.827,1.069),Vector3(.78*s,1.027,1.397),
			Vector3(.56*s,.788,1.647),t)
		var opening:=.2+.22*sin(t*PI)
		var w:=.168-.149*t+.017*sin(t*PI)
		for j in 22:
			var v:=j/21.
			var a:float=lerpf(-1.17+opening,4.87-opening,v)-1.14*t
			var r:=w*(.57+.52*v)
			var out:=Vector3(s*cos(a),sin(a),-.22*cos(a)-.34*sin(a)*sin(t*PI))
			var point:=p+out*r+Vector3(-.03*s,.044,.058)*v*v
			point.z+=.009*sin(19.*t+v*7.)*sin(t*PI)
			var color:=SHORE.lerp(NIGHT,smoothstep(.03,.46,v))
			color=color.lerp(TIDE,.43*smoothstep(.57,.98,v)).lerp(SALT,pow(v,9.)*.72)
			put(point,out,color,ROLL,Vector2(t,v),t)
			if j==0:border.append(point)
			if j==21:other.append(point)
			if j==11:ridge.append(point)
		if i:stitch(22)
	cord(border,.022,.005,SHORE,PALE,ROLL,.009,.73,U,8,.0,1.)
	cord(other,.029,.003,DUSK,PEARL,ROLL,.005,.68,U,8,.0,1.)
	cord(ridge,.041,.007,DUSK,SHORE,ROLL,.017,.54,U,9,.0,1.)
	for k in range(2,30):
		var p:=other[k]
		var depth:=.087*(1.-k/33.)
		var t:=k/32.
		curl(p,p+Vector3(-s*.026,-depth,.016),p+Vector3(-s*.021,-depth,.051),
			p+Vector3(-s*.037,-depth*.88,.06),.007,.001,TIDE,SALT,ROLL,.005,.51,U,6,5,t,t+.036)

func _ventral(s:float):
	for i in 5:
		var t:=i/4.
		var g:=Vector3(.094*s,.792-.101*t,.523-.464*t)
		var tip:=Vector3((.47+.086*t)*s,.864-.029*t,.413-.477*t)
		var b:=g+Vector3(.133*s,-.066,-.093)
		var c:=tip-Vector3(.119*s,.109,.094)
		curl(g,b,c,tip,.01,.004,DARK,DARK,GILL,.034,.51,F,16,8,t,t)
		curl(g+F*.042,b+F*.049,c+F*.057,tip+F*.04,.009,.008,MOSS,PEARL,GILL,.025,.66,F,16,8,t,t)
		for j in 8:
			var f:=(j+.47)/8.
			var at:=g.bezier_interpolate(b,c,tip,f)
			curl(at+F*.018,at-U*.02,at-U*.017-F*.031,at-F*.051+U*.005,
				.005,.002,DUSK,SALT,GILL,.003,.59,U,5,4,t,t)
	for i in 5:
		var a:=.131+i*.038
		var root:=Vector3(a*s,.853,.812)
		var tip:=Vector3((a+.12)*s,.786,.518)
		curl(root,root+F*.018-U*.055,tip-U*.025,tip,.002,.004,SHORE,SALT,BELLY,.009)

func _eyecup(s:float):
	var center:=Vector3(.488*s,1.115,.795)
	var out:=Vector3(.67*s,.326,.683).normalized()
	var along:=Vector3(.683*s,.0,-.67).normalized()
	var up:=U.slide(out).normalized()
	bead(center-out*.098-U*.033,along*.171,up*.146,out*.137,NIGHT,HIDE,.0,13)
	bead(center,along*.105,up*.067,out*.06,DARK,MOUTH,.0,10)
	var high:=PackedVector3Array()
	var low:=PackedVector3Array()
	for i in 29:
		var u:=i/14.-1.
		var width:=sqrt(maxf(.001,1.-u*u))
		for j in 15:
			var v:=j/7.-1.
			var x:=u*.089
			var y:=v*width*.049+.012*u
			var h:=sqrt(maxf(.001,1.-.86*u*u-.64*pow(v*width,2.)))
			var p:=center+along*x+up*y+out*(.034+.044*h)
			var n:=out*h+along*u*.84+up*v*width*.8
			put(p,n,SKY,EYE,Vector2(u,v*width))
			if j==0:low.append(p)
			if j==14:high.append(p)
		if i:stitch(15)
	# Fold the outer edge over the lens. The lower meniscus is paler
	# where it receives light filtering back from below the water.
	for side:float in [-1.,1.]:
		var border:=high if side>0. else low
		var arc:=PackedVector3Array()
		for i in border.size():
			var u:=i/14.-1.
			var taper:=sqrt(maxf(.001,1.-u*u))
			var from:=border[i]+out*.001
			arc.append(from+out*.001)
			for j in 10:
				var v:=j/9.
				var p:=from+up*side*v*(.013+.069*taper)+along*v*.027*u
				p+=out*(.01*sin(4.*PI*v)*taper-.115*v*v)
				var n:=out+up*side*(1.81*v-.24*cos(8.*v))
				var hue:=DARK.lerp(SHORE,.27+.19*v+.15*sin(v*14.))
				put(p,n,hue,LID,Vector2(u,v))
			if i:stitch(10)
		cord(arc,.002,.003,SHORE,TIDE,LID,.002,.74,up,7)
	for j in 3:
		var line:=PackedVector3Array()
		for i in 17:
			var u:=i/8.-1.
			var bend:=sqrt(maxf(.0,1.-u*u))
			var p:=center+along*(u*.124+.007*j)-up*(.018+(.057+.011*j)*bend)
			line.append(p+out*(.031-.017*j+.008*cos(u*5.)+.003*sin(u*13.+j)))
		cord(line,.004,.002,DUSK,SHORE,LID,.005,.71,up,6)
	for i in 2:
		var f:=i*.023
		var p:=center-along*.102+out*(.023-f)
		var q:=center+along*(.116+.031*i)-out*.032
		curl(p,p+up*(.103+f),q+up*(.126+f),q,.012,.006,SHORE,NIGHT,LID,.011,.77,up,12)
	for i in 4:
		var root:=center+along*.082-out*.013+up*(.019-.027*i)
		var end:=Vector3(.513*s,1.09-.031*i,.42+i*.022)
		curl(root,root+along*.089+up*.041,end+F*.142+out*.047,end,.021,.003,DUSK,SHORE,HIDE,.024,.72,up,14)
static func span(side: float, u: float, v: float) -> Vector3:
	var pin:=Vector3(.647,.036,.646)
	var tip:=Vector3(1.944,.409,-.404)
	var lead: Vector3
	if u<.32:
		lead=Vector3(0,0,.812).bezier_interpolate(Vector3(.21,.005,.851),Vector3(.445,.02,.757),pin,u/.32)
	elif u<.88:
		lead=pin.bezier_interpolate(Vector3(1.052,.07,.456),Vector3(1.699,.348,.307),tip,(u-.32)/.56)
	else:
		lead=tip.bezier_interpolate(Vector3(2.011,.425,-.569),Vector3(2.047,.339,-.748),Vector3(2.035,.308,-.906),(u-.88)/.12)
	var rear: Vector3
	if u<.50:
		rear=Vector3(0,-.067,-.923).bezier_interpolate(Vector3(.28,-.056,-.76),
			Vector3(.74,-.146,-.628),Vector3(1.049,-.021,-.507),u*2.)
	else:
		rear=Vector3(1.049,-.021,-.507).bezier_interpolate(Vector3(1.525,.17,-.321),
			Vector3(1.961,.37,-.50),Vector3(2.035,.308,-.906),u*2.-1.)
	var p:=lead.lerp(rear,v)
	# The notched trailing edge breaks the wing into narrow lamellae.
	var fringe:=sin(u*PI)*smoothstep(.41,.94,v)*v*v
	p.z-=fringe*(.109+.055*sin(18.*PI*u)+.021*cos(42.*PI*u))
	p.y+=fringe*(.049*sin(u*28.+.47)-.031*sin(13.*u))
	p.x*=side
	p.y+=sin(PI*v)*(1.-u)*(.114+.041*sin(u*PI*3.)+.008*cos(u*PI*21.))
	return p


func _fin(s:float):
	# A foil, with real dorsal and ventral surfaces meeting at the edge.
	# Movement is attenuated to zero at the two original silver fasteners.
	var cols:=41
	var rows:=111
	for side:float in [1.,-1.]:
		var begin:=pos.size()
		for i in rows:
			var u:=minf(float(i)/(rows-1),.9993)
			for j in cols:
				var v:=float(j)/(cols-1)
				var p:=span(s,u,v)
				var shape:=sqrt(maxf(.0,sin(v*PI)))
				var thick:=.08*(1.-u)*shape*(1.47-.95*v)
				var folds:=.011*shape*sin(u*PI)*sin(u*46.1+v*1.78)
				p.y+=side*thick+folds
				if u<.12:p.y+=side*.027*shape*(1.-u/.12)
				var wash:=smoothstep(.19,.99,v)
				var pigment:=NIGHT.lerp(SHORE,.23*wash+.32*u)
				if side<0.:pigment=DUSK.lerp(SALT,.57*(1.-u))
				var flex:=smoothstep(.03,.61,u)*smoothstep(.0,.93,v)
				put(p,U,pigment,WING,Vector2(u,v),flex)
			if i:stitch(cols,false,s*side<0.)
		for i in rows:
			for j in cols:
				var k:=begin+i*cols+j
				var chord:=pos[k+int(j<cols-1)]-pos[k-int(j>0)]
				var spanwise:=pos[k+cols*int(i<rows-1)]-pos[k-cols*int(i>0)]
				normal[k]=spanwise.cross(chord).normalized()*s*side
		_ocelli(s,side,begin,cols,rows)
	# Interrupted stone-grey laminae over the muscular shoulder. The
	# margin itself tapers continuously into the thin trailing membrane.
	var edge:=PackedVector3Array()
	for i in 77:edge.append(span(s,i/76.,.0))
	cord(edge,.057,.003,NIGHT,SHORE,EDGE,.012,.82,U,11)
	for j in 17:
		var t:=j/16.
		var p:=span(s,.029+.79*t,.0)
		var q:=span(s,.135+.78*t,.011)
		var wide:=.068-.033*t
		var shift:=U*(.05-.038*t)
		curl(p+shift*.36,p.lerp(q,.31)+shift*1.1,q+shift*.92,q+U*.012,
			wide*.72,.004,DUSK,SHORE,EDGE,wide*.31,.47,F,8,7)
	# Fine, uneven filaments extend a few of the rays. The first
	# vertex is shared in position and bend weight with the sail.
	for j in 17:
		var u:=.064+.0481*j
		var origin:=span(s,u,1.)
		var d:=span(s,u,.76).direction_to(origin)
		var length:=.045+.163*pow(sin(j*.48),4.)+.055*sin(u*PI)
		var end:=origin+d*length+Vector3(.034*s,-.013,-.009)
		var flex:=smoothstep(.03,.61,u)
		curl(origin,origin+d*length*.42,end+U*.029,end,.011,.0007,DUSK,TIDE,THREAD,.003,.43,R,8,5,flex,flex)

# Lay the pattern on the same triangles as the membrane. The uv and
# flex channel remain those of the underlying sail, including at a bank.
func _trace(start:int,cols:int,rows:int,uv:Vector2,h:float,ink:Color)->void:
	var gx:=clampf(uv.x,.001,.999)*(rows-1)
	var gy:=clampf(uv.y,.001,.999)*(cols-1)
	var index:=start+floori(gx)*cols+floori(gy)
	var tx:=fposmod(gx,1.)
	var ty:=fposmod(gy,1.)
	var a:=pos[index].lerp(pos[index+1],ty)
	var b:=pos[index+cols].lerp(pos[index+cols+1],ty)
	var an:=normal[index].lerp(normal[index+1],ty)
	var bn:=normal[index+cols].lerp(normal[index+cols+1],ty)
	var n:=an.lerp(bn,tx).normalized()
	var flex:=smoothstep(.03,.61,uv.x)*smoothstep(.0,.93,uv.y)
	put(a.lerp(b,tx)+n*h,n,ink,EDGE,uv,flex)

func _ocelli(s:float,side:float,start:int,cols:int,rows:int)->void:
	# A broken nacre eye on each fin. Fine concentric steps and a raised
	# copper rim give the inlay a visible edge under oblique light.
	var center:=Vector2(.546,.397)
	var palette:=[PEARL,TIDE,NIGHT,DARK,PALE,SHORE,TIDE,NIGHT,Color("cca662"),DARK]
	for i in 53:
		var a:=i*TAU/52.
		var v:=Vector2(.076*cos(a)+.045*sin(a),.218*sin(a))
		var scallop:=.964+.032*cos(9.*a)+.022*cos(4.*a+s*.34)
		for j in 10:
			var r:float=[.01,.22,.33,.41,.453,.51,.76,.83,.88,1.][j]
			var h:float=[.032,.029,.019,.018,.023,.014,.01,.009,.014,.003][j]
			var tone:Color=palette[j]
			if j in [5,6]:tone=tone.lerp(PEARL,.52*pow(.5+.5*cos(a*18.),3.))
			_trace(start,cols,rows,center+v*r*scallop,h,tone)
		if i:stitch(10,false,s*side>0.)
	# Arching lamellae sweep toward the notches without crossing the
	# fasteners. Pale barbs sit inside each dark-edged fluted channel.
	for j in 17:
		var u:=.064+.047*j
		var root:=Vector2(u,.107+.071*cos(j*.97))
		var tip:=Vector2(u+.064+.026*sin(j*1.6),.885+.062*cos(j*2.7))
		if absf(u-.504)<.13:
			root.y=.665-.11*absf(u-.504)/.13
		var b:=root+Vector2(-.024,.28*(tip.y-root.y))
		var c:=tip+Vector2(-.066,-.27*(tip.y-root.y))
		for row in 21:
			var t:=row*.05
			var uv:=root.bezier_interpolate(b,c,tip,t)
			var w:=.0004+(.009+.007*sin(j*.47))*sin(t*PI)
			for k in 5:
				var d:=k*.5-1.
				var pigment:=NIGHT if k==0 or k==4 else TIDE.lerp(PEARL,t*.72)
				if k==2:pigment=Color("c4a676") if j%3==0 else SHORE
				_trace(start,cols,rows,uv+Vector2(w*d,0),.003+.011*sin(PI*t)*(1.-absf(d)),pigment)
			if row:stitch(5,false,s*side>0.)

func _tail_at(f:float) -> Vector3:
	var root:=Vector3(.0,.953,-.867)
	var bend:=Vector3(.297,.874,-2.36)
	if f<.58:
		return root.bezier_interpolate(Vector3(-.052,.911,-1.47),Vector3(.291,.631,-2.01),bend,f/.58)
	return bend.bezier_interpolate(Vector3(.298,1.267,-2.971),Vector3(-.241,1.557,-2.784),Vector3(-.386,1.822,-2.259),(f-.58)/.42)

func _whiptail():
	var path:=PackedVector3Array()
	for i in 85:path.append(_tail_at(i/84.))
	cord(path,.1,.004,NIGHT,SHORE,TAIL,-.022,.78,R,14,.0,1.)
	for s:float in [-1.,1.]:
		var edge:=PackedVector3Array()
		for i in 85:
			var f:=i/84.
			edge.append(path[i]+R*s*(.071*(1.-f)+.001-.016*sin(f*PI)))
		cord(edge,.014,.001,TIDE,SALT,TAIL,.003,.82,U,6,.0,1.)
		# Two translucent-looking dorsal webs curl into a narrow crescent.
		for i in 27:
			var t:=i/26.
			var f:=.67+.29*t
			var base:=_tail_at(f)
			var radial:=Vector3(s,.36*sin(t*PI),.16*t).normalized()
			var w:=.012+.119*sin(t*PI)*(.81+.24*cos(7.31*t))
			for j in 6:
				var t2:=j*.2
				var p:=base+radial*t2*w+Vector3(.0,.048*t2,-.088*t2*t2)
				var n:=Vector3(-s*.16,.63,1.)
				put(p,n,SHORE.lerp(TIDE,t2),TAIL,Vector2(t,t2),f)
			if i:stitch(6)
		for j in 11:
			var f:=.127+.037*j
			var p:=_tail_at(f)
			curl(p,p+Vector3(.083*s,.088,.0),p+Vector3(.116*s,.119,-.121),p+Vector3(.087*s,.047,-.2),
				.047-.0018*j,.001,DUSK,TIDE,TAIL,.017,.32,R,9,6,f,f+.071)
	for i in 23:
		var f:=.113+.037*i
		var p:=_tail_at(f)+U*(.071*(1.-f)-.02*sin(f*PI))
		var size:=.008+.004*cos(f*21.)
		bead(p,R*size,U*size,F*size*1.27,SKY,LIGHT,f,4)
