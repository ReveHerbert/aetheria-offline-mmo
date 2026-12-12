extends Control

# Drawn at a common optical size, then rasterised once per item. Buttons,
# borders, hover states and rarity labels belong to the surrounding UI.
const SIZE := 112
const RARITY := [0,0,1,1,2,2,3,3,2,1,0]
const PALETTE := [
	["3a1978","9f4ffc","d5a5ff","fff0ff"],
	["9d3906","ff8514","ffd066","fff6c1"],
	["8199b7","ceebef","fff9ea","ffffff"],
	["074e51","0ea991","68f6c7","edffde"],
]
const HEAD := """
<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 112 112">
<defs>
 <linearGradient id="gold" x1="0%" y1="0%" x2="65%" y2="100%">
  <stop stop-color="#88562a"/><stop offset=".18" stop-color="#fff5c3"/>
  <stop offset=".36" stop-color="#e4b66b"/><stop offset=".61" stop-color="#976034"/>
  <stop offset=".78" stop-color="#ffdc8d"/><stop offset="1" stop-color="#80502d"/>
 </linearGradient>
 <linearGradient id="band">
  <stop stop-color="#583827"/><stop offset=".15" stop-color="#e3ae63"/>
  <stop offset=".32" stop-color="#fff4b5"/><stop offset=".55" stop-color="#b57339"/>
  <stop offset=".88" stop-color="#704529"/><stop offset="1" stop-color="#f8d08b"/>
 </linearGradient>
 <linearGradient id="sea" x1="0%" y1="0%" x2="83%" y2="100%">
  <stop stop-color="#89d4be"/><stop offset=".24" stop-color="#2a7876"/>
  <stop offset=".51" stop-color="#22535c"/><stop offset=".89" stop-color="#142d3e"/>
  <stop offset="1" stop-color="#398276"/>
 </linearGradient>
 <linearGradient id="silver" x1="0%" y1="0%" x2="50%" y2="100%">
  <stop stop-color="#6c9692"/><stop offset=".23" stop-color="#fffee6"/>
  <stop offset=".48" stop-color="#c5e0dc"/><stop offset=".81" stop-color="#617989"/>
  <stop offset="1" stop-color="#d2fff1"/>
 </linearGradient>
 <linearGradient id="gem" x1="0%" y1="0%" x2="34%" y2="100%">
  <stop stop-color="#HI"/><stop offset=".17" stop-color="#LIGHT"/>
  <stop offset=".48" stop-color="#MID"/><stop offset=".76" stop-color="#LOW"/>
  <stop offset="1" stop-color="#LIGHT"/>
 </linearGradient>
 <radialGradient id="glow">
  <stop stop-color="#HI" stop-opacity=".85"/><stop offset=".37" stop-color="#MID" stop-opacity=".45"/>
  <stop offset="1" stop-color="#MID" stop-opacity="0"/>
 </radialGradient>
</defs>
<g stroke="#081922" stroke-width="2" stroke-linejoin="round" stroke-linecap="round">
"""

var _id := 0
var _locked := false
static var _textures := {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func configure(id:int,locked:bool=false) -> void:
	_id = clampi(id,0,RARITY.size()-1)
	_locked = locked
	queue_redraw()

func _notification(what:int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	var side := minf(size.x,size.y)
	if side<=0.:return
	var key := _id+(RARITY.size() if _locked else 0)
	if not _textures.has(key):
		var image := _raster(_id,_locked)
		if image.is_empty():return
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	var box := Vector2.ONE*side
	draw_texture_rect(_textures[key],Rect2((size-box)*.5,box),false)

static func _raster(id:int,locked:bool) -> Image:
	var art := ""
	match id:
		0:art = _ring()
		1:art = _boots()
		2:art = _gauntlet()
		3:art = _lantern()
		4:art = _mantle()
		5:art = _crown()
		6,7:art = _chest(id==7)
		8:art = _sword()
		9:art = _armour()
		10:art = _leggings()
	var svg := HEAD+art+"</g></svg>"
	var colours: Array = PALETTE[RARITY[id]]
	svg = svg.replace("#LOW","#"+colours[0]).replace("#MID","#"+colours[1])
	svg = svg.replace("#LIGHT","#"+colours[2]).replace("#HI","#"+colours[3])
	var image := Image.new()
	if image.load_svg_from_string(svg,3.) != OK:return image
	image.fix_alpha_edges()
	image.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
	if locked:image.adjust_bcs(.72,1.,.24)
	return image

static func _jewel(x:float,y:float,s:float=1.) -> String:
	return ("""<g transform="translate(%s %s) scale(%s)">
 <path fill="url(#gold)" d="M0 -18L14 -6 11 8 0 18 -11 8 -14 -6Z"/>
 <path fill="#LOW" stroke="#573724" stroke-width="1.5" d="M0 -14L10 -5 8 6 0 14 -8 6 -10 -5Z"/>
 <path fill="url(#gem)" stroke="none" d="M0 -13L9 -5 7 6 0 13 -7 6 -9 -5Z"/>
 <g stroke="none">
  <path fill="#LIGHT" d="M0 -13L-4 -1 -9 -5ZM9 -5L4 2 7 6Z"/>
  <path fill="#MID" d="M0 -13L4 1 9 -5Z"/>
  <path fill="#LOW" d="M-9 -5L-4 -1 0 13 -7 6Z"/>
  <path fill="#HI" d="M0 -9L3 -1 0 6 -3 -1ZM-7 -5L-3 -8 -5 -3Z"/>
 </g>
 <path fill="none" stroke="#fff9cd" stroke-width="1.3" d="M-12 -6L0 -16 6 -11M0 16L7 9"/>
</g>""")%[x,y,s]

static func _glint(x:float,y:float,s:float=1.) -> String:
	return ("""<g stroke="none" transform="translate(%s %s) scale(%s)">
 <circle fill="url(#glow)" r="16"/>
 <path fill="#fffde7" d="M0 -10L1.5 -1.6 8 0 1.5 1.6 0 10 -1.5 1.6 -8 0 -1.5 -1.6Z"/>
</g>""")%[x,y,s]

static func _mirror(half:String) -> String:
	return half+'<g transform="translate(112 0) scale(-1 1)">'+half+'</g>'

static func _ring() -> String:
	return """<g transform="rotate(23 56 56)">
 <path fill="url(#band)" fill-rule="evenodd" d="M16 63C16 39 31 24 56 24S96 39 96 63C96 88 78 102 56 102S16 88 16 63ZM30 65C30 82 40 93 56 93S82 82 82 65C82 48 71 41 56 41S30 48 30 65Z"/>
 <path fill="none" stroke="#673821" stroke-width="4" d="M26 66C26 40 41 34 56 34S86 40 86 66"/>
 <path fill="none" stroke="#fff1bc" stroke-width="2" d="M21 71C21 87 40 99 56 99M33 84Q53 103 76 85"/>
 <path fill="none" stroke="#6b451e" stroke-width="1.7" d="M25 67Q24 77 32 84L32 80M30 86L38 89M80 82Q89 76 87 63"/>
 """+_mirror("""
 <path fill="url(#sea)" d="M17 76C12 58 16 36 37 25L47 41C30 39 23 54 17 76Z"/>
 <path fill="url(#gold)" d="M14 54Q19 27 38 22L39 35Q25 37 14 54Z"/>
 <path fill="none" stroke="#d1aa68" stroke-width="2" d="M21 53Q25 40 39 37"/>
 <path fill="url(#gem)" d="M17 42L24 25 31 32Z"/>
 """)+"""
 <path fill="url(#silver)" d="M35 10C36 41 76 45 80 13C91 41 70 53 56 53S23 40 35 10Z"/>
 <path fill="none" stroke="#fffdeb" stroke-width="2" d="M34 20Q31 39 49 47"/>
 <path fill="url(#gold)" d="M32 17L45 22 55 6 64 22 80 17 70 39 56 49 43 40Z"/>
 """+_jewel(56,28,1.18)+_glint(49,20,.89)+"</g>"

static func _boots() -> String:
	var boot := """
 <path fill="#232536" d="M5 83L13 76 32 68 42 46 41 16 81 20 68 58 72 77 68 91 51 98 43 92 19 98 5 94Z"/>
 <path fill="url(#sea)" d="M5 84Q10 75 29 70L39 56 40 18 78 23 65 64 68 79 42 87 17 92 5 90Z"/>
 <path fill="url(#band)" d="M4 88Q15 93 34 87L53 79 69 75 69 82 50 86 30 94 13 96 4 93Z"/>
 <path fill="url(#gold)" d="M6 85Q14 74 28 72L35 86 15 90Z"/>
 <path fill="url(#sea)" d="M24 72L36 62 52 75 37 84Z"/>
 <path fill="url(#gold)" d="M31 70L36 60 58 72 52 76Z"/>
 <path fill="none" stroke="#84beb5" stroke-width="1.8" d="M45 75L38 80 28 74M63 77L60 66"/>
 <path fill="url(#sea)" d="M35 27L78 21 66 64 55 73 35 60 40 41Z"/>
 <path fill="url(#gem)" d="M39 27L51 33 51 60 40 56Z"/>
 <path fill="url(#gold)" d="M35 54L50 61 66 51 66 60 54 69 34 61Z"/>
 <path fill="url(#band)" d="M31 15L54 24 83 11 77 30 55 43 34 33Z"/>
 <path fill="none" stroke="#ffe0a2" stroke-width="2" d="M33 17L54 26 80 15M64 37L60 53M10 82L20 78"/>
 <path fill="#132f38" stroke="#f0c67a" stroke-width="1.8" d="M59 38L80 25 74 39 61 48Z"/>
 """+_jewel(52,37,.88)
	return '<g transform="translate(36 -5) scale(.85)">'+boot+'</g><g transform="translate(1 8) scale(.95)">'+boot+"</g>"+_glint(45,37,.58)

static func _gauntlet() -> String:
	var fingers := ""
	for i in 4:
		fingers += ("""<g transform="translate(%s %s)">
 <path fill="url(#sea)" d="M0 28L0 6 4 -1 12 -1 15 5 15 31Z"/>
 <path fill="url(#gold)" d="M0 10L0 3 6 -2 12 0 15 8 8 14Z"/>
 <path fill="url(#gold)" d="M-1 13L6 16 15 12 14 19 7 24 0 21Z"/>
</g>""")%[24+i*15,[24,14,11,16][i]]
	return """<g transform="rotate(22 56 56)">
 <path fill="#142b36" d="M27 27L84 22 89 47 78 71 36 75 21 49Z"/>
 """+fingers+"""
 <path fill="url(#band)" d="M20 46L32 36 48 38 69 31 86 35 92 51 77 70 43 82Z"/>
 <path fill="url(#sea)" d="M29 43L46 43 67 36 83 39 84 54 69 72 46 71Z"/>
 <path fill="url(#gold)" d="M23 41L36 38 51 59 44 74 28 63 18 52Z"/>
 <path fill="url(#sea)" d="M19 48L29 44 42 56 32 65 23 60Z"/>
 <path fill="url(#gold)" d="M30 69L59 73 85 61 94 94 64 105 27 99Z"/>
 <path fill="url(#sea)" d="M35 74L59 83 83 68 87 90 62 98 32 93Z"/>
 <path fill="url(#gem)" d="M35 76L57 85 61 98 39 91Z"/>
 <path fill="url(#gem)" d="M61 84L81 74 83 83 64 95Z"/>
 <path fill="none" stroke="#ffe69d" stroke-width="2.1" d="M32 73L58 80 83 66M31 95L61 102 90 92M38 43L46 48M73 40L80 42 76 52"/>
 <path fill="url(#gold)" d="M35 50L55 52 59 32 69 51 84 47 73 63 59 76 45 65Z"/>
 """+_jewel(59,55,1.21)+_glint(54,47,.82)+"</g>"

static func _lantern() -> String:
	return """<path fill="none" stroke-width="8" d="M13 10Q18 19 49 31M99 10Q94 19 63 31"/>
 <path fill="none" stroke="url(#gold)" stroke-width="5.2" d="M13 10Q18 19 49 31M99 10Q94 19 63 31"/>
 <path fill="none" stroke="#694526" stroke-dasharray="2 6" stroke-width="4.3" d="M13 10Q18 19 49 31M99 10Q94 19 63 31"/>
 <ellipse cx="56" cy="21" rx="8" ry="12" fill="none" stroke="#172c35" stroke-width="10"/>
 <ellipse cx="56" cy="21" rx="8" ry="12" fill="none" stroke="url(#gold)" stroke-width="5"/>
 <circle cx="56" cy="60" r="44" fill="url(#glow)" stroke="none"/>
 <path fill="url(#sea)" d="M15 45L39 33 56 21 73 33 97 45 83 77 56 99 29 77Z"/>
 <path fill="url(#gem)" d="M27 45L56 35 85 45 74 76 56 89 38 76Z"/>
 """+_mirror("""
 <path fill="url(#gold)" d="M12 43Q38 35 56 24L56 38 41 47 28 43 35 78 24 67Z"/>
 <path fill="url(#gold)" d="M25 67L41 78 36 47 43 44 49 79 56 89 56 105 46 87 32 81Z"/>
 <path fill="none" stroke="#ffedb9" stroke-width="2" d="M18 43Q37 38 48 31M30 74L42 82"/>
 """)+"""
 <path fill="#HI" stroke="none" d="M56 77C35 67 61 54 54 42Q68 53 64 68Z"/>
 <path fill="url(#gold)" d="M41 84L56 76 71 84 56 106Z"/>
 """+_jewel(56,37,.72)+_jewel(56,89,.54)+_glint(54,63,1.12)

static func _mantle() -> String:
	var half := """
 <path fill="#102936" d="M56 40L38 19 18 29 22 49 9 92 42 79 56 94Z"/>
 <path fill="url(#sea)" d="M56 48Q26 42 17 95L45 80 56 91Z"/>
 <path fill="url(#band)" d="M10 60L34 50 50 69 37 78 7 87Z"/>
 <path fill="url(#sea)" d="M19 48L42 52 41 68 6 80Z"/>
 <path fill="url(#silver)" d="M8 62L29 37 43 57 29 65 4 72Z"/>
 <path fill="url(#sea)" d="M22 33Q17 52 5 60L33 57 47 49 43 38Z"/>
 <path fill="url(#gold)" d="M7 28L21 37 17 18 31 30 33 11 43 30 47 39 29 46 12 50Z"/>
 <path fill="url(#silver)" d="M12 33L26 40 22 25 33 36 36 22 41 35 33 44 17 46Z"/>
 <path fill="url(#sea)" d="M16 42L35 34 48 46 44 56 28 62 13 54Z"/>
 <path fill="none" stroke="#f8d991" stroke-width="2" d="M8 66L30 59 43 52M15 82L31 76M22 87L39 74"/>
 """+_jewel(28,47,.87)
	return """<path fill="url(#gold)" d="M22 36L40 19H72L90 36 56 74Z"/>
 <path fill="#061a25" d="M31 33L44 24H68L81 33 56 64Z"/>
 """+_mirror(half)+"""
 <path fill="#0c2531" stroke="#e5b675" d="M34 38L56 52 78 38 68 66 56 87 44 66Z"/>
 <path fill="url(#silver)" d="M35 44L56 55 77 44 66 65 56 78 46 65Z"/>
 """+_jewel(56,61,1.13)+_glint(52,53,.81)

static func _crown() -> String:
	var half := """
 <path fill="url(#gold)" d="M17 79L5 30 27 50 29 18 51 49 56 21 56 93Z"/>
 <path fill="url(#sea)" d="M12 43L35 60 32 30 51 55 56 50 56 84 20 75Z"/>
 <path fill="url(#silver)" d="M9 34L22 48 27 64 16 55ZM29 16L38 34 34 48 27 32Z"/>
 <path fill="url(#gold)" d="M9 47Q19 67 42 55L56 39 56 77Q22 61 19 86Z"/>
 <path fill="#092736" d="M16 60Q29 68 47 57L56 45 53 73 23 75Z"/>
 <path fill="url(#silver)" d="M11 68Q22 58 34 69L42 79 31 86 18 82Z"/>
 <path fill="url(#gold)" d="M17 84Q32 72 56 74V98Q37 91 19 92Z"/>
 <path fill="none" stroke="#fff1bc" stroke-width="2" d="M21 87Q34 80 47 81M33 59Q42 59 48 53"/>
 """+_jewel(25,75,.66)
	return """<path fill="#152938" d="M16 58Q56 28 96 58L87 77H25Z"/>
 """+_mirror(half)+"""
 <path fill="url(#gold)" d="M35 47Q49 39 56 7Q63 39 77 47L69 73 56 97 43 73Z"/>
 <path fill="url(#sea)" d="M41 49L56 22 71 49 56 79Z"/>
 <path fill="url(#silver)" d="M39 52L56 66 73 52 67 76 56 93 45 76Z"/>
 """+_jewel(56,53,1.41)+_glint(50,41,.93)

static func _chest(open:bool) -> String:
	var lid := """
 <path fill="url(#sea)" d="M7 57V41Q9 23 25 22H87Q103 23 105 41V57L56 67Z"/>
 <path fill="url(#band)" d="M7 53V39Q9 22 25 21H87Q103 23 105 39V53L96 55 94 38Q92 29 85 29H27Q20 29 18 38L16 55Z"/>
 <path fill="url(#gold)" d="M22 55L25 29 35 28 32 58ZM90 55L87 29 77 28 80 58Z"/>
 <path fill="none" stroke="#98cfb6" stroke-width="1.8" d="M36 32H74M37 39H75"/>
 <path fill="url(#gold)" d="M33 44L45 44 56 29 67 44H79L65 56H47Z"/>
 """
	if open:
		lid = """
 <path fill="url(#gold)" d="M11 51L7 22Q7 9 22 8H90Q105 9 105 22L101 51Z"/>
 <path fill="#0c3036" d="M16 42L14 23Q14 15 24 15H88Q98 15 98 23L96 42Z"/>
 <path fill="none" stroke="#a97a40" stroke-width="3" d="M26 16L29 40M86 16L83 40M19 36L56 18 93 36"/>
 <path fill="url(#sea)" d="M7 53L17 39H95L105 53 56 65Z"/>
 <ellipse cx="56" cy="44" rx="50" ry="38" fill="url(#glow)" stroke="none"/>
 """
		for i in 12:
			lid += '<ellipse cx="%s" cy="%s" rx="8" ry="5" fill="url(#gold)" stroke="#724928" stroke-width="1.3"/>'%[19+i*6.66,47+4*sin(2.4*i)]
		lid += _jewel(35,42,.66)+_jewel(56,35,1.13)+_jewel(78,42,.73)+_glint(66,25,.86)+_glint(28,37,.74)
	return lid+"""
 <path fill="url(#sea)" d="M8 53H104L98 91 56 97 14 91Z"/>
 <path fill="none" stroke="#102832" stroke-width="2" d="M13 68L56 73 99 68M14 79L56 83 98 79"/>
 <path fill="url(#band)" d="M5 50L56 54 107 50V60L56 66 5 60ZM12 84L56 90 100 84 99 94 56 100 13 94Z"/>
 """+_mirror("""
 <path fill="url(#gold)" d="M9 60L20 62 24 93 13 92ZM26 60L34 61 37 95 29 94Z"/>
 <path fill="url(#gold)" d="M22 84L28 74 35 84 28 90Z"/>
 <circle fill="#fff1b1" cx="16" cy="66" r="2.3" stroke-width="1"/>
 <path fill="none" stroke="#ffe0a2" stroke-width="1.8" d="M8 52L39 55M18 88L41 91"/>
 """)+"""
 <path fill="url(#gold)" d="M38 61L56 49 74 61 69 80 56 90 43 80Z"/>
 """+_jewel(56,68,.93)+_glint(52,61,.64)

static func _sword() -> String:
	return """
 <path fill="url(#band)" d="M10 88L36 62 51 77 24 103Z"/>
 <path fill="none" stroke="#342e30" stroke-width="3.1" d="M18 83L28 94M24 77L34 88M30 71L40 82"/>
 <path fill="url(#silver)" d="M27 62L77 13 105 6 98 35 49 84Z"/>
 <path fill="url(#sea)" d="M40 69L99 12 93 34 49 78Z"/>
 <path fill="none" stroke="#fffce5" stroke-width="3" d="M36 61L80 17 100 9"/>
 <path fill="url(#gem)" d="M47 64L74 43 48 73Z"/>
 <path fill="url(#gold)" d="M14 35L33 47 37 58 54 61 59 74 78 79 87 99 66 90 45 80 32 70 21 52Z"/>
 <path fill="url(#sea)" d="M19 43L30 51 34 68 24 53ZM51 78L74 81 80 92 63 84Z"/>
 <path fill="url(#silver)" d="M17 41L20 23 31 39 29 50ZM70 83L87 82 96 95 80 91Z"/>
 """+_jewel(43,68,1.02)+_jewel(17,94,.66)+_glint(82,25,.83)

static func _armour() -> String:
	var half := """
 <path fill="url(#gold)" d="M13 35L21 15 37 9 56 28V102L25 91 26 63 12 51Z"/>
 <path fill="url(#sea)" d="M20 39L23 24 35 15 56 34V96L30 88 31 60Z"/>
 <path fill="url(#gem)" d="M20 45L33 34 47 45 44 56 26 54Z"/>
 <path fill="url(#gold)" d="M9 42L13 22 33 13 42 29 28 29Z"/>
 <path fill="url(#sea)" d="M11 49L30 31 56 41V64L28 58Z"/>
 <path fill="url(#gold)" d="M16 43L26 42 56 57 56 70 28 55Z"/>
 <path fill="url(#sea)" d="M26 59L56 72V84L24 72ZM26 75L56 86V98L23 86Z"/>
 <path fill="url(#gem)" d="M33 66L48 72 52 78 38 73ZM34 81L48 87 53 94 37 87Z"/>
 <path fill="none" stroke="#edc182" stroke-width="2.3" d="M26 72L55 84M25 86L55 98M14 35L18 24 30 19"/>
 """
	return '<path fill="#0a222c" d="M36 10H76L56 53Z"/>'+_mirror(half)+"""
 <path fill="url(#band)" d="M29 24L56 38 83 24 70 52 56 75 42 52Z"/>
 <path fill="url(#sea)" d="M34 32L56 42 78 32 56 66Z"/>
 """+_jewel(56,49,1.28)+_glint(49,42,.94)

static func _leggings() -> String:
	var half := """
 <path fill="url(#sea)" d="M25 16L56 20V43L47 63 43 93 16 101 14 75 16 60 15 40Z"/>
 <path fill="#0c1b27" d="M45 31L56 30V42L47 63 43 91 36 95Z"/>
 <path fill="url(#gold)" d="M23 23L45 35 45 48 16 39Z"/>
 <path fill="url(#sea)" d="M18 29L44 42 46 56 13 43Z"/>
 <path fill="url(#gem)" d="M14 45L39 57 37 71 15 60Z"/>
 <path fill="url(#gold)" d="M13 61L30 54 47 68 39 81 25 85 13 75Z"/>
 <path fill="url(#sea)" d="M14 75L28 81 43 76 43 90 18 99Z"/>
 <path fill="url(#band)" d="M16 91L43 85 45 94 17 103Z"/>
 <path fill="none" stroke="#ffdfa1" stroke-width="2" d="M22 34L37 42M18 49L39 58M19 94L38 90"/>
 """+_jewel(29,69,.79)
	return _mirror(half)+"""
 <path fill="url(#band)" d="M19 10Q56 17 93 10L92 28 56 36 20 28Z"/>
 <path fill="#182930" d="M24 16Q56 23 88 16V24L56 30 24 24Z"/>
 """+_jewel(56,24,1.01)+_glint(51,17,.76)
