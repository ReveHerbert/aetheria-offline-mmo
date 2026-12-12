extends Node3D
# Flooded cloisters stand on their own piles, outside the span of each
# crossing. The southern parapet stays below the overhead sight line.
const Stone=preload("res://code/sea_stone.gd")
const Court=preload("res://code/tidecourt.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BRONZE:=Color("ab895e")
const LEAD:=Color("22343c")
const LIGHT:=Color("f6c37c")
static var _cache:={}
var _ash:Color
var _edge:Color
var _glass:Color
var _chisel:Stone

func build(site:int)->void:
	if site<0 or site>=10:return
	_glass=Color("49cabc").lerp(Color(Court.PALETTE[site][1]),.34)
	if not _cache.has(site):
		_ash=Color("304047").lerp(Color(Court.PALETTE[site][0]),.41)
		_edge=_ash.lightened(.194)
		_chisel=Stone.new()
		_gallery(Vector3(-63.,0,-4.73),3.49,site,0)
		_gallery(Vector3(-21.92,0,-4.43),2.68,site,1)
		if _cache.size()>=2:_cache.erase(_cache.keys()[0])
		_cache[site]=_chisel.finish()
		_chisel=null
	var panel:=MeshInstance3D.new()
	panel.name="TideglassArcade"
	panel.mesh=_cache[site]
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	for i in 2:
		var wash:=OmniLight3D.new()
		wash.position=Vector3(-63. if i==0 else -21.92,2.38,-3.3)
		wash.light_color=Color("fab375") if i==0 else _glass
		wash.light_energy=1.68
		wash.omni_range=7.65
		wash.light_specular=.77
		wash.light_volumetric_fog_energy=.25
		add_child(wash)

# A two-centred arch. The inner and outer courses meet at a cusp.
func _curve(origin:Vector3,r:float,h:float,dir:float,t:float)->Vector3:
	var rad:=(r*r+h*h)/(2.*r)
	var a:=asin(clampf(h/rad,0.,1.))*t
	return origin+X*(dir*(r+rad*(cos(a)-1.)))+Y*(rad*sin(a))

func _arch(c:Vector3,r:float,h:float,width:float,depth:float,col:Color,kind:int,steps:int)->void:
	for hand:float in [-1,1]:
		var p:=c+X*hand*r
		for i in steps:
			var q:=_curve(c,r,h,hand,float(i+1)/steps)
			var tangent:=p.direction_to(q)
			var size:=Vector3(p.distance_to(q)*1.04,width,depth)
			var frame:=Basis(tangent,Z.cross(tangent),Z)
			_chisel.block((p+q)*.5,size,col.lightened(.022*((i+1)%3)),kind,frame)
			p=q

func _lancet(p:Vector3,r:float,h:float,variant:int)->void:
	var glass:=_glass.lerp(Color("4268aa"),.42 if variant%4==0 else .18)
	var bend:=r*1.77
	var c:=p+Y*h
	for hand:float in [-1,1]:
		var a:=p+X*hand*r
		_chisel.bar(a,a+Y*h,.104,.18,_edge)
		var prev:=a
		# The deep blue ground darkens behind the gilded ship.
		var count:=7
		for i in count:
			var b:=a+Y*(h*(i+1)/count)
			var mid:=p+Y*(h*(i+.5)/count)
			var tint:=glass.darkened(.51+.06*((i+variant)%3))
			_chisel.face(prev-Z*.067,b-Z*.067,mid+Y*h*.5/count-Z*.067,mid-Y*h*.5/count-Z*.067,tint,3)
			var stem:=mid+X*r*.8*hand
			var dh:=Y*h*.47/count
			_chisel.face(stem-dh,stem+X*r*.14,stem+dh,stem-X*r*.14,glass.lerp(LIGHT,.68 if i%3==0 else .0).darkened(.21),3)
			_chisel.bar(prev-Z*.034,mid-Y*h*.5/count-Z*.034,.017,.024,LEAD,2)
			prev=b
		_chisel.bar(a-X*hand*r*.37,c-X*hand*r*.37,.044,.031,BRONZE,2)
		for i in 6:
			var q:=_curve(c,r,bend,hand,(i+1)/6.)
			_chisel.face(prev-Z*.065,q-Z*.065,c+Y*(q.y-c.y)-Z*.065,c+Y*(prev.y-c.y)-Z*.065,glass.darkened(.32+.046*i),3)
			_chisel.bar(q,c+Y*r*.1,.024,.021,LEAD,2)
			prev=q
	_chisel.bar(p,c+Y*bend,.021,.022,LEAD,2)
	_arch(c,r,bend,.121,.21,_edge,0,8)
	_arch(c+Z*.115,r*.91,bend*.91,.032,.039,BRONZE,2,7)
	var star:=c+Y*r*.14+Z*.087
	_chisel.m.ring(star,Z,r*.49,.046,LEAD,2)
	_chisel.m.ring(star+Z*.021,Z,r*.469,.016,BRONZE,2)
	for j in 8:
		var ray:=X.rotated(Z,TAU*j/8.)
		var w:=Z.cross(ray)*r*.073
		var tip:=star+ray*r*(.61 if j%2==0 else .344)
		_chisel.face(star,star+w+ray*r*.108,tip,star-w+ray*r*.108,LIGHT if j%2==0 else glass,3)
	# A galley under the tide star. Individual billowing sails, gilt rails
	# and curling waves sit in three shallow planes of leaded glass.
	var deck:=p+Y*h*.289+Z*.094
	_chisel.face(deck-X*r*.61,deck+X*r*.61,deck+X*r*.38-Y*h*.082,deck-X*r*.36-Y*h*.075,BRONZE,3)
	_chisel.bar(deck-X*r*.66,deck+X*r*.66,.04,.05,LIGHT,3)
	_chisel.bar(deck,deck+Y*h*.477,.053,.04,LIGHT,2)
	for hand:float in [-1,1]:
		var mast:=deck+X*r*hand*.046
		var peak:=mast+Y*h*(.453 if hand<0 else .35)
		for i in 4:
			var t:=float(i)/4.
			var u:=float(i+1)/4.
			var a:=mast.lerp(peak,t)
			var b:=mast.lerp(peak,u)
			var color:=Color("8df0d8") if hand<0. else Color("f6c478")
			_chisel.face(a+Y*.035,a+X*hand*r*(.57-.56*t*t)+Y*.065,b+X*hand*r*(.57-.56*u*u)+Y*.035,b,color.darkened(.064*i),3)
	for j in 3:
		var a:=p+Y*(h*(.05+j*.07))+Z*(.143-.017*j)-X*r*.64
		for i in 9:
			var b:=p+Y*(h*(.05+j*.07)+r*.074*sin(i*1.6+j))+Z*(.143-.017*j)+X*r*(-.64+(i+1)*1.28/9.)
			_chisel.bar(a,b,.042,.034,glass if j!=1 else LIGHT,3)
			a=b

func _tracery(c:Vector3,r:float,num:int)->void:
	_chisel.m.ring(c,Z,r,.087,_edge,0)
	_chisel.m.ring(c+Z*.071,Z,r-.087,.028,BRONZE,2)
	for i in num:
		var d:=X.rotated(Z,i*TAU/num+PI*.5)
		var wing:=Z.cross(d)
		var bud:=c+d*r*.53
		_chisel.m.ring(bud,Z,r*.251,.042,LEAD,2)
		_chisel.face(c+d*.11,bud+wing*r*.223,c+d*r*.795,bud-wing*r*.223,_glass if i%2==0 else LIGHT,3)
	_chisel.m.gem(c-Z*.05,c+Z*.29,r*.21,LIGHT)

func _gallery(p:Vector3,span:float,site:int,leg:int)->void:
	var height:=4.52+leg*1.18+.41*(site%3)
	var centre:=p+Y*height
	var crown:=span*1.54
	var width:=span*2.
	_chisel.block(p-Y*1.45,Vector3(width+.18,4.27,1.53),_ash)
	for i in 3:
		_chisel.block(p+Y*(.3+i*.247),Vector3(width+.31,.185,1.87-.21*i),_edge if i!=1 else LEAD)
	# Paired windows and a second carved archivolt below the outer arch.
	for hand:float in [-1.,1.]:
		var at:=p+X*span*hand
		_chisel.column(at-Y*2.7,height+2.7,.475,_ash,_edge)
		_chisel.block(at+Y*(height*.5)-Z*.88,Vector3(.89,height+5.,1.7),_ash)
		for j in 3:
			var post:=at+Z*.53+X*(j-1)*.243
			_chisel.m.tube([post,post+Y*height],[.154,.128],_edge,0,8)
			for s:float in [.19,.89,1.]:
				var ring:=post+Y*s*height
				_chisel.m.tube([ring,ring+Y*.116],[.20,.17],BRONZE,2,7)
		var finial:=at+Y*height
		for n in 4:
			var cap:=finial+Y*(n*.51)
			var w:=1.52-.26*n
			_chisel.block(cap,Vector3(w,.4,w),_edge if n%2 else _ash)
			_chisel.block(cap+Y*.192,Vector3(w+.09,.08,w+.09),BRONZE,2)
		_chisel.m.gem(finial+Y*1.81,finial+Y*(3.28+leg*.8),.32,_edge,0)
		_chisel.lamp(at+Y*1.76+Z*.86,LIGHT,.257)
		var spring:=at+Y*(height+.55)-Z*.73
		var buttress:=at-Z*3.86+Y*1.64
		_chisel.column(buttress-Y*5.45,5.45,.57,_ash,_edge)
		_chisel.bar(spring,buttress,.69,.64,_ash)
		_chisel.bar(spring+Y*.36,buttress+Y*.36,.8,.111,_edge)
		_chisel.m.tube([spring-Y*.79,spring-Y*2.22-Z*.16,buttress-Z*.05],[.16,.19,.31],_edge,0,7)
		var seat:=p+X*span*hand*.44
		_lancet(seat+Y*.82,span*.364,height-.82,site+leg+int(hand+1.))
	_arch(centre,span,crown,.47,.86,_ash,0,12)
	_arch(centre+Z*.32,span-.189,crown-.28,.18,.39,_edge,0,12)
	_arch(centre+Z*.553,span-.245,crown-.412,.055,.073,BRONZE,2,12)
	_arch(centre+Z*.12,span+.27,crown+.49,.122,.74,_edge,0,12)
	_tracery(centre+Y*crown*.545+Z*.31,span*.307,5+site%3)
	var top:=centre+Y*crown
	_chisel.m.gem(top+Y*.22,top+Y*1.33,.16,BRONZE,2)
	_chisel.m.gem(top+Z*.57-Y*.53,top+Z*.57+Y*.42,.188,_glass,3)
	# Broken stonework above the tide. Low on the south side to keep
	# players, warning circles and the gold arrows visible from above.
	var south:=Vector3(p.x,-.412,3.54)
	_chisel.block(south,Vector3(width+.23,1.28,.6),_ash)
	for j in 8:
		var s:=south+X*span*(float(j)-3.5)*.25
		var v:=s+Y*.69
		_chisel.block(v,Vector3(span*.246,.11,.73),_edge)
		_chisel.m.gem(v-Y*.18,v+Y*.276,.174,BRONZE,2)
		_chisel.m.gem(v+Y*.094,v+Y*.271,.087,_glass,3)

