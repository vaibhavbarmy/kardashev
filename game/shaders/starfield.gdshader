shader_type canvas_item;

uniform vec4 void_color : source_color = vec4(0.027, 0.031, 0.047, 1.0);
uniform vec4 band_color : source_color = vec4(0.106, 0.118, 0.165, 1.0);
uniform float twinkle = 1.0;
uniform float time_scale = 0.15;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 col = void_color.rgb;
	float band = smoothstep(0.35, 0.5, uv.y) * smoothstep(0.72, 0.55, uv.y);
	col += band_color.rgb * band * 0.55;
	for (int layer = 0; layer < 3; layer++) {
		float scale = 40.0 + float(layer) * 28.0;
		vec2 gv = fract(uv * scale) - 0.5;
		vec2 id = floor(uv * scale);
		float n = hash(id + float(layer) * 13.0);
		float spark = smoothstep(0.08, 0.0, length(gv)) * step(0.92, n);
		float flicker = 0.65 + 0.35 * sin(TIME * time_scale * (2.0 + n * 6.0) + n * 20.0);
		col += vec3(0.92, 0.94, 1.0) * spark * mix(1.0, flicker, twinkle);
	}
	COLOR = vec4(col, 1.0);
}
