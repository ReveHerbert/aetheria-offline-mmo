extends Node3D
# The Unfinished Meridian. The old survey road climbs through the grass to the
# last observatory. Its lost spans still hang above the valley in the west.
# Local, deterministic and reusable. No world, player or light dependencies.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const BRONZE := Color("ceb37b")
const LICHEN := Color("899567")
const SNOW := Color("d3e2e4")
const SCHIST := Color("485969")
const TURF := 4
const BLADE := 5
const FIR := 6
const FROST := 7
const WAY := 8
static var _batches:Array[ArrayMesh] = []
var _rng := RandomNumberGenerator.new()
var _st:SurfaceTool

# The same seamless noise is sampled in different frames for rocky bedding,
# meadow undergrowth and the slow shadows of passing clouds.
const SURFACE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 rest;
void vertex() {
    rest=VERTEX;
    if (UV.x>4.5 && UV.x<5.5) {
        float gust=sin(TIME*1.65+VERTEX.x*1.91+VERTEX.z*.77);
        VERTEX.xz+=vec2(.036,.015)*UV.y*(.43+gust+.36*sin(TIME*3.1+VERTEX.z*4.));
    }
}
void fragment(){
    vec3 n=dot(NORMAL,VIEW)<0.0 ? -NORMAL : NORMAL;
    vec3 base=COLOR.rgb;
    float k=UV.x;
    float metal=.0;
    float rough=.86;
    vec3 glow=vec3(0.);
    vec2 p=rest.xz;
    float cloud=texture(grain,p*.018+vec2(TIME*.0019,-TIME*.0012)).r;
    float canopy=mix(.73,1.08,smoothstep(.22,.74,cloud));
    float high=0.;
    if(k>4.5 && k<6.5){
        base*=canopy;
        if(k<5.5){
            base*=mix(.48,1.28,UV.y);
            glow=base*.105;
            n=normalize(n+VIEW*.34);
        }else{
            base*=.69+.67*texture(grain,(rest.xy+rest.z*.4)*.64).r;
        }
    }else if(k>3.5 && k<4.5){
        float patchiness=texture(grain,p*.098).r;
        float herb=texture(grain,p*vec2(.61,.95)+.11*patchiness).r;
        float straw=texture(grain,p*vec2(2.4,.94)).r;
        float path=abs(p.x-(p.y-3.)*.255-1.12*sin((p.y-3.)*.32));
        float dust=1.-smoothstep(.72,1.87,path+.95*(herb-.5)+.6*(patchiness-.5));
        base=mix(vec3(.037,.118,.098),vec3(.32,.33,.109),smoothstep(.21,.82,patchiness+.39*(herb-.5)));
        base=mix(base,vec3(.26,.225,.157),dust*.82);
        base*=canopy*(.52+.62*herb+.39*straw);
        high=straw*.35+herb*.77;
    }else{
        vec2 face=vec2(rest.x*.71+rest.z*.64,rest.y+rest.z*.16-rest.x*.105);
        vec2 coord=k>7.5 ? p : mix(face,p,step(.79,abs(normalize(mat3(INV_VIEW_MATRIX)*n).y)));
        float flaw=texture(grain,coord*.122).r;
        float rift=texture(grain,coord*vec2(.54,1.05)+.12*flaw).r;
        float grainy=texture(grain,coord*2.35).r;
        float bedding=rest.y*.68+.119*rest.x-.068*rest.z+.41*flaw+.071*rift;
        float seam=abs(fract(bedding)-.5);
        float strata=1.-smoothstep(.007,.047+fwidth(bedding),seam);
        float cleft=1.-smoothstep(.22,.45,rift+.29*(flaw-.5));
        base*=(.55+.45*flaw+.28*rift+.28*grainy);
        high=.46*rift+.22*grainy;
        if(k<.5){
            base*=.98-.44*cleft-.29*strata;
            high-=.19*strata+.23*cleft;
            base=mix(base,vec3(.146,.196,.149),smoothstep(.60,.82,flaw+.13*rift)*.51);
        }else if(k<1.5 || k>7.5){
            float patina=smoothstep(.53,.82,flaw+.29*(rift-.5));
            base=mix(base,vec3(.104,.153,.099),patina*.58);
            base*=1.-cleft*.33;
            rough=.67;
        }else if(k<2.5){
            metal=.68;
            rough=.27+.24*rift;
            base=mix(base,vec3(.041,.185,.16),smoothstep(.55,.78,rift)*.71);
            glow=base*.084;
        }else if(k<3.5){
            glow=base*(1.55+.29*sin(TIME*1.29+rest.y));
            rough=.2;
        }else{
            base*=.91+.17*rift;
            glow=base*.09;
            high*=.4;
        }
        base*=canopy;
    }
    vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
    vec3 sx=cross(dy,n),sy=cross(n,dx);
    float det=dot(dx,sx);
    vec3 grad=sign(det)*(sx*dFdx(high)+sy*dFdy(high))/max(abs(det),.0000001);
    NORMAL=normalize(n-clamp(grad*.024,vec3(-.26),vec3(.26)));
    ALBEDO=base;
    METALLIC=metal;
    ROUGHNESS=rough;
    EMISSION=glow;
}
"""

func _ready() -> void:
	if _batches.is_empty():
		_rng.seed=61172045
		var shader:=Shader.new()
		shader.code=SURFACE
		var finish:=ShaderMaterial.new()
		finish.shader=shader
		var rock:=FastNoiseLite.new()
		rock.seed=1786
		rock.frequency=.034
		rock.fractal_octaves=5
		var tile:=rock.get_seamless_image(256,256)
		tile.generate_mipmaps()
		finish.set_shader_parameter("grain",ImageTexture.create_from_image(tile))
		for group in 3:
			_st=SurfaceTool.new()
			_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st.set_material(finish)
			match group:
				0: _divide()
				1: _near_heights()
				2: _meadow()
			_batches.append(_st.commit())
		_st=null
	for i in _batches.size():
		var piece:=MeshInstance3D.new()
		piece.name=["GlacialDivide","SuspendedMeridian","PilgrimsMeadow"][i]
		piece.mesh=_batches[i]
		piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if i!=1: piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)

func _r(lo:float,hi:float) -> float:
	return _rng.randf_range(lo,hi)

func _dir(t:float) -> Vector3:
	return Vector3(cos(t),0,sin(t))

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color,kind:int=0) -> void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1.e-16: return
	_st.set_normal(normal.normalized())
	_st.set_color(tint.srgb_to_linear())
	_st.set_uv(Vector2(kind,0))
	_st.add_vertex(a)
	_st.add_vertex(b)
	if kind==BLADE: _st.set_uv(Vector2(kind,1))
	_st.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,kind:int=0) -> void:
	_tri(a,b,c,tint,kind)
	_tri(a,c,d,tint,kind)

# Repeated flutes run from foot to peak, with a different slip on each bed.
# The same profile can produce upthrust spires or a broken hanging keel.
func _crag(p:Vector3,wide:float,deep:float,h:float,lean:Vector3,tone:Color,ice:bool=false,n:int=11) -> void:
	var ribs:=PackedVector3Array()
	var phase:=_r(0,TAU)
	for i in n:
		var ray:=_dir(phase+TAU*(i+_r(-.19,.19))/n)
		ribs.append(Vector3(ray.x*wide,0,ray.z*deep)*_r(.67,1.17))
	var last:=PackedVector3Array()
	var layers:=[0.,.39,.66,.82,.94]
	var widths:=[1.,.79,.58,.35,.17]
	for k in 5:
		var row:=PackedVector3Array()
		for i in n:
			var t:float=layers[k]+_r(-.052,.052)
			var radius:float=widths[k]*_r(.84,1.14)
			row.append(p+(U*h+lean)*t+ribs[i]*radius)
		if k>0:
			for i in n:
				var light:=_r(.04,.23)+.23*(1.-k*.25)
				var tint:=tone.darkened(light)
				var frozen:=ice and (k==4 or (k==3 and i%3==0))
				if frozen: tint=SNOW.darkened(_r(.01,.17))
				_quad(last[i-1],last[i],row[i],row[i-1],tint,FROST if frozen else 0)
		last=row
	for i in n:
		_tri(last[i-1],last[i],p+lean+U*h,SNOW if ice else tone,FROST if ice else 0)

func _divide() -> void:
	# Two scales of sawtooth ridges. Drop the southern rim below the camera.
	for belt in 2:
		var count:=33 if belt==0 else 21
		for i in count:
			var a:=TAU*(i+_r(-.25,.25))/count
			var v:=_dir(a)
			var radius:=_r(79,95) if belt==0 else _r(53,66)
			var top:=_r(19,43) if belt==0 else _r(4,23)
			top-=smoothstep(.0,.7,v.z)*25.
			top-=maxf(0.,1.-absf(v.x-.1)*4.)*12.
			var p:=v*radius-U*38.
			var span:=_r(15,24) if belt==0 else _r(10,16)
			var col:=Color("8497a7") if belt==0 else Color("566f80")
			_crag(p,span,span*.87,38.+top,Vector3(_r(-7,6),0,_r(-3,4)),col,top>15.,15)
			for j in 3:
				var off:=_dir(a+PI*.5)*_r(-span*.7,span*.7)-v*span*.49
				_crag(p+off,span*.43,span*.37,(38.+top)*_r(.63,.98),X*_r(-5,3),col,top>21 and j==0,7)
	# A shadowed valley floor closes the horizon when looking down in flight.
	for i in 64:
		var a:=TAU*i/64.
		var b:=TAU*(i+1)/64.
		_tri(-U*31.,_dir(a)*124.-U*31.,_dir(b)*124.-U*31.,Color("516d7c"))
	for i in 21:
		var a:=TAU*(i+_r(-.4,.4))/21.
		var v:=_dir(a)
		var summit:=_r(-15,-6) if v.z>-.2 else _r(-6,5)
		_crag(v*_r(29,40)-U*35.,_r(5,11),_r(5,9),35.+summit,X*_r(-3,3),Color("486476"))
	# Tall serrated arms flank the negative space above the pass.
	for side:float in [-1.,1.]:
		for i in 9:
			var p:=Vector3(side*_r(25,36),-21.,_r(-38,-13))
			var height:=_r(31,52)
			_crag(p,_r(5,9),_r(4,9),height,X*_r(-6,2),Color("6b7c8a"),height>43.,15)

# The upper ledge is irregular in plan, flat at the crown and undercut.
func _ledge(p:Vector3,w:float,d:float,h:float,n:int,grass:Color,edge:float=.15) -> void:
	var rim:=PackedVector3Array()
	var foot:=PackedVector3Array()
	var brow:=PackedVector3Array()
	var toes:=PackedVector3Array()
	for i in n:
		var t:=TAU*i/n
		var v:=Vector3(w*cos(t),0,d*sin(t))*(1.+edge*(.5*sin(5.*t)+.32*sin(9.*t)+_r(-.32,.32)))
		rim.append(p+v)
		brow.append(p+v*_r(.99,1.06)-U*h*_r(.04,.11))
		foot.append(p+v*_r(.75,.99)-U*h*_r(.27,.46))
		toes.append(p+v*_r(.31,.60)-U*h*_r(.58,.88)+X*h*.062)
	for i in n:
		var a:=rim[i-1]
		var b:=rim[i]
		_tri(p,a,b,grass,TURF if w>12. else FIR)
		_quad(a,b,brow[i],brow[i-1],Color("696952").darkened(_r(.0,.28)))
		_quad(brow[i-1],brow[i],foot[i],foot[i-1],Color("66727b").darkened(_r(.0,.33)))
		_quad(foot[i-1],foot[i],toes[i],toes[i-1],SCHIST.darkened(_r(.0,.32)))
		_tri(toes[i-1],toes[i],p-U*h+X*h*.11,Color("263845"))
		if i%2==0:
			var tooth:=(brow[i]+brow[i-1])*.5
			_crag(tooth,minf(w,d)*.105,minf(w,d)*.108,-h*_r(.28,.76),(p-tooth)*.28,SCHIST,false,6)

func _fir(p:Vector3,h:float) -> void:
	var lean:=X*h*_r(.016,.095)
	var twig:=Color("315555").lerp(Color("618073"),_r(0.,.76))
	_crag(p,h*.036,h*.034,h*.96,lean,Color("504943"),false,5)
	for k in 8:
		var f:=.13+.10*k
		var center:=p+(U*h+lean)*f
		var rad:=h*(1.07-f)*_r(.13,.21)
		var phase:=_r(0.,TAU)
		for j in 6:
			var t:=phase+TAU*j/6.
			var l:=center+_dir(t-.38)*rad*.53
			var r:=center+_dir(t+.38)*rad*.53
			var tip:=center+_dir(t)*rad*_r(.76,1.33)-U*rad*_r(.10,.52)
			var peak:=center+U*h*.17
			var col:=twig.darkened(_r(0.,.33)+.22*(1.-f))
			_tri(l,tip,peak,col,FIR)
			_tri(tip,r,peak,col.lightened(.044),FIR)

func _near_heights() -> void:
	# The gate stands on its own stone shelf. The approach remains level.
	_ledge(Vector3(-4.15,-.045,-15.65),5.4,4.0,12.,31,LICHEN)
	_sanctuary(Vector3(-4.15,-.032,-15.65),1.)
	_ledge(Vector3(15.8,5.3,-23.),8.3,4.4,15.,31,LICHEN)
	_sanctuary(Vector3(15.5,5.3,-23.),.77)
	_ledge(Vector3(-21.,10.4,-31.),8.6,4.65,14.,33,LICHEN)
	_sanctuary(Vector3(-22.,10.4,-31.),.61)
	for i in 18:
		var t:=float(i)/17.
		var p:=Vector3(-19.+26.*t,11.6+7.3*t+sin(t*PI)*2.,-39.-8.*t)
		if i==10 or i==11 or i==4: continue
		_ledge(p,_r(1.05,2.1),_r(1.1,2.1),_r(2.,8.5),12,Color("829073"))
		if i%4==1: _fir(p,_r(1.,2.55))
	# A second diagonal, torn apart above the chasm to the east.
	for i in 9:
		var p:=Vector3(7.+i*1.53,1.5+float(i)*.45,-28.+i*.75)
		if i==3 or i==5: continue
		_ledge(p,1.18,1.71,_r(2.,6.5),13,LICHEN)
	for side:float in [-1.,1.]:
		for i in 13:
			var p:=Vector3(side*_r(18.5,25.),-17.,_r(-22.,-3.))
			var height:=_r(16.,30.)-maxf(p.z+10.,0.)
			_crag(p,_r(2.,5.),_r(2.,4.),height,X*side*_r(.1,2.),Color("637381"),false,12)
		for i in 11:
			var x:=_r(12.4,16.3)*side
			var z:=_r(-11.,-6.)
			var summit:=_r(-2.,2.)
			_ledge(Vector3(x,summit,z),1.58,1.13,10.,11,Color("738554"))
			_fir(Vector3(x,summit,z),_r(1.9,5.3))
	for i in 34:
		var a:=_r(-2.87,-.33)
		var p:=_dir(a)*_r(13.45,14.18)
		if absf(p.x+4.)<3.6: continue
		_crag(p-U*.37,_r(.32,.95),_r(.3,.88),_r(.7,1.78),X*_r(-.27,.25),Color("79858a"),false,7)
		if i%3==1: _fir(p,_r(1.94,4.31))
	# Fractured terraces follow the grain, never a regular staircase.
	_rng.seed=34110
	_outcrop(Vector3(-21.,10.4,-31.),1.07)
	_outcrop(Vector3(15.8,5.3,-23.),1.)
	for i in 8:
		var a:=float(i)/7.
		var q:=Vector3(-16.+18.7*a,5.1-3.85*a+sin(a*PI)*1.44,-24.3-7.*a)
		if i==4 or i==6: continue
		_ledge(q,_r(1.16,2.18),_r(1.45,2.4),_r(3.,7.4),13,Color("748765"))
		_crag(q-U*.14,1.08,.7,_r(.46,1.81),-X*.34,Color("697b85"),false,7)
		if i%2==0: _fir(q+Z*.72,_r(.78,2.34))
	for side:float in [-1.,1.]:
		for i in 6:
			var q:=Vector3(-4.15+side*_r(3.21,4.31),-.12,-15.65+_r(-.88,1.1))
			_crag(q,_r(.29,.83),.54,_r(.38,1.66),X*side*.17,Color("748285"),false,7)
			if i==0 or i==3: _fir(q,_r(1.79,3.54))
	_rng.seed=9924

func _outcrop(p:Vector3,s:float) -> void:
	for side:float in [-1.,1.]:
		for i in 16:
			var v:=Vector3(_r(2.86,6.17)*side,-.16,_r(-2.01,1.98))
			var q:=p+v*s
			var h:=_r(.56,2.9)*(1.-v.z*.24)
			_crag(q,_r(.42,1.2),_r(.45,1.09),h,-X*h*.28,Color("78868b"),false,7)
			if i%3==1: _fir(q+X*.41+Z*.33,_r(2.14,4.88))
		for i in 4:
			var q:=p+Vector3(side*(2.88+.66*i),-.052,2.44-.13*i)
			var h:=_r(.5,1.94)
			_sh_pier(q,.29,.26,.23,.84,SCHIST)
			_sh_pier(q+U*.22,.183,.182,h,.68,Color("94a8a6"))
			_sh_pier(q+U*(h+.22),.156,.156,.064,1.,BRONZE,2)
	# The ruined fan of worn steps breaks off at the lip of the cliff.
	for i in 5:
		_sh_pier(p+Vector3(0.,-.13,1.66+i*.425),1.85-.15*i,.26,.45-.067*i,.97,Color("92a39f"))

func _trail(z:float) -> float:
	return .255*(z-3.)+1.12*sin((z-3.)*.32)

func _flag(p:Vector3,w:float,d:float,a:float,tint:Color) -> void:
	var right:=_dir(a)*w
	var fwd:=_dir(a+PI*.5)*d
	var points:=PackedVector3Array()
	var top:=p+U*_r(.017,.036)
	for i in 8:
		var t:=TAU*(i+.5)/8.
		points.append((right*clampf(1.77*cos(t),-1.,1.)+fwd*clampf(1.77*sin(t),-1.,1.))*_r(.76,1.04))
	for i in 8:
		var l:=points[i-1]
		var r:=points[i]
		_tri(top,top+l*.91,top+r*.91,tint,WAY)
		_quad(top+r*.91,top+l*.91,p+l,p+r,tint.darkened(.17),WAY)

func _dial(p:Vector3) -> void:
	# Two courses of broken voussoirs enclose a sixteen-point mountain rose.
	for j in 52:
		var t:=TAU*j/52.
		var a:=_dir(t+.006)
		var b:=_dir(t+TAU/52.-.006)
		var z:=p+U*_r(.027,.043)
		var tint:=Color("adad98").lerp(Color("666f71"),_r(.0,1.))
		if j%13!=6 and j%17!=3:
			var r:=_r(3.21,3.35)
			_quad(z+2.83*a,z+2.83*b,z+b*r,z+a*r,tint,WAY)
			_quad(z+r*a,z+r*b,p+b*r,p+a*r,tint.darkened(.26),WAY)
			var mark:=z+U*.006
			_quad(mark+2.91*a,mark+2.91*b,mark+2.948*b,mark+2.948*a,BRONZE,2)
			var v:=_dir(t+PI/52.)
			var side:=_dir(t+PI/52.+PI*.5)*.032
			_tri(mark+v*3.02-side,mark+v*3.02+side,mark+v*(3.25 if j%4==0 else 3.14),BRONZE,2)
		var q:=p+U*.052
		_tri(q,q+a*1.14,q+b*1.14,Color("586d70"),WAY)
		_quad(q+1.14*a,q+1.14*b,q+1.25*b,q+1.25*a,BRONZE,2)
	for j in 16:
		var a:=TAU*j/16.
		var v:=_dir(a)
		var side:=_dir(a+PI*.5)*.16
		var point:=p+U*.062
		var tip:=point+v*(2.63 if j%4==0 else (1.89 if j%2==0 else .96))
		_tri(point+U*.018,tip,point+v*.63+side,Color("ddc996"),2)
		_tri(point+U*.018,point+v*.63-side,tip,Color("847151"),2)

func _meadow() -> void:
	_ledge(Vector3.ZERO,14.48,14.2,21.,87,LICHEN,.065)
	# Broken strata and short wind-scoured conifers stop at the trail.
	for j in 71:
		var t:=_r(-3.12,-.06)
		var q:=_dir(t)*_r(12.88,13.71)
		if absf(q.x+4.)<2.8: continue
		var h:=_r(.23,.82)
		_crag(q-U*.095,.43,.33,h,.14*X,Color("758580"),false,6)
		if j%6==0: _fir(q,h*2.7)
	var heart:=Vector3(_trail(-2.2),0,-2.2)
	_dial(heart)
	for j in 53:
		var z:=-14.12+float(j)*.521
		var pos:=Vector3(_trail(z),.001,z)
		var heading:=-atan(.255+.3584*cos((z-3.)*.32))
		for k in 3:
			var p:=pos+_dir(heading)*((k-1)*.674+_r(-.077,.077))+Z*_r(-.048,.048)
			var d:=p.distance_to(heart)
			if d<1.53 or absf(d-3.1)<.54 or _r(0.,1.)<.086: continue
			var tint:=Color("737a76").lerp(Color("b4ad94"),_r(.07,.88))
			_flag(p,_r(.302,.355),_r(.223,.265),heading+_r(-.18,.18),tint)
	# Wind combs the meadow into drifts, leaving gaps of exposed sod and stone.
	for i in 1840:
		var p:=_dir(_r(0.,TAU))*sqrt(_r(.0,1.))*13.46
		if absf(p.x-_trail(p.z))<_r(.75,1.28) or p.distance_to(heart)<1.32 or absf(p.distance_to(heart)-3.09)<.35: continue
		var field:=.5+.25*sin(p.x*1.86+sin(p.z*1.27))+.25*cos(p.z*2.35+p.x*.72)
		var color:=Color("47725a").lerp(Color("b1b265"),field)
		var flower:=_r(0.,1.)<.13+.26*field
		var floret:=Color("a7a5ed").lerp(Color("e8ebd9"),_r(.0,.52)) if i%3!=0 else Color("f1d48c")
		var h:=_r(.063,.139)
		for j in 7:
			var v:=_dir(_r(0.,TAU))
			var q:=p+v*_r(.01,.205)
			var side:=v.cross(U)*_r(.012,.036)
			var head:=q+v*_r(.02,.099)+U*h*_r(.62,.99)
			_tri(q-side,q+side,head,color.darkened(_r(.0,.21)),BLADE)
			if flower and j%3==0:
				var petal:=_r(.021,.039)
				for k in 4:
					var f:=_dir(k*PI*.5)
					_tri(head,head+(f+f.cross(U)*.75)*petal+U*.013,head+(f-f.cross(U)*.75)*petal+U*.013,floret,FIR)
	for i in 280:
		var p:=_dir(_r(0.,TAU))*_r(6.6,13.71)
		if absf(p.x-_trail(p.z))<1.: continue
		var size:=_r(.025,.186)
		_flag(p,size,size*.71,_r(0.,TAU),Color("83887e").darkened(_r(.0,.28)))

# Observatory of the Lost Meridian. Paired corbelled ribs frame a suspended star.
func _sh_pier(p:Vector3,w:float,d:float,h:float,top:float,col:Color,k:int=1) -> void:
	var a:Vector3
	var b:Vector3
	var c:Vector3
	var e:Vector3
	var cap:Vector3=p+Vector3.UP*h
	for i:int in 8:
		var t:float=(float(i)+0.5)*PI/4.0
		var m:float=t+PI/4.0
		var va:Vector3=Vector3(cos(t)*w,0.0,sin(t)*d)*1.0823922
		var vb:Vector3=Vector3(cos(m)*w,0.0,sin(m)*d)*1.0823922
		a=p+va
		b=p+vb
		c=cap+vb*top
		e=cap+va*top
		_quad(a,b,c,e,col,k)
		_tri(cap,e,c,col,k)
		_tri(p,b,a,col,k)

func _sh_curve(t:float,r:float,h:float,side:float) -> Vector3:
	return Vector3(side*r*(1.0-t*t),3.76+h*t*(1.36-0.36*t),0.0)

func _sh_arch(p:Vector3,s:float,side:float,r:float,h:float,w:float,d:float,cl:Color,k:int) -> void:
	for i:int in 12:
		var u:float=float(i)/12.0
		var v:float=float(i+1)/12.0
		var a:Vector3=p+_sh_curve(u,r,h,side)*s
		var b:Vector3=p+_sh_curve(v,r,h,side)*s
		var c:Vector3=p+_sh_curve(v,r+w,h+w,side)*s
		var e:Vector3=p+_sh_curve(u,r+w,h+w,side)*s
		var z:Vector3=Vector3.BACK*s*d*(1.015 if i%3==0 else 1.0)
		var shade:Color=cl.darkened(0.026*float((i*5)%4))
		_quad(a+z,b+z,c+z,e+z,shade,k)
		_quad(e-z,c-z,b-z,a-z,shade,k)
		_quad(a-z,b-z,b+z,a+z,shade,k)
		_quad(e+z,c+z,c-z,e-z,shade,k)
		if i%3==0:
			_quad(a+z,e+z,e-z,a-z,shade,k)
		if i%3==0 or i==11:
			_quad(b-z,c-z,c+z,b+z,shade,k)

func _sh_wheel(p:Vector3,r:float,w:float,col:Color,k:int) -> void:
	for i:int in 32:
		var t:float=float(i)*TAU/32.0
		var a:Vector3=Vector3(cos(t),sin(t),0.0)
		var b:Vector3=Vector3(cos(t+TAU/32.0),sin(t+TAU/32.0),0.0)
		var front:Vector3=Vector3.BACK*w*0.76
		for side:float in [-1.0,1.0]:
			var q:Vector3=p+front*side
			_quad(q+a*r,q+b*r,p+b*(r+w),p+a*(r+w),col,k)
			_quad(q+b*r,q+a*r,p+a*(r-w),p+b*(r-w),col,k)

func _sanctuary(base:Vector3,s:float) -> void:
	var ashlar:Color=Color("657e86")
	var shadowstone:Color=Color("354d5b")
	var pearl:Color=Color("b9cccb")
	var brass:Color=Color("c2a678")
	var cold:Color=Color("91e7da")
	_sh_pier(base,3.25*s,1.97*s,0.19*s,0.98,shadowstone)
	_sh_pier(base+Vector3.UP*0.19*s,3.11*s,1.74*s,0.17*s,0.99,ashlar)
	_sh_pier(base+Vector3.UP*0.36*s,2.95*s,1.51*s,0.16*s,0.99,pearl)
	for side:float in [-1.0,1.0]:
		var pier:Vector3=base+Vector3(1.71*side,0.52,0.0)*s
		_sh_pier(pier,0.73*s,0.95*s,0.4*s,0.87,shadowstone)
		_sh_pier(pier+Vector3.UP*0.4*s,0.66*s,0.86*s,0.16*s,0.85,pearl)
		_sh_pier(pier+Vector3.UP*0.56*s,0.54*s,0.67*s,2.25*s,0.87,ashlar)
		for j:int in 5:
			var x:float=float(j-2)*0.147
			var fluting:Vector3=pier+Vector3(x,0.56,0.59-absf(x)*0.22)*s
			_sh_pier(fluting,0.054*s,0.119*s,2.29*s,0.73,brass if j==2 else pearl,2 if j==2 else 1)
		_sh_pier(pier+Vector3.UP*2.81*s,0.49*s,0.68*s,0.23*s,1.28,shadowstone)
		_sh_pier(pier+Vector3.UP*3.04*s,0.64*s,0.90*s,0.06*s,1.0,brass,2)
		_sh_pier(pier+Vector3.UP*3.10*s,0.68*s,0.95*s,0.14*s,0.92,pearl)
		# The outer pinnacles pierce through the weathered shoulders.
		var spur:Vector3=base+Vector3(side*2.47,0.52,-0.06)*s
		_sh_pier(spur,0.45*s,0.73*s,1.91*s,0.62,shadowstone)
		_sh_pier(spur+Vector3.UP*1.91*s,0.33*s,0.47*s,0.16*s,0.78,brass,2)
		_sh_pier(spur+Vector3.UP*2.07*s,0.23*s,0.29*s,2.14*s,0.7,ashlar)
		_sh_pier(spur+Vector3.UP*4.21*s,0.26*s,0.28*s,1.42*s,0.055,pearl)
		_sh_arch(base,s,side,1.26,2.89,0.91,0.61,ashlar,1)
		_sh_arch(base,s,side,1.23,2.86,0.115,0.70,pearl,1)
		_sh_arch(base,s,side,1.48,3.11,0.044,0.68,brass,2)
		_sh_arch(base,s,side,1.91,3.54,0.15,0.76,pearl,1)
		for i:int in 6:
			var nail:Vector3=base+(_sh_curve((float(i)+0.5)/6.0,1.72,3.35,side)+Vector3.BACK*0.645)*s
			var dx:Vector3=Vector3.RIGHT*0.085*s
			var dy:Vector3=Vector3.UP*0.13*s
			_quad(nail+dy,nail+dx,nail-dy,nail-dx,cold if i%3==0 else brass,3 if i%3==0 else 2)
	_sh_pier(base+Vector3.UP*7.42*s,0.34*s,0.46*s,0.91*s,0.05,brass,2)
	var pivot:Vector3=base+Vector3(0.0,4.49,0.07)*s
	_sh_pier(pivot+Vector3.UP*0.89*s,0.034*s,0.034*s,1.35*s,1.0,brass,2)
	_sh_wheel(pivot,0.91*s,0.053*s,brass,2)
	_sh_wheel(pivot,0.76*s,0.018*s,cold,3)
	for j:int in 16:
		var angle:float=TAU*float(j)/16.0
		var radial:Vector3=Vector3(cos(angle),sin(angle),0.0)
		var tangent:Vector3=Vector3(-radial.y,radial.x,0.0)*s*0.074
		var point:Vector3=pivot+radial*s*(0.94 if j%4==0 else (0.53 if j%2==0 else 0.30))
		var ledge:Vector3=pivot+radial*s*0.18
		var jewel:Vector3=pivot+Vector3.BACK*0.14*s
		_tri(jewel,ledge+tangent,point,pearl,2)
		_tri(jewel,point,ledge-tangent,brass,2)
		_tri(pivot+radial*s*0.82,pivot+radial*s*0.90+tangent*0.4,pivot+radial*s*0.90-tangent*0.4,cold,3)

