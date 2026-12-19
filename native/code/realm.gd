extends Node3D
const World = preload("res://code/world.gd")
const Magic = preload("res://code/magic.gd")
const Hud = preload("res://code/hud.gd")
const TargetPlate = preload("res://code/target_plate.gd")
const ShatterSigil = preload("res://code/shatter_sigil.gd")
const HighTide = preload("res://code/high_tide.gd")
const RimeEncounter = preload("res://code/rime_encounter.gd")
const WatchfireEncounter = preload("res://code/watchfire_encounter.gd")
const VelisOptics = preload("res://code/velis_optics.gd")
const RallyOrder = preload("res://code/rally_order.gd")
const FocusOrder = preload("res://code/focus_order.gd")
const MenderCurrent = preload("res://code/mender_current.gd")
const PassageRecord = preload("res://code/passage_record.gd")
const AurelFlight = preload("res://code/aurel_flight.gd")
const EncounterScore = preload("res://code/encounter_score.gd")
const LeviathanFossil = preload("res://code/leviathan_fossil.gd")
const FallingStar = preload("res://code/falling_star.gd")
const MournerEncounter = preload("res://code/mourner_encounter.gd")
const OssuaryPearl = preload("res://code/ossuary_pearl.gd")
const ORGAN_PITCHES = {"U":1.0, "K":1.12246, "F":1.33484, "X":1.49831, "T":2.0}
const ITHREN_HEALTH := 3200.
const CHORD_MANA := 18.
const CHORD_CHARGE := 14.
const LOOKS = ["The Wanderer","The Winter Queen","The Stargazer","The Blind Oracle","The Fen Pilgrim","The Faceless Exile"]
const MOUNTS = ["Ivory Drake","Veil Manta","Obsidian Seadrake"]
const FOCI = ["Pilgrim’s Lens","Bellkeeper’s Silver","The Last Star","Tideglass Prism"]
const FOCUS_EFFECT = ["Starbolt restores 5 mana on hit.","Chain Lightning leaps between five targets.","Falling Star deals 2.5× damage to marked enemies.","Hitting an enemy with Frostbind recharges Mist Step."]
const SPELLS = ["Starbolt","Frostbind","Falling Star","Chain Lightning","Dragonsong","Mist Step","Crimson Tonic"]
const SPELL_COSTS = [0,0,28,40,24,0,0,0]
const SPELL_COOLDOWNS = [0.,.29,3.8,5.2,3.6,2.,2.15,.65]
const FROSTBIND_MARK_TIME = 3.5
const FALLING_STAR_FLIGHT = 0.57
const FALLING_STAR_RADIUS = 3.38
const CHAIN_JUMP_DELAY := 0.14
const CHAIN_REACH := 7.3
const VAELORA_PHASES = [.67,.32]
const BOSS_PHASES = [.48]
const NAMES = ["Aveline","Corven","Miriel","Theon","Isolde","Silas","Lirien","Edran","Yvaine","Rowan","Veyra","Berenice"]
const ROLES = ["Warden","Mender","Evoker","Invoker"]
const MAPS = ["belfry","frost","stars","lysmer","reef","eclipse"]
const FIRST_TOLL_RADIUS = 4.2
const GROUND_STRIKE_RADIUS := 2.
const RETURN_TOLL_INNER = 3.2
const RETURN_TOLL_RADIUS = 6.65
const FIRST_TOLL_TIME = 1.4
const RETURN_TOLL_TIME = 1.12
const BELL_DIVER_HEALTH = 2750.
const TOLL_RECOIL_DAMAGE = 460.
const EXPOSED_SHELL_TIME = 2.4
const EXPOSED_SHATTER_MULTIPLIER = 1.5
const GAZE_TIME = 2.4
const GAZE_OPEN_TIME_START = .9
const GAZE_RADIUS = 6.0
const GAZE_DAMAGE = 72.0
const GAZE_EXPOSED_TIME = 2.8
const IRIS_SHATTER_GLEAM_TIME = 1.05
const RIME_OPEN_TIME = 2.8
const RIME_DISCHARGE_TIME = .65
const RIME_DAMAGE = 96.
const RIME_CHARGE = 24.
const BREATH_BACK = -.4
const BREATH_REACH = 25.
const REVIVE_RANGE = 3.2
const REVIVE_TIME = 1.8
const REVIVE_HEALTH = .45
var world=World.new()
var graphics=preload("res://code/graphics_profile.gd").new()
var magic=Magic.new()
var hud=Hud.new()
var target_plate=TargetPlate.new()
var tide_wave=HighTide.new()
var watchfire=WatchfireEncounter.new()
var rally=RallyOrder.new()
var focus_order = FocusOrder.new()
var focus_standard = preload("res://code/focus_standard.gd").new()
var mending=MenderCurrent.new()
var passage = PassageRecord.new()
var high_tide=false
var run_finished=false
var revive_ally: Dictionary = {}
var revive_elapsed := 0.0
var revive_held := false
var revive_origin := Vector3.ZERO
var last_fall_frame := -1
var selected_enemy: Dictionary = {}:
	set(enemy):
		selected_enemy = enemy
		if not enemy.is_empty():focus_order.dismiss_selection_hint(self,enemy)
var pick_shapes:Dictionary={}
var routes=[]
var profile={"hero_name":"Aster","look":0,"mount":0,"focus":0,"clears":{},"tide_records":{},"passage_records":{},"rt":null,"ambient_occlusion":true,"graphics_mode":"auto","hud_scale":1,"hud_layout":{}}
var town=true
var site=0
var chamber=0
var companions=[]
var enemies=[]
var travelers=[]
var hazards=[]
var pearl_voice: AudioStreamPlayer
var rime_voice: AudioStreamPlayer
var organ_voice: AudioStreamPlayer
var tidal_organ
var ossuary_fossil: LeviathanFossil
var mourner_pearl: OssuaryPearl
var bolts=[]
var meteors=[]
var starfall_result: Dictionary = {}
var chain_casts: Array[Dictionary] = []
var allies_root:Node3D
var player:Node3D
var mounted
var riding=false
var hp=320.
var mana=100.
var charge=100.
var potions=2
var cooldowns=[0.,0.,0.,0.,0.,0.,0.,0.]
var aim_last=Vector3.FORWARD
var spell_pointer := Vector2.INF
var walk_target=null
var invulnerable=0.
var dodge_time=0.
var cast_time=0.
var run_clock=0.
var end_clock=0.
var reward_note=""
var inspected={}
var held_basic=false
var input_mouse=false
var primary_keys=[]
var sfx={}
var ending_session=false
var clock=0.
var QA=false
var rng=RandomNumberGenerator.new()
var dragon_pass={}
var save_path="user://lysmer.cfg"

func _ready():
	get_tree().auto_accept_quit=false
	QA="--qa" in OS.get_cmdline_user_args()
	TranslationServer.set_locale("en_US")
	rng.seed=48171 if QA else Time.get_unix_time_from_system()
	routes=JSON.parse_string(FileAccess.get_file_as_string("res://assets/expeditions.json"))
	if not QA:load_profile()
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--capture="):
				save_path=arg.trim_prefix("--capture=").path_join("disposable-native-test.cfg")
		if "--layout-read" in OS.get_cmdline_user_args() and not save_path.begins_with("user://"):
			load_profile()
	profile.look=clampi(int(profile.look),0,5);profile.mount=clampi(int(profile.mount),0,2)
	profile.focus=clampi(int(profile.focus),0,FOCI.size()-1)
	if not owns("equipment",profile.focus):profile.focus=0
	profile.hud_scale=clampi(int(profile.hud_scale),0,2)
	add_child(world)
	world.setup()
	graphics.setup(self)
	add_child(magic);add_child(hud);hud.setup(self)
	add_child(target_plate);target_plate.setup(self)
	add_child(focus_standard)
	focus_order.changed.connect(sync_focus_standard)
	sync_focus_standard()
	add_child(tide_wave)
	for key in ["bolt","frost","star","shatter","arc","chain_return","dragon","step","tonic","chime","first_toll","return_toll","toll_recoil","tidal_organ","surge_draw","surge_break","companion_falls","companion_returns","pearl_draw","pearl_break","pearl_impact","rime_inhale","rime_open","rime_ground","rally_standard","mending_arrival","watchfire_draw","watchfire_break","cinderbolt","focus_call"]:
		var path="res://art/%s.wav"%key
		if ResourceLoader.exists(path):sfx[key]=load(path)
	if ResourceLoader.exists("res://art/lysmer_tide.wav"):
		var ambience=AudioStreamPlayer.new();var shore=load("res://art/lysmer_tide.wav")
		shore.loop_mode=AudioStreamWAV.LOOP_FORWARD;shore.loop_end=int(shore.get_length()*shore.mix_rate)
		ambience.stream=shore;ambience.volume_db=-6;add_child(ambience);ambience.play()
	# Unset follows the 4080 recommendation. A saved off switch always wins.
	var enable_rt: bool = profile.rt if profile.rt is bool else graphics.automatic == "ultra"
	if enable_rt and world.rt_supported:world.set_raytracing(true)
	if QA and "--crusher-qa" in OS.get_cmdline_user_args():
		join(6)
		set_physics_process(false)
	else: city()
	if QA:call_deferred("test_game")

func load_profile():
	var file=ConfigFile.new()
	if file.load(save_path)==OK:
		for k in profile.keys():
			if file.has_section_key("wizard",k):profile[k]=file.get_value("wizard",k)
		var saved_graphics: Variant = file.get_value("wizard","graphics_mode","auto")
		profile.graphics_mode = saved_graphics if saved_graphics in graphics.MODES else "auto"
		var saved_ao: Variant = file.get_value("wizard","ambient_occlusion",true)
		profile.ambient_occlusion = saved_ao if saved_ao is bool else true
		var saved_rt: Variant = file.get_value("wizard","rt") if file.has_section_key("wizard","rt") else null
		profile.rt = saved_rt if saved_rt is bool else null
		profile.hud_layout=Hud.CombatHud.sanitize_layout(file.get_value("wizard","hud_layout",{}))
		if is_instance_valid(hud.fight_hud) and not is_instance_valid(hud.layout_editor):
			hud.fight_hud.set_layout(profile.hud_layout)
		var saved_clears = file.get_value("wizard","clears",{})
		profile.clears = {}
		if saved_clears is Dictionary:
			for route_id in routes.size():
				var count: Variant = saved_clears.get(str(route_id))
				if count is int and count > 0:
					profile.clears[str(route_id)] = count
		var saved_records=file.get_value("wizard","tide_records",{})
		profile.tide_records={}
		if saved_records is Dictionary:
			for route_id in routes.size():
				var record=saved_records.get(str(route_id))
				if record is Dictionary and record.get("clears") is int and record.clears>0 and record.get("best_ms") is int and record.best_ms>0:
					profile.tide_records[str(route_id)]={"clears":record.clears,"best_ms":record.best_ms}
		profile.passage_records = PassageRecord.sanitize(file.get_value("wizard","passage_records",{}), routes, profile.clears, profile.tide_records)
		if is_instance_valid(graphics.game):graphics.apply()
func save():
	if QA and save_path.begins_with("user://"):return
	var file=ConfigFile.new()
	for k in profile:file.set_value("wizard",k,profile[k])
	file.save(save_path)

func sound(key, fixed_pitch: bool=false, pitch: float=1.) -> AudioStreamPlayer:
	if ending_session or not sfx.has(key):return null
	var audio=AudioStreamPlayer.new();audio.stream=sfx[key];audio.volume_db=-12
	audio.pitch_scale=pitch if fixed_pitch else rng.randf_range(.96,1.04)
	add_child(audio);audio.finished.connect(audio.queue_free);audio.play()
	return audio

func release_audio() -> Array:
	var clips={}
	for clip in sfx.values():
		clips[clip.get_instance_id()]=weakref(clip)
	sfx.clear()
	var voices := find_children("*", "AudioStreamPlayer", true, false)
	voices.append_array(find_children("*", "AudioStreamPlayer3D", true, false))
	for voice in voices:
		if voice.has_stream_playback():
			var playback: AudioStreamPlayback = voice.get_stream_playback()
			if playback: clips[playback.get_instance_id()] = weakref(playback)
		if voice.get_parent() == self and voice.stream != null:
			clips[voice.stream.get_instance_id()] = weakref(voice.stream)
		voice.stop()
		voice.stream = null
		if voice.get_parent() == self: voice.queue_free()
	return clips.values()

func end_session(status:int=0) -> void:
	if ending_session:return
	ending_session=true
	set_physics_process(false)
	set_process_unhandled_input(false)
	# AudioServer retires stopped voices on the mixer thread. Wait for actual
	# clip release even when export, rendering or a fast replay stalls the mixer.
	var clips=release_audio()
	var deadline=Time.get_ticks_msec()+2500
	while clips.any(func(clip):return clip.get_ref()!=null) and Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	get_tree().quit(status)

func owns(which:String,id:int):
	if id==0:return true
	if which=="equipment":
		if id==3:return not profile.tide_records.is_empty()
		return (id==1 and can_enter_high_tide(0)) or (id==2 and can_enter_high_tide(17))
	for key in profile.clears:
		if (id==1 and int(key)<10) or (id==2 and int(key)>=10):return true
	return false

func equip(which,id):
	if not town:return
	if which=="wizard":profile.look=id;rebuild_player()
	elif owns(which,id):
		if which=="equipment":profile.focus=id
		elif which=="stable":profile.mount=id;riding=true;rebuild_player()
	save()
func toggle_rt():
	if world.set_raytracing(not world.raytracing_requested()):
		profile.rt=world.raytracing_requested();save()
func toggle_mount():
	if town:riding=not riding;rebuild_player()

func route():return routes[site]
func room():return routes[site].rooms[chamber]
func can_enter_high_tide(id:int)->bool:
	return id>=0 and id<routes.size() and int(profile.clears.get(str(id),0))>0
func tide_record(id:int)->Dictionary:
	return profile.tide_records.get(str(id),{"clears":0,"best_ms":0})
func passage_best_ms(id: int, tide: bool) -> int:
	return PassageRecord.best_ms(profile.passage_records, id, tide, tide_record(id).best_ms)
func passage_report() -> Dictionary:
	return passage.report(route().rooms, chamber, run_finished and hp <= 0, run_clock)
func boss_phase_thresholds()->Array:return VAELORA_PHASES if site==17 else BOSS_PHASES
func boss_actor():
	for e in enemies:
		if e.boss and e.hp>0:return e
	return {}

func current_score_boss(boss: Dictionary) -> bool:
	if town or run_finished or end_clock > 0. or hp <= 0. or not boss.get("boss", false) or boss.hp <= 0.:
		return false
	for enemy in enemies:
		if is_same(enemy, boss): return true
	return false

func encounter_forecast(boss: Dictionary) -> Dictionary:
	return EncounterScore.forecast(self, boss) if current_score_boss(boss) else {}

func encounter_response(boss: Dictionary) -> Dictionary:
	return EncounterScore.response(self, boss) if current_score_boss(boss) else {}

func mourner_cue(boss: Dictionary) -> Dictionary:
	return MournerEncounter.cue(self, boss)

func hide_score_marks(source_boss: Dictionary = {}) -> void:
	for h in hazards:
		if h.has("score_mark") and (source_boss.is_empty() or is_same(h.e, source_boss)) and is_instance_valid(h.marker):
			h.marker.hide()
			if h.has("surge"): MournerEncounter.finish_surge(h)

func silence_organ() -> void:
	if is_instance_valid(organ_voice):
		organ_voice.stop()
		organ_voice.queue_free()
	organ_voice = null
	if is_instance_valid(tidal_organ):tidal_organ.silence()

func reset_stage(asset, actor_models:=PackedStringArray()):
	mourner_pearl = null
	ossuary_fossil = null
	silence_organ()
	tidal_organ = null
	focus_order.clear()
	watchfire.reset()
	mending.reset(self)
	set_revive_held(false)
	clear_pearl_gazes()
	stop_rime_inhale()
	tide_wave.reset(high_tide and chamber>0)
	selected_enemy={};inspected={};pick_shapes.clear();target_plate.refresh()
	AurelFlight.stop(self, true)
	chain_casts.clear()
	FallingStar.cancel_flights(self)
	starfall_result.clear()
	hud.close();hazards.clear();bolts.clear();magic.clear()
	hud.toast("",0)
	walk_target=null;primary_keys.clear();held_basic=false;input_mouse=false;cast_time=0.;dodge_time=0.;invulnerable=0.;end_clock=0.
	companions.clear();travelers.clear();enemies.clear()
	if is_instance_valid(allies_root):allies_root.free()
	world.place(asset, actor_models)
	allies_root=Node3D.new();add_child(allies_root)
	rally.reset(allies_root,town)
	player=Node3D.new();player.name="Wizard";allies_root.add_child(player);mounted=null
	player.position=Vector3(-.2,0,2.6) if town else Vector3(-5.4,0,1.85)
	rebuild_player()
	world.follow(player.position,1,town)
func rebuild_player():
	for child in player.get_children():child.free()
	mounted=null
	if riding and town:
		mounted=world.instance("mount%d"%profile.mount);player.add_child(mounted);animate(mounted,"idle")
	var body=world.instance("wizard%d"%profile.look);body.name="Figure";player.add_child(body)
	if riding and town:body.position=Vector3(0,.97,-.11)
	animate(body,"idle")
func actor(asset,pos,tag):
	var pivot=Node3D.new();allies_root.add_child(pivot);pivot.position=pos
	var figure=world.instance(asset);pivot.add_child(figure);animate(figure,"idle")
	return {"node":pivot,"figure":figure,"tag":tag,"hp":100.,"max_hp":100.,"wait":rng.randf_range(.2,1.4),"cast":0.,"goal":pos,"home":pos,"mount":-1}
func animate(figure,clip):
	var a=figure.get_node_or_null("Animator")
	if a and a.has_animation(clip) and (a.current_animation!=clip or not a.is_playing()):a.play(clip,.11)
func city():
	high_tide=false
	town=true;riding=false;hp=320.;mana=100.;charge=100.
	var places=[Vector2(-9,-1),Vector2(-5,-3),Vector2(6,-1.7),Vector2(9,2),Vector2(-9,5.7),Vector2(4,5.9),Vector2(-3,6.1),Vector2(8,5.1),Vector2(2,-2.5),Vector2(-6,2.2),Vector2(-12.2,2.8),Vector2(12,1)]
	var mounted_visitors := {0:0, 2:1, 3:2}
	var visitor_models := PackedStringArray()
	for i in places.size():
		visitor_models.append("wizard%d" % ((i+1) % LOOKS.size()))
	var harbor_models := PackedStringArray(["wizard%d" % profile.look])
	harbor_models.append_array(visitor_models)
	for id in mounted_visitors.values(): harbor_models.append("mount%d" % id)
	reset_stage("lysmer", harbor_models)
	for i in places.size():
		var a=actor(visitor_models[i],Vector3(places[i].x,0,places[i].y),NAMES[i])
		a.node.rotation.y=rng.randf_range(-PI,PI)
		if mounted_visitors.has(i):
			a.mount=mounted_visitors[i];var beast=world.instance("mount%d"%a.mount);a.node.add_child(beast);a.figure.position.y=1.02;animate(beast,"idle")
		travelers.append(a)
func join(id:int,high_tide_requested:bool=false):
	if id<0 or id>=routes.size():return
	if high_tide_requested and not can_enter_high_tide(id):return
	high_tide=high_tide_requested
	run_finished=false
	site=id;chamber=0;town=false;riding=false;run_clock=0.;hp=320.;mana=100.;charge=100.;potions=2
	passage.begin(profile.passage_records, id, high_tide, tide_record(id).best_ms)
	cooldowns.fill(0.);enter_room()
func enter_room():
	var r=room()
	var bell_crypt = site == 0 and r.get("name","") == "The Bell Diver"
	var glasswater_vault = site == 1 and r.get("name","") == "Velis, Unblinking"
	var wyrm_landing = site == 2 and chamber == route().rooms.size()-1 and r.get("name","") == "Harrow of the Stair"
	var choir_court: bool = site == 3 and chamber == route().rooms.size()-1 and r.get("name","") == "Ithren of the Choir"
	var mourner_room: bool = site == 6 and chamber == route().rooms.size()-1 and r.get("name","") == "Mourner in Pearl"
	var stage_asset: String = MAPS[int(r.map)]
	if bell_crypt:stage_asset="bellcrypt"
	elif glasswater_vault:stage_asset="glassvault"
	elif wyrm_landing:stage_asset="wyrm_landing"
	elif site==17:stage_asset="sanctum"
	var party_looks := PackedInt32Array()
	var party_models := PackedStringArray()
	for i in 5:
		var look: int = (profile.look+i) % LOOKS.size()
		party_looks.append(look)
		party_models.append("wizard%d" % look)
	var enemy_models := PackedStringArray()
	for i in r.roster.length():
		var model: String = "beast" + r.roster.substr(i,1)
		if i==0 and r.get("name","")!="":
			if glasswater_vault:model="velis"
			elif bell_crypt:model="belldiver"
			elif site==17:model="vaelora"
		enemy_models.append(model)
	reset_stage(stage_asset, party_models + enemy_models)
	if site == 0 and chamber < 2:
		preload("res://code/sounding_gallery.gd").dress(world.stage,chamber)
	if site == 6:
		preload("res://code/ossuary_paving.gd").new().install(world.stage,chamber)
		ossuary_fossil = LeviathanFossil.new()
		ossuary_fossil.chamber_index = chamber
		world.stage.add_child(ossuary_fossil)
		world.stage.add_child(preload("res://code/ossuary_reliquaries.gd").new())
		if mourner_room:
			mourner_pearl = OssuaryPearl.new()
			mourner_pearl.name = "OssuaryPearl"
			mourner_pearl.position = Vector3(-3.52,0.,-.7)
			ossuary_fossil.add_child(mourner_pearl)
	if choir_court:
		tidal_organ = load("res://code/tidal_organ.gd").new()
		world.stage.add_child(tidal_organ)
	for i in 4:
		var a=actor(party_models[i+1],player.position+Vector3((i%2*2-1)*1.6,0,(i/2)*1.8-1),NAMES[(3+site+i)%12])
		a.look = party_looks[i+1]
		a.fallen_pose = false
		a.role=ROLES[i];a.max_hp=370. if i==0 else 240.;a.hp=a.max_hp;a.slot=i;companions.append(a)
	for i in r.roster.length():
		var kind=r.roster.substr(i,1);var is_boss=i==0 and r.get("name","")!=""
		var tag=r.get("name","") if is_boss else {"C":"Reef Warden","J":"Veil Medusa","S":"Brine Serpent","W":"Ivory Wyrm","D":"Obsidian Drake"}[kind]
		var asset: String = enemy_models[i]
		var a=actor(asset,Vector3(4.4+i%2*2.7,0,-1.4+(i/2)*2.5),tag)
		if asset == "beastJ":
			preload("res://code/medusa.gd").fit(a.figure,i,is_boss)
		a.node.scale=Vector3.ONE*(1.55 if is_boss and asset.begins_with("beast") else 1.0)
		if mourner_room and is_boss and kind == "C":
			# The baked Thorax pivot also drives the original shell (Joint47).
			var thorax: Node3D = a.figure.get_node("Joint0/Joint1/Joint2")
			thorax.add_child(preload("res://code/mourner_mantle.gd").new())
			a.crusher = preload("res://code/mourner_crusher.gd").install(a.figure)
		a.pick_meshes=a.figure.find_children("*","MeshInstance3D",true,false)
		a.plate_height=0.0
		for part:MeshInstance3D in a.pick_meshes:
			var bounds:AABB=part.global_transform*part.get_aabb()
			a.plate_height=maxf(a.plate_height,bounds.end.y-a.node.global_position.y)
		if site == 6 and kind == "C" and not is_boss:
			preload("res://code/ossuary_warden.gd").fit(a.figure,i)
		a.bell_diver = asset == "belldiver"
		if a.bell_diver:a.shell_open_until = 0.0
		a.velis = asset == "velis"
		if a.velis:
			a.optics = VelisOptics.new(a.pick_meshes)
			a.exposed_until = 0.0
			a.iris_shatter_until = 0.0
			a.gaze_breaks = 0
			a.gaze_phase = -1
		a.sounding = false
		a.ithren = is_boss and choir_court
		a.harrow = is_boss and wyrm_landing
		a.vaelora = asset == "vaelora"
		if a.vaelora:RimeEncounter.setup(a)
		a.shatter_sigil = null
		a.boss=is_boss;a.kind=kind;a.phase=0;a.cycle=0;a.mark=0.;a.frozen=0.;a.wait=.9+.46*i
		if mourner_room and is_boss and kind == "C":
			a.mourner = true
			a.mourner_stagger_until = 0.
			a.wait = MournerEncounter.OPENING
		a.max_hp=(3900. if site==17 else 1950. if site>=10 else 935.) if is_boss else (220.+12.*site)
		if a.bell_diver: a.max_hp = BELL_DIVER_HEALTH
		if a.ithren:
			a.max_hp = ITHREN_HEALTH
			a.answered_chords = 0
			a.last_chord_gain = {"mana":0., "charge":0.}
		a.hp=a.max_hp;enemies.append(a)
		if a.harrow:watchfire.setup(self,a)
func nearest(pos,list,reach=INF,skip=[]):
	var best={};var d=reach
	for a in list:
		if a.hp<=0 or not is_instance_valid(a.node) or a.node in skip:continue
		var distance=pos.distance_to(a.node.position)
		if distance<d:d=distance;best=a
	return best
func face(node:Node3D,d:Vector3):
	if d.length_squared()>.0001:node.rotation.y=atan2(d.x,d.z)
func bound(point:Vector3):
	var zmin=-3.64+absf(point.x)*.13 if town else -5.57+absf(point.x)*.12
	var zmax=7.39 if town else 7.27-absf(point.x)*.045
	return Vector3(clampf(point.x,-14.5,14.4),0,clampf(point.z,zmin,zmax))
func move_actor(a,goal,speed,dt):
	var old:Vector3=a.node.position
	a.node.position=bound(old.move_toward(goal,speed*dt))
	var d:Vector3=a.node.position-old
	if d.length()>.002:face(a.node,d);animate(a.figure,"walk")
	else:animate(a.figure,"idle")

func cycle_target(direction:int):
	var living=enemies.filter(func(e):return e.hp>0)
	if living.is_empty():selected_enemy={};return
	var current=living.find(selected_enemy)
	if current<0:
		selected_enemy=living.front() if direction>0 else living.back()
	else:
		selected_enemy=living[posmod(current+direction,living.size())]

func pick_enemy(screen:Vector2)->Dictionary:
	var origin:Vector3=world.camera.project_ray_origin(screen)
	var direction:Vector3=world.camera.project_ray_normal(screen)
	var closest={}
	var best=INF
	for e in enemies:
		if e.hp<=0:continue
		for part:MeshInstance3D in e.pick_meshes:
			var inverse=part.global_transform.affine_inverse()
			var start=inverse*origin
			var aim=(inverse.basis*direction).normalized()
			if part.get_aabb().intersects_ray(start,aim)==null:continue
			var mesh=part.mesh
			if not pick_shapes.has(mesh):pick_shapes[mesh]=mesh.generate_triangle_mesh()
			var triangles:TriangleMesh=pick_shapes[mesh]
			if not triangles:continue
			var hit=triangles.intersect_ray(start,aim)
			if hit.is_empty():continue
			var distance=origin.distance_squared_to(part.to_global(hit.position))
			if distance<best:best=distance;closest=e
	return closest

func _input(event):
	if event is InputEventMouse:
		spell_pointer = event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		input_mouse=false
	# GUI controls can consume the release after a menu opens during a rescue.
	if revive_held and event is InputEventKey and event.physical_keycode == KEY_F and not event.pressed:
		set_revive_held(false)
	# Capture Tab before the GUI focus navigator, but let menus use it normally.
	if town or hud.page!="" or hp<=0:return
	if event is InputEventKey and event.physical_keycode==KEY_TAB and event.pressed and not event.echo:
		cycle_target(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()

func toggle_rally() -> void:
	if town or run_finished or hp<=0 or hud.page!="":return
	if rally.mode!="":
		rally.clear()
	elif companions.any(func(ally):return ally.hp>0):
		input_mouse=false
		rally.begin(self)

func request_mend(slot: int) -> bool:
	return mending.request(self,slot)

func toggle_focus_order() -> void:
	focus_order.issue(self)

func sync_focus_standard() -> void:
	focus_standard.track(focus_order.target,focus_order.remaining,FocusOrder.DURATION)

func _unhandled_input(event):
	if event is InputEventKey and not event.echo:
		var key=event.physical_keycode
		if key == KEY_F:
			if hud.page=="" or not event.pressed:set_revive_held(event.pressed)
			return
		var basic=key in [KEY_1,KEY_KP_1]
		if basic and not event.pressed:
			primary_keys.erase(key);held_basic=not primary_keys.is_empty()
		if not event.pressed:return
		if key==KEY_ESCAPE:
			if hud.page=="" and rally.mode=="preview":rally.clear()
			elif hud.page=="result":city()
			elif hud.page=="finder":hud.close_journal()
			elif hud.page=="layout":hud.finish_layout()
			elif hud.page!="":hud.close()
			else:
				cancel_revive()
				cancel_toll_counter()
				hud.open("pause")
			return
		if key==KEY_F10 and hud.page in ["","settings","pause"]:
			hud.open("layout")
			return
		if key==KEY_J and hud.page=="result":
			hud.open_result_journal()
			return
		if hud.page!="":return
		if key==KEY_F11:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif key==KEY_G:toggle_rally()
		elif key==KEY_V:toggle_focus_order()
		elif key==KEY_J and town:hud.open("finder")
		elif key==KEY_I and town:hud.open("equipment")
		elif key==KEY_C and town:hud.open("wizard")
		elif key==KEY_B and town:hud.open("stable")
		elif key==KEY_M and town:toggle_mount()
		elif basic:
			if key not in primary_keys:primary_keys.append(key)
			held_basic=true;cast(1)
		elif key>=KEY_2 and key<=KEY_5:cast(key-KEY_1+1)
		elif key>=KEY_KP_2 and key<=KEY_KP_5:cast(key-KEY_KP_1+1)
		elif key==KEY_SPACE:cast(6)
		elif key==KEY_H:cast(7)
	elif event is InputEventMouseMotion and rally.mode=="preview" and hud.page=="":
		rally.preview(self,event.position)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:input_mouse=false
		if hud.page!="" or not event.pressed:return
		if rally.mode=="preview" and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				rally.clear()
			elif rally.place(self,event.position):
				sound("rally_standard",true)
			get_viewport().set_input_as_handled()
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			world.distance=clampf(world.distance+(-1.3 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.3),12.8,25)
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			var hit=world.ground_point(event.position)
			if hit!=null:
				walk_target=bound(hit)
				if player.position.distance_to(walk_target) >= .13:
					cancel_revive()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if town:
				for a in travelers:
					if world.camera.unproject_position(a.node.position+Vector3.UP*1.1).distance_to(event.position)<45:
						inspected=a;hud.open("inspect");return
			else:
				var ordered: Dictionary = target_plate.ordered_target_at(event.position)
				if not ordered.is_empty():
					selected_enemy = ordered
					input_mouse = false
					get_viewport().set_input_as_handled()
					return
				selected_enemy=pick_enemy(event.position)
				input_mouse=true;cast(1)
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		end_session()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		spell_pointer = Vector2.INF
		if rally.mode=="preview":rally.clear()
		set_revive_held(false)
		held_basic=false;primary_keys.clear();input_mouse=false
func _physics_process(dt):
	if not is_instance_valid(player):return
	# Held encounter sounds follow the paused cast clock.
	var paused: bool = hud.page != ""
	if is_instance_valid(mourner_pearl):
		if mourner_pearl.paused != paused: MournerEncounter.pause_surges(hazards, paused)
		mourner_pearl.set_paused(paused)
	watchfire.set_paused(paused)
	if is_instance_valid(pearl_voice) and pearl_voice.stream_paused != paused:
		pearl_voice.stream_paused = paused
	if is_instance_valid(rime_voice) and rime_voice.stream_paused != paused:
		rime_voice.stream_paused = paused
	if is_instance_valid(organ_voice) and organ_voice.stream_paused != paused:
		organ_voice.stream_paused = paused
	hud.refresh(dt)
	if hud.page!="":
		cancel_revive()
		primary_keys.clear();held_basic=false;input_mouse=false;return
	clock+=dt;magic.advance(dt)
	if is_instance_valid(mourner_pearl) and hp > 0. and not run_finished:
		mourner_pearl.advance(dt)
	for i in range(1,cooldowns.size()):cooldowns[i]=maxf(0,cooldowns[i]-dt)
	invulnerable=maxf(0,invulnerable-dt);cast_time=maxf(0,cast_time-dt)
	var direction=Vector3(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),0,int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if direction.length_squared()>0:walk_target=null
	elif walk_target!=null:
		if player.position.distance_to(walk_target)<.13:walk_target=null
		else:direction=player.position.direction_to(walk_target)
	if dodge_time>0:
		cancel_revive()
		dodge_time-=dt;player.position=bound(player.position+aim_last*20*dt)
	elif direction.length_squared()>0:
		cancel_revive()
		var before_step: Vector3 = player.global_position
		aim_last=direction.normalized();face(player,aim_last);player.position=bound(player.position+aim_last*(7.5 if riding else 4.65)*dt)
		if is_instance_valid(ossuary_fossil) and hp > 0. and not run_finished:
			ossuary_fossil.walk_contact(before_step, player.global_position)
	if cast_time<=0 and revive_ally.is_empty():animate(player.get_node("Figure"),"walk" if direction.length_squared()>.01 else "idle")
	var focus_offset := Vector3.ZERO
	if selected_enemy.get("vaelora",false):
		var to_dragon: Vector3 = selected_enemy.node.position-player.position
		focus_offset = (to_dragon*.32).limit_length(2.4)
	world.follow(player.position,dt,town,focus_offset)
	if not town:rally.update(self,dt)
	if town:
		for a in travelers:
			a.wait-=dt
			if a.wait<=0:a.goal=bound(a.home+Vector3(rng.randf_range(-2.2,2.2),0,rng.randf_range(-1.4,1.4)));a.wait=rng.randf_range(3.,8.)
			move_actor(a,a.goal,.78,dt)
		return
	if run_finished:return
	mana=minf(100,mana+8.5*dt)
	if end_clock > 0.0:
		passage.transition_seconds += dt
		advance_cleared_room(dt)
		return
	run_clock+=dt
	if held_basic or input_mouse:cast(1)
	fight(dt)

func spell_target(slot: int, locked: Dictionary) -> Dictionary:
	if not locked.is_empty() and locked.hp > 0. and is_instance_valid(locked.node) and enemies.has(locked):
		return locked
	if slot != 5 and not held_basic:
		var cursor = world.ground_point(get_viewport().get_mouse_position())
		if cursor != null:
			var under_cursor: Dictionary = nearest(cursor, enemies, 3.8)
			if not under_cursor.is_empty():return under_cursor
	return nearest(player.position, enemies)

func starfall_reading() -> Dictionary:
	return FallingStar.reading(self)

func spell_blocker(slot: int, preview_layout := false) -> String:
	if town: return "Expeditions only"
	if hud.page != "" and not (preview_layout and hud.page == "layout"): return "Paused"
	if hp <= 0.: return "Wizard is down"
	if cooldowns[slot] > 0.: return "Ready in %.1f s" % (ceilf(cooldowns[slot]*10.)/10.)
	if dodge_time > 0.: return "Mist Step in progress"
	var missing := ceili(SPELL_COSTS[slot] - mana)
	if missing > 0: return "Need %d more mana" % missing
	if slot <= 5 and selected_enemy.is_empty() and not enemies.any(func(enemy): return enemy.hp > 0.):
		return "No living target"
	if slot == 5 and charge < 100.: return "Charging"
	if slot == 7:
		if potions <= 0: return "No tonics left"
		if hp >= 320.: return "Health is full"
	return ""

func chain_target_limit() -> int:
	return 5 if profile.focus == 1 else 3

func chain_target_count(target: Dictionary = {}) -> int:
	if town or run_finished or not is_instance_valid(player):return 0
	var enemy: Dictionary = spell_target(4, selected_enemy if target.is_empty() else target)
	var seen: Array = []
	var limit := chain_target_limit()
	while not enemy.is_empty():
		seen.append(enemy.node)
		if seen.size() >= limit:break
		enemy = nearest(enemy.node.position, enemies, CHAIN_REACH, seen)
	return seen.size()

func cast(slot:int, from_belt:bool=false):
	if town or run_finished or hud.page!="" or hp<=0 or slot<1 or slot>7 or cooldowns[slot]>0 or dodge_time>0:return
	if slot==5 and (end_clock>0.0 or not dragon_pass.is_empty()):return
	var target_enemy := spell_target(slot, selected_enemy)
	if not selected_enemy.is_empty() and not is_same(target_enemy, selected_enemy):
		selected_enemy={}
	var target_pos:Vector3=target_enemy.node.position if not target_enemy.is_empty() else player.position+aim_last*5
	if slot==5 and not from_belt and selected_enemy.is_empty():
		var pointer := spell_pointer if spell_pointer.is_finite() else get_viewport().get_mouse_position()
		var ground = world.ground_point(pointer)
		target_pos = ground if ground != null else player.global_position + aim_last
	if mana<SPELL_COSTS[slot]:hud.toast("Not enough mana",.9);return
	if slot<=5 and target_enemy.is_empty():return
	if slot==5 and charge<100:hud.toast("Dragonsong is charging",.8);return
	if slot==7 and (potions<=0 or hp>=320):return
	cancel_revive()
	mana-=SPELL_COSTS[slot]
	cooldowns[slot]=SPELL_COOLDOWNS[slot]
	if slot<=5:
		face(player,target_pos-player.position);animate(player.get_node("Figure"),"cast");cast_time=.53
	var start:Vector3=player.position+Vector3.UP*1.48
	match slot:
		1:
			var bonus: float = watchfire.take_charge()
			var spark: Node3D
			if bonus > 0.:
				spark = magic.cinder_projectile()
				sound("cinderbolt",true)
			else:
				spark = magic.group(1.7)
				magic.shard(spark,Vector3.ZERO,.21,.062,Color("#d3f0ff"),.3)
				sound("bolt")
			spark.position = start
			if bonus > 0.:aim_cinder(spark,target_pos + Vector3.UP * .77)
			bolts.append({"body":spark,"target":target_enemy,"pos":start,"last":target_pos+Vector3.UP*.77,"time":1.5,"bonus":bonus})
		2:
			magic.frost(target_pos);sound("frost")
			var recharged=false
			for e in enemies:
				if e.hp>0 and e.node.position.distance_to(target_pos)<3.4:
					if e.velis:interrupt_pearl_gaze(e)
					e.frozen=.5 if e.boss else 1.65
					hit(e,47)
					if e.hp>0:mark_for_shatter(e)
					if profile.focus==3 and cooldowns[6]>0:
						cooldowns[6]=0.
						recharged=true
			if recharged:hud.toast("Tideglass Prism   ·   Mist Step ready",1.3)
		3:
			FallingStar.launch(self,target_pos,target_enemy)
		4:
			sound("arc")
			var chain := {"seen":[], "limit":chain_target_limit(), "wait":CHAIN_JUMP_DELAY}
			chain_hit(chain, target_enemy, start)
			chain_casts.append(chain)
		5:
			charge=0.;sound("dragon");hud.toast("Dragonsong   ·   Aurel answers",1.8)
			dragon_pass = AurelFlight.launch(self, target_pos, target_enemy if from_belt else selected_enemy)
		6:
			invulnerable=.52;dodge_time=.17
			if walk_target!=null:aim_last=player.position.direction_to(walk_target)
			face(player,aim_last);walk_target=null;magic.ring(player.position,.85,magic.palette.ice,.38);sound("step")
		7:
			hp=minf(320,hp+160);potions-=1;magic.ring(player.position,.7,Color("#c88580"),.4);sound("tonic")

func chain_hit(chain: Dictionary, enemy: Dictionary, start: Vector3) -> void:
	var jump: int = chain.seen.size()
	var ground: Vector3 = enemy.node.position
	var impact := ground + Vector3.UP * .89
	var damage := 76. * pow(.85, jump)
	if enemy.vaelora and enemy.rime_open_until > clock:
		impact = enemy.rime_fx.strike_point()
		RimeEncounter.ground(enemy, self)
		damage += RIME_DAMAGE
		magic.ground_rime(start, impact, world.camera)
	else:
		magic.chain_strike(start, impact, jump)
		if jump > 0:
			var echo := sound("chain_return", true, 1.12 - 0.06 * jump)
			if echo:
				echo.volume_db -= 1.3 * jump
	chain.seen.append(enemy.node)
	chain.previous = enemy
	chain.ground = ground
	chain.offset = impact - ground
	hit(enemy, damage)

func advance_chain_lightning(dt: float) -> void:
	for index in range(chain_casts.size()-1, -1, -1):
		var chain: Dictionary = chain_casts[index]
		chain.wait -= dt
		while chain.wait <= 0.:
			var previous: Dictionary = chain.previous
			# A fallen or departed conductor leaves its discharge at the last impact.
			var ground: Vector3 = chain.ground
			if previous.hp > 0. and is_instance_valid(previous.node) and enemies.has(previous):
				ground = previous.node.position
			var next: Dictionary = nearest(ground, enemies, CHAIN_REACH, chain.seen)
			if next.is_empty():
				chain_casts.remove_at(index)
				break
			chain_hit(chain, next, ground + chain.offset)
			if chain.seen.size() >= chain.limit:
				chain_casts.remove_at(index)
				break
			chain.wait += CHAIN_JUMP_DELAY

func aim_cinder(projectile: Node3D, impact: Vector3) -> void:
	var heading := impact - projectile.global_position
	if heading.length_squared() <= .0001:return
	var vertical := absf(heading.normalized().y) > .995
	projectile.look_at(impact,Vector3.RIGHT if vertical else Vector3.UP)

func mark_for_shatter(enemy: Dictionary) -> void:
	enemy.mark = FROSTBIND_MARK_TIME
	if not is_instance_valid(enemy.shatter_sigil):
		var sigil = ShatterSigil.new()
		allies_root.add_child(sigil)
		sigil.setup(enemy.boss)
		enemy.shatter_sigil = sigil
	enemy.shatter_sigil.global_position = enemy.node.global_position
	enemy.shatter_sigil.track(enemy.mark)

func release_shatter_sigil(enemy: Dictionary, shattered := false, exposed := false) -> void:
	enemy.mark = 0.
	var sigil = enemy.shatter_sigil
	enemy.shatter_sigil = null
	if not is_instance_valid(sigil):return
	if shattered:
		sigil.global_position = enemy.node.global_position
		sigil.burst(exposed)
		magic.flashes.append({"node":sigil,"left":INF,"shatter":true})
	else:
		sigil.hide()
		sigil.queue_free()

func hit(enemy,n):
	if enemy.hp<=0:return
	enemy.hp-=n;charge=minf(100.,charge+n*.042)
	if enemy.hp<=0:
		if enemy.boss:
			hide_score_marks(enemy)
			if is_instance_valid(tidal_organ):silence_organ()
			if enemy.get("mourner", false) and is_instance_valid(mourner_pearl) and not mourner_pearl.spent:
				mourner_pearl.set_state(&"idle")
		if is_same(focus_order.target,enemy):focus_order.clear()
		if is_same(selected_enemy,enemy):selected_enemy={}
		if enemy.shatter_sigil!=null:release_shatter_sigil(enemy)
		if enemy.bell_diver:enemy.shell_open_until=0.0
		if enemy.vaelora:cancel_rime_encounter(enemy)
		if enemy.harrow:watchfire.cancel()
		if enemy.velis:
			clear_pearl_gazes()
		enemy.node.visible=false;magic.ring(enemy.node.position,.79,Color("#92adbe"),.32)
func hurt(pos:Vector3,amount:float,contains:Callable):
	if contains.call(player.position):
		damage_player(amount)
	for a in companions:
		if a.hp>0 and contains.call(a.node.position):
			damage_companion(a, amount*.78)

func damage_player(amount: float) -> void:
	if invulnerable > 0. or hp <= 0. or amount <= 0.:
		return
	hp = maxf(0., hp - amount)
	if hp == 0.:
		hide_score_marks()
		if is_instance_valid(mourner_pearl) and not mourner_pearl.spent:
			mourner_pearl.set_state(&"idle")
		silence_organ()
		focus_order.clear()
		watchfire.cancel()
		mending.reset(self)
	invulnerable = .29
	cancel_revive()

func damage_companion(ally: Dictionary, amount: float) -> void:
	if ally.hp <= 0. or amount <= 0.:
		return
	ally.hp = maxf(0., ally.hp - amount)
	if ally.hp == 0.:
		set_fallen_pose(ally)

func set_fallen_pose(ally: Dictionary) -> void:
	if ally.fallen_pose:
		return
	mending.fallen(self,ally.slot)
	ally.fallen_pose = true
	ally.cast = 0.
	var frame := Engine.get_physics_frames()
	if frame != last_fall_frame:
		sound("companion_falls")
		last_fall_frame = frame
	var figure: Node3D = ally.figure
	var animator: AnimationPlayer = figure.get_node("Animator")
	animator.play("fallen", 0.)
	animator.seek(0., true)
	animator.pause()

func revive_target() -> Dictionary:
	if town or run_finished or hp <= 0. or hud.page != "" or not is_instance_valid(player):
		return {}
	var nearest_fallen := {}
	var best := REVIVE_RANGE * REVIVE_RANGE
	for ally in companions:
		if ally.hp > 0.:
			continue
		var distance := player.position.distance_squared_to(ally.node.position)
		if distance <= best and (nearest_fallen.is_empty() or distance < best):
			nearest_fallen = ally
			best = distance
	return nearest_fallen

func set_revive_held(pressed: bool) -> void:
	if not pressed:
		revive_held = false
		cancel_revive()
		return
	if revive_held:
		return
	revive_held = true
	if cast_time > 0. or dodge_time > 0. or held_basic or input_mouse:
		return
	revive_ally = revive_target()
	if revive_ally.is_empty():
		return
	revive_elapsed = 0.
	revive_origin = player.position
	walk_target = null
	face(player, revive_ally.node.position - player.position)
	var animator: AnimationPlayer = player.get_node("Figure/Animator")
	animator.play("cast", .1)
	animator.seek(animator.get_animation("cast").length * .5, true)
	animator.pause()

func cancel_revive() -> void:
	if revive_ally.is_empty():
		return
	revive_ally = {}
	revive_elapsed = 0.
	animate(player.get_node("Figure"), "idle")

func advance_revive(dt: float) -> void:
	if revive_ally.is_empty():
		return
	if revive_ally.hp > 0. or player.position.distance_squared_to(revive_origin) > .0001 or player.position.distance_squared_to(revive_ally.node.position) > REVIVE_RANGE * REVIVE_RANGE:
		cancel_revive()
		return
	revive_elapsed += dt
	if revive_elapsed + .000001 < REVIVE_TIME:
		return
	var ally := revive_ally
	cancel_revive()
	ally.hp = ally.max_hp * REVIVE_HEALTH
	ally.fallen_pose = false
	ally.figure.transform = Transform3D.IDENTITY
	animate(ally.figure, "idle")
	ally.wait = .45
	sound("companion_returns")
	hud.toast("%s is back on their feet." % ally.tag, 1.6)

func telegraph(e):
	if e.get("mourner_stagger_until", 0.) > clock: return
	var code := EncounterScore.next_code(self, e)
	e.cycle = EncounterScore.score_index(e) + 1
	if e.velis:
		e.gaze_phase = e.phase
	var kind := EncounterScore.kind_for(code, e)
	if code == "I":
		watchfire.begin(self,e)
		return
	if code == "G":
		start_pearl_gaze(e)
		return
	if code == "T" and e.bell_diver:
		var anchor: Vector3 = e.node.position
		if player.position.distance_squared_to(anchor) >= FIRST_TOLL_RADIUS * FIRST_TOLL_RADIUS:
			anchor = player.position
		start_toll(e, anchor, false)
		e.wait = FIRST_TOLL_TIME + RETURN_TOLL_TIME + 2.0
		return
	e.attack=EncounterScore.ATTACKS[kind].name
	var point:Vector3=player.position
	var direction:Vector3=e.node.position.direction_to(point)
	if direction.length_squared()<.1:direction=Vector3.FORWARD
	var radius=1.65 if kind=="breath" else 3.45 if kind=="bell" else 1.72 if kind=="tide" else GROUND_STRIKE_RADIUS
	if kind=="breath":point=e.node.position;face(e.node,direction);animate(e.figure,"breath")
	elif kind=="tide":point=Vector3(player.position.x,0,-5.7)
	elif kind=="bell":point=e.node.position
	var duration=1.14 if kind=="breath" else 1.08 if kind=="tide" else .89
	var choir_note: bool = e.get("ithren", false) and site == 3 and chamber == route().rooms.size()-1 and ORGAN_PITCHES.has(code)
	if choir_note and is_instance_valid(tidal_organ):
		silence_organ()
		tidal_organ.voice(code, duration)
		organ_voice = sound("tidal_organ", true, ORGAN_PITCHES[code])
	var centers=[point]
	if kind=="choir":
		for a in companions:
			if a.hp>0:centers.append(a.node.position)
	if kind=="starburst" or kind=="shards":
		for i in [-1,1]:centers.append(point+Vector3(i*2.7,0,i*(.8 if kind=="starburst" else -.32)))
	var chord: Dictionary = {}
	if choir_note:
		chord = {"eligible":false, "all_clear":true, "remaining":centers.size()}
	for center in centers:
		var hazard={"kind":kind,"pos":center,"aim":direction,"r":radius,"left":duration,"max":duration,"e":e,"struck":[]}
		var mourner_claw: bool = kind == "claw" and e.get("mourner", false) and is_instance_valid(mourner_pearl)
		if mourner_claw:
			MournerEncounter.lock_strike(self, hazard)
		if kind == "claw" and e.kind == "C" and (not e.boss or mourner_claw):
			face(e.node, direction)
			var pincers: AnimationPlayer = e.figure.get_node("Animator")
			pincers.play("cast", 0.0)
			pincers.seek(0.0, true)
			pincers.pause()
			hazard.pincers = pincers
		if choir_note:
			hazard.chord = chord
			if EncounterScore.covers(player.position,self,hazard): chord.eligible = true
		if e.vaelora and kind=="breath":
			RimeEncounter.begin(e)
			stop_rime_inhale()
			rime_voice=sound("rime_inhale",true)
			hazard.rime_eligible=hp>0 and inside_breath(player.position,center,direction,radius)
			hazard.marker=magic.rime_lane(center,direction,radius,BREATH_BACK,BREATH_REACH,duration)
		elif e.boss:
			hazard.score_mark=true
			hazard.marker=magic.boss_warning(center,direction,kind,radius,duration,BREATH_BACK,BREATH_REACH)
		else:
			hazard.marker=magic.warning(center,direction,kind,radius,duration+(.98 if kind=="tide" else 0.))
		hazards.append(hazard)
	e.cast=duration;e.wait=duration+(2.0 if e.boss else rng.randf_range(1.8,3.1))

func inside_breath(at: Vector3, origin: Vector3, aim: Vector3, radius: float) -> bool:
	var offset := at-origin
	var forward := offset.dot(aim)
	return forward>BREATH_BACK and forward<BREATH_REACH and absf(offset.x*aim.z-offset.z*aim.x)<radius

func cancel_rime_encounter(dragon: Dictionary) -> void:
	stop_rime_inhale()
	RimeEncounter.clear(dragon)
	for i in range(hazards.size()-1,-1,-1):
		var h = hazards[i]
		if h.has("rime_eligible") and is_same(h.e,dragon):
			if is_instance_valid(h.marker):h.marker.hide()
			hazards.remove_at(i)

func stop_rime_inhale() -> void:
	if is_instance_valid(rime_voice):
		rime_voice.stop()
		rime_voice.queue_free()
	rime_voice = null

func cancel_toll_counter():
	for h in hazards:
		if h.kind=="toll":h.counter_ready=false
	for e in enemies:
		if e.bell_diver and e.shell_open_until>clock:
			e.shell_open_until=0.0
			e.cast=0.0

func start_pearl_gaze(e: Dictionary) -> void:
	var center: Vector3 = e.node.position
	face(e.node, player.position-center)
	e.exposed_until = 0.0
	e.iris_shatter_until = 0.0
	e.optics.set_state(Vector4.ZERO)
	e.attack = EncounterScore.ATTACKS.pearl_gaze.name
	e.cast = GAZE_TIME
	e.wait = GAZE_TIME + 2.0
	var animator: AnimationPlayer = e.figure.get_node("Animator")
	animator.play("gaze", 0.0)
	animator.pause()
	animator.seek(0.0, true)
	var marker = magic.pearl_gaze(center, GAZE_RADIUS)
	marker.set_cast(0.0, GAZE_TIME, false)
	hazards.append({"kind":"pearl_gaze", "e":e, "pos":center, "r":GAZE_RADIUS,
		"inner":0.0, "left":GAZE_TIME, "max":GAZE_TIME, "open":false,
		"marker":marker, "animator":animator})
	pearl_voice = sound("pearl_draw", true)

func inside_pearl_gaze(at: Vector3, center: Vector3) -> bool:
	# A point on the safe rim can round a few micrometers inward in Vector3.
	return at.distance_to(center) + .00001 < GAZE_RADIUS

func interrupt_pearl_gaze(e: Dictionary) -> void:
	for index in hazards.size():
		var h = hazards[index]
		if h.kind != "pearl_gaze" or not is_same(h.e,e) or not h.open or h.left<=0.0:
			continue
		hazards.remove_at(index)
		h.marker.resolve(true)
		h.animator.seek(h.animator.get_animation("gaze").length * .65, true)
		e.gaze_breaks += 1
		e.exposed_until = clock + GAZE_EXPOSED_TIME
		e.optics.set_state(Vector4(0.,0.,1.,0.))
		e.cast = GAZE_EXPOSED_TIME
		e.wait = maxf(e.wait, GAZE_EXPOSED_TIME)
		e.attack = "Exposed Iris"
		stop_pearl_draw()
		sound("pearl_break")
		return

func stop_pearl_draw() -> void:
	if is_instance_valid(pearl_voice):
		pearl_voice.stop()
		pearl_voice.queue_free()
	pearl_voice = null

func clear_pearl_gazes() -> void:
	stop_pearl_draw()
	for e in enemies:
		if e.velis:
			e.optics.set_state(Vector4.ZERO)
			e.exposed_until = 0.
			e.iris_shatter_until = 0.
	for i in range(hazards.size()-1,-1,-1):
		var h = hazards[i]
		if h.kind == "pearl_gaze":
			h.marker.hide()
			h.marker.queue_free()
			hazards.remove_at(i)

func start_toll(e, center: Vector3, returning: bool, escaped_first: bool = false):
	var duration = RETURN_TOLL_TIME if returning else FIRST_TOLL_TIME
	var outer = RETURN_TOLL_RADIUS if returning else FIRST_TOLL_RADIUS
	var inner = RETURN_TOLL_INNER if returning else 0.0
	e.shell_open_until = 0.0
	e.attack = "Returning Toll" if returning else EncounterScore.ATTACKS.toll.name
	e.cast = duration
	e.sounding = true
	var animator:AnimationPlayer=e.figure.get_node("Animator")
	animator.play("cast",0)
	animator.pause()
	var marker = magic.create_toll(center, outer, inner, duration)
	var counter_ready = escaped_first if returning else hp>0 and player.position.distance_squared_to(center)<outer*outer
	hazards.append({"kind":"toll", "pos":center, "r":outer, "inner":inner, "left":duration, "max":duration, "e":e, "marker":marker, "animator":animator, "counter_ready":counter_ready})

func hazards_step(dt):
	for i in range(hazards.size()-1,-1,-1):
		var h=hazards[i];h.left-=dt
		if h.e.hp<=0:
			if is_instance_valid(h.marker):h.marker.visible=false
			if h.has("surge"): MournerEncounter.finish_surge(h)
			hazards.remove_at(i)
			continue
		if h.has("score_mark") and hp > 0. and is_instance_valid(h.marker):h.marker.set_cast(h.left)
		if h.kind=="pearl_gaze":
			var elapsed := clampf(h.max-h.left,0.0,GAZE_TIME)
			h.open = elapsed + .000001 >= GAZE_OPEN_TIME_START
			h.marker.set_cast(elapsed, GAZE_TIME, h.open)
			h.animator.seek(elapsed/GAZE_TIME * h.animator.get_animation("gaze").length, true)
			if h.left <= .000001:
				var center: Vector3 = h.pos
				hurt(center, GAZE_DAMAGE, inside_pearl_gaze.bind(center))
				h.marker.resolve(false)
				h.e.cast = 0.0
				stop_pearl_draw()
				sound("pearl_impact")
				h.e.optics.set_state(Vector4.ZERO)
				hazards.remove_at(i)
			else:
				h.e.optics.set_state(Vector4(elapsed/GAZE_TIME,1. if h.open else 0.,0.,0.))
			continue
		if h.kind=="toll":
			# Raise the crusher slowly, then drive it down into the sounding court.
			var progress=clampf(1.0-h.left/h.max,0,1)
			var pose=progress*.625 if progress<.8 else .5+(progress-.8)*2.5
			h.animator.seek(pose*h.animator.get_animation("cast").length,true)
		if h.has("rime_eligible"):
			RimeEncounter.inhale(h.e,clampf(1.-h.left/h.max,0.,1.))
		if h.has("pincers"):
			# The crusher opens slowly, then snaps shut at the circle's impact.
			var windup := clampf(1.0 - h.left / h.max, 0.0, 1.0)
			var pose := .5 * windup / .82 if windup < .82 else .5 + .5 * (windup - .82) / .18
			if h.has("mourner_pearl"): pose = MournerEncounter.jaw_pose(h.left,h.max)
			var pincers: AnimationPlayer = h.pincers
			if pincers.assigned_animation != "cast":
				pincers.play("cast", 0.0)
				pincers.pause()
			pincers.seek(pose * pincers.get_animation("cast").length, true)
			if h.has("mourner_pearl"): MournerEncounter.advance_surge(self,h)
		if h.left>0:continue
		var point:Vector3=h.pos;var r:float=h.r
		if h.kind=="toll":
			var inner:float=h.inner
			hurt(point, 46 if inner==0 else 56, func(at):
				var distance = point.distance_squared_to(at)
				return distance >= inner*inner and distance < r*r)
			if is_instance_valid(h.marker):h.marker.visible=false
			magic.toll_impact(point,r,inner)
			sound("first_toll" if inner==0 else "return_toll")
			hazards.remove_at(i)
			var player_distance=point.distance_squared_to(player.position)
			if inner==0:
				start_toll(h.e,point,true,h.counter_ready and hp>0 and player_distance>=r*r)
			else:
				h.e.sounding=false
				if h.counter_ready and hp>0 and player_distance<inner*inner:
					magic.return_resonance(point, h.e.node.position)
					sound("toll_recoil", true)
					hit(h.e, TOLL_RECOIL_DAMAGE)
					if h.e.hp <= 0.: continue
					h.e.shell_open_until=clock+EXPOSED_SHELL_TIME
					h.e.cast=EXPOSED_SHELL_TIME
					h.e.wait=maxf(h.e.wait,EXPOSED_SHELL_TIME)
					h.e.attack="Exposed Shell · 2 → 3"
					h.animator.seek(h.animator.get_animation("cast").length*.5,true)
			continue
		var aim:Vector3=h.aim
		if h.kind=="breath":
			var muzzle=h.e.figure.find_child("Muzzle",true,false);var start=h.e.node.position+Vector3.UP*1.55 if muzzle==null else muzzle.global_position
			magic.exhale(start,aim);sound("frost")
			hurt(point,46,EncounterScore.covers.bind(self,h))
			if h.has("rime_eligible"):
				stop_rime_inhale()
				var earned: bool=h.rime_eligible and hp>0 and not inside_breath(player.position,point,aim,r)
				RimeEncounter.release(h.e,self,earned)
		elif h.kind=="tide":
			var z := EncounterScore.tide_front_z(h)
			if is_instance_valid(h.marker):h.marker.position.z=z
			if EncounterScore.covers(player.position,self,h) and not h.struck.has(player):
				damage_player(30);h.struck.append(player)
			for a in companions:
				if a.hp>0 and EncounterScore.covers(a.node.position,self,h) and not h.struck.has(a.node):
					damage_companion(a,22);h.struck.append(a.node)
			if h.left > -EncounterScore.TIDE_CROSSING:continue
		elif h.kind=="bell":
			hurt(point,32,EncounterScore.covers.bind(self,h))
			magic.ring(point,r,Color("#d4c098"),.28)
		else:
			hurt(point,28,EncounterScore.covers.bind(self,h))
			magic.ring(point,r,Color("#cf927e"),.26)
			if h.has("mourner_pearl"):
				MournerEncounter.finish_surge(h)
				MournerEncounter.resolve(self, h)
		if h.has("chord"):resolve_chord_strike(h)
		if h.has("score_mark") and is_instance_valid(h.marker):h.marker.hide()
		hazards.remove_at(i)

func resolve_chord_strike(h: Dictionary) -> void:
	# All circles struck by the same note share this verdict. A refuge in
	# one circle can still lie inside a neighbor's attack.
	var chord: Dictionary = h.chord
	chord.remaining -= 1
	if EncounterScore.covers(player.position,self,h): chord.all_clear = false
	if chord.remaining > 0 or not chord.all_clear or not chord.eligible: return
	if hud.page != "" or not current_score_boss(h.e): return
	var mana_gain := minf(CHORD_MANA, maxf(0.,100.-mana))
	var charge_gain := minf(CHORD_CHARGE, maxf(0.,100.-charge))
	mana += mana_gain
	charge += charge_gain
	h.e.answered_chords += 1
	h.e.last_chord_gain = {"mana":mana_gain, "charge":charge_gain}
	var parts := PackedStringArray(["Answered chord"])
	if mana_gain > 0.: parts.append(chord_amount(mana_gain) + " mana")
	if charge_gain > 0.: parts.append(chord_amount(charge_gain) + " Dragonsong")
	hud.toast("   ·   ".join(parts),1.6)

func chord_amount(gain: float) -> String:
	if gain < .01: return "<0.01"
	return "+" + ("%.2f" % gain).rstrip("0").trim_suffix(".")

func ring_escape(h, position: Vector3, goal: Vector3) -> Vector3:
	var offset: Vector3 = position - h.pos
	var distance = offset.length()
	var wanted = goal.distance_to(h.pos)
	var outer: float = h.r + 0.32
	var inner: float = maxf(0.0, h.inner - 0.32)
	if distance >= outer and wanted >= outer:
		# A retreat on the opposite side would cross the fracture.
		var crossing = Geometry3D.get_closest_point_to_segment(h.pos,position,goal) if position.distance_squared_to(goal)>0.001 else position
		if crossing.distance_to(h.pos) >= outer:return goal
	if inner>0 and distance<inner and wanted<inner:return goal
	var direction = offset.normalized() if distance>0.01 else Vector3.LEFT
	var escape = position
	var shortest = INF
	# A wall can cut off the radial exit. Select the nearest reachable point.
	for i in 12:
		var edge = bound(h.pos + direction.rotated(Vector3.UP,i*TAU/12)*outer)
		var travel = position.distance_squared_to(edge)
		if edge.distance_to(h.pos)>h.r+0.12 and travel<shortest:
			escape=edge
			shortest=travel
	if inner>0:
		var refuge=bound(h.pos+direction*minf(distance,inner))
		if position.distance_squared_to(refuge)<shortest:return refuge
	return escape

func fight(dt):
	if run_finished:return
	if is_instance_valid(tidal_organ):tidal_organ.advance(dt)
	focus_order.advance(self,dt)
	advance_chain_lightning(dt)
	for i in range(bolts.size()-1,-1,-1):
		var b=bolts[i];b.time-=dt
		var bonus: float = b.get("bonus",0.)
		if b.target.hp>0:b.last=b.target.node.position+Vector3.UP*.79
		var next:Vector3=b.pos.move_toward(b.last,22*dt);b.pos=next
		if is_instance_valid(b.body):
			b.body.position=next
			if bonus > 0.:aim_cinder(b.body,b.last)
		if next.distance_to(b.last)<.13 or b.time<=0:
			if b.target.hp>0:
				if bonus > 0.:magic.cinder_impact(b.last)
				hit(b.target,31. + bonus)
				mana=minf(100,mana+(5 if profile.focus==0 else 3))
			if is_instance_valid(b.body):b.body.visible=false
			bolts.remove_at(i)
	FallingStar.advance(self,dt)
	if not dragon_pass.is_empty():
		AurelFlight.advance(self, dt)
	if rally.mode!="held" and site==17 and not enemies.is_empty() and enemies[0].hp>0:
		rally.prepare_dragon_slots(self,enemies[0])
	var rally_circles: Array = []
	if rally.mode=="held":
		for h in hazards:
			if h.left>0. and h.left<=.68 and h.kind in ["bell","claw","undertow","starburst","shards","choir"]:
				rally_circles.append(h)
	for a in companions:
		if a.hp<=0:
			set_fallen_pose(a)
			continue
		a.wait-=dt;a.cast=maxf(0,a.cast-dt)
		var foe: Dictionary = focus_order.companion_target(self,a)
		if foe.is_empty():continue
		var goal: Vector3=rally.slot_goal(self,a.slot) if rally.mode=="held" else rally.default_goal(self,a,foe)
		var evading=false
		for h in hazards:
			if h.kind in ["toll","pearl_gaze"]:
				var safe=ring_escape(h,a.node.position,goal)
				evading=a.node.position.distance_squared_to(safe)>.0025 and safe.distance_squared_to(goal)>.0025
				goal=safe
				break
			if h.left<=0 or h.left>.68:continue
			var offset:Vector3=a.node.position-h.pos
			if h.kind=="breath":
				var safe:Vector3=rally.breath_escape(self,h,a.node.position,goal)
				if not safe.is_equal_approx(goal):
					evading=a.node.position.distance_squared_to(safe)>.0025
					goal=safe
					break
			elif h.kind!="tide" and rally.mode=="held":
				if rally_circles.is_empty() or not is_same(h,rally_circles[0]):continue
				var refuge: Vector3 = rally.circle_escape(self,rally_circles,a.node.position,goal)
				if not refuge.is_equal_approx(goal):
					evading=a.node.position.distance_squared_to(refuge)>.0025
					goal=refuge
					break
			elif h.kind!="tide" and offset.length()<h.r and (h.kind!="bell" or offset.length()>h.r*.48):
				goal=h.pos if h.kind=="bell" else h.pos+(offset.normalized() if offset.length()>.05 else Vector3.RIGHT)*(h.r+.4)
				evading=true
				break
		if watchfire.mode == "warning":
			goal = watchfire.refuge(a.slot)
		if high_tide:
			var safe:Vector3=tide_wave.steer(self,a,goal)
			if not safe.is_equal_approx(goal):
				goal=safe
				evading=evading or a.node.position.distance_squared_to(goal)>.015
		if watchfire.mode == "warning":
			# The surge can narrow the available refuge. Resume casting at the reachable slot.
			evading = a.node.position.distance_squared_to(goal) > .04
		if a.slot == MenderCurrent.MENDER:
			mending.advance(self,a,evading,dt)
			if mending.target_slot != MenderCurrent.NONE:continue
		if a.cast<=0 or evading:move_actor(a,goal,3.2,dt)
		if not evading and a.wait<=0:
			# Walking into range can change which enemy this cast should hit.
			if not focus_order.target.is_empty():foe = focus_order.companion_target(self,a)
			if a.node.position.distance_to(foe.node.position) >= FocusOrder.ATTACK_RANGE:continue
			a.wait=[1.43,2.1,1.31,1.53][a.slot]
			if a.slot == MenderCurrent.MENDER and mending.begin(self,a):continue
			face(a.node,foe.node.position-a.node.position);animate(a.figure,"cast");a.cast=.45
			magic.arc(a.node.position+Vector3.UP,foe.node.position+Vector3.UP,Color("#a3b8c9"),.013);hit(foe,[17,12,24,28][a.slot])
	watchfire.advance(self,dt)
	for e in enemies:
		if e.hp<=0:continue
		e.frozen=maxf(0,e.frozen-dt);e.mark=maxf(0,e.mark-dt);e.cast-=dt;e.wait-=dt
		if e.vaelora:RimeEncounter.advance(e,self)
		if e.velis and e.optics.state.x == 0.:
			var exposed := clampf((e.exposed_until-clock)/GAZE_EXPOSED_TIME,0.,1.)
			var shatter := clampf((e.iris_shatter_until-clock)/IRIS_SHATTER_GLEAM_TIME,0.,1.)
			e.optics.set_state(Vector4(0.,0.,exposed,shatter))
		if e.boss:
			e.phase=0
			for threshold in boss_phase_thresholds():
				if e.hp<e.max_hp*threshold:e.phase+=1
		if e.cast<=0 and e.frozen<=0 and not e.sounding and e.get("mourner_stagger_until", 0.) <= clock:
			var target=companions[0].node.position if companions[0].hp>0 and e.cycle%3!=1 else player.position
			var reach := 4.1 if e.vaelora else 2.9
			var goal=e.node.position if e.node.position.distance_to(target)<reach else target
			move_actor(e,goal,1.45 if e.boss else 2.04,dt)
			if e.wait<=0:telegraph(e)
		if e.shatter_sigil!=null:
			if e.mark>0:
				e.shatter_sigil.global_position=e.node.global_position
				e.shatter_sigil.track(e.mark)
			else:
				release_shatter_sigil(e)
	hazards_step(dt)
	if high_tide:tide_wave.step(self,dt)
	if not focus_order.target.is_empty():sync_focus_standard()
	if hp<=0:
		FallingStar.cancel_flights(self)
		starfall_result.clear()
		chain_casts.clear()
		AurelFlight.stop(self, true)
		mending.reset(self)
		cancel_revive()
		cancel_toll_counter()
		clear_pearl_gazes()
		for enemy in enemies:
			if enemy.vaelora:cancel_rime_encounter(enemy)
		run_finished=true
		reward_note="Your discoveries are safe. Regroup in Lysmer or try the expedition again.";hud.open("result");return
	if nearest(player.position,enemies).is_empty():
		FallingStar.cancel_flights(self)
		chain_casts.clear()
		if not dragon_pass.is_empty():AurelFlight.stop(self, false)
		mending.reset(self)
		cancel_revive()
		passage.clear_room(chamber, roundi(run_clock * 1000.0))
		advance_cleared_room(dt)
	else:
		advance_revive(dt)

func advance_cleared_room(dt: float) -> void:
	end_clock += dt
	if end_clock <= 1.0:
		return
	if chamber + 1 < route().rooms.size():
		chamber += 1
		mana = minf(100, mana + 26)
		enter_room()
	else:
		run_finished = true
		record_victory()
		save()
		sound("chime")
		hud.open("result")

func record_victory():
	var improved := passage.record_clear(profile.passage_records, site, high_tide, route(), run_clock)
	if high_tide:
		var record=tide_record(site)
		var elapsed=maxi(1,roundi(run_clock*1000.))
		var previous:int=record.best_ms
		reward_note=""
		if not owns("equipment",3):reward_note="Recovered Tideglass Prism. Equip it in Lysmer."
		elif previous>0 and improved:reward_note="New personal best"
		profile.tide_records[str(site)]={"clears":int(record.clears)+1,"best_ms":elapsed if improved else previous}
		return
	var first=not can_enter_high_tide(site)
	profile.clears[str(site)]=int(profile.clears.get(str(site),0))+1
	reward_note="%d of 18 expeditions cleared."%profile.clears.size()
	if first:
		reward_note+="\nHigh Tide unlocked for this expedition."
		if site in [0,17]:reward_note+="\nRecovered "+FOCI[1 if site==0 else 2]+". Equip it in Lysmer."

func test_game():
	var trial=load("res://tests/trial.gd").new();add_child(trial);trial.run(self)
