extends Node3D
# A single flight of the Meridian Tower. All distances are measured from
# the centre of the first riser. The tower owns the pivot and locomotion.
const Stone=preload("res://code/sea_stone.gd")
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const RUN:=8.
const RISE:=5.4
const STEPS:=30
const TREAD:=RUN/STEPS
const STEP:=RISE/STEPS
const GRADE:=RISE/RUN
const FIRST:=.202
const LAST:=7.531
const RAIL:=1.83
const EDGE:=1.941
const WIDTH:=1.274
const SLATE:=Color("445459")
const IVORY:=Color("b8baa4")
const CHALK:=Color("d4d0b1")
const EBONY:=Color("2e2728")
const OAK:=Color("69472e")
const BRASS:=Color("ae7d43")
const GOLD:=Color("dec084")
const PATINA:=Color("365956")
const WINE:=Color("493628")
const JADE:=Color("145752")
const DEEP:=Color("102e35")
const TIDE:=Color("53ac99")
const FOAM:=Color("99e3c9")
const LINEN:=Color("dec08a")
const CLAY:=Color("91703c")
static var _cache:={}
var _form:Stone
var _m

func _ready()->void:
	if _cache.is_empty():
		_form=Stone.new()
		_m=_form.m
		_stairs()
		_runner()
		for s:float in [-1.,1.]:
			_stringer(s)
			_balustrade(s)
		_soffit()
		var result:Dictionary=_m.finish()
		var stone:=ShaderMaterial.new()
		stone.shader=Stone.MAT
		stone.set_shader_parameter("slate",preload("res://art/slate.webp"))
		stone.set_shader_parameter("etch",preload("res://art/etching.webp"))
		result.body[0].surface_set_material(0,stone)
		var thread:=_linen()
		for name_key:String in ["velvet","embroidery"]:
			var fabric:=StandardMaterial3D.new()
			fabric.vertex_color_use_as_albedo=true
			fabric.vertex_color_is_srgb=true
			fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
			fabric.albedo_texture=thread
			fabric.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			fabric.roughness=.856 if name_key=="velvet" else .435
			fabric.metallic=.0 if name_key=="velvet" else .468
			result[name_key][0].surface_set_material(0,fabric)
		_cache=result
		_form=null
		_m=null
	for key:String in _cache:
		var shell:=MeshInstance3D.new()
		shell.name={"body":"Arcade","velvet":"SeaSilk","embroidery":"Goldwork"}[key]
		shell.mesh=_cache[key][0]
		if key!="body":shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shell)

func _linen()->ImageTexture:
	# Bunched warp threads cross the shorter, irregular weft. Keep the
	# cloth texture small enough for all the flights to share one copy.
	var noise:=FastNoiseLite.new()
	noise.seed=3691
	noise.frequency=.076
	noise.fractal_octaves=4
	var src:=noise.get_seamless_image(128,128,false,false,.11)
	src.convert(Image.FORMAT_L8)
	var pixels:=src.get_data()
	for j in 128:
		for i in 128:
			var n:=j*128+i
			var weave:=.56*cos(PI*i)+.28*cos(PI*.5*(i+j))+.16*cos(PI*j)
			pixels[n]=clampi(roundi(146.+.441*pixels[n]+24.*weave),84,255)
	var img:=Image.create_from_data(128,128,false,Image.FORMAT_L8,pixels)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# Form the upper tread on concentric arcs. Only the last landing step
# is shortened at its outer ends, keeping all other nosings parallel.
func _q(x:float,y:float,d:float)->Vector3:
	var spring:=RUN-TREAD
	if d>spring:
		var reach:=sqrt(RUN*RUN-x*x)
		d=lerpf(spring,reach,clampf((d-spring)/TREAD,.0,1.))
	return Vector3(x,y,-d)

func _strip(lo:float,hi:float,a:Vector2,b:Vector2,c:Color,k:=0,columns:=1)->void:
	var segments:=maxi(columns,ceili(absf(hi-lo)*14.)) if maxf(a.x,b.x)>RUN-TREAD+.000001 else columns
	if lo<0. and hi>0. and segments%2==1:segments+=1
	var p:=_q(lo,a.y,a.x)
	var q:=_q(lo,b.y,b.x)
	for j in range(1,segments+1):
		var x:=lerpf(lo,hi,j/float(segments))
		var r:=_q(x,a.y,a.x)
		var s:=_q(x,b.y,b.x)
		_form.face(p,q,s,r,c,k)
		p=r
		q=s

func _stairs()->void:
	for i in STEPS:
		var d:=i*TREAD
		var h:=i*STEP
		var pale:=IVORY.darkened(.094+.053*cos(i*2.381))
		# The centre of each flat tread lies exactly on the travel plane.
		# The two outside risers are half height for a flush landing.
		var lower:=(.0 if i==0 else h-.09)
		var top:=h+.081
		var upper:=d+TREAD
		var steps:=[Vector2(d,lower),Vector2(d,h+.032),Vector2(d,h+.056),
				Vector2(d+.012,top-.009),Vector2(d+.023,top),Vector2(upper,top)]
		for j in 5:
			var dye:Color=[SLATE,BRASS,pale,CHALK,pale][j]
			_strip(-EDGE,EDGE,steps[j],steps[j+1],dye,2 if j==1 else 0)
		for s:float in [-1.,1.]:
			var x:=s*EDGE
			var a:=_q(x,h-.272,d)
			var b:=_q(x,h+STEP-.272,upper)
			var c:=_q(x,top,upper)
			var t:=_q(x,top,d+.018)
			_form.face(a,b,c,t,SLATE)
			_form.face(a,t,_q(x,h+.063,d),_q(x,h-.061,d),SLATE)
			_strip(s*1.615,s*1.647,Vector2(d+.03,top+.001),Vector2(upper,top+.001),BRASS,2)
			# Hand-cut dark stars set into the marble outside the binding.
			var p:=Vector2(s*1.464,d+.146)
			for j in 4:
				var axial:=Vector2.from_angle(j*PI*.5)
				var lateral:=axial.orthogonal()
				var q:=p+axial*.093
				var l:=p+lateral*.023
				var r:=p-lateral*.023
				_form.face(_q(p.x,top+.002,p.y),_q(l.x,top+.002,l.y),_q(q.x,top+.002,q.y),_q(r.x,top+.002,r.y),PATINA,2)
		if i==STEPS-1:
			_strip(-EDGE,EDGE,Vector2(upper-.093,top+.009),Vector2(upper-.047,RISE-.027),BRASS,2)
			_strip(-EDGE,EDGE,Vector2(upper-.047,RISE-.027),Vector2(upper-.024,RISE),GOLD,2)
			_strip(-EDGE,EDGE,Vector2(upper-.024,RISE),Vector2(upper,RISE),BRASS,2)
			_strip(-EDGE,EDGE,Vector2(upper,RISE),Vector2(upper,RISE-.272),PATINA,2)
	_strip(-EDGE,EDGE,Vector2(0,-.272),Vector2(0,0),SLATE)
	_strip(-EDGE,EDGE,Vector2(8.,RISE-.272),Vector2(0,-.272),EBONY)

# UVs follow the runner around each rounded fold. The bindings and the
# threadwork have actual relief and are grouped separately from the stone.
func _tile(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	var n:=(c-a).cross(b-a).normalized()
	if n.y+n.z<0.:n=-n
	var idx:int=_m.point(a,n,Vector2(a.x,a.y-a.z)*1.76,col,0)
	_m.point(b,n,Vector2(b.x,b.y-b.z)*1.76,col,0)
	_m.point(c,n,Vector2(c.x,c.y-c.z)*1.76,col,0)
	_m.point(d,n,Vector2(d.x,d.y-d.z)*1.76,col,0)
	_m.tri(idx,idx+1,idx+2)
	_m.tri(idx+2,idx+3,idx)

func _thread(a:Vector2,b:Vector2,w:float,y:float,col:Color)->void:
	var v:=a.direction_to(b).orthogonal()*w
	_tile(_q(a.x+v.x,y,a.y+v.y),_q(b.x+v.x,y,b.y+v.y),_q(b.x-v.x,y,b.y-v.y),_q(a.x-v.x,y,a.y-v.y),col)

func _runner()->void:
	for i in STEPS:
		var d:=i*TREAD
		var h:=i*STEP
		var end:=d+TREAD-(.098 if i==STEPS-1 else .002)
		var bottom:=.0 if i==0 else h-.09
		var folds:=[Vector2(d,bottom),Vector2(d,h+.049),Vector2(d+.006,h+.071),Vector2(d+.017,h+.084),
				Vector2(d+.031,h+.09),Vector2(end,h+.09)]
		var bands:=[.0,.182,.374,.548,.693,.784,.833,.858,.881,.913,1.127,1.154,1.175,1.224,1.254,WIDTH]
		for s:float in [-1.,1.]:
			for j in bands.size()-1:
				var x0:float=bands[j]*s
				var x1:float=bands[j+1]*s
				var trim:=j in [6,8,10,13]
				_m.part("embroidery" if trim else "velvet")
				var wear:=.5+.24*sin(i*.779+s+j*1.764)+.18*cos(i*1.987+3.282*j)
				var ink:=JADE.lerp(DEEP,.18+.328*wear)
				if j in [5,7,9,11,14]:ink=DEEP.lerp(JADE,.205*wear)
				elif j<5:ink=ink.lerp(Color("698076"),(.342-.061*j)*wear)
				if trim:ink=CLAY.lerp(LINEN,.438+.317*wear)
				for k in folds.size()-1:
					var f:Vector2=folds[k]
					var g:Vector2=folds[k+1]
					var front:=.004 if k<3 and (i>0 or k>0) else .0
					var back:=.004 if k<2 else .0
					var a:=_q(x0,f.y,f.x)+Z*front
					var b:=_q(x0,g.y,g.x)+Z*back
					var c:=_q(x1,g.y,g.x)+Z*back
					var e:=_q(x1,f.y,f.x)+Z*front
					_tile(a,b,c,e,ink.lightened(.061 if k==3 else .0))
			_m.part("embroidery")
			var length:=end-d-.035
			var base:=d+.036
			var tint:=CLAY.lerp(LINEN,.566+.212*sin(i*.863))
			for sign_dir:float in [-1.,1.]:
				var prev:=Vector2(1.02*s,base)
				for j in range(1,11):
					var t:=j*.1
					var next:=Vector2((1.02+sign_dir*.086*sin(t*PI))*s,base+t*length)
					_thread(prev,next,.009,h+.092,tint)
					prev=next
			var center:=Vector2(s*1.02,base+length*.5)
			_thread(center-Vector2(.031,0),center+Vector2(.031,0),.012,h+.093,LINEN)
			_thread(center-Vector2(0,.039),center+Vector2(0,.039),.009,h+.094,LINEN)
			var span:=.583 if i%5==2 else .233
			var taper:=.021 if i%5==2 else .011
			var p:=Vector2(.0,base+length*.5)
			var l:=p+Vector2(span*s,.0)
			var q:=p+Vector2(span*.201*s,.036)
			_thread(p,l,taper*.39,h+.092,CLAY.lerp(tint,.293))
			if i%5==2:
				_thread(q,l,.009,h+.094,tint)
				_thread(p-Vector2(.0,.084),q,.011,h+.095,LINEN)
				_thread(p+Vector2(.0,.089),q,.011,h+.096,LINEN)
				_thread(l-Vector2(.115*s,.034),l,.012,h+.095,LINEN)
			_m.part("body")
			# Rolled bronze retainers at both corners of every tread.
			var anchor:=_q(s*1.303,h+.09,end-.023)
			if i<STEPS-1:
				_m.tube([anchor-X*s*.084,anchor+X*s*.061],[.014,.014],BRASS,2,7)
				_m.ball(anchor,Vector3(.028,.021,.027),GOLD,2,Vector3.ZERO,7)

func _side(s:float,d:float,h:float,across:=RAIL)->Vector3:
	return Vector3(s*across,GRADE*d+h,-d)

func _rod(a:Vector3,b:Vector3,r:float,hue:Color,kind:=2,n:=7)->void:
	_m.tube([a,b],[r,r],hue,kind,n)

func _trim(p:Vector3,d:Vector3,r:float,hue:=BRASS)->void:
	_rod(p-d*.021,p+d*.021,r,hue,2,10)

func _stringer(s:float)->void:
	# Splayed keystones bridge the scalloped lower chords. The carving
	# tapers toward the foot, where the flight meets the spindle.
	for h:float in [-.04,-.178,-.254]:
		var start:=_side(s,.031,h,1.938)
		var end:=_side(s,7.672,h,1.938)
		_rod(start,end,.028 if h>-.1 else .043,GOLD if h>-.1 else BRASS)
	var bays:=5
	for i in bays:
		var lo:=lerpf(FIRST,LAST,i/float(bays))
		var hi:=lerpf(FIRST,LAST,(i+1.)/bays)
		var depth:=.327+.397*sin(PI*(i+.58)/bays)
		var foot:=_side(s,lo,-.264-depth)
		var end:=_side(s,hi,-.264-depth)
		var prev:=foot
		for j in range(1,17):
			var t:=.5-.5*cos(PI*j/16.)
			var rise:=sqrt(maxf(.0,1.-pow(absf(t*2.-1.),1.27)))
			var q:=foot.lerp(end,t)+U*(depth-.084)*rise
			var edge:=s*X*.119
			var up:=U*.137
			_form.face(prev+edge,q+edge,q+up+edge,prev+up+edge,IVORY)
			_form.face(prev-edge,prev+up-edge,q+up-edge,q-edge,SLATE)
			_form.face(prev-edge,q-edge,q+edge,prev+edge,OAK)
			var crown1:=_side(s,-prev.z,-.239)+edge
			var crown2:=_side(s,-q.z,-.239)+edge
			_form.face(prev+up+edge,q+up+edge,crown2,crown1,PATINA.lerp(SLATE,.184*(j%3)),2)
			_rod(prev+edge,q+edge,.036,BRASS,2,5)
			_rod(prev+up+edge,q+up+edge,.018,GOLD,2,5)
			if j in [3,4,13,14]:
				var c:Vector3=(crown1+crown2+prev+q+up*2.+edge*2.)*.25
				_m.gem(c,c+X*s*.059,.052,TIDE)
			prev=q
		var point:=_side(s,lo,-.254-depth,1.822)
		_form.block(point+U*depth*.46,Vector3(.34,depth*.987,.166),SLATE)
		_form.block(point,Vector3(.357,.107,.194),BRASS,2)
		_m.tube([point,point-U*.101,point-U*.259],[.147,.111,.008],PATINA,2,8)
		_trim(point-U*.113,U,.111,GOLD)
		var tie:=_side(s,lo,-.266,1.684)
		_form.bar(point+U*.053,tie-X*s*.837,.122,.127,EBONY)
		var anchor:=_side(s,(lo+hi)*.5,-.233,1.948)
		_m.gem(anchor-U*.203,anchor+U*.132,.099,BRASS,2)
		_m.gem(anchor-U*.127+X*s*.061,anchor+U*.067+X*s*.061,.054,TIDE)
	# Finish the projecting upper return in a brass fish-tail.
	var tip:=_side(s,LAST,-.42)
	_m.blade(tip-U*.279,tip+Z*.326-U*.138,tip+Z*.762-U*.292,.121,GOLD,2,X*s)

func _soffit()->void:
	var uphill:=Vector3(0,GRADE,-1.).normalized()
	var down:=uphill.cross(X).normalized()
	for x:float in [-1.593,-1.126,-.142,.142,1.126,1.593]:
		_rod(X*x+_side(0.,.078,-.291),X*x+_side(0.,7.753,-.291),.061,OAK,0)
		_rod(X*x+_side(0.,.094,-.291)+down*.052,X*x+_side(0.,7.723,-.291)+down*.052,.025,BRASS)
	for j in 6:
		var d:=lerpf(FIRST,LAST,j/5.)
		var o:=_side(0.,d,-.313)
		_form.bar(o-X*1.798,o+X*1.796,.118,.123,EBONY)
		_rod(o-X*1.817+down*.046,o+X*1.817+down*.046,.026,GOLD)
	for j in 5:
		var d:=lerpf(FIRST,LAST,(j+.5)/5.)
		var c:=_side(0.,d,-.307)+down*.043
		_m.ring(c,down,.581,.045,BRASS)
		_m.ring(c,down,.433,.017,GOLD)
		_m.ball(c+down*.039,Vector3(.148,.094,.148),PATINA,2,Vector3(.593,0,0),10)
		for i in 8:
			var ray:=X*cos(i*TAU/8.)+uphill*sin(i*TAU/8.)
			_m.blade(c+down*.051,c+ray*.334+down*.161,c+ray*.546,.087,IVORY,2,down)

func _balustrade(s:float)->void:
	# Square bronze foot channel, dark timber handrail and worn top rail.
	for height:float in [.146,.227,1.043,1.151]:
		var p:=_side(s,FIRST,height)
		var q:=_side(s,LAST,height)
		var rail:=height>1.1
		_form.bar(p,q,.172 if rail else .088,.097 if rail else .048,EBONY if rail else BRASS,0 if rail else 2)
		if rail:
			_rod(p+U*.047,q+U*.047,.074,OAK,0,12)
			for k:float in [-1.,1.]:
				var line:=X*k*.079+U*.017
				_rod(p+line,q+line,.019,GOLD)
	var bays:=5
	for j in bays+1:
		var d:=lerpf(FIRST,LAST,j/float(bays))
		_newel(s,d,j in [0,bays])
		if j==bays:continue
		var next:=lerpf(FIRST,LAST,(j+1.)/bays)
		_scroll(s,d,next,j)

func _newel(s:float,d:float,grand:bool)->void:
	var o:=_side(s,d,.0)
	var r:=.147 if grand else .092
	_form.block(o+U*.051,Vector3(r*2.087,.421,r*2.052),SLATE)
	_form.block(o+U*.25,Vector3(r*2.251,.08,r*2.211),BRASS,2)
	# Turned solid spindle. Narrow collars bridge the ebony and verdigris.
	var levels:=[Vector2(.282,.938),Vector2(.349,.687),Vector2(.432,.82),
			Vector2(.516,.624),Vector2(.678,.449),Vector2(.923,.579),
			Vector2(1.015,.817),Vector2(1.105,.649),Vector2(1.221,.988)]
	var points:=[]
	var widths:=[]
	for row:Vector2 in levels:
		points.append(o+U*row.x)
		widths.append(r*row.y)
	_m.tube(points,widths,PATINA,2,10)
	for h:float in [.321,.403,.509,.951,1.068,1.226]:
		_trim(o+U*h,U,r*(1.027 if h>1.168 else .847),GOLD if h in [.509,.951] else BRASS)
	for j in 6:
		var out:=X.rotated(U,TAU*j/6.)
		_m.tube([o+U*.42+out*.783*r,o+U*.67+out*.487*r,o+U*.999+out*.786*r],
				[.009,.013,.008],GOLD,2,5)
	if not grand:
		_m.tube([o+U*1.232,o+U*1.305,o+U*1.376],[.087,.064,.014],BRASS,2,8)
		_m.ball(o+U*1.307,Vector3(.062,.079,.062),TIDE,3,Vector3.ZERO,8)
		return
	var star:=o+U*1.416
	_m.ring(star,X,.152,.014,GOLD)
	_m.ring(star,Vector3(.47,.683,.391),.147,.012,BRASS)
	_m.ball(star,Vector3(.102,.129,.102),FOAM,3,Vector3.ZERO,13)
	_m.gem(star+U*.118,star+U*.314,.057,GOLD,2)
	for j in 5:
		var out:=X.rotated(U,TAU*j/5.)
		_m.blade(star-U*.156,star+out*.169-U*.063,star+out*.104+U*.078,.046,PATINA,2,out)

func _scroll(s:float,lo:float,hi:float,index:int)->void:
	var mid:=(lo+hi)*.5
	var out:=X*s
	var center:=_side(s,mid,.637)
	_m.ring(center,X,.232,.029,GOLD)
	_m.ring(center,X,.168,.013,PATINA)
	var hub:=center+out*.018
	for j in 8:
		var angle:=j*TAU/8.+.098*sin(index*PI*.5)
		var ray:=Z*cos(angle)+U*sin(angle)
		_m.blade(hub+ray*.021,hub+out*.049+ray*.115,hub+ray*.227,.048,
				BRASS if j%2 else IVORY,2,out)
	_m.gem(hub-out*.067,hub+out*.083,.079,TIDE)
	for sign_dir:float in [-1.,1.]:
		var span:=(hi-lo)*.5*sign_dir
		var end:=_side(s,mid+span,.634)
		var foot:=_side(s,mid+span*.881,.249)
		var crown:=_side(s,mid+span*.881,1.038)
		var eye:=_side(s,mid+span*.647,.625)
		# Each return is a curling breaker that meets a smaller nested wave.
		for section:float in [-1.,1.]:
			var anchor:=foot if section<0. else crown
			var knee:=_side(s,mid+span*.473,.63+section*.335)
			var tip:=center+U*section*.197-Z*sign_dir*.123
			_m.tube([anchor,knee,tip],[.047,.031,.023],BRASS,2,7)
			_m.blade(anchor,anchor.lerp(knee,.541)+U*.103*section,knee,.056,PATINA,2,out)
			var p:=end+U*.328*section
			var path:=[p]
			var widths:=[.031]
			for j in 10:
				var t:=j/9.
				var a:=.457+5.046*t
				var x:=cos(a)*(.256-.199*t)*sign_dir
				var y:=sin(a)*(.249-.183*t)*section
				path.append(eye+Vector3(.0,y+GRADE*x,-x))
				widths.append(.026-.013*t)
			_m.tube(path,widths,BRASS if section<0 else GOLD,2,6)
			_m.ball(path.back(),Vector3.ONE*.029,GOLD,2,Vector3.ZERO,6)
		_rod(eye-U*.268,eye+U*.268,.014,PATINA)
		_m.gem(eye-U*.116,eye+U*.117,.047,TIDE)
		for h:float in [.248,1.027]:
			var p:=_side(s,mid,h)
			var dir:=1. if h<.5 else -1.
			_m.blade(p,p-Z*.126*sign_dir+U*(.101*dir+.059*sign_dir),
					center-Z*.066*sign_dir-U*.213*dir,.037,GOLD,2,out)

