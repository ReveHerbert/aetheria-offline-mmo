extends SceneTree
var g
var t
var bad:=[]
var checks:=0

func _initialize():
    var home:=OS.get_environment("APPDATA").replace("\\","/").simplify_path()
    var path:=ProjectSettings.globalize_path("user://free-flight.cfg").replace("\\","/").simplify_path()
    if not home.contains("/work/checks/v6DirectWins") or not path.begins_with(home+"/") or OS.get_environment("LOCALAPPDATA").replace("\\","/").simplify_path()!=home or FileAccess.file_exists(path) or FileAccess.file_exists("user://lysmer.cfg") or DisplayServer.get_name()!="headless" or RenderingServer.get_rendering_device()!=null or OS.get_cmdline_user_args()!=PackedStringArray(["--free-flight"]):
        quit(2)
        return
    call_deferred("_start")
func check(v:bool,n:String):
    checks+=1
    if not v and not bad.has(n):
        bad.append(n)
        print("ISSUE ",n)
# Normal Direct, fresh Free Flight, real combat from spawn. No movement,
# health resets, cheats, changing enemy behavior or editing equipment.
const HZ:=30
var wins:=[]
var losses:=[]
var stalled:=[]
var casts:=0
var waves:=0
var summons:=0
var guards:=0
var downs:=0
var spell_flashes:={}
func cast():
    if g.hp<=0.:return
    if not g.valid_lock():g.selected_enemy=g.nearest(g.player.position,g.enemies)
    if g.selected_enemy.is_empty():return
    for slot in [7,5,2,3,4,1]:
        if slot==7 and g.hp>g.armour*.55:continue
        if not g.spell_blocker(slot).is_empty():continue
        g.cast(slot,true)
        if g.cooldowns[slot]>0.:
            casts+=1
            return
func _one(id:int):
    g.set_camera_view(id%2==1)
    g.schools.choose(3)
    g.rng.seed=18021+id
    var xp:int=g.season.xp
    var clears:int=g.profile.clears.get(str(id),0)
    g.join(id,false)
    await process_frame
    var b:Dictionary=g.enemies[0]
    var before:int=g.enemies.size()
    check(g.voyage.active and g.voyage.direct and g.voyage.leg==2 and g.chamber==2 and b.boss and not g.high_tide,"Direct "+str(id))
    check(g.companions.size()==(19 if id in g.SeaRoutes.RAIDS else 4),"crew "+str(id))
    var fallen:={}
    var fallen_now:=0
    var player_down:=0
    var was_down:=false
    var independently_killed:=0
    var casts0:=casts
    var boss_died:=-1.
    var last_add_count:=0
    for f in HZ*360:
        if g.run_finished:break
        if f%5==0:cast()
        g._physics_process(1./HZ)
        if b.hp<=0. and boss_died<0.:boss_died=g.run_clock
        if g.hp<=0. and not was_down:player_down+=1
        was_down=g.hp<=0.
        fallen_now=0
        for a in g.companions:
            if a.hp<=0.:
                fallen_now+=1
                fallen[a.slot]=a.role
        if b.hp>0.:
            independently_killed=0
            for i in range(before,g.enemies.size()):
                if g.enemies[i].hp<=0.:independently_killed+=1
        if g.enemies.size()-before!=last_add_count:
            last_add_count=g.enemies.size()-before
            check(last_add_count==b.summons.wave*(3 if id in g.SeaRoutes.RAIDS else 2),"wave size "+str(id))
        for flash in g.magic.flashes:
            if flash.has("crew"):spell_flashes[flash.crew]=true
        if f%180==179:await process_frame
    var escort_kills:=0
    for i in range(1,before):
        if g.enemies[i].hp<=0.:escort_kills+=1
    var win:bool=g.run_finished and g.hp>0. and g.payout_granted and g.hud.page=="result"
    var wipe:bool=g.run_finished and g.hp<=0. and g.payout_granted and g.hud.page=="result" and fallen_now==g.companions.size()
    if win:wins.append(id)
    elif wipe:losses.append(id)
    else:stalled.append(id)
    if win:
        check(g.enemies.all(func(e):return e.hp<=0.) and escort_kills==before-1,"dead on win "+str(id))
        check(g.passage_report().rows.size()==1,"one result "+str(id))
    check(win or wipe,"complete "+str(id))
    check(casts>casts0,"active player "+str(id))
    check(g.profile.clears.get(str(id),0)==clears+int(win),"clears "+str(id))
    check(g.season.xp-xp==(g.season.expedition_xp(id,false) if win else g.season.FINISH_XP),"xp "+str(id))
    check(b.summons.wave<=2 and g.enemies.size()==before+b.summons.wave*(3 if id in g.SeaRoutes.RAIDS else 2),"summons "+str(id))
    guards+=escort_kills
    waves+=b.summons.wave
    summons+=last_add_count
    downs+=fallen.size()
    print("DIRECT site=",id," ",("WIN" if win else "WIPE" if wipe else "STALL")," t=",snappedf(g.run_clock,.1)," boss=",snappedf(b.hp,.1),"/",b.max_hp," boss_dead_at=",snappedf(boss_died,.1)," guardsKilled=",escort_kills,"/",before-1," waves=",b.summons.wave," adds=",last_add_count," killedBeforeBoss=",independently_killed," crewEverDown=",fallen.keys()," stillDown=",fallen_now," heroDowns=",player_down," spells=",casts-casts0)
    await process_frame
func _start():
    root.size=Vector2i(1440,810)
    g=load("res://realm.tscn").instantiate()
    root.add_child(g)
    g.set_physics_process(false)
    await process_frame
    check(g.town and g.free_flight and not g.QA,"fresh")
    g.direct_mode=true
    var sites:=range(g.routes.size())
    var batch:=OS.get_environment("DIRECT_VICTORIES")
    if batch!="":
        sites=[]
        for i in batch.split(","):
            if i.is_valid_int() and i.to_int() in range(g.routes.size()):sites.append(i.to_int())
    for id in sites:await _one(id)
    check(wins.size()+losses.size()==sites.size() and not sites.is_empty(),"matrix coverage")
    print("DIRECT VICTORIES wins=",wins," wipes=",losses," stalls=",stalled," guardKills=",guards," waves=",waves," summons=",summons," crewDown=",downs," spells=",casts," crewSpells=",spell_flashes.keys()," checks=",checks," issues=",bad)
    g.end_session(0 if not bad else 1)
