shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float night;
// Both street masks use the same lighting and alpha cutout. One WebGL
// program avoids compiling a second pair halfway along Dekabristov.
uniform bool enclosure = false;
void fragment(){
	if(enclosure){
		if(!FRONT_FACING) NORMAL = -NORMAL;
		vec2 cell = UV;
		vec2 aa = clamp(fwidth(cell), vec2(.002), vec2(.21));
		float post = .5 - abs(fract(cell.x) - .5);
		float u = min(cell.y, 1. - cell.y);
		float frame = max(1.-smoothstep(.012, .028+aa.x*.38, post),
						  1.-smoothstep(.065, .081+aa.y*.35, abs(u-.085)));
		vec3 paint = COLOR.rgb;
		if(UV2.y>1.5){
			float rib = .93+.06*cos(cell.x*101.);
			paint *= mix(rib,.82,frame);
		}else{
			vec2 grid = UV2.y>.5 ? vec2(cell.x*15.+cell.y*11.,cell.x*15.-cell.y*11.) : vec2(cell.x*16.);
			float dist = min(abs(fract(grid.x)-.5),abs(fract(grid.y)-.5));
			float inner = 1.-smoothstep(.066,.113,dist);
			if(max(inner,frame)<.5) discard;
			paint *= mix(.91,1.12,frame);
		}
		ALBEDO = paint;
		ROUGHNESS = .63;
	}else{
		float ink=texture(atlas,UV).r;
		if(ink<.265) discard;
		if(!FRONT_FACING) NORMAL=-NORMAL;
		ALBEDO=COLOR.rgb;
		ROUGHNESS=.84;
		EMISSION=COLOR.rgb*(.096+night*1.05);
	}
}
