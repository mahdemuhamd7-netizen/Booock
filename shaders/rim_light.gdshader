shader_type canvas_item;
// Light from the place's main source catching the edge of a figure: where the figure's own shape ends
// on the side the light comes from, the edge takes the light's colour. One extra texture read.

uniform vec4 rim : source_color = vec4(1.0, 0.72, 0.42, 1.0);
uniform vec2 from = vec2(-1.0, -0.5);   // where the light comes from, on screen
uniform float strength = 0.75;
uniform float reach = 3.0;              // pixels of the texture

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 d = normalize(from) * TEXTURE_PIXEL_SIZE * reach;
	float beyond = texture(TEXTURE, UV + d).a;
	float edge = clamp(tex.a - beyond, 0.0, 1.0);
	vec4 c = COLOR;   // already the texture times the modulate
	c.rgb = mix(c.rgb, rim.rgb, edge * strength * rim.a);
	COLOR = c;
}
