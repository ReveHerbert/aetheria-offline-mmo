extends Node3D
const SeaRoutes=preload("res://code/sea_routes.gd")
const Balance=preload("res://code/battle_scale.gd")
const World = preload("res://code/world.gd")
const TonicBinding = preload("res://code/tonic_binding.gd")
const RiderPose = preload("res://code/rider_pose.gd")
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
const Registry = preload("res://code/stable_registry.gd")
const MOUNTS = Registry.NAMES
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
const CREW_NAMES := ["Tavia","Fenric","Nimue","Oriel","Caelan","Briala","Ronan","Selkie","Lorien","Sorrel","Varda","Asterin"]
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
const Schools=preload("res://code/wizard_schools.gd")
var schools=Schools.new()
var orders=preload("res://code/salt_orders.gd").new()
var social_magic=preload("res://code/social_magic.gd").new()
var gates:=preload("res://code/world_paths.gd").new()
var journey:=preload("res://code/tidemark_journey.gd").new()
var leap:=preload("res://code/wizard_leap.gd").new()
var meter:=preload("res://code/damage_meter.gd").new()
var season:=preload("res://code/tide_season.gd").new()
var threat:=preload("res://code/party_threat.gd").new()
var powers:=preload("res://code/legendary_powers.gd").new()
var endless:=preload("res://code/endless_tide.gd").new()
var heal_slot:=-2
const Stride=preload("res://code/wizard_stride.gd")
var ambience:AudioStreamPlayer
var arena=preload("res://code/arena_match.gd").new()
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
		if not is_same(enemy,selected_enemy):auto_attack=false
		selected_enemy = enemy
		if not enemy.is_empty():focus_order.dismiss_selection_hint(self,enemy)
var pick_shapes:Dictionary={}
var routes=[]
const Instances = preload("res://code/instant_instances.gd")
const College = preload("res://code/stillwater_college.gd")
const Airspace = preload("res://code/college_airspace.gd")
var historical_routes: Array
var voyage:=preload("res://code/voyage.gd").new()
var direct_mode:=true
var direct_routes:Array=[]
var direct_records:Dictionary={}
const GrandToll=preload("res://code/grand_toll.gd")
var grand_records:Dictionary={}
var toll:GrandToll
const Blackbriar=preload("res://code/blackbriar.gd")
var briar:Blackbriar
const ENEMY_FORCE:=1.45
var crew:=preload("res://code/crew_tactics.gd").new()
var quick_choices := [0,10]
var payout_granted := false
const Transmog = preload("res://code/transmog.gd")
var profile={"hero_name":"Aster","look":0,"mount":0,"focus":0,"clears":{},"tide_records":{},"passage_records":{},"rt":null,"ambient_occlusion":true,"graphics_mode":"auto","render_uhd":false,"hud_scale":1,"hud_layout":{},"discoveries":{},"transmog":Transmog.sanitize({}),"school":Schools.ARCANE}
var town=true
var site=0
var chamber=0
var companions=[]
var enemies=[]
var travelers=[]
var crossroads: Node3D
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
var mount_motion := preload("res://code/mount_motion.gd").new()
var harbor_pad:=preload("res://code/harbor_pad.gd").new()
var armour:=Balance.WIZARD
var hp=armour
var mana=100.
var charge=100.
var potions=2
var cooldowns=[0.,0.,0.,0.,0.,0.,0.,0.]
var aim_last=Vector3.FORWARD
var spell_pointer := Vector2.INF
var walk_target=null
var step_mark := preload("res://code/step_mark.gd").new()
var invulnerable=0.
var dodge_time=0.
var cast_time=0.
var run_clock=0.
var end_clock=0.
var reward_note=""
var inspected={}
var held_basic=false
var auto_attack=false
var primary_keys=[]
var sfx={}
var spell_clips:={}
var music:=preload("res://code/soundings.gd").new()
var ending_session=false
var clock=0.
var QA=false
var rng=RandomNumberGenerator.new()
var dragon_pass={}
var save_path="user://lysmer.cfg"
var nacre_spells=preload("res://code/nacre_spells.gd").new()
var nacre_body=preload("res://code/nacre_body.gd").new()
var nacre_choice=preload("res://code/nacre_choice.gd").new()
var free_flight := false

func _ready():
	get_tree().auto_accept_quit=false
	QA="--qa" in OS.get_cmdline_user_args()
	TranslationServer.set_locale("en_US")
	rng.seed=48171 if QA else Time.get_unix_time_from_system()
	historical_routes=JSON.parse_string(FileAccess.get_file_as_string("res://assets/expeditions.json"))
	routes=Instances.build(historical_routes)
	for chart in routes:
		direct_routes.append({"name":chart.name,"rooms":[chart.rooms.back()]})
	profile.camera_view="arpg"
	profile.stick_zone=harbor_pad.DEFAULT
	Input.joy_connection_changed.connect(harbor_pad.connection.bind(leap))
	profile.music_level=1
	profile.soothing=true
	profile.three_quarter=true
	profile.tidemarks={}
	profile.season={}
	profile.endless_best=0
	profile.endless_best20=0
	profile.arena_ladder={}
	profile.mount_sizes={}
	profile.healing_path=0
	profile.aspect=0
	profile.nacrewing=false
	profile.nacre_skin=0
	profile.wizard_school=Schools.ARCANE
	profile.wizard_aspect=0
	profile.moonleaf=true
	profile.order_id=-1
	profile.previous_passages={}
	profile.stable_bonds={}
	profile.tonic_button=TonicBinding.DEFAULT
	# Free Flight runs in memory. All stables choices are borrowed and
	# no saved wizard, receipts or equipment are read into this session.
	free_flight = not QA and "--free-flight" in OS.get_cmdline_user_args()
	if free_flight:
		profile.mount = Registry.KEYS.find("vesperhart")
		save_path = "user://free-flight.cfg"
	elif not QA:load_profile()
	else:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--capture="):
				save_path=arg.trim_prefix("--capture=").path_join("disposable-native-test.cfg")
		if "--layout-read" in OS.get_cmdline_user_args() and not save_path.begins_with("user://"):
			load_profile()
	if not profile.nacrewing is bool:profile.nacrewing=false
	if not profile.nacre_skin is int or profile.nacre_skin not in range(3):profile.nacre_skin=0
	if not profile.wizard_school is int or profile.wizard_school not in range(Schools.NAMES.size()):profile.wizard_school=Schools.ARCANE
	if not profile.wizard_aspect is int or profile.wizard_aspect not in range(Schools.ASPECT_SCHOOLS.size()) or Schools.ASPECT_SCHOOLS[profile.wizard_aspect]!=profile.wizard_school:profile.wizard_aspect=0
	if profile.nacrewing:
		profile.school=1
		profile.aspect=0
	season.setup(self)
	profile.music_level=clampi(profile.music_level,0,2) if profile.music_level is int else 1
	profile.stick_zone=harbor_pad.zone(profile.stick_zone)
	harbor_pad.recalibrate(profile.stick_zone)
	profile.look=clampi(int(profile.look),0,5)
	if not profile.mount is int or not owns("stable",profile.mount):profile.mount=0
	profile.focus=clampi(int(profile.focus),0,FOCI.size()-1)
	if not owns("equipment",profile.focus):profile.focus=0
	profile.hud_scale=clampi(int(profile.hud_scale),0,2)
	add_child(world)
	world.setup()
	profile.camera_view="mmo" if profile.camera_view is String and profile.camera_view=="mmo" else "arpg"
	world.perspective(profile.camera_view=="mmo")
	graphics.setup(self)
	schools.game=self
	var numbers:=CanvasLayer.new()
	add_child(numbers)
	numbers.layer=0
	numbers.add_child(meter)
	meter.setup(self)
	add_child(magic);add_child(hud);hud.setup(self)
	journey.setup(self)
	add_child(arena);arena.setup(self)
	add_child(nacre_body);nacre_body.setup(self)
	add_child(step_mark)
	add_child(target_plate);target_plate.setup(self)
	add_child(focus_standard)
	focus_order.changed.connect(sync_focus_standard)
	sync_focus_standard()
	add_child(tide_wave)
	for key in ["bolt","frost","star","shatter","arc","chain_return","dragon","step","tonic","chime","first_toll","return_toll","toll_recoil","tidal_organ","surge_draw","surge_break","companion_falls","companion_returns","pearl_draw","pearl_break","pearl_impact","rime_inhale","rime_open","rime_ground","rally_standard","mending_arrival","watchfire_draw","watchfire_break","cinderbolt","focus_call"]:
		var path="res://art/%s.wav"%key
		if ResourceLoader.exists(path):sfx[key]=load(path)
	if ResourceLoader.exists("res://art/lysmer_tide.wav"):
		ambience=AudioStreamPlayer.new();var shore=load("res://art/lysmer_tide.wav")
		shore.loop_mode=AudioStreamWAV.LOOP_FORWARD;shore.loop_end=int(shore.get_length()*shore.mix_rate)
		ambience.stream=shore;ambience.volume_db=-6;add_child(ambience);ambience.play()
	# The A4500 has headroom for Ultra but its full-frame ray pass is costly.
	var recommend_rt: bool = graphics.automatic == "ultra" and "rtx 4080" in RenderingServer.get_video_adapter_name().to_lower()
	var enable_rt: bool = profile.rt if profile.rt is bool else recommend_rt
	if enable_rt and world.rt_supported:world.set_raytracing(true)
	if QA and "--crusher-qa" in OS.get_cmdline_user_args():
		join(6)
		set_physics_process(false)
	else: city()
	add_child(music)
	add_child(nacre_choice);nacre_choice.setup(self)
	magic.contacts.landed.connect(music.touch)
	if QA:call_deferred("test_game")

func set_nacrewing(enabled:bool,skin:int,resume_damage:=false,from_book:=false)->bool:
	# F9's wardrobe stays in town. Only the class book can equip in combat.
	if ending_session or gates.pending>=0:return false
	if from_book:
		if not enabled or (not arena.choosing and arena.state!="lobby"):return false
	elif not town or arena.state!="":return false
	# Persist the whole choice once before touching the live rig. Legacy
	# clients keep the last wizard's normal school and aspect on disk.
	var before:Dictionary={}
	for k in ["nacrewing","nacre_skin","wizard_school","wizard_aspect","school","aspect"]:
		before[k]=profile[k]
	if enabled and not profile.nacrewing and not resume_damage:
		profile.wizard_school=profile.school
		profile.wizard_aspect=profile.aspect
	profile.nacrewing=enabled
	profile.nacre_skin=clampi(skin,0,2)
	if not enabled and before.nacrewing:
		profile.school=profile.wizard_school
		profile.aspect=profile.wizard_aspect
	if save()!=OK:
		profile.merge(before,true)
		if not from_book:hud.toast("Could not save your choice",2.)
		return false
	if enabled!=before.nacrewing:
		profile.school=before.school
		profile.aspect=before.aspect
		profile.nacrewing=before.nacrewing
		nacre_spells.reset()
		schools._equip(1 if enabled else profile.wizard_school,0 if enabled else profile.wizard_aspect,false,enabled)
	if enabled and riding and player.position.y<=0. and not gates.on_stairs():
		toggle_mount()
	nacre_body.sync()
	if is_instance_valid(hud.fight_hud):hud.fight_hud.refresh_tooltips()
	var look:String=["Stormglass","Sunken Crown","Night Orchid"][profile.nacre_skin] if enabled else schools.title(profile.school)
	if not resume_damage and not from_book:hud.toast("Nacrewing   ·   "+look if enabled else "Wizard   ·   "+look,2.)
	return true

func load_profile():
	if free_flight:return
	var file=ConfigFile.new()
	if file.load(save_path)==OK:
		for k in profile.keys():
			if file.has_section_key("wizard",k):profile[k]=file.get_value("wizard",k)
		var ladder:Variant=file.get_value("wizard","arena_ladder",{})
		var archived:Variant=file.get_value("wizard","previous_passages",{})
		# Older builds save the two classic brackets and preserve the archive.
		if ladder is Dictionary and not ladder.has("222") and archived is Dictionary:
			ladder["222"]=archived.get("ladder_222",[])
		if ladder is Dictionary and not ladder.has("5") and archived is Dictionary:
			ladder["5"]=archived.get("ladder_5",[])
		profile.arena_ladder=preload("res://code/arena_ladder.gd").clean(ladder)
		if not profile.mount_sizes is Dictionary:profile.mount_sizes={}
		profile.transmog=Transmog.sanitize(profile.transmog)
		profile.stable_bonds=Registry.sanitize(file.get_value("wizard","stable_bonds",{}))
		if not profile.mount is int or profile.mount<0 or profile.mount>=MOUNTS.size():profile.mount=0
		profile.tonic_button=TonicBinding.sanitize(file.get_value("wizard","tonic_button",TonicBinding.DEFAULT))
		if not profile.moonleaf is bool:profile.moonleaf=true
		if not profile.soothing is bool:profile.soothing=true
		if not profile.three_quarter is bool:profile.three_quarter=true
		var saved_school=file.get_value("wizard","school",Schools.ARCANE)
		profile.school=saved_school if saved_school is int and saved_school>=0 and saved_school<Schools.NAMES.size() else Schools.ARCANE
		if not profile.healing_path is int or profile.healing_path not in range(6):profile.healing_path=0
		var aspect=file.get_value("wizard","aspect",0)
		profile.aspect=aspect if aspect is int and aspect>0 and aspect<Schools.ASPECT_SCHOOLS.size() and Schools.ASPECT_SCHOOLS[aspect]==profile.school else 0
		var sworn=file.get_value("wizard","order_id",-1)
		profile.order_id=sworn if sworn is int and sworn>=0 and sworn<orders.rows.size() else -1
		if not profile.discoveries is Dictionary:profile.discoveries={}
		for key in ["endless_best","endless_best20"]:
			if not profile[key] is int or profile[key]<0:profile[key]=0
		# Older Moonwake builds granted 500 per clear. Convert only the
		# unused balance. The retired key is absent from every new save.
		var legacy:Variant=file.get_value("wizard","spellings",0)
		if legacy is int and legacy>=500 and legacy<=9000000000000000:
			season.restore(file.get_value("wizard","season",{}))
			@warning_ignore("integer_division")
			var credit:int=(legacy/500)*150
			season.xp+=mini(credit,season.MAX_XP-season.xp)
			season.game=self
			season._sync()
		var uhd: Variant = file.get_value("wizard","render_uhd",false)
		profile.render_uhd = uhd is bool and uhd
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
		# Crown rewrites only the profile keys it knows. Its single-boss times
		# stay at the top level, and the longer runs travel in its archive.
		var saved_passages = file.get_value("wizard","passage_records",{})
		if not file.has_section_key("wizard","previous_passages"):
			profile.previous_passages={
				"times":PassageRecord.sanitize(saved_passages,historical_routes,profile.clears,profile.tide_records),
				"tide_records":profile.tide_records.duplicate(true)}
		elif not profile.previous_passages is Dictionary:
			profile.previous_passages={}
		var crown_counts:={}
		for key in profile.tide_records:
			crown_counts[key]=profile.tide_records[key].clears
			profile.tide_records[key].best_ms=0
		set_meta(&"crown_records",{"path":save_path,"passage_records":saved_passages,"tide_records":saved_records,"counts":crown_counts})
		var voyage_data:Variant=profile.previous_passages.get("voyage_v6",{})
		if not voyage_data is Dictionary:voyage_data={}
		var extra:Variant=voyage_data.get("tide_records",{})
		if extra is Dictionary:
			for route_id in routes.size():
				var key:=str(route_id)
				var record:Variant=extra.get(key)
				if not record is Dictionary or not record.get("clears") is int or record.clears<=0:continue
				if not record.get("best_ms") is int or record.best_ms<0:continue
				var inherited:int=crown_counts.get(key,0)
				if record.clears<=9223372036854775807-inherited:
					profile.tide_records[key]={"clears":inherited+record.clears,"best_ms":record.best_ms}
		profile.passage_records=PassageRecord.sanitize(voyage_data.get("passage_records",{}),routes,profile.clears,profile.tide_records)
		# Store room-length records alongside the existing three-room archive.
		# A short boss run may add a clear but never beat a bridge split.
		var direct_data:Variant=profile.previous_passages.get("direct_v6",{})
		if not direct_data is Dictionary:direct_data={}
		direct_mode=direct_data.get("enabled",true) if direct_data.get("enabled") is bool else true
		var clocks:Variant=direct_data.get("times",{})
		if not clocks is Dictionary:clocks={}
		var direct_tides:Dictionary={}
		for key in profile.tide_records:
			if clocks.get(key) is int and clocks[key]>0:direct_tides[key]={"best_ms":clocks[key]}
		direct_records=PassageRecord.sanitize(direct_data.get("records",{}),direct_routes,profile.clears,direct_tides)
		var grand_data:Variant=profile.previous_passages.get("grand_v7",{})
		if not grand_data is Dictionary:grand_data={}
		var grand_tides:Dictionary={}
		var times:Variant=grand_data.get("times",{})
		if times is Dictionary:
			for id in SeaRoutes.RAIDS:
				var entry:Variant=times.get(str(id))
				if profile.tide_records.has(str(id)) and entry is int and entry>0:grand_tides[str(id)]={"best_ms":entry}
		grand_records=PassageRecord.sanitize(grand_data.get("records",{}),direct_routes,profile.clears,grand_tides)
		if is_instance_valid(graphics.game):graphics.apply()
func set_camera_view(over_shoulder:bool)->void:
	if not is_instance_valid(player) or over_shoulder==world.mmo:return
	if over_shoulder:
		walk_target=null
		step_mark.clear()
		arena._walk=null
	world.perspective(over_shoulder)
	gates.reframe_hall(self)
	profile.camera_view="mmo" if over_shoulder else "arpg"
	world.face_view(player.basis.z)
	# Reframe the existing actor. Preserve motion, altitude, target and location.
	if arena.state!="":
		arena._camera(0.)
	elif not town and not run_finished and hp<=0. and crew.observed>=0 and crew.observed<companions.size():
		world.follow(companions[crew.observed].node.position,0.,false)
	else:
		world.follow(player.position,0.,town)
	save()

func save()->Error:
	if free_flight:return OK
	if QA and save_path.begins_with("user://"):return OK
	var file=ConfigFile.new()
	for k in profile:
		if k not in ["passage_records","tide_records","previous_passages"]:file.set_value("wizard",k,profile[k])
	if profile.get("nacrewing",false):
		file.set_value("wizard","school",profile.wizard_school)
		file.set_value("wizard","aspect",profile.wizard_aspect)
	var crown:Dictionary=get_meta(&"crown_records",{})
	if crown.get("path")!=save_path:crown={}
	for k in ["passage_records","tide_records"]:
		file.set_value("wizard",k,crown.get(k,{}))
	# Save only the additional High Tide victories. Crown can earn more of
	# its own between visits, so persisting the sum would double-count them.
	var extra:={}
	for key in profile.tide_records:
		var record:Dictionary=profile.tide_records[key]
		var count:int=record.clears-crown.get("counts",{}).get(key,0)
		if count>0:extra[key]={"clears":count,"best_ms":record.best_ms}
	var archive:Dictionary=profile.previous_passages.duplicate()
	if profile.arena_ladder.has("5"):archive["ladder_5"]=profile.arena_ladder["5"]
	if profile.arena_ladder.has("222"):archive["ladder_222"]=profile.arena_ladder["222"]
	archive["voyage_v6"]={"passage_records":profile.passage_records,"tide_records":extra}
	var direct_times:={}
	for key in direct_records:
		direct_times[key]=_direct_best(int(key),true)
	archive["direct_v6"]={"enabled":direct_mode,"records":direct_records,"times":direct_times}
	var grand_times:={}
	for key in grand_records:
		grand_times[key]=grand_best(int(key),true)
	archive["grand_v7"]={"records":grand_records,"times":grand_times}
	file.set_value("wizard","previous_passages",archive)
	return file.save(save_path)

func spell_sound(family:int,slot:int,companion:=false)->void:
	if ending_session:return
	if not companion:magic.press(slot)
	var key:=family*10+slot
	if not spell_clips.has(key):spell_clips[key]=load("res://art/spell_audio/%d_%d.ogg"%[family,slot])
	var effect:AudioStream=spell_clips[key]
	if not effect:return
	var voice:=AudioStreamPlayer.new()
	voice.bus=music.CUES
	voice.stream=effect
	voice.pitch_scale=.966+float((int(clock*115.)+slot*7+family*19)%53)*.0014
	voice.volume_db=-20. if companion else (-11.5 if slot==1 else -8.5)
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func spell_voice(school:int,slot:int,aspect:int,path:int)->void:
	var family:=11+aspect if aspect>0 else 6+clampi(path,0,5) if school==Schools.HEALER else school
	# Reuse the spectral and wind recordings with a distinct sequence per style.
	if aspect==Schools.REAPER:family=[0,12,4,1,13,14][slot]
	elif aspect==Schools.NINJA:family=[0,2,5,14,2,12][slot]
	spell_sound(family,slot)

func sound(key, fixed_pitch: bool=false, pitch: float=1.) -> AudioStreamPlayer:
	if ending_session:return null
	if key=="step":magic.press(6)
	elif key=="tonic":magic.press(7)
	if not sfx.has(key):return null
	var audio=AudioStreamPlayer.new();audio.stream=sfx[key];audio.volume_db=-12
	audio.bus=music.CUES
	audio.pitch_scale=pitch if fixed_pitch else rng.randf_range(.96,1.04)
	add_child(audio);audio.finished.connect(audio.queue_free);audio.play()
	return audio

func release_audio() -> Array:
	music.set_process(false)
	spell_clips.clear()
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

# Release any unclaimed, off-tree wave models on every scene exit.
func _exit_tree()->void:
	endless.stop()

func end_session(status:int=0) -> void:
	world.view.release()
	if ending_session:return
	ending_session=true
	if is_instance_valid(nacre_body):nacre_body.set_physics_process(false)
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
	if free_flight and which=="stable":return id>=0 and id<MOUNTS.size()
	if id==0:return true
	if which=="stable":
		if id<0 or id>=MOUNTS.size():return false
		if season.xp>=Registry.UNLOCK_XP[id]:return true
		if id in SeaRoutes.COMPANIONS.values():
			var key:=str(SeaRoutes.COMPANIONS.find_key(id))
			if profile.clears.has(key) or profile.tide_records.has(key):return true
		if id>=3:return profile.stable_bonds.has(Registry.KEYS[id])
	if which=="equipment":
		if id in range(4) and season.xp>=season.FOCUS_XP[id]:return true
		if id==3:return not profile.tide_records.is_empty()
		return (id==1 and profile.clears.has("0")) or (id==2 and profile.clears.has("17"))
	for key in profile.clears:
		if (id==1 and int(key) in SeaRoutes.DUNGEONS) or (id==2 and int(key) in SeaRoutes.RAIDS):return true
	return false

func equip(which,id)->Error:
	if not town:return ERR_UNAVAILABLE
	if which=="wizard":
		profile.look=id
		rebuild_player()
	elif not owns(which,id):return ERR_UNAVAILABLE
	elif which=="equipment":profile.focus=id
	elif which=="stable":
		# Commit the selection before replacing the animated rider. A failed
		# write leaves even a flying mount, its pose and its altitude intact.
		var old:int=profile.mount
		profile.mount=id
		var err:=save()
		if err!=OK:
			profile.mount=old
			return err
		riding=true
		rebuild_player()
		return OK
	return save()
func toggle_rt():
	if world.set_raytracing(not world.raytracing_requested()):
		profile.rt=world.raytracing_requested();save()
func toggle_mount():
	if not town:return
	if gates.on_stairs():
		hud.toast("Your mount waits at the door.",1.8)
		return
	if riding and player.position.y>0.:
		walk_target=null
		harbor_pad.hold_flight()
		mount_motion.request_landing()
		return
	riding=not riding
	rebuild_player()
	if riding and hud.page=="":hud.flight_tip()

func route():return routes[site]
func room():return endless.room(self) if endless.active else routes[site].rooms[chamber]
func can_enter_high_tide(id:int)->bool:
	return id>=0 and id<routes.size()
func tide_record(id:int)->Dictionary:
	var record: Dictionary = profile.tide_records.get(str(id),{"clears":0,"best_ms":0})
	if direct_mode:return {"clears":record.clears,"best_ms":_direct_best(id,true)}
	if record.best_ms>0 and not profile.passage_records.get(str(id),{}).has("high_tide"):
		return {"clears":record.clears,"best_ms":0}
	return record
func set_direct_mode(value:bool)->void:
	if direct_mode==value or (not town and not run_finished):return
	direct_mode=value
	if save()!=OK:hud.toast("Route changed for this session only.",2.)

func grand_best(id:int,tide:bool)->int:
	var stamps:=PassageRecord._saved_times(grand_records,id,tide)
	return 0 if stamps.is_empty() else stamps.back()

func _direct_best(id:int,tide:bool)->int:
	var stamps:=PassageRecord._saved_times(direct_records,id,tide)
	return 0 if stamps.is_empty() else stamps.back()

func passage_best_ms(id: int, tide: bool) -> int:
	if direct_mode:return _direct_best(id,tide)
	return PassageRecord.best_ms(profile.passage_records, id, tide, tide_record(id).best_ms)
func passage_report() -> Dictionary:
	if voyage.direct:return passage.report(direct_routes[site].rooms,0,run_finished and hp<=0.,run_clock)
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
	nacre_spells.reset()
	briar=null
	orders.reset()
	harbor_pad.suspend()
	meter.reset()
	leap.reset()
	journey.leave()
	world.view.release()
	step_mark.clear()
	gates.reset(self)
	social_magic.reset()
	schools.ward=0.
	schools.echo_until=0.
	schools.trees.clear()
	powers.reset()
	heal_slot=-2
	threat.reset()
	schools.paths.reset()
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
	walk_target=null;primary_keys.clear();held_basic=false;auto_attack=false;cast_time=0.;dodge_time=0.;invulnerable=0.;end_clock=0.
	companions.clear();travelers.clear();enemies.clear()
	if is_instance_valid(allies_root):allies_root.free()
	world.zone_camera(town)
	world.place(asset, actor_models)
	allies_root=Node3D.new();add_child(allies_root)
	rally.reset(allies_root,town)
	player=Node3D.new();player.name="Wizard";allies_root.add_child(player);mounted=null
	player.position=College.COURT if town else Vector3(-5.4,0,1.85)
	if town:
		player.rotation.y=PI
		aim_last=player.basis.z
	rebuild_player()
	world.face_view(Vector3.FORWARD if town else Vector3.RIGHT)
	world.follow(player.position,1,town)
func rebuild_player(returning_from_stair:=false):
	if town and gates.on_stairs() and riding and not returning_from_stair:
		gates.stair.remount=true
		riding=false
	leap.reset()
	var former:float=mounted.scale.x if is_instance_valid(mounted) else 0.
	var mounting:bool=riding and town and not is_instance_valid(mounted)
	if mounting or not riding:harbor_pad.hold_flight()
	mount_motion.reset(town and riding and is_instance_valid(mounted))
	if not town or (not riding and not gates.on_stairs()):player.position.y=0.
	for child in player.get_children():child.free()
	mounted=null
	if riding and town:
		mounted=world.instance("mount%d"%profile.mount);player.add_child(mounted);animate(mounted,"idle")
		Transmog.dress_mount(mounted,profile.mount,profile.transmog)
		preload("res://code/mount_stature.gd").apply(mounted,profile,profile.mount,preload("res://code/mount_stature.gd").travel_size(self))
		var wake:=preload("res://code/spindrift.gd").new()
		mounted.add_child(wake)
		wake.rig(mounted,profile.mount)
		if profile.mount>=5 and player.position.y>0.:
			mount_motion.flight_fraction=smoothstep(.0,1.8,player.position.y)
			mounted.get_node("Joint0/Joint1/Legend").settle_aloft(mount_motion.flight_fraction)
	var body=world.instance("wizard%d"%profile.look);body.name="Figure";player.add_child(body)
	Transmog.dress_wizard(body,profile.look,profile.transmog)
	Schools.Regalia.dress(player,profile.school)
	if riding and town:body.position=Vector3(0,.97+preload("res://code/mount_stature.gd").shoulder(self),-.11)
	if town and not riding:
		var light := preload("res://code/wandering_star.gd").new()
		light.position = Vector3(-.57,.96,.46)
		body.get_node("Joint0/Joint1/Joint2").add_child(light)
	animate(body,"idle")
	if riding and town:RiderPose.new().fit(body,mounted,0 if profile.mount>=5 else Registry.RIG[profile.mount])
	season.dress(body,season.equipped)
	preload("res://code/gloaming.gd").dress(body)
	if is_instance_valid(mounted):preload("res://code/gloaming.gd").dress(mounted)
	else:preload("res://code/gloaming.gd").lantern(body)
	if town and not riding:preload("res://code/harbor_pipe.gd").fit(self,body,profile.look,true)
	var current_size:float=mounted.scale.x if is_instance_valid(mounted) else 0.
	if town and (mounting or (former>4.)!=(current_size>4.)) and is_instance_valid(world.camera):
		world.initialized=false
		world.follow(player.position,0.,true)
	nacre_body.sync()
func actor(asset,pos,tag,prepared:Node3D=null):
	var pivot=Node3D.new();allies_root.add_child(pivot);pivot.position=pos
	var figure=prepared if is_instance_valid(prepared) else world.instance(asset)
	pivot.add_child(figure);animate(figure,"idle")
	if String(asset).begins_with("wizard"):
		preload("res://code/npc_regalia.gd").dress(figure,int(String(asset).trim_prefix("wizard")),tag)
	return {"node":pivot,"figure":figure,"tag":tag,"hp":Balance.RESIDENT,"max_hp":Balance.RESIDENT,"armour":Balance.RESIDENT,"wait":rng.randf_range(.2,1.4),"cast":0.,"goal":pos,"home":pos,"mount":-1}
func animate(figure,clip):
	var a=figure.get_node_or_null("Animator")
	if clip not in ["idle","walk"] and figure.has_meta(&"footwork"):Stride.rest(figure)
	if a and a.has_animation(clip) and (a.current_animation!=clip or not a.is_playing()):a.play(clip,.11)
func city():
	toll=null
	voyage.stop()
	endless.stop()
	high_tide=false
	town=true;riding=free_flight;hp=armour;mana=100.;charge=100.
	var places=[Vector2(-5.6,.15),Vector2(-11,-1.2),Vector2(11,-.8),Vector2(12.8,4.2),Vector2(-10,5.7),Vector2(10.3,6.3),Vector2(-12.4,6.5),Vector2(8.7,5.5),Vector2(6.6,-1.5),Vector2(-11.8,3.8),Vector2(-13.3,2.8),Vector2(13,1.5)]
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
			a.node.rotation.y = .92 if i == 0 else -.95
			a.mount=mounted_visitors[i];var beast=world.instance("mount%d"%a.mount);a.node.add_child(beast);a.figure.position.y=1.02;animate(beast,"idle")
			a.steed=beast
			a.rider_pose=RiderPose.new()
			a.rider_pose.fit(a.figure,beast,a.mount)
		if a.mount<0:preload("res://code/harbor_pipe.gd").fit(self,a.figure,(i+1)%LOOKS.size())
		travelers.append(a)
	crossroads=preload("res://code/harbor_visitors.gd").new()
	allies_root.add_child(crossroads)
	crossroads.seat(travelers)
	world.stage.add_child(College.new())
	# Two of the existing visitors have taken their books to the college.
	# They keep their names, trades and right-click conversations.
	for i in [4,11]:
		var student:Dictionary=travelers[i]
		student.node.position=College.reader(i)
		student.node.rotation.y=PI+(.25 if i==4 else -.25)
		student.home=student.node.position
		student.goal=student.home
		student.social=true
	gates.setup(self)
	world.frame_stage(world.stage)
	world.follow(player.position,0.,true)
	hud.refresh(0.)
	if free_flight:
		hud.flight_tip(true)
	else:
		var travel:="Move with the keyboard" if world.mmo else "Left-click to move"
		hud.welcome(travel+"   ·   F9 wyvern   ·   %s instances   ·   %s portals"%[key_label(KEY_I),key_label(KEY_P)])

func visit_college(lake:=false) -> void:
	if not town or hud.page!="" or not is_instance_valid(player):return
	if gates.pending>=0:return
	if gates.away():
		gates.travel(self,gates.WOOD if lake else gates.HOME)
		return
	# All four landmarks share this live stage. Give the same order as
	# a click, leaving altitude, stride, active effects and camera intact.
	var going:bool=player.position.x<College.EAST
	var goal:=College.COURT if going else College.QUAY
	var label:="Stillwater College" if going else "Lysmer"
	if lake:
		goal=Airspace.LAKE
		if not riding or player.position.y<=0.:goal.x-=Airspace.WATER.x*Airspace.PATH
		label="Stillwater Lake"
	if walk_target!=null and walk_target.slide(Vector3.UP).is_equal_approx(goal):
		walk_target=null
		hud.toast("Route cancelled",1.)
		return
	mount_motion.landing=false
	walk_target=goal
	walk_target.y=player.position.y
	hud.toast(label+"   ·   Steer to take over"+("" if lake else "   ·   Shift+%s for the lake"%key_label(KEY_L)),2.6)

func travel_aim(goal:Vector3) -> Vector3:
	if town and gates.on_stairs():return gates.stair.aim(player.position,goal)
	if not town and voyage.active:return voyage.path(player.position,goal)
	if town and gates.away():return gates.confine(goal)
	if town and (player.position.x>College.WEST or goal.x>College.WEST):
		return Airspace.steer(player.position,goal,riding and player.position.y>0.)
	return goal

func travel_target(point:Vector3) -> Vector3:
	if town and gates.away():return gates.confine(point)
	# Airborne click orders and key presses share the same envelope. Keep
	# ground queries (including those of roaming visitors) on the banks.
	if town and riding and player.position.y>0. and point.x>40. and player.position.x>College.WEST:
		return Airspace.project(point,true)
	return bound(point)

func walk_step(proposed:Vector3) -> Vector3:
	if town and gates.on_stairs():return gates.stair.step(player.position,proposed)
	if not town and voyage.active:return voyage.step(player.position,proposed)
	var hit:=travel_target(proposed)
	if town and player.position.x>40.:
		var start:=player.position.slide(Vector3.UP)
		var distance:=start.distance_to(proposed.slide(Vector3.UP))
		if start.distance_to(hit)>distance+.0001:
			# A nearest-point projection can switch between two paths at
			# a corner. Never move farther than the requested stride.
			hit=travel_target(start.move_toward(hit,distance))
			if start.distance_to(hit)>distance+.0001:return start
		return hit
	# A diagonal keypress against a quay corner may project onto the far
	# side of the kerb. Slide along the bank without a lateral snap.
	if town and player.position.x>13. and player.position.x<30.:
		var before:Vector3=player.position.slide(Vector3.UP)
		var step:=before.distance_to(proposed)
		if before.distance_to(hit)>step+.0001:
			if before.x<=College.WEST and proposed.x>College.WEST:
				return bound(Vector3(College.WEST,0.,proposed.z))
			if before.x>=College.EAST and proposed.x<College.EAST:
				return bound(Vector3(College.EAST+.001,0.,proposed.z))
			return bound(before.move_toward(hit,step))
	return hit

func next_expedition() -> int:
	var order:=SeaRoutes.tab(10 if site in SeaRoutes.RAIDS else 0)
	return order[(order.find(site)+1)%order.size()]

func key_label(physical: Key) -> String:
	if DisplayServer.get_name()=="headless":return OS.get_keycode_string(physical)
	var local := DisplayServer.keyboard_get_keycode_from_physical(physical)
	return OS.get_keycode_string(local if local!=KEY_NONE else physical)

func quick_instance(raid: bool) -> void:
	if not town or hud.page!="" or arena.choosing:return
	join(quick_choices[int(raid)])

func arena_lobby() -> void:
	if town and hud.page in ["","finder"] and not arena.choosing and gates.pending<0:arena.open()

func quick_arena(size: int) -> void:
	if not town or hud.page not in ["","finder"] or arena.choosing or size not in arena.FORMATS or gates.pending>=0:return
	arena.set_format(size)
	arena.open()
	arena.start()

func chain_expedition() -> void:
	if hud.page!="result" or not run_finished or hp<=0:return
	var id := next_expedition()
	if id>=0:join(id,high_tide,toll!=null)

func join(id:int,high_tide_requested:bool=false,grand:bool=false):
	if id<0 or id>=routes.size():return
	if not endless.launching:endless.stop()
	if high_tide_requested and not can_enter_high_tide(id):return
	high_tide=high_tide_requested
	toll=GrandToll.new() if grand and id in SeaRoutes.RAIDS and not endless.active else null
	run_finished=false
	site=id;chamber=0;town=false;riding=false;run_clock=0.;hp=armour;mana=100.;charge=100.;potions=2
	payout_granted=false
	reward_note=""
	if not endless.active:quick_choices[int(site in SeaRoutes.RAIDS)]=next_expedition()
	hud.selection=site
	hud.category=10 if site in SeaRoutes.RAIDS else 0
	voyage.begin(not endless.active,direct_mode or toll!=null)
	crew.begin_attempt()
	if toll:passage.begin(grand_records,id,high_tide,grand_best(id,true))
	else:passage.begin(direct_records if voyage.direct else profile.passage_records, id, high_tide, tide_record(id).best_ms)
	cooldowns.fill(0.);enter_room()
	if endless.active:endless.on_entry(self)
func enter_room():
	var r=route().rooms.back() if voyage.active else room()
	var bell_crypt = site == 0 and r.get("name","") == "The Bell Diver"
	var glasswater_vault = site == 1 and r.get("name","") == "Velis, Unblinking"
	var wyrm_landing = site == 2 and r.get("name","") == "Harrow of the Stair"
	var choir_court: bool = site == 3 and r.get("name","") == "Ithren of the Choir"
	var mourner_room: bool = site == 6 and r.get("name","") == "Mourner in Pearl"
	var stage_asset: String = MAPS[int(r.map)]
	if bell_crypt:stage_asset="bellcrypt"
	elif glasswater_vault:stage_asset="glassvault"
	elif wyrm_landing:stage_asset="wyrm_landing"
	elif site==17:stage_asset="sanctum"
	var party_looks := PackedInt32Array()
	var party_models := PackedStringArray()
	var party_size:int=40 if toll else endless.group_size if endless.active else 20 if site in SeaRoutes.RAIDS else 5
	for i in party_size:
		var look:int=profile.look if i==0 else (i-1 if party_size>=20 else 3+site+i-1)%LOOKS.size()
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
	if voyage.active:
		player.position.x+=voyage.center()
		world.initialized=false
	if site in [4,14]:preload("res://code/lunar_court.gd").new().install(self)
	if site == 6:
		world.light_ossuary()
		ossuary_fossil = LeviathanFossil.new()
		ossuary_fossil.chamber_index = 2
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
	for i in party_size-1:
		var spawn:=player.position+Vector3((i%2*2-1)*1.6,0,(i/2)*1.8-1)
		if i>=4:
			spawn=GrandToll.station(i) if toll else Vector3(voyage.center()-8.22-(i-4)%4*1.52,0,-2.14+(i-4)/4*1.94)
		var tag:String=GrandToll.CREW[i-19] if i>=19 else Schools.RAID_NAMES[i] if party_size>=20 else CREW_NAMES[(3+site+i)%12]
		var a=actor(party_models[i+1],bound(spawn),tag)
		a.look = party_looks[i+1]
		a.fallen_pose = false
		a.slot=i
		a.role="Mender" if i in Schools.MENDERS else (ROLES[i] if i<4 else ["Evoker","Invoker","Seer"][i%3])
		Balance.equip(a,370. if i==0 else 240.)
		if i>=4:
			a.node.scale=Vector3.ONE*.86
			a.wait+=.09*((i-4)%15)
		companions.append(a)
	schools.assign_roles()
	meter.begin(false)
	if voyage.active:voyage.enter(self,enemy_models)
	else:spawn_pack(r,enemy_models)
	aim_last=player.position.direction_to(enemies[0].node.position)
	face(player,aim_last)
	for ally in companions:face(ally.node,enemies[0].node.position-ally.node.position)
	preload("res://code/expedition_depth.gd").new().install(self)
	if site==1:preload("res://code/vault_lunarium.gd").new().install(self)
	preload("res://code/tidecourt.gd").new().install(self)
	world.frame_stage(world.stage)
	world.face_view(aim_last)
	world.follow(player.position,0.,false)
	hud.refresh(0.)

func clear_pack():
	if schools.trees.has(4):schools.ward=0.
	schools.trees.clear()
	powers.next_wave()
	selected_enemy={}
	focus_order.clear()
	mending.reset(self)
	cancel_revive()
	target_plate.refresh()
	FallingStar.cancel_flights(self)
	AurelFlight.stop(self,true)
	chain_casts.clear()
	starfall_result.clear()
	bolts.clear()
	hazards.clear()
	magic.clear()
	for foe in enemies:
		if foe.has("pressure"):foe.pressure.release()
		if is_instance_valid(foe.shatter_sigil):release_shatter_sigil(foe)
		foe.node.queue_free()
	enemies.clear()
	pick_shapes.clear()

const BossSummons=preload("res://code/boss_summons.gd")
func spawn_pack(r:Dictionary,enemy_models:PackedStringArray,arrivals:Array[Vector3]=[],prepared:Array[Node3D]=[]):
	var summoned:=not arrivals.is_empty()
	if not summoned and not (endless.active and endless.overlap):
		threat.reset()
		crew.reset(self)
	var mourner_room:bool=site==6 and r.get("name","")=="Mourner in Pearl"
	var choir_court:bool=site==3 and r.get("name","")=="Ithren of the Choir"
	var wyrm_landing:bool=site==2 and r.get("name","")=="Harrow of the Stair"
	for i in r.roster.length():
		var kind=r.roster.substr(i,1);var is_boss=i==0 and r.get("name","")!=""
		var tag=r.get("name","") if is_boss else {"C":"Reef Warden","J":"Veil Medusa","S":"Brine Serpent","W":"Ivory Wyrm","D":"Obsidian Drake"}[kind]
		var asset: String = enemy_models[i]
		var pos:=endless.spawn(i,enemy_models.size()) if endless.active else Instances.spawn(site,i,enemy_models.size())
		if summoned:
			pos=arrivals[i]
			tag="Bound "+tag
		elif voyage.active and voyage.leg<2:pos=voyage.spawn_point(i)
		var a=actor(asset,pos,tag,prepared[i] if i<prepared.size() else null)
		if is_boss and asset.begins_with("beast"):
			preload("res://code/deep_skin.gd").fit(a.figure,asset,site)
		face(a.node,player.position-a.node.position)
		a.node.scale=Vector3.ONE*(1.55 if is_boss and asset.begins_with("beast") else 1.0)
		# Keep the encounter at its original pivot. Fit accessories and
		# compute the target bounds under the same uniform scale.
		if is_boss:
			var size_factor:=1.50
			match site:
				0, 1: size_factor=1.65
				14: size_factor=1.40
				6, 7, 13: size_factor=1.80
			a.node.scale*=size_factor
		if mourner_room and is_boss and kind == "C":
			# The baked Thorax pivot also drives the original shell (Joint47).
			var thorax: Node3D = a.figure.get_node("Joint0/Joint1/Joint2")
			thorax.add_child(preload("res://code/mourner_mantle.gd").new())
			a.crusher = preload("res://code/mourner_crusher.gd").install(a.figure)
		if site == 6 and kind == "C" and not is_boss:
			preload("res://code/ossuary_warden.gd").fit(a.figure,i)
		if is_boss:preload("res://code/boss_mantle.gd").fit(a.figure,asset,site)
		a.pick_meshes=a.figure.find_children("*","MeshInstance3D",true,false)
		a.plate_height=0.0
		for part:MeshInstance3D in a.pick_meshes:
			if not targetable_mesh(part):continue
			var bounds:AABB=part.global_transform*part.get_aabb()
			a.plate_height=maxf(a.plate_height,bounds.end.y-a.node.global_position.y)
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
		a.boss=is_boss;a.kind=kind;a.phase=0;a.cycle=0;a.mark=0.;a.frozen=0.
		if is_boss and site==14:a.eclipse=preload("res://code/lunar_eclipse.gd").new()
		a.wait=.9 if is_boss else 1.12+.78*i
		if summoned:
			a.reinforcement=true
			a.wait=.6+.58*i
		if is_boss and voyage.active and voyage.leg==2:
			a.summons=BossSummons.new()
			if not toll:briar=Blackbriar.new()
		if mourner_room and is_boss and kind == "C":
			a.mourner = true
			a.mourner_stagger_until = 0.
			a.wait = MournerEncounter.OPENING
		var base_rating:float=(3900. if site==17 else 1950. if site in SeaRoutes.RAIDS else 935.) if is_boss else (205. if site in SeaRoutes.RAIDS else 157.)
		if is_boss and SeaRoutes.HEART.has(site):base_rating=SeaRoutes.HEART[site]
		if a.bell_diver: base_rating = BELL_DIVER_HEALTH
		if a.ithren:
			base_rating = ITHREN_HEALTH
			a.answered_chords = 0
			a.last_chord_gain = {"mana":0., "charge":0.}
		if toll:base_rating*=GrandToll.HULL if is_boss else GrandToll.RETINUE
		if summoned:
			Balance.equip(a,133.*GrandToll.RETINUE if toll else 133. if site in SeaRoutes.RAIDS else 104.)
		elif endless.active:
			endless.fit(self,a,i)
		else:
			Balance.equip(a,base_rating*Balance.BOSS_DURABILITY if is_boss else base_rating)
		if not is_boss:
			preload("res://code/enemy_identity.gd").dress(a,site,endless.wave+2 if endless.active else voyage.leg if voyage.active else 2,enemies.size())
		enemies.append(a)
		if is_boss:
			preload("res://code/gloaming.gd").dress(a.figure,preload("res://code/gloaming.gd").BEAST)
			a.pressure=preload("res://code/boss_pressure.gd").new()
			a.pressure.bind(self,a,site)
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
	if not town and voyage.active:return voyage.limit(point)
	if not town:return preload("res://code/tidecourt.gd").limit(point)
	if town and gates.away():return gates.confine(point)
	if town and point.x>College.WEST:
		# From the harbor, crossing requires a click on the causeway or
		# court. A distant ray over open sea still stops at the quay.
		var shore:=Airspace.project(point,false)
		var over_land:=shore.distance_squared_to(Vector3(point.x,0.,point.z))<.1225
		if over_land or player.position.x>College.WEST:return shore
	# Near the horizon a valid ground ray can land kilometers away.
	# Evaluate the sloped edges at the reachable end of the pier.
	var x := clampf(point.x,-14.5,14.4)
	var zmin := -3.64+absf(x)*.13 if town else -5.57+absf(x)*.12
	var zmax := 7.39 if town else 7.27-absf(x)*.045
	return Vector3(x,0,clampf(point.z,zmin,zmax))
func move_actor(a,goal,speed,dt):
	var old:Vector3=a.node.position
	if town:
		# Residents anticipate the player and leave room for a passing mount.
		var guide:Vector3=old.direction_to(goal)
		var offset:Vector3=player.position-old
		var proximity:=1.52 if riding or a.mount>=0 else 1.03
		if absf(offset.y)<1.9 and offset.length()<proximity*1.7 and offset.dot(guide)>.0:
			var side:=Vector3(-guide.z,.0,guide.x)
			if side.dot(offset)>.0:side=-side
			goal=old+(guide+side*(1.-smoothstep(proximity,1.7*proximity,offset.length()))*1.5).normalized()*old.distance_to(goal)
			speed*=smoothstep(.42*proximity,proximity,offset.length())
		var pace:float=move_toward(a.get("pace",0.),minf(speed,sqrt(old.distance_to(goal)*3.2)),dt*2.35)
		a.pace=pace
		speed=pace
	if not town and voyage.active:
		a.node.position=voyage.step(old,old.move_toward(voyage.path(old,goal),speed*dt))
	else:a.node.position=bound(old.move_toward(goal,speed*dt))
	var d:Vector3=a.node.position-old
	if a.has("steed"):
		var walking:=d.length()>.002
		if walking:a.node.rotation.y=rotate_toward(a.node.rotation.y,atan2(d.x,d.z),dt*3.1)
		animate(a.steed,"walk" if walking else "idle")
		a.steed.get_node("Animator").speed_scale=.58 if walking else 1.
		a.rider_pose.motion(.16 if walking else 0.,0.)
		return
	if town or a.has("slot"):
		if d.length_squared()>.000001:a.node.rotation.y=rotate_toward(a.node.rotation.y,atan2(d.x,d.z),dt*(5.2 if town else 10.))
		Stride.track(a.figure,d,dt)
		return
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

# A refitted creature can keep hidden meshes on its animated rig.
func targetable_mesh(part:MeshInstance3D)->bool:
	return (is_instance_valid(part) and part.mesh != null and part.is_visible_in_tree()
		and part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

# Both buttons use the same nearest visible triangles, including the moving
# robes. The gameplay rigs do not have physics collision bodies.
func _mesh_depth(parts:Array,origin:Vector3,direction:Vector3,best:float)->float:
	for part:MeshInstance3D in parts:
		if not targetable_mesh(part):continue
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
		if distance<best:best=distance
	return best

func pick_patient(screen:Vector2)->int:
	if town or run_finished or hp<=0. or profile.school!=Schools.HEALER or arena.state!="" or hud.page!="":return -2
	var origin:Vector3=world.camera.project_ray_origin(screen)
	var direction:Vector3=world.camera.project_ray_normal(screen)
	var nearest:=-2
	var best:=INF
	for index in range(-1,companions.size()):
		if index>=0 and companions[index].hp<=0.:continue
		var figure:Node3D=player.get_node_or_null("Figure") if index<0 else companions[index].figure
		if not is_instance_valid(figure) or not figure.is_visible_in_tree():continue
		# Coarse test first. Detailed hits still use the posed mesh, so an
		# empty pixel between a staff and a sleeve stays a movement click.
		var mid:=figure.global_position+Vector3.UP*.95
		if (mid-origin).cross(direction).length_squared()>6.25:continue
		var depth:=_mesh_depth(figure.find_children("*","MeshInstance3D",true,false),origin,direction,best)
		if depth<best:
			nearest=index
			best=depth
	if nearest>=-1:
		for foe in enemies:
			if foe.hp>0. and _mesh_depth(foe.pick_meshes,origin,direction,best)<best:return -2
	return nearest

func pick_enemy(screen:Vector2)->Dictionary:
	var origin:Vector3=world.camera.project_ray_origin(screen)
	var direction:Vector3=world.camera.project_ray_normal(screen)
	var closest={}
	var best=INF
	for e in enemies:
		if e.hp<=0:continue
		var depth:=_mesh_depth(e.pick_meshes,origin,direction,best)
		if depth<best:best=depth;closest=e
	return closest

func flight_key(event:InputEvent) -> bool:
	if not town or not riding or not event is InputEventKey:return false
	if hud.page!="" or arena.state!="" or arena.choosing:
		mount_motion.release_controls()
		return false
	var owned:=mount_motion.altitude_key(event)
	if owned and event.pressed and not event.echo:harbor_pad.hold_flight()
	return owned

func movement_hit(screen:Vector2):
	if town and gates.on_stairs():return gates.stair.hit(world.camera,screen)
	if not town or not riding or player.position.y<=0.:return world.ground_point(screen)
	var lens:Camera3D=world.camera
	return Plane(Vector3.UP,player.position.y).intersects_ray(lens.project_ray_origin(screen),lens.project_ray_normal(screen))

func _input(event):
	if nacre_choice.active:return
	if event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and not arena.choosing and arena.state!="lobby" and (event.keycode==KEY_F9 or event.physical_keycode==KEY_F9):
		if nacre_choice.open():get_viewport().set_input_as_handled()
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:harbor_pad.using_pad=false
	if (event is InputEventJoypadMotion or event is InputEventJoypadButton) and harbor_pad.handle(self,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.pressed and (event.physical_keycode==KEY_SPACE or event.keycode==KEY_SPACE):
		leap.release(town and (hud.page!="" or gates.pending>=0))
	if town and gates.pending>=0 and (event is InputEventMouseButton or event is InputEventScreenTouch or (event is InputEventKey and event.pressed)):
		world.view.release()
		if event is InputEventKey and not event.echo and event.physical_keycode==KEY_ESCAPE:gates.cancel(self)
		get_viewport().set_input_as_handled()
		return
	# In town and PvE, give real controls first refusal on a left press.
	# Only a world press can arm an orbit or a point-to-walk order.
	var gui_first:bool=arena.state=="" and event is InputEventMouseButton and event.pressed and (event.button_index==MOUSE_BUTTON_LEFT or world.view.flight_press(self,event))
	if (world.mmo or world.view.flight_event(event)) and not gui_first and world.view.handle(self,event):
		get_viewport().set_input_as_handled()
		return
	if flight_key(event):
		get_viewport().set_input_as_handled()
		return
	if not riding and arena.state=="" and not arena.choosing and hud.page=="" and not ending_session and (town or not run_finished) and hp>0. and event is InputEventKey and event.pressed and (event.physical_keycode==KEY_SPACE or event.keycode==KEY_SPACE):
		if not event.echo:
			cancel_revive()
			if town:leap.hub.press(leap)
			elif cooldowns[6]>0.:leap.press(cooldowns[6])
			else:cast(6)
		get_viewport().set_input_as_handled()
		return
	if town and hud.page in ["","finder"] and event is InputEventKey and event.pressed and not event.echo and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
		var shortcut = event.physical_keycode if event.physical_keycode else event.keycode
		if shortcut==KEY_TAB and hud.page=="" and arena.state=="" and not arena.choosing and not event.shift_pressed:
			hud.harbor_dock.toggle_commands()
			get_viewport().set_input_as_handled()
			return
		if free_flight and hud.page=="" and arena.state=="" and not arena.choosing and shortcut in [KEY_F7,KEY_F8]:
			world.view.release()
			var step := -1 if event.shift_pressed else 1
			if shortcut==KEY_F7:
				profile.mount=posmod(profile.mount+step,MOUNTS.size())
			else:
				profile.transmog.mount=posmod(profile.transmog.mount+step,Transmog.STYLES.size())
			riding=true
			rebuild_player()
			hud.toast("%s   ·   %s"%[MOUNTS[profile.mount],Transmog.STYLES[profile.transmog.mount]],2.)
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and shortcut in [KEY_P,KEY_F]:
			if shortcut==KEY_P:hud.open("portals")
			else:gates.interact(self)
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and arena.state=="" and shortcut==KEY_N:
			arena.battleground()
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and arena.state=="" and shortcut==KEY_U:
			hud.open("orders")
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and shortcut==KEY_X:
			preload("res://code/harbor_pipe.gd").toggle(self)
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and shortcut==KEY_L:
			visit_college(event.shift_pressed)
			get_viewport().set_input_as_handled()
			return
		if shortcut==KEY_Y and arena.state=="" and not arena.choosing:
			endless.start(self,20 if event.shift_pressed else 5)
			get_viewport().set_input_as_handled()
			return
		if shortcut==KEY_O:
			if event.shift_pressed:quick_arena(222)
			else:arena_lobby()
			get_viewport().set_input_as_handled()
			return
		if shortcut==KEY_K:
			quick_arena(3 if event.shift_pressed else 2)
			get_viewport().set_input_as_handled()
			return
		if hud.page=="" and shortcut in [KEY_Q,KEY_E] and (not world.mmo or event.shift_pressed):
			quick_instance(shortcut==KEY_E)
			get_viewport().set_input_as_handled()
			return
	if town and hud.page in ["portals","time_guide","library","orrery"] and event is InputEventKey and event.pressed and not event.echo:
		var book_key=event.physical_keycode if event.physical_keycode else event.keycode
		if book_key==KEY_ESCAPE or (book_key==KEY_P and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed):
			if book_key==KEY_P and hud.page!="portals":hud.open("portals")
			else:hud.close()
			get_viewport().set_input_as_handled()
			return
	if arena.handle(event):
		get_viewport().set_input_as_handled()
		return
	# Drink even when pointing at a party frame. H and the belt use this
	# same cast path, including the shared cooldown, stock and health cap.
	if event is InputEventMouseButton and event.pressed and not town and hud.page=="" and not ending_session:
		if TonicBinding.matches(event.button_index,profile.tonic_button):
			cast(7)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouse:
		spell_pointer = event.position
	# GUI controls can consume the release after a menu opens during a rescue.
	if revive_held and event is InputEventKey and event.physical_keycode == KEY_F and not event.pressed:
		set_revive_held(false)
	# Escape must close the preview even while a tooltip or the Apply
	# button that just disabled itself still owns GUI focus.
	if hud.page in ["transmog","mount_style","orders"] and event is InputEventKey and event.physical_keycode==KEY_ESCAPE and event.pressed and not event.echo:
		hud.close()
		get_viewport().set_input_as_handled()
		return
	# Capture Tab before the GUI focus navigator, but let menus use it normally.
	if town or hud.page!="" or run_finished:return
	if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_TAB or event.keycode==KEY_TAB):
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
		if hp<=0.:crew.cycle_watch(self,-1 if event.shift_pressed else 1)
		else:cycle_target(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()

func toggle_rally() -> void:
	if town or run_finished or hp<=0 or hud.page!="":return
	if rally.mode!="":
		rally.clear()
	elif companions.any(func(ally):return ally.hp>0):
		auto_attack=false
		rally.begin(self)

func request_mend(slot: int) -> bool:
	if profile.school==Schools.HEALER:
		if town or run_finished or hp<=0. or hud.page!="" or slot< -1 or slot>=companions.size():return false
		if slot>=0 and companions[slot].hp<=0.:return false
		heal_slot=-2 if slot==heal_slot else slot
		return true
	return mending.request(self,slot)

func toggle_focus_order() -> void:
	focus_order.issue(self)

func sync_focus_standard() -> void:
	focus_standard.track(focus_order.target,focus_order.remaining,FocusOrder.DURATION)

func _unhandled_input(event):
	if nacre_choice.active:return
	if arena.state=="" and event is InputEventMouseButton and event.pressed and ((world.mmo and event.button_index==MOUSE_BUTTON_LEFT) or world.view.flight_press(self,event)):
		if world.view.handle(self,event):
			get_viewport().set_input_as_handled()
			return
	_world_action(event)

func _world_action(event):
	if arena.state!="" or arena.choosing:return
	if town and gates.pending>=0:return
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
		if key in [KEY_I,KEY_J] and hud.page in ["finder","equipment"] and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
			var selected:="finder" if key==KEY_I else "equipment"
			if hud.page==selected:
				if not town:hud.close_journal()
				else:hud.close()
			elif town:hud.open(selected)
			get_viewport().set_input_as_handled()
			return
		if key==KEY_I and hud.page=="result":
			if not endless.active:hud.open_result_journal()
			return
		if key==KEY_N and hud.page=="result":
			chain_expedition()
			return
		if key==KEY_R and hud.page=="result":
			if endless.active:endless.start(self,endless.group_size)
			else:join(site,high_tide,toll!=null)
			return
		if hud.page!="":return
		if not town and hp>0. and not run_finished and key>=KEY_F1 and key<=KEY_F6 and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
			var path:int=key-KEY_F1
			if not schools.choose(Schools.HEALER,path):
				hud.toast("Could not save your choice",2.)
				get_viewport().set_input_as_handled()
				return
			hud.toast(("Classic Healer" if path==0 else schools.paths.TITLES[path])+"    ·    4   "+schools.book(Schools.HEALER)[3].title,1.7)
			get_viewport().set_input_as_handled()
			return
		if key==KEY_F11:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not town and hp<=0.:return
		elif key==KEY_G:toggle_rally()
		elif key==KEY_V:toggle_focus_order()
		elif key==KEY_I and town:hud.open("finder")
		elif key==KEY_J and town:hud.open("equipment")
		elif key==KEY_C and town:hud.open("wizard")
		elif key==KEY_B and town:hud.open("stable")
		elif key==KEY_M and town:toggle_mount()
		elif basic:
			if key not in primary_keys:primary_keys.append(key)
			held_basic=true;cast(1)
		elif key>=KEY_2 and key<=KEY_5:cast(key-KEY_1+1)
		elif key>=KEY_KP_2 and key<=KEY_KP_5:cast(key-KEY_KP_1+1)
		elif key in [KEY_6,KEY_KP_6] and not town:cast(6)
		elif key==KEY_H:cast(7)
	elif event is InputEventMouseMotion and rally.mode=="preview" and hud.page=="":
		rally.preview(self,event.position)
	elif event is InputEventMouseButton:
		if hud.page!="" or not event.pressed:return
		if rally.mode=="preview" and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				rally.clear()
			elif rally.place(self,event.position):
				sound("rally_standard",true)
			get_viewport().set_input_as_handled()
			return
		if not world.mmo and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			world.distance=clampf(world.distance+(-1.3 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.3),5. if town else 12.8,25.)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if not town and hp<=0.:return
			if not town:
				var ordered: Dictionary = target_plate.ordered_target_at(event.position)
				if not ordered.is_empty():
					auto_attack=false
					selected_enemy=ordered
					get_viewport().set_input_as_handled()
					return
				if profile.school==Schools.HEALER and not run_finished and hp>0.:
					var patient:int=event.get_meta(&"patient") if event.has_meta(&"patient") else pick_patient(event.position)
					if patient>=-1:
						request_mend(patient)
						get_viewport().set_input_as_handled()
						return
			# A short MMO click has no movement or attack-cancel side effect.
			# Explicit rally placement, target plates and GUI controls run first.
			if world.mmo:return
			auto_attack=false
			var hit=movement_hit(event.position)
			if hit!=null:
				walk_target=travel_target(hit)
				if town and riding:walk_target.y=player.position.y
				step_mark.indicate(walk_target, player.position)
				if player.position.distance_to(walk_target) >= .13:
					cancel_revive()
		elif event.button_index==MOUSE_BUTTON_RIGHT:
			if town:
				inspected=pick_traveler(event.position)
				if not inspected.is_empty():hud.open("inspect")
			elif hp>0 and not run_finished:
				var target: Dictionary = hud.fight_hud.boss_at(event.position)
				if target.is_empty():target=target_plate.ordered_target_at(event.position)
				var plate = target_plate.face
				if target.is_empty() and plate.is_visible_in_tree() and plate.panel_rect.has_point(event.position) and is_same(plate.target,selected_enemy):
					target=selected_enemy
				if target.is_empty():target=pick_enemy(event.position)
				selected_enemy=target
				auto_attack=valid_lock()
				if auto_attack:cast(1)

func valid_lock() -> bool:
	return not selected_enemy.is_empty() and selected_enemy.hp>0 and is_instance_valid(selected_enemy.node) and enemies.has(selected_enemy)

func pick_traveler(screen:Vector2) -> Dictionary:
	var best := INF
	var found := {}
	var camera: Camera3D = world.camera
	for a in travelers:
		if not is_instance_valid(a.node) or not a.node.is_visible_in_tree():continue
		var foot: Vector3 = a.node.global_position
		if camera.is_position_behind(foot):continue
		var bottom := camera.unproject_position(foot)
		var top := camera.unproject_position(foot+Vector3.UP*(3.1 if a.mount>=0 else 2.1))
		var width := maxf(15.,bottom.distance_to(top)*(.37 if a.mount>=0 else .30))
		var distance := screen.distance_to(Geometry2D.get_closest_point_to_segment(screen,bottom,top))
		if distance<=width and distance<best:
			best=distance
			found=a
	return found

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_IN:harbor_pad.focus(true)
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		end_session()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		harbor_pad.focus(false)
		leap.release(true)
		world.view.release()
		mount_motion.release_controls()
		if is_instance_valid(arena):arena.release_keys()
		spell_pointer = Vector2.INF
		if rally.mode=="preview":rally.clear()
		set_revive_held(false)
		held_basic=false;primary_keys.clear();auto_attack=false
func _physics_process(dt):
	if not is_instance_valid(player):return
	if not harbor_pad.active(self) and not harbor_pad.fighting(self):harbor_pad.suspend()
	if arena.state!="":
		arena.tick(dt)
		meter.advance(arena.ROUND-arena.time_left)
		return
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
	if hp>0. and crew.observed>=0:crew.observed=-1
	hud.refresh(dt)
	if hud.page!="":
		if journey.live>=3:journey.dial.hide()
		meter.hide()
		leap.release(true)
		world.view.release()
		mount_motion.release_controls()
		cancel_revive()
		primary_keys.clear();held_basic=false;auto_attack=false;return
	if town and gates.crossing(self,dt):return
	if profile.nacrewing and not town:nacre_spells.tick_pve(self,dt)
	if town and gates.on_stairs():gates.stair.tick(self,dt)
	if heal_slot>=0 and (heal_slot>=companions.size() or companions[heal_slot].hp<=0.):heal_slot=-2
	if not town and hp<=0. and not run_finished:
		clock+=dt
		run_clock+=dt
		magic.advance(dt)
		meter.advance(run_clock)
		powers.advance(self,0.)
		if crew.observed>=0:world.follow(companions[crew.observed].node.position,dt,false)
		if is_instance_valid(mourner_pearl):mourner_pearl.advance(dt)
		for i in range(1,cooldowns.size()):cooldowns[i]=maxf(0.,cooldowns[i]-dt)
		fight(dt)
		return
	var still:bool=town and gates.timeless()
	if not still:
		clock+=dt
		magic.advance(dt)
	if is_instance_valid(mourner_pearl) and hp > 0. and not run_finished:
		mourner_pearl.advance(dt)
	if not still:
		for i in range(1,cooldowns.size()):cooldowns[i]=maxf(0,cooldowns[i]-dt)
		invulnerable=maxf(0,invulnerable-dt);cast_time=maxf(0,cast_time-dt)
	var direction=Vector3(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),0,int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var sideways:bool=world.mmo and world.view.strafing()
	var pace:=1.
	var stick:=harbor_pad.steer(self,dt)
	if sideways:
		direction.x=world.view.strafe_axis()
		walk_target=null
	elif direction.is_zero_approx() and not stick.is_zero_approx():
		pace=stick.length()
		direction=Vector3(stick.x,0.,stick.y)
		if walk_target!=null:step_mark.clear()
	if direction.length_squared()>0:
		direction=world.view_direction(direction)
		walk_target=null
	elif walk_target!=null and not riding:
		if player.position.distance_to(walk_target)<.13:walk_target=null
		else:direction=player.position.direction_to(travel_aim(walk_target))
	var foot_origin:Vector3=player.position
	if riding and town:
		mount_motion.advance(self,direction,dt,pace,harbor_pad.lift())
		if not gates.away() and player.position.y>=3. and player.position.slide(Vector3.UP).distance_to(Airspace.LAKE)<3. and not profile.discoveries.has("lake"):
			hud.toast("First flight over Stillwater Lake"+season.discover("lake",75),3.)
	elif town and leap.hub.advance(self,dt,direction,sideways):
		pass # Hub motion handled above, without using the combat dodge timer.
	elif dodge_time>0:
		cancel_revive()
		dodge_time-=dt;player.position=walk_step(player.position+aim_last*20*dt)
	elif direction.length_squared()>0:
		cancel_revive()
		var before_step: Vector3 = player.global_position
		var travel:Vector3=direction.normalized()
		if not sideways:
			aim_last=travel
			face(player,aim_last)
		var run_speed:=5.48 if journey.active(4) else 4.65
		if nacre_spells.flying:run_speed*=1.22
		if not town and season.wearing(1):run_speed*=1.05
		player.position=walk_step(player.position+travel*run_speed*pace*dt)
		if is_instance_valid(ossuary_fossil) and hp > 0. and not run_finished:
			ossuary_fossil.walk_contact(before_step, player.global_position)
	if town and gates.on_stairs():gates.stair.contact(player.position)
	if not riding and cast_time<=0 and revive_ally.is_empty():
		Stride.track(player.get_node("Figure"),player.position-foot_origin,dt,true,gates.stair.flight if town and gates.on_stairs() else null)
	if not riding:
		if hp<=0. or (not town and run_finished):leap.reset()
		else:leap.tick(player,dt)
	var focus_offset := Vector3.ZERO
	if selected_enemy.get("vaelora",false):
		var to_dragon: Vector3 = selected_enemy.node.position-player.position
		focus_offset = (to_dragon*.32).limit_length(2.4)
	elif valid_lock():
		# Ease toward a distant lock, especially at the closest combat zoom.
		var reach:Vector3=selected_enemy.node.position-player.position
		focus_offset=reach.normalized()*clampf((reach.length()-4.5)*.49,0.,2.05)
	world.follow(player.position,dt,town,focus_offset)
	if not town:rally.update(self,dt)
	if town:
		if still:return
		social_magic.advance(self,dt)
		if gates.away():
			journey.tick()
			if gates.wing==0:gates.crowd.advance_away(self,dt)
			return
		gates.landmark(self)
		gates.crowd.advance(self,dt)
		world.first_light.advance(dt,player.position)
		crossroads.advance(dt)
		for a in travelers:
			if a.get("social",false):continue
			a.wait-=dt
			if a.wait<=0:a.goal=bound(a.home+Vector3(rng.randf_range(-2.2,2.2),0,rng.randf_range(-1.4,1.4)));a.wait=rng.randf_range(3.,8.)
			move_actor(a,a.goal,.78,dt)
		return
	if run_finished:return
	mana=minf(100,mana+8.5*dt)
	run_clock+=dt
	meter.advance(run_clock)
	schools.tick()
	powers.advance(self,foot_origin.distance_to(player.position))
	if auto_attack and not valid_lock():selected_enemy={};auto_attack=false
	if held_basic or auto_attack or harbor_pad.repeating:cast(1)
	fight(dt)

func spell_target(slot: int, locked: Dictionary) -> Dictionary:
	if slot==1 and profile.school==Schools.HEALER:return {}
	if not locked.is_empty() and locked.hp > 0. and is_instance_valid(locked.node) and enemies.has(locked):
		return locked
	if slot != 5 and not held_basic and not harbor_pad.repeating:
		var cursor = world.ground_point(get_viewport().get_mouse_position())
		if cursor != null:
			var under_cursor: Dictionary = nearest(cursor, enemies, 3.8)
			if not under_cursor.is_empty():return under_cursor
	return nearest(player.position, enemies)

func starfall_reading() -> Dictionary:
	return FallingStar.reading(self)

func spell_blocker(slot: int, preview_layout := false) -> String:
	if town:return social_magic.blocker(self,slot)
	if hud.page != "" and not (preview_layout and hud.page == "layout"): return "Paused"
	if hp <= 0.: return "Wizard is down"
	if cooldowns[slot] > 0.: return "Ready in %.1f s" % (ceilf(cooldowns[slot]*10.)/10.)
	if dodge_time > 0.: return "Mist Step in progress"
	var cost:float=schools.book(profile.school)[slot-1].cost if slot>=1 and slot<=5 else SPELL_COSTS[slot]
	var missing := ceili(cost - mana)
	if missing > 0: return "Need %d more mana" % missing
	var support_spell:bool=(profile.school==Schools.HEALER and slot in [1,2,3,4,5]) or (slot==4 and (profile.school in [1,4] or schools.aspect_for(profile.school)==2))
	if slot <= 5 and not support_spell and selected_enemy.is_empty() and not enemies.any(func(enemy): return enemy.hp > 0.):
		return "No living target"
	if slot==1 and profile.school==Schools.HEALER and schools.patient(heal_slot)< -1:return "No wounds to heal"
	if slot == 5 and charge < 100.: return "Charging"
	if slot == 7:
		if potions <= 0: return "No tonics left"
		if hp >= armour: return "Health is full"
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
	if town and gates.timeless():
		hud.toast("Time stands still here. Press %s to study."%key_label(KEY_F),1.5)
		return
	if town and slot>=1 and slot<=5:
		if profile.nacrewing and social_magic.blocker(self,slot)=="":nacre_body.cast(slot)
		social_magic.cast(self,slot,from_belt)
		return
	if town or run_finished or hud.page!="" or hp<=0 or slot<1 or slot>7 or cooldowns[slot]>0 or dodge_time>0:return
	if slot<=5 and profile.nacrewing:
		nacre_spells.pve(self,slot)
		return
	if slot<=5 and (profile.school!=Schools.ARCANE or schools.aspect_for(profile.school)>0):
		var intended:Dictionary=spell_target(slot,selected_enemy)
		if schools.cast(slot):orders.cast(self,slot,intended)
		return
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
	if slot==7 and (potions<=0 or hp>=armour):return
	cancel_revive()
	mana-=SPELL_COSTS[slot]
	cooldowns[slot]=SPELL_COOLDOWNS[slot]
	if slot<=5:
		face(player,target_pos-player.position);animate(player.get_node("Figure"),"cast");cast_time=.53
	var start:Vector3=player.position+Vector3.UP*(1.48+leap.height)
	if slot<=5:
		spell_sound(3,slot)
		preload("res://code/tidecall.gd").arcane(self,slot,start,target_pos)
	match slot:
		1:
			var bonus: float = watchfire.take_charge()
			var spark: Node3D
			if bonus > 0.:
				spark = magic.cinder_projectile()
				sound("cinderbolt",true)
			else:
				spark = magic.starbolt_projectile()
			spark.position = start
			aim_projectile(spark,target_pos + Vector3.UP * .77)
			bolts.append({"body":spark,"target":target_enemy,"pos":start,"last":target_pos+Vector3.UP*.77,"time":1.5,"bonus":bonus})
		2:
			magic.frost(target_pos)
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
			var chain := {"seen":[], "limit":chain_target_limit(), "wait":CHAIN_JUMP_DELAY}
			chain_hit(chain, target_enemy, start)
			chain_casts.append(chain)
		5:
			charge=0.;hud.toast("Dragonsong   ·   Aurel answers",1.8)
			dragon_pass = AurelFlight.launch(self, target_pos, target_enemy if from_belt else selected_enemy)
		6:
			schools.after_step()
			invulnerable=maxf(invulnerable,.52);dodge_time=.17
			if walk_target!=null:aim_last=player.position.direction_to(walk_target)
			face(player,aim_last);walk_target=null
			leap.dash(aim_last*20.*dodge_time,dodge_time)
			magic.ring(player.position,.85,magic.palette.ice,.38);sound("step")
		7:
			hp=minf(armour,hp+160.*Balance.RESTORE);potions-=1;magic.ring(player.position,.7,Color("#87d3bd"),.4);sound("tonic")
	if slot<=6:powers.cast(self,slot,target_enemy)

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

func aim_projectile(projectile: Node3D, impact: Vector3) -> void:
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

func hit(enemy,n,personal:=true):
	if enemy.hp<=0:return
	var before:float=enemy.hp
	var multiplier:=season.power()*Balance.SPELL_POWER if personal else 1.
	# Resolve the boss bonus here so echoes, summons and empowered gear hit
	# once. Party AI, reflected mechanics and charge retain their old values.
	if personal and enemy.boss:multiplier*=Balance.BOSS_SPELL_POWER
	var crit:bool=personal and n>0. and orders.crit(profile)
	if crit:multiplier*=2.
	enemy.hp=maxf(0.,enemy.hp-n*Balance.DAMAGE*multiplier);charge=minf(100.,charge+n*.042)
	if personal:meter.record(0,enemy,before-enemy.hp,crit)
	if enemy.hp<=0:
		season.defeated()
		if endless.active:endless.earned+=season.last_gain
		hide_score_marks(enemy)
		if enemy.boss:
			if enemy.has("summons"):enemy.summons.dismiss(self)
			if toll:toll.advance(self,0.)
			if briar:briar.clear()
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

func encounter_force()->float:
	return ENEMY_FORCE*(GrandToll.STRENGTH if toll else endless.damage_scale())

func damage_player(amount: float) -> void:
	if nacre_spells.protected_ally({}):return
	if invulnerable > 0. or hp <= 0. or amount <= 0.:
		return
	amount=schools.mitigate(amount*Balance.DAMAGE*encounter_force())
	amount=powers.absorb(self,-1,amount)
	if amount<=0.:return
	hp = maxf(0., hp - amount)
	if hp == 0.:
		harbor_pad.suspend()
		auto_attack=false
		primary_keys.clear()
		held_basic=false
		walk_target=null
		selected_enemy={}
		step_mark.clear()
		dodge_time=0.
		leap.reset()
		rally.clear()
		cancel_revive()
		player.get_node("Figure/Animator").play("fallen",.1)
		focus_order.clear()
		mending.fallen(self,-1)
		if crew.self_revive(self,-1):return
		if voyage.active and companions.any(func(a):return a.hp>0.):
			hud.life_notice("Downed    ·    Your party is still fighting",2.4)
	invulnerable = .29
	cancel_revive()

func damage_companion(ally: Dictionary, amount: float) -> void:
	if nacre_spells.protected_ally(ally):return
	if ally.hp <= 0. or amount <= 0.:
		return
	if run_clock<crew.revived.get(ally.slot,0.):return
	amount=schools.mitigate(amount*Balance.DAMAGE*encounter_force(),true)
	amount=powers.absorb(self,ally.slot,amount)
	ally.hp = maxf(0., ally.hp - amount)
	if ally.hp == 0. and not crew.self_revive(self,ally.slot):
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
	if (cast_time > 0. and not auto_attack) or dodge_time > 0. or held_basic or harbor_pad.repeating:
		return
	revive_ally = revive_target()
	if revive_ally.is_empty():
		return
	# A launched bolt keeps flying. Only its follow-through animation
	# yields to the rescue, without consuming another key press.
	auto_attack=false
	cast_time=0.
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
		var present:=threat.player_present(self,e)
		if present:threat.reserve_player(self)
		var anchor: Vector3 = e.node.position
		var victim:Vector3=player.position if present else threat.frontline(self,e)
		if victim.distance_squared_to(anchor) >= FIRST_TOLL_RADIUS * FIRST_TOLL_RADIUS:
			anchor = victim
		start_toll(e, anchor, false)
		e.wait = FIRST_TOLL_TIME + RETURN_TOLL_TIME + 2.0
		return
	e.attack=EncounterScore.ATTACKS[kind].name
	var moon: StringName = e.eclipse.begin(e,kind) if e.has("eclipse") else &""
	var point:=threat.choose(self,e,kind)
	var direction:Vector3=e.node.position.direction_to(point)
	if direction.length_squared()<.1:direction=Vector3.FORWARD
	var radius=1.65 if kind=="breath" else 3.45 if kind=="bell" else 1.72 if kind=="tide" else GROUND_STRIKE_RADIUS
	if kind=="breath":point=e.node.position;face(e.node,direction);animate(e.figure,"breath")
	elif kind=="tide":
		var gap:Vector3=threat.frontline(self,e)
		var island:=voyage.center()
		var width:=13.8 if island<0. else 16.
		point=Vector3(island+clampf(gap.x-island,-width,width),0,-11.4)
	elif kind=="bell":point=e.node.position
	var duration=1.14 if kind=="breath" else 1.08 if kind=="tide" else .89
	if moon == &"reflect":duration=1.2
	var choir_note: bool = e.get("ithren", false) and site == 3 and chamber == route().rooms.size()-1 and ORGAN_PITCHES.has(code)
	if choir_note and is_instance_valid(tidal_organ):
		silence_organ()
		tidal_organ.voice(code, duration)
		organ_voice = sound("tidal_organ", true, ORGAN_PITCHES[code])
	var centers=[point]
	if kind=="choir":
		centers=threat.choir(self,e)
	if kind=="starburst" or kind=="shards":
		for i in [-1,1]:centers.append(point+Vector3(i*2.7,0,i*(.8 if kind=="starburst" else -.32)))
	if e.boss and site in SeaRoutes.DUNGEONS and site>=18:
		var pattern:=EncounterScore.signature(site,kind,point,direction,e.cycle)
		if not pattern.is_empty():
			centers=pattern
			duration=1.28
			radius=1.72
			e.attack=EncounterScore.atlas_name(site,kind)
	var field = null
	if kind=="choir" and (site in SeaRoutes.RAIDS or (endless.active and endless.group_size==20)):
		field = preload("res://code/choir_field.gd").new(magic, centers, radius, duration)
	var chord: Dictionary = {}
	if choir_note:
		chord = {"eligible":false, "all_clear":true, "remaining":centers.size()}
	for center in centers:
		var hazard={"kind":kind,"pos":center,"aim":direction,"r":radius,"left":duration,"max":duration,"e":e,"struck":[]}
		if moon != &"":hazard.moon=moon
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
		if field != null:
			hazard.score_mark = true
			hazard.choir_field = field
			hazard.marker = field.marker
		elif e.vaelora and kind=="breath":
			RimeEncounter.begin(e)
			stop_rime_inhale()
			rime_voice=sound("rime_inhale",true)
			hazard.rime_eligible=hp>0 and inside_breath(player.position,center,direction,radius)
			hazard.marker=magic.rime_lane(center,direction,radius,BREATH_BACK,BREATH_REACH,duration)
		else:
			hazard.score_mark=true
			hazard.marker=magic.boss_warning(center,direction,kind,radius,duration,BREATH_BACK,BREATH_REACH,voyage.center())
			if kind=="tide":hazard.island=voyage.center()
			if centers.size()>1:hazard.marker.join_disks(centers,radius)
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
		if h.has("choir_field"):
			h.choir_field.step(self, h.left)
			if h.left <= 0. and h.has("moon"):h.e.eclipse.release(self,h)
			if h.left <= 0.: hazards.remove_at(i)
			continue
		if h.has("score_mark") and is_instance_valid(h.marker):
			h.marker.set_cast(h.left, hp>0. and EncounterScore.covers(player.position,self,h))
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
					hit(h.e, TOLL_RECOIL_DAMAGE,false)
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
			if h.has("moon"):h.e.eclipse.gather(self,h)
			if h.has("rime_eligible"):
				stop_rime_inhale()
				var earned: bool=h.rime_eligible and hp>0 and not inside_breath(player.position,point,aim,r)
				RimeEncounter.release(h.e,self,earned)
		elif h.kind=="tide":
			var z := EncounterScore.tide_front_z(h)
			if is_instance_valid(h.marker):h.marker.position.z=z
			if EncounterScore.covers(player.position,self,h) and not h.struck.has(player):
				if leap.height>=.72:
					if not h.has("vaulted"):
						h.vaulted=true
						magic.ring(player.position,.68,Color("#5cdecb"),.28)
				else:
					damage_player(30)
					h.struck.append(player)
			for a in companions:
				if a.hp>0 and EncounterScore.covers(a.node.position,self,h) and not h.struck.has(a.node):
					damage_companion(a,22);h.struck.append(a.node)
			if h.left > -EncounterScore.TIDE_CROSSING:continue
		elif h.kind=="bell":
			hurt(point,32,EncounterScore.covers.bind(self,h))
			if is_instance_valid(h.marker):h.marker.receding=true
		else:
			hurt(point,28,EncounterScore.covers.bind(self,h))
			if is_instance_valid(h.marker) and h.marker.has_method("retreat"):h.marker.receding=true
			if h.has("mourner_pearl"):
				MournerEncounter.finish_surge(h)
				MournerEncounter.resolve(self, h)
		if h.has("chord"):resolve_chord_strike(h)
		if h.has("score_mark") and is_instance_valid(h.marker):
			if not h.marker.has_method("retreat") or not h.marker.receding:h.marker.hide()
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
	if charge_gain > 0.: parts.append(chord_amount(charge_gain) + " " + schools.book(profile.school)[4].title)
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
	if endless.advance(self,dt):return
	if voyage.advance(self,dt):return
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
			aim_projectile(b.body,b.last)
		if next.distance_to(b.last)<.13 or b.time<=0:
			if b.target.hp>0:
				magic.bolt_impact(b.last,b.body,bonus > 0.)
				hit(b.target,31. + bonus)
				mana=minf(100,mana+(5 if profile.focus==0 else 3))
			if is_instance_valid(b.body):b.body.visible=false
			bolts.remove_at(i)
	FallingStar.advance(self,dt)
	if not dragon_pass.is_empty():
		AurelFlight.advance(self, dt)
	if rally.mode!="held" and site==17 and not enemies.is_empty() and enemies[0].boss and enemies[0].hp>0:
		rally.prepare_dragon_slots(self,enemies[0])
	var rally_circles: Array = []
	crew.plan_rescue(self)
	for h in hazards:
		if h.left>0. and h.left<=.78 and h.kind in ["bell","claw","undertow","starburst","shards","choir"]:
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
			if h.left<=0 or h.left>.78:continue
			var offset:Vector3=a.node.position-h.pos
			if h.kind=="breath":
				var safe:Vector3=rally.breath_escape(self,h,a.node.position,goal)
				if not safe.is_equal_approx(goal):
					evading=a.node.position.distance_squared_to(safe)>.0025
					goal=safe
					break
			elif h.kind!="tide" and not rally_circles.is_empty():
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
		if a.slot == MenderCurrent.MENDER and a.role=="Mender":
			mending.advance(self,a,evading,dt)
			if mending.target_slot != MenderCurrent.NONE:continue
		if crew.rescue(self,a,dt,evading):continue
		if a.cast<=0 or evading:move_actor(a,goal,3.88 if evading else 3.2,dt)
		if not evading and a.wait<=0:
			# Walking into range can change which enemy this cast should hit.
			if not focus_order.target.is_empty():foe = focus_order.companion_target(self,a)
			var style:int=a.slot if a.slot<4 else 2+a.slot%2
			if a.role=="Mender":
				if a.slot==MenderCurrent.MENDER and mending.begin(self,a):
					a.wait=2.1
					continue
				if a.slot!=MenderCurrent.MENDER and schools.extra_heal(a):continue
				# Menders keep their staff ready instead of firing into an enemy.
				a.wait=.18
				continue
			if a.node.position.distance_to(foe.node.position) >= FocusOrder.ATTACK_RANGE:continue
			a.wait=[1.43,2.1,1.31,1.53][style]
			face(a.node,foe.node.position-a.node.position);animate(a.figure,"cast");a.cast=.45
			crew.fire(self,a,foe,style)
	watchfire.advance(self,dt)
	if voyage.active and voyage.leg==2:BossSummons.tick(self,dt)
	if toll:toll.advance(self,dt)
	elif briar and not enemies.is_empty():briar.advance(self,enemies[0],dt)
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
			var target:=threat.frontline(self,e)
			var reach := 4.1 if e.vaelora else 2.9
			var goal=e.node.position if e.node.position.distance_to(target)<reach else target
			if not e.boss:goal=Instances.pack_goal(self,e,target,dt)
			var previous:Vector3=e.node.position
			move_actor(e,goal,1.45 if e.boss else 2.04,dt)
			if not e.boss and e.node.position.distance_squared_to(previous)<.000004:
				face(e.node,target-e.node.position)
			if e.wait<=0 and threat.has_target(self,e):telegraph(e)
		if e.has("pressure"):e.pressure.advance(dt)
		if e.shatter_sigil!=null:
			if e.mark>0:
				e.shatter_sigil.global_position=e.node.global_position
				e.shatter_sigil.track(e.mark)
			else:
				release_shatter_sigil(e)
	preload("res://code/healer_pressure.gd").tick(self)
	hazards_step(dt)
	if high_tide:tide_wave.step(self,dt)
	if not focus_order.target.is_empty():sync_focus_standard()
	if endless.active:
		endless.pressure(self,dt)
		if hp<=0. and not companions.any(func(a):return a.hp>0.):
			run_finished=true
			payout_granted=true
			reward_note=""
			hud.open("result")
		elif endless.overlap or nearest(player.position,enemies).is_empty():
			endless.on_clear(self)
			if hp>0. and endless.rest<=0.:advance_revive(dt)
		elif hp>0.:advance_revive(dt)
		return
	if hp<=0. and companions.any(func(a):return a.hp>0.):
		if enemies.any(func(e):return e.hp>0.):return
		crew.recover(self,.3)
	if hp<=0:
		hide_score_marks()
		watchfire.cancel()
		silence_organ()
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
		if not payout_granted:
			payout_granted=true
			season.award(season.FINISH_XP)
		reward_note="Regroup at Stillwater College or try this fight again.";hud.open("result");return
	if nearest(player.position,enemies).is_empty():
		FallingStar.cancel_flights(self)
		chain_casts.clear()
		if not dragon_pass.is_empty():AurelFlight.stop(self, false)
		mending.reset(self)
		cancel_revive()
		if voyage.active and voyage.leg<2:
			voyage.open_passage(self)
			return
		passage.clear_room(0 if voyage.direct else chamber, maxi(1,roundi(run_clock * 1000.0)))
		run_finished = true
		record_victory()
		sound("chime")
		hud.open("result")
	else:
		advance_revive(dt)

func record_victory():
	if endless.active:return
	if payout_granted or town or hp<=0 or not run_finished or arena.state!="":return
	payout_granted=true
	var grant: int=SeaRoutes.COMPANIONS.get(site,-1)
	var bond: String="Bonded with "+MOUNTS[grant] if grant>=0 and not owns("stable",grant) else ""
	var prior_best:int=grand_best(site,high_tide) if toll else passage_best_ms(site,high_tide)
	var improved := passage.record_clear(grand_records if toll else direct_records if voyage.direct else profile.passage_records, site, high_tide, direct_routes[site] if voyage.direct else route(), run_clock)
	if high_tide:
		var record:Dictionary=profile.tide_records.get(str(site),{"clears":0,"best_ms":0})
		var elapsed=maxi(1,roundi(run_clock*1000.))
		var previous:int=record.best_ms
		reward_note=""
		if not owns("equipment",3):reward_note="Recovered Tideglass Prism. Equip it at Stillwater College."
		elif prior_best>0 and improved:reward_note="New personal best"
		if not bond.is_empty():reward_note=bond+("  ·  Tideglass Prism" if not owns("equipment",3) else "")
		profile.tide_records[str(site)]={"clears":int(record.clears)+1,"best_ms":elapsed if improved and not voyage.direct else previous}
		season.award(season.expedition_xp(site,true))
		return
	reward_note=""
	# Check before recording the clear. Seasonal XP can unlock either focus early.
	if site in [0,17]:
		var focus_id:=1 if site==0 else 2
		if not owns("equipment",focus_id):
			reward_note="Recovered "+FOCI[focus_id]+". Equip it at Stillwater College."
	if not bond.is_empty():reward_note=bond
	profile.clears[str(site)]=int(profile.clears.get(str(site),0))+1
	season.award(season.expedition_xp(site,false))

func test_game():
	var trial=load("res://tests/trial.gd").new();add_child(trial);trial.run(self)

