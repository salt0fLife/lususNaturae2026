shader_type canvas_item;
uniform vec4 fade_color : source_color;
uniform float fade_offset : hint_range(-1.0, 1.0, 0.01);
uniform float fade_strength : hint_range(0.0, 10.0, 0.01);

void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	// Called for every pixel the material is visible on.
	float fade = clamp((UV.y+fade_offset)*fade_strength,0.0,1.0);
	COLOR = mix(COLOR,fade_color,fade);
}

//void light() {
	// Called for every pixel for every light affecting the CanvasItem.
	// Uncomment to replace the default light processing function with this one.
//}
