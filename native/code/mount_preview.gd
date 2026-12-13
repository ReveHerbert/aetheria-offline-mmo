extends RefCounted

# Aim height, rise per unit of distance, minimum distance for the vertical
# silhouette, and swept radius. The two menus give the same mount different
# amounts of horizontal space. Fit the full rotation once, without pulsing
# the camera as the player drags or the creature breathes.
const FRAME := [
	Vector4(1.82,.11,14.2,5.60),
	Vector4(1.02,.265,6.8,3.54),
	Vector4(1.23,.14,9.65,3.54),
	Vector4(1.03,.21,11.38,6.21),
	Vector4(2.01,.23,9.1,2.41),
	Vector4(0.85,0.18,5.39,3.08), # 5
	Vector4(0.96,0.19,5.85,2.65), # 6
	Vector4(0.71,0.18,6.11,2.64), # 7
	Vector4(0.77,0.18,5.24,2.88), # 8
	Vector4(0.87,0.17,5.71,2.41), # 9
	Vector4(0.72,0.17,5.19,2.24), # 10
	Vector4(0.89,0.187,5.73,2.12), # 11
	Vector4(1.28,0.178,7.78,4.07), # 12
	Vector4(1.33,0.166,7.75,4.01), # 13
	Vector4(1.39,0.167,7.64,3.69), # 14
	Vector4(1.10,0.224,6.97,3.77), # 15
	Vector4(1.29,0.182,9.41,5.01), # 16
	Vector4(1.51,0.218,8.10,4.27), # 17
	Vector4(1.63,0.221,8.65,3.87), # 18
	Vector4(0.78,0.265,7.13,2.64), # 19
	Vector4(0.64,0.21,7.11,3.07), # 20
	Vector4(0.86,0.218,7.42,2.85), # 21
	Vector4(1.17,0.153,7.16,3.75), # 22
	Vector4(1.32,0.102,9.37,3.46), # 23
	Vector4(1.39,0.127,9.05,3.63), # 24
	Vector4(0.71,0.148,6.80,2.90), # 25
	Vector4(1.02,0.17,5.66,1.98), # 26
	Vector4(1.87,0.18,8.92,2.32), # 27
	Vector4(0.80,0.22,7.26,3.11), # 28
	Vector4(0.85,0.125,8.21,4.11), # 29
	Vector4(1.34,.174,6.42,2.4),
	Vector4(1.16,.22,7.44,3.14),
	Vector4(1.23,.174,6.65,2.8),
	Vector4(1.03,.295,7.84,3.98),
	Vector4(1.78,.169,8.94,2.51),
	Vector4(.88,.315,10.45,4.47),
	Vector4(1.83,.17,9.34,2.65),
]

static func place(camera:Camera3D, size:Vector2i, mount:int, zoom:=1.,scale_factor:=1.) -> void:
	var spec:Vector4=FRAME[mount]
	if mount in preload("res://code/mount_stature.gd").DRAGONS:
		spec.x+=.22
		spec.z+=2.2
		spec.w=maxf(spec.w+1.12,6.85 if mount==0 else (6.34 if mount==16 else 5.96))
	var center:=Vector3(0,spec.x*scale_factor,0)
	var slope:=tan(deg_to_rad(camera.fov*.5))*float(size.x)/maxi(1,size.y)*.9
	var distance:=maxf(spec.z,spec.w*sqrt(1.+1./(slope*slope)))*scale_factor
	camera.far=maxf(32.,distance*zoom+spec.w*scale_factor+3.)
	camera.position=center+Vector3(0,spec.y,1.)*distance*zoom
	camera.look_at(center)
