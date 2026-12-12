extends RefCounted

# A sheet is shared by the large paintings and the smaller, subject-centered
# cuts in the destination list. The UI owns the texture references, so closing
# the journal releases any sheets the next screen doesn't use.
# Focus of each miniature, from the nearest claw to the eye in the ice.
const SUBJECTS := [.694,.724,.728,.646,.713,.662,.754,.687,.681,
	.718,.704,.686,.661,.519,.670,.734,.71,.677,.718,.728,.712]

static func path_for(site:int) -> String:
	if site>=18:return "res://art/leviathan_%d.png"%site
	return "res://art/horizons_%d.png" % (site/3)

static func painting(site:int) -> AtlasTexture:
	if site<0 or site>=SUBJECTS.size():return null
	var path:=path_for(site)
	if not ResourceLoader.exists(path,"Texture2D"):return null
	var sheet:=load(path) as Texture2D
	if site>=18:
		var frame:=AtlasTexture.new()
		frame.atlas=sheet
		frame.region=Rect2(0.,0.,sheet.get_width(),sheet.get_height())
		frame.filter_clip=true
		return frame
	return cut(sheet,site%3)

static func cut(sheet:Texture2D,index:int) -> AtlasTexture:
	if not sheet or index<0 or index>2:return null
	var height:=sheet.get_height()/3.
	var top:=roundi(index*height)
	var bottom:=roundi((index+1)*height)
	# Keep filter taps inside this painting, away from the adjacent horizon.
	var trim:=maxi(4,ceili(.016*height))
	if bottom-top<=trim*2 or sheet.get_width()<=trim*2:return null
	var region:=AtlasTexture.new()
	region.atlas=sheet
	region.region=Rect2(trim,top+trim,sheet.get_width()-2*trim,bottom-top-2*trim)
	region.filter_clip=true
	return region

static func thumbnail(art:AtlasTexture,site:int) -> AtlasTexture:
	var v:=art.region
	var w:=minf(v.size.x,roundf(v.size.y*55./41.))
	var x:=clampf(roundf(v.size.x*SUBJECTS[site]-w*.5),0.,v.size.x-w)
	var tile:=AtlasTexture.new()
	tile.atlas=art.atlas
	tile.region=Rect2(v.position.x+x,v.position.y,w,v.size.y)
	tile.filter_clip=true
	return tile

# Panoramas keep a full-height subject on the right, with text on the
# shadowed approach. The left edge of an inset image disappears in the ink.
static func mount(view:TextureRect,art:AtlasTexture,offset:=.0) -> void:
	view.texture=art
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.set_anchor(SIDE_LEFT,offset,true)

static func wash(inset:=.0) -> GradientTexture2D:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,maxf(.17,inset+.015),lerpf(inset,1.,.352),lerpf(inset,1.,.582),1.])
	g.colors=PackedColorArray([Color("#08121a"),Color("#08121a") if inset>.0 else Color("#08121ac5"),Color("#08121a8e"),Color("#08121a00"),Color("#08121a00")])
	var ink:=GradientTexture2D.new()
	ink.gradient=g
	ink.fill_from=Vector2(0.,.5)
	ink.fill_to=Vector2(1.,.5)
	ink.width=512
	ink.height=1
	return ink
