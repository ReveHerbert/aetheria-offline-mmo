extends Control
## Painted, non-blocking HUD. Pointer regions are in the same logical coordinates
## used to paint the controls. Camera projections are in viewport coordinates.
const Paths=preload("twin_paths.gd")
const Match = preload("twin_match.gd")
const Vesper = preload("res://code/vesper_frames.gd")
const Spell = preload("res://code/spell_art.gd")
const Serif = preload("res://art/cinzel.ttf")
const Text = preload("res://art/sourcesans3.ttf")
const PAPER:=Color("#f5f0df")
const SILVER:=Color("#b7cfd5")
const GOLD:=Color("#e5c285")
const FOAM:=Color("#83eee0")
const AMBER:=Color("#ffc067")
const BLACK:=Color("#030b12")
const INK:=Color("#07151eee")
const HINTS:=["Your school","Melee   /   Vanguard","Melee   /   Assassin","Ranged   /   Control"]
const SELECT:=["YOUR WIZARD","ILYR","NAIA","NACREWING"]
var host
var art:Texture2D
var crests:Texture2D
var sample:=Match.new()
var inspected:=-1
const PAD_KEYS:=["A","X","Y","LB","RB","B"]
const KEY_NAMES:=["1","2","3","4","5","Space"]
var solid:=FontVariation.new()
var title_face:=FontVariation.new()
var over:=Vector2(-100,-100)
var zones:={}
var ratio:=1.
var canvas:=Vector2(1440,810)
var last_page:=""
var mapbox:Rect2
var _dim:GradientTexture2D
var _shade:GradientTexture2D

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var atlas:="res://art/twin_crests.png"
	if ResourceLoader.exists(atlas):
		crests=load(atlas)
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	solid.base_font=Text
	solid.variation_opentype={0x77676874:575}
	title_face.base_font=Serif
	title_face.variation_opentype={0x77676874:530}
	var file:="res://art/twin_lights.png"
	if ResourceLoader.exists(file):art=load(file)
	else:
		var file_path:String=get_script().resource_path.get_base_dir().path_join("../art/twin_lights.png").simplify_path()
		var img:=Image.load_from_file(file_path)
		if img:
			img.generate_mipmaps()
			art=ImageTexture.create_from_image(img)
	_dim=_fade(Color("#030c1500"),Color("#05111b"))
	_shade=_fade(Color("#020c14d0"),Color("#04121a00"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _fade(a:Color,b:Color)->GradientTexture2D:
	var g:=GradientTexture2D.new()
	g.gradient=Gradient.new()
	g.gradient.colors=PackedColorArray([a,b])
	g.width=4
	g.height=320
	g.fill_to=Vector2.DOWN
	return g

func label(words:String,pos:Vector2,px:int=20,ink:Color=PAPER,centered:=true,serif:=false,shade:=true)->void:
	var f:Font=title_face if serif else solid
	if centered:pos.x-=f.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	if shade:draw_string_outline(f,pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("#020911f7"))
	draw_string(f,pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func diamond(p:Vector2,r:float,hue:Color,fill:=true)->void:
	var corners:=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
	if fill:draw_colored_polygon(corners.slice(0,4),hue)
	else:draw_polyline(corners,hue,1.3,true)

func rule(p:Vector2,w:float)->void:
	for side in [-1,1]:
		var d:Vector2=Vector2.RIGHT*side
		draw_line(p+d*11.,p+d*w,Color(GOLD,.56),1.,true)
		diamond(p+d*w,2.4,GOLD)
	diamond(p,6.,GOLD,false)
	diamond(p,2.,GOLD)

func button(id:String,rect:Rect2,text:String,main:=false)->void:
	zones[id]=rect
	var on:=rect.has_point(over)
	var c:=rect.get_center()
	var edge:=PAPER if on else GOLD if main else Color("#7299a1")
	draw_rect(rect,Color("#205358") if on else Color("#10353c") if main else INK)
	draw_rect(rect,edge,false,1.5,true)
	if main:
		draw_rect(rect.grow(-5.),Color(edge,.34),false,1.,true)
		diamond(Vector2(rect.position.x,c.y),5.,edge)
		diamond(Vector2(rect.end.x,c.y),5.,edge)
	label(text,c+Vector2(0,7),22 if main else 19,PAPER if on or main else SILVER,true,main)

func zone(at:Vector2)->String:
	if not host or last_page!=host.page:return ""
	var hit:=at/maxf(ratio,.001)
	for id in zones:
		if zones[id].has_point(hit):return id
	return ""

func chart_point(at:Vector2)->Vector2:
	return ((at/ratio-mapbox.position)/mapbox.size-Vector2(.5,.5))*(2.*Paths.HALF)

# The drawn jewel covers more than the two-metre trigger. Honour its whole
# hover area, including taps on the tips of the jewel at low resolution.
func chart_order(at:Vector2)->Vector2:
	var i:=well_at(at/ratio,false)
	return Match.WELLS[i] if i>=0 else chart_point(at)

func well_at(point:Vector2,wide:bool)->int:
	for i in Match.WELLS.size():
		var well:Vector2=Match.WELLS[i]
		var at:=pos(well) if wide else mapbox.get_center()+well*mapbox.size/(2.*Paths.HALF)
		if at.distance_squared_to(point)<64.:return i
	return -1

func _well_focus(b:Match)->int:
	# A pinned route stays readable when a rival drinks before we arrive.
	# Stick users get the same information on approach without a cursor.
	if not host.using_pad:
		var on_map:=mapbox.has_point(over)
		if on_map or host.ocean.wide:
			var hover:=well_at(over,not on_map)
			if hover>=0:return hover
	if b.player.hp<=0.:return -1
	var near:=-1
	for i in Match.WELLS.size():
		var well:Vector2=Match.WELLS[i]
		if b.destination.is_finite() and b.destination.distance_squared_to(well)<=4.:return i
		if b.player.p.distance_squared_to(well)<=13.*13.:near=i
	return near

const WELL_BEARINGS:=["NW","SW","NE","SE"]

func _well_seconds(left:float)->int:
	# Subtracting fractional simulation times can turn 42 into 42.00000000001.
	return maxi(1,ceili(left-0.000001))

func _chart_legend(b:Match,i:int)->String:
	if i<0:
		var view:="Follow" if host.ocean.wide else "Overview"
		return ("D-pad down   ·   "+view) if host.using_pad else ("Click to travel   ·   V   "+view)
	var left:float=b.well_ready[i]-b.elapsed
	if left>0.:return "%s tidewell  ·  Returns in %ds"%[WELL_BEARINGS[i],_well_seconds(left)]
	return WELL_BEARINGS[i]+"  ·  +10% HP  ·  +35% speed for 8s"

func _draw()->void:
	if not host or size.x<=0. or size.y<=0.:return
	ratio=minf(size.x/1440.,size.y/810.)
	canvas=size/ratio
	over=host.pointer/ratio
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ratio)
	zones.clear()
	last_page=host.page
	if last_page in ["choose","loading"]:
		_roster()
		return
	if not host.board or not host.ocean:return
	_field(host.board)
	if last_page=="battle":_battle(host.board)
	else:_curtain(host.board)

func _roster()->void:
	var cx:=canvas.x*.5
	var cy:=canvas.y*.5
	var width:=minf(canvas.x,1480.)
	var height:=width*(801./1962.)
	var base:=Vector2(cx-width*.5,cy-height*.5-29.)
	var gallery:=Rect2(base,Vector2(width,height))
	draw_rect(Rect2(Vector2.ZERO,canvas),Color("#05111b"))
	if art:draw_texture_rect(art,gallery,false)
	draw_texture_rect(_shade,Rect2(base,Vector2(width,179)),false)
	draw_texture_rect(_dim,Rect2(base.x,gallery.end.y-264.,width,265.),false)
	var h:=base.y+height*.84
	# A single continuous painting, with a much quieter sea around the active figure.
	for i in 4:
		var w:=width*.25
		var r:=Rect2(base.x+w*i,base.y+26.,w,height-62.)
		var x:=r.get_center().x
		zones["choose"+str(i)]=r
		var lit:bool=host.choice==i
		if not lit and not r.has_point(over):
			draw_rect(Rect2(r.position.x,base.y,w,height),Color("#05111b35"))
		if lit:
			rule(Vector2(x,h-42),72)
		label(SELECT[i],Vector2(x,h-5),31,GOLD if lit else PAPER,true,true)
		var subtitle:String=HINTS[i] if i>0 else Match.NAMES[host.school]+"   /   Spellcaster"
		label(subtitle,Vector2(x,h+22),21,FOAM if lit else SILVER)
		var y:=h+47.
		draw_line(Vector2(x-w*.5+22,y),Vector2(x+w*.5-22,y),GOLD if lit else Color("#59757e99"),3. if lit else 1.,true)
		if lit:diamond(Vector2(x,y),6.,GOLD)
	var head:=maxf(54.,base.y-9.)
	label("The Twin Lights",Vector2(cx,head),47,PAPER,true,true)
	button("close",Rect2(33,head-39.,135,40),"Back    Esc")
	_xp(head-14.)
	var desc:=minf(canvas.y-132.,maxf(h+91.,cy+228.))
	if last_page=="loading":
		label("Lighting the beacons…",Vector2(cx,desc+46),26,GOLD,true,true)
		return
	if sample.fighter!=host.choice or inspected!=host.school:
		sample.prepare(host.school,host.look,host.choice,host.modifiers())
		inspected=host.school
	var focus:int=host.inspect_slot
	var y:=desc+33.
	for i in 6:
		var r:=Rect2(cx-659.+68.*i,y-38.,61.,61.)
		zones["inspect"+str(i)]=r.grow(2.)
		_emblem(sample,i,r)
		Spell.bezel(self,r,i==focus,false)
		if i==focus:
			draw_rect(r.grow(2.),GOLD,false,1.3,true)
			diamond(Vector2(r.get_center().x,r.position.y-5.),4.,GOLD)
		label(_keycap(i),r.get_center()+Vector2(0,53),17,GOLD if i==focus else SILVER)
	var x:=cx-226.
	_legend(sample,focus,Vector2(x,y-19.),false)
	button("start",Rect2(cx+382,y-30.,275,60),"Enter battle",true)
	var how:="D-pad up / down" if host.using_pad else "Hover or use Up / Down"
	label(how+" to inspect skills",Vector2(cx-460.,desc+117.),17,SILVER)
	label("3 vs 3 with AI   ·   Three lanes   ·   Clear one lane, then destroy the lighthouse.",Vector2(cx+195.,desc+117.),18,SILVER)

func _keycap(i:int)->String:
	return PAD_KEYS[i] if host.using_pad else KEY_NAMES[i]

func _emblem(b:Match,i:int,r:Rect2)->void:
	if b.fighter!=0 and crests:
		var tile:=crests.get_size()/Vector2(6.,3.)
		var source:=Rect2(Vector2(i,b.fighter-1)*tile,tile).grow(-4.)
		draw_texture_rect_region(crests,r.grow(-3.),source)
	else:
		draw_texture_rect(Spell.icon(b.school,i+1),r.grow(-3.),false)

func _legend(b:Match,i:int,at:Vector2,center:bool)->void:
	var title:=b.spell(i)+"   ·   "+String.num(b.interval(i),2)+" s"
	label(title,at,21,GOLD,center,true)
	label(b.description(i),at+Vector2(0,27),20,PAPER,center)
	label(b.detail(i),at+Vector2(0,52),19,SILVER,center)

func _xp(y:float)->void:
	label("%d  XP"%host.xp(),Vector2(canvas.x-104,y+3),21,GOLD)

func pos(p:Vector2,h:=0.)->Vector2:
	return host.ocean.project(p,h)*canvas/Vector2(host.screen.size)

func _ring(p:Vector2,radius:float,hue:Color,width:=2.)->void:
	var pts:=PackedVector2Array()
	for i in 41:pts.append(pos(p+Vector2.from_angle(i*TAU/40.)*radius,.045))
	draw_polyline(pts,Color(BLACK,.61),width+2.,true)
	draw_polyline(pts,hue,width,true)

func bar(r:Rect2,f:float,c:Color)->void:
	draw_rect(r.grow(1.6),Color("#030b10ed"))
	draw_rect(r,Color("#203640"))
	if f>0.:draw_rect(Rect2(r.position,r.size*Vector2(clampf(f,0.,1.),1.)),c)

func _field(b:Match)->void:
	var hover:=-1
	if last_page=="battle":hover=host.ocean.hovered
	if host.ocean.wide:
		_survey(b,hover)
		return
	if b.destination.is_finite() and not host.ocean.camera.is_position_behind(Vector3(b.destination.x,0.,b.destination.y)):
		_ring(b.destination,.38,Color(FOAM,.9),1.6)
	var too_far:=Rect2(Vector2(-40,-20),canvas+Vector2(80,60))
	var occupied:Array[Rect2]=[]
	for u in b.units:
		if u.hp<=0. or host.ocean.camera.is_position_behind(Vector3(u.p.x,0.,u.p.y)):continue
		var here:=pos(u.p,host.ocean.head(u))
		if u==b.player and b.fighter==3:here.y-=(20. if host.ocean.wide else 68./host.ocean.zoom)
		if not too_far.has_point(here):continue
		if u==b.player:here.y=maxf(114.,here.y)
		var foe:=u.team==1
		var focus:=b.selected==u.id or hover==u.id
		var hue:=AMBER if foe else FOAM
		var self_unit:=u==b.player
		if u.structure and (here.y<96. or here.y>canvas.y-150.) and absf(here.x-canvas.x*.5)<285.:continue
		if u.root>0.:diamond(here-Vector2(0,11),4.,Color("#dce8ff"))
		if not u.captain and not u.structure and not focus and u.hp==u.cap:
			diamond(here,3.8,hue)
			continue
		var width:=96. if u.structure else 60. if u.captain else 32.
		var r:=Rect2(here.x-width*.5,here.y-7.,width,5. if u.captain or u.structure else 3.)
		for k in 6:
			var conflict:=false
			for zone_rect in occupied:
				if zone_rect.intersects(r.grow(2.)):
					conflict=true
					break
			if not conflict:break
			r.position.y-=10.
			here.y-=10.
		occupied.append(r)
		bar(r,u.hp/u.cap,PAPER if u.hit>.07 else hue)
		if u.shield>0.:bar(Rect2(r.position-Vector2(0,4),Vector2(width,2)),u.shield/u.cap,Color("#a3daff"))
		if self_unit or focus or u.structure:
			var title:=u.title
			if b.locked(u):title="Sealed"
			elif u.kind=="tower" and b.defended(u):title="Guarded"
			if self_unit:title="You"
			label(title,here-Vector2(0,14.),16,PAPER if self_unit else hue)
		if u.team==1 and last_page=="battle":
			zones["foe"+str(u.id)]=r.grow_individual(3,14 if focus or u.structure else 4,3,5)

var _route_to:=Vector2.INF
var _route_due:=-1.
var _turns:=PackedVector2Array()

func _locator(pt:Vector2,large:bool)->void:
	var radius:=7. if large else 4.7
	draw_circle(pt,radius+2.,BLACK,true,-1.,true)
	draw_circle(pt,radius,PAPER,true,-1.,true)
	draw_arc(pt,radius+3.,0.,TAU,24,PAPER,1.3,true)

func _well(pt:Vector2,left:float,large:bool)->void:
	# A compass star and a hollow dial, distinct even without colour.
	var r:=6.6 if large else 5.3
	draw_circle(pt,r+1.5,BLACK,true,-1.,true)
	if left<=0.:
		draw_circle(pt,r,Color("#0c5460"),true,-1.,true)
		draw_arc(pt,r-.6,0.,TAU,24,FOAM,1.2,true)
		var star:=PackedVector2Array()
		for i in 8:star.append(pt+Vector2.from_angle(i*TAU/8.)*r*(.94 if i%2==0 else .34))
		draw_colored_polygon(star,Color("#ebfffa"))
	else:
		draw_arc(pt,r-.7,0.,TAU,24,Color("#5e676a"),1.5,true)
		var progress:=clampf(1.-left/Match.WELL_RECHARGE,0.,1.)
		if progress>.001:draw_arc(pt,r-.7,-PI*.5,TAU*progress-PI*.5,28,GOLD,2.,true)
		if large:label("%ds"%_well_seconds(left),pt+Vector2(0,24),17,GOLD)

func _marker(u:Match.Unit,p:Vector2,large:bool,focus:bool)->void:
	var tone:=FOAM if u.team==0 else AMBER
	if focus:draw_arc(p,10. if large else 6.7,0.,TAU,28,GOLD,1.6,true)
	if u.structure:
		var edge:=u.chart_size(large)
		diamond(p,edge+1.7,BLACK)
		diamond(p,edge,tone)
		if u.hp<=0.:diamond(p,edge-.5,INK)
		elif host.board.locked(u):diamond(p,edge*.49,BLACK)
		if large and u.hp>0.:bar(Rect2(p.x-12,p.y-edge-6,24.,2.8),u.hp/u.cap,tone)
	else:
		var r:=u.chart_size(large)
		draw_circle(p,r+1.,BLACK,true,-1.,true)
		draw_circle(p,r,tone,true,-1.,true)

# Wide view switches to symbols placed at the actual ground coordinates.
# Labels and health bars would cover most units at this scale.
func _survey(b:Match,hover:int)->void:
	for i in Match.WELLS.size():_well(pos(Match.WELLS[i]),b.well_ready[i]-b.elapsed,true)
	for pass_id in 3:
		for u in b.units:
			if u==b.player or (u.hp<=0. and not u.structure):continue
			if u.chart_layer()!=pass_id:continue
			var pt:=pos(u.p)
			_marker(u,pt,true,u.id==b.selected or u.id==hover)
	if b.player.hp>0.:_locator(pos(b.player.p),true)
	if b.destination.is_finite():diamond(pos(b.destination),8.,PAPER,false)

func _map(b:Match)->void:
	mapbox=Rect2(29,canvas.y-239.,238,204)
	zones["map"]=mapbox
	var frame:=mapbox.grow_individual(9,32,9,24)
	draw_rect(frame,INK)
	draw_rect(frame,Color(GOLD,.67),false,1.4,true)
	draw_rect(mapbox.grow(2.),Color("#131f1c"))
	draw_rect(mapbox,Color("#32473b"))
	var mid:=mapbox.get_center()
	var scale_map:=mapbox.size/(2.*Paths.HALF)
	var h:=mapbox.position.y-11.
	label("Wave %d   ·   %ds"%[b.wave,maxi(0,ceili(b.next_wave-b.elapsed))],Vector2(98,h),17,PAPER)
	label("%d kills"%b.takedowns,Vector2(219,h),17,GOLD)
	diamond(Vector2(mid.x+9.,h-5.),3.8,GOLD)
	var focus:=_well_focus(b)
	for side:float in [-1.,1.]:
		for half:float in [-1.,1.]:
			# Footpaths give the four tidewells their own visual axis.
			var well:=mid+Vector2(side*40.,half*34.)*scale_map
			draw_line(well-Vector2(0,34.)*scale_map,well+Vector2(0,34.)*scale_map,Color("#8d8261"),1.4,true)
		var line:=mid+Vector2(0,side*34.)*scale_map
		draw_line(line-Vector2(83.,0)*scale_map,line+Vector2(83.,0)*scale_map,Color("#8d8261"),1.4,true)
	for grove in Paths.groves():
		var thicket:=Rect2(mid+grove.position*scale_map,grove.size*scale_map)
		draw_rect(thicket.grow(1.),Color("#506849"))
		draw_rect(thicket,Color("#162e29"))
		var c:=thicket.get_center()
		for j in [-1,0,1]:
			var dot:=c+Vector2(j*thicket.size.x*.25,-2. if j==0 else 1.)
			draw_circle(dot,3.8,Color("#245242"),true,-1.,true)
			draw_arc(dot,2.7,PI,TAU,6,Color("#679061"),1.,true)
	var water:=Rect2(mid.x-5.*scale_map.x,mapbox.position.y,10.*scale_map.x,mapbox.size.y)
	draw_rect(water.grow_individual(1.7,0.,1.7,0.),Color("#537973"))
	draw_rect(water,Color("#163847"))
	draw_line(mid-Vector2(0,102.),mid+Vector2(0,102.),Color("#397280"),1.3,true)
	for gap:Vector2 in Paths.BRIDGES:
		var band:=Rect2(mid+Vector2(-7.,gap.x-gap.y)*scale_map,Vector2(14.,gap.y*2.)*scale_map)
		draw_rect(band.grow(.8),BLACK)
		draw_rect(band,Color("#c1ab79"))
		draw_rect(band.grow(-1.5),Color("#807456"))
	for side:float in [-1.,1.]:
		var hue:=FOAM if side<0. else AMBER
		for lane in [-1,0,1]:
			var road:=PackedVector2Array([mid+Vector2(104.*side,0.)*scale_map])
			if lane!=0:
				for turn in [Vector2(94,8),Vector2(87,28),Vector2(79,52),Vector2(61,68)]:
					road.append(mid+turn*Vector2(side,lane)*scale_map)
			road.append(mid+Vector2(0.,lane*Paths.LANE)*scale_map)
			if false:draw_polyline(road,Color(GOLD,.44),7.8,true)
			draw_polyline(road,Color(BLACK,.69),5.,true)
			draw_polyline(road,Color(hue,.56),3.7,true)
			draw_polyline(road,Color("#e5d7a9"),1.3,true)
	if not host.ocean.wide:
		var corners:=PackedVector2Array()
		for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			var p:Vector2=host.ocean.ground(v*Vector2(host.screen.size))
			if p.is_finite():corners.append(mid+p.clamp(-Paths.HALF,Paths.HALF)*scale_map)
		if corners.size()==5:draw_polyline(corners,Color(PAPER,.74),1.1,true)
	if b.destination.is_finite():
		# Rebuild the preview on command or at most five times per second.
		# Its starting dot still follows the moving hero on every redraw.
		if _route_to!=b.destination or b.elapsed>=_route_due or _route_due>b.elapsed+.21:
			_route_to=b.destination
			_route_due=b.elapsed+.2
			_turns=Paths.path(b.player.p,b.destination)
		var route:=PackedVector2Array([mid+b.player.p*scale_map])
		for turn in _turns:route.append(mid+turn*scale_map)
		if route.size()>1:draw_polyline(route,Color(PAPER,.93),1.55,true)
		diamond(mid+b.destination*scale_map,5.4,PAPER,false)
	else:_route_to=Vector2.INF
	for i in Match.WELLS.size():
		var point:Vector2=mid+Match.WELLS[i]*scale_map
		_well(point,b.well_ready[i]-b.elapsed,false)
		if focus==i:
			for side:float in [-1.,1.]:
				var d:=Vector2.RIGHT*side
				draw_line(point+d*8.,point+d*13.,BLACK,3.8,true)
				draw_line(point+d*8.,point+d*13.,PAPER,1.8,true)
	for pass_id in 3:
		for u in b.units:
			if u==b.player or (u.hp<=0. and not u.structure):continue
			if u.chart_layer()!=pass_id:continue
			_marker(u,mid+u.p*scale_map,false,u.id==b.selected)
	if b.player.hp>0.:_locator(mid+b.player.p*scale_map,false)
	draw_rect(mapbox.grow(1.),Color(GOLD,.66),false,1.,true)
	label(_chart_legend(b,focus),Vector2(mid.x,mapbox.end.y+17.),15,SILVER if focus<0 else FOAM if b.well_ready[focus]<=b.elapsed else GOLD)

func _current_label(b:Match)->String:
	if b.player.hp<=0. or b.player.current_until<=b.elapsed:return ""
	return "Tidewell   ·   +35%% speed   ·   %d s"%ceili(b.player.current_until-b.elapsed)

func _battle(b:Match)->void:
	# Controls take precedence over the world, even during the first frame of a wave.
	var c:=canvas*.5
	var bottom:=canvas.y
	draw_texture_rect(_shade,Rect2(0,0,canvas.x,149),false)
	draw_texture_rect(_dim,Rect2(0,bottom-144,canvas.x,144),false,Color(1,1,1,.76))
	var codes:=zones
	zones={}
	button("pause",Rect2(26.,20.,124.,39.),"Pause   Esc")
	_xp(38.)
	var clock:=ceili(b.LIMIT-b.elapsed)
	label("%02d:%02d"%[floori(clock/60.),clock%60],Vector2(c.x,44),27,PAPER,true,true)
	for t in 2:
		var x:=c.x+(-162. if t==0 else 162.)
		var shade:=AMBER if t else FOAM
		label("Amber" if t else "Jade",Vector2(x,30),18,shade)
		bar(Rect2(x-91.,40.,182.,6.),b.cores[t].hp/b.cores[t].cap,shade)
		for tower in b.towers:
			if tower.team==t:
				var offset:float=(43.+float(tower.lane+1)*13.)*(-1. if tower.tier==1 else 1.)
				diamond(Vector2(x+offset,24),4.6,shade,tower.hp>0.)
	var aim:="Clear one lane   ·   Outer then inner tower"
	if b.exposed(1):aim="Destroy the amber lighthouse"
	else:
		var nearest:=INF
		for road in Match.LANES:
			var inner:=b.fort(1,road)
			if inner.tier!=2:continue
			var distance:=inner.p.distance_squared_to(b.player.p)
			if distance<nearest:
				nearest=distance
				aim=inner.title+"   ·   Break the seal on the lighthouse"
	label(aim,Vector2(c.x,79.),21,PAPER)
	if host.toast_time>0.:label(host.toast,Vector2(c.x,118.),22,PAPER)
	if b.player.hp<=0.:
		label("Returning in  %d"%ceili(b.player.down),c,36,PAPER,true,true)
	if b.kills[0]>=6 and b.promotion<0:
		label("Choose one",Vector2(canvas.x-147,bottom-202),20,GOLD)
		button("siege",Rect2(canvas.x-264,bottom-184,232,42),"F1     +60% vs buildings")
		button("heart",Rect2(canvas.x-264,bottom-131,232,42),"F2     +190 health")


	_map(b)
	var hurt:=b.player.hp/b.player.cap
	var hp_rect:=Rect2(c.x-203.,bottom-126.,406.,18.)
	var tint:=Color("2b8a85") if hurt>.32 else Color("ad663e")
	bar(hp_rect,hurt,tint)
	draw_rect(hp_rect.grow(1.),Color(GOLD,.7),false,1.)
	draw_line(hp_rect.position, hp_rect.position+Vector2(hp_rect.size.x*clampf(hurt,0.,1.),0),FOAM,1.)
	label("%d / %d"%[ceil(b.player.hp),ceil(b.player.cap)],Vector2(c.x,bottom-111.),18,PAPER)
	Vesper.cornice(self,Rect2(c.x-211.,bottom-104.,422.,74.))
	var tip:=-1
	for i in 6:
		var rect:=Rect2(c.x-204.+i*69,bottom-98.,62.,62.)
		zones["skill"+str(i)]=rect
		var active:=rect.has_point(over)
		if active:tip=i
		var cd:float=b.cooldowns[i]
		var total:=b.interval(i)
		_emblem(b,i,rect)
		Spell.recharge(self,rect.grow(-3.),cd/total)
		var combo:=i==2 and cd<=0. and b.alive(b.selected) and b.unit(b.selected).root>0. and b.in_range(b.player,b.unit(b.selected),1.85)
		Spell.bezel(self,rect,active,cd>0.,combo or (i==0 and b.automatic))
		if i==0 and b.third_hit():
			var progress:=b.player.attacks%3
			for gem in 2:
				var posn:=rect.position+Vector2(11.+gem*11.,rect.size.y-6.)
				diamond(posn,5.8,BLACK)
				diamond(posn,4.,GOLD if gem<progress else Color("485866"))
		if cd>.3:label("%.1f"%cd,rect.get_center()+Vector2(0,8),22,PAPER)
		label(_keycap(i),rect.get_center()+Vector2(0,52),18,SILVER)
	if tip>=0:
		var panel:=Rect2(c.x-309,bottom-242,618,99)
		Vesper.inscription(self,panel)
		_legend(b,tip,Vector2(c.x,bottom-211),true)
	elif b.player.current_until>b.elapsed and b.player.hp>0.:
		label(_current_label(b),Vector2(c.x,bottom-149.),18,FOAM)
	elif b.elapsed<5.:
		label("Stick to move     ·     A to attack     ·     D-pad up to target" if host.using_pad else "Left click to move     ·     Right click to attack     ·     Tab to target",Vector2(c.x,bottom-149.),19)
	button("zoom",Rect2(canvas.x-181,bottom-72.,149,42),("Follow" if host.ocean.wide else "Overview")+("   ↓" if host.using_pad else "   V"))
	zones["chart_frame"]=mapbox.grow_individual(9,32,9,24)
	zones.merge(codes)

func _curtain(b:Match)->void:
	draw_rect(Rect2(Vector2.ZERO,canvas),Color("#020a13c6"))
	var c:=canvas*.5
	var paused:=last_page=="pause"
	var title:="Paused" if paused else "Victory" if b.result=="win" else "Defeat" if b.result=="loss" else "Draw"
	label(title,c-Vector2(0,141),53,PAPER,true,true)
	rule(c-Vector2(0,106),174.)
	if paused:
		label("Left stick to move     ·     D-pad up to target     ·     A to attack" if host.using_pad else "Click the map to travel. Use arrows to move and right click to attack.",c-Vector2(0,56),22)
		label("Break both towers in one lane, then the amber lighthouse.",c-Vector2(0,22),22,SILVER)
		label("A  X  Y  LB  RB   Skills     ·     B   Dash     ·     D-pad down   Overview" if host.using_pad else "1–5  Skills     ·     Space  Dash     ·     Tab  Target     ·     V  Overview",c+Vector2(0,19),21,GOLD)
	else:
		label("%d personal kills     ·     %d team kills     ·     %d towers"%[b.takedowns,b.kills[0],b.breaks[0]],c-Vector2(0,57),23)
		label("+%d XP from kills      +%d XP for the match"%[host.earned,host.bonus],c-Vector2(0,15),23,GOLD)
		label("Season total   %d XP"%host.xp(),c+Vector2(0,25),22,FOAM)
	button("resume" if paused else "replay",Rect2(c.x-155,c.y+61,310,59),"Resume" if paused else "Play again",true)
	button("close",Rect2(c.x-155,c.y+139,310,47),"Leave match" if paused else "Return")
	if paused:label("Backspace  /  Pad Back     ·     Leave match",c+Vector2(0,225),18,SILVER)
	else:button("change",Rect2(c.x-155,c.y+201,310,47),"Change fighter  ·  C / Y")
	if host.save_error:label("Progress could not be saved",c+Vector2(0,285),19,AMBER)
