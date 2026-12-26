// Olho: íris e pupila desenhadas pelo ângulo em relação à frente (+Z do modelo).
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 iris : source_color = vec3(0.15, 0.5, 0.85);
uniform float tamanho = 1.0;      // 1 = normal, 0.4 = íris pequena (susto)
uniform float brilho = 0.0;       // olhos acesos no escuro
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.95, 0.85);
varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float a = acos(clamp(d.z, -1.0, 1.0)) / tamanho;
	float w = fwidth(a) + 0.006;
	float ang = atan(d.y, d.x);
	float raio = 0.82 + 0.18 * sin(ang * 23.0) * sin(ang * 9.0 + 1.7);
	vec3 branco = mix(vec3(0.74, 0.69, 0.64), vec3(0.5, 0.36, 0.33), smoothstep(0.75, 1.5, a * tamanho));
	vec3 ir = iris * mix(1.5, 0.55, smoothstep(0.28, 0.56, a)) * raio;
	ir = mix(ir, iris * 0.16, smoothstep(0.54, 0.6, a));
	vec3 c = mix(ir, branco, smoothstep(0.62 - w, 0.62 + w, a));
	float pupila = 1.0 - smoothstep(0.27 - w, 0.27 + w, a);
	c = mix(c, vec3(0.004), pupila);
	ALBEDO = c;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	// reflexo fixo, para o olho nunca ficar "morto" no escuro
	vec2 q = (d.xy - vec2(0.24, 0.30) * mix(0.75, 1.0, tamanho)) / 0.10;
	float ponto = (1.0 - smoothstep(0.7, 1.0, length(q))) * step(0.0, d.z);
	EMISSION = c * 0.035 + vec3(ponto) * 0.5 + cor_brilho * brilho * (1.0 - smoothstep(0.0, 1.0, abs(a - 0.36) / 0.34)) * (1.0 - pupila);
}
