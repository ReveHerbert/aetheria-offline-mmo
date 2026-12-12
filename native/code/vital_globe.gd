extends Control

const CASTING = preload("res://code/vital_globe.gdshader")
const INSCRIPTION = preload("res://art/cinzel.ttf")

var _mana := false
var _has_reading := false
var _target := 1.0
var _visible_level := 1.0
var _current := -1
var _maximum := -1
var _face := ColorRect.new()
var _amount := Label.new()
var _nameplate := Label.new()
var _casting := ShaderMaterial.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_casting.shader = CASTING
	_face.material = _casting
	add_child(_face)
	for line in [_amount, _nameplate]:
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_theme_font_override("font", INSCRIPTION)
		line.add_theme_color_override("font_outline_color", Color("#111719"))
		line.add_theme_color_override("font_shadow_color", Color("#101319"))
		line.add_theme_constant_override("shadow_offset_y", 1)
		_face.add_child(line)
	_amount.add_theme_constant_override("outline_size", 2)
	_amount.add_theme_color_override("font_color", Color("#f1e8da"))
	_nameplate.add_theme_constant_override("outline_size", 1)
	_nameplate.add_theme_color_override("font_color", Color("#cad6d8"))
	resized.connect(_arrange)
	set_process(false)
	configure(false)

func configure(is_mana: bool) -> void:
	_mana = is_mana
	_casting.set_shader_parameter("is_mana", _mana)
	_nameplate.text = "MANA" if _mana else "ARMOUR"
	_describe()

func set_value(current: float, maximum: float) -> void:
	var fraction := clampf(current / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	var count := roundi(clampf(current, 0.0, maxf(0.0, maximum)))
	var limit := maxi(0, roundi(maximum))
	if count != _current or limit != _maximum:
		_current = count
		_maximum = limit
		_amount.text = str(count)
		_describe()
	if not _has_reading:
		_has_reading = true
		_visible_level = fraction
		_casting.set_shader_parameter("fill_level", fraction)
	if fraction != _target:
		_target = fraction
		set_process(absf(_target - _visible_level) > 0.0001)

func _describe() -> void:
	var vital := "Mana" if _mana else "Armoured health"
	tooltip_text = "%s\n%d / %d" % [vital, _current, _maximum] if _has_reading or _current >= 0 else vital

func _process(delta: float) -> void:
	var response := 15.0 if _target < _visible_level else 10.0
	_visible_level = lerpf(_visible_level, _target, 1.0 - exp(-response * delta))
	if absf(_target - _visible_level) < 0.0005:
		_visible_level = _target
		set_process(false)
	_casting.set_shader_parameter("fill_level", _visible_level)

func _arrange() -> void:
	var d := minf(size.x, size.y)
	_face.position = (size - Vector2(d, d)) * 0.5
	_face.size = Vector2(d, d)
	_amount.add_theme_font_size_override("font_size", maxi(9, roundi(d * 0.179)))
	_nameplate.add_theme_font_size_override("font_size", maxi(7, roundi(d * 0.095)))
	_amount.position = Vector2(0, roundf(d * 0.306))
	_amount.size = Vector2(d, roundf(d * 0.295))
	_nameplate.position = Vector2(0, roundf(d * 0.735))
	_nameplate.size = Vector2(d, roundf(d * 0.170))
