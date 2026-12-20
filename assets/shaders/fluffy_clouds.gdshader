shader_type spatial;
render_mode unshaded,cull_back;
uniform vec3 base_color : source_color;
uniform vec3 shadow_color : source_color;
uniform float cuttoff_value = 1.0;
uniform float fade_start = 0.0;
uniform float fade_end = 50.0;

uniform float clouds_plane_start = 10.0;
uniform float clouds_plane_end = 20.0;

uniform sampler2D depth_texture : source_color, hint_depth_texture;

void vertex() {
	// Called for every vertex the material is visible on.
}

float remap(float val, float start_1, float end_1, float start_2, float end_2){
	return ((start_2 + (end_2 - start_2)) * ((val - start_1) / (end_1 - start_1)));
}

void fragment() {
	ALBEDO = vec3(SCREEN_UV.x,SCREEN_UV.y,1.0);
	float depth_test = textureLod(depth_texture,SCREEN_UV,0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_test);
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0,depth_test,1.0);
	view.xyz /= view.w;
	float linear_depth = length(view);
	bool is_sky = (linear_depth > 2048.0);
	linear_depth = clamp(linear_depth,fade_start,fade_end);
	float depth = remap(linear_depth,fade_start,fade_end,0.0,1.0);
	
	vec3 ro_world = INV_VIEW_MATRIX[3].xyz;
	vec4 clipPos = vec4((FRAGCOORD.xy / VIEWPORT_SIZE.xy) * 2.0 - 1.0, FRAGCOORD.z, 1.0);
	vec4 viewPos = INV_PROJECTION_MATRIX * clipPos;
	vec3 rd_world = normalize(viewPos.xyz / viewPos.w);
	rd_world = mat3(INV_VIEW_MATRIX) * rd_world;

	vec3 view_dir = normalize(rd_world);
	vec3 origin = ro_world;
	
	ALPHA = depth;
	if (is_sky){
		ALPHA = 0.0;
	}
	
	float vertical_camera_angle = tan(view_dir.y);
	float dist_to_cloud_plane = ((0.5 - sin(vertical_camera_angle)*0.5) * (clouds_plane_start-sqrt(abs(origin.y))));
	if (depth > dist_to_cloud_plane){
		ALPHA = 1.0;
	}
}

//void light() {
	// Called for every pixel for every light affecting the material.
	// Uncomment to replace the default light processing function with this one.
//}
