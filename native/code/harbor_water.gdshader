shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool harbor = false;
uniform bool beyond_ice = false;
uniform vec4 east_lights;
uniform vec4 west_lights;
uniform vec4 window_light = vec4(0.);
varying vec3 world_pos;

// Two bowed pieces of shell enclose the light. The narrow end faces
// open water. The pale veins split into three strands above the sill.
vec3 below_ice(vec2 p, float lit, float chop, float shoal, float aa) {
 float d = dot(p,p);
 float halo = exp(-1.07*d);
 vec2 q = p + vec2(chop-.52,shoal-.49)*vec2(.115,.19);
 float spring = max(0.,.14-q.y);
 float frame = max(abs(q.x)+.398*spring*spring-.546, q.y-.94);
 float outer = 1.-smoothstep(.028,.057+aa,abs(frame));
 float pane = 1.-smoothstep(-.095-aa,-.056,frame);
 float filament = abs(abs(q.x)-(.26-.16*spring*spring));
 float ribs = min(filament,abs(q.x)-.009);
 float lead = smoothstep(.009,.028+aa,ribs);
 float nacre = .61+.39*cos(q.y*13.+q.x*4.+shoal*3.);
 float rime = .25+.75*smoothstep(.35,.68,chop);
 float glass = pane*(.13+.87*lead) * (.36+.39*nacre+.17*shoal);
 vec3 silver = vec3(.54,.87,.91);
 vec3 tide = vec3(.085,.67,.49);
 vec3 shine = silver*outer*rime*(.054+.37*lit);
 shine += mix(tide,silver,.14+.23*nacre)*glass*(.028+1.17*lit);
 // Shear the broken light across several small wave fronts towards shore.
 float trail_x = p.x + (chop-.47)*(.52+.20*max(p.y,0.)) + (shoal-.48)*.24;
 float wake = exp(-6.8*trail_x*trail_x)*smoothstep(.65,1.12,p.y)
      *(1.-smoothstep(1.1,3.54,p.y));
 float sparks = smoothstep(.39,.73,chop*.78+shoal*.22);
 shine += tide*lit*(.20*halo+wake*(.036+.82*sparks));
 return shine;
}

void vertex(){
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.y+=.045*sin(world_pos.x*.9+TIME*.65)+.035*sin(world_pos.z*1.21-TIME*.53);
}
void fragment(){
 vec2 uv=world_pos.xz;
 float a=texture(slate,uv*vec2(.075,.155)+vec2(.016,-.009)*TIME).r;
 float b=texture(slate,uv.yx*vec2(.16,.06)-vec2(.013,.012)*TIME).r;
 float ripple=a*.62+b*.38;
 NORMAL_MAP=normalize(vec3((a-.55)*.32,(b-.55)*.46,1.))*.5+.5;
 ALBEDO=mix(vec3(.008,.025,.039),vec3(.048,.108,.142),ripple);
 METALLIC=.67;ROUGHNESS=.21+.15*b;
 if (harbor) {
  // Long cold swells with a much finer, windblown silver edge.
  float shoal = texture(slate, uv*vec2(.031,.182)-TIME*vec2(.012,.036)).g;
  float chop = texture(slate, uv*vec2(.17,.51)+vec2(shoal*.17,-.062*TIME)).r;
  float crest = smoothstep(.56,.75,.49*shoal+.33*chop+.18*a);
  vec3 deep = mix(vec3(.012,.025,.024),vec3(.069,.099,.075),shoal);
  ALBEDO = mix(deep,vec3(.33,.345,.27),crest*.54);
  if (beyond_ice) ALBEDO *= vec3(.68,.75,.73);
  EMISSION = vec3(.008,.021,.017)*shoal + vec3(.092,.077,.046)*crest;
  NORMAL_MAP = normalize(vec3((chop-.5)*.33,(shoal-.5)*.68+(a-.51)*.23,1.))*.5+.5;
  METALLIC = .33;
  ROUGHNESS = .25+.16*b+.19*crest;
  if (beyond_ice && abs(uv.x)>2.0 && abs(uv.x)<14. && uv.y>-16. && uv.y<-.9) {
   // The water is opaque. Project the submerged plane along the refracted
   // view ray so the glass shifts relative to the ice as the camera moves.
   vec3 through = refract(normalize(world_pos-CAMERA_POSITION_WORLD),vec3(0.,1.,0.),.748);
   vec2 under = uv + through.xz*(.94/max(.48,-through.y));
   vec4 doors = uv.x>0. ? east_lights : west_lights;
   vec2 strength = uv.x>0. ? window_light.xy : window_light.zw;
   float aa = clamp(.0017*distance(CAMERA_POSITION_WORLD,world_pos),.009,.095);
   vec2 near_p = under-doors.xy;
   vec2 far_p = under-doors.zw;
   float frost = 1.-smoothstep(.7,2.4,min(length(near_p),length(far_p)));
   ALBEDO = mix(ALBEDO,vec3(.006,.014,.050),.61*frost);
   ROUGHNESS += frost*.14;
   EMISSION += below_ice(near_p,strength.x,chop,shoal,aa);
   EMISSION += below_ice(far_p,strength.y,chop,shoal,aa);
  }
 }
}
