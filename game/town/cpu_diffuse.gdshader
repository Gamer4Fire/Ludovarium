shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D albedo_map : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool vertex_paint = false;
void fragment() {
	ALBEDO = texture(albedo_map,UV).rgb * tint.rgb * (vertex_paint ? COLOR.rgb : vec3(1.0));
	EMISSION = ALBEDO * vec3(0.43,0.365,0.274);
}
void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL,LIGHT),0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
