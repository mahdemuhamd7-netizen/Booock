shader_type canvas_item;
render_mode blend_add;
// Light falling from the dome and the windows. The vertex colour fades the beam; the shader adds
// slow ripples and specks of dust that drift and catch the light, so the beam lives without redraws.

uniform float dust = 1.0;
varying vec2 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	float band = 0.78 + 0.22 * sin(world.x * 0.035 + world.y * 0.012 + TIME * 0.5);
	vec2 g = world / 24.0 + vec2(TIME * 0.05, -TIME * 0.12);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(id);
	vec2 off = vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5;
	float d = length(f - off * 0.6);
	float speck = step(0.9, h) * smoothstep(0.14, 0.0, d) * (0.55 + 0.45 * sin(TIME * 1.7 + h * 40.0));
	COLOR = vec4(COLOR.rgb, COLOR.a * band + speck * COLOR.a * 9.0 * dust);
}
