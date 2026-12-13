extends RefCounted

# Mariner's brasswork. Canvas primitives only; the slate is shared with the stable.
const SLATE=preload("res://art/slate.webp")
const INK=Color("#100f0c")
const NIGHT=Color("#191b18")
const PETROL=Color("#30342c")
const JADE=Color("#34504b")
const FOAM=Color("#bcdfcd")
const BRASS=Color("#bc995f")
const LIGHT=Color("#f2d89f")
const IVORY=Color("#f5ebd6")
const SILVER=Color("#cec6b6")
const ETCH=Color("#8c7d60")

# The two wings share one portal, map marker and discovery with Tideglass.
static func location_text(gates,district:int)->PackedStringArray:
	if district==gates.HALL:
		if gates.wing==13:return PackedStringArray(["Meridian Stair","Tideglass Hall  ·  The turning tower"])
		if gates.wing==gates.WEST_WING:return PackedStringArray(["The Saltwind Banquet","Tideglass Hall  ·  West wing"])
		if gates.wing==gates.EAST_WING:return PackedStringArray(["The Alchemist's Observatory","Tideglass Hall  ·  East wing"])
	return PackedStringArray([gates.NAMES[district],gates.PLACES[district]])

static func style(bg:Color,edge:Color,margin:=9.)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(1)
	s.set_content_margin_all(margin)
	return s

static func skin(b:Button,primary:=false,margin:=9.)->void:
	b.add_theme_stylebox_override("normal",style(Color("#364238") if primary else Color("#25231fed"),BRASS if primary else Color("#675c45"),margin))
	b.add_theme_stylebox_override("hover",style(Color("#55452f"),FOAM,margin))
	b.add_theme_stylebox_override("pressed",style(Color("#221d13"),LIGHT,margin))
	b.add_theme_stylebox_override("disabled",style(Color("#1c1c18cc"),Color("#374948"),margin))
	var focus:=style(Color.TRANSPARENT,LIGHT,0.)
	focus.draw_center=false
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	b.add_theme_color_override("font_color",IVORY)
	b.add_theme_color_override("font_hover_color",Color("#dffff1"))
	b.add_theme_color_override("font_pressed_color",LIGHT)
	b.add_theme_color_override("font_disabled_color",Color("#96a8a6"))
	b.add_theme_color_override("font_focus_color",IVORY)

# Cut corners and a narrow light catcher along the top of a sloped bezel.
static func plate(c:CanvasItem,r:Rect2,top:Color,base:Color,rim:Color,cut:=6.)->void:
	if r.size.x<=0 or r.size.y<=0:return
	var x:=r.position.x
	var y:=r.position.y
	var w:=r.end.x
	var h:=r.end.y
	var d:=minf(cut,minf(r.size.x,r.size.y)*.45)
	var p:=PackedVector2Array([Vector2(x+d,y),Vector2(w-d,y),Vector2(w,y+d),Vector2(w,h-d),Vector2(w-d,h),Vector2(x+d,h),Vector2(x,h-d),Vector2(x,y+d)])
	c.draw_polygon(p,PackedColorArray([top,top,top,base,base,base,base,top]))
	p.append(p[0])
	c.draw_polyline(p,rim,1.,true)
	c.draw_line(Vector2(x+d,y+1.),Vector2(w-d,y+1.),Color("#eaf5c530"),1.)

static func gem(c:CanvasItem,at:Vector2,r:float,hue:=FOAM)->void:
	var p:=PackedVector2Array([at-Vector2(0,r),at+Vector2(r*.74,0),at+Vector2(0,r),at-Vector2(r*.74,0)])
	c.draw_polygon(p,PackedColorArray([hue.lightened(.5),hue.darkened(.29),hue.darkened(.64),hue]))
	p.append(p[0])
	c.draw_polyline(p,LIGHT,.85,true)

# An eight-point wind rose with alternating polished and tarnished facets.
static func rose(c:CanvasItem,at:Vector2,r:float)->void:
	c.draw_circle(at,r*.83,INK,true,-1,true)
	c.draw_arc(at,r*.84,0,TAU,64,BRASS,1.,true)
	c.draw_arc(at,r*.68,0,TAU,64,Color("#4a8076"),1.,true)
	for i in 32:
		var v:=Vector2.from_angle(PI*i/16.)
		if i%4!=0:
			c.draw_line(at+v*r*.74,at+v*r*(.91 if i%2==0 else .8),ETCH,1.,true)
			continue
		var point:=at+v*r*(.59 if i%8 else (1.13 if i==24 else .96))
		var tangent:=v.orthogonal()*r*.17
		c.draw_colored_polygon(PackedVector2Array([at-tangent,point,at]),FOAM if i==24 else LIGHT)
		c.draw_colored_polygon(PackedVector2Array([at+tangent,point,at]),JADE if i==24 else Color("#986636"))
	c.draw_circle(at,r*.23,INK,true,-1,true)
	gem(c,at,r*.18)

# Pair each shell with two tapered scrolls. A point reflects at the
# horizontal and vertical bezel so all ornament stays in the margin.
static func volute(c:CanvasItem,p:Vector2,v:Vector2,u:Vector2,length:float)->void:
	var line:=PackedVector2Array()
	for i in 28:
		var t:=i/27.
		var a:=t*PI*2.65-.5*PI
		var r:=.5+3.46*pow(1.-t,1.36)
		line.append(p+v*(9.+cos(a)*r)+u*(4.+sin(a)*r))
	c.draw_polyline(line,BRASS,1.14,true)
	for j in 3:
		var d:=13.+j*7.
		var at:=p+v*d
		c.draw_colored_polygon(PackedVector2Array([at+u*1.1,at+v*5.2+u*5.7,at+v*12.+u*6.6,at+v*6.+u*3.5]),BRASS if j==1 else ETCH)
		c.draw_line(at+u*1.2,at+v*7.+u*4.8,LIGHT,.72,true)
	c.draw_line(p+v*37.+u*6.4,p+v*length+u*1.8,BRASS,.76,true)

# Four engraved corner shells. The whole flourish fits inside the margin.
static func filigree(c:Control,inset:float)->void:
	var box:=Rect2(Vector2.ZERO,c.size).grow(-inset)
	if box.size.x<150. or box.size.y<76.:return
	c.draw_rect(box,Color("#dcc79773"),false,1.)
	for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var origin:=box.position+box.size*corner
		var s:=Vector2.ONE-corner*2.
		for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
			var v:=s*axis
			var u:=s-v
			if box.size.dot(axis)>190.:volute(c,origin+v*33.,v,u,54.)
			c.draw_polyline(PackedVector2Array([origin+u*24.,origin+v*5.+u*12.,origin+v*16.+u*4.,origin+v*38.+u*4.,origin+v*43.]),BRASS,1.,true)
			c.draw_colored_polygon(PackedVector2Array([origin+v*15.,origin+v*24.+u*2.7,origin+v*37.]),LIGHT)
		gem(c,origin+s*6.,4.7)
	for y in [box.position.y,box.end.y]:
		var p:=Vector2(box.get_center().x,y)
		c.draw_colored_polygon(PackedVector2Array([p-Vector2(102,0),p-Vector2(0,2.4),p+Vector2(102,0),p+Vector2(0,2.4)]),BRASS)
		for x in [-23.,23.]:gem(c,p+Vector2(x,0),3.,LIGHT)
		c.draw_circle(p,8.,NIGHT,true,-1,true)
		gem(c,p,6.)

static func frame(c:Control)->void:
	var area:=Rect2(Vector2.ZERO,c.size)
	plate(c,area.grow(-2.),Color("#312c23"),Color("#10100e"),Color("#907143"),10.)
	c.draw_texture_rect(SLATE,area.grow(-4.),false,Color("#dcc69735"))
	var edge:=area.grow(-15.)
	plate(c,edge,Color("#1c1d19ba"),Color("#060806bd"),Color("#a3875c7a"),12.)
	filigree(c,9.)

# Low-contrast washes keep text legible against bright skies without boxing the scene in.
static func wash(c:CanvasItem,r:Rect2,right:=false)->void:
	var x:=r.position.x if not right else r.end.x
	var dx:=r.size.x*(-1 if right else 1)
	var y:=r.position.y
	var h:=r.end.y
	var p:=PackedVector2Array([Vector2(x,y),Vector2(x+dx*.6,y),Vector2(x+dx,y),Vector2(x+dx,h),Vector2(x+dx*.6,h),Vector2(x,h)])
	var fade:=Color("#15161200")
	c.draw_polygon(p,PackedColorArray([Color("#2b2c25ef"),Color("#27241eca"),fade,fade,Color("#13120fcb"),Color("#100f0df1")]))
	c.draw_line(Vector2(x,y),Vector2(x,h),BRASS,1.)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x,h),Vector2(x+dx*.82,h),Vector2(x,h-1.6)]),BRASS)

static func socket(c:CanvasItem,r:Rect2,edge:Color)->void:
	c.draw_rect(r,edge,false,1.)
	var p:=r.position
	var q:=r.end
	c.draw_polyline(PackedVector2Array([p+Vector2(0,8),p,p+Vector2(8,0)]),edge.lightened(.38),1.6,true)
	c.draw_polyline(PackedVector2Array([q-Vector2(0,8),q,q-Vector2(8,0)]),edge.lightened(.24),1.6,true)

static func meridian(c:CanvasItem,p:Vector2,half:float)->void:
	if half<40.:return
	for side:float in [-1.,1.]:
		var ray:=Vector2(side,0.)
		c.draw_line(p+ray*7.,p+ray*half,Color(BRASS,.58),1.,true)
		for i in 3:
			var q:=p+ray*(11.+i*8.)
			var v:=Vector2(0.,3.-i*.7)
			c.draw_colored_polygon(PackedVector2Array([q-v,q+ray*1.6,q+v,q-ray*1.6]),LIGHT if i==0 else BRASS)
		c.draw_line(p+ray*(half*.77),p+ray*half,Color(LIGHT,.65),1.,true)
	c.draw_circle(p,5.,INK,true,-1.,true)
	c.draw_arc(p,5.,0.,TAU,24,BRASS,1.,true)
	gem(c,p,3.8,FOAM)
