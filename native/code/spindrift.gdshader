shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, depth_draw_never;
uniform vec3 left_bank[22];
uniform vec3 right_bank[22];
uniform vec4 stream;
uniform int flow;
uniform vec3 tincture : source_color;
varying float taper;
varying float plume;

void vertex(){
	int sample_id=int(round(UV.x*21.));
	vec3 a=left_bank[sample_id];
	vec3 b=right_bank[sample_id];
	vec3 axis=normalize(a-b+vec3(.00001));
	float t=UV.x;
	float strand=UV2.y;
	float size=pow(stream.y,.82);
	float swell=sin(t*PI);
	float roll=t*8.8+strand*2.7-stream.x*3.1+UV2.x*.62;
	vec3 center=UV2.x>.0?a:b;
	vec3 fin=axis*cos(roll)*UV2.x+vec3(0.,1.,0.)*sin(roll);
	float width=(.204+stream.w*.076)*size*(1.-t*.71);
	center+=size*swell*(fin*(.13+.095*strand)+axis*UV2.x*(.064+.23*t));
	center.y+=size*t*(flow==1?.36:flow==0?.09:-.22);
	VERTEX=center+width*(UV.y-.5)*(fin+vec3(0.,.77,0.));
	taper=smoothstep(.0,.13,t)*(1.-smoothstep(.17,.98,t))*stream.z;
	plume=strand;
}

void fragment(){
	float phase=UV.x*32.-stream.x*6.4+plume*5.;
	float f=sin(phase*.66+sin(phase*.29));
	float y=abs(UV.y-.5+.13*f);
	float aa=clamp(fwidth(y),.025,.34);
	float edge=1.-smoothstep(.08,.47,y);
	float vein=1.-smoothstep(.018,.021+aa,y);
	float gap=.46+.54*smoothstep(-1.,1.,sin(phase*.39+f));
	float points=smoothstep(.86,1.,sin(phase*1.38+f))*(1.-smoothstep(.03,.13+aa,y));
	vec3 ivory=vec3(.9,.84,.59);
	vec3 high=flow==0?vec3(.52,1.,.92):flow==1?ivory:vec3(.81,.99,.43);
	ALBEDO=mix(tincture,high,.26*vein+points*.54);
	EMISSION=ALBEDO*(.52+.62*vein+1.25*points);
	float thread=flow==2?.24:.63;
	float strand=plume<.5?.92:.63;
	ALPHA=clamp((thread*(.37*edge+.7*vein)+points*.87)*gap*taper*strand,.0,.76);
}
