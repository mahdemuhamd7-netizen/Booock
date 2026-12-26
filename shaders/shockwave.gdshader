shader_type canvas_item;
// A ring of bent light running out from a point: the screen behind is pushed outward along the ring,
// its colours split a little at the edge. Drawn only for the half second the wave lives.

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec2 centre = vec2(0.5);        // in screen UV
uniform float radius = 0.0;             // in screen heights
uniform float width = 0.06;
uniform float force = 0.02;
uniform float split = 0.004;
uniform float aspect = 1.777;
uniform vec4 tint : source_color = vec4(0.75, 0.85, 1.0, 0.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 rel = (uv - centre) * vec2(aspect, 1.0);
	float d = length(rel);
	float ring = 1.0 - smoothstep(0.0, width, abs(d - radius));
	vec2 dir = d > 0.0001 ? rel / d : vec2(0.0);
	vec2 push = dir / vec2(aspect, 1.0) * force * ring;
	vec3 c;
	c.r = texture(screen, uv - push - dir * split * ring).r;
	c.g = texture(screen, uv - push).g;
	c.b = texture(screen, uv - push + dir * split * ring).b;
	c = mix(c, tint.rgb, ring * tint.a);
	COLOR = vec4(c, 1.0);
}
