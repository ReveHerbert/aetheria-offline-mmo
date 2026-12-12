extends RefCounted

# A close inspection of a living creature. Always track the actual
# chest clip, throw of the neck and cornea. Framing never animates
# or relocates the actor. Return to the ordinary lens on movement.
const King:=preload("res://code/drowned_king.gd")
var EYE:=King.relative(Vector3(-.246,2.748,1.98))
var NOSE:=King.relative(Vector3(-.081,2.237,2.32))
var CROWN:=King.relative(Vector3(-.236,3.184,1.38))
var lens:=CameraAttributesPractical.new()
var original:CameraAttributes
var enabled:=false

func focus(camera:Camera3D,target:Vector3,power:float,background:float=1.)->void:
	if power<.002 or DisplayServer.get_name()=="headless":
		clear(camera)
		return
	if not enabled:
		original=camera.attributes
		lens.dof_blur_far_enabled=true
		lens.dof_blur_near_enabled=false
		camera.attributes=lens
		enabled=true
	var distance:=maxf(.125,-camera.to_local(target).z)
	lens.dof_blur_far_distance=distance+background
	lens.dof_blur_far_transition=2.3+1.66*background
	lens.dof_blur_amount=power

func clear(camera:Camera3D)->void:
	if not enabled:return
	enabled=false
	camera.attributes=original

func portrait(subject:Node3D,watch:Node,t:float,full:float,offset:float=0.)->Transform3D:
	# Two gentle pulls separated by a pause for the exhalation.
	var close:=smoothstep(.163,3.81,t)
	var chest:=smoothstep(3.49,5.98,t)
	var iris:Vector3=watch.landmark(EYE)
	var nose:Vector3=watch.landmark(NOSE)
	var mask:Vector3=iris.lerp(nose,.14)
	var throat:Vector3=watch.landmark(CROWN).lerp(nose,.451)
	var centre:=subject.to_global(Vector3(0.,2.223,-.245))
	var aim:=iris.lerp(mask,close).lerp(throat,chest).lerp(centre,full)
	var azimuth:=1.133+.27*sin(t*.71)-.22*close+.39*chest
	azimuth=lerpf(azimuth,1.19,full)+offset
	var pitch:=lerpf(.055,.014,close)+.08*chest+.014*full
	var axis:=Vector3(-sin(azimuth)*cos(pitch),sin(pitch),cos(azimuth)*cos(pitch))
	var reach:=.557*pow(4.61,close)+1.397*chest
	var eye:=aim+subject.global_basis.orthonormalized()*axis*lerpf(reach,10.81,full)
	return Transform3D(Basis.IDENTITY,eye).looking_at(aim,Vector3.UP)
