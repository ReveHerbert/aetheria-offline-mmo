extends RefCounted

# The college is the home stage. Keys, clicks and mounted flight all operate
# in the same coordinate system as its docks, bridges and woodland.
const Door=preload("res://code/college_door.gd")
const Portal=preload("res://code/veil_portal.gd")
const College=preload("res://code/stillwater_college.gd")
const Airspace=preload("res://code/college_airspace.gd")
const Crowd=preload("res://code/veil_travelers.gd")
const GateCache=preload("res://code/gate_cache.gd")
enum { HOME, HARBOR, WOOD, ICE, NATURE, PEAK, LAKES, RIVER, CITY, TIME, HALL }
const REALMS:=[
	null,null,null,
	preload("res://code/frost_pilgrimage.gd"),
	preload("res://code/wild_sanctuary.gd"),
	preload("res://code/high_peak.gd"),
	preload("res://code/mirror_lakes.gd"),
	preload("res://code/river_tempest.gd"),
	preload("res://code/canopy_city.gd"),
	preload("res://code/timeless_sanctum.gd"),
	preload("res://code/stillwater_hall.gd")
]
const NAMES:=["Stillwater College","Lysmer Quay","Stillwater Lake","Frost Pilgrimage","The Wild Sanctuary",
	"High Peak","The Mirror Lakes","River of Tempests","Canopy City","Time Cathedral","Tideglass Hall"]
const PLACES:=["Home  ·  The college court","Waterfront  ·  West of the bridge","Forest  ·  Fly over the lake",
	"Ice  ·  The glacial vaults","Nature  ·  Living meadows","Mountains  ·  The high shrines",
	"Lakes  ·  The pearl terrace","Rivers  ·  The divided falls","Trees  ·  The vaulted boughs",
	"College  ·  Library and lessons","Castle  ·  The emerald gallery"]
const HUES:=["b7d7e2","75c8cf","7bdab9","9bbfff","a0cb76","cfad83","85cfed","53bdc3","d1b268","cdafe7","77e7c4"]
const NORTH:=Vector3(0.,0.,-12.14)
const SOUTH:=Vector3(0.,0.,12.32)
const LESSON:=Vector3(0,0,-8.15)
const BOOKS:=Vector3(-7.29,0,-3.645)
const DOORSTEP:=College.Plan.ARCHIVE+Door.ENTRY*College.Plan.SCALE
const RETURN:=Vector3(0,0,3)
var current:=HOME
var wing:=0
const WEST_DOOR:=Vector3(-6.43,0.,0.)
const EAST_DOOR:=Vector3(6.43,0.,0.)
const BACK_DOOR:=Vector3(0.,0.,10.33)
const WEST_WING:=11
const EAST_WING:=12
const MERIDIAN:=13
const COMPASS:=Vector3(0.,0.,6.55)
const Stair=preload("res://code/meridian_stair.gd")
var stair:Stair
func on_stairs()->bool:
	return current==HALL and wing==MERIDIAN and is_instance_valid(stair)
var pending:=-1
var delay:=.0
var crowd:=Crowd.new()
var _rooms:={}
var _reader:GateCache.Prefetch
var _exit:Node3D
var _home_states:={}
var _mute:AudioStreamPlayer
var _old_volume:=.0
var book:=0
var answer:=-1

func away()->bool:
	return current>=ICE

func timeless()->bool:
	return current==TIME

func where(g)->int:
	if away():return current
	if g.player.position.x<College.EAST:return HARBOR
	if g.player.position.x>Airspace.WOOD_START:return WOOD
	return HOME

# The bridge and the woodland path can be walked or flown without a
# portal. All ways into a destination claim the very same discovery.
func landmark(g)->void:
	var id:=where(g)
	if id==HOME or g.profile.discoveries.has("place%d"%id):return
	g.hud.toast(NAMES[id]+g.season.discover("place%d"%id,15),2.6)

func setup(g)->void:
	var door:=Door.new()
	door.position=College.COURT+College.Plan.ARCHIVE
	door.scale=College.Plan.SCALE
	g.world.stage.add_child(door)
	crowd.setup(g)

func reset(g)->void:
	if is_instance_valid(_reader):_reader.cancel()
	crowd.reset()
	if is_instance_valid(_mute):_mute.volume_db=_old_volume
	_mute=null
	if is_instance_valid(g.world.water):g.world.water.show()
	for room in _rooms.values():
		if is_instance_valid(room):room.free()
	_rooms.clear()
	stair=null
	_home_states.clear()
	current=HOME
	wing=0
	pending=-1
	delay=0.

func approach(g,at:Vector3)->void:
	g.hud.close()
	g.mount_motion.landing=false
	g.walk_target=at
	g.walk_target.y=g.player.position.y
	g.hud.toast("Follow the path   ·   %s to interact when you arrive"%g.key_label(KEY_F),2.)

func action(g)->String:
	if pending>=0:return ""
	if current>=ICE and current<=CITY:return g.journey.prompt()
	if current==HALL:
		if on_stairs():return stair.action(g)
		if wing==0 and g.player.position.slide(Vector3.UP).distance_to(COMPASS)<3.6:return "Moving staircase"
		if wing!=0:return "Return to the hall" if g.player.position.distance_to(BACK_DOOR)<2.1 else "Find the hall"
		if g.player.position.distance_to(WEST_DOOR)<2.33:return "Enter the banquet"
		if g.player.position.distance_to(EAST_DOOR)<2.33:return "Enter the observatory"
		if g.player.position.distance_to(SOUTH)<1.76:return "Leave the castle"
		if g.player.position.distance_to(NORTH)<2.05:return "Enter the cathedral"
		return "Find the cathedral"
	if timeless():
		if g.player.position.distance_to(BOOKS)<2.05:return "Read the library"
		if g.player.position.distance_to(LESSON)<2.05:return "Study the orrery"
		return "Cathedral guide"
	if where(g)==HOME:
		if g.player.position.distance_to(College.COURT+DOORSTEP)<2.3:return "Enter the castle"
		return "Find the castle"
	return ""

func _descent_key(g)->String:
	return g.harbor_pad.flight_keys()[1] if g.get("harbor_pad")!=null and g.harbor_pad.using_pad else "Ctrl"

func interact(g)->void:
	if not g.town or g.hud.page!="" or pending>=0:return
	if current>=ICE and current<=CITY:
		g.journey.seek()
		return
	if current==HALL:
		if on_stairs():
			stair.interact(g,self)
		elif wing==0 and g.player.position.slide(Vector3.UP).distance_to(COMPASS)<3.6:
			_pass_door(g,MERIDIAN)
		elif wing!=0:
			if g.player.position.distance_to(BACK_DOOR)<2.1:_pass_door(g,0)
			else:approach(g,BACK_DOOR)
		elif g.player.position.distance_to(WEST_DOOR)<2.33:_pass_door(g,WEST_WING)
		elif g.player.position.distance_to(EAST_DOOR)<2.33:_pass_door(g,EAST_WING)
		elif g.player.position.distance_to(SOUTH)<1.76:travel(g,HOME)
		elif g.player.position.distance_to(NORTH)<2.05:travel(g,TIME)
		elif g.player.position.y>1.5:g.hud.toast("Descend with %s to reach the door."%_descent_key(g),2.2)
		else:approach(g,NORTH)
		return
	if timeless():
		if g.player.position.distance_to(BOOKS)<2.05:g.hud.open("library")
		elif g.player.position.distance_to(LESSON)<2.05:
			answer=-1
			g.hud.open("orrery")
		else:g.hud.open("time_guide")
	elif where(g)==HOME:
		if g.player.position.distance_to(College.COURT+DOORSTEP)<2.3:travel(g,HALL)
		elif g.player.position.y>1.5:g.hud.toast("Descend to the courtyard with %s to enter the castle."%_descent_key(g),2.6)
		else:approach(g,College.COURT+DOORSTEP)

func _portal(g,arrival:bool)->Node3D:
	var portal:=Portal.new()
	portal.position=g.player.position
	g.allies_root.add_child(portal)
	portal.open(arrival,g.profile.look,g.riding)
	return portal

func travel(g,id:int)->void:
	if not g.town or g.arena.state!="" or pending>=0 or id<0 or id>=NAMES.size():return
	if g.hud.page not in ["","portals","time_guide"]:return
	g.world.view.release()
	g.leap.reset()
	g.hud.close()
	g.walk_target=null
	g.mount_motion.release_controls()
	if g.get("harbor_pad")!=null:g.harbor_pad.suspend()
	g.mount_motion.landing=false
	g.primary_keys.clear()
	g.held_basic=false
	g.step_mark.clear()
	pending=id
	if g.journey.live>=3:g.journey.dial.hide()
	delay=.38
	if id>=ICE and not _rooms.has(id):
		if not is_instance_valid(_reader):
			_reader=GateCache.Prefetch.new()
			g.world.add_child(_reader)
		_reader.request(id)
	_exit=_portal(g,false)
	g.sound("chime",true,.79)

# Home residents can be sitting, reading or invisible between two portal
# beats. Preserve each prior state instead of blindly showing every child.
func _shelve(g)->void:
	g.world.stage.hide()
	g.world.stage.process_mode=Node.PROCESS_MODE_DISABLED
	g.world.water.hide()
	for child in g.allies_root.get_children():
		if child==g.player or child==_exit or not child is Node3D:continue
		_home_states[child]=[child.visible,child.process_mode]
		child.hide()
		child.process_mode=Node.PROCESS_MODE_DISABLED
	if is_instance_valid(g.ambience):
		_mute=g.ambience
		_old_volume=_mute.volume_db
		_mute.volume_db=-65.

func _restore(g)->void:
	g.world.stage.process_mode=Node.PROCESS_MODE_INHERIT
	g.world.stage.show()
	g.world.water.show()
	for child in _home_states:
		if not is_instance_valid(child):continue
		child.visible=_home_states[child][0]
		child.process_mode=_home_states[child][1]
	_home_states.clear()
	if is_instance_valid(_mute):_mute.volume_db=_old_volume
	_mute=null

func _open(g,id:int)->void:
	if not _rooms.has(id):
		var place:Node3D=GateCache.create(id,REALMS[id],_reader)
		place.name="Gate%d"%id
		g.world.add_child(place)
		_rooms[id]=place
		if id==HALL:
			_illuminate(g,place)
			preload("res://code/castle_doors.gd").hang(place)
			Stair.compass(place,COMPASS)
	var scene:Node3D=_rooms[id]
	scene.process_mode=Node.PROCESS_MODE_INHERIT
	scene.show()
	if id==HALL:scene.get_node("Canopy").visible=g.world.mmo
	if id!=TIME:crowd.setup_away(g,id)

func _illuminate(g,hall:Node3D)->void:
	var light:=preload("res://code/tideglass_light.gd").new()
	hall.add_child(light)
	light.bind(g.player)
	for side in [-1,1]:
		for bay in [-1,0,1]:
			var glow:=OmniLight3D.new()
			var warm:bool=bay==0
			glow.light_color=Color("#ffce88") if warm else Color("#5ceed0")
			glow.light_energy=1.42 if warm else 1.07
			glow.omni_range=7.65
			glow.position=Vector3(side*(4.67 if warm else 6.35),3.35,6.75*bay)
			hall.add_child(glow)

func reframe_hall(g)->void:
	if current!=HALL or not _rooms.has(HALL):return
	var stage:Node3D=_rooms[wing if wing!=0 else HALL]
	if on_stairs():stair.frame(g.world.mmo)
	else:stage.get_node("Canopy").visible=g.world.mmo
	g.world.frame_stage(stage)

func _restore_rider(g)->void:
	if not on_stairs():return
	g.player.position.y=0.
	if stair.remount:
		g.riding=true
		g.rebuild_player(true)
		stair.remount=false

func _pass_door(g,next:int)->void:
	var before:=wing
	var old:Node3D=_rooms[before if before!=0 else HALL]
	if before==0:crowd.clear_away(g)
	old.hide()
	old.process_mode=Node.PROCESS_MODE_DISABLED
	g.social_magic.cross(g)
	g.world.view.release()
	g.leap.reset()
	g.walk_target=null
	g.step_mark.clear()
	g.dodge_time=0.
	_restore_rider(g)
	g.mount_motion.stop_at_bank(g)
	wing=next
	var title:="Tideglass Hall"
	if wing==MERIDIAN:
		if not is_instance_valid(stair):
			stair=Stair.new()
			stair.name="MeridianTower"
			g.world.add_child(stair)
			_rooms[MERIDIAN]=stair
			_illuminate(g,stair)
		stair.process_mode=Node.PROCESS_MODE_INHERIT
		stair.show()
		stair.enter(g.riding)
		if g.riding:
			g.riding=false
			g.rebuild_player()
		g.player.position=Vector3(0,0,7.44)
		g.player.rotation.y=PI
		title="Meridian Stair    ·    %s to board"%g.key_label(KEY_F)
	elif wing==0:
		g.player.position=Vector3(-4.65 if before==WEST_WING else 4.65,0.,0.)
		g.player.rotation.y=PI*.5 if before==WEST_WING else -PI*.5
		if before==MERIDIAN:
			g.player.position=COMPASS
			g.player.rotation.y=PI
		_open(g,HALL)
	else:
		title="The Saltwind Banquet" if wing==WEST_WING else "The Alchemist's Observatory"
		if not _rooms.has(wing):
			var source:Script=preload("res://code/castle_west.gd") if wing==WEST_WING else preload("res://code/castle_east.gd")
			var room:Node3D=source.new()
			room.name="CastleWest" if wing==WEST_WING else "CastleEast"
			g.world.add_child(room)
			_rooms[wing]=room
			_illuminate(g,room)
		_rooms[wing].process_mode=Node.PROCESS_MODE_INHERIT
		_rooms[wing].show()
		g.player.position=Vector3(0.,0.,7.65)
		g.player.rotation.y=PI
	g.aim_last=g.player.basis.z
	reframe_hall(g)
	g.world.face_view(g.aim_last)
	g.world.initialized=false
	g.world.follow(g.player.position,0.,true)
	g.sound("chime",true,.71)
	g.hud.toast(title+("    ·    %s to find the return door"%g.key_label(KEY_F) if wing in [WEST_WING,EAST_WING] else ""),3.)

func _arrive(g)->void:
	var id:=pending
	pending=-1
	g.social_magic.cross(g)
	if is_instance_valid(_exit):
		_exit.hide()
		_exit.queue_free()
	if away():
		_restore_rider(g)
		crowd.clear_away(g)
		var previous:Node3D=_rooms[wing if wing!=0 else current]
		previous.hide()
		previous.process_mode=Node.PROCESS_MODE_DISABLED
		wing=0
		if id<ICE:_restore(g)
	elif id>=ICE:
		_shelve(g)
	current=id
	g.journey.leave()
	var dest:=RETURN
	if away():_open(g,id)
	elif id==HARBOR:dest=Vector3(-.2,0.,2.6)
	elif id==WOOD:dest=Airspace.LAKE-Vector3.RIGHT*Airspace.WATER.x*Airspace.PATH
	else:dest=College.COURT
	if id==HALL:dest=Vector3(0.,0.,10.)
	# Teleporting is deliberate. Keep the equipped mount and wizard
	# hierarchy, and reset only their local stance on the new floor.
	g.mount_motion.stop_at_bank(g)
	g.player.position=dest
	if g.riding and is_instance_valid(g.mounted):
		var next_size:=preload("res://code/mount_stature.gd").travel_size(g)
		if not is_equal_approx(g.mounted.scale.x,next_size):g.rebuild_player()
	g.player.rotation.y=PI
	g.aim_last=g.player.basis.z
	g.dodge_time=0.
	g.walk_target=null
	g.world.frame_stage(_rooms[id] if away() else g.world.stage)
	if id>=ICE and id<=CITY:g.journey.arrive(id,_rooms[id])
	g.world.face_view(Vector3.FORWARD)
	g.world.follow(dest,0.,true)
	_portal(g,true)
	var gain:String=g.season.discover("place%d"%id,15) if id!=HOME else ""
	if id==HALL:
		g.hud.toast("%s   Moving staircase    ·    Banquet west    ·    Observatory east    ·    Cathedral north"%g.key_label(KEY_F)+gain,5.)
	else:g.hud.toast(NAMES[id]+gain+("   ·   %s for the library and lessons"%g.key_label(KEY_F) if timeless() else "   ·   %s for portals"%g.key_label(KEY_P)),2.6)

func crossing(g,dt:float)->bool:
	if pending<0:return false
	delay-=dt
	if delay<=0.:_arrive(g)
	return true

func cancel(g)->void:
	if is_instance_valid(_reader):_reader.cancel()
	pending=-1
	if is_instance_valid(_exit):_exit.queue_free()
	g.hud.toast("Portal closed",1.)

func confine(p:Vector3)->Vector3:
	if on_stairs():return stair._on_stair(p) if p.y>0. else stair._floor(p)
	p.y=0.
	if current==HALL and wing!=0:return Vector3(clampf(p.x,-5.5,5.5),0.,clampf(p.z,-11.,11.))
	if current==HALL:return Vector3(clampf(p.x,-7.,7.),0.,clampf(p.z,-13.,13.))
	return p.limit_length(9. if timeless() else 12.)
