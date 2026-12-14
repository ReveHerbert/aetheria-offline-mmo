extends CanvasLayer
const Balance=preload("res://code/battle_scale.gd")

const Schools = preload("res://code/wizard_schools.gd")
const Effects = preload("res://code/school_effects.gd")
const Courts = preload("res://code/arena_courts.gd")
const Triad = preload("res://code/arena_triad.gd")
const Isle = preload("res://code/arena_isle.gd")
var _isle:Isle
const Ladder = preload("res://code/arena_ladder.gd")
const Strait = preload("res://code/strait_routes.gd")
var crown=preload("res://code/watch_crown.gd").new()
var receipt:Dictionary={}
const LastWatch=preload("res://code/last_watch.gd")
var elimination:=false
var watch_size:=0
var _turn:=0
var _before_strait:=2

func battleground(strait:=false)->void:
	_field(10 if strait else 5,false)

func _select_watch(count:=0)->void:
	if state!="lobby" or choosing:return
	if count==0:
		match watch_size:
			0:watch_size=5
			5:watch_size=10
			10:watch_size=20
			_:watch_size=0
	elif LastWatch.ARMOUR.has(count):watch_size=count
	view.queue_redraw()

func last_stand(count:int)->void:
	if not LastWatch.ARMOUR.has(count) or choosing:return
	if state=="" and (game.gates.pending>=0 or game.hud.page not in ["","finder"]):return
	_field(count,true)

func _field(count:int,one_life:bool)->void:
	if state!="lobby" and (state!="" or not game.town):return
	var strait:=count>=10
	_before_strait=format_id()
	var next:=_next_map
	_next_map=0
	map_id=0
	PILLARS=Courts.LAYOUTS[0]
	ROCK=Courts.RADII[0]
	open(true,strait,one_life)
	_next_map=next
	size_mode=count
	team_count=2
	crown.active=not one_life
	elimination=one_life
	VITALITY=Balance.DUELIST*(LastWatch.ARMOUR[count] if one_life else 2.25 if strait else 1.75)
	start()
var map_id := 0
var _next_map := 0
var PILLARS: Array = Courts.LAYOUTS[0]
var ROCK: float = Courts.RADII[0]
const ROUND := 90.
const RANGE := 9.8
const BOT_SPEED := 3.2
const BOT_INTERVAL := .84
# Equal starting armour within a bracket. Pairs have no dedicated
# bot healer. Larger parties share one and need a smaller reserve.
const PLATE:={2:6.4,3:3.0,5:4.7,222:4.85}
var VITALITY:float=Balance.DUELIST*PLATE[2]
const TITLES := ["","Aven","Senn","Idris","Lyr","Enne","Isolde","Bastien","Vesper","Darian",
	"Neris","Orin","Sable","Gwyne","Silas","Iona","Corin","Maren","Tallis","Fenn",
	"Aveline","Lirien","Rhosyn","Irielle","Sorrel","Caelan","Corven","Merle","Sevrin","Ronan",
	"Miriel","Enid","Yvaine","Maerin","Nimue","Theon","Berenice","Aldin","Pharos","Tavia"]
var game
var view
var state := ""
var choosing := false
var preview := Schools.ARCANE
var _mouse_preview:=""
var preview_path := -1
var preview_aspect := 0
var preview_nacre := false
var book_error := false
const CLASS_SCHOOL := Schools.ASPECT_SCHOOLS
const CLASS_ROLE := ["","Ice and protection","Living sentinels","Gravity and starlight","Soul blades and renewal","Blades and afterimages"]
var size_mode := 2
const FORMATS:=[2,3,5,222]
const TEAM_NAMES:=["Tide","Ember","Moon"]
const HEADINGS:=[Vector3.RIGHT,Vector3(-.5,0,Triad.COS_30),Vector3(-.5,0,-Triad.COS_30)]
var team_count:=2
var spectator:=0

# size_mode always counts teammates including the player. Healing paths,
# portraits and the damage meter deliberately use only the first group.
func format_id()->int:
	return 222 if team_count==3 else size_mode

func format_label()->String:
	return "2v2v2" if team_count==3 else "%dv%d"%[size_mode,size_mode]

func set_format(id:int)->void:
	if id not in FORMATS or state not in ["","lobby"]:return
	watch_size=0
	team_count=3 if id==222 else 2
	size_mode=2 if id==222 else id
	VITALITY=Balance.DUELIST*PLATE[id]
	if is_instance_valid(view):view.queue_redraw()

var units: Array[Dictionary] = []
var target := -1
var heal_target := -1
var auto := false
var time_left := ROUND
var duel_seconds := 0.
var dash_cd := 0.
var winner := -1
var notice := ""
var _notice_end := 0.
var _keys := {}
var _resume := ""
var _walk
var _zoom:=21.3
var _pointer := Vector2.INF

func setup(g):
	game=g
	game.profile.arena_ladder=Ladder.clean(game.profile.get("arena_ladder"))
	layer=15
	view=preload("res://code/arena_view.gd").new()
	add_child(view)
	view.setup(self)

func map_name() -> String:
	if elimination:return "The Last Watch"
	if size_mode==10:return "The Strait"
	return Courts.NAMES[map_id]

func _reset_field() -> void:
	watch_size=0
	crown.active=false
	crown.POSTS=crown.ABBEY_POSTS
	if elimination or size_mode==10:
		elimination=false
		team_count=3 if _before_strait==222 else 2
		size_mode=2 if _before_strait==222 else _before_strait
		PILLARS=Courts.LAYOUTS[map_id]
		ROCK=Courts.RADII[map_id]
		VITALITY=Balance.DUELIST*PLATE[_before_strait]

func open(wide:=false,strait:=false,one_life:=false):
	book_error=false
	_reset_field()
	set_format(format_id())
	if not game.town and state=="":return
	# Only a new entry from the hub advances the rotation. Revisiting
	# the lobby and replaying a round keep the same sight lines.
	if game.town and state=="":
		map_id=_next_map
		_next_map=(_next_map+1)%Courts.LAYOUTS.size()
		PILLARS=Courts.LAYOUTS[map_id]
		ROCK=Courts.RADII[map_id]
	# Rebuild the island when leaving a battleground for an ordinary lobby.
	if strait:
		crown.POSTS=Strait.POSTS
		PILLARS=Strait.PILLARS
		ROCK=Strait.ROCK
	elif wide:PILLARS=crown.PILLARS
	elif map_id==0:PILLARS=Courts.LAYOUTS[0]
	release_keys()
	units.clear()
	spectator=0
	target=-1
	heal_target=-1
	choosing=false
	_preview()
	notice=""
	state="lobby"
	game.town=false
	game.high_tide=false
	game.riding=false
	game.run_finished=false
	game.hp=game.armour
	var models:=PackedStringArray()
	for i in game.LOOKS.size():models.append("wizard%d"%i)
	game.reset_stage("stars",models)
	game.hud.page="arena"
	game.hud.hide()
	game.world.stage.get_node("Joint0").hide()
	_isle=Isle.new()
	game.world.stage.add_child(_isle)
	if strait:
		_isle.build(game,PILLARS,ROCK,map_id,Strait.DEPTH,Strait.BREADTH)
		preload("res://code/strait_shore.gd").build(_isle,not one_life)
	else:_isle.build(game,PILLARS,ROCK,map_id,crown.STRETCH if wide else 1.)
	game.player.position=Vector3(0,0,2.1 if map_id==0 else 4.55)
	game.player.rotation.y=-.28
	_lobby_camera()

func _lobby_camera()->void:
	var point:Vector3=game.player.position
	var camera:Camera3D=game.world.camera
	var aspect:=camera.get_viewport().get_visible_rect().size.aspect()
	var depth:float=(8.8 if game.profile.nacrewing else 5.25)*tan(deg_to_rad(16.))/tan(deg_to_rad(camera.fov*.5))
	var offset:float=depth*tan(deg_to_rad(camera.fov*.5))*minf(aspect,1.78)*.185
	var elevation:=.77 if game.profile.nacrewing else 1.36
	camera.global_position=point+Vector3(-offset,elevation+(2.32 if game.profile.nacrewing else .25),depth)
	camera.look_at(point+Vector3(-offset,elevation,0),Vector3.UP)
	game.world.sky_light.global_position=point+Vector3(.4,2.6,1.4)
	view.queue_redraw()

func leave():
	_reset_field()
	set_format(format_id())
	_isle=null
	heal_target=-1
	release_keys()
	choosing=false
	state=""
	units.clear()
	game.hud.show()
	game.city()
	view.queue_redraw()

# Each bot owns its specialization. No arena actor borrows the player's
# class timers, healing target or selected path.
func _train(u:Dictionary)->void:
	var aspect:int=CLASS_SCHOOL.find(u.school)
	u.aspect=maxi(0,aspect)
	u.healing_path=2 if u.school==Schools.HEALER else 5 if u.school==4 else 0
	u.echo_ready=0.
	u.erase("sapling")
	u.erase("oak")

func respec(id:int):
	heal_target=-1
	_preview()
	if state=="lobby":
		_lobby_camera()
		game.magic.clear()
		if preview_aspect>=Schools.REAPER:game.schools.aspect_effect(preview_aspect,4,game.player.position,game.player.position+Vector3(.92,0,.4))
		else:Effects.cast(game,id,4,game.player.position,game.player.position+Vector3(.92,0,.4))
		game.animate(game.player.get_node("Figure"),"cast")
	elif not units.is_empty():
		units[0].school=id
		units[0].aspect=game.schools.aspect_for(id)
		units[0].nacrewing=game.profile.nacrewing
		units[0].erase("sapling")
		units[0].erase("oak")
		# The support slot can change hands without refreshing any resources.
		if size_mode>=3:
			units[2].school=1 if id==Schools.HEALER else Schools.HEALER
			units[2].following=-1
			_train(units[2])
			Schools.Regalia.dress(units[2].node,units[2].school)

func start():
	if state not in ["lobby","result"]:return
	if state=="lobby" and watch_size>0:
		last_stand(watch_size)
		return
	game.nacre_spells.reset()
	game.leap.reset()
	game.schools.paths.reset()
	game.schools.echo_until=0.
	# Rematches keep the same island, lighting and dressed actors.
	# Each receives a new combat record so nothing from a previous round leaks.
	game.orders.reset()
	var rematch:=state=="result"
	var pool:=units.duplicate() if rematch else []
	units.clear()
	release_keys()
	game.magic.clear()
	dash_cd=0.
	time_left=ROUND
	duel_seconds=0.
	_turn=0
	winner=-1
	spectator=0
	receipt.clear()
	state="battle"
	notice=""
	target=size_mode
	heal_target=-1
	var allies:=[game.profile.school,2 if game.profile.school!=2 else 4,1 if game.profile.school==6 else 6,5,0]
	var foes:=[5,0 if size_mode>=3 else 1,6,3,4]
	if size_mode>=10:
		allies.append_array([1,3,6,4,2])
		foes.append_array([2,4,6,1,3])
	if size_mode==20:
		allies.append_array(LastWatch.RESERVES)
		foes.append_array(LastWatch.RIVALS)
	var teams:=[allies,foes,[0,4]]
	for i in size_mode*team_count:
		var team:=floori(float(i)/size_mode)
		var offset:=i%size_mode
		var school:int=teams[team][offset]
		var side:=1. if team else -1.
		var pos:=Vector3(6.4*side,0.,(offset-(size_mode-1)*.5)*2.65)
		if size_mode>=10:pos=LastWatch.spawn(team,offset) if elimination else Strait.spawn(team,offset)
		if size_mode==5:pos=LastWatch.chevron(team,offset)
		if team_count==3:pos=Triad.spawn(map_id,i)
		var u:Dictionary
		if rematch:
			u={"node":pool[i].node,"figure":pool[i].figure,"tag":pool[i].tag}
			u.node.position=pos
			u.node.rotation=Vector3.ZERO
		elif i==0:
			u={"node":game.player,"figure":game.player.get_node("Figure"),"tag":game.profile.hero_name}
			game.player.position=pos
		else:
			u=game.actor("wizard%d"%(i%game.LOOKS.size()),pos,TITLES[i])
		u.merge({"team":team,"school":school,"aspect":game.schools.aspect_for(school) if i==0 else 0,
			"armour":VITALITY,"max_hp":VITALITY,"hp":VITALITY,
			"cd":[0.,0.,0.,0.,0.,7.],"shield":0.,"damage":0.,"healing":0.,"kills":0,
			"stun":0.,"rooted":0.,"immune":0.,"mark":-1,"mark_time":0.,
			"bloom":0.,"choice":-1,"rethink":0.,"pause":.32+.14*(offset if team_count==3 or size_mode>=5 else i),
			"barrier":0.,"cast":0.,"lane":pos.z},true)
		if elimination:
			# Let all four wings take the initiative in the first second.
			u.pause=.32+.14*(offset%5)+.035*floori(offset/5.)
		if i>0:_train(u)
		# The current round keeps its form while the fallen player browses
		# a different loadout. Respawn and rematch apply the new selection.
		else:u.nacrewing=game.profile.nacrewing
		units.append(u)
		Schools.Regalia.dress(u.node,school)
		game.face(u.node,HEADINGS[team] if team_count==3 else Vector3.LEFT*side)
		game.animate(u.figure,"idle")
	if crown.active:crown.begin(self)
	game.meter.begin(true)
	# The allied group always starts on the west side. Keep a rematch
	# independent of any camera changes while spectating.
	if elimination or team_count==3:
		target=_best_enemy(0)
		_isle._wizard=game.player
	game.world.face_view(Vector3.RIGHT)
	_camera()
	view.queue_redraw()

func _camera(dt:=0.):
	var subject:Node3D=game.player
	if elimination and not units.is_empty() and units[0].hp<=0.:
		if units[spectator].hp<=0.:LastWatch.watch(self)
		if spectator>0:subject=units[spectator].node
	elif team_count==3 and not units.is_empty() and units[0].hp<=0.:
		var choice:=1 if units[1].hp>0. else target
		if not _enemy(0,choice) and choice!=1:choice=_best_enemy(0)
		if choice>=1 and units[choice].hp>0.:
			if choice!=spectator:
				spectator=choice
				if choice>=size_mode:target=choice
				_isle._wizard=units[choice].node
				var opponent:=_best_enemy(choice)
				if opponent>=0:
					game.world.face_view(units[opponent].node.position-units[choice].node.position)
			subject=units[choice].node
	if game.world.mmo:
		game.world.follow(subject.position,dt,false)
		return
	var aim:=Vector3(0,.45,.2)
	if not units.is_empty():aim+=subject.position*clampf((22.-_zoom)*.062,.04,.48)
	var camera:Camera3D=game.world.camera
	if game.world.diagonal:
		var ratio:float=game.get_viewport().get_visible_rect().size.aspect()
		var tight:=clampf((1.78-ratio)*1.5,0.,.66)
		var dist:=_zoom+1.6+tight*2.7
		if crown.active or elimination:
			aim=subject.position*Vector3(.87,0.,.86)+Vector3(0.,.86,0.)
		else:
			# The spectator can be on either side. Keep the hero on the
			# near half of the field even at the shortest zoom.
			var drift:float=clampf((24.-_zoom)*.051+tight*.31,.22,.69)
			aim=subject.position*drift+Vector3(0.,.84,0.)
		camera.global_position=aim+game.world.Lens.FIELD.normalized()*dist
	elif crown.active or elimination:
		aim.z=subject.position.z*clampf(.62+(21.3-_zoom)*.043,.53,.9)
		if size_mode>=10:
			aim.x=subject.position.x*.83
			aim.z=subject.position.z*.85
		camera.global_position=aim+Vector3(.06,.811,.626).normalized()*(_zoom+1.6)
	else:camera.global_position=aim+Vector3(.06,.68,.73).normalized()*_zoom
	camera.look_at(aim,Vector3.UP)
	game.world.sky_light.global_position=subject.position+Vector3(-1.,2.8,.85)

func release_keys():
	if game:game.harbor_pad.suspend()
	if game and game.world:game.world.view.release()
	if game:game.leap.release(true)
	_keys.clear()
	_walk=null
	auto=false

func _choose(on:bool):
	book_error=false
	release_keys()
	choosing=on
	_preview()
	if state=="":
		game.hud.page="schools" if on else ""
		game.walk_target=null
		game.primary_keys.clear()
		game.held_basic=false
		game.auto_attack=false
		game.set_revive_held(false)
		game.hud.clear_spell_tip()
		game.hud.refresh(0.)
	view.queue_redraw()

func _preview(hit:="")->void:
	_mouse_preview=hit
	preview=game.profile.school
	preview_aspect=game.schools.aspect_for(preview)
	preview_path=-1
	preview_nacre=game.profile.nacrewing
	if hit=="nacre":
		preview_nacre=true
		preview=1
		preview_aspect=0
	elif hit.begins_with("class"):
		preview_nacre=false
		preview_aspect=hit.right(1).to_int()
		preview=CLASS_SCHOOL[preview_aspect]
	elif hit.begins_with("path"):
		preview_nacre=false
		preview_aspect=0
		preview=Schools.HEALER
		preview_path=hit.right(1).to_int()
	elif hit.begins_with("school"):
		preview_nacre=false
		preview_aspect=0
		preview=hit.right(1).to_int()

func _apply(id:int,aspect:=0,nacre:=false,path:=-1):
	if nacre:
		book_error=not game.profile.nacrewing and not game.set_nacrewing(true,game.profile.nacre_skin,false,true)
	elif aspect>0:book_error=not game.schools.choose_class(aspect)
	else:book_error=not game.schools.choose(id,path)
	if book_error:
		view.queue_redraw()
		return
	_preview()
	if choosing:_choose(false)
	if state=="":
		var role:String="Flight and control" if preview_nacre else CLASS_ROLE[preview_aspect] if preview_aspect else Schools.ROLES[preview]
		game.hud.toast(game.schools.title(preview)+"   ·   "+role,1.2)
	view.queue_redraw()

func _apply_path(path:int) -> void:
	_apply(Schools.HEALER,0,false,path)

func _pause():
	release_keys()
	if state=="paused":state=_resume
	else:
		_resume=state
		state="paused"

func zoom_pad(amount:float)->void:
	_zoom=clampf(_zoom+amount,15.,24.)

# Browsing never changes a loadout, spends a save or restarts a spell.
# Up/down visits the full class list, including Nacrewing. The shoulders browse paths.
func _browse_book(key:int)->bool:
	_mouse_preview=""
	if key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		var schools:=Schools.NAMES.size()
		var last:=schools+Schools.ASPECTS.size()-1
		var index:=last if preview_nacre else schools-1+preview_aspect if preview_aspect else preview
		index=posmod(index+(1 if key==JOY_BUTTON_DPAD_DOWN else -1),last+1)
		_preview("nacre" if index==last else "school%d"%index if index<schools else "class%d"%(index-schools+1))
	elif key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		var path:int=preview_path if preview_path>=0 else game.profile.healing_path
		var direction:=1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1
		_preview("path%d"%posmod(path+direction,game.schools.paths.TITLES.size()))
	elif key==JOY_BUTTON_X or (choosing and key==JOY_BUTTON_A):
		if preview_path>=0:_apply_path(preview_path)
		else:_apply(preview,preview_aspect,preview_nacre)
	elif choosing and key==JOY_BUTTON_B:_choose(false)
	else:return false
	return true

func pad_button(key:int)->void:
	var pad=game.harbor_pad
	if choosing or state=="lobby":
		view.queue_redraw()
		if _browse_book(key) or choosing:return
	match state:
		"lobby":
			if key==JOY_BUTTON_A:start()
			elif key==JOY_BUTTON_LEFT_STICK:_select_watch()
			elif key==JOY_BUTTON_Y:battleground()
			elif key==JOY_BUTTON_RIGHT_STICK:battleground(true)
			elif key==JOY_BUTTON_B:leave()
			elif key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
				var direction:=1 if key==JOY_BUTTON_DPAD_RIGHT else -1
				set_format(FORMATS[posmod(FORMATS.find(format_id())+direction,FORMATS.size())])
			return
		"result":
			if key==JOY_BUTTON_A:start()
			elif key==JOY_BUTTON_B:leave()
			elif key==JOY_BUTTON_BACK:open()
			return
		"paused":
			if key==JOY_BUTTON_X:_choose(true)
			elif key in [JOY_BUTTON_START,JOY_BUTTON_A]:_pause()
			elif key==JOY_BUTTON_Y:game.set_camera_view(not game.world.mmo)
			elif key==JOY_BUTTON_B:leave()
			elif key==JOY_BUTTON_BACK:open()
			return
	if state!="battle":return
	if key==JOY_BUTTON_START:
		_pause()
		return
	if units[0].hp<=0. and key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		var direction:=1 if key==JOY_BUTTON_DPAD_RIGHT else -1
		if elimination:LastWatch.watch(self,direction)
		elif team_count==3 and units[1].hp<=0.:_cycle(direction)
		return
	if not pad.fighting(game):return
	match key:
		JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT:
			_cycle(1 if key==JOY_BUTTON_DPAD_RIGHT else -1)
		JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN:
			if units[0].school==Schools.HEALER:
				var next:int=pad.ally_index(units,size_mode,heal_target,key==JOY_BUTTON_DPAD_DOWN)
				_toggle_mend(heal_target if next==-1 else next)
		JOY_BUTTON_RIGHT_STICK:
			if game.world.mmo:game.world.view.recenter_pad(game)
			else:_zoom=21.3
		JOY_BUTTON_X:
			if dash_cd>0.:game.leap.press(dash_cd)
			else:_dash(true)
		_:
			var spell:int=pad.SLOTS.find(key)+1
			if spell==1:pad.repeating=true
			if spell in range(1,6):_cast(0,spell,target)

func _cycle(direction:int)->void:
	for n in range(1,units.size()+1):
		var next:=posmod(target+n*direction,units.size())
		if _enemy(0,next):
			target=next
			break

func handle(event:InputEvent) -> bool:
	if not is_instance_valid(view):return false
	# Keep the latest pointer even before K. A dash on the first frame
	# can precede the first mouse event in the new arena.
	if event is InputEventMouse:_pointer=event.position
	var key:=0
	var down:=false
	var num:=0
	if event is InputEventKey and not event.echo:
		key=event.physical_keycode if event.physical_keycode else event.keycode
		down=event.pressed
		if down and key in [KEY_T,KEY_K] and (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
			return false
		if key>=KEY_1 and key<=KEY_9:num=key-KEY_1+1
		if key>=KEY_KP_1 and key<=KEY_KP_9:num=key-KEY_KP_1+1
		if not down:_keys.erase(key)
	if not choosing and state=="":
		if down and key==KEY_T and game.hud.page=="":
			_choose(true)
			return true
		return false
	var click:=""
	var hit:=""
	if event is InputEventMouse:
		if event is InputEventMouseMotion and (choosing or state=="lobby"):
			hit=view.pick(event.position)
			if game.harbor_pad.using_pad and event.relative.is_zero_approx():return true
			if hit!=_mouse_preview or game.harbor_pad.using_pad:
				game.harbor_pad.using_pad=false
				_preview(hit)
				view.queue_redraw()
		elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			hit=view.pick(event.position)
			if event.button_index==MOUSE_BUTTON_LEFT:click=hit
	if choosing or state=="lobby":
		if down or not click.is_empty():view.queue_redraw()
		if (down and key==KEY_ESCAPE) or click=="close" or (choosing and down and key==KEY_T):
			if choosing:_choose(false)
			else:leave()
		elif down and key>=KEY_F1 and key<=KEY_F6 and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
			_apply_path(key-KEY_F1)
		elif down and key in [KEY_F7,KEY_F8] and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
			var which:=Schools.REAPER if key==KEY_F7 else Schools.SILKBLADE
			_apply(CLASS_SCHOOL[which],which)
		elif click=="nacre" or (down and key==KEY_F9 and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed)):_apply(1,0,true)
		elif click.begins_with("path"):_apply_path(click.trim_prefix("path").to_int())
		elif down and key in [KEY_0,KEY_KP_0]:_apply(CLASS_SCHOOL[3],3)
		elif down and num>=8:_apply(CLASS_SCHOOL[num-7],num-7)
		elif click.begins_with("class"):
			var aspect:=click.right(1).to_int()
			_apply(CLASS_SCHOOL[aspect],aspect)
		elif down and num:_apply(num-1)
		elif click.begins_with("school"):_apply(click.trim_prefix("school").to_int())
		elif not choosing:
			if down and key==KEY_L and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
				_select_watch()
				return true
			if click.begins_with("watch"):
				_select_watch(click.trim_prefix("watch").to_int())
				return true
			if down and key==KEY_TAB:
				var step:=-1 if event.shift_pressed else 1
				set_format(FORMATS[posmod(FORMATS.find(format_id())+step,FORMATS.size())])
			if (down and key==KEY_G and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed)) or click=="strait":
				battleground(true)
				return true
			if (down and key==KEY_N) or click=="beacons":
				battleground()
				return true
			if click in ["mode2","mode3","mode5","mode222"]:set_format(click.trim_prefix("mode").to_int())
			if (down and key in [KEY_ENTER,KEY_KP_ENTER]) or click=="start":start()
		return true
	if (down and key==KEY_T) or (state=="paused" and click=="attune"):
		_choose(true)
		return true
	if state in ["result","paused"]:
		if click=="close" or (down and key==KEY_ESCAPE and state=="result"):leave()
		elif click=="lobby" or (down and key==KEY_K):open()
		elif state=="paused" and click=="camera":
			game.set_camera_view(not game.world.mmo)
			view.queue_redraw()
		elif state=="paused" and (click=="resume" or down and key==KEY_ESCAPE):_pause()
		elif state=="result" and (click=="again" or down and key==KEY_R):start()
		return true
	if down and key==KEY_ESCAPE:
		_pause()
		return true
	if down and key==KEY_TAB:
		if elimination and units[0].hp<=0.:LastWatch.watch(self,-1 if event.shift_pressed else 1)
		else:_cycle(1)
		return true
	if state!="battle" or units[0].hp<=0.:return true
	if down:
		_keys[key]=true
		if num>=1 and num<=5:_cast(0,num,target)
		if key==KEY_SPACE:
			if dash_cd>0.:game.leap.press(dash_cd)
			else:_dash()
		if key in [KEY_6,KEY_KP_6]:_dash()
	elif click=="spell6":_dash()
	elif click.begins_with("spell"):_cast(0,click.right(1).to_int(),target)
	elif click.begins_with("unit"):
		var index:=click.trim_prefix("unit").to_int()
		if _enemy(0,index):target=index
		else:_toggle_mend(index)
	elif event is InputEventMouseButton and event.pressed:
		if not game.world.mmo and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom=clampf(_zoom+(-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.),15.,24.)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if not hit.is_empty():return true
			# Body hits stay out of view.pick(). Shoulder view delivers a tap
			# here only after release, and consumes an orbit without a tap.
			if units[0].school==Schools.HEALER and _toggle_mend(_pick_body(event.position,true)):return true
			if game.world.mmo:return true
			auto=false
			var point=game.world.ground_point(event.position)
			if point!=null:_walk=_floor(point)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			var id:=_pick_enemy(event.position,hit)
			if id<0 and not hit.is_empty():return true
			auto=id>=0
			if auto:
				target=id
				_walk=null
				_cast(0,1,target)
	return true

func _toggle_mend(index:int)->bool:
	if index<0 or index>=size_mode or units[0].school!=Schools.HEALER or units[index].hp<=0.:return false
	heal_target=-1 if heal_target==index else index
	# The live cue tracks reach and cooldown for the pinned ally.
	_say("Automatic healing" if heal_target<0 else "")
	return true

func _pick_enemy(pos:Vector2,hit:String) -> int:
	if hit.begins_with("unit"):
		var id:=hit.trim_prefix("unit").to_int()
		if _enemy(0,id):return id
	# Don't reach through friendly labels or the spell bar to a rival.
	if not hit.is_empty():return -1
	return _pick_body(pos,false)

func _pick_body(pos:Vector2,include_allies:bool)->int:
	# In a shoulder view a nearby robe can fill much of the screen.
	# Resolve front to back so a rival can shield a teammate from the mouse.
	var camera:Camera3D=game.world.camera
	var origin:=camera.project_ray_origin(pos)
	var end:=origin+camera.project_ray_normal(pos)*camera.far
	var best:=-1
	var nearest:=INF
	const RADIUS:=.41
	for i in range(0 if include_allies else size_mode,units.size()):
		if units[i].hp<=0.:continue
		var figure:Node3D=units[i].figure if include_allies else units[i].node
		if not figure.is_visible_in_tree():continue
		var foot:=figure.global_position
		if camera.is_position_behind(foot+Vector3.UP):continue
		var pair:=Geometry3D.get_closest_points_between_segments(origin,end,foot+Vector3.UP*.32,foot+Vector3.UP*1.73)
		var gap2:=pair[0].distance_squared_to(pair[1])
		if gap2>RADIUS*RADIUS:continue
		var depth:=origin.distance_to(pair[0])-sqrt(RADIUS*RADIUS-gap2)
		if depth<nearest:
			best=i
			nearest=depth
	if include_allies and best>=0 and best<size_mode and is_instance_valid(_isle):
		var impact:=origin+camera.project_ray_normal(pos)*nearest
		# Use the actual spire silhouette. High camera angles see over the
		# same stone that stops a cast, and the player's near cover fades.
		for rock in _isle._columns:
			if not rock.is_visible_in_tree():continue
			var start:=rock.to_local(origin)
			var stop:=rock.to_local(impact)
			if rock.get_aabb().intersects_segment(start,stop)==null:continue
			if _isle._sight(rock.global_position,game.player.global_position,origin)<.5:continue
			var tree:=rock.mesh.generate_triangle_mesh()
			if tree and not tree.intersect_segment(start,stop).is_empty():return -1
	return best

func _enemy(i:int,j:int) -> bool:
	return j>=0 and j<units.size() and units[i].team!=units[j].team and units[j].hp>0.

func _floor(point:Vector3) -> Vector3:
	point.y=0.
	var edge:=Vector2(point.x/11.,point.z/(6.3*crown.STRETCH if crown.active or elimination else 6.3)).length()
	if size_mode>=10:edge=Vector2(point.x/(11.*Strait.BREADTH),point.z/(6.3*Strait.DEPTH)).length()
	if edge>1.:point/=edge
	for p in PILLARS:
		var offset:Vector3=point-p
		if offset.length()<ROCK+.28:
			point=p+(offset.normalized() if offset.length()>.001 else Vector3.RIGHT)*(ROCK+.28)
	return point

func _blocked(a:Vector3,b:Vector3,margin:=0.) -> bool:
	# Even at the top of a jump the rock still covers a wizard.
	a.y=0.
	b.y=0.
	if a.distance_squared_to(b)<.00001:return false
	for p in PILLARS:
		if Geometry3D.get_closest_point_to_segment(p,a,b).distance_to(p)<ROCK+margin:return true
	return false

func _path(a:Vector3,b:Vector3) -> Vector3:
	a.y=0.
	b.y=0.
	# Resolve the first obstruction on the actual movement segment. Choosing
	# by scene order can push a wizard into the near pillar forever.
	var dir:=a.direction_to(b)
	var nearest:=INF
	var waypoint:=b
	for p in PILLARS:
		var foot:=Geometry3D.get_closest_point_to_segment(p,a,b)
		var along:=a.distance_squared_to(foot)
		if along>=nearest or foot.distance_to(p)>=ROCK+.26:continue
		nearest=along
		var across:=Vector3(-dir.z,0,dir.x)
		if across.dot(foot-p)<0.:across=-across
		waypoint=p+across*(ROCK+.64)
	return a.direction_to(waypoint)

func _direction() -> Vector3:
	var d:=Vector3(int(_keys.has(KEY_D) or _keys.has(KEY_RIGHT))-int(_keys.has(KEY_A) or _keys.has(KEY_LEFT)),0,
		int(_keys.has(KEY_S) or _keys.has(KEY_DOWN))-int(_keys.has(KEY_W) or _keys.has(KEY_UP)))
	if game.world.mmo and game.world.view.strafing():
		d.x=game.world.view.strafe_axis()
		_walk=null
	if d==Vector3.ZERO:
		var stick:Vector2=game.harbor_pad.movement()
		if not stick.is_zero_approx():
			_walk=null
			return game.world.view_direction(Vector3(stick.x,0.,stick.y))
	if d!=Vector3.ZERO:_walk=null
	return game.world.view_direction(d.normalized()) if d!=Vector3.ZERO else Vector3.ZERO

func _dash(from_pad:=false):
	var hero:=units[0]
	if dash_cd>0. or hero.stun>0.:return
	var pos:Vector3=hero.node.position
	var dir:=_direction().normalized()
	if dir==Vector3.ZERO:
		var point=game.world.ground_point(_pointer) if not from_pad and _pointer.is_finite() else null
		dir=pos.direction_to(point) if point!=null and pos.distance_to(point)>.1 else (game.world.view_direction(Vector3.FORWARD) if game.world.mmo else hero.node.basis.z)
	for step in 13:
		var dest:=_floor(pos+dir*.26)
		if _blocked(pos,dest,.25):break
		pos=dest
	game.magic.arc(hero.node.position+Vector3.UP,pos+Vector3.UP,Color("#a3d8e6"),.032)
	game.sound("step",true)
	game.leap.dash(pos-hero.node.position,0.)
	hero.node.position=pos
	hero.immune=.32
	hero.rooted=0.
	dash_cd=4.
	game.schools.after_step()
	_walk=null

func _best_enemy(id:int) -> int:
	var u:=units[id]
	var score:=INF
	var best:=-1
	var available:=-1
	var open_score:=INF
	var origin:Vector3=u.node.position
	# In a two-sided field the opposing company is contiguous. The third
	# team still needs the entire roster for its pressure estimate.
	var start:=size_mode if team_count==2 and u.team==0 else 0
	var end:=size_mode if team_count==2 and u.team==1 else units.size()
	for j in range(start,end):
		var candidate:=units[j]
		if candidate.hp<=0. or candidate.team==u.team:continue
		var point:Vector3=candidate.node.position
		var dist:=origin.distance_to(point)
		var base:float=dist+3.*candidate.hp/VITALITY
		var priority:=.8 if candidate.school==6 else 0.
		var weight:=base-priority
		if elimination and id!=0 and dist<=RANGE:
			weight-=4.2*(1.-smoothstep(.15,.55,candidate.hp/VITALITY))
		# This is the lowest possible cost. Cover and pressure can only
		# increase it. Once a legal shot exists, pursuit is a fallback
		# we cannot use, even if its raw score is lower.
		var ready:bool=id!=0 and dist<=RANGE and candidate.immune<=0.
		if available>=0:
			if not ready or weight>=open_score:continue
		elif not ready and weight>=score:continue
		var covered:=_blocked(origin,point)
		if covered:weight=base+4.-priority
		# Estimate pressure from the visible third duo, without consulting
		# another wizard's private target or the player's selection.
		if team_count==3 and id!=0:
			for attacker in units:
				if attacker.hp<=0. or attacker.team in [u.team,candidate.team]:continue
				var pos:Vector3=attacker.node.position
				if pos.distance_to(candidate.node.position)<minf(dist,5.25) and not _blocked(pos,candidate.node.position):
					weight+=1.65
		if weight<score:
			score=weight
			best=j
		# Bots can engage now instead of chasing a low-health opponent
		# behind stone. Keep the usual pursuit if no legal shot exists.
		if ready and not covered and weight<open_score:
			open_score=weight
			available=j
	return available if available>=0 else best

func _lowest(id:int) -> int:
	var result:=id
	for i in units.size():
		var ally:=units[i]
		if ally.team!=units[id].team or ally.hp<=0. or ally.hp>=units[result].hp:continue
		if ally.node.position.distance_to(units[id].node.position)>RANGE:continue
		if not _blocked(ally.node.position,units[id].node.position):result=i
	return result

func recovery_scale() -> float:
	# All healing and ward callers use the same constant throughout a match.
	return 1.

func _proc_multiplier(u:Dictionary,healing:bool)->int:
	var player:=is_same(u,units[0])
	var crit:bool=game.orders.crit(game.profile) if player else game.orders.rolls.randf()<.1
	if not crit:return 1
	if not player:game.orders.criticals+=1
	var tier:int=game.orders.rolls.randi_range(2,5)
	if u.get("proc_until",0.)<=game.clock or tier>=u.get("proc_multiplier",0):
		u.proc_until=game.clock+1.25
		u.proc_multiplier=tier
		u.proc_heal=healing
	return tier

func _heal(u:Dictionary,ally:Dictionary,amount:float):
	if ally.hp<=0. or ally.hp>=VITALITY or amount<=0.:return
	if u.school==Schools.HEALER:amount*=2.
	if u.get("healing_path",0)==2 and not is_same(u,units[0]) and ally.hp<ally.max_hp*.5:amount*=4./3.
	var actual:=minf(VITALITY-ally.hp,amount*Balance.RESTORE*_proc_multiplier(u,true))
	ally.hp+=actual
	u.healing+=actual

func _hurt(u:Dictionary,foe:Dictionary,power:float):
	if game.nacre_spells.protected_ally(foe):return
	if foe.immune>0. or foe.hp<=0. or power<=0.:return
	var tier:=_proc_multiplier(u,false)
	power*=Balance.DAMAGE*1.35*tier
	var absorbed:=minf(power,foe.shield)
	foe.shield-=absorbed
	var actual:=minf(foe.hp,power-absorbed)
	foe.hp-=actual
	u.damage+=actual
	if u.team==0:game.meter.record(units.find(u),foe,actual,tier>1)
	if foe.hp<=0.:
		if heal_target>=0 and (is_same(foe,units[heal_target]) or is_same(foe,units[0])):heal_target=-1
		u.kills+=1
		if state=="battle" and u.team==0 and foe.team!=0:game.season.defeated()
		foe.node.rotation.z=PI*.5
		foe.node.position.y=.28
		game.animate(foe.figure,"idle")
		if is_same(foe,units[0]):
			# School choices while watching the team apply to the next round.
			foe.fallen_path=game.profile.healing_path
			game.leap.reset()
			release_keys()
		if target>=0 and is_same(foe,units[target]):auto=false

func _say(text:String):
	notice=text
	_notice_end=game.clock+1.

func _grove_watch(owner:Dictionary,key:String,dt:float)->void:
	# Each tree holds its ground for four pulses. Cover and distance
	# are measured from that trunk on each pulse, never from the wizard.
	var tree:Dictionary=owner[key]
	tree.age+=dt
	var trunk:Vector3=tree.at
	var duration:=6. if key=="oak" else 4.5
	while tree.next<=tree.age and tree.next<duration:
		tree.next+=duration*.25
		if key=="oak":
			for j in units.size():
				var ally:=units[j]
				if ally.team!=owner.team:continue
				if ally.hp<=0. or ally.hp>=VITALITY:continue
				var spot:Vector3=ally.node.position
				if spot.distance_to(trunk)>4.6 or _blocked(trunk,spot):continue
				_heal(owner,ally,6.)
				game.magic.arc(trunk+Vector3.UP*2.,spot+Vector3.UP,Color("#a3e6ba"),.021)
			continue
		var closest:=-1
		var radius:=4.6
		for j in units.size():
			if units[j].team==owner.team or units[j].hp<=0. or units[j].immune>0.:continue
			var point:Vector3=units[j].node.position
			var gap:=point.distance_to(trunk)
			if gap>radius or _blocked(trunk,point):continue
			closest=j
			radius=gap
		if closest>=0:
			var rival:=units[closest]
			game.magic.arc(trunk+Vector3.UP*2.15,rival.node.position+Vector3.UP*.92,Color("#9ae093"),.027)
			_hurt(owner,rival,7.)
	if tree.age>=duration:owner.erase(key)

func _held(u:Dictionary) -> bool:
	# Winter Reliquary releases its ally when the shell ends. Self-casts allow movement.
	return u.stun>0. or (u.team==0 and not is_same(u,units[0]) and game.nacre_spells.protected_ally(u))

func _cast(i:int,slot:int,j:int) -> bool:
	if i==0 and game.profile.nacrewing:return game.nacre_spells.pvp(self,slot,j)
	var u:=units[i]
	if u.hp<=0. or u.cd[slot]>0. or _held(u) or (u.cast>.21 and slot==1):return false
	var kind:int=u.school
	var aspect:int=u.get("aspect",0)
	var origin:Vector3=u.node.position
	var heal:=kind==Schools.HEALER and slot in [1,2,3,5]
	var ward:=slot==4 and kind in [1,4,6]
	var self_cast:=ward or (slot==4 and kind==0)
	if heal:
		if slot==2 and i==0 and heal_target>=0:
			if heal_target<size_mode and units[heal_target].hp>0.:j=heal_target
			else:heal_target=-1
		if slot==1:
			j=_lowest(i)
			if i==0 and heal_target>=0 and heal_target<size_mode:
				var chosen:=units[heal_target]
				var spot:Vector3=chosen.node.position
				if chosen.hp>0. and chosen.hp<VITALITY and origin.distance_to(spot)<=RANGE and not _blocked(origin,spot):
					j=heal_target
		elif slot!=2 or j<0 or j>=units.size() or units[j].team!=u.team:j=_lowest(i)
		if units[j].hp<=0. or units[j].hp>=VITALITY:
			if i==0 and slot==2:
				_say("Target at full health" if heal_target>=0 else "No wounded ally in reach and sight")
			return false
	elif self_cast:j=i
	elif not _enemy(i,j):
		j=_best_enemy(i)
		if j<0:return false
		if i==0:target=j
	var dest:Vector3=units[j].node.position
	if origin.distance_to(dest)>RANGE or _blocked(origin,dest):
		if i==0 and (slot!=1 or not auto):_say("Move closer" if origin.distance_to(dest)>RANGE else "Stone blocks the cast")
		return false
	u.cd[slot]=Schools.BOOK[kind][slot-1].cd
	# Last Watch's compact rows have no room for a spell log. Only record
	# casts that passed all checks. The round clock also stops while paused.
	if size_mode==20 and u.team==1:
		u.last_spell=slot
		u.cast_at=time_left
	u.cast=.35
	game.face(u.node,dest-origin)
	game.animate(u.figure,"cast")
	var launch:Vector3=origin+Vector3.UP*(game.leap.height if i==0 else .0)
	var echo:bool=i==0 and game.schools.take_echo(aspect,slot)
	if i!=0 and aspect==Schools.SILKBLADE:
		echo=slot in [3,5] and u.echo_ready>0. and u.echo_ready>=ROUND-time_left
		if slot==2:u.echo_ready=ROUND-time_left+3.5
		if echo:u.echo_ready=0.
	if echo:game.schools.aspect_effect(aspect,slot,launch+Vector3.RIGHT*.7,dest+Vector3.RIGHT*.55)
	if i==0:game.magic.Litany.cast(game.magic,kind,slot,aspect,game.profile.healing_path,launch+Vector3.UP*1.41,dest,u.node.global_basis.z)
	if aspect<3:Effects.cast(game,kind,slot,launch,dest,i == 0)
	if aspect:
		# The oak model is offset from the caster. Keep its roots inside the
		# island edge and on this side of a pillar even when cast in a jump.
		var visual_origin:=launch
		if aspect==2 and slot==2:
			u.sapling={"at":dest,"age":0.,"next":.55}
		if aspect==2 and slot==4:
			var trunk:=_floor(origin+Vector3.FORWARD*.75)
			if _blocked(origin,trunk):trunk=origin
			u.oak={"at":trunk,"age":0.,"next":.75}
			visual_origin=trunk-Vector3.FORWARD*.75
		game.schools.aspect_effect(aspect,slot,visual_origin,dest)
		if (aspect==1 and slot==4) or (aspect==2 and slot==3):
			var patient:=units[_lowest(i)]
			if patient.hp<VITALITY:
				_heal(u,patient,28. if aspect==1 else 16.)
				game.magic.mend_land(patient.node)
	if i==0:game.spell_voice(kind,slot,aspect,game.profile.healing_path)
	elif slot>=3 and (duel_seconds>0. or i==1):game.spell_sound(kind,slot,true)
	var specialized:bool=i==0 and kind==6 and game.profile.healing_path>0
	if specialized:game.schools.paths.cast(game,slot,j,true)
	elif heal and slot==1:
		_heal(u,units[j],8.)
		game.magic.mend_land(units[j].node)
	if heal and slot==1:
		if i==0:game.orders.cast(game,1,{},true)
		return true
	# Read the central mark before shattering it, independent of unit order.
	var souls:=0
	var chain:bool=aspect==1 and slot==3 and units[j].mark==1 and units[j].mark_time>0.
	for n in units.size():
		var a:=units[n]
		if a.hp<=0. or a.node.position.distance_to(origin)>RANGE+.01 or _blocked(origin,a.node.position):continue
		if a.team==u.team:
			if i>0 and u.healing_path==5 and ward:_heal(u,a,12.)
			if not specialized and heal and (slot!=2 or n==j):_heal(u,a,64. if slot==2 else 41. if slot==3 else 103.)
			if aspect in [1,2] and slot==4:
				var cover:=56. if aspect==1 and i==n else 39.
				a.shield=maxf(a.shield,cover*Balance.ARMOUR*recovery_scale())
				a.barrier=6. if aspect==2 else 3.
				if n!=i:game.magic.arc(origin+Vector3.UP,a.node.position+Vector3.UP,Schools.COLORS[kind],.023)
			elif (ward and (kind!=1 or i==n)) or (kind==4 and slot==5):
				a.shield=maxf(a.shield,(64. if kind==1 else 42.)*Balance.ARMOUR*recovery_scale())
				a.barrier=3.
			continue
		if heal or (ward and kind!=1) or a.immune>0.:continue
		var splash:float=[0.,0.,2.55,2.1,4.6,RANGE*2][slot]
		if chain:splash=4.1
		if aspect==3:splash=[0.,0.,3.2,3.2,6.35,RANGE*2][slot]
		if kind==2 and slot==4:splash=6.
		if n!=j and a.node.position.distance_to(dest)>splash:continue
		if aspect and n!=j and slot in [2,3,4] and _blocked(dest,a.node.position):continue
		if aspect==3 and slot==4 and n!=j:
			game.magic.arc(dest+Vector3.UP,a.node.position+Vector3.UP,Schools.COLORS[3],.043)
		if chain and n!=j:
			game.magic.arc(dest+Vector3.UP,a.node.position+Vector3.UP,Schools.COLORS[1],.037)
			a.rooted=maxf(a.rooted,.55)
		var power:float=[0.,[15.,14.,12.,14.,16.,17.,13.][kind],21.,49.,36.,78.][slot]
		if aspect in [1,2] and slot==4:power=18.
		if aspect==3:power=[0.,14.,19.,53.,39. if n==j else 31.,86.][slot]
		if kind==2 and slot==3:power=71.
		if aspect==Schools.REAPER:
			power=[0.,18.,22.,51.,36.,78.][slot]
			if slot==5 and a.hp<VITALITY*.35:power*=Schools.FINISH_DAMAGE
		if aspect==Schools.SILKBLADE:
			power=[0.,13.,20.,43.,32.,70.][slot]
			if echo:power*=Schools.ECHO_DAMAGE
		if slot==2 or slot==4 and kind in [0,1]:
			a.rooted=1.55 if kind in [0,1,3] else .72
			a.stun=.85 if kind==2 else .5 if aspect==3 else .28
		if slot==1 and kind==4:a.rooted=maxf(.12,a.rooted)
		if slot==1 and kind==0:a.bloom=.19
		if slot==5 and kind==1:a.rooted=1.5
		if aspect in [1,2] and slot==5:
			a.rooted=maxf(a.rooted,1.1)
			a.mark=kind
			a.mark_time=3.5
		if (aspect==3 and slot in [1,4]) or (aspect==Schools.SILKBLADE and slot in [2,4]):
			a.mark=kind
			a.mark_time=3.5
		if (slot==2 or kind==5 and slot in [1,4] or slot==4 and kind in [0,1]) and kind in [0,1,3,5]:
			a.mark=kind
			a.mark_time=3.5
		if a.mark==kind and a.mark_time>0.:
			if slot==3 or (aspect==3 and slot==5):
				if aspect==Schools.REAPER:souls+=1
				power*=1.8 if slot==3 else 1.24
				a.mark=-1
				game.magic.star_impact(a.node.position,.85)
			elif slot==1 and kind==1:power+=4.
		if slot==1 and kind==0:a.seed_owner=i
		_hurt(u,a,power)
	if souls>0:_heal(u,u,minf(4.,souls)*12.)
	if i==0:game.orders.cast(game,slot,units[j] if j>=0 and units[j].team!=u.team else units[target] if _enemy(i,target) else {},true)
	return true

func _rescue_lane(id:int,reachable:=-1) -> int:
	# A hurt teammate behind stone cannot be found by _lowest, which only
	# considers legal casts. Move for a sightline without delaying an
	# immediately available rescue for someone in worse condition.
	var healer:=units[id]
	if reachable<0:reachable=_lowest(id)
	var lowest:float=minf(VITALITY*.71,units[reachable].hp)
	var chosen:=-1
	for j in units.size():
		var ally:=units[j]
		if ally.team!=healer.team or ally.hp<=0. or ally.hp>=lowest:continue
		lowest=ally.hp
		chosen=j
	return chosen

func _bot(id:int,dt:float) -> Vector3:
	var u:=units[id]
	u.rethink-=dt
	u.pause-=dt
	# Don't let a failed cast inside the ice add another retry delay.
	if u.team==0 and game.nacre_spells.protected_ally(u):return Vector3.ZERO
	# Reacquire on this wizard's own cast window if sight was broken
	# between regular decisions. Healing still chooses its own patient.
	if u.rethink>0. and u.pause<=0. and u.stun<=0. and _enemy(id,u.choice):
		var rival:=units[u.choice]
		if rival.immune>0. or u.node.position.distance_to(rival.node.position)>RANGE or _blocked(u.node.position,rival.node.position):
			u.rethink=0.
	if u.rethink<=0. or not _enemy(id,u.choice):
		u.choice=_best_enemy(id)
		u.rethink=.75
	if u.choice<0:return Vector3.ZERO
	var pos:Vector3=u.node.position
	var foe:Vector3=units[u.choice].node.position
	var dir:=Vector3.ZERO
	var reachable:=_lowest(id) if u.school==Schools.HEALER else id
	var aid:=_rescue_lane(id,reachable) if u.school==Schools.HEALER and duel_seconds==0. else -1
	# Aim the detour toward the side the ally is running to. A new
	# patient or a dash starts a fresh track. Casts use real positions.
	var tracked:bool=aid>=0 and u.get("following",-1)==aid
	if u.school==Schools.HEALER:u.following=aid
	if aid>=0:
		var lead:Vector3=units[aid].node.position
		if tracked and dt>0.:
			var drift:Vector3=lead-u.last_seen
			if drift.length()<=4.9*dt:lead+=drift*(.32/dt)
		u.last_seen=units[aid].node.position
		dir=_path(pos,lead)
	elif _blocked(pos,foe) or pos.distance_to(foe)>7.55:
		dir=_path(pos,foe)
	elif pos.distance_to(foe)<3.:
		dir=foe.direction_to(pos)
	else:
		dir=Vector3(0,0,clampf((u.lane+1.6*sin(time_left*.74+id)-pos.z)*1.3,-.48,.48))
	# Keep individual silhouettes visible in projection, particularly near the cover.
	for other in units:
		if is_same(other,u) or other.hp<=0.:continue
		var offset:Vector3=pos-other.node.position
		var gap:=Vector2(offset.x,.69*offset.z).length()
		if gap<1.52:dir+=offset.normalized()*(1.52-gap)*1.14
	dir=dir.limit_length(1.)
	# Don't spend the next cast on a ward that cannot reach the injured
	# wizard. Keep the opening until an existing cast delay expires.
	var patient:=aid if aid>=0 else reachable
	if patient!=id and units[patient].hp<VITALITY*.5:
		var goal:Vector3=units[patient].node.position
		var ready:float=minf(u.cd[2],minf(u.cd[3],u.cd[5]))
		# Silver Current is worth eight Dawn Ray heals. Keep an imminent
		# heal when the party shield is unavailable and the angle is safe.
		var soon:bool=ready>0. and ready<=BOT_INTERVAL+minf(0.,u.pause) and u.cd[4]>ready
		if aid<0 and (soon or (u.pause>0. and ready<=u.pause)):
			var step:=_floor(pos+dir*dt*BOT_SPEED)
			if step.distance_to(goal)>RANGE or _blocked(step,goal):return Vector3.ZERO
			return dir
		# Once ready, pause counts below zero. Give the approach at most
		# one cast interval, even if a teammate keeps circling the pillar.
		if aid>=0 and u.pause<=0. and ready<=BOT_INTERVAL+u.pause and u.rooted<=0.:
			if pos.distance_to(goal)<=RANGE and VITALITY-units[reachable].hp<=47.*Balance.ARMOUR:
				return dir
	if u.pause<=0.:
		var plan:=[5,2,3,4,1]
		if u.school==6:
			var hurt:float=(VITALITY-units[reachable].hp)/Balance.ARMOUR
			plan=[2,3,4,1] if hurt>47. else [4,1]
			if hurt>97.:plan.push_front(5)
			if duel_seconds>0. and hurt<82.:plan=[1,4,2]
		elif u.school==0 and pos.distance_to(foe)>4.4:plan.erase(4)
		for slot in plan:
			if _cast(id,slot,u.choice):
				u.pause=BOT_INTERVAL+.26*absf(sin(time_left+id))
				if duel_seconds>0. and u.school==Schools.HEALER and slot==1:u.pause=.54
				break
		if u.pause<=0.:u.pause=.15
	return dir

func _manual() -> Vector3:
	var pos:Vector3=units[0].node.position
	var dir:=_direction()
	if _walk!=null:
		if pos.distance_to(_walk)<.13:_walk=null
		else:dir=_path(pos,_walk)
	if not _enemy(0,target):
		target=_best_enemy(0)
		auto=false
	if auto and units[0].school!=Schools.HEALER and target>=0 and dir==Vector3.ZERO:
		var foe:Vector3=units[target].node.position
		if _blocked(pos,foe) or pos.distance_to(foe)>RANGE-.4:dir=_path(pos,foe)
	if auto or game.harbor_pad.repeating or _keys.has(KEY_1) or _keys.has(KEY_KP_1):_cast(0,1,target)
	return dir

func _bot_stride(u:Dictionary,step:Vector3,dt:float):
	# At the edge of spell range, the next step can alternate between
	# approaching and sidestepping. Face the actual travel over a short
	# interval while keeping movement, spell aim and player input immediate.
	if u.cast>0. or _held(u) or u.rooted>0.:
		u.stride=Vector3.ZERO
		u.walking=false
		u.step_hold=0.
		return
	var velocity:Vector3=step/maxf(dt,.00001)
	var stride:Vector3=u.get("stride",Vector3.ZERO)
	stride=stride.lerp(velocity,1.-exp(-12.*dt))
	u.stride=stride
	# Finish the locomotion blend before starting its opposite.
	u.step_hold=maxf(0.,u.get("step_hold",0.)-dt)
	var walking:bool=u.get("walking",false)
	var speed:=stride.length()
	var should_walk:=speed>(.25 if walking else .55)
	if u.step_hold<=0. and walking!=should_walk:
		walking=should_walk
		u.walking=walking
		u.step_hold=.14
	if walking and speed>.22:
		var angle:=atan2(stride.x,stride.z)
		u.node.rotation.y=rotate_toward(u.node.rotation.y,angle,8.*dt)

func _advance(i:int,dt:float):
	var u:=units[i]
	if u.hp<=0.:return
	if u.has("sapling"):_grove_watch(u,"sapling",dt)
	if u.has("oak"):_grove_watch(u,"oak",dt)
	for slot in range(1,6):u.cd[slot]=maxf(0.,u.cd[slot]-dt)
	for prop in ["stun","rooted","immune","mark_time","cast","barrier"]:u[prop]=maxf(0.,u[prop]-dt)
	if u.barrier<=0.:u.shield=0.
	if u.bloom>0.:
		u.bloom-=dt
		if u.bloom<=0.:
			_hurt(units[u.seed_owner],u,4.)
			if u.hp<=0.:return
	var dir:=_manual() if i==0 else _bot(i,dt)
	if crown.active and i>0:dir=crown.steer(self,i,dir)
	if _held(u) or u.rooted>0.:dir=Vector3.ZERO
	var previous:Vector3=u.node.position
	if dir.length()>.02:
		var speed:=4.85 if i==0 else BOT_SPEED
		if i==0 and game.nacre_spells.flying:speed*=1.22
		u.node.position=_floor(u.node.position+dir*dt*speed)
		if i==0 and u.cast<=0. and not (game.world.mmo and game.world.view.strafing()):game.face(u.node,dir)
	if i!=0:_bot_stride(u,u.node.position-previous,dt)
	if u.cast<=0.:game.Stride.track(u.figure,u.node.position-previous,dt)

func _resolve(dt:float):
	if state!="battle":return
	if crown.active:
		if not crown.advance(self,dt):return
		state="result"
		winner=-1 if crown.points[0]==crown.points[1] else 0 if crown.points[0]>crown.points[1] else 1
		game.season.award(game.season.VICTORY_XP if winner==0 else game.season.FINISH_XP)
		game.leap.reset()
		release_keys()
		game.sound("chime",true)
		return
	var lives:=[0,0,0]
	var life:=[0.,0.,0.]
	var survivors:=0
	var groups:=0
	for u in units:
		if u.hp>0.:
			if lives[u.team]==0:groups+=1
			lives[u.team]+=1
			life[u.team]+=u.hp
			survivors+=1
	if groups>1 and time_left>0.:
		if survivors==2:duel_seconds+=dt
		return
	# A knockout removes just that duo. At the time limit compare only
	# living teams, keeping a draw if the two leaders have the same HP.
	state="result"
	if elimination:
		winner=LastWatch.winner(lives,life)
	else:
		var peak:float=life.max()
		winner=-1
		for team in team_count:
			if lives[team]==0 or not is_equal_approx(life[team],peak):continue
			if winner>=0:
				winner=-1
				break
			winner=team
		receipt=Ladder.finish(game.profile.arena_ladder[str(format_id())],units,winner)
	game.season.award(game.season.VICTORY_XP if winner==0 else game.season.FINISH_XP)
	game.leap.reset()
	release_keys()
	game.sound("chime",true)

func tick(dt:float):
	# The selection panes redraw on input. Keep the 3D spell preview
	# animating independently while a leaderboard is open.
	if state!="lobby":view.queue_redraw()
	if choosing or state in ["paused","result"]:return
	game.clock+=dt
	game.magic.advance(dt)
	if state=="lobby":return
	if _notice_end<game.clock:notice=""
	game.harbor_pad.steer(game,dt)
	time_left=maxf(0.,time_left-dt)
	if game.profile.nacrewing:game.nacre_spells.tick_pvp(self,dt)
	dash_cd=maxf(0.,dash_cd-dt)
	game.schools.paths.tick(game,true)
	if elimination:
		# Interleave both fronts. If two stuns are ready on the same tick,
		# neither side should always be first just because of roster order.
		for offset in size_mode:
			var first:=(_turn+offset)%2
			_advance(offset+first*size_mode,dt)
			_advance(offset+(1-first)*size_mode,dt)
		_turn+=1
	else:
		for i in units.size():_advance(i,dt)
	if units[0].hp>0.:game.leap.tick(game.player,dt,units[0].stun<=0. and units[0].rooted<=0.)
	_camera(dt)
	_resolve(dt)
