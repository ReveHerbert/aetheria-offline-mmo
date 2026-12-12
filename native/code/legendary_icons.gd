extends Control

# Seat each seal in the item's original setting. These are equipment IDs,
# independent of the order in which the seasonal chests open.
const Forge:=preload("res://code/season_icon.gd")
const SEATS:=[Vector3(67,30,1.02),Vector3(50,43,.96),Vector3(59,56,1.04),
	Vector3(56,60,1.17),Vector3(56,61,1.03),Vector3(56,54,1.09),
	Vector3(56,28,.98),Vector3(56,49,1.10),Vector3(43,68,.96)]
const ENAMEL:=["40c8ac","79eace","1eafa1","6ab4a0","6fd698","23c4bb","36ae88","73d2c3"]
const MOUNTS:=[
	"M-20 1Q-23 -7 -16 -11Q-14 -20 -6 -19Q1 -24 7 -19Q16 -18 17 -11Q24 -7 20 2Q19 11 10 16L3 22 -6 18Q-19 15 -20 1Z",
	"M-5 -21L21 -21 16 -9 22 -4 5 15 -12 23 -11 10 -21 8 -17 -5Z",
	"M-22 -19L-10 -14 0 -24 10 -14 22 -19 20 4 13 14 0 23 -13 14 -20 4Z",
	"M-18 -21H18L20 -15 14 -3 14 3 20 15 18 21H-18L-20 15 -14 3 -14 -3 -20 -15Z",
	"M0 -24L7 -18 17 -17 18 -7 24 0 18 7 17 17 7 18 0 24 -7 18 -17 17 -18 7 -24 0 -18 -7 -17 -17 -7 -18Z",
	"M-18 -7Q-12 -22 5 -20L19 -21 18 -12Q25 -2 17 10Q11 20 -4 20L-20 22 -18 12Q-25 1 -18 -7Z",
	"M0 -21Q11 -15 21 -16L20 1Q19 15 0 24Q-19 15 -20 1L-21 -16Q-11 -15 0 -21Z",
	"M0 -25L8 -16 16 -16 16 -8 24 0 16 8 16 16 8 16 0 25 -8 16 -16 16 -16 8 -24 0 -16 -8 -16 -16 -8 -16Z"
]
const GLASS:="""
 <linearGradient id="fire" x1="30%" y1="0%" x2="56%" y2="100%">
  <stop stop-color="#fffad2"/><stop offset=".23" stop-color="#ffdc84"/>
  <stop offset=".54" stop-color="#ffad3d"/><stop offset=".86" stop-color="#ff7614"/>
  <stop offset="1" stop-color="#ffe599"/>
 </linearGradient>
 <linearGradient id="rim" x1="16%" y1="0%" x2="72%" y2="100%">
  <stop stop-color="#ffe7a4"/><stop offset=".24" stop-color="#ffad39"/>
  <stop offset=".5" stop-color="#bd5213"/><stop offset=".68" stop-color="#823207"/>
  <stop offset=".9" stop-color="#ff9330"/><stop offset="1" stop-color="#ffcf63"/>
 </linearGradient>
 <radialGradient id="well" cx="46%" cy="28%" r="74%">
  <stop stop-color="#13534c"/><stop offset=".63" stop-color="#09252a"/>
  <stop offset="1" stop-color="#06171a"/>
 </radialGradient>
 <radialGradient id="ember">
  <stop stop-color="#fff8b6"/><stop offset=".62" stop-color="#ffbe47"/>
  <stop offset="1" stop-color="#ef6017"/>
 </radialGradient>
"""

static var _textures:={}
var _slot:=0
var _variant:=0
var _locked:=false

func _init()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func configure(slot:int,variant:int,locked:bool=false)->void:
	_slot=clampi(slot,0,8)
	_variant=clampi(variant,0,7)
	_locked=locked
	queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_RESIZED:queue_redraw()

func _draw()->void:
	var side:=minf(size.x,size.y)
	if side<=0.:return
	var art:=texture(_slot,_variant,_locked)
	if art==null:return
	var box:=Vector2.ONE*side
	draw_texture_rect(art,Rect2((size-box)*.5,box),false)

static func texture(slot:int,variant:int,locked:bool=false)->Texture2D:
	slot=clampi(slot,0,8)
	variant=clampi(variant,0,7)
	var key:=slot*8+variant+(72 if locked else 0)
	if not _textures.has(key):
		var image:=_raster(slot,variant,locked)
		if image.is_empty():return null
		image.generate_mipmaps()
		_textures[key]=ImageTexture.create_from_image(image)
	return _textures[key]

static func _form(slot:int)->String:
	match slot:
		0:return Forge._ring().replace(Forge._jewel(56,28,1.18),"")
		1:return Forge._boots()
		2:return Forge._gauntlet().replace(Forge._jewel(59,55,1.21),"")
		3:return Forge._lantern()
		4:return Forge._mantle().replace(Forge._jewel(56,61,1.13),"")
		5:return Forge._crown().replace(Forge._jewel(56,53,1.41),"")
		6:return Forge._leggings().replace(Forge._jewel(56,24,1.01),"")
		7:return Forge._armour().replace(Forge._jewel(56,49,1.28),"")
		8:return Forge._sword().replace(Forge._jewel(43,68,1.02),"")
	return ""

static func _symbol(variant:int)->String:
	match variant:
		0: # A coiled conch with a flared lip.
			return """
 <path d="M-1 14Q-15 12 -15 -1C-15 -16 7 -19 13 -7Q18 2 9 10L0 16 2 8C12 5 12 -6 6 -8C-5 -13 -14 0 -5 5Q2 9 5 2Q5 -4 0 -4Q-4 -4 -3 0L1 -1Q2 4 -4 3C-10 0 -6 -10 3 -8C14 -5 10 10 -1 10Z"/>
 <path fill="#fffadc" d="M-13 0Q-14 -13 1 -13L-4 -11 -10 -6ZM7 -9Q15 -4 10 4L11 -3Z"/>
 <path fill="#95420c" d="M-14 -6L-10 -4 -14 -5ZM-9 -11L-6 -8 -8 -12ZM3 -14L3 -10 5 -13ZM14 1L10 1 14 3Z"/>
"""
		1: # A fork of lightning in two planes.
			return """
 <path d="M-1 -16L14 -16 4 -3 15 -3 -10 17 -4 3 -14 3Z"/>
 <path fill="#fff8cb" d="M-1 -16L8 -16 -4 0 -14 3Z"/>
 <path fill="#d55b0a" d="M-4 3L15 -3 -10 17 6 1Z"/>
 <path fill="#ffdd77" d="M-10 17L-4 3 6 1Z"/>
"""
		2: # Three barbed tines, united by a forged yoke.
			return """
 <path d="M0 -18L6 -7 2.6 -9 2.6 3Q10 2 10 -5L7 -4 15 -13 16 -1 13 -3Q13 6 3 8L2 15 0 18 -2 15 -3 8Q-13 6 -13 -3L-16 -1 -15 -13 -7 -4 -10 -5Q-10 2 -2.6 3L-2.6 -9 -6 -7Z"/>
 <path fill="#fff8cd" d="M0 -18L0 13 -2 6 -2 -10 -5 -8ZM-15 -12L-11 -6 -14 -4ZM15 -12L11 -6 14 -4Z"/>
 <path fill="#933908" d="M0 2L3 5 0 9 -3 5Z"/>
"""
		3: # A glass timer with falling grains.
			return """
 <path d="M-13 -16H13V-12H-13ZM-13 12H13V16H-13ZM-11 -11H11Q10 -4 4 0Q10 5 11 11H-11Q-10 5 -4 0Q-10 -4 -11 -11Z"/>
 <path fill="#0b3233" d="M-7 -10H7L5 -7H-5ZM-7 10Q-6 6 0 2Q6 6 7 10L1 8 0 5 -1 8Z"/>
 <path fill="#fff4b1" d="M-12 -16H11L-10 -14ZM-6 -6H4L0 -1ZM-7 11L0 7 7 11Z"/>
"""
		4: # Eight flames around a dark green solar eye.
			return """
 <path d="M0 -18L4 -9 13 -13 9 -4 18 0 9 4 13 13 4 9 0 18 -4 9 -13 13 -9 4 -18 0 -9 -4 -13 -13 -4 -9Z"/>
 <circle fill="#07302d" r="8.6"/><circle fill="url(#ember)" r="6.4"/>
 <path fill="#fffbce" d="M-4 -9L0 -18V-10ZM4 -9L13 -13 7 -7ZM-18 0L-9 -4 -10 0Z"/>
"""
		5: # A sea serpent with an antler and a bifurcated tail.
			return """
 <path d="M14 -5L7 -5 3 -8Q-8 -10 -6 -5C-3 -1 13 -5 13 6C13 15 1 17 -7 12L-15 17 -13 9 -16 3 -7 7C-2 12 7 11 6 6C5 3 -12 6 -13 -5Q-13 -14 -2 -13L-7 -17 4 -15 10 -17 8 -13 15 -9Z"/>
 <path fill="#fff9cd" d="M-13 -4Q-13 -13 -1 -13L1 -11Q-9 -11 -13 -4ZM-2 0Q13 -2 12 8L8 4ZM-15 16L-13 9 -10 12Z"/>
 <path fill="#052521" d="M4 -12L10 -10 7 -8Z"/>
"""
		6: # A raised shield boss on a split field.
			return """
 <path d="M0 -16Q7 -11 15 -12L14 0Q13 11 0 18Q-13 11 -14 0L-15 -12Q-7 -11 0 -16Z"/>
 <path fill="#0f3d37" d="M0 -11L10 -8 9 2 0 12 -9 2 -10 -8Z"/>
 <path fill="#fff1ac" d="M0 -11V12L-9 2 -10 -8Z"/>
 <path fill="#f98318" d="M0 -8L6 0 0 7 -6 0Z"/>
 <path fill="#ffde7c" d="M0 -8V7L6 0Z"/>
"""
		_: # A compass rose with a north-facing ivory needle.
			return """
 <path d="M0 -19L4 -5 17 0 4 4 0 19 -4 4 -17 0 -4 -5Z"/>
 <path fill="#fff5c3" d="M0 -19V0L-4 -5ZM0 0H17L4 -5ZM0 0V19L4 4ZM0 0H-17L-4 4Z"/>
 <path fill="#e1ae55" d="M-12 -12L-5 -9 -8 -6ZM12 -12L9 -5 6 -8ZM-12 12L-9 5 -6 8ZM12 12L5 9 8 6Z"/>
 <circle r="3.3" fill="#073936"/><circle r="1.7" fill="#aafbd8"/>
"""

static func _seal(slot:int,variant:int)->String:
	var seat:Vector3=SEATS[slot]
	var setting:String=MOUNTS[variant]
	return ("""<g transform="translate(%s %s) scale(%s)">
 <path d="%s" fill="url(#rim)" stroke="#120f12" stroke-width="2.6"/>
 <path d="%s" transform="scale(.84)" fill="url(#well)" stroke="#592609" stroke-width="1.8"/>
 <g stroke="none" fill="url(#fire)">%s</g>
</g>""")%[seat.x,seat.y,seat.z,setting,setting,_symbol(variant)]

static func _raster(slot:int,variant:int,locked:bool=false)->Image:
	var svg:=Forge.HEAD.replace("</defs>",GLASS+"</defs>")+_form(slot)+_seal(slot,variant)+"</g></svg>"
	# Verdigris, hammered brass and warm copper. Reserve the hottest
	# orange and the deepest green for the glyph, even on the tiny picker.
	svg=svg.replace("#LOW","#054144").replace("#MID","#"+ENAMEL[variant])
	svg=svg.replace("#LIGHT","#92efc4").replace("#HI","#ebffdb")
	svg=svg.replace("#fff5c3","#ffe2a3").replace("#e4b66b","#dd9948").replace("#976034","#87451e")
	svg=svg.replace("#ffdc8d","#f0b251").replace("#fff4b5","#ffe5a0").replace("#704529","#723916")
	svg=svg.replace("#22535c","#17594f").replace("#142d3e","#0c322e").replace("#617989","#36685c")
	var image:=Image.new()
	if image.load_svg_from_string(svg,3.)!=OK:return image
	image.fix_alpha_edges()
	image.resize(Forge.SIZE,Forge.SIZE,Image.INTERPOLATE_LANCZOS)
	if locked:image.adjust_bcs(.72,1.,.24)
	return image
