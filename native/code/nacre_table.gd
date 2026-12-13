extends RefCounted

# The fourth figure of the Twin Lights painting, with a frost-cut silver seal.
const FROST:=Color("#a3e6ff")
const HORN:=Color("#ffe0a6")
const DEEP:=Color("#081728")
const FACE:=preload("res://art/twin_lights.png")

# The facets meet at an off-centre point so the left face catches the key light.
static func jewel(c:CanvasItem,p:Vector2,r:float,hue:Color)->void:
	var apex:=p-Vector2(.23,.18)*r
	var sides:=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.74,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.74])
	var facets:=[hue,hue.darkened(.5),hue.darkened(.2),hue.lightened(.7)]
	for i in 4:
		c.draw_colored_polygon(PackedVector2Array([sides[i],sides[(i+1)%4],apex]),facets[i])
	sides.append(sides[0])
	c.draw_polyline(sides,HORN,.85,true)

# Paired engraved leaves follow each corner of the bronze binding.
static func binding(c:CanvasItem,r:Rect2,hue:Color)->void:
	if r.size.x<78. or r.size.y<60.:return
	var span:=minf(43.,minf(r.size.x,r.size.y)*.37)
	for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var s:=Vector2.ONE-corner*2.
		var p:=r.position+corner*r.size+s*2.
		for v:Vector2 in [s*Vector2.RIGHT,s*Vector2.DOWN]:
			var n:=s-v
			var q:=p+v*10.
			var vein:=q+v*(span*.3)+n*2.7
			var tip:=p+v*span+n*1.1
			c.draw_colored_polygon(PackedVector2Array([q,vein,tip]),Color("#f9d998"))
			c.draw_colored_polygon(PackedVector2Array([q,q+n*4.,vein]),Color("#925d36"))
			c.draw_line(p+v*span,p+v*(span+6.),Color("#c39054"),1.,true)
		c.draw_line(p+Vector2(0,8)*s,p+Vector2(8,0)*s,Color("#946139"),2.,true)
		jewel(c,p+s*4.4,3.8,hue)

static func crest(c:CanvasItem,p:Vector2,r:float,fallen:=false)->void:
	var edge:=FROST if not fallen else Color("#76838d")
	var tint:=Color.WHITE if not fallen else Color("#636c76")
	var hull:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 36:
		var ray:=Vector2.from_angle(i*TAU/36.)
		hull.append(p+ray*r*.86)
		uv.append((Vector2(1750,283)+ray*210.)/Vector2(1962,801))
	c.draw_circle(p,r,DEEP,true,-1.,true)
	c.draw_polygon(hull,PackedColorArray([tint]),uv,FACE)
	c.draw_arc(p,r*.86,0.,TAU,48,Color("#91693a"),1.4,true)
	c.draw_arc(p,r*.845,PI*.95,PI*1.73,26,HORN,.95,true)
	c.draw_arc(p,r*.96,.13,TAU-.13,48,edge,1.,true)
	if r>30.:
		for i in 13:
			var ray:=Vector2.from_angle(PI*i/12.)
			var blade:=ray.orthogonal()*r*.042
			var point:=p+ray*r*.946
			c.draw_colored_polygon(PackedVector2Array([p+ray*r*.88-blade,point,p+ray*r*.88+blade]),edge if i%3==0 else Color(edge,.54))
	# Rime grows in mirrored barbs around the keeper's brass inlay.
	for side:float in [-1.,1.]:
		for i in (4 if r>30. else 2):
			var ray:=Vector2(sin(.23+i*.25)*side,-cos(.23+i*.25))
			var tip:=p+ray*r*(1.16-i*.055)
			var root:=p+ray*r*.84
			var half:=Vector2(-ray.y,ray.x)*r*.073
			c.draw_colored_polygon(PackedVector2Array([root-half,tip,root]),edge.darkened(.47))
			c.draw_colored_polygon(PackedVector2Array([root,tip,root+half]),edge)
			c.draw_line(root,tip,HORN,.8,true)
	var seal:=p+Vector2.DOWN*r*.886
	c.draw_circle(seal,r*.11,DEEP,true,-1.,true)
	jewel(c,seal,r*.105,edge)
