// NOTE: Shader automatically converted from Godot Engine 4.2.1.stable's StandardMaterial3D.

shader_type spatial;
render_mode blend_mix,depth_draw_opaque,depth_prepass_alpha,cull_disabled,diffuse_toon,specular_schlick_ggx;
uniform vec4 albedo : source_color = vec4(1.0,1.0,1.0,1.0);
uniform vec4 albedo_day : source_color = vec4(1.0,1.0,1.0,1.0);
uniform sampler2D texture_albedo : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D texture_albedo_day : source_color,filter_linear_mipmap,repeat_enable;
uniform float day_color_power : hint_range(0.0, 1.0, 0.1) = 0.0;
uniform float point_size : hint_range(0,128);
uniform float roughness : hint_range(0,1);
uniform float day_roughness : hint_range(0, 1);
uniform sampler2D texture_metallic : hint_default_white,filter_linear_mipmap,repeat_enable;
uniform vec4 metallic_texture_channel;
uniform sampler2D texture_roughness : hint_roughness_r,filter_linear_mipmap,repeat_enable;
uniform sampler2D texture_normal : hint_roughness_normal,filter_linear_mipmap,repeat_enable;
uniform float normal_scale : hint_range(-16,16);
uniform float specular;
uniform float metallic;
uniform vec3 uv1_scale = vec3(1.0,1.0,1.0);
uniform vec3 uv1_offset;
uniform vec3 uv2_scale = vec3(1.0,1.0,1.0);
uniform vec3 uv2_offset;
uniform float wind_speed_effect = 1.0;
uniform float wind_strength = 1.0;
uniform vec3 backlight : source_color;
uniform float alpha_clip_kindness = 1.0;
#include "res://assets/shaders/cloud_shadows.gdshaderinc"

global uniform float vertex_snap_scale;

global uniform float monochrome;

void vertex() {
	UV=UV*uv1_scale.xy+uv1_offset.xy;
	float height_falloff = clamp(VERTEX.y,0.0,1.0);
	vec3 global_ver = (VERTEX + NODE_POSITION_WORLD);
	VERTEX.x += sin(TIME*SunshineClouds_WindSpeed*100.0*wind_speed_effect+(global_ver.y+global_ver.z))*0.01*wind_strength*height_falloff;
	VERTEX.y += sin(TIME*SunshineClouds_WindSpeed*100.0*wind_speed_effect*0.77+(global_ver.x+global_ver.z))*0.01*wind_strength*height_falloff;
	VERTEX.z += sin(TIME*SunshineClouds_WindSpeed*100.0*wind_speed_effect+(global_ver.y+global_ver.x))*0.01*wind_strength*height_falloff;
	//VVV vertex jitter
	//float v_mult = vertex_snap_scale;
	//VERTEX = round((VERTEX + NODE_POSITION_VIEW)*v_mult)/(v_mult) - NODE_POSITION_VIEW;
}

void fragment() {
	fragment_worldpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 base_uv = UV;
	vec4 albedo_tex = texture(texture_albedo,base_uv);
	vec3 albedo_normal = albedo.rgb * albedo_tex.rgb;
	vec4 albedo_day_tex = texture(texture_albedo_day,base_uv);
	ALBEDO = mix(albedo.rgb * albedo_tex.rgb, albedo_day.rgb * albedo_day_tex.rgb,day_color_power*day_color_influence);
	float mono = (ALBEDO.r + ALBEDO.g + ALBEDO.b)*0.333333;
	ALBEDO = mix(ALBEDO, vec3(mono,mono,mono),monochrome);
	ALPHA = clamp(round(albedo_tex.a*alpha_clip_kindness),0.0,1.0);
	BACKLIGHT = backlight;
	float c_n = (NORMAL.x + NORMAL.y+NORMAL.z) * 0.333333;
	//if (((sin(c_n * PI*2.0) + dot(NORMAL, CAMERA_DIRECTION_WORLD-NODE_POSITION_WORLD)) > roughness)){
		//ALBEDO += ALBEDO * metallic;
	//}
	
	
	float metallic_tex = dot(texture(texture_metallic,base_uv),metallic_texture_channel);
	METALLIC = metallic_tex * metallic;
	vec4 roughness_texture_channel = vec4(1.0,0.0,0.0,0.0);
	float roughness_tex = dot(texture(texture_roughness,base_uv),roughness_texture_channel);
	float rough = mix(roughness,day_roughness,day_color_power*day_color_influence);
	ROUGHNESS = roughness_tex * rough;
	SPECULAR = specular;
	
	NORMAL_MAP = texture(texture_normal,base_uv).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
	
}

