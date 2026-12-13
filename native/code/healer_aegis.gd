extends MeshInstance3D

# The outlines use the spell painter's 100-unit coordinates. A cambered
# enamel face and three rings of bevels share the same six heraldic designs.
const Art:=preload("res://code/spell_art.gd")
const CUTS:=[
	[50,7, 62,15, 73,18, 85,19, 84,39, 78,59, 67,77, 50,93, 33,77, 22,59, 16,39, 15,19, 27,18, 38,15],
	[50,5, 61,17, 85,11, 80,34, 91,30, 80,61, 72,58, 70,78, 50,93, 29,78, 26,58, 20,62, 10,30, 19,34, 15,12, 37,17],
	[50,5, 82,26, 84,54, 73,77, 50,92, 26,77, 16,54, 18,26],
	[50,8, 63,16, 75,20, 84,19, 92,14, 82,45, 70,69, 61,83, 50,93, 39,83, 30,69, 18,45, 8,14, 16,19, 25,20, 37,16],
	[50,6, 65,19, 78,17, 85,21, 86,31, 84,41, 85,57, 78,71, 66,83, 50,92, 34,83, 22,71, 15,57, 16,41, 14,31, 15,21, 22,17, 35,19],
	[50,7, 70,18, 89,26, 84,50, 77,68, 66,81, 50,93, 34,81, 23,68, 16,50, 11,26, 30,18]
]
static var _cache:={}
var _game
var _record:Dictionary
var _battle:=false

static func cast(g,path:int)->void:
	var id:=clampi(path,0,5)
	if not _cache.has(id):_cache[id]=_forge(id)
	var shield:=new()
	shield.name="HealerAegis"
	shield.mesh=_cache[id]
	shield.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	shield._game=g
	shield._battle=g.arena.state=="battle"
	var group:Node3D=g.magic.group(3.)
	shield._record=g.magic.flashes.back()
	group.add_child(shield)
	shield._pose()

static func _forge(id:int)->ArrayMesh:
	var points:=PackedVector2Array()
	for i in range(0,CUTS[id].size(),2):
		points.append(Vector2(CUTS[id][i],CUTS[id][i+1])*.01-Vector2(.5,.5))
	var result:=ArrayMesh.new()
	var n:=points.size()
	var gold:=id in [1,2,4]
	var jewel:=Color.from_string("#"+str(Art.SWATCH[6+id][2]),Color.WHITE)
	for enamel:bool in [true,false]:
		var radius:Array=[0.,.39,.71,.93,1.] if enamel else [1.,1.025,1.067,1.088,1.074]
		var depth:Array=[.128,.112,.071,.032,.019] if enamel else [.019,.039,.037,.008,-.032]
		var metals:=[jewel*.49,Color.WHITE,Color("ffde86" if gold else "bbfaff"),Color("865129" if gold else "397799"),jewel*.39]
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring in radius.size():
			for j in n:
				var p:Vector2=points[j]*radius[ring]
				var shade:Color=Color.WHITE if enamel else metals[ring]
				shade.a=1.
				surface.set_color(shade)
				surface.set_uv(p+Vector2(.5,.5))
				surface.set_normal(Vector3(p.x,-p.y,1.).normalized())
				surface.add_vertex(Vector3(p.x,-p.y,depth[ring]))
				if ring==0:continue
				var a:=(ring-1)*n+j
				var b:=(ring-1)*n+(j+1)%n
				for k:int in [a,a+n,b+n]:surface.add_index(k)
				if ring>1 or not enamel:
					for k:int in [a,b+n,b]:surface.add_index(k)
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo=true
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color=Color(1.,1.,1.,.88 if enamel else 1.)
		if enamel:
			var crest:Texture2D=Art.icon(6,4,id)
			# A 3D material samples the entire backing texture, not the 2D icon region.
			if crest is AtlasTexture:
				var scale_uv:Vector2=crest.region.size/crest.atlas.get_size()
				var start_uv:Vector2=crest.region.position/crest.atlas.get_size()
				material.albedo_texture=crest.atlas
				material.uv1_scale=Vector3(scale_uv.x,scale_uv.y,1.)
				material.uv1_offset=Vector3(start_uv.x,start_uv.y,0.)
				material.texture_repeat=false
			else:
				material.albedo_texture=crest
		surface.set_material(material)
		surface.commit(result)
	return result

func _process(_delta:float)->void:
	if not is_instance_valid(_game):return
	if _battle and (_game.arena.units.is_empty() or _game.arena.units[0].shield<=0. or _game.arena.units[0].hp<=0.):
		visible=false
		set_process(false)
		return
	_pose()

func _pose()->void:
	var camera:Camera3D=_game.world.camera
	var left:float=maxf(.0,_record.left)
	var t:=3.-left
	var raise:=smoothstep(.0,.21,t)
	var size:float=(.57+.29*raise)*(.54+.46*smoothstep(.0,.33,left))
	var pivot:Vector3=_game.player.global_position+Vector3.UP*(1.12+_game.leap.height if not _game.riding else 2.67)
	var facing:Basis=camera.global_basis
	var dist:=pivot.distance_to(camera.global_position)
	var strength:=smoothstep(1.35,2.4,dist)*smoothstep(.0,.24,left)*smoothstep(.0,.1,t)
	visible=strength>.015
	if not visible:return
	transparency=1.-strength
	var offset:Vector3=-facing.x*(.72+.05*cos(t*3.))+facing.z*.12+Vector3.UP*(.048*sin(4.*t)-.25*(1.-raise))
	var swivel:=Basis(Vector3.UP,.23+sin(t*3.6)*.16+(1.-raise)*.97)
	global_transform=Transform3D((facing*swivel).scaled(Vector3.ONE*size),pivot+offset)

