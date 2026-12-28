// Foto pré-renderizada em volta da câmera (ferramentas/fotos.py). O pedaço da esfera que ela cobre é fixo,
// então a câmera gira por dentro dela e a perspectiva sai certa.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D foto : source_color, filter_linear, repeat_disable, hint_default_black;
uniform vec3 frente = vec3(0.0, 0.0, -1.0); // para onde a câmera aponta, deitado no chão
uniform float forca = 1.0;
const float LON = 50.0;                 // graus para cada lado
const vec2 LAT = vec2(-70.0, 20.0);     // graus para baixo e para cima

void fragment() {
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 lado = vec3(-frente.z, 0.0, frente.x);
	float lon = degrees(atan(dot(d, lado), dot(d, frente)));
	float lat = degrees(asin(clamp(d.y, -1.0, 1.0)));
	vec2 uv = vec2(0.5 + lon / (2.0 * LON), (LAT.y - lat) / (LAT.y - LAT.x));
	ALBEDO = textureLod(foto, clamp(uv, 0.0, 1.0), 0.0).rgb * forca;
}
