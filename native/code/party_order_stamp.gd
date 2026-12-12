extends RefCounted

# Independent keyboard and pointer targets inset into one forged command plate.
static func draw(button: BaseButton, heading: Font, body: Font, key: String, verb: String,
		tint: Color, active: bool) -> void:
	var over := button.is_hovered() and not button.disabled
	var focused := button.has_focus()
	var pressed := button.get_draw_mode() in [BaseButton.DRAW_PRESSED,BaseButton.DRAW_HOVER_PRESSED]
	var ink := Color("#10181e")
	var silver := Color("#acb9bf")
	var area := Rect2(Vector2(1,2),button.size-Vector2(2,4))
	if over or focused or active:
		button.draw_rect(area,Color("#24343d") if over or focused else Color("#1a2931"))
	if focused or over:
		button.draw_rect(area,silver if focused else tint.darkened(.24),false,1.)
	var shift := Vector2.DOWN if pressed else Vector2.ZERO
	var key_box := Rect2(Vector2(5,6)+shift,Vector2(17,17))
	button.draw_rect(key_box,ink)
	button.draw_rect(key_box,tint.darkened(.24 if active or focused else .49),false,1.)
	button.draw_string(heading,key_box.position+Vector2(0,13),key,HORIZONTAL_ALIGNMENT_CENTER,17.,13,
			silver if button.disabled else Color("#eee5d5"))
	var text_color := Color("#91a0a8") if button.disabled else Color("#e6decb") if over or active else silver
	button.draw_string(body,Vector2(47,20)+shift,verb,HORIZONTAL_ALIGNMENT_LEFT,button.size.x-49.,15,text_color)
