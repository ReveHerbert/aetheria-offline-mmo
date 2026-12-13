extends Control

const HARBOR := "res://realm.tscn"
const PAINTING := "res://art/blue_hour.png"
const Enamel=preload("res://code/mariner_ui.gd")
const INK := Color("#06112a")
const PAPER := Color("fbf6df")
const SILVER := Color("daecff")
const BRONZE := Enamel.BRASS

var panorama: Texture2D
var art_rect:=Rect2()
var title_font: Font
var body_font: Font
var veil: GradientTexture2D
var shade: GradientTexture2D
var status := "Opening the college gates"
var progress := 0.0
var retry: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or ("--qa" in args and "--crusher-qa" in args):
		get_tree().call_deferred("change_scene_to_file", HARBOR)
		return
	prepare_chart()
	# Present the blue hour before decoding the city and its cast.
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
	status = "Opening the college gates"
	# Keep one resident script before the threaded scene load. Loading
	# the two in reverse order duplicates its dependencies on shutdown.
	var realm_script = load("res://code/realm.gd")
	if realm_script == null:
		load_failed()
		return
	var harbor: PackedScene = await read_scene(HARBOR, 0.0, 0.1)
	if harbor == null:
		load_failed()
		return
	# Lysmer's twelve residents cover every Wizard look and ride all three
	# mount species.
	var models := PackedStringArray(["lysmer"])
	for look in realm_script.LOOKS.size():
		models.append("wizard%d" % look)
	models.append_array(["mount0","mount1"])
	var scenes := {}
	for i in models.size():
		var model := models[i]
		if model == "lysmer":
			status = "Preparing the waterfront"
		elif model.begins_with("wizard"):
			status = "Welcoming the wizards"
		else:
			status = "Preparing the stables"
		var start := lerpf(0.1, 1.0, float(i) / models.size())
		var end := lerpf(0.1, 1.0, float(i + 1) / models.size())
		var packed: PackedScene = await read_scene("res://assets/%s.scn" % model, start, end)
		if packed == null:
			load_failed()
			return
		scenes[model] = packed
	# Match World.instance on every visit. The walking Seadrake uses
	# the drake skeleton with its own skin and stride.
	scenes["mount2"]=scenes["mount0"]
	progress = 1.0
	status = "Entering Stillwater College"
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
	status = "The college could not be loaded."
	if not is_instance_valid(retry):
		retry = Button.new()
		retry.text = "Try again"
		retry.pressed.connect(open_harbor)
		add_child(retry)
	retry.custom_minimum_size=Vector2(116,34);retry.add_theme_font_override("font",body_font);Enamel.skin(retry,true,4.);_place_chart()
	retry.show()
	retry.grab_focus()
	queue_redraw()

func prepare_chart()->void:
	panorama=load(PAINTING)
	title_font=load("res://art/cinzel.ttf")
	body_font=load("res://art/sourcesans3.ttf")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.07,.26,.50,.92,1.])
	gradient.colors=PackedColorArray([Color(INK,.50),Color(INK,.44),Color(INK,.34),Color(INK,0.),Color(INK,0.),Color(INK,.14)])
	veil=GradientTexture2D.new()
	veil.gradient=gradient
	veil.width=512
	veil.height=2
	veil.fill_from=Vector2.ZERO
	veil.fill_to=Vector2.RIGHT
	var dusk:=Gradient.new()
	dusk.colors=PackedColorArray([Color(INK,0.),Color(INK,.78)])
	shade=GradientTexture2D.new()
	shade.gradient=dusk
	shade.width=2
	shade.height=256
	shade.fill_from=Vector2.ZERO
	shade.fill_to=Vector2.DOWN
	resized.connect(_place_chart)
	_place_chart()

func _place_chart()->void:
	# Keep the bell tower, title and crescent in the composition even on ultrawide monitors.
	var dimensions:=Vector2(1440.,810.)*minf(size.x/1440.,size.y/810.)
	art_rect=Rect2((size-dimensions)*.5,dimensions)
	if is_instance_valid(retry):
		retry.position=art_rect.position+Vector2(111.,736.)*dimensions.x/1440.
	queue_redraw()

func _ink(font:Font,pos:Vector2,text:String,px:int,hue:Color,span:float,alignment:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string_outline(font,pos,text,alignment,span,px,4,Color("#031017dd"))
	draw_string(font,pos,text,alignment,span,px,hue)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	if panorama==null or title_font==null or body_font==null or art_rect.size.x<=0.:return
	draw_texture_rect(panorama,art_rect,false)
	draw_texture_rect(veil,art_rect,false)
	draw_set_transform(art_rect.position,0.,Vector2.ONE*art_rect.size.x/1440.)
	# The compass and rays are aligned with the vertical axis of the chapter title.
	var at:=Vector2(282.,153.)
	for j in 56:
		var ray:=Vector2.from_angle(j*TAU/56.)
		var h:=44.+(13. if j%7==0 else 8. if j%2==0 else 2.)
		draw_line(at+ray*37.,at+ray*h,Color(BRONZE,.74),1.,true)
	Enamel.rose(self,at,43.)
	for side:float in [-1.,1.]:
		draw_colored_polygon(PackedVector2Array([at+Vector2(52.*side,0),at+Vector2(107.*side,-1.2),at+Vector2(182.*side,0),at+Vector2(107.*side,1.2)]),BRONZE)
		Enamel.gem(self,at+Vector2(107.*side,0),4.,Enamel.LIGHT)
		for hand:float in [-1.,1.]:
			Enamel.volute(self,at+Vector2(63.*side,1.*hand),Vector2(side,0),Vector2(0,hand),39.)
	_ink(title_font,Vector2(12.,256.),"World of",41,PAPER,540.,HORIZONTAL_ALIGNMENT_CENTER)
	_ink(title_font,Vector2(12.,340.),"Wizardry",83,PAPER,540.,HORIZONTAL_ALIGNMENT_CENTER)
	_ink(title_font,Vector2(12.,387.),"O N L I N E",32,Color("#d8eaff"),540.,HORIZONTAL_ALIGNMENT_CENTER)
	for sign_x:float in [-1.,1.]:
		draw_line(Vector2(282.+sign_x*106.,376.),Vector2(282.+sign_x*202.,376.),BRONZE,1.,true)
		Enamel.gem(self,Vector2(282.+sign_x*105.,376.),3.5,PAPER)
	draw_texture_rect(shade,Rect2(0.,512.,1440.,298.),false)
	var y:=678.
	var start:=111.
	var finish:=1329.
	var edge:=lerpf(start,finish,progress)
	_ink(title_font,Vector2(start,650.),"Stillwater College",27,PAPER,900.)
	_ink(body_font,Vector2(start,716.),status,23,Color.WHITE,840.)
	_ink(body_font,Vector2(finish-112.,716.),"%d %%"%floori(progress*100.),23,PAPER,112.,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(start,y),Vector2(finish,y),Color("#040f15"),8.)
	draw_line(Vector2(start,y),Vector2(finish,y),Color("#637c95"),3.)
	for stop in [start,finish]:
		Enamel.gem(self,Vector2(stop,y),6.,BRONZE)
	for tick in range(1,20):
		var x:=lerpf(start,finish,tick*.05)
		var d:=6. if tick%5==0 else 3.
		draw_line(Vector2(x,y-d),Vector2(x,y+d),BRONZE,1.)
	if progress>0.:
		draw_line(Vector2(start,y),Vector2(edge,y),SILVER,2.)
		draw_circle(Vector2(edge,y),9.,INK,true,-1,true)
		Enamel.gem(self,Vector2(edge,y),7.)
	draw_set_transform(Vector2.ZERO)
