extends RefCounted

# Small paintings in a common 100-unit space. Rasterize each only once.
const SIZE := 112
const SWATCH := [
	["092e2e","17895b","85ec65","efffb4"],
	["0b295b","168ccc","71efff","f6ffff"],
	["23165a","5258ed","92bfff","fcf7ff"],
	["25155e","8749df","77c8ff","fff5dc"],
	["043450","008f99","5cffe2","f0ffde"],
	["142364","1174ff","72eaff","fff9ca"],
	["152e50","457b9a","c4ebee","fff3c9"],
	["083536","15975a","77e980","e5ffc5"],
	["522237","d67625","ffcf60","fff9c1"],
	["103254","229e98","86f7d8","eefff6"],
	["371659","9845d8","ff8fca","fff2ed"],
	["0d255a","216bda","69dfff","fafffc"],
	["123850","309cab","92fff7","fffeea"],
	["40213f","ad3741","fd8067","fff2c0"],
	["112353","217fb6","8deaff","f4ffff"],
	["0b322e","278751","a5ee74","ffefae"],
	["211448","6e3fc7","dd9dff","fff5bc"],
	["092431","008d82","6affcb","faffdd"],
	["1a1037","682eb2","ee96ff","ffefbd"]
]
const HEADER := """<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 100 100">
<defs>
<radialGradient id="depth" cx=".49" cy=".43" r=".72"><stop stop-color="#MID"/><stop offset=".54" stop-color="#INK"/><stop offset="1" stop-color="#030715"/></radialGradient>
<radialGradient id="fog"><stop stop-color="#LIT" stop-opacity=".85"/><stop offset=".33" stop-color="#MID" stop-opacity=".6"/><stop offset="1" stop-color="#MID" stop-opacity="0"/></radialGradient>
<radialGradient id="iris" cx=".36" cy=".27" r=".77"><stop stop-color="#ICE"/><stop offset=".21" stop-color="#LIT"/><stop offset=".54" stop-color="#MID"/><stop offset=".82" stop-color="#INK"/><stop offset="1" stop-color="#LIT"/></radialGradient>
<linearGradient id="crest" x1="0" y1="0" x2=".28" y2="1"><stop stop-color="#ICE"/><stop offset=".23" stop-color="#LIT"/><stop offset=".61" stop-color="#MID"/><stop offset=".88" stop-color="#INK"/><stop offset="1" stop-color="#LIT"/></linearGradient>
<linearGradient id="shine" x1=".85" y1="0" x2=".15" y2="1"><stop stop-color="#ICE"/><stop offset=".38" stop-color="#ICE"/><stop offset=".74" stop-color="#LIT"/><stop offset="1" stop-color="#MID"/></linearGradient>
<linearGradient id="metal" x1=".18" y1="0" x2=".71" y2="1"><stop stop-color="#90502e"/><stop offset=".19" stop-color="#ffebae"/><stop offset=".44" stop-color="#bf713a"/><stop offset=".67" stop-color="#ffe2a2"/><stop offset="1" stop-color="#7f412a"/></linearGradient>
<linearGradient id="silver" x1="0" y1=".15" x2="1" y2=".75"><stop stop-color="#42657a"/><stop offset=".24" stop-color="#f8ffff"/><stop offset=".61" stop-color="#6491ac"/><stop offset=".92" stop-color="#dffffe"/><stop offset="1" stop-color="#5a7584"/></linearGradient>
</defs><rect width="100" height="100" fill="url(#depth)"/>
<g stroke-linecap="round" stroke-linejoin="round">
"""
const G := "url(#crest)"
const H := "url(#shine)"
const M := "url(#metal)"
const S := "url(#silver)"
const O := "url(#iris)"
const L := "#LIT"
const W := "#ICE"
const D := "#061327"
const I := "#INK"
const B := "#MID"
const N := "none"
static var _cache := {}

# Cast bronze, worn on the top edge, with a bright third point on the
# crown only for an available combo. A single cached draw per socket.
static var _bezels:={}
const FRAME := """<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160" viewBox="0 0 100 100">
<defs>
<linearGradient id="gold" x2="0.43" y2="1">
 <stop stop-color="#fff5c3"/><stop offset=".18" stop-color="#ba925a"/><stop offset=".47" stop-color="#59412e"/>
 <stop offset=".65" stop-color="#a38350"/><stop offset=".85" stop-color="#efd092"/><stop offset="1" stop-color="#53412e"/>
</linearGradient>
<linearGradient id="slate" x2=".28" y2="1"><stop stop-color="#486867"/><stop offset=".44" stop-color="#102529"/><stop offset="1" stop-color="#030e14"/></linearGradient>
</defs>
<path fill="none" stroke="#041014" stroke-width="8" d="M12 4H88L96 12V88L88 96H12L4 88V12Z"/>
<path fill="none" stroke="url(#gold)" stroke-width="3.6" d="M11 3H89L97 11V89L89 97H11L3 89V11Z"/>
<path fill="none" stroke="url(#slate)" stroke-width="3" d="M14 6H86L94 14V86L86 94H14L6 86V14Z"/>
<path fill="none" stroke="#fff4c4" opacity=".58" stroke-width="1" d="M8 62V15L15 8H82"/>
@corners
@signal
</svg>"""
const CAP := """<path d="M1 22L1 4L4 1H24L14 6L6 14Z" fill="url(#gold)" stroke="#21180e" stroke-width="1.25"/><path d="M7 3L11 7L7 11L3 7Z" fill="#163a3a"/><circle cx="6.8" cy="6.3" r="1.7" fill="#ffe6aa"/>"""
const CROWN := """<path d="M5 32L8 9L34 7L50 1L66 7L92 9L95 32 M5 68L8 91L34 93L50 99L66 93L92 91L95 68" fill="none" stroke="#ffb143" stroke-width="8"/><path d="M6 38L9 10L32 8L50 3L68 8L91 10L94 38 M6 62L9 90L32 92L50 97L68 92L91 90L94 62" fill="none" stroke="#fff9cd" stroke-width="3.5"/><path d="M34 4H66L55 10L50 21L45 10Z" fill="#ffda77" stroke="#55381c" stroke-width="1.3"/><path d="M50 4L54 9L50 16L46 9Z" fill="#fffdf3"/>"""

static func bezel(c:CanvasItem,r:Rect2,hover:bool,dim:bool,combo:=false)->void:
	if not _bezels.has(combo):
		var corners:=""
		for i in 4:corners+='<g transform="rotate(%d,50,50)">'%(i*90)+CAP+'</g>'
		var pixels:=Image.new()
		var markup:=FRAME.replace("@corners",corners).replace("@signal",CROWN if combo else "")
		if pixels.load_svg_from_string(markup)!=OK:return
		pixels.generate_mipmaps()
		_bezels[combo]=ImageTexture.create_from_image(pixels)
	var tone:=Color.WHITE if not dim or hover or combo else Color("#8d999e")
	c.draw_texture_rect(_bezels[combo],r,false,tone)
	if hover:c.draw_rect(r.grow(-1.),Color("#bcf8ec"),false,1.5)

# The painting sinks into the fixed socket, then settles without a bounce.
# Leave the radial timer, combo crown, key label and hit area stationary.
static func press_depth(age:float)->float:
	if age>=.29 or age<=0.:return 0.
	return smoothstep(0.,.052,age)*(1.-smoothstep(.052,.29,age))

static func pressed_face(box:Rect2,depth:float)->Rect2:
	if depth<=0.:return box
	var inset:=minf(1.7,box.size.x*.031)*depth
	var face:=box.grow(-inset)
	face.position.y+=inset*.46
	return face

static func pearl(c:CanvasItem,box:Rect2,depth:float)->void:
	if depth<=0.:return
	var rim:=box.grow(-3.)
	var half:=Vector2(rim.size.x*.35,0.)
	var center:=Vector2(rim.get_center().x,rim.end.y)
	c.draw_line(center-half,center+half,Color(.42,.85,.85,.19*depth),3.,true)
	c.draw_line(center-half*.82,center+half*.82,Color(.91,1.,.96,.79*depth),1.25,true)

# The clear sector sweeps clockwise from noon. The same remaining-time
# fraction drives the quay, expedition and duel bars.
static func recharge(c:CanvasItem,box:Rect2,left:float)->void:
	var f:=clampf(left,0.,1.)
	if f<=.003:return
	var shade:=Color("#030b14c2")
	if f>.998:
		c.draw_rect(box,shade)
		return
	var angle:=TAU*f
	var center:=box.get_center()
	var half:=box.size*.5
	var points:=PackedVector2Array([center,center+Vector2.UP*half.y])
	for corner in 4:
		var a:=PI*.25+PI*.5*corner
		if a>=angle:break
		points.append(center+Vector2(-1. if corner in [0,1] else 1.,-1. if corner in [0,3] else 1.)*half)
	var v:=Vector2(-sin(angle),-cos(angle))
	var edge:=center+v*half/maxf(absf(v.x),absf(v.y))
	points.append(edge)
	c.draw_colored_polygon(points,shade)
	c.draw_line(center,edge,Color("#ffe6b7b2"),1.15,true)

# Pages carry four schools or five specializations. Keep 112 px of each 120 px cell so
# neighboring colors stay out of the beveled edge at every HUD scale.
const PAGES := ["res://art/grimoire_elements.png", "res://art/grimoire_tides.png", "res://art/grimoire_menders.png", "res://art/grimoire_aspects.png"]
static var _pages := {}

static func _illumination(family:int,slot:int)->Texture2D:
	if family<0 or family in [12,13] or family>18 or slot<1 or slot>5:return null
	var page:=3 if family>=14 else (family >> 2)
	if not _pages.has(page):
		_pages[page]=load(PAGES[page]) if ResourceLoader.exists(PAGES[page]) else null
	var sheet:=_pages[page] as Texture2D
	if not sheet:return null
	var tile:=sheet.get_size()/Vector2(5.,5. if page==3 else 4.)
	var stamp:=AtlasTexture.new()
	stamp.atlas=sheet
	stamp.region=Rect2(tile*Vector2(slot-1,family-14 if page==3 else family%4),tile).grow(-roundf(tile.x/30.))
	stamp.filter_clip=true
	return stamp

static func icon(school:int,slot:int,path:int=0,aspect:int=0) -> Texture2D:
	var family := _family(school,slot,path,aspect)
	var key := family*8 + clampi(slot,1,7)
	if not _cache.has(key):
		var tile:=_illumination(family,clampi(slot,1,7))
		if tile:_cache[key]=tile
		else:
			var pixels := _paint(family,clampi(slot,1,7))
			pixels.generate_mipmaps()
			_cache[key] = ImageTexture.create_from_image(pixels)
	return _cache[key]

static func _family(school:int,slot:int,path:int,aspect:int=0) -> int:
	if slot>=6:return 12 if slot==6 else 13
	if slot>=1 and aspect in [1,2,3,4,5]:return 13+aspect
	return clampi(school,0,6)+(clampi(path,0,5) if school==6 else 0)

static func _p(path:String,fill:=G,edge:=D,w:=1.6)->String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>'%[path,fill,edge,w]

static func _c(x:float,y:float,r:float,fill:=O,edge:=N,w:=1.)->String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="%s"/>'%[x,y,r,fill,edge,w]

static func _at(art:String,x:float,y:float,k:=1.,a:=.0,mirror:=false)->String:
	return '<g transform="translate(%s %s) rotate(%s) scale(%s %s)">%s</g>'%[x,y,a,-k if mirror else k,k,art]

static func _glow(x:float,y:float,r:float)->String:
	return _c(x,y,r,"url(#fog)")

static func _ray(path:String,w:=2.5)->String:
	return _p(path,N,I,w+4.)+_p(path,N,L,w+2.)+_p(path,N,W,w)

static func _star(x:float,y:float,k:float,a:=.0)->String:
	return _glow(x,y,k*2.)+_at(_p("M0 -15 Q1 -2 12 0 Q1 2 0 15 Q-1 2 -12 0 Q-1 -2 0 -15",W,N),x,y,k/15.,a)

static func _sun(x:float,y:float,r:float,n:=12)->String:
	var s:=_glow(x,y,3.*r)
	for i in n:
		s+=_at(_p("M-3 -10L0 -22L3 -10Z",H,N),x,y,r*.1,360.*i/n)
	return s+_c(x,y,r,W,M,2.4)+_c(x,y,r*.69,"#ffe99a")

static func _gem(x:float,y:float,k:float,a:=.0)->String:
	var s:=_p("M0 -31L10 -3L6 15L0 22L-7 12L-9 -6Z",G,L,1.)
	s+=_p("M0 -30L2 1L-7 12L-9 -6Z",H,N)+_p("M0 -27L10 -3L2 1Z",B,N)+_p("M2 1L6 15L0 22Z",L,N)
	s+=_p("M0 -29L2 1L-5 11M-8 -6L2 1L9 -3",N,W,1.3)
	return _at(s,x,y,k,a)

static func _leaf(x:float,y:float,k:float,a:float,pink:=false)->String:
	var s:=_p("M0 1C-20 -13 -3 -20 0 -37C6 -23 20 -13 0 1Z",G,D,1.9)
	s+=_p("M0 -1Q3 -15 0 -34Q-18 -9 0 -1",H,N)
	s+=_p("M0 0L1 -23M1 -10L7 -17M0 -15L-4 -21",N,W,1.1)
	if pink:s=s.replace(H,"#fff1c1")
	return _at(s,x,y,k,a)

static func _bloom(x:float,y:float,k:float)->String:
	var s:=""
	for i in 7:s+=_leaf(0,0,.89,i*360./7.)
	for i in 5:s+=_leaf(0,0,.53,i*72.+20.,true)
	return _at(s+_c(0,0,7.,"#fcbd51",I,2.)+_star(0,0,9.),x,y,k)

static func _rose(x:float,y:float,k:float)->String:
	var s:=_c(0,0,27,I)
	for i in 5:
		s+=_at(_p("M-12 -6C-18 -9 -32 -25 -21 -30Q-3 -38 16 -18Q-1 -23 -12 -6",G,I,1.3),0,0,1.,i*72.)
	for i in 4:
		s+=_at(_p("M-14 -7C-11 -22 5 -25 16 -12Q-2 -15 -3 0Z",H,I,1.4),0,0,1.,i*90.+21.)
	return _at(s+_p("M-6 2Q-8 -10 3 -8Q12 -6 5 4Q6 -4 -1 -3Z",W,N),x,y,k)

static func _wing(x:float,y:float,k:float,angle:=.0,mirror:=false)->String:
	var s:=""
	for i in 5:
		s+=_at(_p("M0 0C0 -24 27 -12 42 -35Q37 -12 21 -10L26 -11Q16 0 0 0",H,I,1.8),0,i*3.,1.-i*.11,i*19.)
	return _at(s,x,y,k,angle,mirror)

static func _bolt(x:float,y:float,k:float,a:=.0)->String:
	return _at(_p("M15 -38L-21 5L-3 3L-16 38L22 -8L4 -5Z",H,B,4.)+_p("M14 -35L-11 0L3 -2L-15 36L22 -8L4 -5Z",W,N),x,y,k,a)

static func _wave(x:float,y:float,k:float,a:=.0,mirror:=false)->String:
	var s:=_p("M-47 21C-16 17 -38 -24 9 -34Q35 -38 40 -9C17 -28 0 9 44 14Q16 40 -47 21Z",G,I,2.)
	s+=_p("M-38 17C-14 3 -23 -25 9 -34Q35 -38 40 -9L32 -16L33 -10Q23 -19 20 -9L14 -13L12 -7Q11 -24 23 -26Q-1 -30 -12 1Z",H,N)
	s+=_p("M-30 20C-4 18 -18 -12 7 -19Q-8 -3 8 9M-14 22Q14 13 25 21M-4 -4Q-4 19 39 15",N,L,2.)
	s+=_p("M-30 8C-23 -17 1 -49 29 -29M-3 19Q20 11 39 16",N,W,1.7)
	for p in [[-24,-20,3],[-13,-31,2],[5,-41,2],[41,-20,2],[-39,1,2]]:
		s+=_c(p[0],p[1],p[2],W)
	return _at(s,x,y,k,a,mirror)

static func _pearl(x:float,y:float,r:float)->String:
	return _glow(x,y,r*1.7)+_c(x,y,r,O,W,1.65)+_c(x-r*.32,y-r*.39,r*.24,W)+_c(x+r*.36,y+r*.48,r*.1,L)

static func _seed(x:float,y:float,k:float,a:=0.)->String:
	return _at(_p("M0 -27C-3 -15 -19 0 -15 11C-9 31 16 21 16 6Q15 -4 0 -27Z",G,L,1.6)+_p("M-10 9Q-14 5 -2 -13Q-7 5 -2 12Q-7 15 -10 9",W,N),x,y,k,a)

static func _paint(f:int,slot:int)->Image:
	var art:=HEADER
	var rng:=RandomNumberGenerator.new()
	rng.seed=121+f*113+slot*373
	# Restricted stippling, sweeps of light and a recessed field behind the emblem.
	art+='<g opacity=".32">'
	for i in 7:
		var y:=rng.randi_range(0,127)
		art+=_p("M-6 %dQ49 %d 102 %dL64 %dQ10 %d -6 %d"%[y,y-7,y-59,y-18,y+4,y],G,N)
	art+='</g>'
	for i in 29:
		var x:=rng.randi_range(0,100)
		var y:=rng.randi_range(0,100)
		art+=_c(x,y,rng.randf_range(.27,1.05),[B,L,"#d7ad64",I][i%4])
	if slot==5:
		art+=_c(50,50,43,N,"#c49152",1.3)+_c(50,50,39,N,L,.7)
		for i in 16:art+=_at(_p("M0 -48L3 -43L0 -38L-3 -43Z",M,N),50,50,1.,i*22.5)
	match f:
		0:art+=_nature(slot)
		1:art+=_frost(slot)
		2:art+=_storm(slot)
		3:art+=_arcane(slot)
		4:art+=_water(slot)
		5:art+=_flame(slot)
		12,13:art+=_utility(slot)
		14:art+=_rimewing(slot)
		15:art+=_grovekeeper(slot)
		16:art+=_astralist(slot)
		17:art+=_souls(slot)
		18:art+=_silk(slot)
		_:art+=_healing(f-6,slot)
	art+='</g></svg>'
	var palette:Array=SWATCH[f]
	art=art.replace("#INK","#"+palette[0]).replace("#MID","#"+palette[1]).replace("#LIT","#"+palette[2]).replace("#ICE","#"+palette[3])
	var image:=Image.new()
	var result:=image.load_svg_from_string(art,1.)
	if result!=OK:push_error("Spell illustration failed %d/%d"%[f,slot])
	return image

static func _nature(slot:int)->String:
	var thorn:=_p("M-9 24Q-2 2 -7 -12L-16 -23L-5 -19L4 -39L4 -12L14 -19L6 -6L-2 23Z",G,L,1.3)
	match slot:
		1:return _at(thorn,49,56,1.29,37.)+_leaf(37,71,.94,-31)+_leaf(38,70,1.2,75)+_star(70,16,10)
		2:
			var s:=_c(50,50,24,O,D,4.)
			for i in 5:s+=_at(_at(thorn,27,6,.86,22.),50,50,1.,i*72.)
			return s+_p("M32 29Q58 75 82 66M19 48Q40 52 62 81",N,H,4.)
		3:
			var s:=""
			for i in 5:s+=_at(thorn,14+18*i,54+absi(2-i)*6,1.2-absf(i-2)*.14,-17.+i*9.)
			return s+_ray("M5 67L36 71L44 64L61 70L93 62",2.)
		4:return _p("M8 74C5 7 76 2 69 44C64 62 32 63 44 38Q21 39 21 78Z",G,L)+_at(thorn,65,57,1.26,45)+_leaf(45,76,.94,109)+_leaf(40,74,.81,-68)+_star(51,41,12)
		_:return _tree()

static func _tree()->String:
	var s:=_p("M17 85Q50 68 41 51L19 39L39 42L24 25L47 36L50 12L55 36L72 23L60 43L84 35L58 53Q46 66 84 86L56 80L50 92L42 78Z",H,D,2.)
	for i in 7:s+=_leaf(50+22*sin(i*.5-1.5),39-14*cos(i*.5-1.5),.64,55.*(i-3)/2.)
	return s+_p("M25 78Q45 73 47 53L38 44M44 76L51 53L56 67L71 78M50 54L62 40",N,I,2.4)+_star(50,40,9)

static func _flake(x:float,y:float,k:float)->String:
	var s:=""
	for i in 6:s+=_at(_p("M0 0L0 -39M-9 -29L0 -20L9 -29M-9 -5L0 -11L9 -5",N,W,4.),0,0,1.,i*60.)
	return _at(s+_c(0,0,8,O,L,2.),x,y,k)

static func _frost(slot:int)->String:
	match slot:
		1:return _p("M3 62L59 29M32 96L69 48",N,L,2.)+_gem(45,55,1.6,45.)+_star(76,22,10)
		2:return _c(50,50,31,I,L,2.)+_flake(50,50,1.1)
		3:return _gem(24,56,1.,-51)+_gem(72,34,.91,38)+_gem(68,73,.75,131)+_gem(39,23,.66,-25)+_ray("M69 4L43 47L56 43L24 96",4.)+_star(48,49,24)
		4:return _shield(6)
		_:
			var s:=_c(53,34,21,W)+_c(61,27,19,I)
			for i in 5:s+=_gem(19+16*i,62+6*(i%2),1.01-.44*sin(PI*i*.25),-17.+i*9)
			return s+_star(65,24,12)

static func _storm(slot:int)->String:
	match slot:
		1:return _p("M8 68L40 23L32 46M88 25L66 59L76 54",N,L,2.)+_bolt(50,50,1.12,12.)+_star(54,44,13.)
		2:return _c(50,50,34,N,L,3.)+_c(50,50,24,O,W,2.)+_p("M1 38L38 43L22 15L49 37L69 18L62 40L98 31L68 52L91 63L63 60L50 90L38 61L4 73L32 51Z",H,I,2.)+_star(49,46,16)
		3:return _p("M10 78Q50 53 89 78Q50 96 10 78ZM19 70L10 54L39 70L42 38L59 66L89 46L73 72",G,L,2.)+_bolt(51,44,.95,-16)+_star(47,72,22)
		4:return _ray("M53 4L44 36L55 33L33 66L16 61L8 85M46 43L71 39L67 59L92 80M56 47L47 62L58 68L42 97",3.9)+_star(48,42,19)
		_:return _p("M10 47Q4 35 23 30Q25 12 48 20Q62 9 73 32Q93 30 88 47Q71 57 10 47",G,L,2.)+_bolt(31,59,.55,6.)+_bolt(49,58,.93,6.)+_bolt(73,56,.5,6.)

static func _arcane(slot:int)->String:
	match slot:
		1:return _p("M2 91L48 35L72 29L70 48L22 95L45 64Z",G,N)+_ray("M12 86L65 34",2.)+_star(63,36,37)+_star(63,36,19,45)+_star(27,31,9)
		2:return _gem(50,51,1.4)+_p("M7 36Q53 73 91 35M6 57Q45 21 93 66",N,I,11.)+_p("M7 36Q53 73 91 35M6 57Q45 21 93 66",N,S,6.)+_flake(50,50,.51)
		3:return _p("M9 10L45 37L32 3L74 43Q99 73 72 85Q40 94 32 62L5 35L27 43Z",G,L)+_ray("M10 13L50 60M55 12L84 43",2.)+_c(59,63,22,O,W,2.)+_star(59,62,24,24.)
		4:
			var s:=_ray("M12 64L29 37L48 65L56 42L84 23M45 62L72 54L84 78",3.3)
			for p in [[15,63],[29,34],[49,64],[83,22],[82,77]]:s+=_pearl(p[0],p[1],8)
			return s
		_:
			var s:=_p("M7 85L26 60L6 64L30 44L10 38L37 29L20 9L55 24L76 13L67 31L74 42L93 53L85 65L64 63L49 54L54 66L78 77L66 82L42 69L32 90Z",G,L,2.)
			s+=_p("M8 65L43 40L28 73L48 57L31 89M81 59L77 66L72 59M68 57L65 64L59 56",I,N)
			s+=_p("M30 37L55 29L28 15M44 40L64 38L78 52L57 43Z",H,N)
			s+=_p("M15 38L34 31L19 12L55 29L33 26L39 35ZM52 29L74 17L64 32Z",M,I,1.)
			s+=_p("M89 54L80 54L84 51ZM45 43L65 42L58 53ZM41 64L51 73L37 70L47 79L31 74Z",D,N)
			return s+_p("M50 45L63 44L58 49Z",W,N)+_p("M57 44L59 44L58 49Z",D,N)

static func _water(slot:int)->String:
	match slot:
		1:return _p("M8 53C5 11 89 7 90 44C96 78 35 97 24 65C17 43 61 24 71 48Q74 66 48 64Q66 54 51 49C13 65 96 77 83 41C75 17 20 30 8 53Z",H,I)+_ray("M8 61Q26 99 72 79",2.)+_star(50,53,9)
		2:return _c(50,51,34,O,L,3.)+_seed(50,46,1.)+_p("M10 52Q36 88 90 44Q68 97 10 52",H,N)
		3:return _wave(49,57,1.08,-7.)
		4:return _shield(7)
		_:return _wave(49,41,.93)+_wave(49,63,.97,0.,true)+_star(46,27,17)

static func _fire(x:float,y:float,k:float,a:=.0)->String:
	var s:=_p("M2 -41C21 -24 6 -16 19 -9L27 -23C44 8 28 37 2 38C-33 41 -41 1 -21 -16L-17 -2C-6 -15 -19 -19 2 -41",G,L,1.8)
	s+=_p("M-8 -12C-14 3 -30 24 -9 31Q-15 18 2 0L0 -21Q35 15 13 30L15 14L0 34Q-24 34 -8 -12",H,N)
	return _at(s+_star(1,14,13.),x,y,k,a)

static func _flame(slot:int)->String:
	match slot:
		1:return _fire(50,52,.99,21.)
		2:return _fire(50,51,.88)+_ray("M4 57L95 45",2.)+_star(49,51,33,8.)
		3:
			var s:=""
			for i in 8:s+=_at(_p("M0 -11L-6 -25L8 -45L4 -22L11 -26Z",H,N),50,50,1.,45.*i)
			return s+_c(50,50,16,O,L,2.)+_star(50,50,25)
		4:return _fire(25,60,.55,16.)+_fire(79,60,.5,28.)+_fire(52,42,.86,25.)+_p("M6 83Q58 53 94 84Q49 70 6 83",H,N)
		_:
			var s:=""
			for i in 10:s+=_at(_p("M-6 -16Q-19 -34 9 -41Q-5 -31 5 -19Z",H,I),50,50,1.,i*36.)
			return s+_c(50,50,22,O,L,3.)+_star(50,50,22.,27.)

static func _utility(slot:int)->String:
	if slot==6:
		return _p("M2 34L43 30L54 49L19 70L37 49ZM16 81L62 46L53 17L94 43L65 71L68 55Z",H,I)+_ray("M4 50L26 48M31 21L50 19M17 90L59 76",2.)+_star(78,42,13.)
	return _p("M35 10H65V26H58L60 35C98 56 79 90 50 90C20 90 2 57 40 35L42 26H35Z",O,W,3.)+_p("M35 14H65V27H35ZM27 41L42 29H58L73 41L55 37L50 45L45 37Z",M)+_p("M29 52Q50 44 73 54Q82 80 50 85Q21 79 29 52",G,N)+_p("M45 50H55V58H64V68H55V77H45V68H36V58H45Z",W,N)+_star(27,52,10)

static func _shield(kind:int)->String:
	var rim:=M if kind in [1,2,4,7] else S
	var shape:="M50 7Q63 20 85 19Q86 73 50 93Q14 73 15 19Q36 20 50 7Z"
	if kind==1:shape="M50 5L61 17L85 11L80 34L91 30L80 61L72 58L70 78L50 93L29 78L26 58L20 62L10 30L19 34L15 12L37 17Z"
	if kind==2:shape="M50 5L82 26L84 54L73 77L50 92L26 77L16 54L18 26Z"
	if kind==3:shape="M50 8Q79 28 92 14Q77 73 50 93Q22 73 8 14Q23 29 50 8Z"
	if kind==4:shape="M50 6L65 19Q93 10 84 41Q91 75 50 92Q8 74 16 41Q7 11 35 19Z"
	if kind==5:shape="M50 7Q70 19 89 26C82 44 87 70 50 93C13 70 18 42 11 26Q30 19 50 7Z"
	if kind==6:shape="M49 5L64 24L86 16L79 59L50 94L20 59L14 17L36 24Z"
	var s:=_p(shape,O,rim,5.)+_p(shape,N,L,1.)
	match kind:
		0:s+=_wing(52,57,.83,8.)+_wing(48,57,.83,-8.,true)+_sun(50,43,11)+_p("M28 55L50 62L72 55L50 80Z",S,D)
		1:
			s+=_p("M30 33L44 46L49 26L56 52L71 32L58 64L53 79L46 73L39 49Z",M,D)
			for i in 3:s+=_leaf(47,73-i*12,.62,-58.+8*i)+_leaf(53,73-i*12,.62,58.-8*i)
			s+=_leaf(50,50,.87,0.)
		2:s+=_p("M28 70V42Q28 27 50 16Q72 27 72 42V70L65 73V43Q63 31 50 26Q36 33 35 43V73Z",M,D)+_sun(50,47,10)+_star(50,64,16.)
		3:s+=_p("M12 30C44 69 77 30 88 34Q48 97 6 55Q29 68 52 54Q19 61 12 30",H,I)+_ray("M8 41Q39 83 92 28",2.)+_star(49,39,20.)
		4:s+=_leaf(50,78,.68,-54.)+_leaf(50,78,.68,54.)+_rose(50,45,.8)
		5:s+=_pearl(53,38,16.)+_wave(49,63,.68,6.)
		6:s+=_gem(34,46,.8,-26)+_gem(66,46,.8,26)+_gem(50,51,1.1)+_flake(50,49,.55)
		7:s+=_seed(50,42,.96)+_p("M25 51Q35 67 80 38Q55 94 25 51",H,I)+_star(50,42,13.)
	return s

static func _healing(path:int,slot:int)->String:
	if slot==4:return _shield(path)
	match path:
		0:
			match slot:
				1:return _p("M9 85L50 22L83 14L74 43Z",H,N)+_ray("M11 89L68 30",3.)+_sun(64,32,14.)
				2:return _p("M13 85C0 44 70 70 67 8C92 53 24 55 35 89L25 74Z",S,L)+_ray("M44 94C43 49 90 76 87 14",2.)+_star(45,52,24.)
				3:return _bloom(50,50,1.3)+_star(50,50,16.,34.)
				_:return _sun(50,37,17.)+_wing(50,75,.93,-15.)+_wing(50,75,.93,15.,true)+_star(50,62,15.)
		1:
			match slot:
				1:return _ray("M9 88L72 29",3.)+_leaf(62,40,.88,46.)+_leaf(37,60,.93,-13)+_leaf(32,66,1.19,83.)+_star(63,36,19.)
				2:return _ray("M14 78C82 107 89 36 50 49C10 63 26 -6 83 19",4.)+_leaf(62,70,.85,12.)+_leaf(50,47,.79,-66.)+_star(17,78,11.)
				3:return _at(_tree(),-7,17,.67)+_at(_tree(),44,17,.67)+_at(_tree(),11,13,.83)
				_:return _p("M48 13L23 38L34 37L15 57L31 54L9 79L44 70L50 89L56 70L91 79L69 54L85 57L66 37L77 38Z",G,L)+_ray("M50 18V82M32 43L50 55L67 41M27 58L50 69L74 56",2.)+_star(50,21,19.)
		2:
			match slot:
				1:return _sun(35,65,13)+_p("M9 91L50 40L42 34L66 30L89 9L70 52L61 48Z",H,M,2.4)+_star(77,20,16.)
				2:return _c(50,48,31,O,M,3.)+_p("M50 90L41 49L20 38L43 34L50 9L57 34L80 38L59 49Z",H,M,2.)+_star(50,40,24.)
				3:return _c(50,19,10,N,M,6.)+_c(50,76,11,W,M,3.)+_p("M14 68C32 65 15 21 50 22C85 20 69 62 86 68L83 77Q53 68 17 77Z",M,D)+_p("M22 64Q49 57 77 65M33 53Q31 34 44 29",N,W,3.)+_star(59,38,15.)
				_:return _wing(50,57,1.02,-7.)+_wing(50,57,1.02,7.,true)+_sun(50,27,9.)+_p("M50 34L68 83L50 74L32 83Z",H,M)+_star(50,46,15.)
		3:
			match slot:
				1:return _ray("M11 71C81 83 54 7 82 22Q99 41 75 66",2.)+_p("M8 93L65 18Q82 5 87 17Q90 26 70 37Z",S,L)+_p("M68 29L80 18",N,I,5.)+_star(42,53,14.)
				2:return _ray("M49 48C12 -17 -11 97 40 56C105 -4 101 93 66 66L49 48",4.)+_star(18,47,18.)+_star(81,47,17.)+_p("M29 76L69 23",N,M,3.)
				3:return _p("M4 35Q31 53 52 26C80 1 101 52 68 45C90 32 73 22 61 35Q31 73 4 35M94 61Q60 47 45 74C18 99 -3 47 32 54C9 68 27 77 38 63Q63 27 94 61",H,N)+_star(52,49,20.)
				_:return _ray("M10 58Q23 34 36 45Q50 12 69 43Q84 39 92 58M12 71Q38 55 48 69T90 66",3.)+_star(51,46,35.)+_star(51,46,22.,45.)+_star(29,70,10.)
		4:
			match slot:
				1:return _sun(65,32,15)+_seed(43,56,1.07,38)+_leaf(21,83,.92,74.)+_star(66,31,16.)
				2:return _p("M49 94Q44 64 58 45",N,M,6.)+_leaf(49,76,.93,-59.,true)+_leaf(48,84,1.,56.,true)+_leaf(50,50,.93,-31.,true)+_leaf(47,53,1.06,29.,true)+_leaf(51,52,1.17,0.,true)+_star(50,39,16.)
				3:return _bloom(24,62,.63)+_bloom(69,70,.74)+_bloom(54,32,.87)
				_:
					var s:=""
					for i in 10:s+=_leaf(50,50,1.18,36.*i)
					return s+_rose(50,50,.92)+_star(50,50,8.)
		5:
			match slot:
				1:return _p("M4 83Q37 25 70 32L70 48Q24 62 4 83",H,I)+_pearl(66,33,22.)+_pearl(35,65,11.)+_pearl(21,82,5.)
				2:return _wave(50,65,.93)+_seed(56,30,.81)+_ray("M28 44L28 21M19 30L28 20L37 30",2.)
				3:return _wave(48,64,.85)+_pearl(31,35,16)+_pearl(58,21,10)+_pearl(77,37,8)+_star(29,33,12.)
				_:return _wave(35,59,.76,-27.)+_wave(65,59,.76,27.,true)+_pearl(50,37,16.)+_star(50,37,24.)
	return ""

# Rimewing. Silhouettes echo the ice ridges of the ward and the spars
# of the great wyvern. The membrane is darker than its bony leading edge.
static func _rimewing(slot:int)->String:
	var s:=""
	match slot:
		1:
			s+=_p("M4 75L30 47M10 92L46 70M48 87L59 74M16 39L23 29",N,L,1.8)
			s+=_p("M11 89Q47 49 37 25L54 11L82 26L81 42Q63 76 11 89Z",G,D,3.)
			s+=_p("M11 89Q48 50 37 26L53 24Q62 51 11 89Z",H,N)
			s+=_p("M14 88Q54 60 59 39L76 45Q56 74 14 88",L,N)
			s+=_p("M11 89Q45 57 44 31M16 88Q69 55 68 39",N,W,2.)
			s+=_p("M30 33L42 11L57 16L68 6L84 30L91 42L78 51L63 37L43 31Z",S,D,2.)
			s+=_p("M34 30L51 25L45 17L61 23L67 14L72 30L88 40L74 39L81 48L55 31Z",I,N)
			return s+_gem(60,27,.56,55)+_star(35,70,10)+_star(79,35,7)
		2:
			s+=_p("M6 54Q19 37 64 42Q89 40 77 25Q71 20 62 28C74 3 98 18 92 37C81 64 31 43 6 54Z",H,I,2.)
			s+=_p("M3 66Q26 48 73 56C105 63 77 96 62 76Q82 82 75 67Q61 58 3 66Z",G,L,1.6)
			s+=_p("M7 76Q32 61 54 68L45 72L59 84Q39 73 7 76",H,N)
			s+=_p("M12 56Q41 44 66 49M43 60Q91 55 80 74",N,W,1.7)
			return s+_glow(30,34,32)+_flake(31,35,.6)+_star(60,57,9)
		3:
			for i in 9:
				var a:=i*40.+14.
				s+=_at(_gem(0,-29,.49+.17*sin(a),i*2.),50,50,1.,a)
			s+=_p("M41 25L50 40L65 26L60 43L80 49L58 54L67 72L52 64L43 79L39 59L20 62L34 48L23 38L41 40Z",H,I,1.5)
			return s+_star(49,51,28,21)+_star(49,51,17,-24)
		4:
			s+=_glow(50,45,43)+_c(50,42,25,O,L,1.5)+_flake(50,42,.53)
			var guard:=_p("M0 5C-29 -6 -37 -24 -34 -44L-24 -30L-25 -50Q-12 -26 0 -18L5 -25Q3 -6 0 5Z",G,L,1.9)
			guard+=_p("M-2 0L-18 -26L-8 -21L-22 -41Q-16 -23 3 -14L-5 -14Z",H,N)
			guard+=_p("M-34 -43Q-23 -10 0 3L-30 -8L-26 -13L-40 -23L-33 -24L-43 -45Z",S,D,2.)
			guard+=_p("M-34 -35L-30 -21L-24 -17L-8 -2",N,W,1.8)
			for left in [false,true]:s+=_at(guard,50,84,1.,0.,left)
			return s+_gem(50,76,.58)+_star(66,22,10)
		_:
			var wing:=_p("M0 2Q5 -30 42 -35L34 -24L43 -25Q29 -3 39 13Q25 6 21 24Q11 18 5 31Z",G,D,2.1)
			wing+=_p("M3 0L33 -24Q20 4 21 21L15 0L6 24ZM33 -19Q29 -6 36 8L24 0Z",B,N)
			wing+=_p("M0 3Q9 -31 43 -35L32 -27L40 -23Q29 -16 38 11Q29 0 31 -20Q21 -2 21 21Q16 3 24 -14L7 9Z",H,I,1.)
			wing+=_p("M5 -1Q14 -25 39 -33",N,W,2.)
			for left in [false,true]:s+=_at(wing,50,52,1.,0.,left)
			s+=_p("M50 86L41 69L32 62L39 61L32 48L37 49L30 24L45 40L50 20L55 40L70 24L63 49L68 48L61 61L68 62L59 69Z",S,D,2.)
			s+=_p("M50 80L43 63L37 52L46 57L50 40L54 57L63 52L57 63Z",I,N)
			s+=_p("M40 55L47 58L46 62ZM60 55L53 58L54 62Z",W,N)
			return s+_gem(50,41,.37)+_star(50,79,9)

# Grovekeeper. Gold sap, hooked briars and arching boughs.
static func _grovekeeper(slot:int)->String:
	var s:=""
	match slot:
		1:
			s+=_p("M6 80L43 36M17 92L68 62M37 85L59 69",N,L,2.)
			s+=_leaf(49,54,.96,192)+_leaf(46,57,.95,-55)
			s+=_p("M38 43Q46 20 90 10Q78 48 59 59L67 45L49 55Z",M,D,2.)
			s+=_p("M41 39L85 14Q76 18 51 51L66 33L50 44",H,N)
			s+=_p("M33 59L20 50L26 39Q49 34 66 64L61 75L48 67Q35 77 24 77Z",G,D,2.4)
			s+=_p("M23 51Q41 44 59 71M34 59Q50 55 54 68",N,H,3.)
			return s+_star(70,24,10)+_star(30,69,7)
		2:
			s+=_c(55,35,27,O,L,1.3)+_glow(53,34,41)
			s+=_p("M14 84C64 76 41 61 46 41L30 28L46 33L53 15L55 37L74 21L57 47Q47 67 86 82L58 80L43 91L47 77L32 83L25 88Z",M,D,2.)
			s+=_p("M30 81Q58 75 50 42Q48 64 66 78",N,W,2.)
			for i in 7:
				var du:=i-3.
				var strand:=_p("M0 0C-11 -7 -19 5 -19 14Q-20 27 -30 36Q-12 30 -11 21L-9 27Q-3 15 0 0",G,I,1.3)
				strand+=_p("M-1 -1C-20 -7 -14 24 -29 34L-19 27Q-12 19 -13 14Q-10 3 -1 -1",H,N)
				s+=_at(strand,51+du*8,19+absf(du)*5.,.97,du*7.,du>0.)
			return s+_star(49,48,13)+_star(24,37,8)
		3:
			s+=_p("M8 87Q6 61 35 40L30 25L45 31L61 15L79 17L65 23L72 32Q39 34 25 61L31 64L16 70Z",G,L,1.6)
			s+=_p("M7 86L42 61L42 73Q76 65 84 23L83 9Q105 55 78 71L85 80L68 79Q27 81 7 86Z",H,D,2.)
			s+=_p("M16 82Q78 67 86 30M10 80Q24 35 61 26",N,W,2.)
			s+=_leaf(33,66,1.23,42.,true)
			return s+_star(50,49,10)+_star(74,70,8)
		4:
			s+=_p("M12 32L28 36L24 15L41 24L50 6L59 24L76 15L72 36L88 32L80 57L60 79L63 94L50 81L37 94L40 79L20 57Z",M,D,2.4)
			s+=_p("M16 37L35 44L28 21L41 36L50 16L59 36L72 21L65 44L84 37L72 60L50 76L28 60Z",G,I,1.7)
			s+=_p("M19 53Q50 24 81 53Q50 85 19 53Z",W,D,3.)
			s+=_c(50,53,13,L,I,2.)+_p("M50 40Q38 51 50 66Q62 51 50 40Z",I,N)
			return s+_star(44,48,6)+_leaf(20,68,.65,-18)+_leaf(80,68,.65,18)
		_:
			s+=_c(50,48,32,O)+_glow(50,57,38)
			var arch:=_p("M-45 26L-34 7L-42 -12L-33 -8L-35 -27L-24 -9L-19 -22L0 -36L-16 -14Q-29 12 -8 26L-22 23L-16 32L-34 20Z",M,D,2.)
			arch+=_p("M-11 24Q-36 11 -16 -18L-29 -2L-32 19L-28 15Z",H,N)
			arch+=_leaf(-24,-15,.82,-45)+_leaf(-18,-23,.63,-8)+_leaf(-9,-25,.8,49)
			for left in [false,true]:s+=_at(arch,50,53,1.,0.,left)
			s+=_p("M27 86Q48 75 43 57L33 48L47 53L50 31L54 53L68 43L56 61L65 78L79 85L52 79Z",G,W,1.3)
			return s+_leaf(50,49,.92,0.)+_star(49,47,14)

static func _astralist(slot:int)->String:
	var s:=""
	match slot:
		1:
			s+=_p("M7 64L50 32M36 93L65 43M22 84L70 36",N,L,1.5)
			s+=_p("M6 91L39 49L26 47L56 29L91 9L62 60L53 74L51 60Z",M,D,2.)
			s+=_p("M6 91L52 43L38 44L86 13L54 60L54 50Z",H,N)
			s+=_gem(50,50,.83,45.)+_ray("M18 80L55 43",2.3)
			return s+_star(64,35,16)+_star(17,58,8)
		2:
			s+=_glow(50,50,56)
			var disk:=_p("M-48 2Q-22 -8 -9 -6Q37 -9 48 2Q24 16 -18 13Z",G,I)
			disk+=_c(0,0,26,D,L,4.)+_c(0,0,22,"#040619",W,1.3)
			disk+=_p("M-48 -2Q-25 8 0 5Q37 3 48 -2Q23 19 -25 11ZM-25 -14Q-8 -44 21 -20Q-5 -36 -25 -14",H,N)
			disk+=_p("M-47 -5C-21 -14 -24 -34 1 -34M-36 12Q18 32 41 6",N,L,1.8)
			return s+_at(disk,50,50,1.,-23.)+_star(73,24,8)+_star(29,70,6)
		3:
			var comet:=_p("M-29 34L-44 28L-39 6L20 -35L5 -13L39 -36L17 -10L33 -14L-20 36Z",G,L,1.7)
			comet+=_p("M-35 22L5 -18L-3 -5L33 -32L-21 25Z",H,N)
			comet+=_pearl(-28,19,15)+_star(-29,19,17)
			return _at(comet,38,28,.52)+_at(comet,70,72,.54)+_at(comet,50,48,1.,-6.)
		4:
			s+=_at(_c(0,0,38,N,M,2.6)+_c(0,0,34,N,L,1.),50,50)
			s+=_pearl(58,39,22)
			s+=_p("M67 20C56 45 74 52 79 47Q68 67 49 57Q31 44 41 27Q48 14 67 20",G,I,1.4)
			s+=_p("M69 18C47 13 39 42 57 54Q31 41 40 26Q47 13 69 18",H,N)
			s+=_p("M8 75Q18 38 81 30M19 87Q83 67 92 23",N,M,3.)
			s+=_pearl(32,66,15)+_star(49,52,17)
			return s+_star(19,29,8)+_star(79,78,8)
		_:
			s+=_glow(50,50,50)
			for i in 12:
				var k:=1. if i%3==0 else .7
				s+=_at(_p("M-10 -10L0 -46L9 -12Z",G,L,1.3),50,50,k,30.*i)
			s+=_c(50,50,24,O,M,3.)+_star(50,50,23,45)
			s+=_p("M50 10Q54 45 87 50Q54 54 50 90Q46 54 13 50Q46 45 50 10",W,N)
			return s+_c(50,50,10,W)+_c(50,50,17,N,W,1.3)

static func _souls(slot:int)->String:
	var blade:=_p("M-5 18Q-9 -16 3 -44Q3 -7 5 18Z",S,L,1.3)+_p("M-10 15L10 15L13 19L2 20L3 37L0 41L-3 37L-2 20L-13 19Z",M)
	var soul:=_p("M2 -30C-1 -9 24 2 10 16Q2 24 -8 19Q-20 12 -11 -4L-8 4Q-9 -12 2 -30",G,L)+_p("M1 -6Q-10 16 1 17Q12 16 1 -6",W,N)
	match slot:
		1:return _ray("M8 63Q44 74 82 26",1.3)+_at(blade,49,49,1.07,42)+_star(70,23,10)
		2:return _at(soul,50,24,.67)+_p("M14 66Q26 59 26 45C26 17 74 17 74 45Q74 59 86 66Q53 77 14 66",G,M,3.)+_c(50,74,7,M)+_ray("M14 73Q50 91 86 73M22 59Q50 67 78 59",1.8)
		3:return _p("M84 9Q-14 40 77 89Q7 80 13 43Q19 13 84 9",G,W,2.)+_at(soul,57,51,.77)+_at(blade,53,49,.97,45)
		4:return _p("M50 6L78 25L68 76L50 95L32 76L22 25Z",I,M,3.)+_ray("M26 27H74M32 73H68")+_at(soul,50,51,.95)+_star(50,13,9)
		_:return _p("M9 49Q32 86 88 47Q60 113 9 49",M,L)+_at(soul,50,38,1.04)+_at(soul,28,47,.52,-21)+_at(soul,72,47,.52,21)+_ray("M12 73Q38 79 48 72T86 74",2.)

static func _silk(slot:int)->String:
	var dart:=_p("M0 -43L7 0L2 9L2 26L-2 26L-2 9L-7 0Z",S,W,1.3)+_c(0,30,6,N,"#ffbe75",3.)+_p("M0 -31L4 0L0 4Z",B,N)
	var wheel:=""
	for i in 4:wheel+=_at(_p("M-6 -6Q2 -25 22 -32Q9 -12 9 1L0 5Z",H,L),0,0,1.,90.*i)
	wheel+=_c(0,0,6,D,M,2.)
	match slot:
		1:return _ray("M9 70L57 23M37 87L83 38",1.4)+_at(dart,48,50,1.16,46)+_star(77,20,11)
		2:return _p("M21 71Q-3 47 23 40C17 16 52 8 62 26Q86 16 83 46Q103 59 73 79Q25 95 27 66Q32 53 55 65Q52 76 41 70",G,L)+_at(wheel,50,50,.78)
		3:return _ray("M9 14L94 78M7 86L92 28")+_at(dart,48,47,1.11,43)+_at(dart,53,48,1.14,-50)+_star(52,51,13)
		4:
			var silk:=_glow(50,66,34)
			for i in 5:silk+=_at(dart,50+sin(.46*(i-2))*22.,64-cos(.46*(i-2))*16.,.78,26.*(i-2))
			return silk+_star(50,78,11)
		_:return _ray("M15 54C12 5 91 7 82 51Q76 86 39 80",1.8)+_at(wheel,53,47,.83,24)+_at(wheel,30,64,.55,2)+_at(wheel,73,71,.34,65)+_star(37,23,8)
