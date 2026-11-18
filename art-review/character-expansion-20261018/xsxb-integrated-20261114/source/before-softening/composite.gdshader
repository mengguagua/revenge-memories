shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D base0 : repeat_disable, filter_linear;
uniform sampler2D glow0 : repeat_disable, filter_linear;
uniform sampler2D base1 : repeat_disable, filter_linear;
uniform sampler2D glow1 : repeat_disable, filter_linear;
uniform vec4 cell0 = vec4(0.0);
uniform vec4 cell1 = vec4(0.0);
uniform vec2 origin0 = vec2(0.0);
uniform vec2 origin1 = vec2(0.0);
uniform float scale0 = 1.0;
uniform float scale1 = 1.0;
uniform bool active0 = false;
uniform bool active1 = false;
uniform bool flipped = false;
uniform float opacity = 1.0;
uniform vec2 canvas_size = vec2(256.0,128.0);

vec3 linear_rgb(vec3 c) {
	return mix(pow((c+vec3(0.055))/1.055,vec3(2.4)),c/12.92,step(c,vec3(0.04045)));
}
vec3 srgb_rgb(vec3 c) {
	c=clamp(c,vec3(0.0),vec3(1.0));
	return mix(1.055*pow(c,vec3(1.0/2.4))-vec3(0.055),12.92*c,step(c,vec3(0.0031308)));
}
void fragment() {
	vec3 background=texture(screen_texture,SCREEN_UV).rgb;
	vec3 result=linear_rgb(background);
	vec2 p=UV*canvas_size;
	if(active0) {
		vec2 local=(p-origin0)/scale0;
		if(flipped) local.x=256.0-local.x;
		vec2 beyond=max(vec2(0.0),max(-local,local-vec2(256.0,128.0)));
		if(length(beyond)<72.0) {
			// A rescaled one-shot can expose the edge of the original viewport's
			// wide bloom fringe. Continue only that fringe smoothly; the actual
			// material, smoke and particles keep their captured pixels.
			vec2 bounded=clamp(local,vec2(0.25),vec2(255.75,127.75));
			vec2 sample_uv=cell0.xy+bounded/vec2(256.0,128.0)*cell0.zw;
			vec4 base=texture(base0,sample_uv);
			base.a*=float(length(beyond)<0.001);
			vec3 glow=linear_rgb(texture(glow0,sample_uv).rgb)*exp(-dot(beyond,beyond)/576.0);
			result=mix(result,linear_rgb(base.rgb),base.a*opacity)+glow*opacity;
		}
	}
	if(active1) {
		vec2 local=(p-origin1)/scale1;
		if(flipped) local.x=256.0-local.x;
		vec2 beyond=max(vec2(0.0),max(-local,local-vec2(256.0,128.0)));
		if(length(beyond)<72.0) {
			vec2 bounded=clamp(local,vec2(0.25),vec2(255.75,127.75));
			vec2 sample_uv=cell1.xy+bounded/vec2(256.0,128.0)*cell1.zw;
			vec4 base=texture(base1,sample_uv);
			base.a*=float(length(beyond)<0.001);
			vec3 glow=linear_rgb(texture(glow1,sample_uv).rgb)*exp(-dot(beyond,beyond)/576.0);
			result=mix(result,linear_rgb(base.rgb),base.a*opacity)+glow*opacity;
		}
	}
	COLOR=vec4(srgb_rgb(result),1.0);
}
