shader_type spatial;
render_mode cull_disabled;
uniform sampler2D slate : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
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
}
