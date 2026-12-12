extends RefCounted

# Read only the chosen court. No work at startup, in saved games or on later visits.
# Missing or stale resources leave the existing generator in charge.
# Rebuild these assets and bump this tag when the shore geometry changes.
const REVISION:="53896FC53E17"
static func read(id:int,rock:Color,glow:Color,folder:String="res://art/berths")->ArrayMesh:
	var path:=folder.path_join("berth_%02d.res"%id)
	if not ResourceLoader.exists(path,"ArrayMesh"):return null
	var mesh:=ResourceLoader.load(path,"ArrayMesh") as ArrayMesh
	if mesh==null or mesh.get_surface_count()!=1:return null
	if mesh.get_meta("berth_revision","")!=REVISION:return null
	if mesh.get_meta("berth_id",-1)!=id or mesh.get_meta("berth_rock",null)!=rock or mesh.get_meta("berth_glow",null)!=glow:return null
	var mat:=mesh.surface_get_material(0) as ShaderMaterial
	if mat==null or mat.shader!=preload("res://code/reaches_masonry.gdshader"):return null
	if mat.get_shader_parameter("slate")!=preload("res://art/slate.webp") or mat.get_shader_parameter("etch")!=preload("res://art/etching.webp"):return null
	return mesh
