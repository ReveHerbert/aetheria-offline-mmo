extends Control

const HARBOR := "res://realm.tscn"
const PAINTING := "res://art/passage_lysmer.webp"
const INK := Color("#0a1119")
const PAPER := Color("#e3e1d8")
const SILVER := Color("#adbdc5")
const BRONZE := Color("#9b8866")

var panorama: Texture2D
var wordmark: Texture2D
var title_font: Font
var body_font: Font
var veil: GradientTexture2D
var status := "Opening the harbor"
var progress := 0.0
var retry: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or ("--qa" in args and "--crusher-qa" in args):
		get_tree().call_deferred("change_scene_to_file", HARBOR)
		return
	panorama = load(PAINTING)
	wordmark = load("res://art/world_of_wizard_gang.webp")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	title_font = load("res://art/cinzel.ttf")
	body_font = load("res://art/sourcesans3.ttf")
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.62, 0.91, 1.0])
	gradient.colors = PackedColorArray([INK, Color(INK, 0.19), Color(INK, 0), Color(INK, 0), INK])
	veil = GradientTexture2D.new()
	veil.gradient = gradient
	veil.fill_from = Vector2(0, 1)
	veil.fill_to = Vector2(0, 0)
	resized.connect(queue_redraw)
	queue_redraw()
	# Present the harbor painting before decoding the city and its cast.
	await RenderingServer.frame_post_draw
	if "--qa" in OS.get_cmdline_user_args() and "--arrival-qa" in OS.get_cmdline_user_args():
		var trial = load("res://tests/arrival_trial.gd")
		if not await trial.capture(get_window(), OS.get_cmdline_user_args()):
			push_error("The arrival frame could not be verified.")
			get_tree().quit(1)
			return
		if "--arrival-only" in OS.get_cmdline_user_args():
			get_tree().quit()
			return
	open_harbor()

# Only one PackedScene is in flight. Its loader fraction fills its own segment
# of the bar, and a completed resource stays alive for the city's first frame.
func read_scene(path: String, start: float, end: float) -> PackedScene:
	progress = start
	queue_redraw()
	if ResourceLoader.load_threaded_request(path, "PackedScene", false) != OK:
		return null
	var fraction := []
	await get_tree().process_frame
	var state := ResourceLoader.load_threaded_get_status(path, fraction)
	while state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if not fraction.is_empty():
			var next := lerpf(start, end, clampf(float(fraction[0]), 0.0, 1.0))
			if next > progress:
				progress = next
				queue_redraw()
		await get_tree().process_frame
		state = ResourceLoader.load_threaded_get_status(path, fraction)
	if state in [ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_FAILED]:
		return ResourceLoader.load_threaded_get(path) as PackedScene
	return null

func open_harbor() -> void:
	if is_instance_valid(retry):
		retry.hide()
	status = "Opening the harbor"
	var harbor: PackedScene = await read_scene(HARBOR, 0.0, 0.1)
	if harbor == null:
		load_failed()
		return
	# Lysmer's twelve residents cover every Wizard look and ride all three
	# mount species. The realm script is already resident through harbor.
	var realm_script = load("res://code/realm.gd")
	var models := PackedStringArray(["lysmer"])
	for look in realm_script.LOOKS.size():
		models.append("wizard%d" % look)
	for mount in realm_script.MOUNTS.size():
		models.append("mount%d" % mount)
	var scenes := {}
	for i in models.size():
		var model := models[i]
		if model == "lysmer":
			status = "Loading the waterfront"
		elif model.begins_with("wizard"):
			status = "Loading the harbor residents"
		else:
			status = "Loading the mounts"
		var start := lerpf(0.1, 1.0, float(i) / models.size())
		var end := lerpf(0.1, 1.0, float(i + 1) / models.size())
		var packed: PackedScene = await read_scene("res://assets/%s.scn" % model, start, end)
		if packed == null:
			load_failed()
			return
		scenes[model] = packed
	progress = 1.0
	status = "Entering Lysmer"
	queue_redraw()
	await RenderingServer.frame_post_draw
	var realm = harbor.instantiate()
	if realm == null:
		load_failed()
		return
	realm.world.cached_scenes = scenes
	if get_tree().change_scene_to_node(realm) != OK:
		realm.free()
		load_failed()

func load_failed() -> void:
	status = "The harbor could not be loaded."
	if not is_instance_valid(retry):
		retry = Button.new()
		retry.text = "Try again"
		retry.pressed.connect(open_harbor)
		add_child(retry)
	retry.position = Vector2(size.x * 0.086, size.y * 0.89)
	retry.show()
	retry.grab_focus()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	if panorama == null or title_font == null or body_font == null:
		return
	var width := size.x
	var art_height := width * panorama.get_height() / panorama.get_width()
	var art := Rect2(0, size.y * 0.47 - art_height * 0.5, width, art_height)
	draw_texture_rect(panorama, art, false)
	draw_texture_rect(veil, art, false)
	var left := roundf(width * 0.086)
	var bottom := roundf(size.y * 0.785)
	# Place the silver lettering in the open sky beyond the last stone arch.
	var seal_width := minf(.434 * width, .90 * size.y)
	var seal_size := Vector2(seal_width, seal_width * wordmark.get_height() / wordmark.get_width())
	var seal_at := Vector2(width * .747, size.y * .365) - seal_size * .5
	draw_texture_rect(wordmark, Rect2(seal_at + Vector2(0., 2.), seal_size), false, Color(INK,.87))
	draw_texture_rect(wordmark, Rect2(seal_at,seal_size), false)
	draw_string(title_font, Vector2(left - 2, bottom), "Lysmer", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, PAPER)
	var right := width - left
	var y := bottom + 30.0
	draw_line(Vector2(left, y), Vector2(right, y), Color("#32404a"), 1)
	if progress > 0.0:
		draw_line(Vector2(left, y), Vector2(lerpf(left, right, progress), y), BRONZE, 2)
	draw_string(body_font, Vector2(left, y + 31), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, SILVER)
