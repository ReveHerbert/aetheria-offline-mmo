extends SceneTree
var g
var folder:=OS.get_environment("APPDATA")
func _initialize():
	if not folder.replace("\\","/").contains("/work/v7/light/") or not ProjectSettings.globalize_path("user://").replace("\\","/").begins_with(folder.replace("\\","/")+"/") or FileAccess.file_exists("user://lysmer.cfg") or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
		quit(3)
		return
	root.set_flag(Window.FLAG_NO_FOCUS,true)
	root.position=Vector2i(-7300,-7300)
	root.set_flag(Window.FLAG_BORDERLESS,true)
	root.size=Vector2i(1440,810)
	call_deferred("_start")
func _start():
	g=load("res://realm.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	if not g.free_flight:quit(3);return
	g.set_camera_view(false)
	g.hud.open("stable")
	await process_frame
	var b=g.hud.modal.find_child("TideStables",true,false)
	for i in 4:await process_frame
	b.picture.resized.disconnect(b.resize_preview)
	b.preview.size=Vector2i(432,432)
	# Cool fill against the bronze rim light, to bring out darker faces.
	b.camera.environment.ambient_light_energy=.62
	var eye:=DirectionalLight3D.new()
	eye.rotation_degrees=Vector3(-16,18,0)
	eye.light_color=Color("#b8e3f2")
	eye.light_energy=1.36
	b.preview.add_child(eye)
	var rim:=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-16,208,0)
	rim.light_color=Color("#ffd989")
	rim.light_energy=1.55
	b.preview.add_child(rim)
	# Keep the focus on the beast, without the stable pool in miniature.
	for child in b.preview.get_children():
		if child is MeshInstance3D:child.hide()
	var sheet=Image.create(7*144,6*144,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("#10212b"))
	for id in framing.size():
		var aim=framing[id]
		b.camera.fov=30.
		b.show_mount(id)
		eye.light_energy=.33 if id in [1,3,7,9,13,14,15,26,31] else 1.36
		rim.light_color=Color("#78f1da") if id in [0,2,12,16,19,21,24,29,32] else Color("#ffcf85")
		b.turntable.rotation.y=1.04
		b.zoom=.81
		b.frame()
		var p:=Vector2(aim[0],aim[1])*(432./182.)
		var target:Vector3=b.camera.project_ray_normal(p)
		b.camera.look_at(b.camera.global_position+target)
		b.camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(15.))*aim[2]/182.))
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		var art=b.preview.get_texture().get_image()
		art.convert(Image.FORMAT_RGBA8)
		art.resize(144,144,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(art,Rect2i(0,0,144,144),Vector2i((id%7)*144,id/7*144))
		print("PLATE ",id)
	var code=sheet.save_png(folder.path_join("stable_folio.png"))
	g.end_session(0 if code==OK else 3)

# Aim points and lens widths authored against a 182-unit square view
# of the idle rig at 30 degrees. This bakes the stable into a single page
# without loading any of the other 36 rigs while the player is browsing.
const framing:=[
	[136,91,50],[112,80,66],[139,85,52],[113,88,55],[131,74,97],
	[130,80,64],[142,76,80],[137,71,66],[135,78,79],[154,73,81],
	[155,71,75],[156,68,82],[135,87,47],[140,88,51],[137,91,50],
	[141,86,49],[141,86,56],[106,76,64],[110,70,77],[148,96,59],
	[141,86,63],[150,88,63],[117,90,68],[114,88,79],[135,100,66],
	[111,81,86],[137,69,90],[131,69,99],[128,93,71],[95,89,84],
	[134,62,81],[110,90,84],[129,74,81],[109,90,77],[127,71,95],
	[116,90,81],[123,79,91]
]
