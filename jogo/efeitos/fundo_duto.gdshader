// Um resto de luz lá no fundo da ventilação, só para o vulto da Lily aparecer contra ele.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 cor : source_color = vec3(0.34, 0.37, 0.42);
uniform float forca = 0.95;

void fragment() {
	float d = length((UV - vec2(0.5, 0.52)) * vec2(2.0, 2.1));
	ALBEDO = cor * forca * pow(max(0.0, 1.0 - d), 1.1);
}
