extends Control

const CARD_WIDTH := 344.0
const MARGIN := 16.0
const INNER_WIDTH := CARD_WIDTH - 2.0 * MARGIN
const ICON := Rect2(MARGIN, 15, 44, 44)
const IVORY := Color("#e5decf")
const SILVER := Color("#bbc7ca")
const ASH := Color("#98a8ad")
const BRASS := Color("#b09a76")
const SEA := Color("#a3cbc8")
const AMBER := Color("#dfb78e")
const RULE := Color("#485458")

var page_width:=CARD_WIDTH
var inner_width:float:
	get:return page_width-2.*MARGIN
var heading_font: Font
var body_font: Font
var details: Dictionary = {}
var text_blocks: Array[Dictionary] = []
var icon_texture: Texture2D
var icon_region: Rect2
var keycap: Rect2
var state_mark: Vector2
var state_color: Color
var header_rule := 0.0
var chain_center_y := 0.0
var shatter_band := Rect2()
var metrics_top := 0.0
var metrics_bottom := 0.0
var two_metrics := false
var focus_top := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_NONE

func setup(heading: Font, body: Font) -> void:
	heading_font = heading
	body_font = body
	if not details.is_empty():
		arrange()

func display(data: Dictionary, source: Texture2D, region: Rect2) -> void:
	if details == data and icon_texture == source and icon_region == region:
		return
	details = data.duplicate()
	icon_texture = source
	icon_region = region
	if heading_font != null and body_font != null:
		arrange()

# Measure with the same shaped paragraph that will be drawn. Changing state text,
# wrapped focus effects, and the longer Space binding all affect the card geometry.
func add_text(caption: String, origin: Vector2, width: float, font: Font,
		font_size: int, tint: Color, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	if caption.is_empty():
		return 0.0
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.alignment = alignment
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(caption, font, font_size)
	text_blocks.append({"caption": caption, "paragraph": paragraph, "origin": origin, "tint": tint})
	return ceilf(paragraph.get_size().y)

func arrange() -> void:
	text_blocks.clear()
	var binding := str(details.get("binding", ""))
	var key_width := maxf(24, ceilf(body_font.get_string_size(binding, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 12)
	keycap = Rect2(page_width - MARGIN - key_width, ICON.position.y + 2, key_width, 22)
	var key_height := body_font.get_height(15)
	add_text(binding, Vector2(keycap.position.x, floorf(keycap.get_center().y - key_height * 0.5)),
			key_width, body_font, 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)

	var title_x := ICON.end.x + 12
	var title_height := add_text(str(details.get("title", "")), Vector2(title_x, 11),
			keycap.position.x - title_x - 8, heading_font, 21, IVORY)
	var state_y := maxf(36, 11 + title_height)
	state_color = SEA if details.get("ready", false) else AMBER
	state_mark = Vector2(title_x + 3, roundf(state_y + body_font.get_height(15) * 0.5))
	var status_height := add_text(str(details.get("state", "")), Vector2(title_x + 12, state_y),
			page_width - MARGIN - title_x - 12, body_font, 15, state_color)
	header_rule = maxf(ICON.end.y, state_y + status_height) + 10

	var y := header_rule + 9
	y += add_text(str(details.get("description", "")), Vector2(MARGIN, y), inner_width, body_font, 17, SILVER)
	var effects:=str(details.get("effects",""))
	if not effects.is_empty():
		y+=6.
		y+=add_text(effects,Vector2(MARGIN,y),inner_width,body_font,16,SEA)
	chain_center_y = 0.0
	if details.has("chain_count"):
		y += 6
		var count_label := "%d of %d targets in reach" % [details.chain_count, details.chain_limit]
		var label_height := add_text(count_label, Vector2(MARGIN, y), inner_width - 89, body_font, 15, SEA)
		chain_center_y = roundf(y + label_height * 0.5)
		y += label_height
	shatter_band = Rect2()
	if details.has("starfall"):
		y = shatter_reading(details.starfall,y+9.)
	var cost := str(details.get("cost", ""))
	var recharge := str(details.get("recharge", ""))
	metrics_top = 0.0
	if not cost.is_empty() or not recharge.is_empty():
		metrics_top = y + 9
		two_metrics = not cost.is_empty() and not recharge.is_empty()
		var column_width := (inner_width * 0.5 if two_metrics else inner_width) - 16
		var column_x := MARGIN + 9
		var metric_height := 0.0
		if not cost.is_empty():
			metric_height = metric("Cost", cost, column_x, column_width)
			column_x += inner_width * 0.5
		if not recharge.is_empty():
			metric_height = maxf(metric_height, metric("Recharge", recharge, column_x, column_width))
		metrics_bottom = metrics_top + metric_height + 12
		y = metrics_bottom

	var focus_text := str(details.get("focus", ""))
	focus_top = 0.0
	if not focus_text.is_empty():
		focus_top = y + 12
		var inset := MARGIN + 10
		var focus_width := inner_width - 10
		y = focus_top + add_text("Equipped focus", Vector2(inset, focus_top), focus_width, body_font, 14, BRASS)
		y += add_text(focus_text, Vector2(inset, y), focus_width, body_font, 16, IVORY)

	size = Vector2(page_width, ceilf(y + 14))
	queue_redraw()

func shatter_reading(card: Dictionary, top: float) -> float:
	var eligible := int(card.eligible)
	var marked := int(card.marked)
	var hits := int(card.hits)
	var bonus := String.num(float(card.bonus),2).trim_suffix(".0")
	var summary := "%d of %d %s" % [eligible,marked,"mark" if marked == 1 else "marks"]
	var seconds := "%.1f s" % float(card.remaining)
	var cue := ""
	match card.state:
		"blocked":
			cue = "%s. The launch window closes in %s." % [card.reason,seconds] if card.remaining > 0. else "%s. The launch window is closing." % card.reason
		"ready":
			if card.remaining > 0.:
				cue += "Cast within %s to land before the marks fade." % seconds
			else:
				cue += "Cast now. Less than 0.1 s remains before the window closes."
		"late": cue = "The marks will fade during the %.2f s descent. Reapply Frostbind (%s)." % [card.descent,card.get("mark_key","2")]
		"flight":
			cue = "Impact in %s at the locked point. " % seconds
			if hits == 0: cue += "No enemies are in the circle."
			elif eligible < marked: cue += "Some marks will expire before impact."
			elif marked == 0: cue += "No marks are in the circle."
			else: cue += "Marks still in the circle will shatter."
		"spent":
			summary = "%d %s shattered" % [eligible,"mark" if eligible == 1 else "marks"]
			cue = "The star struck %d %s at impact." % [hits,"enemy" if hits == 1 else "enemies"]
	var left := MARGIN + 9.
	var width := inner_width - 18.
	var y := top + 5.
	y += add_text(summary+"   ·   +"+bonus+" bonus damage",Vector2(left,y),width,body_font,16,IVORY)
	y += add_text(cue,Vector2(left,y+2.),width,body_font,15,SILVER)+7.
	shatter_band = Rect2(MARGIN,top,inner_width,y-top)
	return y

func metric(label: String, value: String, x: float, width: float) -> float:
	var y := metrics_top + 5
	var label_height := add_text(label, Vector2(x, y), width, body_font, 14, ASH)
	return label_height + add_text(value, Vector2(x, y + label_height - 1), width, body_font, 17, IVORY)

func plate(rect: Rect2, bevel: float, fill: Color, edge: Color) -> void:
	var p := rect.position
	var end := rect.end
	var corners := PackedVector2Array([p + Vector2(bevel, 0), Vector2(end.x - bevel, p.y),
		Vector2(end.x, p.y + bevel), end - Vector2(0, bevel), end - Vector2(bevel, 0),
		Vector2(p.x + bevel, end.y), Vector2(p.x, end.y - bevel), p + Vector2(0, bevel)])
	draw_colored_polygon(corners, fill)
	corners.append(corners[0])
	draw_polyline(corners, edge, 1.0, true)

func _draw() -> void:
	if text_blocks.is_empty():
		return
	var panel := Rect2(Vector2(1, 1), size - Vector2(3, 3))
	plate(Rect2(panel.position + Vector2(2, 3), panel.size), 7, Color("#04080bc4"), Color("#04080b60"))
	plate(panel, 7, Color("#0b1319fb"), Color("#7d796c"))
	plate(panel.grow(-3), 5, Color("#10191f"), Color("#364246"))
	draw_line(Vector2(10, 4), Vector2(92, 4), BRASS, 1)

	plate(ICON.grow(2), 3, Color("#151b20"), BRASS)
	if icon_texture != null:
		draw_texture_rect_region(icon_texture, ICON, icon_region)
	draw_rect(ICON, Color("#192127"), false, 1)
	plate(keycap, 3, Color("#222b2e"), Color("#706e61"))
	draw_line(keycap.position + Vector2(4, keycap.size.y - 3), keycap.end - Vector2(4, 3), RULE, 1)
	if not str(details.get("state", "")).is_empty():
		draw_colored_polygon(PackedVector2Array([state_mark + Vector2.UP * 3, state_mark + Vector2.RIGHT * 3,
			state_mark + Vector2.DOWN * 3, state_mark + Vector2.LEFT * 3]), state_color)
	draw_line(Vector2(MARGIN, header_rule), Vector2(page_width - MARGIN, header_rule), RULE, 1)
	if chain_center_y > 0.0:
		draw_chain_links(int(details.chain_count), int(details.chain_limit))
	if shatter_band.has_area():
		draw_rect(shatter_band,Color("#16262f"))
		draw_line(shatter_band.position+Vector2(1,4),Vector2(shatter_band.position.x+1,shatter_band.end.y-4),SEA.darkened(.29),2.)
	if metrics_top > 0:
		var band := Rect2(MARGIN, metrics_top, inner_width, metrics_bottom - metrics_top)
		draw_rect(band, Color("#182329"))
		if two_metrics:
			draw_line(Vector2(page_width * 0.5, metrics_top + 6),
					Vector2(page_width * 0.5, metrics_bottom - 6), RULE, 1)
	if focus_top > 0:
		draw_line(Vector2(MARGIN + 1, focus_top + 4), Vector2(MARGIN + 1, size.y - 18), BRASS.darkened(0.25), 2)
	for block in text_blocks:
		var paragraph: TextParagraph = block.paragraph
		paragraph.draw(get_canvas_item(), block.origin, block.tint)

func draw_chain_links(count: int, limit: int) -> void:
	var cursor := Vector2(page_width - MARGIN - 5 - 17 * (limit - 1), chain_center_y)
	for i in limit:
		var active := i < count
		if i > 0:
			draw_line(cursor - Vector2(12, 0), cursor - Vector2(5, 0), SEA if active else RULE, 1)
		var diamond := PackedVector2Array([cursor + Vector2.UP * 4, cursor + Vector2.RIGHT * 4,
				cursor + Vector2.DOWN * 4, cursor + Vector2.LEFT * 4])
		if active:
			draw_colored_polygon(diamond, SEA)
		diamond.append(diamond[0])
		draw_polyline(diamond, IVORY if active else RULE, 1, true)
		cursor.x += 17
