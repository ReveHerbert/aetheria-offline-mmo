extends RefCounted

# Surface light only. The original lighting and shadows keep using layer 1.
# In camera space the key stays on the embroidery through a full orbit.
const PLAYER:=1<<17
const BEAST:=1<<18

static func dress(root:Node3D,mask:int=PLAYER)->void:
	if root is GeometryInstance3D:root.layers|=mask
	for part:GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		part.layers|=mask

# A small, steady pool below the staff. No shadow map or screen effect.
static func lantern(wizard:Node3D)->void:
	var light:=OmniLight3D.new()
	light.name="TravelLight"
	light.position=Vector3(0.,1.14,-.38)
	light.light_energy=2.1
	light.light_specular=.18
	light.omni_range=1.84
	light.light_color=Color("ffcd82")
	light.light_volumetric_fog_energy=0.
	light.light_indirect_energy=0.
	wizard.add_child(light)

static func install(camera:Camera3D)->void:
	_lamp(camera,"Candle",Color("ffdaa2"),2.56,Vector3(7.,-51.,0.),PLAYER)
	_lamp(camera,"Seaglass",Color("8effeb"),2.87,Vector3(-19.,113.,0.),PLAYER|BEAST)

static func _lamp(camera:Camera3D,id:String,tint:Color,power:float,aim:Vector3,mask:int)->void:
	var lamp:=DirectionalLight3D.new()
	lamp.name=id
	lamp.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	lamp.shadow_enabled=false
	lamp.light_cull_mask=mask
	lamp.light_color=tint
	lamp.light_energy=power
	lamp.light_indirect_energy=0.
	lamp.light_volumetric_fog_energy=0.
	lamp.light_specular=.46
	lamp.rotation_degrees=aim
	camera.add_child(lamp)
