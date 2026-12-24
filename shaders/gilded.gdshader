shader_type canvas_item;
// Words in old gold: pale at the top, deep at the foot, with a gleam that crosses them now and then.

uniform float top = 30.0;
uniform float foot = 130.0;
uniform vec4 pale : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform vec4 deep : source_color = vec4(0.93, 0.62, 0.27, 1.0);
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float d = clamp((at.y - top) / (foot - top), 0.0, 1.0);
	float lit = step(0.9, COLOR.r);   // the letters are white, their shadow is dark and stays so
	vec3 gold = mix(pale.rgb, deep.rgb, smoothstep(0.25, 1.0, d));
	float gleam = smoothstep(46.0, 0.0, abs(at.x + at.y * 0.5 - (900.0 - mod(TIME, 6.0) * 560.0)));
	COLOR.rgb = mix(COLOR.rgb, gold + gleam * 0.5, lit);
}
