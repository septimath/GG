shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float night;
void fragment(){
	float ink=texture(atlas,UV).r;
	if(ink<.265) discard;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.84;
	EMISSION=COLOR.rgb*(.096+night*1.05);
}
