shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mother_of_pearl : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
#include "res://code/velis_membrane.gdshaderinc"

varying vec3 plate_point;
void vertex() {
	plate_point = VERTEX;
}

void fragment() {
	vec3 shell = texture(mother_of_pearl,UV).rgb;
	float layers = dot(shell,vec3(0.23,0.61,0.16));
	float curl = UV.y - 0.14*pow(abs(UV.x*2.0-1.0),1.7);
	float wave = 48.0*curl + 1.3*sin(13.0*UV.y)+layers*3.1;
	float ledge = (0.5+0.5*cos(wave))*clamp(1.0-fwidth(wave)*0.30,0.0,1.0);
	float relief = layers*0.0040 + ledge*0.0014;
	// Bump gradients in view space follow each fanned plate's UV chart.
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 u = cross(dy,NORMAL), v = cross(NORMAL,dx);
	float determinant = dot(dx,u);
	NORMAL = normalize(NORMAL - sign(determinant)*(u*dFdx(relief)+v*dFdy(relief))/max(abs(determinant),0.00001));
	float grazing = pow(1.0-max(0.0,dot(NORMAL,VIEW)),2.3);
	float root = smoothstep(0.02,0.39,UV.y);
	float lip = smoothstep(0.77,0.97,UV.y);
	// Each shell fan grows from a darker bed. Keep the naturally irregular
	// vertex pigment through the middle; silver is concentrated at the lip.
	vec3 bed = vec3(0.12,0.16,0.18)+COLOR.rgb*(0.42+0.27*lip);
	vec3 mineral = (shell*.78+vec3(.020,.044,.058))*bed*(.64+.36*root);
	float interference = 0.5+0.5*sin(6.7*grazing + 9.0*layers + 1.7*curl);
	vec3 lustre = mix(vec3(0.058,0.109,0.112),vec3(0.127,0.100,0.147),interference);
	ALBEDO = mineral+lustre*(0.055*ledge+grazing*(0.10+0.22*lip));
	ROUGHNESS = clamp(0.57-0.09*root+0.06*(1.0-ledge)-0.07*grazing,0.36,0.65);
	METALLIC = 0.045;
	SPECULAR = 0.23;
	CLEARCOAT = 0.11;
	CLEARCOAT_ROUGHNESS = 0.49;
	float current = canal_light(plate_point);
	EMISSION = vec3(0.062,0.172,0.194)*current*(0.24+0.76*ledge) + vec3(0.009,0.016,0.018)*lip*grazing;
}
