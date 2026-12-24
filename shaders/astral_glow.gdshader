shader_type canvas_item;
render_mode blend_add;
// The Astral Index's light: a soft core, a wide halo and slow turning rays. All in the shader,
// so the glow animates without any redraw on the processor.

uniform vec4 tint : source_color = vec4(1.0, 0.76, 0.44, 1.0);
uniform float strength = 0.6;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float core = exp(-r * r * 14.0);
	float halo = exp(-r * r * 3.0) * 0.32;
	float rays = pow(max(0.0, sin(a * 6.0 + TIME * 0.12) * sin(a * 2.0 - TIME * 0.07)), 4.0) * exp(-r * 2.6) * 0.45;
	float breathe = 0.86 + 0.14 * sin(TIME * 0.7);
	float v = (core + halo + rays) * breathe * strength * smoothstep(1.0, 0.75, r);
	COLOR = vec4(tint.rgb, v);
}
