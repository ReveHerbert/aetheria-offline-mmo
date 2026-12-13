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

static func cornice(c:CanvasItem,box:Rect2)->void:
	c.draw_rect(box.grow(2.),Color("#030805d9"))
	wash(c,box,Color("#332e21ed"),Color("#0c1715f7"))
	c.draw_rect(box,Color("#947345"),false,1.)
	for side in [-1.,1.]:
		var origin:=box.get_center()+Vector2(side*box.size.x*.5,0.)
		var leaf:=PackedVector2Array([origin+Vector2(0,-19),origin+Vector2(side*9,-3),origin+Vector2(side*27,-10),origin+Vector2(side*16,6),origin+Vector2(side*8,6),origin+Vector2(0,20)])
		c.draw_colored_polygon(leaf,Color("#172422"))
		c.draw_polyline(leaf,Color("#b39968"),1.3,true)
		c.draw_circle(origin,5.3,GOLD,true,-1,true)
		c.draw_circle(origin,3.8,VERDIGRIS,true,-1,true)
		c.draw_circle(origin+Vector2(-1,-1),1.65,Color("#aeecda"),true,-1,true)
