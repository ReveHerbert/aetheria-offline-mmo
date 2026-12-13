extends RefCounted

# A common set of cast brass mouldings for the party and the duelling floor.
const Faces=preload("res://code/wizard_portraits.gd")
const GOLD:=Color("#cba86c")
const DARK:=Color("#080d0ded")
const VERDIGRIS:=Color("#175848")
const MANA:=Color("#2b6088")
const ENEMY:=Color("#823b32")
const PLUM:=Color("#614577")
const BRASS:="""<svg width="192" height="192" viewBox="0 0 96 96" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="a" x1="0" x2=".28" y1="0" y2="1"><stop stop-color="#fff3cd"/><stop offset=".25" stop-color="#b58a54"/><stop offset=".5" stop-color="#62492f"/><stop offset=".7" stop-color="#cba974"/><stop offset="1" stop-color="#514434"/></linearGradient>
<linearGradient id="b" x1="0" x2="1" y1="0" y2=".6"><stop stop-color="#362b22"/><stop offset=".47" stop-color="#eed9a2"/><stop offset="1" stop-color="#7c633e"/></linearGradient>
</defs>
<circle cx="48" cy="48" r="37" fill="none" stroke="#080f10" stroke-width="10"/>
<circle cx="48" cy="48" r="38" fill="none" stroke="url(#a)" stroke-width="6"/>
<circle cx="48" cy="48" r="38" fill="none" stroke="#463620" stroke-width="1.7"/>
<circle cx="48" cy="48" r="35.5" fill="none" stroke="#f3d9a1" stroke-width=".8"/>
@wings
<path d="M37 9L43 8L48 0L53 8L59 9L48 16Z M38 85L48 81L58 85L48 96Z" fill="url(#b)" stroke="#140f09" stroke-width="1.4"/>
<path d="M48 4L51 9L48 13L45 9ZM48 85L51 87L48 92L45 87Z" fill="#70cbb4"/>
</svg>"""
const LEAF:="""<path d="M25 14Q13 23 10 34Q7 32 5 26Q3 41 10 46Q3 46 0 42C4 70 13 59 21 78L23 73Q14 62 14 46Q15 25 25 14Z" fill="url(#a)" stroke="#19150e" stroke-width="1.6"/>
<path d="M5 48Q9 59 13 60M7 34Q10 41 11 42" stroke="#f7db9c" stroke-width="1.8" fill="none"/>"""
static var rim:Texture2D
static var oval:=PackedVector2Array()
static var crops:Array[PackedVector2Array]=[]

static func prepare()->void:
	if rim:return
	var svg:=BRASS.replace("@wings",LEAF+'<g transform="translate(96 0) scale(-1 1)">'+LEAF+'</g>')
	var im:=Image.new()
	if im.load_svg_from_string(svg)!=OK:return
	im.generate_mipmaps()
	rim=ImageTexture.create_from_image(im)
	for i in 48:oval.append(Vector2.from_angle(TAU*i/48.))
	for look in Faces.COUNT:
		var region:=Faces.region(look)
		var uv:=PackedVector2Array()
		for q in oval:uv.append((region.get_center()+q*region.size*Vector2(.47,.441))/Faces.ATLAS.get_size())
		crops.append(uv)

static func cameo(c:CanvasItem,point:Vector2,diam:float,look:int,alive:=true,lit:=false)->void:
	prepare()
	if not rim:return
	var tone:=Color.WHITE if alive else Color("767d76")
	var form:=Transform2D(0.,Vector2.ONE*diam*.386,0.,point)*oval
	c.draw_polygon(form,PackedColorArray([tone]),crops[clampi(look,0,Faces.COUNT-1)],Faces.ATLAS)
	c.draw_texture_rect(rim,Rect2(point-Vector2.ONE*diam*.5,Vector2.ONE*diam),false,Color.WHITE if lit else tone.darkened(.18))
	if lit:c.draw_arc(point,diam*.426,0,TAU,44,Color("#ffe3a2"),1.4,true)

static func wash(c:CanvasItem,box:Rect2,top:Color,low:Color)->void:
	var p:=box.position
	var q:=box.end
	c.draw_polygon(PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)]),PackedColorArray([top,top,low,low]))

static func rail(c:CanvasItem,r:Rect2,ratio:float,hue:Color)->void:
	c.draw_rect(r.grow(2.),DARK)
	c.draw_rect(r.grow(1.),Color("#766345"))
	c.draw_rect(r,Color("#121210"))
	var filled:=Rect2(r.position,Vector2(r.size.x*clampf(ratio,0.,1.),r.size.y))
	if filled.size.x<.15:return
	wash(c,filled,hue.lightened(.14),hue.darkened(.47))
	c.draw_line(filled.position,filled.position+Vector2(filled.size.x,0.),hue.lightened(.43),1.)

# The two metal brackets share one cached silhouette across all three bars.
# Positive X points towards the icons. Keep the outside within 29 design pixels.
const STONE:=preload("res://art/slate.webp")
const VOLUTE:="""<svg width="144" height="328" viewBox="0 0 36 82" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="ore" x1="0.2" y1="0" x2="0.7" y2="1">
 <stop stop-color="#f8dfa7"/><stop offset=".18" stop-color="#886847"/><stop offset=".29" stop-color="#ddbe86"/><stop offset=".53" stop-color="#3b372c"/><stop offset=".62" stop-color="#a38350"/><stop offset=".86" stop-color="#53412f"/><stop offset="1" stop-color="#c5a36d"/>
</linearGradient>
<radialGradient id="pearl" cx="0.34" cy="0.29" r=".65">
 <stop stop-color="#ffffdf"/><stop offset=".17" stop-color="#87dbc4"/><stop offset=".38" stop-color="#326458"/><stop offset=".85" stop-color="#08231e"/><stop offset="1" stop-color="#377568"/>
</radialGradient>
</defs>
<g stroke="#0a120e" stroke-width="1.5" stroke-linejoin="round" fill="url(#ore)">
<path d="M35 2C15 4 25 25 7 28Q15 31 16 28L8 38C2 45 4 55 15 57Q15 69 25 70L35 80 32 67Q24 56 33 49V32Q22 26 35 2"/>
<path d="M26 16Q12 21 9 10Q7 17 10 21L2 17C2 33 24 30 26 16Z"/>
<path d="M27 29C15 26 8 39 2 36Q5 43 12 41C7 50 12 54 18 53C15 61 24 64 29 59Q16 57 23 48L30 45Z"/>
<path d="M31 35C21 31 14 42 21 48C27 53 33 43 28 41C25 39 23 42 25 45C18 40 28 34 31 41C37 52 21 57 17 47C12 35 26 26 31 35Z"/>
<path d="M27 62Q20 68 10 59Q13 71 26 72L19 76Q30 79 32 66Z"/>
</g>
<path d="M32 6C27 13 30 22 17 27M5 22Q14 29 21 22M17 42C16 33 25 30 28 33M13 38Q17 32 19 32M19 54Q19 60 25 60M15 66Q20 70 26 69" stroke="#f3d9a8" stroke-opacity=".78" stroke-width=".92" fill="none"/>
<circle cx="25" cy="42" r="5.6" stroke="#211910" stroke-width="2.1" fill="url(#pearl)"/>
<circle cx="25" cy="42" r="5.95" stroke="url(#ore)" stroke-width="1.4" fill="none"/>
</svg>"""
static var _scroll:Texture2D

static func cornice(c:CanvasItem,box:Rect2)->void:
	if not _scroll:
		var mould:=Image.new()
		if mould.load_svg_from_string(VOLUTE)==OK:
			mould.generate_mipmaps()
			_scroll=ImageTexture.create_from_image(mould)
	c.draw_rect(box.grow(2.),DARK)
	c.draw_texture_rect_region(STONE,box,Rect2(0,0,box.size.x,box.size.y),Color("#8d826b"))
	wash(c,box,Color("#28362fc9"),Color("#0c110ff1"))
	c.draw_rect(box,Color("#886e49"),false,1.)
	c.draw_rect(box.grow(-2.2),Color("#1a1711"),false,2.)
	var width:=box.size.x
	c.draw_line(box.position+Vector2(4,2),box.position+Vector2(width-4,2),Color("#e4c28a98"),1.)
	if _scroll:
		var y:=box.position.y-1.
		var size:=Vector2(34.,box.size.y+2.)
		c.draw_texture_rect(_scroll,Rect2(Vector2(box.position.x-29.,y),size),false)
		c.draw_texture_rect(_scroll,Rect2(Vector2(box.end.x-5.,y),Vector2(-size.x,size.y)),false)

# A feathered scrim behind the text keeps it legible against spell flashes.
# No control or hit area is added to the world.
static func inscription(c:CanvasItem,box:Rect2)->void:
	var ink:=Color("#070e0ef0")
	var clear:=Color(ink,0.)
	var span:=minf(84.,box.size.x*.2)
	var inner:=box.grow_individual(-span,0.,-span,0.)
	wash(c,inner,ink,Color("#0b110ece"))
	for side in [-1.,1.]:
		var p:=Vector2(inner.position.x if side<0. else inner.end.x,inner.position.y)
		var offset:=Vector2(side*span,0.)
		var h:=Vector2(0.,inner.size.y)
		c.draw_polygon(PackedVector2Array([p,p+offset,p+offset+h,p+h]),PackedColorArray([ink,clear,clear,Color("#0b110ece")]))
		var mark:=p+h*.56
		c.draw_line(mark,mark+offset*.60,Color("#a8905d"),1.)
		c.draw_line(mark+Vector2.DOWN*3.,mark+offset*.35+Vector2.DOWN*3.,Color("#766540"),1.)
		c.draw_circle(mark+offset*.66,1.7,GOLD,true,-1,true)
