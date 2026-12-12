extends RefCounted

# The optional meshes come from the same three procedural sculptors as the
# runtime fallback. Only rest geometry and shared materials are reused.
const W=preload("res://code/whitecap_wyrm.gd")
const D=preload("res://code/storm_drake.gd")
const S=preload("res://code/brine_serpent.gd")

static func prepare(model:String)->void:
	match model:
		"beastW":
			if not W.flight_rig.is_empty():return
		"beastD":
			if not D.castings.is_empty():return
		"beastS":
			if not S.parts.is_empty():return
		_:return
	var path:="res://assets/encounter_%s.res"%model
	if not ResourceLoader.exists(path):return
	var source:=load(path) as Resource
	if not source or source.get_meta("model","")!=model:return
	var parts=source.get_meta("parts",null)
	match model:
		"beastW":
			if not parts is Array or parts.size()!=3 or not parts.all(func(m):return m is ArrayMesh):return
			var pearl=source.get_meta("pearl",null)
			var silk=source.get_meta("silk",null)
			if not pearl is ShaderMaterial or not silk is ShaderMaterial:return
			W.pearl=pearl
			W.silk=silk
			W.flight_rig.assign(parts)
		"beastD":
			if not parts is Dictionary or parts.size()!=7 or not source.get_meta("jaw",null) is ArrayMesh:return
			D.patina=D._skin(false)
			D.mandible=source.get_meta("jaw")
			D.castings=parts
		"beastS":
			if not parts is Dictionary or parts.size()!=3 or not source.get_meta("jaw",null) is ArrayMesh or not source.get_meta("skull",null) is ArrayMesh:return
			S.ink=S._skin(true)
			S.skull=source.get_meta("skull")
			S.jaw=source.get_meta("jaw")
			S.parts=parts
