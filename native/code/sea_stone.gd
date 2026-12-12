extends RefCounted

# A single indexed mesh of hewn masonry, turned fittings and enamel.
const Form=preload("res://code/legend_form.gd")
const MAT=preload("res://code/reaches_masonry.gdshader")
const GOLD:=Color("bf975c")
const DARK:=Color("2a3338")
const PALE:=Color("c4b799")
const OAK:=Color("704c35")
var m:=Form.new()

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,kind:int=0)->void:
	var n:=(c-a).cross(b-a).normalized()
	var s:=m.point(a,n,Vector2.ZERO,col,kind)
	m.point(b,n,Vector2.RIGHT,col,kind)
	m.point(c,n,Vector2.ONE,col,kind)
	m.point(d,n,Vector2.DOWN,col,kind)
	m.tri(s,s+1,s+2)
	m.tri(s,s+2,s+3)

func block(at:Vector3,size:Vector3,c:Color,kind:=0,frame:=Basis.IDENTITY)->void:
	var x:=frame.x*size.x*.5
	var y:=frame.y*size.y*.5
	var z:=frame.z*size.z*.5
	for i in 3:
		face(at+x+y+z,at+x+y-z,at+x-y-z,at+x-y+z,c,kind)
		face(at-x+y+z,at-x-y+z,at-x-y-z,at-x+y-z,c,kind)
		var prev:=x
		x=y
		y=z
		z=prev

func bar(a:Vector3,b:Vector3,w:float,d:float,c:Color,kind:=0)->void:
	var axis:=(b-a).normalized()
	var across:=(Vector3.UP if absf(axis.y)<.99 else Vector3.RIGHT).cross(axis).normalized()
	block((a+b)*.5,Vector3(w,d,a.distance_to(b)),c,kind,Basis(across,axis.cross(across),axis))

func column(base:Vector3,height:float,r:float,hue:Color,cap:Color)->void:
	var h:=Vector3.UP*height
	block(base+.078*h,Vector3(2.98*r,.158*height,2.98*r),hue.darkened(.34))
	m.tube([base+.15*h,base+.89*h],[1.12*r,.82*r],hue,0,9)
	for t in [.16,.206,.77,.87]:
		m.tube([base+h*t,base+h*(t+.042)],[1.32*r,1.22*r],GOLD if t==.77 else cap,2 if t==.77 else 0,10)
	for i in 8:
		var v:=Vector3.BACK.rotated(Vector3.UP,TAU*i/8.)
		m.tube([base+h*.23+v*r,base+h*.77+v*r*.82],[.096*r,.076*r],cap,0,5)
	block(base+h*.95,Vector3(3.2*r,.105*height,3.2*r),hue)

func arch(a:Vector3,b:Vector3,h:float,thick:float,c:Color)->void:
	var center:=(a+b)*.5
	var v:=(b-a)*.5
	var span:=v.length()
	for i in 19:
		var lo:=PI*i/19.+.004
		var hi:=PI*(i+1)/19.-.004
		var stone:=c.lightened(.025*(i%4))
		var p:=center+v*cos(lo)+Vector3.UP*h*sin(lo)
		var q:=center+v*cos(hi)+Vector3.UP*h*sin(hi)
		var along:=(q-p).normalized()
		var z:=v.cross(Vector3.UP).normalized()
		var y:=z.cross(along)
		block((p+q)*.5,Vector3(p.distance_to(q)*1.06,thick*(1.46 if i==9 else 1.),thick*1.6),GOLD if i==9 else stone,2 if i==9 else 0,Basis(along,y,z))
		var ratio:=1.-thick*.6/span
		bar(center+(p-center)*ratio+z*thick*.5,center+(q-center)*ratio+z*thick*.5,thick*.17,thick*.16,GOLD,2)

func lamp(p:Vector3,light:Color,r:float)->void:
	m.ball(p,Vector3(.71,1.,.71)*r,light,3,Vector3.ZERO,10)
	for s in [-1,1]:
		var up:Vector3=Vector3.UP*r*s
		m.tube([p+.79*up,p+up,p+1.53*up],[.73*r,.61*r,.01*r],GOLD,2,8)
		m.ring(p+.76*up,Vector3.UP,.76*r,r*.083,GOLD)
	for i in 5:
		var out:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.)*r*.7
		m.tube([p+out-Vector3.UP*r*.85,p+out+Vector3.UP*r*.85],[r*.065,r*.065],DARK,2,5)

func finish()->ArrayMesh:
	var mesh:ArrayMesh=m.finish().body[0]
	var mat:=ShaderMaterial.new()
	mat.shader=MAT
	mat.set_shader_parameter("slate",preload("res://art/slate.webp"))
	mat.set_shader_parameter("etch",preload("res://art/etching.webp"))
	mesh.surface_set_material(0,mat)
	return mesh

