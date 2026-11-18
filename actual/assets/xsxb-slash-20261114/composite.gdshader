shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D base0 : repeat_disable, filter_linear;
uniform sampler2D glow0 : repeat_disable, filter_linear;
uniform sampler2D fringe0 : repeat_disable, filter_linear;
uniform sampler2D base1 : repeat_disable, filter_linear;
uniform sampler2D glow1 : repeat_disable, filter_linear;
uniform sampler2D fringe1 : repeat_disable, filter_linear;
uniform vec4 cell0 = vec4(0.0);
uniform vec4 cell1 = vec4(0.0);
uniform vec2 origin0 = vec2(0.0);
uniform vec2 origin1 = vec2(0.0);
uniform vec2 axis_x0 = vec2(1.0,0.0);
uniform vec2 axis_y0 = vec2(0.0,1.0);
uniform vec2 axis_x1 = vec2(1.0,0.0);
uniform vec2 axis_y1 = vec2(0.0,1.0);
uniform bool active0 = false;
uniform bool active1 = false;
uniform float weight0 = 1.0;
uniform float weight1 = 1.0;
uniform float glow_gain = 0.56;
uniform float glow_knee = 0.75;
uniform float tint_mix = 0.25;
uniform float material_gain = 1.0;
uniform float material_tint_mix = 0.0;
uniform vec4 tint = vec4(1.0);
uniform float opacity = 1.0;
uniform vec2 canvas_size = vec2(256.0,128.0);

vec3 linear_rgb(vec3 c) {
	return mix(pow((c+vec3(0.055))/1.055,vec3(2.4)),c/12.92,step(c,vec3(0.04045)));
}
vec3 srgb_rgb(vec3 c) {
	c=clamp(c,vec3(0.0),vec3(1.0));
	return mix(1.055*pow(c,vec3(1.0/2.4))-vec3(0.055),12.92*c,step(c,vec3(0.0031308)));
}
vec3 soft_glow(vec3 emission) {
	float peak=max(emission.r,max(emission.g,emission.b));
	emission*=mix(vec3(1.0),linear_rgb(tint.rgb),tint_mix);
	return emission*glow_gain/(1.0+peak*glow_knee);
}
vec3 material_color(vec3 color) {
	vec3 result=linear_rgb(color);
	if(material_tint_mix>0.0||material_gain<1.0) {
		result*=material_gain*mix(vec3(1.0),linear_rgb(tint.rgb),material_tint_mix);
	}
	return result;
}
void fragment() {
	vec3 background=texture(screen_texture,SCREEN_UV).rgb;
	vec3 result=linear_rgb(background);
	vec2 p=UV*canvas_size;
	if(active0) {
		vec2 local=origin0+axis_x0*p.x+axis_y0*p.y;
		vec2 beyond=max(vec2(0.0),max(-local,local-vec2(256.0,128.0)));
		if(length(beyond)<72.0) {
			// Continue the low-frequency bloom, never individual border sparks.
			vec2 bounded=clamp(local,vec2(0.25),vec2(255.75,127.75));
			vec2 sample_uv=cell0.xy+bounded/vec2(256.0,128.0)*cell0.zw;
			vec4 base=texture(base0,sample_uv);
			base.a*=float(length(beyond)<0.001);
			float edge=min(min(local.x,256.0-local.x),min(local.y,128.0-local.y));
			vec2 rim_uv=cell0.xy+clamp(local,vec2(4.0),vec2(252.0,124.0))/vec2(256.0,128.0)*cell0.zw;
			vec3 rim=linear_rgb(texture(fringe0,rim_uv).rgb);
			vec3 glow=mix(rim,linear_rgb(texture(glow0,sample_uv).rgb),smoothstep(0.0,12.0,edge))*exp(-dot(beyond,beyond)/576.0);
			result=mix(result,material_color(base.rgb),base.a*opacity*weight0)+soft_glow(glow)*opacity*weight0;
		}
	}
	if(active1) {
		vec2 local=origin1+axis_x1*p.x+axis_y1*p.y;
		vec2 beyond=max(vec2(0.0),max(-local,local-vec2(256.0,128.0)));
		if(length(beyond)<72.0) {
			vec2 bounded=clamp(local,vec2(0.25),vec2(255.75,127.75));
			vec2 sample_uv=cell1.xy+bounded/vec2(256.0,128.0)*cell1.zw;
			vec4 base=texture(base1,sample_uv);
			base.a*=float(length(beyond)<0.001);
			float edge=min(min(local.x,256.0-local.x),min(local.y,128.0-local.y));
			vec2 rim_uv=cell1.xy+clamp(local,vec2(4.0),vec2(252.0,124.0))/vec2(256.0,128.0)*cell1.zw;
			vec3 rim=linear_rgb(texture(fringe1,rim_uv).rgb);
			vec3 glow=mix(rim,linear_rgb(texture(glow1,sample_uv).rgb),smoothstep(0.0,12.0,edge))*exp(-dot(beyond,beyond)/576.0);
			result=mix(result,material_color(base.rgb),base.a*opacity*weight1)+soft_glow(glow)*opacity*weight1;
		}
	}
	COLOR=vec4(srgb_rgb(result),1.0);
}
