// O metal e os cabos que aparecem pelos rasgos.
shader_type spatial;
#include "res://efeitos/chapa.gdshaderinc"

uniform vec3 cor : source_color = vec3(0.1);
uniform float aspero = 0.5;
uniform float reflexo = 0.5;

void vertex() {
	VERTEX = atras_da_chapa(VERTEX, MODEL_MATRIX);
}

void fragment() {
	ALBEDO = cor;
	ROUGHNESS = aspero;
	SPECULAR = reflexo;
}
