shader_type canvas_item;

uniform vec4 ocean : source_color = vec4(0.18, 0.42, 0.62, 1.0);
uniform vec4 land : source_color = vec4(0.24, 0.48, 0.29, 1.0);
uniform vec4 night : source_color = vec4(0.05, 0.07, 0.1, 1.0);
uniform vec4 gold : source_color = vec4(0.96, 0.77, 0.26, 1.0);
uniform float angle = 0.0;
uniform float ring_width = 0.045;
uniform float reduced = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	vec4 out_color = vec4(0.0);
	if (r <= 1.0) {
		float continents = step(0.55, hash(floor((uv + vec2(0.2, 0.1)) * 6.0)));
		continents = max(continents, step(0.62, hash(floor((uv * vec2(1.4, 2.1) + 3.0) * 5.0))));
		vec3 day = mix(ocean.rgb, land.rgb, continents);
		float side = dot(normalize(uv + vec2(0.0001, 0.0)), vec2(cos(angle), sin(angle)));
		float light = smoothstep(-0.08, 0.12, side);
		vec3 albedo = mix(night.rgb * (0.55 + continents * 0.25), day, light);
		float ring = 1.0 - smoothstep(0.0, ring_width, abs(side));
		float pulse = mix(1.0, 0.75 + 0.25 * sin(TIME * 1.6), 1.0 - reduced);
		albedo += gold.rgb * ring * 0.85 * pulse;
		float rim = smoothstep(0.86, 1.0, r);
		albedo += vec3(0.18, 0.77, 0.71) * rim * 0.35;
		float alpha = smoothstep(1.0, 0.97, r);
		out_color = vec4(albedo, alpha);
	}
	COLOR = out_color;
}
