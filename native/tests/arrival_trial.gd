extends RefCounted

static func capture(window: Window, args: PackedStringArray) -> bool:
	var requested := Vector2i.ZERO
	var capture_dir := ""
	for arg in args:
		if arg.begins_with("--capture="):
			capture_dir = arg.trim_prefix("--capture=")
		if arg.begins_with("--layout-size="):
			var dims := arg.trim_prefix("--layout-size=").split("x")
			if dims.size() != 2 or not dims[0].is_valid_int() or not dims[1].is_valid_int():
				return false
			requested = Vector2i(int(dims[0]), int(dims[1]))
	if capture_dir.is_empty() or requested.x < 1 or requested.y < 1:
		return false
	window.mode = Window.MODE_WINDOWED
	await window.get_tree().process_frame
	window.size = requested
	var deadline := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < deadline:
		await RenderingServer.frame_post_draw
		if window.size != requested or DisplayServer.window_get_size() != requested:
			continue
		var frame := window.get_texture().get_image()
		if frame == null or frame.get_size() != requested:
			continue
		# The portrait places the Wizard in shadow against a bright seaward sky.
		var cloak := frame.get_pixelv(Vector2i(Vector2(requested) * Vector2(0.28, 0.68)))
		var sky := frame.get_pixelv(Vector2i(Vector2(requested) * Vector2(0.83, 0.18)))
		if sky.get_luminance() - cloak.get_luminance() < 0.12:
			continue
		if frame.save_png(capture_dir.path_join("Winterglass-Arrival.png")) != OK:
			return false
		print("ARRIVAL_FRAME ", requested.x, "x", requested.y)
		return true
	return false
